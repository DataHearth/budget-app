import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../icons.dart';
import '../panel.dart';
import '../widgets.dart';

/// The most lines a split can hold.
const _maxLines = 6;

/// Shares the bank line [t], which goes out, between several categories:
/// a sheet on a phone, a dialog on wider layouts. [facts] is the line
/// under the title. [onDone] gets what to tell the user once it is applied
/// or taken back.
Future<void> showSplitEditor(
  BuildContext context, {
  required TransactionRow t,
  required BudgetData data,
  required String facts,
  required ValueChanged<String> onDone,
}) => showPanel(
  context,
  (context) => _SplitEditor(t: t, data: data, facts: facts, onDone: onDone),
);

class _Line {
  _Line(this.category, String entry)
    : amount = TextEditingController(text: entry);

  String? category;
  final TextEditingController amount;

  int get cents => (parseCents(amount.text) ?? 0).abs();
}

class _SplitEditor extends ConsumerStatefulWidget {
  const _SplitEditor({
    required this.t,
    required this.data,
    required this.facts,
    required this.onDone,
  });

  final TransactionRow t;
  final BudgetData data;
  final String facts;
  final ValueChanged<String> onDone;

  @override
  ConsumerState<_SplitEditor> createState() => _SplitEditorState();
}

class _SplitEditorState extends ConsumerState<_SplitEditor> {
  late final int _total = widget.t.amount.abs();
  late final List<_Line> _lines = _initial();

  static String _entry(int cents) => entryCents(cents);

  List<_Line> _initial() {
    final shares = widget.t.splitShares;
    if (shares.isNotEmpty) {
      return [for (final s in shares) _Line(s.categoryId, _entry(s.amount))];
    }
    final live = widget.data.categories.any(
      (c) => !c.deleted && c.id == widget.t.categoryId,
    );
    return [
      _Line(live ? widget.t.categoryId : null, _entry(_total)),
      _Line(null, ''),
    ];
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.amount.dispose();
    }
    super.dispose();
  }

  int get _rest => _total - _lines.fold(0, (sum, l) => sum + l.cents);

  /// The line the rest goes to: the last one still without an amount, or
  /// else the last one.
  int get _target {
    for (var i = _lines.length - 1; i >= 0; i--) {
      if (_lines[i].cents == 0) return i;
    }
    return _lines.length - 1;
  }

  bool get _complete =>
      _rest == 0 && _lines.every((l) => l.category != null && l.cents > 0);

  void _fillRest() {
    final rest = _rest;
    if (rest == 0) return;
    final line = _lines[_target];
    setState(
      () => line.amount.text = _entry((line.cents + rest).clamp(0, _total)),
    );
  }

  void _equal() {
    final count = _lines.length;
    final base = _total ~/ count;
    final extra = _total - base * count;
    setState(() {
      for (final (i, line) in _lines.indexed) {
        line.amount.text = _entry(base + (i < extra ? 1 : 0));
      }
    });
  }

  Future<void> _apply() async {
    final shares = [
      for (final l in _lines) (categoryId: l.category!, amount: -l.cents),
    ];
    final categories = {for (final s in shares) s.categoryId};
    final repo = await ref.read(repositoryProvider.future);
    await repo.splitTransaction(widget.t, shares);
    final name = widget.data.categories
        .where((c) => c.id == categories.first)
        .firstOrNull
        ?.name;
    widget.onDone(
      categories.length > 1
          ? l10n.transactionSplitValue(categories.length)
          : l10n.reviewFiledToast(name ?? ''),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _unsplit() async {
    final first = widget.t.splitShares.first.categoryId;
    final repo = await ref.read(repositoryProvider.future);
    await repo.categorize(
      widget.t,
      category: widget.data.categories.where((c) => c.id == first).firstOrNull,
    );
    widget.onDone(l10n.reviewUnsplitToast);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final phone = MediaQuery.sizeOf(context).width < 600;
    final t = widget.t;
    final budget = computeBudget(
      widget.data,
      budgetMonthOfDay(widget.data, t.date!),
    );
    final lines = [
      for (final g in budget.groups)
        for (final line in g.categories)
          if (!line.isCard) (group: groupLabel(g.group), line: line),
    ];
    final available = {
      for (final l in lines) l.line.category.id: l.line.available,
    };
    final names = {
      for (final l in lines) l.line.category.id: l.line.category.name,
    };
    int was(String id) => t.shares
        .where((s) => s.categoryId == id)
        .fold(0, (sum, s) => sum + s.amount);
    int will(String id) => -_lines
        .where((l) => l.category == id)
        .fold(0, (sum, l) => sum + l.cents);
    final rest = _rest;
    final target = _target;
    final (fg, bg) = rest == 0
        ? (c.ok, c.okBackground)
        : rest > 0
        ? (c.warn, c.warnBackground)
        : (c.bad, c.badBackground);
    final size = phone ? 15.0 : 13.5;

    Widget row(int i, _Line line) {
      final category = line.category;
      final after = category == null
          ? null
          : (available[category] ?? 0) - was(category) + will(category);
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 10, 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  SelectBox(
                    width: null,
                    fontSize: size,
                    label: l10n.reviewLineCategory(i + 1),
                    value: category == null
                        ? l10n.commonChooseCategory
                        : names[category] ?? '—',
                    muted: category == null,
                    onTap: () => showPicker<String?>(
                      context,
                      title: l10n.reviewLineCategory(i + 1),
                      selected: category,
                      options: [
                        for (final (index, l) in lines.indexed)
                          PickOption(
                            l.line.category.id,
                            l.line.category.name,
                            header:
                                index == 0 || lines[index - 1].group != l.group
                                ? l.group
                                : null,
                            amount: l.line.available,
                          ),
                      ],
                      onPick: (id) => setState(() => line.category = id),
                    ),
                  ),
                  if (after != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Amount.text(
                        l10n.reviewAfterwards(formatCents(after)),
                        wrap: true,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: after < 0 ? c.bad : c.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 116,
              height: m.controlHeight,
              child: Semantics(
                label: l10n.reviewLineAmount(i + 1),
                child: TextField(
                  controller: line.amount,
                  textAlign: TextAlign.right,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: size).amount,
                  decoration:
                      fieldDecoration(
                        context,
                        hint: rest > 0 && i == target ? _entry(rest) : '0,00',
                      ).copyWith(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        suffixText: '€',
                        suffixStyle: TextStyle(
                          fontSize: 13,
                          color: c.textTertiary,
                        ),
                      ),
                ),
              ),
            ),
            Visibility(
              visible: _lines.length > 2,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: IconAction(
                icon: PcIcon(PcIcons.x, size: 16, color: c.textTertiary),
                label: l10n.reviewRemoveLine(i + 1),
                size: m.controlHeight,
                onTap: _lines.length > 2
                    ? () => setState(() => _lines.removeAt(i).amount.dispose())
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    Widget link(String label, VoidCallback onTap, {String? icon}) => Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: m.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (icon != null) PcIcon(icon, size: 16, color: c.accentText),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.accentText,
              ),
            ),
          ],
        ),
      ),
    );

    final cancel = SecondaryButton(
      label: l10n.commonCancel,
      onTap: () => Navigator.of(context).pop(),
    );
    final apply = PrimaryButton(
      label: l10n.reviewApply,
      onTap: _complete ? _apply : null,
    );

    return Semantics(
      label: l10n.reviewSplitTitle,
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(
            title: l10n.reviewSplitTitle,
            detail: Amount.text(widget.facts, wrap: true),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: BorderRadius.circular(m.radius),
            ),
            child: Row(
              spacing: 10,
              children: [
                PcIcon(PcIcons.link, size: 16, color: c.textSecondary),
                Expanded(
                  child: Amount.text(
                    l10n.reviewBankText(formatCents(_total)),
                    wrap: true,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 1, color: c.line),
                  for (final (i, line) in _lines.indexed) row(i, line),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        Wrap(
                          alignment: _lines.length < _maxLines
                              ? WrapAlignment.spaceBetween
                              : WrapAlignment.end,
                          children: [
                            if (_lines.length < _maxLines)
                              link(
                                l10n.commonAddLine,
                                icon: PcIcons.plus,
                                () =>
                                    setState(() => _lines.add(_Line(null, ''))),
                              ),
                            link(l10n.reviewEqualParts, _equal),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Semantics(
                            label: rest == 0
                                ? l10n.reviewSharedAria
                                : l10n.reviewMoveRest(target + 1),
                            button: true,
                            excludeSemantics: true,
                            child: Material(
                              color: bg,
                              borderRadius: BorderRadius.circular(m.radius),
                              child: InkWell(
                                onTap: _fillRest,
                                borderRadius: BorderRadius.circular(m.radius),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: DefaultTextStyle.merge(
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: fg,
                                    ),
                                    child: Row(
                                      spacing: 10,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            rest == 0
                                                ? l10n.reviewAllShared
                                                : rest > 0
                                                ? l10n.reviewRestToShare
                                                : l10n.reviewOverBy,
                                          ),
                                        ),
                                        Amount(rest == 0 ? _total : rest.abs()),
                                        if (rest != 0)
                                          Container(
                                            padding: const EdgeInsets.only(
                                              left: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              border: Border(
                                                left: BorderSide(color: fg),
                                              ),
                                            ),
                                            child: Text(
                                              rest > 0
                                                  ? l10n.reviewComplete
                                                  : l10n.reviewAdjust,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 8,
              children: [
                if (t.isSplit)
                  Tappable(
                    onTap: _unsplit,
                    child: Container(
                      constraints: BoxConstraints(
                        minHeight: m.controlHeight + 4,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      child: Text(
                        l10n.commonRemove,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.bad,
                        ),
                      ),
                    ),
                  ),
                if (phone) ...[
                  Expanded(child: cancel),
                  Expanded(child: apply),
                ] else ...[
                  const Spacer(),
                  SizedBox(width: 110, child: cancel),
                  SizedBox(width: 120, child: apply),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
