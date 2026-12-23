import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'note_field.dart';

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
    final today = ref.watch(currentMonthProvider);
    final data = ref.watch(budgetDataProvider).value;
    var first = today.previous.previous.previous;
    if (shown.compareTo(first) < 0) first = shown;
    var last = today.next.next;
    if (shown.compareTo(last) > 0) last = shown;
    final months = [
      for (var month = first; month.compareTo(last) <= 0; month = month.next)
        month,
    ];
    final note =
        data?.monthNotes.where((n) => n.id == shown.key).firstOrNull?.note ??
        '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.budgetPickMonth),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final month in months)
                  _MonthRow(
                    month: month,
                    isToday: month == today,
                    selected: month == shown,
                    budget: data == null ? null : computeBudget(data, month),
                    onTap: () {
                      ref.read(monthProvider.notifier).show(month);
                      Navigator.of(context).pop();
                    },
                    colors: c,
                    metrics: m,
                  ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Tappable(
                        onTap: () async {
                          final repo = await ref.read(
                            repositoryProvider.future,
                          );
                          await repo.copyAssignments(
                            shown,
                            shown.next,
                            label: l10n.budgetCopyBatch(monthYear(shown.next)),
                          );
                          ref.read(monthProvider.notifier).show(shown.next);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: m.controlHeight,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: c.line),
                            borderRadius: BorderRadius.circular(m.radius),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 8,
                            children: [
                              const PcIcon(PcIcons.repeat, size: 16),
                              Flexible(
                                child: Text(
                                  l10n.budgetCopyTo(monthYear(shown.next)),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      NoteField(
                        key: ValueKey(shown),
                        label: Text(
                          l10n.budgetMonthNote(monthYear(shown)),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                        name: l10n.budgetMonthNote(monthYear(shown)),
                        hint: l10n.budgetMonthNoteHint,
                        initial: note,
                        onSave: (repo, text) => repo.setMonthNote(
                          shown,
                          text,
                          label: l10n.budgetMonthNote(monthYear(shown)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            label: l10n.commonDone,
            onTap: () => Navigator.of(context).pop(),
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
    required this.budget,
    required this.onTap,
    required this.colors,
    required this.metrics,
  });

  final Month month;
  final bool isToday;
  final bool selected;
  final BudgetMonth? budget;
  final VoidCallback onTap;
  final PeculeColors colors;
  final PeculeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final budget = this.budget;
    final left = budget?.toAssign ?? 0;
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
                    '${monthTitle(month)}${isToday ? l10n.budgetCurrentMonthSuffix : ''}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  if (budget != null)
                    Amount.text(
                      toAssignLine(budget),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: budget.shortfall?.toCheck ?? false
                            ? c.warn
                            : left < 0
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
