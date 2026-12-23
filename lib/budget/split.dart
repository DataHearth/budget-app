import 'dart:convert';

import '../data/database.dart';

/// What one category gets of a transaction: signed like the transaction.
typedef SplitShare = ({String categoryId, int amount});

/// [shares] as the `split` column stores them; null for fewer than two,
/// which is no split.
String? encodeSplit(List<SplitShare> shares) => shares.length < 2
    ? null
    : jsonEncode([
        for (final s in shares) {'category': s.categoryId, 'amount': s.amount},
      ]);

/// The shares written by [encodeSplit]; empty for anything else.
List<SplitShare> decodeSplit(String? stored) {
  if (stored == null || stored.isEmpty) return const [];
  try {
    final list = jsonDecode(stored);
    if (list is! List) return const [];
    final shares = [
      for (final line in list)
        if (line case {
          'category': final String category,
          'amount': final int amount,
        })
          (categoryId: category, amount: amount),
    ];
    return shares.length < 2 ? const [] : shares;
  } on FormatException {
    return const [];
  }
}

/// [shares] once the last one takes what they lack to add up to [amount], or
/// null when nothing has to change.
List<SplitShare>? sharedOut(List<SplitShare> shares, int amount) {
  if (shares.isEmpty) return null;
  final gap = amount - shares.fold<int>(0, (sum, s) => sum + s.amount);
  if (gap == 0) return null;
  final last = shares.last;
  return [
    ...shares.take(shares.length - 1),
    (categoryId: last.categoryId, amount: last.amount + gap),
  ];
}

extension TransactionShares on TransactionRow {
  /// The categories this transaction is split between; empty when it is not.
  List<SplitShare> get splitShares => decodeSplit(split);

  bool get isSplit => splitShares.isNotEmpty;

  /// What each category got of it: its shares when split, otherwise its
  /// whole amount for its category, if any.
  List<SplitShare> get shares {
    final split = splitShares;
    if (split.isNotEmpty) return split;
    final category = categoryId;
    return category == null || inflow
        ? const []
        : [(categoryId: category, amount: amount)];
  }

  /// The part of it filed under [category], as a transaction of that
  /// amount; null when it has none.
  TransactionRow? partFor(String category) {
    if (!isSplit) return categoryId == category ? this : null;
    final part = splitShares
        .where((s) => s.categoryId == category)
        .fold(0, (sum, s) => sum + s.amount);
    return splitShares.any((s) => s.categoryId == category)
        ? copyWith(amount: part)
        : null;
  }
}

extension ScheduledShares on ScheduledRow {
  /// The categories each occurrence is split between; empty when it is not.
  List<SplitShare> get splitShares => decodeSplit(split);
}
