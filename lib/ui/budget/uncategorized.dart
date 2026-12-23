import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// Tells that transactions wait for a category, and leads to them.
/// Takes no room when there are none.
class UncategorizedNotice extends StatelessWidget {
  const UncategorizedNotice({
    super.key,
    required this.budget,
    required this.onTap,
  });

  final BudgetMonth budget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = budget.uncategorized.length;
    if (count == 0) return const SizedBox.shrink();
    final c = context.colors;
    final m = context.metrics;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: c.warnBackground,
        borderRadius: BorderRadius.circular(m.radiusLarge),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radiusLarge),
          child: Container(
            constraints: BoxConstraints(minHeight: m.rowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        l10n.commonUncategorized(count),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: c.warn,
                        ),
                      ),
                      Text(
                        l10n.budgetAlreadyTaken(count),
                        style: TextStyle(fontSize: 12.5, color: c.warn),
                      ),
                    ],
                  ),
                ),
                Amount(
                  budget.uncategorizedTotal,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: c.warn,
                  ),
                ),
                PcIcon(PcIcons.chevR, size: 16, color: c.warn),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
