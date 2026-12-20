import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';

/// Tells that transactions wait for a category, and opens their list.
/// Takes no room when there are none.
class UncategorizedNotice extends StatelessWidget {
  const UncategorizedNotice({super.key, required this.budget});

  final BudgetMonth budget;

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
          onTap: () => showPanel(context, (_) => const _UncategorizedPanel()),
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
                        uncategorizedLabel(count),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: c.warn,
                        ),
                      ),
                      Text(
                        'Déjà retirées du reste à attribuer',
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

class _UncategorizedPanel extends ConsumerWidget {
  const _UncategorizedPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final transactions =
        ref.watch(budgetMonthProvider).value?.uncategorized ?? const [];
    final accounts = {
      for (final a in ref.watch(budgetDataProvider).value?.accounts ?? const [])
        a.id: a.name,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(
          title: 'Opérations sans catégorie',
          subtitle: 'Choisissez une opération pour la ranger',
        ),
        if (transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Text(
              'Toutes les opérations ont une catégorie.',
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final t in transactions)
                  Tappable(
                    onTap: () =>
                        showTransactionForm(context, ref, transaction: t),
                    child: Container(
                      constraints: BoxConstraints(
                        minHeight: context.metrics.rowHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  t.payee.isEmpty ? 'Sans tiers' : t.payee,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  [
                                    shortDate(t.date!),
                                    ?accounts[t.accountId],
                                  ].join(' · '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Amount(
                            t.amount,
                            style: const TextStyle(fontSize: 14),
                          ),
                          PcIcon(
                            PcIcons.chevR,
                            size: 16,
                            color: c.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
