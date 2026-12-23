import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../widgets.dart';

/// What [t] put in [category], as a transaction of that amount: all of it,
/// or for a split one its share, which says so in its note. Null when it
/// put nothing there.
TransactionRow? categoryPart(TransactionRow t, String category) {
  final part = t.partFor(category);
  if (part == null || !t.isSplit) return part;
  return part.copyWith(memo: TxnLabels.partOf(t.memo, t.amount));
}

/// The category a register shows for [t]: its own, or how many it is split
/// between.
String? splitCategoryLabel(TransactionRow t) =>
    t.isSplit ? l10n.transactionSplitShort(t.splitShares.length) : null;

/// Says a transaction of a register is split between categories.
class SplitMark extends StatelessWidget {
  const SplitMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: l10n.transactionSplitMark,
      child: PcIcon(
        PcIcons.split,
        size: 16,
        color: context.colors.textTertiary,
      ),
    );
  }
}

/// The shares of a split transaction, each with its category.
class SplitDetail extends StatelessWidget {
  const SplitDetail({super.key, required this.t, required this.data});

  final TransactionRow t;
  final BudgetData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final names = {for (final cat in data.categories) cat.id: cat.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        CapsLabel(l10n.transactionSplit),
        for (final share in t.splitShares)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    names[share.categoryId] ?? '—',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
                Amount(share.amount, style: const TextStyle(fontSize: 13.5)),
              ],
            ),
          ),
      ],
    );
  }
}
