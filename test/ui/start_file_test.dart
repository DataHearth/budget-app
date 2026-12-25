import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/sealed_backup.dart';
import 'package:pecule/data/budget_repository.dart' show backupFormat;
import 'package:pecule/ui/import/import_screen.dart' show PickedStatement;
import 'package:pecule/ui/onboarding/start_file.dart';

const _dir = 'test/import/fixtures/ynab';
const _export = 'YNAB Export - Budget perso as of 2026-12-20 0915';

PickedStatement _fixture(String name) =>
    (name: name, bytes: File('$_dir/$name').readAsBytesSync());

PickedStatement _text(String name, String text) =>
    (name: name, bytes: utf8.encode(text));

void main() {
  test('a backup is told by what it holds, not by its name', () {
    final file = _text('copie', '{"format": "$backupFormat", "tables": {}}');
    expect(recognize([file]), isA<StartFromBackup>());
    final cut = _text('pecule.json', '{"format": "$backupFormat", "tab');
    expect(
      recognize([cut]),
      isA<StartFromNothing>().having(
        (f) => f.backup,
        'backup',
        BackupProblem.damaged,
      ),
    );
  });

  test('a YNAB export is told archived, unpacked, or by half', () {
    for (final files in [
      ['$_export.zip'],
      ['$_export - Plan.tsv', '$_export - Register.tsv'],
      ['$_export - Register.tsv'],
    ]) {
      final start = recognize([for (final f in files) _fixture(f)]);
      expect(
        start,
        isA<StartFromYnab>().having(
          (f) => f.files,
          'files',
          hasLength(files.length),
        ),
      );
    }
  });

  test('a statement is told by its extension', () {
    for (final name in ['a.csv', 'A.OFX', 'a.qfx', 'a.qif']) {
      expect(
        recognize([_text(name, 'Date;Montant\n')]),
        isA<StartFromStatement>(),
      );
    }
  });

  test('anything else is nothing known', () {
    final noise = Uint8List.fromList([0x50, 0x4B, 3, 4, 0xFF, 0, 9]);
    for (final files in [
      [(name: 'photo.jpg', bytes: noise)],
      [_text('autre.json', '{"tables": {}}')],
      [_text('vide.txt', '')],
      [_text('a.csv', 'x'), _text('b.csv', 'y')],
    ]) {
      expect(
        recognize(files),
        isA<StartFromNothing>().having((f) => f.backup, 'backup', isNull),
      );
    }
  });
}
