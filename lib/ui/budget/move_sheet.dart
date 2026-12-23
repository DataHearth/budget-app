import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'assign_sheet.dart';
import 'keypad.dart';

/// Stands for « à attribuer » where a category id is expected.
const _pool = '';

Future<void> showMove(BuildContext context, {String? categoryId}) {
  return showPanel(context, (_) => MovePanel(categoryId: categoryId));
}

Future<void> showCover(BuildContext context, {required String categoryId}) {
  return showPanel(context, (_) => CoverPanel(categoryId: categoryId));
}

typedef _Side = ({String name, int available, int missing, CategoryRow? row});

_Side? _side(BudgetMonth budget, String? id) {
  if (id == null) return null;
  if (id == _pool) {
    return (
      name: l10n.commonLeftToAssign,
      available: budget.toAssign,
      missing: 0,
      row: null,
    );
  }
  final line = budget.categories.where((l) => l.category.id == id).firstOrNull;
  if (line == null) return null;
  return (
    name: line.category.name,
    available: line.available,
    missing: line.missing,
    row: line.category,
  );
}

Future<void> _move(
  WidgetRef ref, {
  required _Side from,
  required _Side to,
  required int amount,
}) async {
  final repo = await ref.read(repositoryProvider.future);
  await repo.moveMoney(
    ref.read(monthProvider),
    from: from.row,
    to: to.row,
    amount: amount,
  );
}

/// Moves money of the month shown between two categories, or between a
/// category and « à attribuer ».
class MovePanel extends ConsumerStatefulWidget {
  const MovePanel({super.key, this.categoryId});

  /// The category the panel was opened from: the source when it has money,
  /// the destination otherwise.
  final String? categoryId;

  @override
  ConsumerState<MovePanel> createState() => _MovePanelState();
}

class _MovePanelState extends ConsumerState<MovePanel> {
  final _entry = TextEditingController();
  String? _from;
  String? _to;

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  void _pick(BudgetMonth budget, {required bool source}) {
    final other = source ? _to : _from;
    showPicker<String?>(
      context,
      title: source ? l10n.budgetMoveFrom : l10n.budgetMoveTo,
      selected: source ? _from : _to,
      onPick: (id) => setState(() => source ? _from = id : _to = id),
      options: [
        if (other != _pool)
          PickOption(
            _pool,
            l10n.commonLeftToAssign,
            subtitle: l10n.budgetNotAssigned,
            amount: budget.toAssign,
          ),
        for (final group in budget.groups)
          for (final (i, line)
              in group.categories
                  .where((l) => l.category.id != other && !l.isCard)
                  .indexed)
            PickOption(
              line.category.id,
              line.category.name,
              header: i == 0 ? groupLabel(group.group) : null,
              subtitle: statusLabel(line.status),
              amount: line.available,
            ),
      ],
    );
  }

  void _fill(int cents) {
    final text = entryCents(cents);
    _entry.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final budget = ref.watch(budgetMonthProvider).value;
    if (budget == null) return const SizedBox(height: 120);
    if (_from == null) {
      final opened = _side(budget, widget.categoryId);
      if (opened != null && opened.available > 0) {
        _from = widget.categoryId;
      } else {
        _from = _pool;
        _to = opened == null ? null : widget.categoryId;
      }
    }
    final from = _side(budget, _from) ?? _side(budget, _pool)!;
    final to = _side(budget, _to);
    final amount = parseCents(_entry.text) ?? 0;
    final movable = from.available > 0 ? from.available : 0;
    final valid = to != null && _from != _to && amount > 0 && amount <= movable;
    final c = context.colors;
    final touch = context.metrics.touch;
    final tooMuch = amount > movable
        ? l10n.budgetOnlyMovable(formatCents(movable))
        : null;
    final quick = [
      (l10n.budgetAll, movable),
      if (to != null)
        (l10n.budgetFillGoal, to.missing < movable ? to.missing : movable),
    ].where((q) => q.$2 > 0).toList();

    Future<void> apply() async {
      if (!valid) return;
      await _move(ref, from: from, to: to, amount: amount);
      if (context.mounted) Navigator.of(context).pop();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.budgetMoveTitle),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: _SideBox(
                        label: l10n.budgetMoveFromField,
                        name: from.name,
                        available: from.available,
                        onTap: () => _pick(budget, source: true),
                      ),
                    ),
                    IconAction(
                      icon: const PcIcon(PcIcons.swap),
                      label: l10n.budgetSwap,
                      onTap: to == null
                          ? null
                          : () => setState(() {
                              final from = _from;
                              _from = _to;
                              _to = from;
                            }),
                    ),
                    Expanded(
                      child: _SideBox(
                        label: l10n.budgetMoveToField,
                        name: to?.name,
                        available: to?.available,
                        onTap: () => _pick(budget, source: false),
                      ),
                    ),
                  ],
                ),
                if (touch) ...[
                  AmountDisplay(entry: _entry.text),
                  if (tooMuch != null)
                    Text(
                      tooMuch,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: c.bad),
                    ),
                ] else
                  LabeledField(
                    label: l10n.budgetMoveAmount,
                    controller: _entry,
                    hint: '0,00',
                    amount: true,
                    autofocus: true,
                    error: tooMuch,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => apply(),
                  ),
                if (quick.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, cents) in quick)
                        QuickAmount(
                          label: label,
                          amount: cents,
                          onTap: () => _fill(cents),
                        ),
                    ],
                  ),
                if (touch)
                  AmountKeypad(
                    onKey: (key) =>
                        setState(() => _entry.text = typeKey(_entry.text, key)),
                  ),
                if (to != null)
                  Column(
                    children: [
                      EffectRow(
                        label: from.name,
                        before: from.available,
                        after: from.available - amount,
                      ),
                      EffectRow(
                        label: to.name,
                        before: to.available,
                        after: to.available + amount,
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
            label: to == null
                ? l10n.budgetPickDestination
                : amount == 0
                ? l10n.budgetEnterAmount
                : l10n.budgetMoveAction(formatCents(amount)),
            onTap: valid ? apply : null,
          ),
        ),
      ],
    );
  }
}

class _SideBox extends StatelessWidget {
  const _SideBox({
    required this.label,
    required this.name,
    required this.available,
    required this.onTap,
  });

  final String label;

  /// Null while nothing is chosen.
  final String? name;
  final int? available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final chosen = name != null;
    return Tappable(
      onTap: onTap,
      radius: m.radiusLarge,
      semanticLabel: l10n.commonLabelValue(label, name ?? l10n.budgetToChoose),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: chosen ? c.line : c.accent,
            width: chosen ? 1 : 2,
          ),
          borderRadius: BorderRadius.circular(m.radiusLarge),
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              CapsLabel(label),
              Text(
                name ?? l10n.budgetChoose,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: chosen ? c.text : c.accentText,
                ),
              ),
              if (available != null)
                Amount(
                  available!,
                  style: TextStyle(
                    fontSize: 13,
                    color: available! < 0 ? c.bad : c.textSecondary,
                  ),
                )
              else
                const Text(' ', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lists where the money to cover an overspent category can come from; one
/// tap moves it.
class CoverPanel extends ConsumerWidget {
  const CoverPanel({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final budget = ref.watch(budgetMonthProvider).value;
    if (budget == null) return const SizedBox(height: 120);
    final opened = _side(budget, categoryId);
    final over = opened != null && opened.available < 0
        ? opened
        : budget.overspent.map((l) => _side(budget, l.category.id)).firstOrNull;
    final short = over == null ? 0 : -over.available;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final sources = [
      if (budget.toAssign > 0) _side(budget, _pool)!,
      ...[
        for (final line in budget.categories)
          if (line.available > 0 &&
              !line.isCard &&
              line.category.id != over?.row?.id)
            _side(budget, line.category.id)!,
      ]..sort((a, b) => b.available.compareTo(a.available)),
    ];

    if (over == null || short <= 0) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(title: l10n.budgetCoverTitle),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.okBackground,
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Row(
              spacing: 12,
              children: [
                PcIcon(PcIcons.check, size: 24, color: c.ok),
                Expanded(
                  child: Text(
                    l10n.budgetNothingOver,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: c.ok,
                    ),
                  ),
                ),
              ],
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.budgetCoverTitle),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.badBackground,
            borderRadius: BorderRadius.circular(m.radiusLarge),
          ),
          child: Row(
            spacing: 12,
            children: [
              PcIcon(PcIcons.warn, size: 24, color: c.bad),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Amount.text(
                      l10n.budgetOverspentBy(over.name, formatCents(short)),
                      wrap: true,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: c.bad,
                      ),
                    ),
                    Text(
                      sources.isEmpty
                          ? l10n.budgetNothingLeft
                          : l10n.budgetTakeFrom,
                      style: TextStyle(fontSize: 12.5, color: c.bad),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final source in sources)
                  _CoverRow(
                    source: source,
                    short: short,
                    onTap: () async {
                      final take = source.available < short
                          ? source.available
                          : short;
                      await _move(ref, from: source, to: over, amount: take);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        ),
        if (wide)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 140,
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CoverRow extends StatelessWidget {
  const _CoverRow({
    required this.source,
    required this.short,
    required this.onTap,
  });

  final _Side source;
  final int short;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final full = source.available >= short;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: context.metrics.rowHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    source.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Amount.text(
                    full
                        ? l10n.budgetCoversAll(
                            formatCents(source.available - short),
                          )
                        : l10n.budgetCoversPart(formatCents(source.available)),
                    wrap: true,
                    style: TextStyle(
                      fontSize: 12,
                      color: full ? c.textTertiary : c.warn,
                    ),
                  ),
                ],
              ),
            ),
            Amount(
              source.available,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: c.ok,
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}
