import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/calc.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../transactions/form_parts.dart';
import '../widgets.dart';
import 'assign_sheet.dart';
import 'move_sheet.dart';

/// Types what a category is assigned, on a keypad under the budget. Leaving
/// for another category or another month keeps what was typed; the cross, the
/// system back and leaving the budget drop it.
class AssignPad extends ConsumerStatefulWidget {
  const AssignPad({
    super.key,
    required this.budget,
    required this.line,
    required this.onClose,
    this.onOpenDetails,
  });

  final BudgetMonth budget;
  final CategoryBudget line;
  final VoidCallback onClose;

  /// Null where the category is already on screen, with its own actions.
  final VoidCallback? onOpenDetails;

  @override
  ConsumerState<AssignPad> createState() => AssignPadState();
}

class AssignPadState extends ConsumerState<AssignPad> {
  late var _tape = AmountTape(widget.line.assigned);

  @override
  void didUpdateWidget(AssignPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moved =
        oldWidget.line.category.id != widget.line.category.id ||
        oldWidget.budget.month != widget.budget.month;
    if (moved) _write(oldWidget.line, oldWidget.budget.month);
    if (moved || !_tape.touched) _tape = AmountTape(widget.line.assigned);
  }

  Future<void> _write(CategoryBudget line, Month month) async {
    final total = _tape.total;
    if (!_tape.touched || total == line.assigned) return;
    final repo = await ref.read(repositoryProvider.future);
    await repo.assign(line.category, month, total);
  }

  /// Keeps what was typed, and stays open on the result.
  Future<void> save() async {
    await _write(widget.line, widget.budget.month);
    if (mounted) setState(() => _tape = AmountTape(_tape.total));
  }

  Future<void> _done() async {
    await save();
    if (mounted) widget.onClose();
  }

  void _press(String key) {
    if (key == FormKeypad.done) {
      _done();
    } else {
      setState(() => _tape = _tape.press(key));
    }
  }

  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = switch (event.logicalKey) {
      LogicalKeyboardKey.backspace => CalcKey.erase,
      LogicalKeyboardKey.enter ||
      LogicalKeyboardKey.numpadEnter => FormKeypad.done,
      _ => switch (event.character) {
        '+' => CalcKey.plus,
        '-' || '−' => CalcKey.minus,
        final typed? when RegExp(r'^\d$').hasMatch(typed) => typed,
        _ => null,
      },
    };
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    if (key == null) return KeyEventResult.ignored;
    _press(key);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = widget.line;
    final budget = widget.budget;
    final id = line.category.id;
    final delta = _tape.total - line.assigned;
    final data = ref.watch(budgetDataProvider).value;
    final past = data == null
        ? const <BudgetMonth>[]
        : pastBudgets(data, budget.month);
    final last = past.isEmpty ? null : lineOf(past.first, id)?.assigned ?? 0;
    final average = averageSpent(past, id);
    final quick = [
      (l10n.budgetFillGoal, line.missing),
      if (last != null) (l10n.budgetLikeLastMonth, last - line.assigned),
      if (average != null) (l10n.budgetAverageSpent, average - line.assigned),
    ].where((q) => q.$2 > 0).toList();
    final details = widget.onOpenDetails;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.budgetAssignTo(line.category.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.x),
                  label: l10n.commonCancel,
                  onTap: widget.onClose,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Tape(_tape),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: _After(
                    label: l10n.commonAvailable,
                    cents: line.available + delta,
                  ),
                ),
                Expanded(
                  child: _After(
                    label: l10n.commonLeftToAssign,
                    cents: budget.toAssign - delta,
                    end: true,
                  ),
                ),
              ],
            ),
          ),
          if (details != null || quick.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 8,
                children: [
                  if (details != null) ...[
                    if (line.available < 0)
                      _Pill(
                        icon: PcIcons.shield,
                        label: l10n.budgetCover,
                        color: c.bad,
                        onTap: () async {
                          await save();
                          if (context.mounted) {
                            await showCover(context, categoryId: id);
                          }
                        },
                      ),
                    _Pill(
                      label: l10n.budgetDetails,
                      onTap: () async {
                        await save();
                        details();
                      },
                    ),
                    _Pill(
                      icon: PcIcons.swap,
                      label: l10n.budgetMove,
                      onTap: () async {
                        await save();
                        if (context.mounted) {
                          await showMove(context, categoryId: id);
                        }
                      },
                    ),
                  ],
                  for (final (label, amount) in quick)
                    QuickAmount(
                      label: label,
                      amount: amount,
                      onTap: () => setState(
                        () => _tape = AmountTape(line.assigned).add(amount),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: FormKeypad(
              onKey: _press,
              operator: _tape.operator,
              tall: false,
              decimal: false,
            ),
          ),
        ],
      ),
    );
  }
}

/// The lines typed, one under the other, over what they come to.
class _Tape extends StatelessWidget {
  const _Tape(this.tape);

  final AmountTape tape;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (tape.lines.length > 1)
          ConstrainedBox(
            // Three lines; the latest stay in sight.
            constraints: const BoxConstraints(maxHeight: 66),
            child: SingleChildScrollView(
              reverse: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, line) in tape.lines.indexed)
                    SizedBox(
                      height: 22,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Amount.text(
                          i == 0
                              ? formatCents(
                                  line.minus ? -line.cents : line.cents,
                                )
                              : '${line.minus ? '−' : '+'} ${formatCents(line.cents)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: i == tape.lines.length - 1
                                ? c.accentText
                                : c.textSecondary,
                          ).amount,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Row(
          spacing: 12,
          children: [
            Text(
              l10n.budgetAssigned,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Semantics(
                  liveRegion: true,
                  child: Amount(
                    tape.total,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      color: tape.total < 0
                          ? c.bad
                          : tape.touched
                          ? c.text
                          : c.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// What an amount becomes with what is typed.
class _After extends StatelessWidget {
  const _After({required this.label, required this.cents, this.end = false});

  final String label;
  final int cents;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: c.textTertiary),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Amount(
            cents,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: cents < 0 ? c.bad : c.text,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final String? icon;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = color ?? c.accentText;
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
          spacing: 6,
          children: [
            if (icon case final icon?)
              PcIcon(icon, size: 16, color: foreground),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
