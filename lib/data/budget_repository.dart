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
  static const _setupKey = 'setup';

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

  /// Creates an account and, when [balance] is not zero, the transaction
  /// that brings it to that balance on [today], as a single action.
  Future<String> createAccount(
    String name, {
    required String kind,
    String? type,
    int balance = 0,
    DateTime? today,
  }) async {
    final id = _uuid.v4();
    final opening = _uuid.v4();
    await _journal.commit('Nouveau compte $name', [
      Change('accounts', id, 'deleted', false),
      Change('accounts', id, 'name', name),
      Change('accounts', id, 'kind', kind),
      if (type != null) Change('accounts', id, 'type', type),
      if (balance != 0) ...[
        Change('transactions', opening, 'deleted', false),
        Change('transactions', opening, 'account_id', id),
        Change('transactions', opening, 'date', _day(today ?? DateTime.now())),
        Change('transactions', opening, 'amount', balance),
        Change('transactions', opening, 'payee', 'Solde de départ'),
        // Money already on a cash account is there to be assigned; a debt is
        // not income, and no category has spent it either.
        Change('transactions', opening, 'inflow', kind == 'cash'),
      ],
    ]);
    return id;
  }

  /// Deletes [account] along with its transactions, as a single action.
  Future<void> deleteAccount(AccountRow account) async {
    final transactions =
        await (_db.select(_db.transactions)..where(
              (t) => t.accountId.equals(account.id) & t.deleted.equals(false),
            ))
            .get();
    await _journal.commit('Suppression de ${account.name}', [
      for (final t in transactions)
        Change('transactions', t.id, 'deleted', true),
      Change('accounts', account.id, 'deleted', true),
    ]);
  }

  static String _day(DateTime date) =>
      '${date.year}-${'${date.month}'.padLeft(2, '0')}-${'${date.day}'.padLeft(2, '0')}';

  Future<void> renameGroup(GroupRow group, String name) {
    return _journal.commit('Renommage de ${group.name}', [
      Change('category_groups', group.id, 'name', name),
    ]);
  }

  Future<void> renameCategory(CategoryRow category, String name) {
    return _journal.commit('Renommage de ${category.name}', [
      Change('categories', category.id, 'name', name),
    ]);
  }

  Future<void> deleteCategory(CategoryRow category) {
    return _journal.commit('Suppression de ${category.name}', [
      Change('categories', category.id, 'deleted', true),
    ]);
  }

  /// Deletes [group] and the [categories] it holds, as a single action.
  Future<void> deleteGroup(GroupRow group, List<CategoryRow> categories) {
    return _journal.commit('Suppression de ${group.name}', [
      for (final category in categories)
        Change('categories', category.id, 'deleted', true),
      Change('category_groups', group.id, 'deleted', true),
    ]);
  }

  /// True on a device that has never held a budget: nothing was ever written
  /// and the first-launch setup was not completed.
  Future<bool> needsSetup() async {
    final done = await (_db.select(
      _db.meta,
    )..where((m) => m.key.equals(_setupKey))).getSingleOrNull();
    if (done != null) return false;
    final op = await (_db.select(_db.ops)..limit(1)).getSingleOrNull();
    return op == null;
  }

  /// Ends the first-launch setup, creating the starter [groups] in order.
  Future<void> finishSetup(List<String> groups) async {
    final changes = <Change>[];
    for (final (position, name) in groups.indexed) {
      final id = _uuid.v4();
      changes.addAll([
        Change('category_groups', id, 'deleted', false),
        Change('category_groups', id, 'name', name),
        Change('category_groups', id, 'position', position),
      ]);
    }
    if (changes.isNotEmpty) await _journal.commit('Groupes de départ', changes);
    await _db
        .into(_db.meta)
        .insertOnConflictUpdate(
          MetaCompanion.insert(key: _setupKey, value: 'done'),
        );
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
