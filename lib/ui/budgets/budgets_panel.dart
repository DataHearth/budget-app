import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/budgets.dart';
import '../../app/providers.dart';
import '../../budget/settings.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'manage_budget.dart';

/// A budget of this device as its list shows it.
typedef BudgetEntry = ({String id, String name, bool open, String? closed});

/// The budgets of this device. The others are named and dated as of the last
/// time they closed.
final budgetEntriesProvider = Provider.autoDispose<List<BudgetEntry>>((ref) {
  final open = ref.watch(openBudgetProvider);
  final name = open.problem != null
      ? null
      : ref.watch(
          budgetDataProvider.select(
            (d) =>
                d.value == null ? null : readSettings(d.value!.settings).name,
          ),
        );
  final now = ref.watch(clockProvider)();
  return [
    for (final b in ref.watch(deviceBudgetsProvider).value ?? const [])
      (
        id: b.id,
        name:
            (b.id == open.id ? name : null) ?? b.name ?? l10n.settingsUntitled,
        open: b.id == open.id,
        closed: b.lastOpen == null
            ? null
            : BudgetsLabels.openedOn(b.lastOpen!, now),
      ),
  ];
});

/// Opens the list of budgets, to open another one or create one.
Future<void> showBudgets(BuildContext context) => showPanel(
  context,
  (context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PanelHeader(title: l10n.budgetsTitle),
      const Flexible(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: 12),
          child: _BudgetList(withOpen: true),
        ),
      ),
    ],
  ),
);

class _BudgetList extends ConsumerWidget {
  const _BudgetList({required this.withOpen});

  /// Lists the budget open too.
  final bool withOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in ref.watch(budgetEntriesProvider))
          if (withOpen || !b.open)
            _BudgetRow(
              icon: b.open ? PcIcons.check : PcIcons.budget,
              title: b.name,
              text: b.open ? l10n.budgetsOpen : b.closed,
              selected: b.open,
              // Opening another one takes the panel away with this one.
              onTap: b.open
                  ? () => Navigator.pop(context)
                  : () => unawaited(budgets.switchTo(b.id)),
              // Not from a budget that does not open: its list only leads out.
              onManage: withOpen
                  ? () => showBudgetManager(context, id: b.id, name: b.name)
                  : null,
            ),
        _BudgetRow(
          icon: PcIcons.plus,
          title: l10n.commonNewBudget,
          text: l10n.budgetsCreateText,
          onTap: () => unawaited(budgets.create()),
        ),
        _BudgetRow(
          icon: PcIcons.devices,
          title: l10n.syncJoin,
          text: l10n.budgetsJoinText,
          onTap: () => unawaited(budgets.create(joining: true)),
        ),
      ],
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
    this.onManage,
    this.selected = false,
  });

  final String icon;
  final String title;
  final String? text;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Tappable(
      onTap: onTap,
      selected: selected,
      radius: 0,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.fromLTRB(20, 8, onManage == null ? 20 : 8, 8),
        child: Row(
          spacing: 14,
          children: [
            PcIcon(icon, color: selected ? c.accentText : c.textSecondary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (text case final text?)
                    Text(
                      text,
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return ColoredBox(
      color: selected ? c.accentSoft : Colors.transparent,
      child: Row(
        children: [
          Expanded(child: row),
          if (onManage case final onManage?)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconAction(
                icon: PcIcon(
                  PcIcons.more,
                  size: 24,
                  stroke: 3,
                  color: c.textSecondary,
                ),
                label: l10n.budgetsManageOne(title),
                onTap: onManage,
              ),
            ),
        ],
      ),
    );
  }
}

/// In place of a budget that cannot be read: the others still open.
class BrokenBudgetScreen extends ConsumerWidget {
  const BrokenBudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final broken = ref
        .watch(budgetEntriesProvider)
        .where((b) => b.open)
        .firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Center(child: PcIcon(PcIcons.warn, size: 32, color: c.warn)),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.budgetsBroken(broken?.name ?? l10n.settingsUntitled),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    l10n.budgetsBrokenText,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.textSecondary),
                  ),
                  Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        context.metrics.radiusLarge,
                      ),
                      side: BorderSide(color: c.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: const _BudgetList(withOpen: false),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
