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
import '../widgets.dart';

/// What a category is assigned, typed in place in the table: an amount or a
/// calculation. Enter and leaving the cell keep it, the arrows up and down
/// keep it and go on in the next cell, Escape drops it.
class AssignedCell extends ConsumerStatefulWidget {
  const AssignedCell({
    super.key,
    required this.line,
    required this.month,
    required this.editing,
    required this.onEdit,
    required this.onClose,
    required this.onMove,
  });

  final CategoryBudget line;
  final Month month;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  final ValueChanged<int> onMove;

  @override
  ConsumerState<AssignedCell> createState() => _AssignedCellState();
}

class _AssignedCellState extends ConsumerState<AssignedCell> {
  final _text = TextEditingController();
  late final _field = FocusNode(onKeyEvent: _onKeyEvent);
  final _cell = FocusNode();
  var _hovered = false;
  var _unreadable = false;

  /// What is typed was neither kept nor dropped yet.
  var _open = false;
  var _initial = '';

  @override
  void initState() {
    super.initState();
    _field.addListener(_onFocusChange);
    if (widget.editing) _start();
  }

  @override
  void didUpdateWidget(AssignedCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editing && !oldWidget.editing) _start();
  }

  @override
  void dispose() {
    _text.dispose();
    _field.dispose();
    _cell.dispose();
    super.dispose();
  }

  void _start() {
    _open = true;
    _unreadable = false;
    // The cell at rest is gone, and would not hear the mouse leave.
    _hovered = false;
    _initial = entryCents(widget.line.assigned);
    _text.value = TextEditingValue(
      text: _initial,
      selection: TextSelection(baseOffset: 0, extentOffset: _initial.length),
    );
    // Not `autofocus`, which leaves the focus to the cell it comes from.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _field.requestFocus();
    });
  }

  /// Keeps what is typed, unless it cannot be read.
  bool _keep() {
    final assigned = widget.line.assigned;
    final cents = _text.text == _initial
        ? assigned
        : calculate(_text.text, assigned);
    if (cents == null) return false;
    _open = false;
    if (cents != assigned) _write(widget.line, widget.month, cents);
    return true;
  }

  Future<void> _write(CategoryBudget line, Month month, int cents) async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.assign(line.category, month, cents);
  }

  void _onFocusChange() {
    if (_field.hasFocus || !_open) return;
    _keep();
    _open = false;
    widget.onClose();
  }

  /// Back to the cell at rest, which keeps its place for the Tab key.
  void _close() {
    widget.onClose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cell.requestFocus();
    });
  }

  void _submit() {
    if (_keep()) {
      _close();
    } else {
      setState(() => _unreadable = true);
    }
  }

  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      _ => 0,
    };
    final enter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    final escape = event.logicalKey == LogicalKeyboardKey.escape;
    if (step == 0 && !enter && !escape) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    if (escape) {
      _open = false;
      _close();
    } else if (enter) {
      _submit();
    } else if (_keep()) {
      widget.onClose();
      widget.onMove(step);
    } else {
      setState(() => _unreadable = true);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final editing = widget.editing;
    final style = TextStyle(fontSize: 13.5, color: c.text);
    final box = Container(
      height: m.controlHeight - 4,
      constraints: const BoxConstraints(minWidth: 104),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: editing ? c.surface : null,
        border: Border.all(
          color: editing && _unreadable
              ? c.bad
              : editing || _hovered
              ? c.accent
              : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        spacing: 6,
        children: [
          if (!m.touch && (editing || _hovered))
            ExcludeSemantics(
              child: Text(
                '+ −\n× ÷',
                style: TextStyle(
                  fontSize: 8,
                  height: 1.1,
                  color: c.textTertiary,
                ).amount,
              ),
            ),
          Expanded(
            child: editing
                ? TextField(
                    controller: _text,
                    focusNode: _field,
                    onChanged: (_) {
                      if (_unreadable) setState(() => _unreadable = false);
                    },
                    onEditingComplete: _submit,
                    inputFormatters: [LengthLimitingTextInputFormatter(40)],
                    textAlign: TextAlign.right,
                    style: style.amount,
                    decoration: const InputDecoration.collapsed(hintText: null),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Amount(widget.line.assigned, style: style),
                  ),
          ),
        ],
      ),
    );
    final label = l10n.budgetAssignMoneyTo(widget.line.category.name);
    if (editing) return Semantics(label: label, child: box);
    return Semantics(
      label: label,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          focusNode: _cell,
          onTap: widget.onEdit,
          onHover: (hovered) => setState(() => _hovered = hovered),
          borderRadius: BorderRadius.circular(6),
          hoverColor: Colors.transparent,
          focusColor: c.accentSoft,
          child: box,
        ),
      ),
    );
  }
}
