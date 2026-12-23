import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../budget/stored_names.dart';
import '../../data/database.dart';
import '../../import/rules.dart';
import '../../l10n/l10n.dart';

/// Where the category of a bank line waiting for a review comes from, or
/// why it has none.
enum ReviewReason {
  /// It seems to repeat a transaction the user entered by hand.
  duplicate,
  split,

  /// It answers to a scheduled transaction of its account.
  scheduled,

  /// The rule of its payee filed it.
  rule,

  /// The user filed it.
  chosen,

  /// It has no category yet, and cannot be approved before it gets one.
  missing,
}

/// A bank line waiting for a review, with what its card and its row say.
class ReviewLine {
  const ReviewLine({
    required this.t,
    required this.reason,
    this.entered,
    this.account,
    this.category,
  });

  final TransactionRow t;
  final ReviewReason reason;

  /// The transaction entered by hand it seems to repeat.
  final TransactionRow? entered;
  final AccountRow? account;

  /// The name of its category; null when it has none.
  final String? category;

  String get payee =>
      t.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(t.payee);
  bool get duplicate => entered != null;
  bool get split => reason == ReviewReason.split;

  /// Can be approved as it stands.
  bool get ready => !duplicate && reason != ReviewReason.missing;

  /// Money going out, which can be shared between categories.
  bool get splittable => !duplicate && t.amount < 0 && t.transferId == null;
}

/// The bank lines of [data] waiting for a review, latest first.
List<ReviewLine> reviewLines(BudgetData data) {
  final entered = {for (final d in data.duplicates) d.bank.id: d.entered};
  final accounts = {for (final a in data.accounts) a.id: a};
  final categories = {for (final c in data.categories) c.id: c.name};
  ReviewLine lineOf(TransactionRow t) {
    final account = accounts[t.accountId];
    final match = entered[t.id];
    if (match != null) {
      return ReviewLine(
        t: t,
        reason: ReviewReason.duplicate,
        entered: match,
        account: account,
        category: l10n.reviewDuplicateTitle,
      );
    }
    if (t.isSplit) {
      return ReviewLine(
        t: t,
        reason: ReviewReason.split,
        account: account,
        category: l10n.transactionSplitValue(t.splitShares.length),
      );
    }
    final name = t.transferId != null
        ? l10n.commonTransfer
        : t.inflow
        ? l10n.registerInflow
        : categories[t.categoryId];
    // An account out of the budget files nothing.
    final tracked = account?.kind == 'tracking';
    if (name == null && !tracked) {
      return ReviewLine(t: t, reason: ReviewReason.missing, account: account);
    }
    final planned = data.scheduled.any(
      (s) =>
          !s.deleted &&
          s.accountId == t.accountId &&
          s.payee == t.payee &&
          s.amount == t.amount &&
          s.categoryId == t.categoryId,
    );
    final byRule =
        t.categoryId != null &&
        payeeFor(
              t.bankLabel,
              data.payees,
              data.payeeRules,
              amount: t.amount,
              accountId: t.accountId,
            )?.categoryId ==
            t.categoryId;
    return ReviewLine(
      t: t,
      reason: planned
          ? ReviewReason.scheduled
          : byRule
          ? ReviewReason.rule
          : ReviewReason.chosen,
      account: account,
      category: name ?? '',
    );
  }

  return [for (final t in awaitingReview(data)) lineOf(t)];
}

/// The last three transactions of the payee of [line], the review aside.
List<TransactionRow> previousOf(BudgetData data, ReviewLine line) {
  final name = line.t.payee.toLowerCase();
  if (name.isEmpty) return const [];
  final all = [
    for (final t in data.transactions)
      if (!t.deleted &&
          !t.pending &&
          t.date != null &&
          t.id != line.t.id &&
          t.id != line.entered?.id &&
          t.payee.toLowerCase() == name)
        t,
  ]..sort((a, b) => b.date!.compareTo(a.date!));
  return all.take(3).toList();
}
