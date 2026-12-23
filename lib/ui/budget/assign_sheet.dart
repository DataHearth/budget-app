import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'keypad.dart';

Future<void> showAssign(BuildContext context, {String? categoryId}) {
  return showPanel(context, (_) => AssignPanel(categoryId: categoryId));
}

enum _Op {
  add('+'),
  take('−'),
  times('×'),
  divide('÷');

  const _Op(this.sign);

  final String sign;

  String get verb => switch (this) {
    add => l10n.commonAdd,
    take => l10n.budgetOpTake,
    times => l10n.budgetOpTimes,
    divide => l10n.budgetOpDivide,
  };

  String get fieldLabel => switch (this) {
    add => l10n.budgetOpAddHint,
    take => l10n.budgetOpTakeHint,
    times => l10n.budgetOpTimesHint,
    divide => l10n.budgetOpDivideHint,
  };

  bool get isFactor => this == times || this == divide;

  static const typed = {
    '+': add,
    '-': take,
    '−': take,
    '*': times,
    '×': times,
    'x': times,
    '/': divide,
    '÷': divide,
    ':': divide,
  };
}

/// Changes what a category is assigned for the month shown. The amount typed
/// is applied to what is already assigned, with one of four operations.
class AssignPanel extends ConsumerStatefulWidget {
  const AssignPanel({super.key, this.categoryId});

  /// Null opens on a list of categories to choose from.
  final String? categoryId;

  @override
  ConsumerState<AssignPanel> createState() => _AssignPanelState();
}

class _AssignPanelState extends ConsumerState<AssignPanel> {
  final _entry = TextEditingController();
  late String? _categoryId = widget.categoryId;
  var _op = _Op.add;

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  int _result(int assigned) {
    final typed = parseCents(_entry.text) ?? 0;
    return switch (_op) {
      _Op.add => assigned + typed,
      _Op.take => assigned - typed,
      _Op.times => typed == 0 ? assigned : (assigned * typed / 100).round(),
      _Op.divide => typed == 0 ? assigned : (assigned * 100 / typed).round(),
    };
  }

  void _onChanged(String raw) {
    final operator = RegExp(r'[+\-−*×x/÷:]').firstMatch(raw)?.group(0);
    if (operator == null) {
      setState(() {});
      return;
    }
    // An operator typed in the field picks the operation; only the number
    // stays in the field.
    final digits = raw.replaceAll(RegExp(r'[^\d,.]'), '');
    _entry.value = TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
    setState(() => _op = _Op.typed[operator]!);
  }

  void _fill(int cents) {
    final text = entryCents(cents);
    _entry.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _op = _Op.add);
  }

  Future<void> _apply(CategoryBudget line) async {
    final result = _result(line.assigned);
    if (result == line.assigned) return;
    final repo = await ref.read(repositoryProvider.future);
    await repo.assign(line.category, ref.read(monthProvider), result);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final budget = ref.watch(budgetMonthProvider).value;
    if (budget == null) return const SizedBox(height: 120);
    final line = budget.categories
        .where((c) => c.category.id == _categoryId)
        .firstOrNull;
    if (line == null) {
      return _CategoryPicker(
        budget: budget,
        onPick: (id) => setState(() => _categoryId = id),
      );
    }
    return _buildAssign(context, budget, line);
  }

  Widget _buildAssign(
    BuildContext context,
    BudgetMonth budget,
    CategoryBudget line,
  ) {
    final c = context.colors;
    final m = context.metrics;
    final month = budget.month;
    final result = _result(line.assigned);
    final delta = result - line.assigned;
    final data = ref.watch(budgetDataProvider).value;
    final past = data == null
        ? const <BudgetMonth>[]
        : pastBudgets(data, month);
    final id = line.category.id;
    final last = past.isEmpty ? null : lineOf(past.first, id)?.assigned ?? 0;
    final average = averageSpent(past, id);
    final quick = [
      (l10n.budgetFillGoal, line.missing),
      if (last != null) (l10n.budgetLikeLastMonth, last - line.assigned),
      if (average != null) (l10n.budgetAverageSpent, average - line.assigned),
    ].where((q) => q.$2 > 0).toList();
    final entry = _entry.text.isEmpty ? '0' : _entry.text;
    final unit = _op.isFactor ? '' : ' ${moneyFormat.currency.symbol}';
    final calc = Amount.text(
      '${formatCents(line.assigned)} ${_op.sign} $entry$unit = ${formatCents(result)}',
      wrap: true,
      style: TextStyle(
        fontSize: m.touch ? 13 : 12.5,
        fontWeight: FontWeight.w600,
        color: result < 0 ? c.bad : c.text,
      ),
    );
    final calcLabel = Text(
      l10n.budgetAssignedCalc,
      style: TextStyle(fontSize: m.touch ? 13 : 12.5, color: c.textSecondary),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.budgetAssignTo(line.category.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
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
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            CapsLabel(l10n.commonAvailable),
                            Amount(
                              line.available,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: line.available < 0 ? c.bad : c.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 5,
                          children: [
                            StatusBadge(statusLabel(line.status), line.status),
                            Text(
                              line.hasGoal
                                  ? goalText(line.category, month)
                                  : statusHint(line, month),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (m.touch) ...[
                  AmountDisplay(
                    entry: _entry.text,
                    sign: _op.sign,
                    unit: !_op.isFactor,
                  ),
                  Transform.translate(
                    offset: const Offset(0, -6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 4,
                      children: [
                        calcLabel,
                        Flexible(child: calc),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    spacing: 10,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: c.surfaceMuted,
                          borderRadius: BorderRadius.circular(m.radius),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            for (final op in _Op.values)
                              _OpButton(
                                op: op,
                                selected: op == _op,
                                onTap: () => setState(() => _op = op),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _entry,
                          autofocus: true,
                          onChanged: _onChanged,
                          onSubmitted: (_) => _apply(line),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(12),
                          ],
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 20).amount,
                          decoration: InputDecoration(
                            labelText: _op.fieldLabel,
                            hintText: '0',
                            suffixText: _op.isFactor
                                ? null
                                : '\u00A0${moneyFormat.currency.symbol}',
                            isDense: true,
                            filled: true,
                            fillColor: c.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(m.radius),
                              borderSide: BorderSide(color: c.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(m.radius),
                              borderSide: BorderSide(color: c.line),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(m.radius),
                              borderSide: BorderSide(color: c.accent, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      calcLabel,
                      calc,
                      Text(
                        l10n.budgetTypeOperator,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ],
                  ),
                ],
                if (quick.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, amount) in quick)
                        QuickAmount(
                          label: label,
                          amount: amount,
                          onTap: () => _fill(amount),
                        ),
                    ],
                  ),
                if (m.touch)
                  AmountKeypad(
                    onKey: (key) =>
                        setState(() => _entry.text = typeKey(_entry.text, key)),
                    operators: [
                      for (final op in _Op.values)
                        (sign: op.sign, label: op.verb),
                    ],
                    operator: _op.sign,
                    onOperator: (sign) => setState(
                      () => _op = _Op.values.firstWhere((o) => o.sign == sign),
                    ),
                  ),
                Column(
                  children: [
                    EffectRow(
                      label: l10n.commonLeftToAssign,
                      before: budget.toAssign,
                      after: budget.toAssign - delta,
                    ),
                    EffectRow(
                      label: l10n.budgetAvailableIn(line.category.name),
                      before: line.available,
                      after: line.available + delta,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            label: delta == 0
                ? l10n.budgetEnterAmount
                : BudgetLabels.assignOrTake(delta),
            onTap: delta == 0 ? null : () => _apply(line),
          ),
        ),
      ],
    );
  }
}

class _OpButton extends StatelessWidget {
  const _OpButton({
    required this.op,
    required this.selected,
    required this.onTap,
  });

  final _Op op;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 6,
      semanticLabel: op.verb,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.surface : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: ExcludeSemantics(
          child: Text(
            op.sign,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: selected ? c.accentText : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// A suggested amount, filled in the field when tapped.
class QuickAmount extends StatelessWidget {
  const QuickAmount({
    super.key,
    required this.label,
    required this.amount,
    required this.onTap,
  });

  final String label;
  final int amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 999,
      child: Container(
        constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Amount(
              amount,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What an amount was and what it becomes once the panel is applied.
class EffectRow extends StatelessWidget {
  const EffectRow({
    super.key,
    required this.label,
    required this.before,
    required this.after,
  });

  final String label;
  final int before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, color: c.textSecondary),
            ),
          ),
          Amount(
            before,
            style: TextStyle(fontSize: 13.5, color: c.textTertiary),
          ),
          PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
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
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.budget, required this.onPick});

  final BudgetMonth budget;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(
          title: l10n.budgetAssign,
          subtitle: l10n.commonChooseCategory,
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              for (final group in budget.groups)
                if (group.categories.any((l) => !l.isCard)) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                    child: CapsLabel(groupLabel(group.group)),
                  ),
                  for (final line in group.categories.where((l) => !l.isCard))
                    Tappable(
                      onTap: () => onPick(line.category.id),
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: context.metrics.controlHeight + 4,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: Text(
                                line.category.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Amount(
                              line.available,
                              style: TextStyle(
                                fontSize: 14,
                                color: line.available < 0
                                    ? c.bad
                                    : c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
