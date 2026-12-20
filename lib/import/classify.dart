import '../budget/budget_math.dart';
import '../data/database.dart';
import 'rules.dart';
import 'statement.dart';

enum LineStatus {
  /// Not in the account yet.
  fresh,

  /// The user already entered it by hand: the import confirms that
  /// transaction instead of adding one.
  match,

  /// Already imported from an earlier file.
  duplicate,

  /// Its date or its amount could not be read.
  unreadable,
}

/// What an import did with the lines of its file.
typedef ImportCounts = ({
  int added,
  int merged,
  int duplicates,
  int unreadable,
});

class ImportRow {
  const ImportRow(this.line, this.status, {this.entered, this.rule});

  final StatementLine line;
  final LineStatus status;

  /// The hand-entered transaction a [LineStatus.match] answers to.
  final TransactionRow? entered;

  /// The payee whose rule catches the line: it names the line and files it.
  final PayeeRow? rule;

  String get payee => rule?.name ?? payeeOf(line.label);
}

/// Sorts the [lines] of a file bound for [accountId] against the
/// [transactions] the budget already holds. Each transaction answers for one
/// line only, so a statement with two identical payments keeps both. The
/// rules of [payees] name and file the lines they catch.
List<ImportRow> classifyLines(
  List<StatementLine> lines,
  String accountId,
  List<TransactionRow> transactions, {
  List<PayeeRow> payees = const [],
}) {
  final held = [
    for (final t in transactions)
      if (!t.deleted && t.date != null && t.accountId == accountId) t,
  ];
  final taken = <String>{};
  final status = List<LineStatus?>.filled(lines.length, null);
  final entered = <int, TransactionRow>{};

  // Lines already imported are settled first: a hand-entered transaction
  // must stay free for the line that has no other explanation.
  for (final (i, line) in lines.indexed) {
    if (!line.readable) {
      status[i] = LineStatus.unreadable;
      continue;
    }
    final twin = held
        .where(
          (t) =>
              !taken.contains(t.id) &&
              t.bankLabel.isNotEmpty &&
              t.bankLabel == line.label &&
              t.date == line.date &&
              t.amount == line.amount,
        )
        .firstOrNull;
    if (twin != null) {
      taken.add(twin.id);
      status[i] = LineStatus.duplicate;
    }
  }
  for (final (i, line) in lines.indexed) {
    if (status[i] != null) continue;
    final date = DateTime.parse(line.date!);
    TransactionRow? closest;
    var gap = duplicateWindow + 1;
    for (final t in held) {
      if (taken.contains(t.id) ||
          t.pending ||
          t.bankLabel.isNotEmpty ||
          t.amount != line.amount) {
        continue;
      }
      final days = date.difference(DateTime.parse(t.date!)).inDays.abs();
      if (days < gap) {
        closest = t;
        gap = days;
      }
    }
    if (closest == null) {
      status[i] = LineStatus.fresh;
    } else {
      taken.add(closest.id);
      status[i] = LineStatus.match;
      entered[i] = closest;
    }
  }
  return [
    for (final (i, line) in lines.indexed)
      ImportRow(
        line,
        status[i]!,
        entered: entered[i],
        rule: line.readable ? ruleFor(line.label, payees) : null,
      ),
  ];
}
