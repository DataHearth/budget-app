import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../budget/schedule.dart';
import '../../budget/settings.dart';
import '../../budget/stored_names.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'day_picker.dart';

/// One choice of a picker: a title, what it says about itself, and the
/// check of the current one.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.selected = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      selected: selected,
      radius: 0,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        color: selected ? c.accentSoft : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle case final sub?)
                    Text(
                      sub,
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                ],
              ),
            ),
            ?trailing,
            if (selected) PcIcon(PcIcons.check, color: c.accentText),
          ],
        ),
      ),
    );
  }
}

/// A picker's title and its close button, above what it offers.
class PickerFrame extends StatelessWidget {
  const PickerFrame({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
  });

  final String title;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              IconAction(
                icon: const PcIcon(PcIcons.x),
                label: l10n.commonClose,
                onTap: onClose,
              ),
            ],
          ),
        ),
        Flexible(child: child),
      ],
    );
  }
}

/// The payees the form offers, most recently used first: the names written
/// on transactions and those set up in the settings, unless taken out of
/// the suggestions.
List<PayeeEntry> knownPayees(BudgetData data) {
  final latest = <String, String>{};
  for (final t in payeeTransactions(data)) {
    final date = t.date ?? '';
    if (date.compareTo(latest[t.payee] ?? '') > 0) latest[t.payee] = date;
  }
  return payeeList(data).where((p) => p.suggest).toList()..sort((a, b) {
    final byDate = (latest[b.name] ?? '').compareTo(latest[a.name] ?? '');
    return byDate != 0 ? byDate : a.label.compareTo(b.label);
  });
}

/// What a payee option says under its name: the category its rule files
/// it under, or how many transactions carry it.
String? payeeHint(BudgetData data, PayeeEntry payee) {
  final rule = data.categories
      .where((c) => c.id == payee.categoryId)
      .firstOrNull;
  if (rule != null) return l10n.transactionPayeeRule(rule.name);
  return payee.count == 0 ? null : l10n.settingsOps(payee.count);
}

/// Whether [name] is one of [payees], whatever the case.
bool isKnownPayee(List<PayeeEntry> payees, String name) {
  final wanted = name.trim().toLowerCase();
  return payees.any((p) => p.label.toLowerCase() == wanted);
}

/// The payees matching [query], [max] at most.
List<PayeeEntry> matchingPayees(
  List<PayeeEntry> payees,
  String query,
  int max,
) {
  final wanted = query.trim().toLowerCase();
  return payees
      .where((p) => wanted.isEmpty || p.label.toLowerCase().contains(wanted))
      .take(max)
      .toList();
}

/// What a transfer with [account] is called among the payees.
String transferChoice(String account, {required bool income}) => income
    ? l10n.transactionTransferFrom(account)
    : l10n.transactionTransferTo(account);

/// The open accounts money can go to from [from], or come from when
/// [income], whose choice matches [query]. [keep] is there even once closed:
/// it is the current choice.
List<AccountRow> transferAccounts(
  BudgetData data, {
  required String from,
  required bool income,
  String query = '',
  String? keep,
}) {
  final wanted = query.trim().toLowerCase();
  return [
    for (final a in data.accounts)
      if (!a.deleted &&
          a.id != from &&
          (a.closedOn == null || a.id == keep) &&
          transferChoice(a.name, income: income).toLowerCase().contains(wanted))
        a,
  ];
}

/// The account whose transfer is called [text], whatever the case.
String? transferNamed(
  BudgetData data,
  String text, {
  required String from,
  required bool income,
}) {
  final wanted = text.trim().toLowerCase();
  return transferAccounts(data, from: from, income: income)
      .where(
        (a) => transferChoice(a.name, income: income).toLowerCase() == wanted,
      )
      .firstOrNull
      ?.id;
}

/// Searches the known payees, or names a new one. The other accounts come
/// first: a payment to one of them is a transfer.
class PayeeChooser extends ConsumerStatefulWidget {
  const PayeeChooser({
    super.key,
    required this.current,
    required this.account,
    required this.other,
    required this.income,
    required this.onPick,
    required this.onTransfer,
  });

  final String current;

  /// The account of the transaction, and the one it is a transfer with.
  final String account;
  final String? other;
  final bool income;
  final ValueChanged<String> onPick;

  /// Called with the account to transfer with.
  final ValueChanged<String> onTransfer;

  @override
  ConsumerState<PayeeChooser> createState() => _PayeeChooserState();
}

class _PayeeChooserState extends ConsumerState<PayeeChooser> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final payees = knownPayees(data);
    final typed = _query.text.trim();
    final shown = matchingPayees(payees, typed, 40);
    final accounts = transferAccounts(
      data,
      from: widget.account,
      income: widget.income,
      query: typed,
      keep: widget.other,
    );
    final named = transferNamed(
      data,
      typed,
      from: widget.account,
      income: widget.income,
    );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: CapsLabel(text),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Semantics(
            label: l10n.commonSearchPayee,
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (named != null) {
                  widget.onTransfer(named);
                } else if (typed.isNotEmpty) {
                  widget.onPick(typed);
                }
              },
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              style: const TextStyle(fontSize: 15),
              decoration:
                  fieldDecoration(
                    context,
                    hint: l10n.transactionSearchPayee,
                  ).copyWith(
                    fillColor: c.background,
                    prefixIcon: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: PcIcon(
                        PcIcons.search,
                        size: 18,
                        color: c.textTertiary,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(),
                  ),
            ),
          ),
        ),
        if (typed.isNotEmpty && named == null && !isKnownPayee(payees, typed))
          Tappable(
            radius: 0,
            onTap: () => widget.onPick(typed),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 12,
                children: [
                  PcIcon(PcIcons.plus, color: c.accentText),
                  Expanded(
                    child: Text(
                      l10n.transactionCreatePayee(typed),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              if (accounts.isNotEmpty) ...[
                heading(l10n.transactionTransfers),
                for (final a in accounts)
                  OptionRow(
                    title: transferChoice(a.name, income: widget.income),
                    selected: a.id == widget.other,
                    onTap: () => widget.onTransfer(a.id),
                  ),
                if (shown.isNotEmpty) heading(l10n.transactionPayeeGroup),
              ],
              for (final p in shown)
                OptionRow(
                  title: p.label,
                  subtitle: payeeHint(data, p),
                  selected: widget.other == null && p.label == widget.current,
                  onTap: () => widget.onPick(p.name),
                ),
              if (shown.isEmpty && accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Text(
                    l10n.transactionNoPayeeMatch,
                    style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The categories of [month] with what each holds, after the choices that
/// are not a category: « Reste à attribuer » for [income], « Ventiler… »
/// when [onSplit] is given.
class CategoryChooser extends ConsumerWidget {
  const CategoryChooser({
    super.key,
    required this.month,
    required this.selected,
    required this.onPick,
    this.onInflow,
    this.inflow = false,
    this.onSplit,
  });

  final Month month;
  final String? selected;
  final ValueChanged<String> onPick;

  /// Offers « Reste à attribuer », [inflow] when it is the current choice.
  final VoidCallback? onInflow;
  final bool inflow;
  final VoidCallback? onSplit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final budget = computeBudget(data, month);
    Widget special(
      String icon,
      String title,
      String hint,
      VoidCallback onTap, {
      int? amount,
      bool selected = false,
    }) => Tappable(
      radius: 0,
      selected: selected,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          spacing: 12,
          children: [
            PcIcon(icon, color: c.accentText),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                  ),
                ],
              ),
            ),
            if (amount != null)
              Amount(
                amount,
                style: TextStyle(fontSize: 13.5, color: c.textSecondary),
              ),
          ],
        ),
      ),
    );
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (onInflow case final pick?)
          special(
            PcIcons.download,
            l10n.commonLeftToAssign,
            l10n.transactionToAssignHint,
            pick,
            amount: budget.toAssign,
            selected: inflow,
          ),
        if (onSplit case final split?)
          special(
            PcIcons.split,
            l10n.transactionSplitOption,
            l10n.transactionSplitHint,
            split,
          ),
        for (final group in budget.groups)
          if (group.categories.any((l) => !l.isCard)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: CapsLabel(groupLabel(group.group)),
            ),
            for (final line in group.categories.where((l) => !l.isCard))
              OptionRow(
                title: line.category.name,
                selected: !inflow && line.category.id == selected,
                trailing: AvailableTag(line, fontSize: 13.5),
                onTap: () => onPick(line.category.id),
              ),
          ],
      ],
    );
  }
}

/// The open accounts, with their bank, type and balance, [except] one.
class AccountChooser extends ConsumerWidget {
  const AccountChooser({
    super.key,
    required this.selected,
    required this.onPick,
    this.except,
  });

  final String? selected;
  final String? except;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final facts = accountFacts(data);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        for (final f in facts.values)
          if (f.account.id != except && (!f.closed || f.account.id == selected))
            OptionRow(
              title: f.account.name,
              subtitle: [?f.bank, accountType(f.account)].join(' · '),
              selected: f.account.id == selected,
              trailing: Amount(
                f.balance,
                style: TextStyle(
                  fontSize: 13.5,
                  color: f.balance < 0 ? c.bad : c.textSecondary,
                ),
              ),
              onTap: () => onPick(f.account.id),
            ),
      ],
    );
  }
}

/// How often the transaction comes back.
class RepeatChooser extends StatelessWidget {
  const RepeatChooser({
    super.key,
    required this.selected,
    required this.onPick,
  });

  final Repeat? selected;
  final ValueChanged<Repeat?> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        for (final every in [null, ...Repeat.values])
          OptionRow(
            title: repeatChoice(every),
            subtitle: every == null ? null : l10n.scheduledRepeatHint,
            selected: every == selected,
            onTap: () => onPick(every),
          ),
      ],
    );
  }
}

/// Today, yesterday, or any day of the grid; a day to come when [future]
/// ones are allowed, which says it will be scheduled.
class DateChooser extends StatelessWidget {
  const DateChooser({
    super.key,
    required this.selected,
    required this.today,
    required this.future,
    required this.onPick,
  });

  final DateTime selected;
  final DateTime today;
  final bool future;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              for (final day in [today, yesterday])
                Expanded(
                  child: DayChip(
                    label: TxnLabels.dateValue(day, today),
                    selected: day == selected,
                    onTap: () => onPick(day),
                  ),
                ),
            ],
          ),
          DayGrid(
            selected: selected,
            today: today,
            future: future,
            onPick: onPick,
          ),
          if (selected.isAfter(today))
            Row(
              spacing: 8,
              children: [
                PcIcon(PcIcons.clock, size: 16, color: c.info),
                Expanded(
                  child: Text(
                    l10n.scheduledFuture,
                    style: TextStyle(fontSize: 12.5, color: c.info),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A day offered as a shortcut, filled when it is the one chosen.
class DayChip extends StatelessWidget {
  const DayChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final bool dense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      selected: selected,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: dense ? m.controlHeight : 44),
        padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 12),
        decoration: BoxDecoration(
          color: selected ? c.text : null,
          border: selected ? null : Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: dense ? 12.5 : 14,
              fontWeight: FontWeight.w600,
              color: selected ? c.background : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The six markers, each with the name the user gave it, which can be
/// changed here, and « Aucun marqueur ».
class FlagChooser extends ConsumerStatefulWidget {
  const FlagChooser({super.key, required this.selected, required this.onPick});

  final String? selected;
  final ValueChanged<String?> onPick;

  @override
  ConsumerState<FlagChooser> createState() => _FlagChooserState();
}

class _FlagChooserState extends ConsumerState<FlagChooser> {
  late final Future<BudgetRepository> _repo;
  late final Map<String, String> _saved;
  final _names = {
    for (final color in flagColors) color: TextEditingController(),
  };
  final _focus = {for (final color in flagColors) color: FocusNode()};

  @override
  void initState() {
    super.initState();
    _repo = ref.read(repositoryProvider.future);
    final data = ref.read(budgetDataProvider).value;
    _saved = data == null ? {} : flagNames(data.settings);
    for (final color in flagColors) {
      _names[color]!.text = _saved[color] ?? TxnLabels.flagColorName(color);
      _focus[color]!.addListener(() {
        if (!_focus[color]!.hasFocus) _rename(color);
      });
    }
  }

  @override
  void dispose() {
    for (final color in flagColors) {
      _rename(color);
      _names[color]!.dispose();
      _focus[color]!.dispose();
    }
    super.dispose();
  }

  /// Keeps what was typed for [color]; the name of its colour, or nothing,
  /// leaves it unnamed.
  void _rename(String color) {
    final typed = _names[color]!.text.trim();
    final name = typed == TxnLabels.flagColorName(color) ? '' : typed;
    if (name == (_saved[color] ?? '')) return;
    _saved[color] = name;
    _repo.then((repo) => repo.setFlagName(color, name));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            l10n.transactionFlagHint,
            style: TextStyle(fontSize: 12.5, color: c.textTertiary),
          ),
        ),
        for (final color in flagColors)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: flagColor(c, color),
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Semantics(
                    label: TxnLabels.flagNameLabel(color),
                    child: TextField(
                      controller: _names[color],
                      focusNode: _focus[color],
                      inputFormatters: [LengthLimitingTextInputFormatter(30)],
                      onSubmitted: (_) => _rename(color),
                      style: const TextStyle(fontSize: 15),
                      decoration: fieldDecoration(context),
                    ),
                  ),
                ),
                _FlagButton(
                  selected: widget.selected == color,
                  onTap: () {
                    _rename(color);
                    widget.onPick(color);
                  },
                ),
              ],
            ),
          ),
        Tappable(
          onTap: () => widget.onPick(null),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            child: Text(
              l10n.transactionNoFlag,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlagButton extends StatelessWidget {
  const _FlagButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      selected: selected,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 84, minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.accent : null,
          border: selected ? null : Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Text(
          selected ? l10n.transactionChosen : l10n.transactionChoose,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected ? c.onAccent : c.text,
          ),
        ),
      ),
    );
  }
}

/// The name of the marker of [color]: the one the user gave it, or its
/// colour's.
String flagLabel(BudgetData data, String color) =>
    flagNames(data.settings)[color] ?? TxnLabels.flagColorName(color);

/// Opens [child] under [title] as a bottom sheet on a phone and as a dialog
/// otherwise; [child] closes it through the function it is given.
Future<void> showPickerPanel(
  BuildContext context, {
  required String title,
  required Widget Function(VoidCallback close) child,
}) {
  return showPanel(
    context,
    (panel) => PickerFrame(
      title: title,
      onClose: () => Navigator.of(panel).pop(),
      child: child(() => Navigator.of(panel).pop()),
    ),
  );
}
