import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../budget/budget_math.dart';
import '../core/month.dart';
import 'database.dart';
import 'journal.dart';

/// Reads the budget and turns user actions into journal batches.
class BudgetRepository {
  BudgetRepository(this._db, this._journal);

  static const _uuid = Uuid();

  final AppDatabase _db;
  final Journal _journal;

  Stream<BudgetData> watch() {
    final tables = <TableInfo>{
      _db.categoryGroups,
      _db.categories,
      _db.assignments,
      _db.accounts,
      _db.transactions,
    };
    return _db
        .customSelect('SELECT 1', readsFrom: tables)
        .watch()
        .asyncMap((_) => _load());
  }

  Future<BudgetData> _load() async {
    return BudgetData(
      groups: await _db.select(_db.categoryGroups).get(),
      categories: await _db.select(_db.categories).get(),
      assignments: await _db.select(_db.assignments).get(),
      accounts: await _db.select(_db.accounts).get(),
      transactions: await _db.select(_db.transactions).get(),
    );
  }

  Future<void> assign(CategoryRow category, Month month, int amount) {
    final row = '${category.id}|${month.key}';
    return _journal.commit('Attribution à ${category.name}', [
      Change('assignments', row, 'category_id', category.id),
      Change('assignments', row, 'month', month.key),
      Change('assignments', row, 'amount', amount),
    ]);
  }

  Future<String> createGroup(String name, {required int position}) async {
    final id = _uuid.v4();
    await _journal.commit('Nouveau groupe $name', [
      Change('category_groups', id, 'deleted', false),
      Change('category_groups', id, 'name', name),
      Change('category_groups', id, 'position', position),
    ]);
    return id;
  }

  Future<String> createCategory(
    String name, {
    required String groupId,
    required int position,
    String? goalKind,
    int? goalAmount,
    int? goalDay,
    String? goalMonth,
  }) async {
    final id = _uuid.v4();
    await _journal.commit('Nouvelle catégorie $name', [
      Change('categories', id, 'deleted', false),
      Change('categories', id, 'name', name),
      Change('categories', id, 'group_id', groupId),
      Change('categories', id, 'position', position),
      if (goalKind != null) Change('categories', id, 'goal_kind', goalKind),
      if (goalAmount != null)
        Change('categories', id, 'goal_amount', goalAmount),
      if (goalDay != null) Change('categories', id, 'goal_day', goalDay),
      if (goalMonth != null) Change('categories', id, 'goal_month', goalMonth),
    ]);
    return id;
  }

  Future<String> createAccount(String name, {required String kind}) async {
    final id = _uuid.v4();
    await _journal.commit('Nouveau compte $name', [
      Change('accounts', id, 'deleted', false),
      Change('accounts', id, 'name', name),
      Change('accounts', id, 'kind', kind),
    ]);
    return id;
  }

  Future<String> addTransaction({
    required String accountId,
    required String date,
    required int amount,
    String payee = '',
    String memo = '',
    String? categoryId,
    bool inflow = false,
  }) async {
    final id = _uuid.v4();
    await _journal.commit('Opération $payee', [
      Change('transactions', id, 'deleted', false),
      Change('transactions', id, 'account_id', accountId),
      Change('transactions', id, 'date', date),
      Change('transactions', id, 'amount', amount),
      Change('transactions', id, 'payee', payee),
      Change('transactions', id, 'memo', memo),
      Change('transactions', id, 'category_id', categoryId),
      Change('transactions', id, 'inflow', inflow),
    ]);
    return id;
  }

  Future<bool> get isEmpty async =>
      (await _db.select(_db.categoryGroups).get()).isEmpty;

  Future<String?> undoable() => _journal.undoable();

  Future<bool> undo() => _journal.undo();
}
