import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// The databases of the budgets of this device, one file each, named after
/// the id of the budget. Overridden in tests.
class BudgetFiles {
  const BudgetFiles();

  // The default is the user's Documents directory, which is where exports
  // belong, not an application's own database, and which a Linux desktop
  // without xdg-user-dirs does not even have.
  QueryExecutor open(String id) => driftDatabase(
    name: id,
    native: const DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );

  Future<File> _file(String id) async => File(
    '${(await getApplicationSupportDirectory()).path}'
    '${Platform.pathSeparator}$id.sqlite',
  );

  /// The ids of the budgets that have a file.
  Future<List<String>> ids() async => [
    await for (final file in (await getApplicationSupportDirectory()).list())
      if (_name.firstMatch(file.uri.pathSegments.last) case final match?)
        match[1]!,
  ];

  static final _name = RegExp(r'^(pecule(?:-[0-9a-f-]{36})?)\.sqlite$');

  Future<bool> exists(String id) async => (await _file(id)).exists();

  /// Deletes the file of a closed budget, and those SQLite may have left
  /// next to it.
  Future<void> delete(String id) async {
    final path = (await _file(id)).path;
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final file = File('$path$suffix');
      if (await file.exists()) await file.delete();
    }
  }
}
