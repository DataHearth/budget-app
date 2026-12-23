import '../data/database.dart';
import 'budget_math.dart';
import 'stored_names.dart';

/// A payee as the settings list it: a name found on transactions, or set up
/// by the user, with what was set for it.
class PayeeEntry {
  const PayeeEntry(
    this.name, {
    this.row,
    this.count = 0,
    this.categoryId,
    this.rules = const [],
  });

  final String name;

  /// Its name on screen.
  String get label => payeeLabel(name);

  final PayeeRow? row;

  /// The live rules of [row].
  final List<PayeeRuleRow> rules;

  /// How many transactions carry it.
  final int count;

  /// The category set for it, unless that category was deleted since.
  final String? categoryId;

  bool get suggest => row?.suggest ?? true;
}

/// Whether [t] names a payee: transfers and opening balances name an
/// account, not someone money went to.
bool namesPayee(TransactionRow t) =>
    !t.deleted &&
    t.transferId == null &&
    t.payee.isNotEmpty &&
    t.payee != openingPayee;

/// Every transaction of the budget that names a payee. The bank lines set
/// aside as likely repeats are out of [BudgetData.transactions] but still in
/// the account: a rename or a deletion of their payee reaches them too.
Iterable<TransactionRow> payeeTransactions(BudgetData data) => [
  ...data.transactions,
  for (final d in data.duplicates) d.bank,
].where(namesPayee);

/// Every payee of the budget, sorted by name.
List<PayeeEntry> payeeList(BudgetData data) {
  final counts = <String, int>{};
  for (final t in payeeTransactions(data)) {
    counts[t.payee] = (counts[t.payee] ?? 0) + 1;
  }
  final rows = <String, PayeeRow>{};
  for (final p in data.payees) {
    if (!p.deleted && p.name.isNotEmpty) rows.putIfAbsent(p.name, () => p);
  }
  final names = {...counts.keys, ...rows.keys}.toList()
    ..sort(
      (a, b) =>
          payeeLabel(a).toLowerCase().compareTo(payeeLabel(b).toLowerCase()),
    );
  final live = _liveCategories(data);
  return [
    for (final name in names)
      PayeeEntry(
        name,
        row: rows[name],
        count: counts[name] ?? 0,
        categoryId: live.contains(rows[name]?.categoryId)
            ? rows[name]!.categoryId
            : null,
        rules: [
          for (final r in data.payeeRules)
            if (!r.deleted && r.payeeId == rows[name]?.id) r,
        ],
      ),
  ];
}

Set<String> _liveCategories(BudgetData data) => {
  for (final c in data.categories)
    if (!c.deleted) c.id,
};

/// The category set for the payee called [name], unless it was deleted.
String? payeeCategory(BudgetData data, String name) {
  final id = data.payees
      .where((p) => !p.deleted && p.name == name)
      .firstOrNull
      ?.categoryId;
  return _liveCategories(data).contains(id) ? id : null;
}
