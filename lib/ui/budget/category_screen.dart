import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../widgets.dart';
import 'assign_sheet.dart';

/// Everything about one category for the month shown: what is available and
/// why, its goal, its recent months and the month's transactions.
class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final budget = ref.watch(budgetMonthProvider).value;
    final data = ref.watch(budgetDataProvider).value;
    final line = budget?.categories
        .where((l) => l.category.id == categoryId)
        .firstOrNull;
    if (budget == null || data == null || line == null) {
      return const Scaffold(body: PendingScreen('Catégorie introuvable'));
    }
    final month = budget.month;
    final transactions =
        data.transactions
            .where(
              (t) =>
                  !t.deleted &&
                  t.categoryId == categoryId &&
                  (t.date ?? '').startsWith(month.key),
            )
            .toList()
          ..sort((a, b) => b.date!.compareTo(a.date!));
    final history = <(Month, int)>[];
    for (var past = month, i = 0; i < 6; past = past.previous, i++) {
      final spent = computeBudget(
        data,
        past,
      ).categories.where((l) => l.category.id == categoryId).first.activity;
      history.insert(0, (past, -spent));
    }

    Widget card({required Widget child, EdgeInsets? padding}) => Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(m.radiusLarge),
        border: Border.all(color: c.line),
      ),
      child: child,
    );

    Widget row(String label, int cents) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
          Amount(cents, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: m.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 4,
                children: [
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: 'Retour au budget',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        line.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    children: [
                      card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 2,
                                    children: [
                                      const CapsLabel('Disponible'),
                                      Amount(
                                        line.available,
                                        style: TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w600,
                                          color: line.available < 0
                                              ? c.bad
                                              : c.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  statusLabel(line.status),
                                  line.status,
                                ),
                              ],
                            ),
                            Amount.text(
                              statusHint(line, month),
                              style: TextStyle(
                                fontSize: 13,
                                color: hintColor(c, line.status),
                              ),
                            ),
                            Material(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(m.radius),
                              child: InkWell(
                                onTap: () =>
                                    showAssign(context, categoryId: categoryId),
                                borderRadius: BorderRadius.circular(m.radius),
                                child: Container(
                                  constraints: BoxConstraints(
                                    minHeight: m.controlHeight,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Attribuer',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.onAccent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        container: true,
                        label: 'Détail du disponible',
                        child: card(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              row(
                                'Report de ${monthName(month.previous)}',
                                line.carry,
                              ),
                              Divider(height: 1, color: c.line),
                              row('Attribué ce mois-ci', line.assigned),
                              Divider(height: 1, color: c.line),
                              row('Activité', line.activity),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 10,
                          children: [
                            Row(
                              spacing: 8,
                              children: [
                                PcIcon(
                                  PcIcons.target,
                                  size: 16,
                                  color: c.textTertiary,
                                ),
                                const CapsLabel('Objectif'),
                              ],
                            ),
                            Amount.text(
                              goalText(line.category, month),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (line.hasGoal)
                              Meter(
                                percent: line.percent,
                                color: meterColor(c, line.status),
                                height: 6,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            const CapsLabel('Dépenses des 6 derniers mois'),
                            _History(history: history),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: CapsLabel('Activité du mois'),
                      ),
                      const SizedBox(height: 8),
                      card(
                        padding: EdgeInsets.zero,
                        child: transactions.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'Aucune dépense ce mois-ci.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: c.textSecondary,
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (final (i, t) in transactions.indexed)
                                    Container(
                                      constraints: BoxConstraints(
                                        minHeight: m.rowHeight,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        border: i == 0
                                            ? null
                                            : Border(
                                                top: BorderSide(color: c.line),
                                              ),
                                      ),
                                      child: Row(
                                        spacing: 12,
                                        children: [
                                          SizedBox(
                                            width: 52,
                                            child: Text(
                                              shortDate(t.date!),
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: c.textTertiary,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              t.payee,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          Amount(
                                            t.amount,
                                            style: const TextStyle(
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.history});

  /// Oldest first; amounts spent, positive.
  final List<(Month, int)> history;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = history.fold(0, (max, h) => h.$2 > max ? h.$2 : max);
    return Semantics(
      label: [
        for (final (month, spent) in history)
          '${monthName(month)} : ${(spent / 100).round()} euros',
      ].join(', '),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              for (final (i, (month, spent)) in history.indexed)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 6,
                    children: [
                      Flexible(
                        child: FractionallySizedBox(
                          heightFactor: top == 0
                              ? 0.02
                              : (spent / top).clamp(0.02, 1),
                          alignment: Alignment.bottomCenter,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: i == history.length - 1
                                  ? c.accent
                                  : c.chartOther,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      Text(
                        monthName(month).substring(0, 3),
                        style: TextStyle(fontSize: 11, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
