import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/budget_repository.dart';
import 'budgets.dart';
import 'preferences.dart';
import 'providers.dart';
import 'sealed_backup.dart';

/// How many automatic copies are kept.
const keptBackups = 14;

/// The folder the backups of the budget are written to; null where the device
/// has none, which turns them off. Overridden in tests.
final backupDirectoryProvider = Provider<Future<Directory?> Function()>((ref) {
  final id = ref.watch(openBudgetProvider).id;
  return () async => Directory(
    [
      (await getApplicationSupportDirectory()).path,
      'backups',
      if (id != firstBudget) id,
    ].join(Platform.pathSeparator),
  );
});

String _two(int n) => n.toString().padLeft(2, '0');

/// `pecule-2026-12-20-0400.json`: sorting the names sorts the copies.
String backupName(DateTime at) =>
    'pecule-${at.year}-${_two(at.month)}-${_two(at.day)}'
    '-${_two(at.hour)}${_two(at.minute)}${_two(at.second)}.json';

/// [snapshot] as a backup file holds it, encrypted when there is a [key].
Future<String> backupText(Map<String, Object?> snapshot, BackupKey? key) async {
  final text = const JsonEncoder.withIndent(' ').convert(snapshot);
  return key == null ? text : await sealBackup(text, key);
}

/// The copies in [dir], newest first.
Future<List<File>> listBackups(Directory dir) async {
  if (!await dir.exists()) return const [];
  final files = [
    await for (final f in dir.list())
      if (f is File && f.path.endsWith('.json')) f,
  ]..sort((a, b) => b.path.compareTo(a.path));
  return files;
}

/// Writes a copy of the budget in [dir], encrypted when there is a [key],
/// keeps the [keptBackups] newest and returns the file written.
Future<File> writeBackup(
  BudgetRepository repo,
  Directory dir,
  DateTime at, {
  BackupKey? key,
}) async {
  await dir.create(recursive: true);
  final file = File('${dir.path}${Platform.pathSeparator}${backupName(at)}');
  await file.writeAsString(
    await backupText(await repo.snapshot(), key),
    flush: true,
  );
  for (final old in (await listBackups(dir)).skip(keptBackups)) {
    await old.delete();
  }
  return file;
}

/// Whether a copy taken at [last] is old enough for another, at [now].
bool backupDue(DateTime? last, BackupEvery every, DateTime now) {
  if (last == null) return true;
  final next = switch (every) {
    BackupEvery.day => DateTime(last.year, last.month, last.day + 1),
    BackupEvery.week => DateTime(last.year, last.month, last.day + 7),
    BackupEvery.month => DateTime(last.year, last.month + 1, last.day),
  };
  return !now.isBefore(next);
}

/// Takes the copies of the budget for the settings and the shell.
class Backups {
  Backups(this._ref);

  final Ref _ref;

  Future<Directory?> directory() => _ref.read(backupDirectoryProvider)();

  /// Writes a copy now, and records when. Null where backups have no folder.
  Future<File?> now() async {
    final dir = await directory();
    if (dir == null) return null;
    final at = _ref.read(clockProvider)();
    final repo = await _ref.read(repositoryProvider.future);
    final file = await writeBackup(
      repo,
      dir,
      at,
      key: (await _ref.read(preferencesProvider.future)).backupKey,
    );
    await repo.setLastBackup(at);
    return file;
  }

  /// Writes a copy when automatic backups are on and the last one is old
  /// enough. Returns whether it did.
  Future<bool> ifDue() async {
    final prefs = await _ref.read(preferencesProvider.future);
    if (!prefs.autoBackup) return false;
    final at = _ref.read(clockProvider)();
    final repo = await _ref.read(repositoryProvider.future);
    final last = await repo.watchLastBackup().first;
    if (!backupDue(last, prefs.backupEvery, at)) return false;
    return await now() != null;
  }
}

final lastBackupProvider = StreamProvider<DateTime?>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield* repo.watchLastBackup();
});

final backupsProvider = Provider<Backups>(Backups.new);

/// What is stored of a lock code: never the code itself.
String lockDigest(String code, String salt) =>
    sha256.convert(utf8.encode('$salt:$code')).toString();
