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

/// Opens auto-assign, on [option] when given.
Future<void> showAutoAssign(BuildContext context, {AutoAssign? option}) {
  return showPanel(context, (_) => AutoAssignPanel(option: option));
}

/// What each option of auto-assign would change in the month shown.
Map<AutoAssign, List<AutoChange>> autoPlans(
  BudgetData data,
  BudgetMonth budget,
) {
  final past = pastBudgets(data, budget.month);
  return {
    for (final option in AutoAssign.values)
      option: autoAssign(budget, past, option),
  };
}

/// What [changes] add to the amounts assigned.
int autoDelta(List<AutoChange> changes) =>
    changes.fold(0, (sum, c) => sum + c.target - c.line.assigned);

/// Applies [changes] as a single action.
Future<void> applyAuto(
  WidgetRef ref,
  Month month,
  AutoAssign option,
  List<AutoChange> changes,
) async {
  final repo = await ref.read(repositoryProvider.future);
  await repo.assignMany(month, {
    for (final c in changes) c.line.category.id: c.target,
  }, label: BudgetLabels.autoBatch(option, month));
}

/// Sets the amounts of every category of the month at once, one way among
/// several, after showing what would change.
class AutoAssignPanel extends ConsumerStatefulWidget {
  const AutoAssignPanel({super.key, this.option});

  final AutoAssign? option;

  @override
  ConsumerState<AutoAssignPanel> createState() => _AutoAssignPanelState();
}

class _AutoAssignPanelState extends ConsumerState<AutoAssignPanel> {
  late AutoAssign? _picked = widget.option;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final budget = ref.watch(budgetMonthProvider).value;
    final data = ref.watch(budgetDataProvider).value;
    if (budget == null || data == null) return const SizedBox(height: 120);
    final plans = autoPlans(data, budget);
    final picked = _picked;
    final changes = picked == null ? null : plans[picked]!;
    final after = budget.toAssignAfter(
      changes == null ? 0 : autoDelta(changes),
    );
    final wide = MediaQuery.sizeOf(context).width >= 600;

    final apply = PrimaryButton(
      label: changes == null
          ? l10n.budgetPickOption
          : changes.isEmpty
          ? l10n.budgetNothingToApply
          : l10n.budgetApplyTo(changes.length),
      onTap: changes == null || changes.isEmpty
          ? null
          : () async {
              await applyAuto(ref, budget.month, picked!, changes);
              if (context.mounted) Navigator.of(context).pop();
            },
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(
          title: l10n.budgetAutoAssign,
          subtitle: toAssignLine(budget),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Semantics(
                  container: true,
                  label: l10n.budgetAutoOptions,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      for (final option in AutoAssign.values)
                        _Option(
                          option: option,
                          month: budget.month,
                          changes: plans[option]!,
                          selected: option == picked,
                          onTap: () => setState(
                            () => _picked = option == picked ? null : option,
                          ),
                        ),
                    ],
                  ),
                ),
                Fold(
                  open: changes != null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: c.background,
                      borderRadius: BorderRadius.circular(m.radiusLarge),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: CapsLabel(
                            changes == null
                                ? l10n.budgetPreview
                                : changes.isEmpty
                                ? l10n.budgetNothingWouldChange
                                : l10n.budgetChanged(changes.length),
                          ),
                        ),
                        for (final change in (changes ?? const []).take(5))
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: c.line)),
                            ),
                            child: Row(
                              spacing: 10,
                              children: [
                                Expanded(
                                  child: Text(
                                    change.line.category.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                Amount(
                                  change.line.assigned,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.textTertiary,
                                  ),
                                ),
                                PcIcon(
                                  PcIcons.chevR,
                                  size: 16,
                                  color: c.textTertiary,
                                ),
                                Amount(
                                  change.target,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (changes != null && changes.length > 5)
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(
                              l10n.budgetOthers(changes.length - 5),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textTertiary,
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            spacing: 12,
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.budgetToAssignAfter,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                              Amount(
                                after,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: after < 0 ? c.bad : c.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: wide
              ? Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: l10n.commonCancel,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(flex: 2, child: apply),
                  ],
                )
              : apply,
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.option,
    required this.month,
    required this.changes,
    required this.selected,
    required this.onTap,
  });

  final AutoAssign option;
  final Month month;
  final List<AutoChange> changes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final (label, description) = BudgetLabels.autoOption(option, month);
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: BoxConstraints(minHeight: m.controlHeight + 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          border: Border.all(
            color: selected ? c.accent : c.line,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? c.accent : null,
                border: selected
                    ? null
                    : Border.all(color: c.textTertiary, width: 1.5),
              ),
              child: selected
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.onAccent,
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    description,
                    style: TextStyle(fontSize: 12, color: c.textTertiary),
                  ),
                ],
              ),
            ),
            changes.isEmpty
                ? Text(
                    l10n.budgetNoChange,
                    style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                  )
                : Amount(
                    autoDelta(changes),
                    plus: true,
                    style: const TextStyle(fontSize: 13.5),
                  ),
          ],
        ),
      ),
    );
  }
}
