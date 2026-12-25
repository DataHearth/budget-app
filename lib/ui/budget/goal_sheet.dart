import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

Future<void> showGoal(BuildContext context, {required String categoryId}) {
  return showPanel(context, (_) => GoalPanel(categoryId: categoryId));
}

List<(String, String, String, String)> get _kinds => [
  (
    'monthly',
    l10n.commonEveryMonth,
    l10n.budgetGoalMonthlyHint,
    l10n.budgetGoalMonthlyAmount,
  ),
  (
    'yearly',
    l10n.budgetGoalYearly,
    l10n.budgetGoalYearlyHint,
    l10n.budgetGoalYearlyAmount,
  ),
  (
    'target',
    l10n.budgetGoalTarget,
    l10n.budgetGoalTargetHint,
    l10n.budgetGoalTargetAmount,
  ),
  (
    'balance',
    l10n.budgetGoalReserve,
    l10n.budgetGoalReserveHint,
    l10n.budgetGoalReserve,
  ),
];

const _days = [1, 5, 12, 15, null];

/// Months between two due dates offered for a yearly goal.
const _periods = [2, 3, 6, 12, 24];

/// Opens the goal editor of a category: « Modifier » when it has a goal,
/// « Ajouter un objectif » otherwise.
class GoalLink extends ConsumerWidget {
  const GoalLink(this.line, {super.key});

  final CategoryBudget line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tappable(
          onTap: () => showGoal(context, categoryId: line.category.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            child: Text(
              line.hasGoal ? l10n.commonEdit : l10n.budgetAddGoal,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.accentText,
              ),
            ),
          ),
        ),
        if (line.hasGoal)
          IconAction(
            icon: const PcIcon(PcIcons.trash, size: 18),
            label: l10n.budgetDeleteGoal,
            size: 32,
            onTap: () async {
              final confirmed = await confirmPanel(
                context,
                title: l10n.budgetDeleteGoalTitle,
                text: l10n.budgetDeleteGoalText(line.category.name),
              );
              if (!confirmed) return;
              final repo = await ref.read(repositoryProvider.future);
              await repo.setGoal(line.category);
            },
          ),
      ],
    );
  }
}

/// Sets, changes or removes the goal of a category.
class GoalPanel extends ConsumerStatefulWidget {
  const GoalPanel({super.key, required this.categoryId});

  final String categoryId;

  @override
  ConsumerState<GoalPanel> createState() => _GoalPanelState();
}

class _GoalPanelState extends ConsumerState<GoalPanel> {
  final _amount = TextEditingController();
  String? _kind;
  int? _day;
  Month? _due;
  var _every = 12;
  var _refill = false;
  var _repeat = false;
  var _snooze = false;
  var _pickingDay = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Month _defaultDue(String kind, Month month) =>
      month.plus(kind == 'yearly' ? _every : 6);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final budget = ref.watch(budgetMonthProvider).value;
    final line = budget?.categories
        .where((l) => l.category.id == widget.categoryId)
        .firstOrNull;
    if (budget == null || line == null) return const SizedBox(height: 120);
    final category = line.category;
    final month = budget.month;
    if (_kind == null) {
      _kind = category.goalKind ?? 'monthly';
      _day = category.goalDay;
      _due = category.goalMonth == null ? null : goalDueMonth(category, month);
      _every = goalPeriod(category);
      _refill = category.goalRefill;
      _repeat = category.goalRepeat;
      _snooze = category.goalSnoozed == month.key;
      if (category.goalAmount != null) {
        _amount.text = entryCents(category.goalAmount!);
      }
    }
    final kind = _kind!;
    final dated = kind == 'yearly' || kind == 'target';
    final due = dated ? _due ?? _defaultDue(kind, month) : null;
    final amount = parseCents(_amount.text) ?? 0;
    final snoozed = _snooze
        ? month.key
        : category.goalSnoozed == month.key
        ? null
        : category.goalSnoozed;
    final preview = category.copyWith(
      goalKind: Value(kind),
      goalAmount: Value(amount),
      goalDay: Value(kind == 'monthly' ? _day : null),
      goalMonth: Value(due?.key),
      goalEvery: Value(kind == 'yearly' && _every != 12 ? _every : null),
      goalRefill: (kind == 'monthly' || kind == 'yearly') && _refill,
      goalRepeat: kind == 'target' && _repeat,
      goalSnoozed: Value(snoozed),
    );
    final assigned = {
      for (final a
          in ref.watch(budgetDataProvider).value?.assignments ??
              const <AssignmentRow>[])
        if (a.categoryId == category.id) a.month: a.amount,
    };
    final missing = math.max(
      0,
      goalNeed(
            preview,
            month,
            line.carry,
            setAside: goalSetAside(preview, month, (m) => assigned[m.key] ?? 0),
          ) -
          line.assigned,
    );
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final plan = _snooze
        ? l10n.budgetSnoozed
        : amount == 0
        ? l10n.budgetGoalHint
        : missing > 0
        ? l10n.budgetGoalBehind(formatCents(missing))
        : l10n.budgetGoalMet;

    Future<void> save({required bool remove}) async {
      final repo = await ref.read(repositoryProvider.future);
      if (remove) {
        await repo.setGoal(category);
      } else {
        await repo.setGoal(
          category,
          kind: kind,
          amount: amount,
          day: preview.goalDay,
          month: preview.goalMonth,
          every: preview.goalEvery,
          refill: preview.goalRefill,
          repeat: preview.goalRepeat,
          snoozed: preview.goalSnoozed,
        );
      }
      if (context.mounted) Navigator.of(context).pop();
    }

    Widget label(String text) => Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: c.textSecondary,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.budgetGoalOf(category.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Semantics(
                  container: true,
                  label: l10n.budgetGoalType,
                  child: Column(
                    spacing: 8,
                    children: [
                      for (var row = 0; row < _kinds.length; row += 2)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 8,
                            children: [
                              for (final (id, name, hint, _)
                                  in _kinds.skip(row).take(2))
                                Expanded(
                                  child: _KindBox(
                                    name: name,
                                    hint: hint,
                                    selected: id == kind,
                                    onTap: () => setState(() => _kind = id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                LabeledField(
                  label: _kinds.firstWhere((k) => k.$1 == kind).$4,
                  controller: _amount,
                  hint: '0,00',
                  amount: true,
                  onChanged: (_) => setState(() {}),
                ),
                if (kind == 'monthly')
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      label(l10n.commonDue),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final day in _days)
                            ChoicePill(
                              label: day == null
                                  ? l10n.budgetEndOfMonth
                                  : l10n.dateTheDay(dayOfMonth(day)),
                              selected: day == _day,
                              onTap: () => setState(() {
                                _day = day;
                                _pickingDay = false;
                              }),
                            ),
                          ChoicePill(
                            label: _days.contains(_day)
                                ? l10n.budgetOtherDay
                                : l10n.dateTheDay(dayOfMonth(_day!)),
                            selected: !_days.contains(_day),
                            onTap: () =>
                                setState(() => _pickingDay = !_pickingDay),
                          ),
                        ],
                      ),
                      if (_pickingDay)
                        Semantics(
                          container: true,
                          label: l10n.budgetDayOfMonthLabel,
                          child: GridView.count(
                            crossAxisCount: 7,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                            childAspectRatio: 1.15,
                            children: [
                              for (var day = 1; day <= 31; day++)
                                _DayCell(
                                  day: day,
                                  selected: day == _day,
                                  onTap: () => setState(() {
                                    _day = day;
                                    _pickingDay = false;
                                  }),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                if (kind == 'yearly')
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      label(l10n.budgetComesBack),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final months in {
                            ..._periods,
                            _every,
                          }.toList()..sort())
                            ChoicePill(
                              label: periodText(months),
                              selected: months == _every,
                              onTap: () => setState(() => _every = months),
                            ),
                        ],
                      ),
                    ],
                  ),
                if (due != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      label(
                        kind == 'yearly'
                            ? l10n.budgetNextDue
                            : l10n.budgetReachBy,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(m.radius),
                        ),
                        child: Row(
                          children: [
                            IconAction(
                              icon: const PcIcon(PcIcons.chevL),
                              label: l10n.budgetDueEarlier,
                              onTap: due.compareTo(month) <= 0
                                  ? null
                                  : () => setState(() => _due = due.previous),
                            ),
                            Expanded(
                              child: Text(
                                '${monthName(due)} ${due.year}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconAction(
                              icon: const PcIcon(PcIcons.chevR),
                              label: l10n.budgetDueLater,
                              onTap: () => setState(() => _due = due.next),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (kind == 'monthly' || kind == 'yearly')
                      _Toggle(
                        label: l10n.budgetRefill,
                        description: l10n.budgetRefillSub,
                        on: _refill,
                        onTap: () => setState(() => _refill = !_refill),
                      ),
                    if (kind == 'target')
                      _Toggle(
                        label: l10n.budgetRepeat,
                        description: l10n.budgetRepeatSub,
                        on: _repeat,
                        onTap: () => setState(() => _repeat = !_repeat),
                      ),
                    _Toggle(
                      label: l10n.budgetSnooze,
                      description: l10n.budgetSnoozeSub(monthYear(month.next)),
                      on: _snooze,
                      onTap: () => setState(() => _snooze = !_snooze),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: c.background,
                    borderRadius: BorderRadius.circular(m.radiusLarge),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      PcIcon(PcIcons.target, color: c.accentText),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Text(
                              amount == 0
                                  ? l10n.budgetGoalAmountNeeded
                                  : goalText(preview, month),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              plan,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: c.textSecondary,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              if (line.hasGoal)
                Expanded(
                  child: SecondaryButton(
                    label: l10n.budgetDeleteGoal,
                    danger: true,
                    onTap: () => save(remove: true),
                  ),
                )
              else if (wide)
                Expanded(
                  child: SecondaryButton(
                    label: l10n.commonCancel,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
              if (wide && line.hasGoal) const Spacer(flex: 1),
              Expanded(
                child: PrimaryButton(
                  label: l10n.commonSave,
                  onTap: amount == 0 ? null : () => save(remove: false),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A setting that is on or off, with a switch at the end of its line.
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.description,
    required this.on,
    required this.onTap,
  });

  final String label;
  final String description;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: on,
      child: Tappable(
        onTap: onTap,
        radius: 0,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            spacing: 12,
            children: [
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
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 46,
                height: 28,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: on ? c.accent : c.line,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 200),
                  curve: peculeCurve,
                  alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? c.onAccent : c.textTertiary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KindBox extends StatelessWidget {
  const _KindBox({
    required this.name,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          border: Border.all(
            color: selected ? c.accent : c.line,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? c.accentText : c.text,
              ),
            ),
            Text(
              hint,
              style: TextStyle(
                fontSize: 12,
                color: selected ? c.accentText : c.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          border: Border.all(color: selected ? c.accent : c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Text(
          '$day',
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? c.accentText : c.text,
          ),
        ),
      ),
    );
  }
}

/// How far [line] is toward its goal in [month]: a meter and a line of
/// text. Without a goal the meter stays empty, whatever was spent: it
/// measures a goal, not the category.
class GoalProgress extends StatelessWidget {
  const GoalProgress(this.line, this.month, {super.key});

  final CategoryBudget line;
  final Month month;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Meter(
          percent: line.hasGoal ? line.percent : 0,
          color: meterColor(c, line.status),
          height: 6,
        ),
        Amount.text(
          line.hasGoal ? statusHint(line, month) : l10n.budgetNoGoalHint,
          wrap: true,
          style: TextStyle(
            fontSize: 12.5,
            color: line.hasGoal ? hintColor(c, line.status) : c.textTertiary,
          ),
        ),
      ],
    );
  }
}

/// One-tap ways to give a category what its goal asks for: what is missing
/// this month and, for a goal with a total, all that is left to reach it.
class GoalFill extends ConsumerWidget {
  const GoalFill(this.line, {super.key});

  final CategoryBudget line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fills = goalFills(line);
    if (fills.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final m = context.metrics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        for (final (label, cents) in fills)
          Material(
            color: c.accentSoft,
            borderRadius: BorderRadius.circular(m.radius),
            child: InkWell(
              borderRadius: BorderRadius.circular(m.radius),
              onTap: () async {
                final repo = await ref.read(repositoryProvider.future);
                await repo.assign(
                  line.category,
                  ref.read(monthProvider),
                  line.assigned + cents,
                );
              },
              child: Container(
                constraints: BoxConstraints(minHeight: m.controlHeight),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                child: Amount.text(
                  l10n.commonLabelValue(label, formatCents(cents)),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.accentText,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
