import 'dart:typed_data';

import '../budget/account_types.dart';
import '../budget/loans.dart';
import '../budget/schedule.dart';
import '../core/month.dart';
import 'statement.dart';
import 'zip.dart';

/// Where a YNAB plan was read from.
enum YnabSource { file, api }

class YnabAccount {
  const YnabAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.closed = false,
    this.loan,
    this.reconciledOn,
  });

  final String id;
  final String name;

  /// One of the account types of Pécule: YNAB's own type when it says
  /// it, otherwise a guess from the transactions and the name.
  final String type;

  /// What YNAB says the account holds, in cents. The export file does not
  /// say it: there it is the sum of the account's lines.
  final int balance;
  final bool closed;

  /// What a loan is charged each month, when the source says it.
  final LoanTerms? loan;

  /// `YYYY-MM-DD` of its last reconciliation. The export file does not say
  /// it.
  final String? reconciledOn;
}

class YnabGroup {
  const YnabGroup({required this.id, required this.name});

  final String id;
  final String name;
}

/// A goal in the terms of Pécule: [kind] is `monthly`, `yearly`, `target` or
/// `balance`, and the rest is as a category stores it.
typedef YnabGoal = ({
  String kind,
  int amount,
  int? day,
  String? month,
  int? every,
  bool refill,
  String? snoozed,
});

class YnabCategory {
  const YnabCategory({
    required this.id,
    required this.groupId,
    required this.name,
    this.hidden = false,
    this.goal,
  });

  final String id;
  final String groupId;
  final String name;
  final bool hidden;
  final YnabGoal? goal;
}

class YnabTransaction {
  const YnabTransaction({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amount,
    this.payee = '',
    this.memo = '',
    this.categoryId,
    this.inflow = false,
    this.cleared = false,
    this.reconciled = false,
    this.transferId,
  });

  final String id;
  final String accountId;

  /// `YYYY-MM-DD`.
  final String date;

  /// Cents; negative for money leaving the account.
  final int amount;
  final String payee;
  final String memo;
  final String? categoryId;

  /// Filed under « Inflow: Ready to Assign ».
  final bool inflow;
  final bool cleared;

  /// Checked against the bank's balance, and locked. It is [cleared] too.
  final bool reconciled;

  /// The line of the other account that carries the opposite amount, once
  /// both halves of the transfer were found.
  final String? transferId;

  YnabTransaction pairedWith(String other) => _copy(transferId: other);

  YnabTransaction of(int amount) => _copy(amount: amount);

  YnabTransaction _copy({int? amount, String? transferId}) => YnabTransaction(
    id: id,
    accountId: accountId,
    date: date,
    amount: amount ?? this.amount,
    payee: payee,
    memo: memo,
    categoryId: categoryId,
    inflow: inflow,
    cleared: cleared,
    reconciled: reconciled,
    transferId: transferId ?? this.transferId,
  );
}

class YnabScheduled {
  const YnabScheduled({
    required this.id,
    required this.accountId,
    required this.date,
    required this.amount,
    required this.every,
    this.payee = '',
    this.memo = '',
    this.categoryId,
    this.inflow = false,
    this.transferAccountId,
  });

  final String id;
  final String accountId;

  /// `YYYY-MM-DD` of the next occurrence.
  final String date;
  final int amount;

  /// Null for a transaction that happens once.
  final Repeat? every;
  final String payee;
  final String memo;
  final String? categoryId;
  final bool inflow;
  final String? transferAccountId;
}

/// How the export file wrote its figures.
typedef YnabFileFormat = ({bool tabs, bool decimalComma, DateOrder dateOrder});

/// A YNAB plan, read from its export file or from the API, in the terms of
/// Pécule.
class YnabPlan {
  const YnabPlan({
    required this.name,
    required this.source,
    required this.accounts,
    required this.groups,
    required this.categories,
    required this.assignments,
    required this.transactions,
    this.scheduled = const [],
    this.months = 0,
    this.toAssign,
    this.cardCategories = const [],
    this.skippedGoals = const [],
    this.skippedScheduled = const [],
    this.format,
    this.files = 0,
    this.bytes = 0,
  });

  final String name;
  final YnabSource source;
  final List<YnabAccount> accounts;
  final List<YnabGroup> groups;
  final List<YnabCategory> categories;

  /// Assigned amounts in cents, by category id and `YYYY-MM`.
  final Map<(String, String), int> assignments;
  final List<YnabTransaction> transactions;
  final List<YnabScheduled> scheduled;

  /// How many months the plan spans.
  final int months;

  /// YNAB's « Ready to Assign » for the current month, when the source
  /// says it.
  final int? toAssign;

  /// The categories of « Credit Card Payments », which Pécule has no use
  /// for: spending on a card is taken from its categories at once.
  final List<String> cardCategories;

  /// Names of the categories whose goal Pécule cannot follow.
  final List<String> skippedGoals;

  /// Payees of the scheduled transactions Pécule cannot repeat as YNAB does.
  final List<String> skippedScheduled;

  final YnabFileFormat? format;

  /// How many files were read, and their size: export files only.
  final int files;
  final int bytes;

  int get goals => categories.where((c) => c.goal != null).length;

  int get hiddenCategories => categories.where((c) => c.hidden).length;
}

/// What went wrong reading an export.
enum YnabFileProblem {
  /// Neither a plan nor a register was found in what was given.
  notYnab,

  /// The plan is there, the register is not.
  noRegister,

  /// The register is there, the plan is not.
  noPlan,

  /// A ZIP archive that could not be opened.
  badArchive,
}

class YnabFileException implements Exception {
  const YnabFileException(this.problem);

  final YnabFileProblem problem;

  @override
  String toString() => 'YnabFileException($problem)';
}

/// The payee YNAB gives the line that opens an account.
const ynabStartingBalance = 'Starting Balance';

const _cardGroup = 'Credit Card Payments';
const _inflowGroup = 'Inflow';

final _transferPayee = RegExp(r'^Transfer : (.+)$');
final _splitMemo = RegExp(r'^Split \((\d+)/(\d+)\) ?');

/// Reads the export of a YNAB plan: the ZIP archive as downloaded, or the
/// two files it holds, the plan and the register. Throws a
/// [YnabFileException] when they are not that.
///
/// The layout read is the one YNAB's web app writes (« Export Plan »): CSV,
/// or TSV for currencies with a decimal comma; every text cell quoted,
/// amounts not, with the currency symbol. The plan has the columns `Month`
/// (`Dec 2026`), `Category Group/Category`, `Category Group`, `Category`,
/// `Budgeted` (or `Assigned`), `Activity`, `Available`; the register
/// `Account`, `Flag`, `Date`, `Payee`, `Category Group/Category`,
/// `Category Group`, `Category`, `Memo`, `Outflow`, `Inflow`, `Cleared`.
/// Columns are found by their title, so their order does not matter.
YnabPlan readYnabExport(List<ZipEntry> files) {
  final texts = <(String, String)>[];
  var bytes = 0;
  for (final file in files) {
    bytes += file.bytes.length;
    if (isZip(file.bytes)) {
      final List<ZipEntry> entries;
      try {
        entries = readZip(file.bytes);
      } on FormatException {
        throw const YnabFileException(YnabFileProblem.badArchive);
      }
      for (final entry in entries) {
        texts.add((entry.name, _decode(entry.bytes)));
      }
    } else {
      texts.add((file.name, _decode(file.bytes)));
    }
  }

  _Table? plan;
  _Table? register;
  String? planFile;
  for (final (name, text) in texts) {
    final table = _Table.parse(text);
    if (table == null) continue;
    if (table.has('Account') && table.has('Outflow') && table.has('Inflow')) {
      register ??= table;
    } else if (table.has('Month') &&
        (table.has('Budgeted') || table.has('Assigned'))) {
      plan ??= table;
      planFile ??= name;
    }
  }
  if (plan == null && register == null) {
    throw const YnabFileException(YnabFileProblem.notYnab);
  }
  if (register == null) {
    throw const YnabFileException(YnabFileProblem.noRegister);
  }
  if (plan == null) throw const YnabFileException(YnabFileProblem.noPlan);

  final amounts = [
    for (final row in register.rows) ...[
      register.cell(row, 'Outflow'),
      register.cell(row, 'Inflow'),
    ],
    for (final row in plan.rows) plan.cell(row, 'Budgeted', 'Assigned'),
  ];
  final decimalComma = _decimalComma(amounts, tabs: register.tabs);
  int money(String text) => _money(text, decimalComma: decimalComma);
  final dates = [for (final row in register.rows) register.cell(row, 'Date')];
  final order = _dateOrder(dates, preferDayFirst: decimalComma);

  // Groups and categories, in the order of the plan, then any the register
  // names that the plan does not.
  final groups = <String, YnabGroup>{};
  final categories = <(String, String), YnabCategory>{};
  final cards = <String>{};
  String? categoryOf(String group, String name) {
    if (group.isEmpty && name.isEmpty) return null;
    if (group == _inflowGroup) return null;
    if (group == _cardGroup) {
      cards.add(name);
      return null;
    }
    final g = groups.putIfAbsent(
      group,
      () => YnabGroup(id: 'g${groups.length}', name: group),
    );
    return categories.putIfAbsent(
      (group, name),
      () => YnabCategory(
        id: 'c${categories.length}',
        groupId: g.id,
        name: name,
        // YNAB 4 gathered hidden categories under this group; the web
        // app's export does not say which are hidden.
        hidden: group == 'Hidden Categories',
      ),
    ).id;
  }

  (String, String) split(_Table table, List<String> row) {
    var group = table.cell(row, 'Category Group');
    var name = table.cell(row, 'Category');
    if (group.isEmpty && name.isEmpty) {
      final both = table.cell(row, 'Category Group/Category');
      final colon = both.indexOf(': ');
      if (colon >= 0) {
        group = both.substring(0, colon);
        name = both.substring(colon + 2);
      }
    }
    return (group, name);
  }

  final assignments = <(String, String), int>{};
  final months = <String>{};
  for (final row in plan.rows) {
    final month = _month(plan.cell(row, 'Month'), order);
    if (month == null) continue;
    months.add(month);
    final (group, name) = split(plan, row);
    final id = categoryOf(group, name);
    final amount = money(plan.cell(row, 'Budgeted', 'Assigned'));
    if (id != null && amount != 0) {
      final key = (id, month);
      assignments[key] = (assignments[key] ?? 0) + amount;
    }
  }

  final accounts = <String, String>{};
  final lines = <YnabTransaction>[];
  final transferTo = <String, String>{};
  for (final row in register.rows) {
    final date = parseStatementDate(register.cell(row, 'Date'), order);
    if (date == null) continue;
    final accountName = register.cell(row, 'Account');
    final account = accounts.putIfAbsent(
      accountName,
      () => 'a${accounts.length}',
    );
    var memo = register.cell(row, 'Memo');
    final part = _splitMemo.firstMatch(memo);
    if (part != null) memo = memo.substring(part.end);
    final payee = register.cell(row, 'Payee');
    final transfer = _transferPayee.firstMatch(payee)?[1];
    final (group, name) = split(register, row);
    final id = 't${lines.length}';
    if (transfer != null) transferTo[id] = transfer;
    lines.add(
      YnabTransaction(
        id: id,
        accountId: account,
        date: date,
        amount:
            money(register.cell(row, 'Inflow')) -
            money(register.cell(row, 'Outflow')),
        payee: payee,
        memo: memo.trim(),
        categoryId: categoryOf(group, name),
        inflow:
            group == _inflowGroup ||
            register.cell(row, 'Category Group/Category').startsWith('Inflow:'),
        cleared: const {
          'cleared',
          'reconciled',
        }.contains(register.cell(row, 'Cleared').toLowerCase()),
        reconciled: register.cell(row, 'Cleared').toLowerCase() == 'reconciled',
      ),
    );
  }

  // Each transfer is written twice, once in each account: the halves are
  // the lines that name each other's account, on the same day, with
  // opposite amounts.
  final open = <(String, String, String, int), List<int>>{};
  final paired = List<YnabTransaction>.of(lines);
  for (final (i, line) in lines.indexed) {
    final other = accounts[transferTo[line.id]];
    if (other == null) continue;
    final mine = (line.accountId, other, line.date, line.amount);
    final waiting = open[(other, line.accountId, line.date, -line.amount)];
    if (waiting != null && waiting.isNotEmpty) {
      final j = waiting.removeAt(0);
      paired[i] = line.pairedWith(lines[j].id);
      paired[j] = lines[j].pairedWith(line.id);
    } else {
      open.putIfAbsent(mine, () => []).add(i);
    }
  }

  final balances = <String, int>{};
  for (final t in paired) {
    balances[t.accountId] = (balances[t.accountId] ?? 0) + t.amount;
  }
  final budgeted = {
    for (final t in paired)
      if (t.categoryId != null || t.inflow) t.accountId,
  };
  return YnabPlan(
    name: _planName(planFile ?? files.first.name),
    source: YnabSource.file,
    accounts: [
      for (final MapEntry(key: name, value: id) in accounts.entries)
        YnabAccount(
          id: id,
          name: name,
          type: guessAccountType(
            name,
            budgeted: budgeted.contains(id),
            card: cards.contains(name),
            balance: balances[id] ?? 0,
          ),
          balance: balances[id] ?? 0,
        ),
    ],
    groups: groups.values.toList(),
    categories: categories.values.toList(),
    assignments: assignments,
    transactions: paired,
    months: months.length,
    cardCategories: cards.toList(),
    format: (tabs: register.tabs, decimalComma: decimalComma, dateOrder: order),
    files: texts.length,
    bytes: bytes,
  );
}

String _decode(Uint8List bytes) =>
    decodeStatement(bytes, detectEncoding(bytes));

/// `YNAB Export - Mon budget as of 2026-12-20 0915 - Plan.csv` gives
/// `Mon budget`.
String _planName(String file) {
  var name = file.split('/').last;
  name = name.replaceFirst(
    RegExp(r'\.(zip|csv|tsv)$', caseSensitive: false),
    '',
  );
  name = name.replaceFirst(RegExp(r'^YNAB Export - '), '');
  final asOf = name.indexOf(' as of ');
  if (asOf >= 0) name = name.substring(0, asOf);
  name = name.replaceFirst(RegExp(r' - (Plan|Budget|Register)$'), '');
  return name.trim();
}

/// A table of the export with its column titles.
class _Table {
  _Table(this.columns, this.rows, {required this.tabs});

  static _Table? parse(String text) {
    final firstLine = text.split('\n').first;
    final tabs = firstLine.contains('\t');
    final rows = splitCsv(text, tabs ? '\t' : ',');
    if (rows.isEmpty) return null;
    final width = rows.first.length;
    return _Table(
      {for (final (i, title) in rows.first.indexed) title.trim(): i},
      [for (final row in rows.skip(1)) tabs ? row : _joinThousands(row, width)],
      tabs: tabs,
    );
  }

  /// Amounts are written unquoted: in a CSV, `$1,012.34` comes out as two
  /// cells, `$1` and `012.34`, which this puts back together while the row
  /// is wider than its titles.
  static List<String> _joinThousands(List<String> row, int width) {
    final head = RegExp(r'^-?[^\d]*\d{1,3}$');
    final tail = RegExp(r'^\d{3}(\.\d+)?[^\d]*$');
    final cells = List.of(row);
    var i = 0;
    while (cells.length > width && i < cells.length - 1) {
      if (head.hasMatch(cells[i]) && tail.hasMatch(cells[i + 1])) {
        cells.replaceRange(i, i + 2, ['${cells[i]},${cells[i + 1]}']);
      } else {
        i++;
      }
    }
    return cells;
  }

  final Map<String, int> columns;
  final List<List<String>> rows;
  final bool tabs;

  bool has(String title) => columns.containsKey(title);

  String cell(List<String> row, String title, [String? other]) {
    final i = columns[title] ?? (other == null ? null : columns[other]);
    return i != null && i < row.length ? row[i] : '';
  }
}

/// Whether the amounts write their decimals after a comma. A TSV export is
/// the sign of it; the amounts have the last word.
bool _decimalComma(List<String> amounts, {required bool tabs}) {
  var comma = 0;
  var point = 0;
  for (final a in amounts) {
    final m = RegExp(r'([.,])\d{1,2}$').firstMatch(a.trim());
    if (m == null) continue;
    if (m[1] == ',') {
      comma++;
    } else {
      point++;
    }
  }
  if (comma == point) return tabs;
  return comma > point;
}

/// Cents of an amount written with its currency, `€1,234.56`,
/// `-1 234,56 €` or `kr 30,00`.
int _money(String text, {required bool decimalComma}) {
  final negative = text.contains('-') || text.contains('\u2212');
  var digits = text.replaceAll(RegExp(r'[^\d.,]'), '');
  if (digits.isEmpty) return 0;
  digits = decimalComma
      ? digits.replaceAll('.', '').replaceAll(',', '.')
      : digits.replaceAll(',', '');
  final value = double.tryParse(digits);
  if (value == null) return 0;
  final cents = (value * 100).round();
  return negative ? -cents : cents;
}

/// The order that reads every date; when several do, the one the currency
/// suggests.
DateOrder _dateOrder(List<String> dates, {required bool preferDayFirst}) {
  final readable = {
    for (final order in DateOrder.values)
      order: dates.where((d) => parseStatementDate(d, order) != null).length,
  };
  final best = readable.values.fold(0, (m, n) => n > m ? n : m);
  final first = preferDayFirst ? DateOrder.dayFirst : DateOrder.monthFirst;
  if (readable[first] == best) return first;
  return readable.entries.firstWhere((e) => e.value == best).key;
}

const _monthAbbreviations = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// `Dec 2026` as `2026-12`; also a full date or `12/2026`.
String? _month(String text, DateOrder order) {
  final named = RegExp(r'^([A-Za-z]{3})[a-z]*\.? (\d{4})$').firstMatch(text);
  if (named != null) {
    final month = _monthAbbreviations[named[1]!.toLowerCase()];
    if (month == null) return null;
    return Month(int.parse(named[2]!), month).key;
  }
  final date = parseStatementDate(text, order);
  if (date != null) return date.substring(0, 7);
  final short = RegExp(r'^(\d{1,2})[/.-](\d{4})$').firstMatch(text);
  if (short != null) {
    final month = int.parse(short[1]!);
    if (month < 1 || month > 12) return null;
    return Month(int.parse(short[2]!), month).key;
  }
  return null;
}

const _savings = [
  'épargne',
  'epargne',
  'livret',
  'ldds',
  'pel',
  'cel',
  'savings',
];
const _cash = [
  'espèces',
  'especes',
  'liquide',
  'portefeuille',
  'cash',
  'wallet',
];
const _loans = ['prêt', 'pret', 'crédit immo', 'emprunt', 'loan', 'mortgage'];

/// The account type a file that does not say it most likely means: a card
/// when YNAB keeps a payment category for it, a tracking account when no
/// line of it touches the budget, otherwise from its name.
String guessAccountType(
  String name, {
  required bool budgeted,
  required bool card,
  required int balance,
}) {
  final lower = name.toLowerCase();
  bool any(List<String> words) => words.any(
    (w) =>
        RegExp('(^|[^a-zà-ÿ])${RegExp.escape(w)}([^a-zà-ÿ]|\$)')
            .hasMatch(lower),
  );
  if (card) return 'Carte de crédit';
  if (!budgeted) return balance < 0 || any(_loans) ? 'Prêt' : 'Placement';
  if (any(_savings)) return 'Épargne';
  if (any(_cash)) return 'Espèces';
  return 'Compte courant';
}

/// One plan of the account a token gives access to.
typedef YnabPlanSummary = ({String id, String name, String? modified});

/// The plans listed by `GET /plans`.
List<YnabPlanSummary> ynabPlansFromApi(Map<String, Object?> json) {
  final data = json['data'] as Map<String, Object?>? ?? const {};
  return [
    for (final p in (data['plans'] as List? ?? const []).cast<Map>())
      (
        id: p['id'] as String,
        name: p['name'] as String? ?? '',
        modified: p['last_modified_on'] as String?,
      ),
  ];
}

int _cents(Object? milliunits) => ((milliunits as num? ?? 0) / 10).round();

/// The types of YNAB, in Pécule's; an account off the budget is followed
/// without being budgeted.
String _apiType(String? type, {required bool onBudget}) {
  const liabilities = {
    'otherLiability',
    'mortgage',
    'autoLoan',
    'studentLoan',
    'personalLoan',
    'medicalDebt',
    'otherDebt',
  };
  if (!onBudget) {
    return liabilities.contains(type) ? 'Prêt' : 'Placement';
  }
  return switch (type) {
    'savings' => 'Épargne',
    'cash' => 'Espèces',
    'creditCard' || 'lineOfCredit' => 'Carte de crédit',
    'otherAsset' => 'Placement',
    _ when liabilities.contains(type) => 'Prêt',
    _ => 'Compte courant',
  };
}

const _repeats = {
  'never': null,
  'weekly': Repeat.week,
  'everyOtherWeek': Repeat.twoWeeks,
  'monthly': Repeat.month,
  'every3Months': Repeat.quarter,
  'yearly': Repeat.year,
};

/// The goal of a category as Pécule can follow it, or null. [skipped] is
/// called for a goal it cannot.
YnabGoal? _goal(Map c, Month current, void Function() skipped) {
  final type = c['goal_type'] as String?;
  if (type == null) return null;
  final amount = _cents(c['goal_target']);
  final frequency = c['goal_cadence_frequency'] as int? ?? 1;
  // Months between two due dates; null when the goal does not come back, or
  // comes back every few weeks.
  final every = switch (c['goal_cadence'] as int?) {
    null || 1 => frequency,
    13 => 12 * frequency,
    14 => 24,
    final n when n >= 3 && n <= 12 => n - 1,
    _ => null,
  };
  final weekly = c['goal_cadence'] == 2;
  final date = c['goal_target_date'] as String?;
  final left = c['goal_months_to_budget'] as int?;
  // YNAB leaves the date out of a goal that comes back.
  final month = date != null && date.length >= 7
      ? date.substring(0, 7)
      : left != null && left > 0
      ? current.plus(left - 1).key
      : null;
  final snoozedAt = DateTime.tryParse(c['goal_snoozed_at'] as String? ?? '');
  YnabGoal of(
    String kind, {
    int? day,
    String? month,
    int? every,
    bool refill = false,
  }) => (
    kind: kind,
    amount: amount,
    day: day,
    month: month,
    every: every,
    refill: refill,
    snoozed: snoozedAt == null ? null : Month.of(snoozedAt.toLocal()).key,
  );

  final day = c['goal_day'] as int?;
  final refill = c['goal_needs_whole_amount'] == false;
  final goal = switch (type) {
    'MF' when every == 1 => of('monthly', day: day),
    'NEED' when every == 1 => of('monthly', day: day, refill: refill),
    'NEED' when every != null => of(
      'yearly',
      month: month,
      every: every == 12 ? null : every,
      refill: refill,
    ),
    'NEED' when month != null && !weekly => of('target', month: month),
    'TB' => of('balance'),
    'TBD' => of('target', month: month),
    _ => null,
  };
  if (goal == null || amount <= 0) {
    skipped();
    return null;
  }
  return goal;
}

/// The payee of a line on a loan. YNAB lets one have none, where the insurance
/// is told by its memo alone.
String _loanPayee(String payee, String? memo, int amount) =>
    payee.isEmpty &&
        amount < 0 &&
        const {'assurance', 'insurance'}.contains(memo?.trim().toLowerCase())
    ? insurancePayee
    : payee;

/// Values by the date they start on, `YYYY-MM-DD`, oldest first.
List<(String, int)> _periodic(Object? json) => [
  for (final MapEntry(:key, :value) in (json as Map? ?? const {}).entries)
    (key as String, (value as num).toInt()),
]..sort((a, b) => a.$1.compareTo(b.$1));

/// The value of [periods] in [month], or the first one for a month before it.
int? _at(List<(String, int)> periods, String month) {
  int? found;
  for (final (start, value) in periods) {
    if (found != null && start.compareTo('$month-31') > 0) break;
    found = value;
  }
  return found;
}

/// The interest and the escrow YNAB estimates for each month a payment was
/// made on loan [account]. It counts them in what is owed without giving them
/// as transactions, unless the user edited them.
///
/// YNAB's description leaves the unit of the rates out: they are read as its
/// other numbers, in thousandths, here of a percent.
List<YnabTransaction> _loanCharges(
  String account,
  List<YnabTransaction> lines,
  Map<String, String> debtTypes,
  List<(String, int)> rates,
  List<(String, int)> escrow,
) {
  final sorted = [...lines]..sort((a, b) => a.date.compareTo(b.date));
  final months = {for (final t in sorted) t.date.substring(0, 7)};
  final charges = <YnabTransaction>[];
  var owed = 0;
  for (final month in months) {
    final inMonth = [
      for (final t in sorted)
        if (t.date.startsWith(month)) t,
    ];
    final before = owed != 0
        ? owed
        : inMonth
              .where((t) => t.payee == ynabStartingBalance)
              .fold(0, (sum, t) => sum + t.amount);
    owed += inMonth.fold(0, (sum, t) => sum + t.amount);
    final payment = inMonth
        .where(
          (t) =>
              t.amount > 0 &&
              (debtTypes[t.id] == 'payment' || t.transferId != null),
        )
        .firstOrNull;
    if (payment == null) continue;
    final rate = _at(rates, month) ?? 0;
    for (final (payee, amount) in [
      (interestPayee, before < 0 ? monthlyInterest(before, rate) : 0),
      (insurancePayee, -_cents(_at(escrow, month))),
    ]) {
      if (amount == 0 || inMonth.any((t) => t.payee == payee)) continue;
      owed += amount;
      charges.add(
        YnabTransaction(
          id: '$account|$month|$payee',
          accountId: account,
          date: payment.date,
          amount: amount,
          payee: payee,
          cleared: true,
        ),
      );
    }
  }
  return charges;
}

/// The plan returned by `GET /plans/{plan_id}` (the `data.plan` object), as
/// documented by YNAB's OpenAPI description, version 1.95.0. Amounts there
/// are milliunits: thousandths of the currency.
YnabPlan ynabPlanFromApi(Map<String, Object?> plan, {required Month current}) {
  List<Map> list(String key) => [
    for (final e in (plan[key] as List? ?? const []).cast<Map>())
      if (e['deleted'] != true) e,
  ];

  final payees = {for (final p in list('payees')) p['id']: p['name'] as String};
  final hiddenGroups = <String>{};
  final groups = <YnabGroup>[];
  final cardGroups = <String>{};
  for (final g in list('category_groups')) {
    final id = g['id'] as String;
    final name = g['name'] as String? ?? '';
    if (g['internal'] == true) continue;
    if (name == _cardGroup) {
      cardGroups.add(id);
      continue;
    }
    if (g['hidden'] == true) hiddenGroups.add(id);
    groups.add(YnabGroup(id: id, name: name));
  }

  final inflowCategories = <String>{};
  final cards = <String>[];
  final categories = <YnabCategory>[];
  final skippedGoals = <String>[];
  for (final c in list('categories')) {
    final id = c['id'] as String;
    final groupId = c['category_group_id'] as String? ?? '';
    final name = c['name'] as String? ?? '';
    if (cardGroups.contains(groupId)) {
      cards.add(name);
      continue;
    }
    // « Inflow: Ready to Assign » sits in the internal group, which the
    // budget does not list.
    if (!groups.any((g) => g.id == groupId)) {
      if (name.startsWith('Inflow')) inflowCategories.add(id);
      continue;
    }
    categories.add(
      YnabCategory(
        id: id,
        groupId: groupId,
        name: name,
        hidden: c['hidden'] == true || hiddenGroups.contains(groupId),
        goal: _goal(c, current, () => skippedGoals.add(name)),
      ),
    );
  }
  final kept = {for (final c in categories) c.id};
  String? category(Object? id) => kept.contains(id) ? id as String : null;

  final assignments = <(String, String), int>{};
  var months = 0;
  int? toAssign;
  for (final m in list('months')) {
    final key = (m['month'] as String? ?? '').padRight(7).substring(0, 7);
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(key)) continue;
    months++;
    if (key == current.key) toAssign = _cents(m['to_be_budgeted']);
    for (final c in (m['categories'] as List? ?? const []).cast<Map>()) {
      final id = category(c['id']);
      final amount = _cents(c['budgeted']);
      if (id != null && amount != 0 && c['deleted'] != true) {
        assignments[(id, key)] = amount;
      }
    }
  }

  final accounts = [
    for (final a in list('accounts'))
      YnabAccount(
        id: a['id'] as String,
        name: a['name'] as String? ?? '',
        type: _apiType(a['type'] as String?, onBudget: a['on_budget'] == true),
        balance: _cents(a['balance']),
        closed: a['closed'] == true,
        reconciledOn: switch (a['last_reconciled_at']) {
          final String at when DateTime.tryParse(at) != null => dayKey(
            DateTime.parse(at).toLocal(),
          ),
          _ => null,
        },
      ),
  ];

  final loanIds = {
    for (final a in accounts)
      if (a.type == loanType) a.id,
  };

  final parts = <String, List<Map>>{};
  for (final s in list('subtransactions')) {
    parts.putIfAbsent(s['transaction_id'] as String, () => []).add(s);
  }
  final transactions = <YnabTransaction>[];
  // What each line of a loan is, by its id.
  final debtTypes = <String, String>{};
  // The other half of a transfer made from a split names the split itself:
  // its own half is the part that moves money to that account.
  final partOf = <(String, String), String>{};
  for (final t in list('transactions')) {
    final id = t['id'] as String;
    final debt = t['debt_transaction_type'] as String?;
    if (debt != null) debtTypes[id] = debt;
    final base = (
      account: t['account_id'] as String,
      date: t['date'] as String,
      payee: switch (debt) {
        'interest' => interestPayee,
        'escrow' => insurancePayee,
        _ when loanIds.contains(t['account_id']) => _loanPayee(
          payees[t['payee_id']] ?? '',
          t['memo'] as String?,
          _cents(t['amount']),
        ),
        _ => payees[t['payee_id']] ?? '',
      },
      memo: t['memo'] as String? ?? '',
      cleared: t['cleared'] != 'uncleared',
      reconciled: t['cleared'] == 'reconciled',
    );
    final pieces = parts[id];
    if (pieces == null || pieces.isEmpty) {
      transactions.add(
        YnabTransaction(
          id: id,
          accountId: base.account,
          date: base.date,
          amount: _cents(t['amount']),
          payee: base.payee,
          memo: base.memo,
          categoryId: category(t['category_id']),
          inflow: inflowCategories.contains(t['category_id']),
          cleared: base.cleared,
          reconciled: base.reconciled,
          transferId: t['transfer_transaction_id'] as String?,
        ),
      );
      continue;
    }
    for (final s in pieces) {
      final to = s['transfer_account_id'] as String?;
      if (to != null) partOf[(id, to)] = s['id'] as String;
      final payee = payees[s['payee_id']] ?? s['payee_name'] as String?;
      final memo = s['memo'] as String?;
      transactions.add(
        YnabTransaction(
          id: s['id'] as String,
          accountId: base.account,
          date: base.date,
          amount: _cents(s['amount']),
          payee: payee == null || payee.isEmpty ? base.payee : payee,
          memo: memo == null || memo.isEmpty ? base.memo : memo,
          categoryId: category(s['category_id']),
          inflow: inflowCategories.contains(s['category_id']),
          cleared: base.cleared,
          reconciled: base.reconciled,
          transferId: s['transfer_transaction_id'] as String?,
        ),
      );
    }
  }
  final ids = {for (final t in transactions) t.id};
  final resolved = [
    for (final t in transactions)
      switch (t.transferId) {
        null => t,
        final other when ids.contains(other) => t,
        final other => switch (partOf[(other, t.accountId)]) {
          final part? => t.pairedWith(part),
          null => t,
        },
      },
  ];

  final scheduled = <YnabScheduled>[];
  final skippedScheduled = <String>[];
  final scheduledParts = {
    for (final s in list('scheduled_subtransactions'))
      s['scheduled_transaction_id'],
  };
  for (final s in list('scheduled_transactions')) {
    final payee = payees[s['payee_id']] ?? '';
    final frequency = s['frequency'] as String?;
    if (!_repeats.containsKey(frequency) || scheduledParts.contains(s['id'])) {
      skippedScheduled.add(payee);
      continue;
    }
    scheduled.add(
      YnabScheduled(
        id: s['id'] as String,
        accountId: s['account_id'] as String,
        date: s['date_next'] as String,
        amount: _cents(s['amount']),
        every: _repeats[frequency],
        payee: loanIds.contains(s['account_id'])
            ? _loanPayee(payee, s['memo'] as String?, _cents(s['amount']))
            : payee,
        memo: s['memo'] as String? ?? '',
        categoryId: category(s['category_id']),
        inflow: inflowCategories.contains(s['category_id']),
        transferAccountId: s['transfer_account_id'] as String?,
      ),
    );
  }

  final loans = {
    for (final a in list('accounts'))
      a['id'] as String: (
        rates: _periodic(a['debt_interest_rates']),
        escrow: _periodic(a['debt_escrow_amounts']),
      ),
  };
  final charged = <YnabTransaction>[];
  for (final (i, a) in accounts.indexed) {
    final (:rates, :escrow) = loans[a.id]!;
    if (a.type != loanType || (rates.isEmpty && escrow.isEmpty)) continue;
    final lines = [
      for (final t in resolved)
        if (t.accountId == a.id) t,
    ];
    final charges = _loanCharges(a.id, lines, debtTypes, rates, escrow);
    final bare = lines.fold(0, (sum, t) => sum + t.amount);
    // YNAB works in fractions of a cent: the last charge takes what rounding
    // each month leaves.
    final left = charges.fold(a.balance - bare, (sum, t) => sum - t.amount);
    if (charges.isNotEmpty && left.abs() <= charges.length) {
      charges.last = charges.last.of(charges.last.amount + left);
    }
    charged.addAll(charges);
    final rate = _at(rates, current.key);
    final insurance = _cents(_at(escrow, current.key));
    accounts[i] = YnabAccount(
      id: a.id,
      name: a.name,
      type: a.type,
      // The app of YNAB counts the charges it estimates in what is owed.
      balance: a.balance == bare
          ? charges.fold(bare, (sum, t) => sum + t.amount)
          : a.balance,
      closed: a.closed,
      reconciledOn: a.reconciledOn,
      loan: (rate: rate, insurance: insurance, other: null),
    );
  }

  return YnabPlan(
    name: plan['name'] as String? ?? '',
    source: YnabSource.api,
    accounts: accounts,
    groups: groups,
    categories: categories,
    assignments: assignments,
    transactions: [...resolved, ...charged],
    scheduled: scheduled,
    months: months,
    toAssign: toAssign,
    cardCategories: cards,
    skippedGoals: skippedGoals,
    skippedScheduled: skippedScheduled,
  );
}
