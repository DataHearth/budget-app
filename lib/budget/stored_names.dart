import '../data/database.dart';
import '../l10n/l10n.dart';
import 'account_types.dart';
import 'budget_math.dart';
import 'loans.dart';

// Every device of a budget compares the names the app itself writes in it, so
// they are stored in French whatever its language, and only shown translated.

/// What an account of [type] is called on screen.
String accountTypeLabel(String type) => switch (type) {
  checkingType => l10n.storedChecking,
  savingsType => l10n.storedSavings,
  cashType => l10n.storedCash,
  creditCardType => l10n.storedCreditCard,
  investmentType => l10n.storedInvestment,
  loanType => l10n.storedLoan,
  _ => type,
};

/// What [group] is called on screen. Only the group the app made for card
/// payments is translated, until its user renames it.
String groupLabel(GroupRow group) =>
    group.id == cardGroupId && group.name == cardGroupName
    ? l10n.storedCardPayments
    : group.name;

/// What [payee] is called on screen.
String payeeLabel(String payee) => switch (payee) {
  openingPayee => l10n.storedOpeningBalance,
  adjustmentPayee => l10n.storedAdjustment,
  interestPayee => l10n.storedInterest,
  insurancePayee => l10n.storedInsurance,
  loanOtherPayee => l10n.storedLoanOther,
  _ when payee.startsWith(transferPrefix) => l10n.storedTransfer(
    payee.substring(transferPrefix.length),
  ),
  _ => payee,
};

/// The payee to store for [label], as a field that showed [payeeLabel] of
/// [was] holds it once edited: left alone, it stores [was] again.
String storedPayee(String label, {String was = ''}) {
  if (label == payeeLabel(was)) return was;
  if (label == l10n.storedOpeningBalance) return openingPayee;
  if (label == l10n.storedAdjustment) return adjustmentPayee;
  if (label == l10n.storedInterest) return interestPayee;
  if (label == l10n.storedInsurance) return insurancePayee;
  if (label == l10n.storedLoanOther) return loanOtherPayee;
  return label;
}
