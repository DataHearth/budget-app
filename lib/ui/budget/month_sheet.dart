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

Future<void> showMonthPicker(BuildContext context) {
  return showPanel(context, (_) => const _MonthPanel());
}

class _MonthPanel extends ConsumerWidget {
  const _MonthPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final shown = ref.watch(monthProvider);
    final today = Month.of(ref.watch(todayProvider));
    final data = ref.watch(budgetDataProvider).value;
    var first = today.previous.previous.previous;
    if (shown.compareTo(first) < 0) first = shown;
    var last = today.next.next;
    if (shown.compareTo(last) > 0) last = shown;
    final months = [
      for (var month = first; month.compareTo(last) <= 0; month = month.next)
        month,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(title: 'Choisir un mois'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            children: [
              for (final month in months)
                _MonthRow(
                  month: month,
                  isToday: month == today,
                  selected: month == shown,
                  toAssign: data == null
                      ? null
                      : computeBudget(data, month).toAssign,
                  onTap: () {
                    ref.read(monthProvider.notifier).show(month);
                    Navigator.of(context).pop();
                  },
                  colors: c,
                  metrics: m,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({
    required this.month,
    required this.isToday,
    required this.selected,
    required this.toAssign,
    required this.onTap,
    required this.colors,
    required this.metrics,
  });

  final Month month;
  final bool isToday;
  final bool selected;
  final int? toAssign;
  final VoidCallback onTap;
  final PeculeColors colors;
  final PeculeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final left = toAssign;
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: Container(
        constraints: BoxConstraints(minHeight: metrics.controlHeight + 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          borderRadius: BorderRadius.circular(metrics.radius),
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
                    '${monthTitle(month)}${isToday ? ' · mois en cours' : ''}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  if (left != null)
                    Amount.text(
                      toAssignLine(left),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: left < 0
                            ? c.bad
                            : left > 0 && selected
                            ? c.accentText
                            : c.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            if (selected) PcIcon(PcIcons.check, color: c.accentText),
          ],
        ),
      ),
    );
  }
}
