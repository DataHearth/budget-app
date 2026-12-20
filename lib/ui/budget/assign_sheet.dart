import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/money.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../widgets.dart';

/// Opens a panel as a bottom sheet on a phone and as a dialog on wider
/// layouts, over the view it was opened from.
Future<void> showPanel(BuildContext context, WidgetBuilder builder) {
  final c = context.colors;
  final radius = context.metrics.radiusLarge;
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.surface,
      barrierColor: c.scrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius + 4)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: builder(context),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: c.scrim,
    builder: (context) => Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: builder(context),
      ),
    ),
  );
}

class PanelHeader extends StatelessWidget {
  const PanelHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          IconAction(
            icon: const PcIcon(PcIcons.x),
            label: 'Fermer',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

Future<void> showAssign(BuildContext context, {String? categoryId}) {
  return showPanel(context, (_) => AssignPanel(categoryId: categoryId));
}

enum _Op {
  add('+', 'Ajouter', 'Montant à ajouter'),
  take('−', 'Reprendre', 'Montant à reprendre'),
  times('×', 'Multiplier', 'Multiplier l’attribué par'),
  divide('÷', 'Diviser', 'Diviser l’attribué par');

  const _Op(this.sign, this.verb, this.fieldLabel);

  final String sign;
  final String verb;
  final String fieldLabel;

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
    final text = formatCents(cents, bare: true).replaceAll('\u202F', '');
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
    final previous = ref
        .watch(budgetDataProvider)
        .value
        ?.assignments
        .where(
          (a) =>
              a.categoryId == line.category.id && a.month == month.previous.key,
        )
        .firstOrNull
        ?.amount;
    final quick = [
      ('Compléter l’objectif', line.missing),
      if (previous != null) ('Comme le mois dernier', previous - line.assigned),
    ].where((q) => q.$2 > 0).toList();
    final entry = _entry.text.isEmpty ? '0' : _entry.text;
    final unit = _op.isFactor ? '' : ' €';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: 'Attribuer à ${line.category.name}'),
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
                            const CapsLabel('Disponible'),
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
                        inputFormatters: [LengthLimitingTextInputFormatter(12)],
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 20).amount,
                        decoration: InputDecoration(
                          labelText: _op.fieldLabel,
                          hintText: '0',
                          suffixText: _op.isFactor ? null : '\u00A0€',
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
                Row(
                  spacing: 6,
                  children: [
                    Text(
                      'Attribué :',
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                    Flexible(
                      child: Amount.text(
                        '${formatCents(line.assigned)} ${_op.sign} $entry$unit = ${formatCents(result)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: result < 0 ? c.bad : c.text,
                        ),
                      ),
                    ),
                  ],
                ),
                if (quick.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, amount) in quick)
                        _QuickAmount(
                          label: label,
                          amount: amount,
                          onTap: () => _fill(amount),
                        ),
                    ],
                  ),
                Column(
                  children: [
                    _Effect(
                      label: 'Reste à attribuer',
                      before: budget.toAssign,
                      after: budget.toAssign - delta,
                    ),
                    _Effect(
                      label: 'Disponible · ${line.category.name}',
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
          child: _PrimaryButton(
            label: delta == 0
                ? 'Saisir un montant'
                : '${delta > 0 ? 'Attribuer' : 'Reprendre'} ${formatCents(delta.abs())}',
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

class _QuickAmount extends StatelessWidget {
  const _QuickAmount({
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

class _Effect extends StatelessWidget {
  const _Effect({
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? c.accent : c.surfaceMuted,
        borderRadius: BorderRadius.circular(m.radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radius),
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight + 4),
            alignment: Alignment.center,
            child: Amount.text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: enabled ? c.onAccent : c.textTertiary,
              ),
            ),
          ),
        ),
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
        const PanelHeader(
          title: 'Attribuer',
          subtitle: 'Choisir une catégorie',
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              for (final group in budget.groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                  child: CapsLabel(group.group.name),
                ),
                for (final line in group.categories)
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
