import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../budget/budget_math.dart';
import '../budget/loans.dart';
import '../budget/payees.dart';
import '../budget/schedule.dart';
import '../budget/settings.dart';
import '../budget/split.dart';
import '../budget/stored_names.dart';
import '../core/month.dart';
import '../import/bank_api.dart';
import '../import/bank_sync.dart';
import '../import/classify.dart';
import '../import/rules.dart';
import '../import/statement.dart';
import '../l10n/l10n.dart';
import 'database.dart';
import 'hlc.dart';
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
    this.split,
    this.flag,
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

  /// The shares of a transaction split between categories, which then has
  /// no [categoryId]; empty for one that is not split. Null keeps the shares
  /// of the transaction being changed, a change of amount going to the last
  /// one, unless a category, « à attribuer » or a transfer replaces them.
  final List<SplitShare>? split;

  /// The colour of the marker it carries, null for none; leaving [flag]
  /// null keeps the marker the transaction already had.
  final ({String? color})? flag;
}

/// Money taken from one category, or from « à attribuer » when [from] is
/// null, and given to another, or back to « à attribuer » when [to] is
/// null, by one action of this device.
class MoneyMove {
  const MoneyMove({
    required this.batch,
    required this.label,
    required this.month,
    required this.from,
    required this.to,
    required this.amount,
    required this.at,
    required this.order,
  });

  final String batch;
  final String label;
  final Month month;
  final String? from;
  final String? to;

  /// Positive.
  final int amount;
  final DateTime at;

  /// Sorts moves in the order they were made.
  final String order;
}

/// What one reconciliation did, enough to take it back.
class Reconciliation {
  const Reconciliation({
    required this.batch,
    required this.account,
    required this.locked,
    required this.adjustment,
    required this.previous,
  });

  final String batch;
  final String account;

  /// The transactions it locked, the adjustment included.
  final List<String> locked;

  /// The transaction that made both balances agree, if one was needed.
  final String? adjustment;

  /// The date of the reconciliation before this one.
  final String? previous;
}

/// Marks a file written by [BudgetRepository.snapshot].
const backupFormat = 'pecule-backup';

/// The version of the backups [BudgetRepository.snapshot] writes. From 2 on,
/// their opening balances went through [BudgetRepository.clearOpenings].
const backupVersion = 2;

/// Reads the budget and turns user actions into journal batches.
class BudgetRepository {
  BudgetRepository(this._db, this._journal);

  static const _uuid = Uuid();
  static const _setupKey = 'setup';

  /// What the keys of the paired devices start with, in meta.
  static const peerKey = 'sync.peer.';
  static const _openingsKey = 'openings_cleared';

  /// In meta while an exchange with a paired device brought only part of its
  /// operations.
  static const _halfMergedKey = 'sync.half_merged';

  /// The id every device gives the row described by [parts], so that two of
  /// them creating it before they sync write one row. The first of its
  /// variants that is not [taken]: alike things can exist several times.
  static String _sharedId(
    List<Object?> parts, {
    required bool Function(String id) taken,
  }) {
    for (var n = 0; ; n++) {
      final id = _uuid.v5(Namespace.oid.value, jsonEncode([...parts, n]));
      if (!taken(id)) return id;
    }
  }

  final AppDatabase _db;
  final Journal _journal;

  Stream<BudgetData> watch() {
    final tables = <TableInfo>{
      _db.categoryGroups,
      _db.categories,
      _db.assignments,
      _db.accounts,
      _db.transactions,
      _db.scheduledTransactions,
      _db.budgetSettings,
      _db.payees,
      _db.payeeRules,
      _db.bankConnections,
      _db.bankLinks,
      _db.monthNotes,
    };
    return _db
        .customSelect('SELECT 1', readsFrom: tables)
        .watch()
        .asyncMap((_) => _load());
  }

  Future<BudgetData> _load() async {
    final accounts = await _db.select(_db.accounts).get();
    final (transactions, duplicates) = splitDuplicates(
      nameTransfers(await _db.select(_db.transactions).get(), accounts),
    );
    return BudgetData(
      groups: await _db.select(_db.categoryGroups).get(),
      categories: await _db.select(_db.categories).get(),
      assignments: await _db.select(_db.assignments).get(),
      accounts: accounts,
      transactions: transactions,
      duplicates: duplicates,
      scheduled: nameScheduledTransfers(
        await _db.select(_db.scheduledTransactions).get(),
        accounts,
      ),
      payees: await _payees(),
      payeeRules: await _db.select(_db.payeeRules).get(),
      settings: await _db.select(_db.budgetSettings).get(),
      bankConnections: await _db.select(_db.bankConnections).get(),
      bankLinks: await _db.select(_db.bankLinks).get(),
      monthNotes: await _db.select(_db.monthNotes).get(),
    );
  }

  /// Two devices can each give the same name to a payee before they sync.
  /// The first one counts for it, which has to be the same everywhere, where
  /// rows come in the order they arrived in without this.
  Future<List<PayeeRow>> _payees() =>
      (_db.select(_db.payees)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();

  /// The budget as it stands now.
  Future<BudgetData> load() => _load();

  Future<void> assign(CategoryRow category, Month month, int amount) {
    return _journal.commit(
      l10n.journalAssign(category.name),
      _assignment(category, month, amount),
    );
  }

  List<Change> _assignment(CategoryRow category, Month month, int amount) =>
      _assignmentOf(category.id, month, amount);

  List<Change> _assignmentOf(String category, Month month, int amount) {
    final row = '$category|${month.key}';
    return [
      Change('assignments', row, 'category_id', category),
      Change('assignments', row, 'month', month.key),
      Change('assignments', row, 'amount', amount),
    ];
  }

  /// Sets what each category of [amounts], by id, is assigned in [month],
  /// as a single action that one undo reverts. Leaves out the amounts that
  /// do not change.
  Future<void> assignMany(
    Month month,
    Map<String, int> amounts, {
    required String label,
  }) async {
    final held = {
      for (final a in await (_db.select(
        _db.assignments,
      )..where((a) => a.month.equals(month.key))).get())
        a.categoryId: a.amount,
    };
    final changes = [
      for (final MapEntry(key: id, value: amount) in amounts.entries)
        if ((held[id] ?? 0) != amount) ..._assignmentOf(id, month, amount),
    ];
    if (changes.isEmpty) return;
    await _journal.commit(label, changes);
  }

  /// Assigns in [to] what every live category is assigned in [from], as a
  /// single action. Card payment categories are left out: nothing is
  /// assigned to them.
  Future<void> copyAssignments(
    Month from,
    Month to, {
    required String label,
  }) async {
    final source = {
      for (final a in await (_db.select(
        _db.assignments,
      )..where((a) => a.month.equals(from.key))).get())
        a.categoryId: a.amount,
    };
    await assignMany(to, {
      for (final c in await _db.select(_db.categories).get())
        if (!c.deleted && c.accountId == null) c.id: source[c.id] ?? 0,
    }, label: label);
  }

  /// The moves of money of [month] made on this device and still standing,
  /// latest first: each action that took money from one category, or from
  /// « à attribuer », and gave it to one other.
  Future<List<MoneyMove>> moves(Month month) async {
    final touched =
        await (_db.select(_db.ops)..where(
              (o) =>
                  o.entity.equals('assignments') &
                  o.field.equals('amount') &
                  o.row.like('%|${month.key}'),
            ))
            .get();
    final standing =
        await (_db.select(_db.batches)..where(
              (b) =>
                  b.id.isIn({for (final o in touched) o.batch}) &
                  b.undoes.isNull() &
                  b.undone.equals(false),
            ))
            .get();
    final moves = <MoneyMove>[];
    for (final batch in standing) {
      final ops =
          await (_db.select(_db.ops)
                ..where((o) => o.batch.equals(batch.id))
                ..orderBy([(o) => OrderingTerm.asc(o.id)]))
              .get();
      if (ops.any(
        (o) => o.entity != 'assignments' || !o.row.endsWith('|${month.key}'),
      )) {
        continue;
      }
      final deltas = <String, int>{};
      for (final o in ops.where((o) => o.field == 'amount')) {
        final category = o.row.substring(0, o.row.lastIndexOf('|'));
        final value = jsonDecode(o.value) as int? ?? 0;
        final prev = jsonDecode(o.prev ?? 'null') as int? ?? 0;
        deltas[category] = (deltas[category] ?? 0) + value - prev;
      }
      final given = deltas.entries.where((e) => e.value > 0).toList();
      final taken = deltas.entries.where((e) => e.value < 0).toList();
      if (given.length > 1 || taken.length > 1) continue;
      if (given.isEmpty && taken.isEmpty) continue;
      if (given.isNotEmpty &&
          taken.isNotEmpty &&
          given.single.value != -taken.single.value) {
        continue;
      }
      moves.add(
        MoneyMove(
          batch: batch.id,
          label: batch.label,
          month: month,
          from: taken.firstOrNull?.key,
          to: given.firstOrNull?.key,
          amount: given.firstOrNull?.value ?? -taken.single.value,
          at: DateTime.fromMillisecondsSinceEpoch(
            Hlc.parse(ops.first.id).millis,
          ),
          order: ops.first.id,
        ),
      );
    }
    return moves..sort((a, b) => b.order.compareTo(a.order));
  }

  /// Gives back the money of [move], from what the categories hold now,
  /// and takes the move off [moves]. A single action.
  Future<void> revertMove(MoneyMove move) async {
    final held = {
      for (final a in await (_db.select(
        _db.assignments,
      )..where((a) => a.month.equals(move.month.key))).get())
        a.categoryId: a.amount,
    };
    await _journal.revert(move.batch, l10n.journalUndone(move.label), [
      if (move.to case final to?)
        ..._assignmentOf(to, move.month, (held[to] ?? 0) - move.amount),
      if (move.from case final from?)
        ..._assignmentOf(from, move.month, (held[from] ?? 0) + move.amount),
    ]);
  }

  Future<void> setCategoryNote(CategoryRow category, String note) async {
    final text = note.trim().isEmpty ? null : note;
    if (category.note == text) return;
    await _journal.commit(l10n.journalNote(category.name), [
      Change('categories', category.id, 'note', text),
    ]);
  }

  Future<void> setMonthNote(
    Month month,
    String note, {
    required String label,
  }) async {
    final text = note.trim().isEmpty ? null : note;
    final held = await (_db.select(
      _db.monthNotes,
    )..where((n) => n.id.equals(month.key))).getSingleOrNull();
    if (held?.note == text) return;
    await _journal.commit(label, [
      Change('month_notes', month.key, 'note', text),
    ]);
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
    await _journal.commit(l10n.journalMove(to?.name ?? l10n.journalToAssign), [
      if (from != null)
        ..._assignment(from, month, (assigned[from.id] ?? 0) - amount),
      if (to != null)
        ..._assignment(to, month, (assigned[to.id] ?? 0) + amount),
    ]);
  }

  Future<String> createGroup(String name, {required int position}) async {
    final id = _uuid.v4();
    await _journal.commit(l10n.journalCreate(name), [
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
    await _journal.commit(l10n.journalCreate(name), [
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
    LoanTerms? loan,
  }) async {
    final id = _uuid.v4();
    final opening = _uuid.v4();
    await _journal.commit(l10n.journalNewAccount(name), [
      if (kind == 'credit') ...await _cardCategories([(id, name)]),
      Change('accounts', id, 'deleted', false),
      Change('accounts', id, 'name', name),
      Change('accounts', id, 'kind', kind),
      if (type != null) Change('accounts', id, 'type', type),
      if (loan != null) ..._loanTerms(id, loan, today ?? DateTime.now()),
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
        // The balance is the one the bank shows today: already cleared.
        Change('transactions', opening, 'cleared', true),
      ],
    ]);
    return id;
  }

  /// Renames [account], and the category its bill is paid from unless the
  /// user gave that one a name of its own.
  Future<void> renameAccount(AccountRow account, String name) async {
    if (name.isEmpty || name == account.name) return;
    final card =
        await (_db.select(_db.categories)..where(
              (c) =>
                  c.accountId.equals(account.id) &
                  c.name.equals(account.name) &
                  c.deleted.equals(false),
            ))
            .get();
    await _journal.commit(l10n.journalRename(account.name), [
      Change('accounts', account.id, 'name', name),
      for (final c in card) Change('categories', c.id, 'name', name),
    ]);
  }

  static List<Change> _loanTerms(String id, LoanTerms terms, DateTime today) {
    int? kept(int? value) => value == 0 ? null : value;
    final rate = kept(terms.rate);
    final insurance = kept(terms.insurance);
    final other = kept(terms.other);
    final none = rate == null && insurance == null && other == null;
    return [
      Change('accounts', id, 'loan_rate', rate),
      Change('accounts', id, 'loan_insurance', insurance),
      Change('accounts', id, 'loan_other', other),
      Change('accounts', id, 'loan_from', none ? null : Month.of(today).key),
    ];
  }

  /// Sets what the loan [account] is charged from the month of [today] on.
  /// The months before are charged first, on the terms they ran under.
  Future<void> setLoanTerms(
    AccountRow account,
    LoanTerms terms, {
    required DateTime today,
  }) async {
    await enterLoanCharges(today);
    await _journal.commit(
      l10n.journalLoanTerms(account.name),
      _loanTerms(account.id, terms, today),
    );
    await enterLoanCharges(today);
  }

  /// Writes the interest, the insurance and the other charges of the loans
  /// paid up to [today], as a single action. Returns how many: none while
  /// [halfMerged].
  Future<int> enterLoanCharges(DateTime today) async {
    final loans = await (_db.select(
      _db.accounts,
    )..where((a) => a.loanFrom.isNotNull() & a.deleted.equals(false))).get();
    if (loans.isEmpty || await halfMerged()) return 0;
    final rows = await _db.select(_db.transactions).get();
    final scheduled = await _db.select(_db.scheduledTransactions).get();
    final charges = [
      for (final a in loans)
        ...loanCharges(a, rows, today, scheduled: scheduled),
    ];
    if (charges.isEmpty) return 0;
    await _journal.commit(l10n.journalLoanCharges, [
      for (final c in charges)
        for (final change in [
          Change('transactions', c.id, 'deleted', false),
          Change('transactions', c.id, 'account_id', c.accountId),
          Change('transactions', c.id, 'date', c.date),
          Change('transactions', c.id, 'amount', c.amount),
          Change('transactions', c.id, 'payee', c.payee),
          Change('transactions', c.id, 'cleared', true),
        ])
          change.asInitial(),
    ]);
    return charges.length;
  }

  /// Deletes [account] along with its transactions and the scheduled ones
  /// that would come in or out of it, as a single action.
  Future<void> deleteAccount(AccountRow account) async => _journal.commit(
    l10n.journalDelete(account.name),
    await _deletion(account),
  );

  Future<List<Change>> _deletion(AccountRow account) async {
    final transactions =
        await (_db.select(_db.transactions)..where(
              (t) => t.accountId.equals(account.id) & t.deleted.equals(false),
            ))
            .get();
    final scheduled =
        await (_db.select(_db.scheduledTransactions)..where(
              (s) =>
                  (s.accountId.equals(account.id) |
                      s.transferAccountId.equals(account.id)) &
                  s.deleted.equals(false),
            ))
            .get();
    final card =
        await (_db.select(_db.categories)..where(
              (c) => c.accountId.equals(account.id) & c.deleted.equals(false),
            ))
            .get();
    final rules =
        await (_db.select(_db.payeeRules)..where(
              (r) => r.accountId.equals(account.id) & r.deleted.equals(false),
            ))
            .get();
    return [
      for (final t in transactions)
        Change('transactions', t.id, 'deleted', true),
      for (final s in scheduled) Change(_scheduled, s.id, 'deleted', true),
      for (final c in card) Change('categories', c.id, 'deleted', true),
      for (final r in rules) Change(_rules, r.id, 'deleted', true),
      Change('accounts', account.id, 'deleted', true),
    ];
  }

  /// The changes that give each credit account of [accounts], by id and
  /// name, the category its bill is paid from, in the group of card
  /// payments: the one already holding such categories, else the one named
  /// [cardGroupName], else a new one at the end.
  // Fixed ids, not random ones: two paired devices that each add the payment
  // category of the same card, or the group that holds them, write the same
  // rows, and their journals merge into one category instead of two.
  static String cardCategoryId(String account) => 'card-$account';

  Future<List<Change>> _cardCategories(List<(String, String)> accounts) async {
    if (accounts.isEmpty) return const [];
    final groups = [
      for (final g in await _db.select(_db.categoryGroups).get())
        if (!g.deleted) g,
    ];
    final categories = [
      for (final c in await _db.select(_db.categories).get())
        if (!c.deleted) c,
    ];
    final live = {for (final g in groups) g.id};
    final changes = <Change>[];
    var group =
        categories
            .where((c) => c.accountId != null && live.contains(c.groupId))
            .firstOrNull
            ?.groupId ??
        groups.where((g) => g.name == cardGroupName).firstOrNull?.id;
    if (group == null) {
      group = cardGroupId;
      changes.addAll([
        Change('category_groups', group, 'deleted', false),
        Change('category_groups', group, 'name', cardGroupName),
        Change(
          'category_groups',
          group,
          'position',
          groups.fold(-1, (top, g) => g.position > top ? g.position : top) + 1,
        ),
      ]);
    }
    var position =
        categories
            .where((c) => c.groupId == group)
            .fold(-1, (top, c) => c.position > top ? c.position : top) +
        1;
    for (final (account, name) in accounts) {
      final id = cardCategoryId(account);
      changes.addAll([
        Change('categories', id, 'deleted', false),
        Change('categories', id, 'name', name),
        Change('categories', id, 'group_id', group),
        Change('categories', id, 'position', position++),
        Change('categories', id, 'account_id', account),
      ]);
    }
    return changes;
  }

  /// Gives the credit accounts that have none, such as those of a budget
  /// from before card payment categories, the category their bill is paid
  /// from, as a single action. Returns how many were created: none while
  /// [halfMerged].
  Future<int> ensureCardCategories() async {
    if (await halfMerged()) return 0;
    final paid = {
      for (final c in await _db.select(_db.categories).get())
        if (!c.deleted && c.accountId != null) c.accountId,
    };
    final missing = [
      for (final a in await _db.select(_db.accounts).get())
        if (!a.deleted && a.kind == 'credit' && !paid.contains(a.id))
          (a.id, a.name),
    ];
    if (missing.isEmpty) return 0;
    await _journal.commit(
      l10n.storedCardPayments,
      await _cardCategories(missing),
    );
    return missing.length;
  }

  Future<void> renameGroup(GroupRow group, String name) {
    return _journal.commit(l10n.journalRename(groupLabel(group)), [
      Change('category_groups', group.id, 'name', name),
    ]);
  }

  Future<void> renameCategory(CategoryRow category, String name) {
    return _journal.commit(l10n.journalRename(category.name), [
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
    int? every,
    bool refill = false,
    bool repeat = false,
    String? snoozed,
  }) async {
    final fields = <String, (Object?, Object?)>{
      'goal_kind': (category.goalKind, kind),
      'goal_amount': (category.goalAmount, kind == null ? null : amount),
      'goal_day': (category.goalDay, kind == null ? null : day),
      'goal_month': (category.goalMonth, kind == null ? null : month),
      'goal_every': (category.goalEvery, kind == 'yearly' ? every : null),
      'goal_refill': (
        category.goalRefill,
        (kind == 'monthly' || kind == 'yearly') && refill,
      ),
      'goal_repeat': (category.goalRepeat, kind == 'target' ? repeat : false),
      'goal_snoozed': (category.goalSnoozed, kind == null ? null : snoozed),
    };
    final changes = [
      for (final MapEntry(key: field, value: (held, wanted)) in fields.entries)
        if (held != wanted) Change('categories', category.id, field, wanted),
    ];
    if (changes.isEmpty) return;
    await _journal.commit(
      kind == null
          ? l10n.journalDeleteGoal(category.name)
          : l10n.journalGoal(category.name),
      changes,
    );
  }

  Future<void> deleteCategory(CategoryRow category) {
    return _journal.commit(l10n.journalDelete(category.name), [
      Change('categories', category.id, 'deleted', true),
    ]);
  }

  /// Deletes [group] and the [categories] it holds, as a single action.
  Future<void> deleteGroup(GroupRow group, List<CategoryRow> categories) {
    return _journal.commit(l10n.journalDelete(groupLabel(group)), [
      for (final category in categories)
        Change('categories', category.id, 'deleted', true),
      Change('category_groups', group.id, 'deleted', true),
    ]);
  }

  /// The name its settings give the budget; null when they give none.
  Future<String?> name() async =>
      readSettings(await _db.select(_db.budgetSettings).get()).name;

  /// True on a device that has never held a budget: nothing was ever written
  /// and the first-launch setup was not completed. A device that joined
  /// another waits for that one's budget: setting up a second one would mix
  /// the two.
  Future<bool> needsSetup() async {
    final done = await (_db.select(
      _db.meta,
    )..where((m) => m.key.equals(_setupKey))).getSingleOrNull();
    if (done != null || await _isPaired()) return false;
    final op = await (_db.select(_db.ops)..limit(1)).getSingleOrNull();
    return op == null;
  }

  /// The ids of the devices paired with this budget.
  Future<List<String>> pairedDevices() async => [
    for (final m in await (_db.select(
      _db.meta,
    )..where((m) => m.key.like('$peerKey%'))).get())
      m.key.substring(peerKey.length),
  ];

  Future<bool> _isPaired() async =>
      await (_db.select(_db.meta)
            ..where((m) => m.key.like('$peerKey%'))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  /// Whether an exchange with a paired device stopped before it brought
  /// everything. What the app does on its own waits for the rest: it would
  /// take for undone what the missing operations say was done, and its own,
  /// more recent, would win over the edits among them.
  Future<bool> halfMerged() async => await _meta(_halfMergedKey) != null;

  Future<void> setHalfMerged(bool half) async {
    if (half == await halfMerged()) return;
    if (half) return _setMeta(_halfMergedKey, 'true');
    await (_db.delete(
      _db.meta,
    )..where((m) => m.key.equals(_halfMergedKey))).go();
  }

  /// Clears the opening balances earlier versions left uncleared: an opening
  /// balance is what the bank showed, and the cleared balance falls short of
  /// the bank's without it. On an account reconciled on or after its date it
  /// is locked too, as that reconciliation would have locked it: the bank's
  /// balance checked then already held it. A reconciliation adjustment made
  /// up for the missing opening stays: it is the user's, and the next
  /// reconciliation shows the gap it leaves.
  ///
  /// The app's own repair, not an action that undo offers. The first time on
  /// a database it takes every uncleared opening that no device repaired
  /// yet. After that, only those nobody ever cleared or uncleared, which
  /// arrive from a paired device: an opening the user unclears stays so.
  /// Every device writes the same values. A device without a budget yet
  /// waits for one, which may come from a device that never ran it.
  Future<void> clearOpenings() {
    return _db.transaction(() async {
      if (await halfMerged()) return;
      if (await (_db.select(_db.ops)..limit(1)).getSingleOrNull() == null) {
        return;
      }
      final again = await _meta(_openingsKey) != null;
      final openings =
          await (_db.select(_db.transactions)..where(
                (t) =>
                    t.payee.equals(openingPayee) &
                    t.deleted.equals(false) &
                    t.cleared.equals(false),
              ))
              .get();
      final settled = {
        for (final op
            in await (_db.select(_db.ops)..where(
                  (o) => again
                      ? o.entity.equals('transactions') &
                            o.row.isIn([for (final t in openings) t.id]) &
                            o.field.equals('cleared')
                      : o.batch.equals(_openingsKey),
                ))
                .get())
          op.row,
      };
      final reconciledOn = {
        for (final a in await _db.select(_db.accounts).get())
          a.id: a.reconciledOn,
      };
      await _journal.commitSilently(_openingsKey, [
        for (final t in openings)
          if (!settled.contains(t.id)) ...[
            Change('transactions', t.id, 'cleared', true),
            if (_lockedOpening(reconciledOn[t.accountId], t.date))
              Change('transactions', t.id, 'reconciled', true),
          ],
      ]);
      await openingsCleared();
    });
  }

  /// Records that the openings of this database went through the first
  /// [clearOpenings], here or on the device they come from.
  Future<void> openingsCleared() => _setMeta(_openingsKey, 'done');

  /// Whether an opening balance dated [date] on an account last reconciled
  /// on [reconciledOn] was in the bank's balance that reconciliation checked.
  static bool _lockedOpening(String? reconciledOn, String? date) =>
      reconciledOn != null && date != null && date.compareTo(reconciledOn) <= 0;

  /// [tables] of a backup written before [backupVersion] 2, with its opening
  /// balances cleared as [clearOpenings] would have cleared them: restoring
  /// it after that repair ran once would bring them back uncleared for good.
  static Map _withOpeningsCleared(Map tables) {
    bool yes(Object? value) => value == true || value == 1;
    List<Map> rows(String table) =>
        (tables[table] as List? ?? const []).cast<Map>();
    final reconciledOn = {
      for (final a in rows('accounts')) a['id']: a['reconciled_on'] as String?,
    };
    return {
      ...tables,
      'transactions': [
        for (final t in rows('transactions'))
          if (t['payee'] == openingPayee &&
              !yes(t['deleted']) &&
              !yes(t['cleared']))
            {
              ...t,
              'cleared': true,
              if (_lockedOpening(
                reconciledOn[t['account_id']],
                t['date'] as String?,
              ))
                'reconciled': true,
            }
          else
            t,
      ],
    };
  }

  /// Ends the first-launch setup, creating the starter [groups] in order
  /// and recording the budget [settings], by [SettingKey], in one action.
  Future<void> finishSetup(
    List<String> groups, {
    Map<String, String> settings = const {},
  }) async {
    final changes = <Change>[
      for (final MapEntry(:key, :value) in settings.entries)
        Change(_settings, key, 'value', value),
    ];
    for (final (position, name) in groups.indexed) {
      final id = _uuid.v4();
      changes.addAll([
        Change('category_groups', id, 'deleted', false),
        Change('category_groups', id, 'name', name),
        Change('category_groups', id, 'position', position),
      ]);
    }
    if (changes.isNotEmpty) {
      await _journal.commit(l10n.journalCreateBudget, changes);
    }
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
    final changes = await _transactionChanges(id, input, existing);
    if (changes.isEmpty) return id;
    final what = input.payee.isEmpty
        ? l10n.journalTheTransaction
        : payeeLabel(input.payee);
    await _journal.commit(
      existing == null
          ? l10n.journalTransaction(payeeLabel(input.payee))
          : l10n.journalEdit(what),
      changes,
    );
    return id;
  }

  /// The changes that record [input] as transaction [id], along with the
  /// other half of a transfer, created as [mirrorId] when given.
  ///
  /// [existing] is the transaction as the user saw it: only what they changed
  /// is written, over what another device may have made of it since. The other
  /// half then follows what the transaction holds once saved.
  Future<List<Change>> _transactionChanges(
    String id,
    TransactionInput input,
    TransactionRow? existing, {
    String? mirrorId,
  }) async {
    final accounts = await _db.select(_db.accounts).get();
    AccountRow? account(String? id) =>
        accounts.where((a) => a.id == id).firstOrNull;
    final other = account(input.transferAccountId);
    final now = existing == null ? null : await _transaction(id);
    final seenMirror = await _transaction(existing?.transferId);
    final otherId = other == null
        ? null
        : seenMirror?.id ?? now?.transferId ?? mirrorId ?? await _mirrorId(id);
    final split = input.categoryId != null || input.inflow || other != null
        ? const <SplitShare>[]
        : input.split ?? _keptShares(existing, input.amount);

    final changes = _changes(id, existing, deleted: now?.deleted, {
      'account_id': input.accountId,
      'date': input.date,
      'amount': input.amount,
      'payee': input.payee,
      'memo': input.memo,
      'category_id': split.isEmpty ? input.categoryId : null,
      'inflow': input.inflow,
      'split': encodeSplit(split),
      if (input.flag case final flag?) 'flag': flag.color,
      // A reconciled transaction was checked cleared against the bank.
      'cleared': (existing?.reconciled ?? false) || input.cleared,
      'transfer_id': otherId,
      if (existing == null && input.pending) 'pending': true,
      if (existing == null && input.bankLabel.isNotEmpty)
        'bank_label': input.bankLabel,
    });
    final saved = {
      ...?_fieldsOf(now),
      for (final c in changes) c.field: c.value,
    };
    final amount = saved['amount']! as int;
    final linkedId = saved['transfer_id'] as String?;
    final linked = await _transaction(linkedId);
    final otherAccount = other ?? account(linked?.accountId);
    if (linkedId != null && otherAccount != null) {
      final tracked =
          account(saved['account_id'] as String?)?.kind == 'tracking';
      changes.addAll(
        _changes(linkedId, linked, {
          'account_id': otherAccount.id,
          'date': saved['date'],
          'amount': -amount,
          'payee': saved['payee'],
          'memo': saved['memo'],
          'category_id': null,
          // Between two accounts of the budget a transfer changes nothing.
          // Coming from an account the budget does not see, it is money to
          // assign.
          'inflow': tracked && otherAccount.kind != 'tracking' && amount < 0,
          'cleared': linked?.cleared ?? false,
          'transfer_id': id,
        }),
      );
    } else {
      final shares = decodeSplit(saved['split'] as String?);
      if (sharedOut(shares, amount) case final fixed?) {
        changes
          ..removeWhere((c) => c.field == 'split')
          ..add(Change('transactions', id, 'split', encodeSplit(fixed)));
      }
    }
    for (final gone in {seenMirror?.id, now?.transferId}) {
      if (gone == null || gone == linkedId) continue;
      if ((await _transaction(gone))?.deleted == false) {
        changes.add(Change('transactions', gone, 'deleted', true));
      }
    }
    return changes;
  }

  /// Puts back together the transactions that two devices changed apart
  /// before they synced, where taking the latest of each field does not make
  /// a whole: the halves of a transfer live and die together, with opposite
  /// amounts, and the shares of a split add up to its amount. Between two
  /// accounts of the budget, a transfer has no category.
  ///
  /// The app's own repair, not an action that undo offers. Every device works
  /// the same changes out of the same operations. Waits while [halfMerged].
  Future<void> mendTransactions() => _db.transaction(() async {
    if (await halfMerged()) return;
    final rows = {
      for (final t in await _db.select(_db.transactions).get()) t.id: t,
    };
    final accounts = await _db.select(_db.accounts).get();
    final budgeted = {
      for (final a in accounts)
        if (!a.deleted && a.kind != 'tracking') a.id,
    };
    final closed = {
      for (final a in accounts)
        if (a.deleted) a.id,
    };
    final changes = <Change>[];
    void set(String id, String field, Object? value) =>
        changes.add(Change('transactions', id, field, value));

    for (final t in rows.values) {
      final other = rows[t.transferId];
      // Deleting an account leaves the other half of its transfers.
      if (other == null ||
          closed.contains(t.accountId) ||
          closed.contains(other.accountId)) {
        if (!t.deleted) {
          if (sharedOut(t.splitShares, t.amount) case final fixed?) {
            set(t.id, 'split', encodeSplit(fixed));
          }
        }
        continue;
      }
      if (other.transferId != t.id) {
        if (!t.deleted && await _journal.held(other.id, t.id)) {
          set(t.id, 'deleted', true);
        }
        continue;
      }
      // Each pair once.
      if (t.id.compareTo(other.id) > 0) continue;
      if (t.deleted && other.deleted) continue;
      if (t.deleted != other.deleted) {
        final (dead, live) = t.deleted ? (t, other) : (other, t);
        // Undoing its creation left nothing of the dead half to bring back.
        if (dead.accountId == null ||
            await _journal.lastSet(dead.id, live.id) == dead.id) {
          set(live.id, 'deleted', true);
          continue;
        }
        set(dead.id, 'deleted', false);
      }
      if (t.amount != -other.amount) {
        final first = await _journal.older(t.id, other.id);
        final (origin, follows) = first == t.id ? (t, other) : (other, t);
        set(follows.id, 'amount', -origin.amount);
      }
      if (budgeted.contains(t.accountId) &&
          budgeted.contains(other.accountId)) {
        for (final half in [t, other]) {
          if (half.categoryId != null) set(half.id, 'category_id', null);
          if (half.split != null) set(half.id, 'split', null);
          if (half.inflow) set(half.id, 'inflow', false);
        }
      }
    }
    if (changes.isNotEmpty) {
      await _journal.commitSilently('transactions_mended', changes);
    }
  });

  /// The id of a new other half for transaction [id]: the same on two
  /// devices that each make a transfer of it, unless it had one before.
  Future<String> _mirrorId(String id) async {
    final shared = '$id|virement';
    return await _transaction(shared) == null ? shared : _uuid.v4();
  }

  /// The shares of [existing], the last one taking what [amount] changes.
  static List<SplitShare> _keptShares(TransactionRow? existing, int amount) {
    final shares = existing?.splitShares ?? const <SplitShare>[];
    return sharedOut(shares, amount) ?? shares;
  }

  static const _scheduled = 'scheduled_transactions';
  static const _rules = 'payee_rules';

  /// Records [input] as a transaction to come on its date, repeated
  /// [every] so often, or as the new content of [existing]. Occurrences
  /// already due on [today] are entered at once. A single action.
  Future<String> saveScheduled(
    TransactionInput input, {
    Repeat? every,
    ScheduledRow? existing,
    required DateTime today,
  }) async {
    final id = existing?.id ?? _uuid.v4();
    // Keeping the date keeps the day the repetition was set on, which a
    // short month may have moved the date away from.
    final day = existing != null && existing.date == input.date
        ? existing.day
        : parseDay(input.date).day;
    final row = ScheduledRow(
      id: id,
      accountId: input.accountId,
      date: input.date,
      payee: input.payee,
      memo: input.memo,
      amount: input.amount,
      categoryId: input.categoryId,
      inflow: input.inflow,
      transferAccountId: input.transferAccountId,
      every: every?.name,
      day: day,
      split:
          input.categoryId != null ||
              input.inflow ||
              input.transferAccountId != null
          ? null
          : encodeSplit(input.split ?? existing?.splitShares ?? const []),
      flag: input.flag == null ? existing?.flag : input.flag!.color,
      deleted: false,
    );
    final held = existing?.toJson();
    final wanted = row.toJson();
    final changes = [
      if (existing == null || existing.deleted)
        Change(_scheduled, id, 'deleted', false),
      for (final (field, column) in const [
        ('account_id', 'accountId'),
        ('date', 'date'),
        ('payee', 'payee'),
        ('memo', 'memo'),
        ('amount', 'amount'),
        ('category_id', 'categoryId'),
        ('inflow', 'inflow'),
        ('transfer_account_id', 'transferAccountId'),
        ('every', 'every'),
        ('day', 'day'),
        ('split', 'split'),
        ('flag', 'flag'),
      ])
        if (held == null || held[column] != wanted[column])
          Change(_scheduled, id, field, wanted[column]),
      ...(await _catchUp(row, today)).$2,
    ];
    if (changes.isEmpty) return id;
    final what = input.payee.isEmpty
        ? l10n.journalTheTransaction
        : payeeLabel(input.payee);
    await _journal.commit(
      existing == null
          ? l10n.journalScheduled(payeeLabel(input.payee))
          : l10n.journalEditScheduled(what),
      changes,
    );
    return id;
  }

  Future<void> deleteScheduled(ScheduledRow scheduled) {
    return _journal.commit(l10n.journalDelete(_plannedName(scheduled)), [
      Change(_scheduled, scheduled.id, 'deleted', true),
    ]);
  }

  /// Enters the next occurrence of each of [scheduled] now, dated [today],
  /// and moves each on to the occurrence after. A single action.
  Future<void> enterScheduled(
    List<ScheduledRow> scheduled, {
    required DateTime today,
  }) async {
    if (scheduled.isEmpty) return;
    final changes = <Change>[];
    for (final s in scheduled) {
      final due = parseDay(s.date!);
      changes
        ..addAll(await _occurrence(s, due, date: dayKey(today)))
        ..addAll(_moveOn(s, due));
    }
    await _journal.commit(
      scheduled.length == 1
          ? l10n.journalEnter(_plannedName(scheduled.single))
          : l10n.journalEnterMany(scheduled.length),
      changes,
    );
  }

  /// Lets the next occurrence of each of [scheduled] go by without entering
  /// it. A single action.
  Future<void> skipScheduled(List<ScheduledRow> scheduled) async {
    if (scheduled.isEmpty) return;
    await _journal.commit(
      scheduled.length == 1
          ? l10n.journalSkip(_plannedName(scheduled.single))
          : l10n.journalSkipMany(scheduled.length),
      [for (final s in scheduled) ..._moveOn(s, parseDay(s.date!))],
    );
  }

  /// Enters every occurrence that fell due by [today], each dated the day
  /// it fell due and not pointed, as a single action. Returns how many: none
  /// while [halfMerged].
  Future<int> enterDue(DateTime today) async {
    if (await halfMerged()) return 0;
    final rows =
        await (_db.select(_db.scheduledTransactions)..where(
              (s) =>
                  s.deleted.equals(false) &
                  s.date.isSmallerOrEqualValue(dayKey(today)),
            ))
            .get();
    final live = {
      for (final a in await _db.select(_db.accounts).get())
        if (!a.deleted) a.id,
    };
    var count = 0;
    final changes = <Change>[];
    late String only;
    for (final s in rows) {
      if (!live.contains(s.accountId)) continue;
      final (entered, due) = await _catchUp(s, today);
      count += entered;
      only = _plannedName(s);
      changes.addAll([
        for (final c in due) c.entity == 'transactions' ? c.asInitial() : c,
      ]);
    }
    if (count == 0) return 0;
    await _journal.commit(
      count == 1 ? l10n.journalEnter(only) : l10n.journalEnterMany(count),
      changes,
    );
    return count;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// The occurrences of [s] due by [today], as transactions, and the change
  /// that moves [s] past them.
  Future<(int, List<Change>)> _catchUp(ScheduledRow s, DateTime today) async {
    final every = repeatOf(s.every);
    final changes = <Change>[];
    var count = 0;
    DateTime? last;
    for (
      DateTime? due = parseDay(s.date!);
      due != null && !due.isAfter(_day(today));
      due = nextOccurrence(due, every, day: s.day)
    ) {
      changes.addAll(await _occurrence(s, due, date: dayKey(due)));
      count++;
      last = due;
    }
    if (last == null) return (0, const <Change>[]);
    return (count, [...changes, ..._moveOn(s, last)]);
  }

  /// The transaction for the occurrence of [s] due on [due], dated [date].
  /// Its id comes from the occurrence, so that two devices entering the
  /// same one write the same transaction instead of two.
  Future<List<Change>> _occurrence(
    ScheduledRow s,
    DateTime due, {
    required String date,
  }) async {
    final id = '${s.id}|${dayKey(due)}';
    final existing = await _transaction(id);
    if (existing != null && !existing.deleted) return const [];
    final live = await _liveCategories();
    final shares = s.splitShares;
    // A category deleted since leaves the transaction to be filed. A share
    // cannot go without one, and the others alone would not add up to the
    // amount: one share lost drops the whole split.
    final split = shares.every((share) => live.contains(share.categoryId))
        ? shares
        : const <SplitShare>[];
    return _transactionChanges(
      id,
      TransactionInput(
        accountId: s.accountId!,
        date: date,
        amount: s.amount,
        payee: s.payee,
        memo: s.memo,
        categoryId: live.contains(s.categoryId) ? s.categoryId : null,
        inflow: s.inflow,
        transferAccountId: s.transferAccountId,
        split: split,
        flag: (color: s.flag),
      ),
      existing,
      mirrorId: '$id|virement',
    );
  }

  /// Moves [s] to the occurrence after [due], or deletes it when it does
  /// not repeat.
  List<Change> _moveOn(ScheduledRow s, DateTime due) {
    final next = nextOccurrence(due, repeatOf(s.every), day: s.day);
    return [
      next == null
          ? Change(_scheduled, s.id, 'deleted', true)
          : Change(_scheduled, s.id, 'date', dayKey(next)),
    ];
  }

  String _plannedName(ScheduledRow s) =>
      s.payee.isEmpty ? l10n.journalTheScheduled : payeeLabel(s.payee);

  Future<TransactionRow?> _transaction(String? id) async {
    if (id == null) return null;
    return (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  static Map<String, Object?>? _fieldsOf(TransactionRow? row) => row == null
      ? null
      : {
          'account_id': row.accountId,
          'date': row.date,
          'amount': row.amount,
          'payee': row.payee,
          'memo': row.memo,
          'category_id': row.categoryId,
          'inflow': row.inflow,
          'cleared': row.cleared,
          'transfer_id': row.transferId,
          'split': row.split,
          'flag': row.flag,
        };

  /// The changes that bring transaction [id] to [fields], leaving out the
  /// fields [old] already holds: the journal would record them all the same.
  /// [deleted] says whether it is deleted now, when [old] may be out of date.
  List<Change> _changes(
    String id,
    TransactionRow? old,
    Map<String, Object?> fields, {
    bool? deleted,
  }) {
    final held = _fieldsOf(old) ?? const <String, Object?>{};
    return [
      if (deleted ?? old?.deleted ?? true)
        Change('transactions', id, 'deleted', false),
      for (final MapEntry(key: field, :value) in fields.entries)
        if (old == null || held[field] != value)
          Change('transactions', id, field, value),
    ];
  }

  /// A reconciled transaction stays cleared: it is left out.
  Future<void> setCleared(TransactionRow transaction, bool cleared) async {
    if (transaction.reconciled || transaction.cleared == cleared) return;
    await _journal.commit(l10n.journalClear(payeeLabel(transaction.payee)), [
      Change('transactions', transaction.id, 'cleared', cleared),
    ]);
  }

  /// Clears or unclears every one of [transactions] that can be, as a single
  /// action.
  Future<void> setClearedMany(
    List<TransactionRow> transactions,
    bool cleared,
  ) async {
    final moved = [
      for (final t in transactions)
        if (!t.reconciled && t.cleared != cleared) t,
    ];
    if (moved.isEmpty) return;
    await _journal.commit(
      moved.length == 1
          ? l10n.journalClear(_named(moved.single))
          : l10n.journalClearMany(moved.length),
      [for (final t in moved) Change('transactions', t.id, 'cleared', cleared)],
    );
  }

  /// Puts a marker of [color] on each of [transactions], or takes theirs off
  /// when it is null, as a single action. With [keep], a transaction that
  /// already carries a marker keeps its colour.
  Future<void> setFlag(
    List<TransactionRow> transactions,
    String? color, {
    bool keep = false,
  }) async {
    final changed = [
      for (final t in transactions)
        if (t.flag != color && !(keep && t.flag != null)) t,
    ];
    if (changed.isEmpty) return;
    await _journal.commit(
      switch ((color, changed)) {
        (null, [final only]) => l10n.journalUnflag(_named(only)),
        (null, _) => l10n.journalUnflagMany(changed.length),
        (_, [final only]) => l10n.journalFlag(_named(only)),
        _ => l10n.journalFlagMany(changed.length),
      },
      [for (final t in changed) Change('transactions', t.id, 'flag', color)],
    );
  }

  /// Files every one of [transactions] under [category], or under « à
  /// attribuer » when [inflow], as a single action. Transfers between two
  /// accounts keep no category and are left out.
  Future<void> categorizeMany(
    List<TransactionRow> transactions, {
    CategoryRow? category,
    bool inflow = false,
  }) async {
    final changes = [
      for (final t in transactions)
        if (t.transferId == null)
          ..._changes(t.id, t, {
            'category_id': category?.id,
            'inflow': inflow,
            'split': null,
          }),
    ];
    if (changes.isEmpty) return;
    final count = {for (final c in changes) c.row}.length;
    await _journal.commit(
      count == 1
          ? l10n.journalCategory(
              _named(transactions.firstWhere((t) => t.transferId == null)),
            )
          : l10n.journalCategoryMany(count),
      changes,
    );
  }

  /// Deletes [transactions], and the other half of the transfers among
  /// them, as a single action.
  Future<void> deleteTransactions(List<TransactionRow> transactions) async {
    if (transactions.isEmpty) return;
    final gone = {
      for (final t in transactions) ...[t.id, ?t.transferId],
    };
    await _journal.commit(
      transactions.length == 1
          ? l10n.journalDelete(_named(transactions.single))
          : l10n.journalDeleteMany(transactions.length),
      [for (final id in gone) Change('transactions', id, 'deleted', true)],
    );
  }

  /// Records a copy of [transaction], not cleared and without a marker, as
  /// a new transaction: the other half of a transfer is copied with it.
  Future<String> duplicateTransaction(TransactionRow transaction) async {
    final mirror = await _transaction(transaction.transferId);
    final id = _uuid.v4();
    final changes = await _transactionChanges(
      id,
      TransactionInput(
        accountId: transaction.accountId!,
        date: transaction.date!,
        amount: transaction.amount,
        payee: transaction.payee,
        memo: transaction.memo,
        categoryId: transaction.categoryId,
        inflow: transaction.inflow,
        transferAccountId: mirror?.accountId,
        split: transaction.splitShares,
      ),
      null,
    );
    await _journal.commit(l10n.journalDuplicate(_named(transaction)), changes);
    return id;
  }

  /// Locks every cleared transaction of [account] after the user checked its
  /// cleared balance against the bank's. A non-zero [adjustment] is first
  /// recorded as a cleared transaction, so that both balances agree. The
  /// account remembers [today] as its last reconciliation. A single action.
  Future<Reconciliation> reconcile(
    AccountRow account, {
    int adjustment = 0,
    required DateTime today,
  }) async {
    final cleared =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.accountId.equals(account.id) &
                  t.deleted.equals(false) &
                  t.cleared.equals(true) &
                  t.reconciled.equals(false),
            ))
            .get();
    // A bank line set aside as a duplicate counts nowhere: it is not locked.
    final (counted, _) = splitDuplicates(cleared);
    final adjustmentId = adjustment == 0 ? null : _uuid.v4();
    final locked = [for (final t in counted) t.id, ?adjustmentId];
    final batch = await _journal.commit(l10n.journalReconcile(account.name), [
      if (adjustmentId != null) ...[
        Change('transactions', adjustmentId, 'deleted', false),
        Change('transactions', adjustmentId, 'account_id', account.id),
        Change('transactions', adjustmentId, 'date', dayKey(today)),
        Change('transactions', adjustmentId, 'amount', adjustment),
        Change('transactions', adjustmentId, 'payee', adjustmentPayee),
        // On an account of the budget the gap is money that appeared or
        // vanished: it goes to « à attribuer », like an opening balance.
        Change(
          'transactions',
          adjustmentId,
          'inflow',
          account.kind != 'tracking',
        ),
        Change('transactions', adjustmentId, 'cleared', true),
      ],
      for (final id in locked) Change('transactions', id, 'reconciled', true),
      Change('accounts', account.id, 'reconciled_on', dayKey(today)),
    ]);
    return Reconciliation(
      batch: batch,
      account: account.id,
      locked: locked,
      adjustment: adjustmentId,
      previous: account.reconciledOn,
    );
  }

  /// Unlocks what [done] locked, takes its adjustment back out and gives the
  /// account its previous reconciliation date, as a single action. Actions
  /// taken since on other fields stay.
  Future<void> undoReconcile(Reconciliation done) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(done.account))).getSingle();
    await _journal.revert(done.batch, l10n.journalUndoneReconcile, [
      for (final id in done.locked)
        if (id != done.adjustment)
          Change('transactions', id, 'reconciled', false),
      if (done.adjustment case final id?)
        Change('transactions', id, 'deleted', true),
      Change('accounts', account.id, 'reconciled_on', done.previous),
    ]);
  }

  Future<void> setPinned(AccountRow account, bool pinned) async {
    if (account.pinned == pinned) return;
    await _journal.commit(
      pinned ? l10n.journalPin(account.name) : l10n.journalUnpin(account.name),
      [Change('accounts', account.id, 'pinned', pinned)],
    );
  }

  /// Folds [account] away from the lists on [today]. Its transactions stay
  /// where they are.
  Future<void> closeAccount(AccountRow account, {required DateTime today}) {
    return _journal.commit(l10n.journalClose(account.name), [
      Change('accounts', account.id, 'closed_on', dayKey(today)),
    ]);
  }

  Future<void> reopenAccount(AccountRow account) {
    return _journal.commit(l10n.journalReopen(account.name), [
      Change('accounts', account.id, 'closed_on', null),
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
      'split': null,
    });
    if (changes.isEmpty) return;
    await _journal.commit(l10n.journalCategory(_named(transaction)), changes);
  }

  /// Accepts bank [transactions] that were waiting for a review.
  Future<void> approve(List<TransactionRow> transactions) async {
    final waiting = transactions.where((t) => t.pending).toList();
    if (waiting.isEmpty) return;
    await _journal.commit(
      waiting.length == 1
          ? l10n.journalApprove(_named(waiting.first))
          : l10n.journalApproveMany(waiting.length),
      [for (final t in waiting) Change('transactions', t.id, 'pending', false)],
    );
  }

  /// Accepts the bank line [transaction] and makes its category the one of
  /// its payee, the payee whose rule caught it when it still carries its
  /// label: the next lines that look like it arrive filed. A single action.
  /// When no rule of the payee catches the line, it gets one on its label.
  Future<void> approveWithRule(TransactionRow transaction) async {
    final category = transaction.categoryId;
    if (!transaction.pending) return;
    if (category == null || transaction.payee.isEmpty) {
      return approve([transaction]);
    }
    final payees = await _payees();
    final rules = await _db.select(_db.payeeRules).get();
    final label = transaction.bankLabel;
    PayeeRuleRow? catches(Iterable<PayeeRuleRow> rules) => ruleFor(
      label,
      rules,
      amount: transaction.amount,
      accountId: transaction.accountId,
    );
    // A second payee whose rule has the same text would never win.
    final row =
        payees
            .where((p) => !p.deleted && p.name == transaction.payee)
            .firstOrNull ??
        (transaction.payee == label.trim()
            ? payeeFor(
                label,
                payees,
                rules,
                amount: transaction.amount,
                accountId: transaction.accountId,
              )
            : null);
    final payee = PayeeEntry(
      row?.name ?? transaction.payee,
      row: row,
      categoryId: row?.categoryId,
    );
    final (id, born) = await _payeeRow(payee);
    final own = [
      for (final r in rules)
        if (!r.deleted && r.payeeId == id) r,
    ];
    final text = _labelText(label);
    final (added, adding) = catches(own) != null || text == null
        ? (null, const <Change>[])
        : _newRule(id, _contains(text), rules);
    await _journal.commit(l10n.journalApprove(_named(transaction)), [
      Change('transactions', transaction.id, 'pending', false),
      ...born,
      if (row?.categoryId != category)
        Change('payees', id, 'category_id', category),
      ...adding,
      ...await _fileWaiting(
        id,
        payee.name,
        named: !_fromLabel(payee, born),
        categoryId: category,
        rules: [...rules, ?added],
      ),
    ]);
  }

  /// Shares [transaction] between the categories of [shares], which add up
  /// to its amount; shares of the same category become one. Fewer than two
  /// categories files it under the one left.
  Future<void> splitTransaction(
    TransactionRow transaction,
    List<SplitShare> shares,
  ) async {
    final merged = <String, int>{};
    for (final s in shares) {
      merged[s.categoryId] = (merged[s.categoryId] ?? 0) + s.amount;
    }
    final total = merged.values.fold(0, (sum, a) => sum + a);
    if (merged.isEmpty || total != transaction.amount) {
      throw ArgumentError.value(shares, 'shares', 'do not add up');
    }
    if (merged.length == 1) {
      final only = (await _db.select(_db.categories).get())
          .where((c) => c.id == merged.keys.single)
          .firstOrNull;
      return categorize(transaction, category: only);
    }
    final changes = _changes(transaction.id, transaction, {
      'category_id': null,
      'inflow': false,
      'split': encodeSplit([
        for (final MapEntry(:key, :value) in merged.entries)
          (categoryId: key, amount: value),
      ]),
    });
    if (changes.isEmpty) return;
    await _journal.commit(l10n.journalSplit(_named(transaction)), changes);
  }

  /// Throws away bank [transactions] the user does not want in the budget.
  Future<void> reject(List<TransactionRow> transactions) async {
    if (transactions.isEmpty) return;
    final gone = {
      for (final t in transactions) ...[t.id, ?t.transferId],
    };
    await _journal.commit(
      transactions.length == 1
          ? l10n.journalReject(_named(transactions.first))
          : l10n.journalRejectMany(transactions.length),
      [for (final id in gone) Change('transactions', id, 'deleted', true)],
    );
  }

  /// Keeps [entered], which the user typed, as the record of the bank line
  /// [bank]: it is now seen on the statement, and the bank line goes away.
  Future<void> mergeDuplicate(TransactionRow bank, TransactionRow entered) {
    return _journal.commit(l10n.journalMerge(_named(bank)), [
      if (!entered.cleared) Change('transactions', entered.id, 'cleared', true),
      if (entered.bankLabel != bank.bankLabel)
        Change('transactions', entered.id, 'bank_label', bank.bankLabel),
      if (bank.bankReference != null &&
          entered.bankReference != bank.bankReference)
        Change(
          'transactions',
          entered.id,
          'bank_reference',
          bank.bankReference,
        ),
      Change('transactions', bank.id, 'deleted', true),
    ]);
  }

  /// Brings the [rows] of a bank file into [account], as a single action:
  /// new lines become transactions, [pending] a review or not, and the lines
  /// the user had already entered by hand confirm those transactions. Returns
  /// how many were added and how many confirmed.
  ///
  /// A new line gets its id from what the bank says of it, so that two
  /// devices reading it before they sync add it once. Its reference alone
  /// would not do: some banks give the same one to several lines, and two
  /// devices would write different lines over each other. A line that
  /// confirms a transaction leaves that row deleted: a device that does not
  /// hold the transaction yet adds the line.
  Future<(int, int)> importStatement(
    AccountRow account,
    List<ImportRow> rows, {
    required bool pending,
  }) async {
    final fresh = rows.where((r) => r.status == LineStatus.fresh).toList();
    final matches = rows.where((r) => r.status == LineStatus.match).toList();
    final live = await _liveCategories();
    final changes = <Change>[];
    final deleted = {
      for (final t in await _db.select(_db.transactions).get()) t.id: t.deleted,
    };
    final met = <String>{};
    String lineId(StatementLine line) {
      final id = _sharedId([
        'bank line',
        account.id,
        line.reference,
        line.date,
        line.amount,
        line.label,
      ], taken: (id) => deleted[id] == false || met.contains(id));
      met.add(id);
      return id;
    }

    for (final row in matches) {
      final entered = row.entered!;
      final id = lineId(row.line);
      changes.addAll([
        if (!entered.cleared)
          Change('transactions', entered.id, 'cleared', true),
        Change('transactions', entered.id, 'bank_label', row.line.label),
        if (row.line.reference case final reference?)
          Change('transactions', entered.id, 'bank_reference', reference),
        if (!deleted.containsKey(id)) ...[
          Change('transactions', id, 'deleted', true),
          // Not a line the user rejected: it answers for no other.
          Change('transactions', id, 'bank_label', ''),
        ],
      ]);
    }
    for (final row in fresh) {
      final ImportRow(:line, :rule) = row;
      final id = lineId(line);
      final again = deleted.containsKey(id);
      final category = rule?.categoryId;
      final fields = {
        'deleted': false,
        'account_id': account.id,
        'date': line.date,
        'amount': line.amount,
        'payee': row.payee,
        if (line.memo.isNotEmpty) 'memo': line.memo,
        if (pending) 'pending': true,
        'bank_label': line.label,
        'bank_reference': ?line.reference,
        if (live.contains(category)) 'category_id': category,
      };
      changes.addAll([
        for (final MapEntry(key: field, :value) in {
          // A line deleted and brought in again keeps nothing of what the
          // user had made of it.
          if (again) ..._untouched,
          ...fields,
        }.entries)
          Change('transactions', id, field, value, initial: true),
      ]);
    }
    if (changes.isNotEmpty) {
      // Says what the end of the import said: lines added, lines merged
      // into what the user had entered.
      final added = fresh.length;
      final merged = matches.length;
      final what = [
        if (added > 0) l10n.journalImportAdded(added),
        if (merged > 0)
          added > 0
              ? l10n.journalImportAlsoMerged(merged)
              : l10n.journalImportMerged(merged),
      ].join(', ');
      // The undo button says « Annuler : » before it: no second colon.
      await _journal.commit(l10n.journalImport(account.name, what), changes);
    }
    return (fresh.length, matches.length);
  }

  /// What a transaction holds before anyone writes it.
  static const _untouched = <String, Object?>{
    'memo': '',
    'category_id': null,
    'inflow': false,
    'cleared': false,
    'transfer_id': null,
    'pending': false,
    'reconciled': false,
    'flag': null,
    'split': null,
    'bank_reference': null,
  };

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

  String _named(TransactionRow transaction) => transaction.payee.isEmpty
      ? l10n.journalTheTransaction
      : payeeLabel(transaction.payee);

  /// Deletes [transaction] and, for a transfer, its other half.
  Future<void> deleteTransaction(TransactionRow transaction) {
    final mirror = transaction.transferId;
    return _journal.commit(l10n.journalDelete(payeeLabel(transaction.payee)), [
      Change('transactions', transaction.id, 'deleted', true),
      if (mirror != null) Change('transactions', mirror, 'deleted', true),
    ]);
  }

  Future<Set<String>> _liveCategories() async => {
    for (final c in await _db.select(_db.categories).get())
      if (!c.deleted) c.id,
  };

  static const _settings = 'budget_settings';

  /// Sets the budget setting [key], shared by every device, to [value];
  /// null brings it back to its default.
  Future<void> setSetting(String key, String? value, {required String label}) {
    return _journal.commit(label, [Change(_settings, key, 'value', value)]);
  }

  /// Names the marker of [color]; an empty [name] gives it back its colour's
  /// name.
  Future<void> setFlagName(String color, String name) {
    final text = name.trim();
    return setSetting(
      SettingKey.flagName(color),
      text.isEmpty ? null : text,
      label: l10n.journalFlagName,
    );
  }

  Future<void> setCategoryHidden(CategoryRow category, bool hidden) {
    return _journal.commit(
      hidden
          ? l10n.journalHide(category.name)
          : l10n.journalShow(category.name),
      [Change('categories', category.id, 'hidden', hidden)],
    );
  }

  /// Puts [category] at the end of [group].
  Future<void> moveCategory(CategoryRow category, GroupRow group) async {
    if (category.groupId == group.id) return;
    final last = (await _db.select(_db.categories).get())
        .where((c) => c.groupId == group.id && !c.deleted)
        .fold(-1, (max, c) => c.position > max ? c.position : max);
    await _journal.commit(
      l10n.journalMoveCategory(category.name, groupLabel(group)),
      [
        Change('categories', category.id, 'group_id', group.id),
        Change('categories', category.id, 'position', last + 1),
      ],
    );
  }

  /// Gives the categories of one group the order of [ordered].
  Future<void> reorderCategories(List<CategoryRow> ordered) async {
    final changes = [
      for (final (i, c) in ordered.indexed)
        if (c.position != i) Change('categories', c.id, 'position', i),
    ];
    if (changes.isEmpty) return;
    await _journal.commit(l10n.journalCategoryOrder, changes);
  }

  /// Gives the groups the order of [ordered].
  Future<void> reorderGroups(List<GroupRow> ordered) async {
    final changes = [
      for (final (i, g) in ordered.indexed)
        if (g.position != i) Change('category_groups', g.id, 'position', i),
    ];
    if (changes.isEmpty) return;
    await _journal.commit(l10n.journalGroupOrder, changes);
  }

  /// The row of [payee], and the changes that create it when it has none.
  /// Unless the user just [named] it, a payee the bank named stays one.
  Future<(String, List<Change>)> _payeeRow(
    PayeeEntry payee, {
    bool named = false,
  }) async {
    final row = payee.row;
    if (row != null) return (row.id, const <Change>[]);
    return _newPayee(
      payee.name,
      fromLabel: !named && await _labelOf(payee.name) != null,
    );
  }

  /// A row for the payee [name], and the changes that create it: the same
  /// one on two devices that each set something for that payee.
  Future<(String, List<Change>)> _newPayee(
    String name, {
    required bool fromLabel,
  }) async {
    final held = {for (final p in await _payees()) p.id: p};
    final id = _sharedId([
      'payee',
      name,
    ], taken: (id) => held[id]?.deleted == false);
    final again = held.containsKey(id);
    return (
      id,
      [
        Change('payees', id, 'deleted', false),
        Change('payees', id, 'name', name),
        if (fromLabel || again) Change('payees', id, 'from_label', fromLabel),
        if (again) ...[
          Change('payees', id, 'category_id', null),
          Change('payees', id, 'label_contains', null),
          Change('payees', id, 'suggest', true),
        ],
      ],
    );
  }

  /// Whether [payee], whose row [born] creates when it has none, keeps the
  /// name the bank gave it.
  static bool _fromLabel(PayeeEntry payee, List<Change> born) =>
      payee.row?.fromLabel ??
      born.any((c) => c.field == 'from_label' && c.value == true);

  /// The bank label [name] was taken from, when a transaction that carries
  /// it came from the bank under that label.
  Future<String?> _labelOf(String name) async {
    if (name.isEmpty) return null;
    final lines =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.payee.equals(name) &
                  t.deleted.equals(false) &
                  t.bankLabel.equals('').not(),
            ))
            .get();
    return lines
        .map((t) => t.bankLabel)
        .where((l) => l.trim() == name)
        .firstOrNull;
  }

  /// The text a rule looks for in [label]: its core, without the card
  /// prefix or the date.
  static String? _labelText(String label) {
    final core = ruleTextOf(label).trim();
    if (core.isNotEmpty) return core;
    final whole = label.trim().toUpperCase();
    return whole.isEmpty ? null : whole;
  }

  /// The rule a payee the bank named [name] gets when the user names it: the
  /// next lines with that label arrive under the new name.
  Future<String?> _labelRule(String name) async {
    final label = await _labelOf(name);
    return label == null ? null : _labelText(label);
  }

  static RuleDraft _contains(String text) => (
    kind: RuleKind.contains,
    pattern: text,
    accountId: null,
    amountMin: null,
    amountMax: null,
  );

  static PayeeRuleRow _ruleOf(String id, String payeeId, RuleDraft draft) =>
      PayeeRuleRow(
        id: id,
        payeeId: payeeId,
        kind: draft.kind.name,
        pattern: draft.pattern.trim(),
        accountId: draft.accountId,
        amountMin: draft.amountMin,
        amountMax: draft.amountMax,
        deleted: false,
      );

  /// The rule [draft] makes for [payeeId], and the changes that create it:
  /// the same one on two devices that each make it. [rules] holds every
  /// rule, deleted ones included.
  static (PayeeRuleRow, List<Change>) _newRule(
    String payeeId,
    RuleDraft draft,
    List<PayeeRuleRow> rules,
  ) {
    final held = {for (final r in rules) r.id: r};
    final id = _sharedId([
      'rule',
      payeeId,
      draft.kind.name,
      draft.pattern.trim(),
      draft.accountId,
      draft.amountMin,
      draft.amountMax,
    ], taken: (id) => held[id]?.deleted == false);
    final rule = _ruleOf(id, payeeId, draft);
    return (rule, _ruleChanges(rule, held: held[id]));
  }

  /// The changes that turn [held], or nothing, into [rule].
  static List<Change> _ruleChanges(PayeeRuleRow rule, {PayeeRuleRow? held}) {
    final id = rule.id;
    return [
      if (held?.deleted ?? true) Change(_rules, id, 'deleted', false),
      if (held?.payeeId != rule.payeeId)
        Change(_rules, id, 'payee_id', rule.payeeId),
      if (held?.kind != rule.kind) Change(_rules, id, 'kind', rule.kind),
      if (held?.pattern != rule.pattern)
        Change(_rules, id, 'pattern', rule.pattern),
      if (held?.accountId != rule.accountId)
        Change(_rules, id, 'account_id', rule.accountId),
      if (held?.amountMin != rule.amountMin)
        Change(_rules, id, 'amount_min', rule.amountMin),
      if (held?.amountMax != rule.amountMax)
        Change(_rules, id, 'amount_max', rule.amountMax),
    ];
  }

  /// The changes that file the bank lines waiting for a review that the
  /// payee [payeeId] catches by [rules], the rules of every payee once the
  /// action is done: those without a category get [categoryId], and a payee
  /// the user [named] gives them its [name].
  Future<List<Change>> _fileWaiting(
    String payeeId,
    String name, {
    required bool named,
    required String? categoryId,
    required List<PayeeRuleRow> rules,
  }) async {
    final payees = [
      for (final p in await _payees())
        if (p.id != payeeId) p,
      PayeeRow(
        id: payeeId,
        name: name,
        categoryId: categoryId,
        suggest: true,
        fromLabel: !named,
        deleted: false,
      ),
    ];
    final waiting =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.pending.equals(true) &
                  t.deleted.equals(false) &
                  t.transferId.isNull(),
            ))
            .get();
    return [
      for (final t in waiting)
        if (payeeFor(
              t.bankLabel,
              payees,
              rules,
              amount: t.amount,
              accountId: t.accountId,
            )?.id ==
            payeeId) ...[
          if (categoryId != null && t.categoryId == null && !t.inflow)
            Change('transactions', t.id, 'category_id', categoryId),
          if (named &&
              t.payee != name &&
              (t.payee.isEmpty || t.payee == t.bankLabel.trim()))
            Change('transactions', t.id, 'payee', name),
        ],
    ];
  }

  /// The changes that give every transaction, scheduled or not, named [from]
  /// the payee [to].
  Future<List<Change>> _renameEverywhere(String from, String to) async {
    final transactions =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.payee.equals(from) &
                  t.deleted.equals(false) &
                  t.transferId.isNull(),
            ))
            .get();
    final scheduled =
        await (_db.select(_db.scheduledTransactions)..where(
              (s) =>
                  s.payee.equals(from) &
                  s.deleted.equals(false) &
                  s.transferAccountId.isNull(),
            ))
            .get();
    return [
      for (final t in transactions) Change('transactions', t.id, 'payee', to),
      for (final s in scheduled) Change(_scheduled, s.id, 'payee', to),
    ];
  }

  /// Renames [payee] on all its transactions, scheduled ones included. A
  /// name another payee already has merges the two, so that one name never
  /// carries two sets of rules. A payee the bank named, without a rule, gets
  /// one on its label: the next lines arrive under the new name, as do the
  /// lines its rules catch that still carry their own label.
  Future<void> renamePayee(PayeeEntry payee, String name) async {
    if (name.isEmpty || name == payee.name) return;
    final payees = await _payees();
    final taken = payees
        .where((p) => !p.deleted && p.name == name && p.id != payee.row?.id)
        .firstOrNull;
    if (taken != null) {
      return mergePayees([
        payee,
      ], PayeeEntry(name, row: taken, categoryId: taken.categoryId));
    }
    final row = payee.row;
    final rules = await _db.select(_db.payeeRules).get();
    final own = [
      for (final r in rules)
        if (!r.deleted && r.payeeId == row?.id) r,
    ];
    final text = own.isEmpty ? await _labelRule(payee.name) : null;
    final (id, born) = row == null && text != null
        ? await _newPayee(name, fromLabel: false)
        : (row?.id, const <Change>[]);
    final (added, adding) = id == null || text == null
        ? (null, const <Change>[])
        : _newRule(id, _contains(text), rules);
    final changes = [
      ...await _renameEverywhere(payee.name, name),
      ...born,
      if (row != null) Change('payees', row.id, 'name', name),
      if (row != null && row.fromLabel)
        Change('payees', row.id, 'from_label', false),
      ...adding,
    ];
    if (id != null && (own.isNotEmpty || added != null)) {
      final after = [
        for (final p in payees)
          if (p.id != id) p,
        PayeeRow(
          id: id,
          name: name,
          categoryId: row?.categoryId,
          suggest: row?.suggest ?? true,
          fromLabel: false,
          deleted: false,
        ),
      ];
      final unnamed =
          await (_db.select(_db.transactions)..where(
                (t) =>
                    t.deleted.equals(false) &
                    t.transferId.isNull() &
                    t.bankLabel.equals('').not() &
                    t.payee.equals(payee.name).not(),
              ))
              .get();
      for (final t in unnamed) {
        if (t.payee != t.bankLabel.trim()) continue;
        final caught = payeeFor(
          t.bankLabel,
          after,
          [...rules, ?added],
          amount: t.amount,
          accountId: t.accountId,
        );
        if (caught?.id == id) {
          changes.add(Change('transactions', t.id, 'payee', name));
        }
      }
    }
    await _journal.commit(l10n.journalRename(payee.label), changes);
  }

  /// Sets the category the lines [payee]'s rules catch get. The bank lines
  /// still waiting for a review that they catch and that have no category
  /// yet are filed at once, in the same action.
  Future<void> setPayeeCategory(PayeeEntry payee, String? categoryId) async {
    if (payee.row != null && payee.row!.categoryId == categoryId) return;
    if (payee.row == null && categoryId == null) return;
    final (id, born) = await _payeeRow(payee);
    await _journal.commit(l10n.journalCategory(payee.label), [
      ...born,
      Change('payees', id, 'category_id', categoryId),
      ...await _fileWaiting(
        id,
        payee.name,
        named: !_fromLabel(payee, born),
        categoryId: categoryId,
        rules: await _db.select(_db.payeeRules).get(),
      ),
    ]);
  }

  /// Saves [draft] as a rule of [payee]: a new one, or [held] changed. The
  /// bank lines still waiting for a review that it catches are filed and
  /// named as the payee's rules would, in the same action.
  Future<void> savePayeeRule(
    PayeeEntry payee,
    RuleDraft draft, {
    PayeeRuleRow? held,
  }) async {
    if (!validPattern(draft.kind, draft.pattern)) {
      throw ArgumentError.value(draft.pattern, 'pattern', 'not a rule');
    }
    final (id, born) = await _payeeRow(payee);
    final all = await _db.select(_db.payeeRules).get();
    final PayeeRuleRow rule;
    final List<Change> changes;
    if (held == null) {
      (rule, changes) = _newRule(id, draft, all);
    } else {
      rule = _ruleOf(held.id, id, draft);
      changes = _ruleChanges(rule, held: held);
    }
    if (changes.isEmpty) return;
    await _journal.commit(l10n.journalRule(payee.label), [
      ...born,
      ...changes,
      ...await _fileWaiting(
        id,
        payee.name,
        named: !_fromLabel(payee, born),
        categoryId: payee.categoryId,
        rules: [
          for (final r in all)
            if (r.id != rule.id) r,
          rule,
        ],
      ),
    ]);
  }

  Future<void> deletePayeeRule(PayeeEntry payee, PayeeRuleRow rule) =>
      _journal.commit(l10n.journalDeleteRule(payee.label), [
        Change(_rules, rule.id, 'deleted', true),
      ]);

  Future<void> setPayeeSuggested(PayeeEntry payee, bool suggest) async {
    if (payee.suggest == suggest) return;
    final (id, born) = await _payeeRow(payee);
    await _journal.commit(
      suggest
          ? l10n.journalSuggest(payee.label)
          : l10n.journalUnsuggest(payee.label),
      [...born, Change('payees', id, 'suggest', suggest)],
    );
  }

  /// Gives the transactions and the rules of every payee of [from] to
  /// [into], which takes the first category of theirs when it has none.
  /// They go away. A payee the bank named, without a rule, gives one on its
  /// label, so that the next lines arrive under [into]. A single action.
  Future<void> mergePayees(List<PayeeEntry> from, PayeeEntry into) async {
    final merged = from.where((p) => p.name != into.name).toList();
    if (merged.isEmpty) return;
    final (id, born) = await _payeeRow(into, named: true);
    final rules = await _db.select(_db.payeeRules).get();
    final changes = <Change>[];
    final moved = <Change>[];
    var category = into.categoryId;
    for (final p in merged) {
      changes.addAll(await _renameEverywhere(p.name, into.name));
      final own = [
        for (final r in rules)
          if (!r.deleted && r.payeeId == p.row?.id) r,
      ];
      for (final r in own) {
        moved.add(Change(_rules, r.id, 'payee_id', id));
      }
      if (own.isEmpty) {
        if (await _labelRule(p.name) case final text?) {
          moved.addAll(_newRule(id, _contains(text), rules).$2);
        }
      }
      category ??= p.categoryId;
      if (p.row != null) {
        changes.add(Change('payees', p.row!.id, 'deleted', true));
      }
    }
    final fromLabel = into.row?.fromLabel ?? false;
    if (moved.isNotEmpty || category != into.categoryId || fromLabel) {
      changes.addAll([
        ...born,
        // Chosen to gather the others, its name is the user's now.
        if (fromLabel) Change('payees', id, 'from_label', false),
        if (category != into.categoryId)
          Change('payees', id, 'category_id', category),
        ...moved,
      ]);
    }
    await _journal.commit(
      merged.length == 1
          ? l10n.journalMergePayee(merged.single.label, into.label)
          : l10n.journalMergePayees(merged.length + 1),
      changes,
    );
  }

  /// Takes the payee off its transactions, which keep their amount and
  /// category, and drops its rules.
  Future<void> deletePayee(PayeeEntry payee) async {
    final row = payee.row;
    await _journal.commit(l10n.journalDelete(payee.label), [
      ...await _renameEverywhere(payee.name, ''),
      if (row != null) ...[
        Change('payees', row.id, 'deleted', true),
        for (final r in await _db.select(_db.payeeRules).get())
          if (!r.deleted && r.payeeId == row.id)
            Change(_rules, r.id, 'deleted', true),
      ],
    ]);
  }

  /// Moves the single rule payees had until schema 12 to a rule row. The
  /// row's id comes from the payee's, so that two devices moving the same
  /// rule write the same row. Waits while [halfMerged].
  Future<void> moveRules() async {
    if (await halfMerged()) return;
    final changes = [
      for (final p in await _payees())
        if (!p.deleted && (p.labelContains?.trim() ?? '').isNotEmpty) ...[
          ..._ruleChanges(
            _ruleOf(_movedRuleId(p.id), p.id, _contains(p.labelContains!)),
          ),
          Change('payees', p.id, 'label_contains', null),
        ],
    ];
    if (changes.isEmpty) return;
    await _journal.commitSilently(_rules, changes);
  }

  static String _movedRuleId(String payeeId) => '$payeeId-rule';

  /// [tables] of a backup with the rules of its payees moved as [moveRules]
  /// moves them.
  static Map _withRulesMoved(Map tables) {
    final payees = (tables['payees'] as List? ?? const []).cast<Map>();
    bool live(Map r) => r['deleted'] != true && r['deleted'] != 1;
    String? text(Map r) {
      final t = (r['label_contains'] as String?)?.trim() ?? '';
      return t.isEmpty ? null : t;
    }

    if (!payees.any((r) => live(r) && text(r) != null)) return tables;
    return {
      ...tables,
      'payees': [
        for (final r in payees)
          if (live(r) && text(r) != null) {...r, 'label_contains': null} else r,
      ],
      _rules: [
        ...(tables[_rules] as List? ?? const []),
        for (final r in payees)
          if (live(r))
            if (text(r) case final t?)
              {
                'id': _movedRuleId(r['id'] as String),
                'payee_id': r['id'],
                'kind': RuleKind.contains.name,
                'pattern': t,
                'deleted': false,
              },
      ],
    };
  }

  /// Every table the journal writes: what a backup holds.
  Iterable<TableInfo> get _synced => _db.allTables.where(
    (t) => !const {'ops', 'batches', 'meta'}.contains(t.actualTableName),
  );

  Future<List<Map<String, Object?>>> _rows(TableInfo table) async {
    final bools = {
      for (final c in table.$columns)
        if (c.type == DriftSqlType.bool) c.name,
    };
    final rows = await _db
        .customSelect('SELECT * FROM "${table.actualTableName}"')
        .get();
    return [
      for (final r in rows)
        {
          for (final MapEntry(:key, :value) in r.data.entries)
            key: bools.contains(key) && value is int ? value == 1 : value,
        },
    ];
  }

  /// The whole budget, as a backup file holds it.
  Future<Map<String, Object?>> snapshot() async => {
    'format': backupFormat,
    'version': backupVersion,
    'tables': {
      for (final table in _synced) table.actualTableName: await _rows(table),
    },
  };

  /// Brings the budget back to [backup], a [snapshot], as a single action
  /// that can be undone. Throws a [FormatException] when it is not one.
  Future<void> restore(Map<String, Object?> backup) async {
    if (backup['format'] != backupFormat || backup['tables'] is! Map) {
      throw const FormatException('not a Pécule backup');
    }
    final tables = backup['tables']! as Map;
    final version = backup['version'];
    // The restored openings have been through the repair, here or before the
    // backup was written: clearOpenings must not clear again one its user
    // uncleared, as it would on a device that had no budget until now.
    await _db.transaction(() async {
      await _replace(
        _withRulesMoved(
          version is int && version >= backupVersion
              ? tables
              : _withOpeningsCleared(tables),
        ),
        l10n.journalRestore,
      );
      await openingsCleared();
    });
  }

  /// Replaces the budget with [budget], a budget taken over from YNAB, as a
  /// single action that can be undone. The settings of the budget are kept,
  /// except its [name], and so are its bank connections: [links] says, by the
  /// id of a link, which account of [budget] it now leads to and from which
  /// day. The other links lead nowhere until the user links them.
  Future<void> takeOver(
    BudgetData budget, {
    required String name,
    Map<String, LinkRead> links = const {},
  }) async {
    await _nameReadAccounts();
    Map<String, Object?> row(Map<String, Object?> json) => {
      for (final MapEntry(:key, :value) in json.entries)
        key.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}'):
            value,
    };
    final settings = {
      for (final r in await _rows(_db.budgetSettings)) r['id']! as String: r,
    }..[SettingKey.name] = {'id': SettingKey.name, 'value': name};
    // YNAB's own card payment categories are not taken over: each credit
    // account gets one of Pécule's, which starts empty.
    final cards = [
      for (final a in budget.accounts)
        if (!a.deleted && a.kind == 'credit') a,
    ];
    final cardGroup = GroupRow(
      id: cardGroupId,
      name: cardGroupName,
      position:
          budget.groups.fold(
            -1,
            (top, g) => g.position > top ? g.position : top,
          ) +
          1,
      deleted: false,
    );
    await _replace({
      'category_groups': [
        for (final r in budget.groups) row(r.toJson()),
        if (cards.isNotEmpty) row(cardGroup.toJson()),
      ],
      'categories': [
        for (final r in budget.categories) row(r.toJson()),
        for (final (i, a) in cards.indexed)
          row(
            CategoryRow(
              id: cardCategoryId(a.id),
              groupId: cardGroup.id,
              name: a.name,
              position: i,
              hidden: false,
              deleted: false,
              goalRefill: false,
              goalRepeat: false,
              accountId: a.id,
            ).toJson(),
          ),
      ],
      'assignments': [for (final r in budget.assignments) row(r.toJson())],
      'accounts': [for (final r in budget.accounts) row(r.toJson())],
      'transactions': [for (final r in budget.transactions) row(r.toJson())],
      _scheduled: [for (final r in budget.scheduled) row(r.toJson())],
      _settings: settings.values.toList(),
      _connections: await _rows(_db.bankConnections),
      _links: [
        for (final r in await _rows(_db.bankLinks))
          {
            ...r,
            if (r['deleted'] != true) ...{
              'account_id': links[r['id']]?.account,
              'since': links[r['id']]?.since ?? r['since'],
            },
          },
      ],
    }, l10n.journalYnab);
  }

  /// Brings every synced table to the rows of [tables], by table name, as a
  /// single action. A table it leaves out is emptied.
  Future<void> _replace(Map tables, String label) async {
    final changes = <Change>[];
    for (final table in _synced) {
      final name = table.actualTableName;
      final columns = {
        for (final c in table.$columns)
          if (c.name != 'id') c.name: c,
      };
      final wanted = {
        for (final r in (tables[name] as List? ?? const []).cast<Map>())
          r['id'] as String: r,
      };
      final held = {for (final r in await _rows(table)) r['id']! as String: r};
      for (final MapEntry(key: id, value: row) in wanted.entries) {
        final now = held[id];
        for (final MapEntry(key: column, value: info) in columns.entries) {
          // A backup from before a column existed does not name it: a new
          // row keeps the column's default, a held one goes back to it.
          if (!row.containsKey(column) && now == null) continue;
          var value = row.containsKey(column)
              ? row[column]
              : switch (info.defaultValue) {
                  Constant(:final value) => value,
                  _ => null,
                };
          if (info.type == DriftSqlType.bool && value is int) {
            value = value == 1;
          }
          if (now == null || now[column] != value) {
            changes.add(Change(name, id, column, value));
          }
        }
      }
      for (final id in held.keys) {
        if (wanted.containsKey(id)) continue;
        if (columns.containsKey('deleted')) {
          if (held[id]!['deleted'] != true) {
            changes.add(Change(name, id, 'deleted', true));
          }
        } else {
          for (final MapEntry(key: column, value: info) in columns.entries) {
            final empty = info.type == DriftSqlType.int && !info.$nullable
                ? 0
                : null;
            if (held[id]![column] != empty) {
              changes.add(Change(name, id, column, empty));
            }
          }
        }
      }
    }
    if (changes.isEmpty) return;
    await _journal.commit(label, changes);
  }

  /// Erases the budget from this device: its data, its journal and its undo
  /// history, and the devices paired with it. It takes a new identity.
  Future<void> eraseBudget() {
    return _db.transaction(() async {
      for (final table in _db.allTables) {
        await _db.customStatement('DELETE FROM "${table.actualTableName}"');
      }
      await _journal.renewNode();
      _db.notifyUpdates({
        for (final t in _db.allTables) TableUpdate.onTable(t),
      });
    });
  }

  static const _connections = 'bank_connections';
  static const _links = 'bank_links';
  static const _bankApp = 'bank.app';
  static const _bankLog = 'bank.log';
  static const _bankKeyAsked = 'bank.key_asked';
  static String _bankTimes(String connectionId) => 'bank.times|$connectionId';

  /// How many syncs the log of this device remembers.
  static const bankLogLength = 30;

  Future<String?> _meta(String key) async => (await (_db.select(
    _db.meta,
  )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _setMeta(String key, String value) => _db
      .into(_db.meta)
      .insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  /// What bank sync keeps of this budget on this device only: its log, and
  /// when each connection was synced.
  Stream<BankDeviceState> watchBankDevice() {
    return (_db.select(
      _db.meta,
    )..where((m) => m.key.like('bank.%'))).watch().map((rows) {
      final values = {for (final r in rows) r.key: r.value};
      return BankDeviceState(
        log: BankLogEntry.decode(values[_bankLog]),
        times: {
          for (final MapEntry(:key, :value) in values.entries)
            if (key.startsWith('bank.times|'))
              key.substring('bank.times|'.length): _timesOf(value),
        },
      );
    });
  }

  static BankSyncTimes _timesOf(String? text) {
    final json = text == null
        ? const <String, Object?>{}
        : jsonDecode(text) as Map<String, Object?>;
    final links = json['links'] as Map<String, Object?>? ?? const {};
    return (
      success: DateTime.tryParse(json['success'] as String? ?? ''),
      attempt: DateTime.tryParse(json['attempt'] as String? ?? ''),
      links: {
        for (final MapEntry(:key, :value) in links.entries)
          if (value case <String, Object?>{
            'success': final String success,
            'since': final String since,
          })
            key: (
              success: DateTime.parse(success),
              since: since,
              account: value['account'] as String?,
            ),
      },
    );
  }

  /// The application that earlier versions kept here, which
  /// [DeviceDatabase.takeBankApp] moves.
  Future<BankAppSettings?> formerBankApp() async {
    final text = await _meta(_bankApp);
    return text == null
        ? null
        : BankAppSettings.fromJson(jsonDecode(text) as Map<String, Object?>);
  }

  Future<void> dropFormerBankApp() =>
      (_db.delete(_db.meta)..where((m) => m.key.equals(_bankApp))).go();

  /// The consents its connections go through, but those ended at the bank.
  Future<List<BankConsent>> bankConsents() async {
    final log = await bankLog();
    return [
      for (final c in await _db.select(_db.bankConnections).get())
        if (!c.deleted &&
            !(log.where((e) => e.connection == c.id).firstOrNull?.closed ??
                false))
          if ((c.sessionId, DateTime.tryParse(c.validUntil ?? '')) case (
            final session?,
            final until?,
          ))
            BankConsent(
              sessionId: session,
              bank: BankInfo(name: c.bank, country: c.country ?? 'FR'),
              validUntil: until,
            ),
    ];
  }

  /// The connections of other devices that this one, which has no application
  /// set, was not yet told it lacks the key of, and now is.
  Future<List<BankConnectionRow>> takeMissingBankKeys() =>
      _db.transaction(() async {
        final text = await _meta(_bankKeyAsked);
        final asked = {
          if (text != null) ...(jsonDecode(text) as List).cast<String>(),
        };
        final missing = [
          for (final c in await _db.select(_db.bankConnections).get())
            // One synced from here once had its key, removed since.
            if (!c.deleted &&
                !asked.contains(c.id) &&
                (await bankTimes(c.id)).attempt == null)
              c,
        ];
        if (missing.isNotEmpty) {
          await _setMeta(
            _bankKeyAsked,
            jsonEncode([...asked, for (final c in missing) c.id]),
          );
        }
        return missing;
      });

  /// Latest first.
  Future<List<BankLogEntry>> bankLog() async =>
      BankLogEntry.decode(await _meta(_bankLog));

  Future<BankSyncTimes> bankTimes(String connectionId) async =>
      _timesOf(await _meta(_bankTimes(connectionId)));

  /// Writes down which account each link was read into, where an earlier
  /// version of the app did not: once the link leads elsewhere, nothing else
  /// tells that its lines have to be read again.
  Future<void> _nameReadAccounts() => _db.transaction(() async {
    final accounts = {
      for (final l in await _db.select(_db.bankLinks).get()) l.id: l.accountId,
    };
    final rows = await (_db.select(
      _db.meta,
    )..where((m) => m.key.like('bank.times|%'))).get();
    for (final row in rows) {
      final json = jsonDecode(row.value) as Map<String, Object?>;
      final links = json['links'] as Map<String, Object?>? ?? const {};
      var changed = false;
      for (final MapEntry(key: id, :value) in links.entries) {
        final account = accounts[id];
        if (value is Map<String, Object?> &&
            value['account'] == null &&
            account != null) {
          value['account'] = account;
          changed = true;
        }
      }
      if (changed) await _setMeta(row.key, jsonEncode(json));
    }
  });

  /// Records a sync of [connectionId] tried at the time of [entry], which
  /// [succeeded] or not, and what it did in the log. [read] holds the links
  /// read in full.
  Future<void> recordBankSync(
    String connectionId,
    BankLogEntry entry, {
    required bool succeeded,
    Map<String, LinkRead> read = const {},
  }) async {
    final times = await bankTimes(connectionId);
    await _db.transaction(() async {
      await _setMeta(
        _bankTimes(connectionId),
        jsonEncode({
          'success': (succeeded ? entry.at : times.success)?.toIso8601String(),
          'attempt': entry.at.toIso8601String(),
          'links': {
            for (final MapEntry(:key, :value) in times.links.entries)
              key: {
                'success': value.success.toIso8601String(),
                'since': value.since,
                'account': ?value.account,
              },
            for (final MapEntry(:key, :value) in read.entries)
              key: {
                'success': entry.at.toIso8601String(),
                'since': value.since,
                'account': value.account,
              },
          },
        }),
      );
      final log = [entry, ...await bankLog()].take(bankLogLength);
      await _setMeta(_bankLog, jsonEncode([for (final e in log) e.toJson()]));
    });
  }

  /// Records the consent given to [bank] through [session] and links the
  /// accounts of [plans], creating those meant for a new account, as a
  /// single action. A new account starts at [openings] of its hash, dated
  /// the day before the first day its plan brings in. Renewing [connectionId] keeps its
  /// links, and drops those left out. Returns the connection's id.
  Future<String> connectBank({
    required BankInfo bank,
    required BankSession session,
    required List<BankLinkPlan> plans,
    required DateTime today,
    String? connectionId,
    Map<String, int> openings = const {},
  }) async {
    final id = connectionId ?? _uuid.v4();
    final held = await (_db.select(
      _db.bankLinks,
    )..where((l) => l.connectionId.equals(id))).get();
    final until = session.validUntil.toUtc();
    final days = consentDaysUntil(until, today);
    final changes = <Change>[
      if (connectionId == null) ...[
        Change(_connections, id, 'deleted', false),
        Change(_connections, id, 'bank', bank.name),
        Change(_connections, id, 'country', bank.country),
      ],
      Change(_connections, id, 'session_id', session.id),
      Change(_connections, id, 'valid_until', until.toIso8601String()),
      Change(_connections, id, 'consent_days', days < 1 ? 1 : days),
    ];
    final kept = <String>{};
    final cards = <(String, String)>[];
    for (final plan in plans) {
      final remote = plan.account;
      final linkId = '$id|${remote.hash}';
      final old = held.where((l) => l.id == linkId).firstOrNull;
      final String accountId;
      switch (plan.target) {
        case SkipAccount():
          // One left unlinked can still be linked later, through the new
          // session.
          if (old != null && !old.deleted && old.accountId == null) {
            kept.add(linkId);
            if (old.uid != remote.uid) {
              changes.add(Change(_links, linkId, 'uid', remote.uid));
            }
          }
          continue;
        case IntoAccount(accountId: final existing):
          accountId = existing;
        case NewAccount():
          accountId = _uuid.v4();
          final (type, kind) = accountTypeOfBank(remote.type);
          if (kind == 'credit') {
            cards.add((accountId, remote.name.isEmpty ? type : remote.name));
          }
          final opening = openings[remote.hash] ?? 0;
          final openingId = _uuid.v4();
          changes.addAll([
            Change('accounts', accountId, 'deleted', false),
            Change(
              'accounts',
              accountId,
              'name',
              remote.name.isEmpty ? type : remote.name,
            ),
            Change('accounts', accountId, 'kind', kind),
            Change('accounts', accountId, 'type', type),
            if (opening != 0) ...[
              Change('transactions', openingId, 'deleted', false),
              Change('transactions', openingId, 'account_id', accountId),
              Change(
                'transactions',
                openingId,
                'date',
                dayKey(parseDay(plan.since).subtract(const Duration(days: 1))),
              ),
              Change('transactions', openingId, 'amount', opening),
              Change('transactions', openingId, 'payee', openingPayee),
              Change('transactions', openingId, 'inflow', kind == 'cash'),
              Change('transactions', openingId, 'cleared', true),
            ],
          ]);
      }
      kept.add(linkId);
      final fields = <String, Object?>{
        'deleted': false,
        'connection_id': id,
        'account_id': accountId,
        'hash': remote.hash,
        'uid': remote.uid,
        'name': remote.name,
        'iban': maskIban(remote.iban),
        'since': plan.since,
        'enabled': true,
      };
      final was = old?.toJson();
      for (final MapEntry(key: field, :value) in fields.entries) {
        final column = field.replaceAllMapped(
          RegExp('_([a-z])'),
          (m) => m[1]!.toUpperCase(),
        );
        if (was == null || was[column] != value) {
          changes.add(Change(_links, linkId, field, value));
        }
      }
    }
    for (final l in held) {
      if (!kept.contains(l.id) && !l.deleted) {
        changes.add(Change(_links, l.id, 'deleted', true));
      }
    }
    changes.addAll(await _cardCategories(cards));
    await _journal.commit(
      connectionId == null
          ? l10n.journalConnect(bank.name)
          : l10n.journalRenew(bank.name),
      changes,
    );
    return id;
  }

  Future<void> setBankFrequency(
    BankConnectionRow connection,
    BankFrequency frequency,
  ) async {
    if (connection.frequency == frequency.name) return;
    await _journal.commit(l10n.journalSyncFrequency(connection.bank), [
      Change(_connections, connection.id, 'frequency', frequency.name),
    ]);
  }

  Future<void> setBankLinkEnabled(BankLinkRow link, bool enabled) async {
    if (link.enabled == enabled) return;
    await _journal.commit(
      enabled
          ? l10n.journalResumeSync(link.name)
          : l10n.journalPauseSync(link.name),
      [Change(_links, link.id, 'enabled', enabled)],
    );
  }

  /// Sets the oldest day whose transactions [link] brings in.
  Future<void> setBankLinkSince(BankLinkRow link, String since) async {
    if (link.since == since) return;
    await _journal.commit(l10n.journalSyncStart(link.name), [
      Change(_links, link.id, 'since', since),
    ]);
  }

  /// Sends what the bank account of [link] brings into [accountId], from the
  /// day [since] on, or nowhere when null. The account takes the place of the
  /// one the link led to: any other bank account linked to it is let go, and
  /// [replaced], when given, is deleted with its transactions. A single
  /// action.
  Future<void> linkBankAccount(
    BankLinkRow link,
    String? accountId, {
    String? since,
    AccountRow? replaced,
  }) async {
    await _nameReadAccounts();
    final others = accountId == null
        ? const <BankLinkRow>[]
        : await (_db.select(_db.bankLinks)..where(
                (l) =>
                    l.accountId.equals(accountId) &
                    l.id.equals(link.id).not() &
                    l.deleted.equals(false),
              ))
              .get();
    await _journal.commit(
      accountId == null
          ? l10n.journalUnlink(link.name)
          : l10n.journalLink(link.name),
      [
        for (final l in others) Change(_links, l.id, 'account_id', null),
        Change(_links, link.id, 'account_id', accountId),
        if (since != null) Change(_links, link.id, 'since', since),
        if (accountId != null && !link.enabled)
          Change(_links, link.id, 'enabled', true),
        if (replaced != null) ...await _deletion(replaced),
      ],
    );
  }

  /// Forgets [connection] and its links. Accounts and transactions stay.
  Future<void> disconnectBank(BankConnectionRow connection) async {
    final links = await (_db.select(
      _db.bankLinks,
    )..where((l) => l.connectionId.equals(connection.id))).get();
    await _journal.commit(l10n.journalDisconnect(connection.bank), [
      for (final l in links)
        if (!l.deleted) Change(_links, l.id, 'deleted', true),
      Change(_connections, connection.id, 'deleted', true),
    ]);
  }

  /// The only one of the former preferences that is the budget's own.
  static const _lastBackup = 'pref.last_backup';

  /// When the last copy of this budget was written on this device.
  Stream<DateTime?> watchLastBackup() =>
      (_db.select(_db.meta)..where((m) => m.key.equals(_lastBackup)))
          .watchSingleOrNull()
          .map((m) => m == null ? null : DateTime.tryParse(m.value));

  Future<void> setLastBackup(DateTime at) =>
      _setMeta(_lastBackup, at.toIso8601String());

  /// What earlier versions kept here of the preferences of the device, which
  /// [DeviceDatabase.takePreferences] moves.
  Future<Map<String, String>> formerPreferences() async => {
    for (final m in await (_db.select(_db.meta)..where(_isFormer)).get())
      m.key.substring('pref.'.length): m.value,
  };

  Future<void> dropFormerPreferences() =>
      (_db.delete(_db.meta)..where(_isFormer)).go();

  static Expression<bool> _isFormer($MetaTable m) =>
      m.key.like('pref.%') & m.key.equals(_lastBackup).not();

  Future<String?> undoable() => _journal.undoable();

  /// Undoes the latest action. One recorded before schema 13 may have set
  /// or cleared a payee's single rule, which [moveRules] has since turned
  /// into a rule row: the row follows what the undo puts back.
  Future<bool> undo() async {
    final payees = await _journal.nextUndoRows('payees', 'label_contains');
    if (!await _journal.undo()) return false;
    final cleared = [
      for (final p in await _payees())
        if (payees.contains(p.id) && (p.labelContains?.trim() ?? '').isEmpty)
          _movedRuleId(p.id),
    ];
    final orphans = [
      for (final r in await _db.select(_db.payeeRules).get())
        if (!r.deleted && cleared.contains(r.id))
          Change(_rules, r.id, 'deleted', true),
    ];
    if (orphans.isNotEmpty) await _journal.commitSilently(_rules, orphans);
    await moveRules();
    await mendTransactions();
    return true;
  }
}
