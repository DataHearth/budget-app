import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../budget/budget_math.dart';
import '../core/month.dart';
import '../import/classify.dart';
import '../import/statement.dart';
import 'database.dart';
import 'journal.dart';

/// What the user entered for one transaction. [amount] is signed: negative
/// when money leaves [accountId].
class TransactionInput {
  const TransactionInput({
    required this.accountId,
    required this.date,
    required this.amount,
    this.payee = '',
    this.memo = '',
    this.categoryId,
    this.inflow = false,
    this.cleared = false,
    this.transferAccountId,
    this.pending = false,
    this.bankLabel = '',
  });

  final String accountId;

  /// `YYYY-MM-DD`.
  final String date;
  final int amount;
  final String payee;
  final String memo;
  final String? categoryId;
  final bool inflow;
  final bool cleared;

  /// The account on the other side when this is a transfer.
  final String? transferAccountId;

  /// Both describe how a transaction arrived, so they are only read when it
  /// is created: editing it later neither approves it nor renames its bank
  /// line.
  final bool pending;
  final String bankLabel;
}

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
    final (transactions, duplicates) = splitDuplicates(
      await _db.select(_db.transactions).get(),
    );
    return BudgetData(
      groups: await _db.select(_db.categoryGroups).get(),
      categories: await _db.select(_db.categories).get(),
      assignments: await _db.select(_db.assignments).get(),
      accounts: await _db.select(_db.accounts).get(),
      transactions: transactions,
      duplicates: duplicates,
    );
  }

  Future<void> assign(CategoryRow category, Month month, int amount) {
    return _journal.commit(
      'Attribution à ${category.name}',
      _assignment(category, month, amount),
    );
  }

  List<Change> _assignment(CategoryRow category, Month month, int amount) {
    final row = '${category.id}|${month.key}';
    return [
      Change('assignments', row, 'category_id', category.id),
      Change('assignments', row, 'month', month.key),
      Change('assignments', row, 'amount', amount),
    ];
  }

  /// Takes [amount] out of what [from] is assigned in [month] and adds it to
  /// what [to] is assigned, as a single action. Without [from] the money
  /// comes from « à attribuer »; without [to] it goes back there.
  Future<void> moveMoney(
    Month month, {
    CategoryRow? from,
    CategoryRow? to,
    required int amount,
  }) async {
    if (amount == 0 || from?.id == to?.id) return;
    final assigned = {
      for (final a in await (_db.select(
        _db.assignments,
      )..where((a) => a.month.equals(month.key))).get())
        a.categoryId: a.amount,
    };
    await _journal.commit(
      'Déplacement vers ${to?.name ?? 'le reste à attribuer'}',
      [
        if (from != null)
          ..._assignment(from, month, (assigned[from.id] ?? 0) - amount),
        if (to != null)
          ..._assignment(to, month, (assigned[to.id] ?? 0) + amount),
      ],
    );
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
        Change(
          'transactions',
          opening,
          'date',
          dayKey(today ?? DateTime.now()),
        ),
        Change('transactions', opening, 'amount', balance),
        Change('transactions', opening, 'payee', openingPayee),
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

  /// Gives [category] the goal described, or removes its goal when [kind] is
  /// null.
  Future<void> setGoal(
    CategoryRow category, {
    String? kind,
    int? amount,
    int? day,
    String? month,
  }) async {
    final fields = <String, (Object?, Object?)>{
      'goal_kind': (category.goalKind, kind),
      'goal_amount': (category.goalAmount, kind == null ? null : amount),
      'goal_day': (category.goalDay, kind == null ? null : day),
      'goal_month': (category.goalMonth, kind == null ? null : month),
    };
    final changes = [
      for (final MapEntry(key: field, value: (held, wanted)) in fields.entries)
        if (held != wanted) Change('categories', category.id, field, wanted),
    ];
    if (changes.isEmpty) return;
    await _journal.commit(
      kind == null
          ? 'Suppression de l’objectif de ${category.name}'
          : 'Objectif de ${category.name}',
      changes,
    );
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

  /// Records [input] as a new transaction, or as the new content of
  /// [existing], along with the other half of a transfer. A single action.
  Future<String> saveTransaction(
    TransactionInput input, {
    TransactionRow? existing,
  }) async {
    final id = existing?.id ?? _uuid.v4();
    final accounts = await _db.select(_db.accounts).get();
    AccountRow? account(String? id) =>
        accounts.where((a) => a.id == id).firstOrNull;
    final other = account(input.transferAccountId);
    final oldMirror = await _transaction(existing?.transferId);
    final mirrorId = other == null ? null : oldMirror?.id ?? _uuid.v4();
    final tracked = account(input.accountId)?.kind == 'tracking';

    final changes = _changes(id, existing, {
      'account_id': input.accountId,
      'date': input.date,
      'amount': input.amount,
      'payee': input.payee,
      'memo': input.memo,
      'category_id': input.categoryId,
      'inflow': input.inflow,
      'cleared': input.cleared,
      'transfer_id': mirrorId,
      if (existing == null && input.pending) 'pending': true,
      if (existing == null && input.bankLabel.isNotEmpty)
        'bank_label': input.bankLabel,
    });
    if (other != null) {
      changes.addAll(
        _changes(mirrorId!, oldMirror, {
          'account_id': other.id,
          'date': input.date,
          'amount': -input.amount,
          'payee': input.payee,
          'memo': input.memo,
          'category_id': null,
          // Between two accounts of the budget a transfer changes nothing.
          // Coming from an account the budget does not see, it is money to
          // assign.
          'inflow': tracked && other.kind != 'tracking' && input.amount < 0,
          'cleared': oldMirror?.cleared ?? false,
          'transfer_id': id,
        }),
      );
    } else if (oldMirror != null) {
      changes.add(Change('transactions', oldMirror.id, 'deleted', true));
    }
    if (changes.isEmpty) return id;
    final what = input.payee.isEmpty ? 'l’opération' : input.payee;
    await _journal.commit(
      existing == null ? 'Opération ${input.payee}' : 'Modification de $what',
      changes,
    );
    return id;
  }

  Future<TransactionRow?> _transaction(String? id) async {
    if (id == null) return null;
    return (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// The changes that bring transaction [id] to [fields], leaving out the
  /// fields [old] already holds: the journal would record them all the same.
  List<Change> _changes(
    String id,
    TransactionRow? old,
    Map<String, Object?> fields,
  ) {
    final held = old == null
        ? const <String, Object?>{}
        : {
            'account_id': old.accountId,
            'date': old.date,
            'amount': old.amount,
            'payee': old.payee,
            'memo': old.memo,
            'category_id': old.categoryId,
            'inflow': old.inflow,
            'cleared': old.cleared,
            'transfer_id': old.transferId,
          };
    return [
      if (old == null || old.deleted)
        Change('transactions', id, 'deleted', false),
      for (final MapEntry(key: field, :value) in fields.entries)
        if (old == null || held[field] != value)
          Change('transactions', id, field, value),
    ];
  }

  Future<void> setCleared(TransactionRow transaction, bool cleared) {
    return _journal.commit('Pointage de ${transaction.payee}', [
      Change('transactions', transaction.id, 'cleared', cleared),
    ]);
  }

  /// Files [transaction] under [category], or under « à attribuer » when it
  /// is [inflow].
  Future<void> categorize(
    TransactionRow transaction, {
    CategoryRow? category,
    bool inflow = false,
  }) async {
    final changes = _changes(transaction.id, transaction, {
      'category_id': category?.id,
      'inflow': inflow,
    });
    if (changes.isEmpty) return;
    await _journal.commit('Catégorie de ${_named(transaction)}', changes);
  }

  /// Accepts bank [transactions] that were waiting for a review.
  Future<void> approve(List<TransactionRow> transactions) async {
    final waiting = transactions.where((t) => t.pending).toList();
    if (waiting.isEmpty) return;
    await _journal.commit(
      waiting.length == 1
          ? 'Validation de ${_named(waiting.first)}'
          : 'Validation de ${waiting.length} opérations',
      [for (final t in waiting) Change('transactions', t.id, 'pending', false)],
    );
  }

  /// Throws away bank [transactions] the user does not want in the budget.
  Future<void> reject(List<TransactionRow> transactions) async {
    if (transactions.isEmpty) return;
    await _journal.commit(
      transactions.length == 1
          ? 'Rejet de ${_named(transactions.first)}'
          : 'Rejet de ${transactions.length} opérations',
      [
        for (final t in transactions)
          Change('transactions', t.id, 'deleted', true),
      ],
    );
  }

  /// Keeps [entered], which the user typed, as the record of the bank line
  /// [bank]: it is now seen on the statement, and the bank line goes away.
  Future<void> mergeDuplicate(TransactionRow bank, TransactionRow entered) {
    return _journal.commit('Fusion de ${_named(bank)}', [
      if (!entered.cleared) Change('transactions', entered.id, 'cleared', true),
      if (entered.bankLabel != bank.bankLabel)
        Change('transactions', entered.id, 'bank_label', bank.bankLabel),
      Change('transactions', bank.id, 'deleted', true),
    ]);
  }

  /// Brings the [rows] of a bank file into [account], as a single action:
  /// new lines become transactions, [pending] a review or not, and the lines
  /// the user had already entered by hand confirm those transactions. Returns
  /// how many were added and how many confirmed.
  Future<(int, int)> importStatement(
    AccountRow account,
    List<ImportRow> rows, {
    required bool pending,
  }) async {
    final fresh = rows.where((r) => r.status == LineStatus.fresh).toList();
    final matches = rows.where((r) => r.status == LineStatus.match).toList();
    final changes = <Change>[];
    for (final row in fresh) {
      final id = _uuid.v4();
      changes.addAll([
        Change('transactions', id, 'deleted', false),
        Change('transactions', id, 'account_id', account.id),
        Change('transactions', id, 'date', row.line.date),
        Change('transactions', id, 'amount', row.line.amount),
        Change('transactions', id, 'payee', row.payee),
        if (row.line.memo.isNotEmpty)
          Change('transactions', id, 'memo', row.line.memo),
        if (pending) Change('transactions', id, 'pending', true),
        Change('transactions', id, 'bank_label', row.line.label),
      ]);
    }
    for (final row in matches) {
      final entered = row.entered!;
      changes.addAll([
        if (!entered.cleared)
          Change('transactions', entered.id, 'cleared', true),
        Change('transactions', entered.id, 'bank_label', row.line.label),
      ]);
    }
    if (changes.isNotEmpty) {
      final count = fresh.length + matches.length;
      await _journal.commit(
        count == 1
            ? 'Import d’une opération dans ${account.name}'
            : 'Import de $count opérations dans ${account.name}',
        changes,
      );
    }
    return (fresh.length, matches.length);
  }

  static String _presetKey(String accountId) => 'csv_preset|$accountId';

  /// How the CSV files of [accountId] were read last time on this device.
  Future<CsvSettings?> csvPreset(String accountId) async {
    final saved = await (_db.select(
      _db.meta,
    )..where((m) => m.key.equals(_presetKey(accountId)))).getSingleOrNull();
    if (saved == null) return null;
    return CsvSettings.fromJson(
      jsonDecode(saved.value) as Map<String, Object?>,
    );
  }

  Future<void> saveCsvPreset(String accountId, CsvSettings settings) {
    return _db
        .into(_db.meta)
        .insertOnConflictUpdate(
          MetaCompanion.insert(
            key: _presetKey(accountId),
            value: jsonEncode(settings.toJson()),
          ),
        );
  }

  String _named(TransactionRow transaction) =>
      transaction.payee.isEmpty ? 'l’opération' : transaction.payee;

  /// Deletes [transaction] and, for a transfer, its other half.
  Future<void> deleteTransaction(TransactionRow transaction) {
    final mirror = transaction.transferId;
    return _journal.commit('Suppression de ${transaction.payee}', [
      Change('transactions', transaction.id, 'deleted', true),
      if (mirror != null) Change('transactions', mirror, 'deleted', true),
    ]);
  }

  Future<bool> get isEmpty async =>
      (await _db.select(_db.categoryGroups).get()).isEmpty;

  Future<String?> undoable() => _journal.undoable();

  Future<bool> undo() => _journal.undo();
}
