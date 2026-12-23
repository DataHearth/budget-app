import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/app/sealed_backup.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/journal.dart';

const _plain = {
  'format': backupFormat,
  'version': 1,
  'tables': {
    'accounts': [
      {'id': 'a', 'name': 'Épargne'},
    ],
  },
};

/// Cheap enough to derive a key per test.
const _light = {'memory': 64, 'iterations': 1, 'parallelism': 1};

Matcher _throwsProblem(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  late BackupKey key;
  late String sealed;
  setUpAll(() async {
    key = await BackupKey.derive('correct', {'salt': 'c2Vs', ..._light});
    sealed = await sealBackup(jsonEncode(_plain), key);
  });

  Map<String, Object?> read(String text) => readBackup(utf8.encode(text));

  /// [sealed] after [change], its checksum made right again when [resum], as
  /// someone altering it on purpose would.
  String altered(
    void Function(Map<String, Object?> file) change, {
    bool resum = false,
  }) {
    final file = jsonDecode(sealed) as Map<String, Object?>;
    change(file);
    if (!resum) return jsonEncode(file);
    file.remove('checksum');
    return jsonEncode({
      ...file,
      'checksum': '${sha256.convert(utf8.encode(jsonEncode(file)))}',
    });
  }

  String flipped(Object? base64) {
    final bytes = base64Decode(base64! as String);
    bytes[bytes.length ~/ 2] ^= 1;
    return base64Encode(bytes);
  }

  test(
    'an encrypted backup opens with its password, and shows nothing',
    () async {
      expect(sealed, isNot(contains('accounts')));
      expect(sealed, isNot(contains(base64Encode(utf8.encode('accounts')))));
      final file = read(sealed);
      expect(isSealed(file), isTrue);
      expect(await unsealBackup(file, 'correct'), _plain);
      expect(await unsealBackup(file, 'Correct'), isNull);
    },
  );

  test('two copies of one budget have nothing in common', () async {
    final again = await sealBackup(jsonEncode(_plain), key);
    expect(read(again)['data'], isNot(read(sealed)['data']));
  });

  test('a header or a content altered by accident is damaged', () {
    for (final text in [
      altered((f) => (f['kdf']! as Map)['salt'] = 'cG9p'),
      altered((f) => (f['kdf']! as Map)['iterations'] = 2),
      altered((f) => f['data'] = flipped(f['data'])),
      altered((f) => f.remove('data')),
    ]) {
      expect(() => read(text), _throwsProblem(BackupProblem.damaged));
    }
  });

  test('one altered on purpose never opens, even with its password', () async {
    for (final text in [
      altered((f) => (f['kdf']! as Map)['salt'] = 'cG9p', resum: true),
      altered((f) => (f['kdf']! as Map)['note'] = 'x', resum: true),
      altered((f) => f['data'] = flipped(f['data']), resum: true),
    ]) {
      expect(await unsealBackup(read(text), 'correct'), isNull);
    }
  });

  test('a truncated file is damaged, encrypted or not', () {
    final plain = const JsonEncoder.withIndent(' ').convert(_plain);
    for (final text in [sealed, plain]) {
      for (final length in [text.length - 1, text.length ~/ 2]) {
        expect(
          () => read(text.substring(0, length)),
          _throwsProblem(BackupProblem.damaged),
        );
      }
    }
  });

  test('a plain backup is read as is', () {
    final file = read(jsonEncode(_plain));
    expect(isSealed(file), isFalse);
    expect(file, _plain);
  });

  test('a file of a later version, or of something else, says so', () {
    expect(
      () => read(altered((f) => f['version'] = 2, resum: true)),
      _throwsProblem(BackupProblem.newer),
    );
    for (final text in ['', '[]', '{"tables": {}}', 'Date;Montant']) {
      expect(() => read(text), _throwsProblem(BackupProblem.unknown));
    }
    expect(
      () => readBackup([1, 2, 255]),
      _throwsProblem(BackupProblem.unknown),
    );
  });

  test(
    'a new key is drawn with its own salt and the full parameters',
    () async {
      final a = await BackupKey.create('mot de passe');
      final b = await BackupKey.create('mot de passe');
      expect(a.bytes, hasLength(32));
      expect(a.bytes, isNot(b.bytes));
      expect(a.kdf, containsPair('memory', 65536));
      expect(base64Decode(a.kdf['salt']! as String), hasLength(16));
    },
  );

  group('on a device', () {
    late AppDatabase db;
    late DeviceDatabase device;
    late BudgetRepository repo;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = BudgetRepository(db, await Journal.open(db));
      await repo.finishSetup(['Courses']);
      device = DeviceDatabase(NativeDatabase.memory());
      await device.setPreference('backup_key', jsonEncode(key));
    });
    tearDown(() async {
      await db.close();
      await device.close();
    });

    test('the key stays out of the backups and of the journal', () async {
      final kept = Preferences(await device.preferences()).backupKey!;
      expect(kept.bytes, key.bytes);
      expect(kept.kdf, key.kdf);

      final secret = base64Encode(key.bytes);
      expect(jsonEncode(await repo.snapshot()), isNot(contains(secret)));
      final ops = await db.select(db.ops).get();
      expect(ops, isNotEmpty);
      expect(ops.join(), isNot(contains(secret)));
      expect(ops.join(), isNot(contains('backup_key')));
    });

    test('plain and encrypted copies are listed and pruned together', () async {
      final dir = await Directory.systemTemp.createTemp('pecule-backups');
      addTearDown(() => dir.delete(recursive: true));
      for (var day = 1; day <= keptBackups + 2; day++) {
        await writeBackup(
          repo,
          dir,
          DateTime(2026, 12, day, 4),
          key: day.isEven ? key : null,
        );
      }
      final kept = await listBackups(dir);
      expect(kept, hasLength(keptBackups));
      expect(kept.first.path, endsWith('pecule-2026-12-16-040000.json'));
      final files = [for (final f in kept) readBackup(await f.readAsBytes())];
      expect(
        [for (final f in files) isSealed(f)],
        [for (var i = 0; i < keptBackups; i++) i.isEven],
      );
      expect(await unsealBackup(files.first, 'correct'), files[1]);
    });
  });
}
