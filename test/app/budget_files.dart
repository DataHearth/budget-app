import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pecule/app/budgets.dart';
import 'package:pecule/data/budget_files.dart';
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

/// The files of a device that keeps them in memory.
class MemoryBudgetFiles implements BudgetFiles {
  final held = <String, Database>{};

  @override
  QueryExecutor open(String id) => NativeDatabase.opened(
    held[id] ??= sqlite3.openInMemory(),
    closeUnderlyingOnClose: false,
  );

  @override
  Future<List<String>> ids() async => [...held.keys];

  @override
  Future<bool> exists(String id) async => held.containsKey(id);

  @override
  Future<void> delete(String id) async => held.remove(id);
}

/// Budgets whose providers get [more] too.
class TestBudgets extends Budgets {
  TestBudgets(super.device, super.files, this.more);

  final List<Override> Function() more;

  @override
  List<Override> overrides(OpenBudget budget) => [
    ...super.overrides(budget),
    ...more(),
  ];
}
