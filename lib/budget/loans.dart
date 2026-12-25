import '../core/month.dart';
import '../data/database.dart';
import 'budget_math.dart';

/// What a loan is charged each month: [rate] in thousandths of a percent a
/// year (5900 is 5.9 %), [insurance] in cents, and [other] in cents too, below
/// zero for a reduction.
typedef LoanTerms = ({int? rate, int? insurance, int? other});

// Payees of the lines the app writes on a loan, see `stored_names.dart`.
const interestPayee = 'Intérêts';
const insurancePayee = 'Assurance';
const loanOtherPayee = 'Autres frais';

/// A line to write on a loan. Its [id] comes from the loan, the month and what
/// is charged: two devices write the same one, and one the user deleted is
/// known not to be wanted.
typedef LoanCharge = ({
  String id,
  String accountId,
  String date,
  int amount,
  String payee,
});

/// Thousandths of a percent typed as a yearly rate, `5,9` or `5.9 %`, or null
/// when it is not one.
int? parseRate(String input) {
  final text = input
      .replaceAll(RegExp(r'[\s\u00A0\u202F%]'), '')
      .replaceAll(',', '.');
  if (!RegExp(r'^\d{1,2}(\.\d{1,3})?$').hasMatch(text)) return null;
  return (double.parse(text) * 1000).round();
}

/// A month of interest on [owed], in cents.
int monthlyInterest(int owed, int rate) =>
    (owed * rate / (1000 * 100 * 12)).round();

/// What [loan] is still to be charged up to [today], from its lines in [rows].
///
/// A month is charged once a payment is made in it, on what was owed when the
/// month before ended. Whatever already bears the payee of a charge that month
/// stands for it: the user, or YNAB, wrote it first. So does a line of
/// [scheduled] that bears it, whose own date comes later in the month.
List<LoanCharge> loanCharges(
  AccountRow loan,
  Iterable<TransactionRow> rows,
  DateTime today, {
  Iterable<ScheduledRow> scheduled = const [],
}) {
  final from = loan.loanFrom;
  if (from == null || loan.deleted) return const [];
  final own = [
    for (final t in rows)
      if (t.accountId == loan.id && t.date != null) t,
  ];
  // A line whose writing was undone no longer says which account it was on.
  final ids = {for (final t in rows) t.id};
  final live = [
    for (final t in own)
      if (!t.deleted) t,
  ];
  final planned = {
    for (final s in scheduled)
      if (!s.deleted && s.accountId == loan.id && s.every != null) s.payee,
  };
  final charges = <LoanCharge>[];
  for (
    var month = Month.parse(from);
    month.compareTo(Month.of(today)) <= 0;
    month = month.next
  ) {
    final start = '${month.key}-01';
    final inMonth = [
      for (final t in live)
        if (t.date!.startsWith(month.key)) t,
    ];
    final payments = [
      for (final t in inMonth)
        if (t.amount > 0 &&
            t.date!.compareTo(dayKey(today)) <= 0 &&
            !const {
              openingPayee,
              adjustmentPayee,
              loanOtherPayee,
            }.contains(t.payee))
          t.date!,
    ]..sort();
    if (payments.isEmpty) continue;
    var before = 0;
    var opened = false;
    for (final t in live) {
      if (t.date!.compareTo(start) >= 0) continue;
      opened = true;
      before += t.amount;
    }
    for (final c in charges) {
      before += c.date.compareTo(start) < 0 ? c.amount : 0;
    }
    // A loan entered this month owes its opening balance.
    if (!opened) {
      for (final t in inMonth) {
        if (t.payee == openingPayee) before += t.amount;
      }
    }
    for (final (kind, payee, amount) in [
      (
        'interest',
        interestPayee,
        before < 0 ? monthlyInterest(before, loan.loanRate ?? 0) : 0,
      ),
      ('insurance', insurancePayee, -(loan.loanInsurance ?? 0)),
      ('other', loanOtherPayee, -(loan.loanOther ?? 0)),
    ]) {
      final id = '${loan.id}|${month.key}|$kind';
      if (amount == 0 ||
          ids.contains(id) ||
          planned.contains(payee) ||
          inMonth.any((t) => t.payee == payee)) {
        continue;
      }
      charges.add((
        id: id,
        accountId: loan.id,
        date: payments.first,
        amount: amount,
        payee: payee,
      ));
    }
  }
  return charges;
}
