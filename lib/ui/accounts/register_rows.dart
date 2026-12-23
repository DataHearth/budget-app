import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/day_picker.dart';
import '../transactions/split_view.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'account_widgets.dart';

/// One transaction of the register, with what its row says about it.
class RegisterLine {
  const RegisterLine({
    required this.t,
    required this.category,
    this.account,
    this.duplicateOf,
    this.byRule = false,
    this.running,
  });

  final TransactionRow t;

  /// Empty where a category means nothing: an opening balance, an account
  /// out of the budget.
  final String category;

  /// Named when the list mixes accounts.
  final String? account;

  /// The transaction entered by hand that this bank line seems to repeat.
  final TransactionRow? duplicateOf;

  /// A bank line waiting for a review whose category its payee's rule gave.
  final bool byRule;

  /// The balance once this transaction is counted, where it is.
  final int? running;

  String get payee =>
      t.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(t.payee);
  bool get unfiled => category == l10n.commonNoCategory;

  /// Asks something of the user, from its row: a review, or a category.
  bool get asks => t.pending || duplicateOf != null || unfiled;
}

/// What the rows, panes and sheets of the register do, against the budget.
class RegisterActions {
  RegisterActions(this.context, this.ref, this.data);

  final BuildContext context;
  final WidgetRef ref;
  final BudgetData data;

  Future<void> _run(
    Future<void> Function(BudgetRepository repo) action,
  ) async => action(await ref.read(repositoryProvider.future));

  void open(TransactionRow t) =>
      showTransactionForm(context, ref, transaction: t);

  Future<void> toggle(TransactionRow t) =>
      _run((repo) => repo.setCleared(t, !t.cleared));

  Future<void> clearMany(List<TransactionRow> list) =>
      _run((repo) => repo.setClearedMany(list, true));

  Future<void> approve(List<TransactionRow> list) =>
      _run((repo) => repo.approve(list));

  Future<void> reject(TransactionRow t) => _run((repo) => repo.reject([t]));

  Future<void> merge(TransactionRow bank, TransactionRow entered) =>
      _run((repo) => repo.mergeDuplicate(bank, entered));

  Future<void> delete(List<TransactionRow> list) =>
      _run((repo) => repo.deleteTransactions(list));

  Future<void> duplicate(TransactionRow t) =>
      _run((repo) => repo.duplicateTransaction(t));

  /// A marker on one transaction comes in red; the bulk bar's comes in blue
  /// and leaves the markers already there.
  Future<void> toggleFlag(TransactionRow t) =>
      _run((repo) => repo.setFlag([t], t.flag == null ? 'red' : null));

  Future<void> flagMany(List<TransactionRow> list) =>
      _run((repo) => repo.setFlag(list, 'blue', keep: true));

  /// Where a transaction can be filed: « à attribuer » for money coming in,
  /// then every category with what it holds in [month].
  void pickCategory({
    required String title,
    Widget? subtitle,
    required Month month,
    required bool income,
    required String? selected,
    required void Function(CategoryRow? category) onPick,
    WidgetBuilder? leading,
    WidgetBuilder? footer,
  }) {
    final budget = computeBudget(data, month);
    showPicker<String?>(
      context,
      title: title,
      subtitle: subtitle,
      selected: selected,
      leading: leading,
      footer: footer,
      options: [
        if (income)
          PickOption(
            null,
            l10n.commonToAssign,
            subtitle: l10n.registerToAssignSub,
          ),
        for (final group in budget.groups)
          for (final (index, c) in group.categories.indexed)
            PickOption(
              c.category.id,
              c.category.name,
              header: index == 0 ? groupLabel(group.group) : null,
              amount: c.available,
            ),
      ],
      onPick: (id) =>
          onPick(data.categories.where((c) => c.id == id).firstOrNull),
    );
  }

  /// `−64,00 € · Visa Premier · 14 déc.`: what the chooser of [t] says
  /// under its title, the amount hidden with the others.
  Widget lineFacts(TransactionRow t) => Amount.text(
    [
      formatCents(t.amount, plus: true),
      ?data.accounts.where((a) => a.id == t.accountId).firstOrNull?.name,
      if (t.date != null) shortDate(t.date!),
    ].join(' · '),
  );

  void categorize(
    TransactionRow t, {
    WidgetBuilder? leading,
    WidgetBuilder? footer,
  }) => pickCategory(
    title: l10n.registerCategoryFor(
      t.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(t.payee),
    ),
    subtitle: lineFacts(t),
    month: budgetMonthOfDay(data, t.date!),
    income: t.amount > 0,
    // « À attribuer » is the null choice: a line with no category yet must
    // not read as one already filed there.
    selected: t.inflow ? null : t.categoryId ?? '',
    leading: leading,
    footer: footer,
    onPick: (category) => _run(
      (repo) =>
          repo.categorize(t, category: category, inflow: category == null),
    ),
  );

  void categorizeMany(List<TransactionRow> list, Month month) => pickCategory(
    title: l10n.registerCategorizeTitle,
    month: month,
    income: list.any((t) => t.amount > 0),
    selected: '',
    onPick: (category) => _run(
      (repo) => repo.categorizeMany(
        list,
        category: category,
        inflow: category == null,
      ),
    ),
  );
}

/// The review a bank line asks for, done from its row.
class ReviewActions extends StatelessWidget {
  const ReviewActions({super.key, required this.line, required this.actions});

  final RegisterLine line;
  final RegisterActions actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    final payee = line.payee;
    final entered = line.duplicateOf;
    return Wrap(
      spacing: 4,
      children: [
        if (entered != null) ...[
          _RowAction(
            l10n.commonMerge,
            payee,
            onTap: () => actions.merge(t, entered),
          ),
          _RowAction(
            l10n.commonKeepBoth,
            payee,
            onTap: () => actions.approve([t]),
          ),
        ] else if (line.unfiled)
          _RowAction(
            l10n.commonCategorize,
            payee,
            onTap: () => actions.categorize(t),
          )
        else if (t.pending)
          _RowAction(
            l10n.commonApprove,
            payee,
            onTap: () => actions.approve([t]),
          ),
        if (t.pending)
          _RowAction(
            l10n.registerReject,
            payee,
            color: c.bad,
            onTap: () => actions.reject(t),
          ),
      ],
    );
  }
}

class _RowAction extends StatelessWidget {
  const _RowAction(this.label, this.payee, {required this.onTap, this.color});

  final String label;
  final String payee;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      semanticLabel: '$label $payee',
      child: Container(
        constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Center(
          widthFactor: 1,
          child: ExcludeSemantics(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: color ?? context.colors.accentText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small « à valider » tag of a bank line.
class PendingPill extends StatelessWidget {
  const PendingPill({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.warnBackground,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        l10n.commonToReview,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: c.warn,
        ),
      ),
    );
  }
}

/// The mark that clears a transaction, or says it is locked.
class MarkButton extends StatelessWidget {
  const MarkButton({
    super.key,
    required this.line,
    required this.onTap,
    this.width = 44,
    this.height = 44,
  });

  final RegisterLine line;
  final VoidCallback onTap;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = line.t;
    final label = t.reconciled
        ? l10n.registerLocked(line.payee)
        : t.cleared
        ? l10n.registerUnclearOne(line.payee)
        : l10n.registerClearOne(line.payee);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Tappable(
        onTap: t.reconciled ? null : onTap,
        semanticLabel: label,
        selected: t.cleared,
        child: SizedBox(
          width: width,
          height: height,
          child: Center(child: ClearMark(transaction: t)),
        ),
      ),
    );
  }
}

/// A day of the phone's list: its transactions in one card.
class PhoneRow extends StatelessWidget {
  const PhoneRow({
    super.key,
    required this.line,
    required this.actions,
    required this.first,
    required this.onMenu,
  });

  final RegisterLine line;
  final RegisterActions actions;
  final bool first;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    final tail = [
      if (line.byRule) l10n.settingsRuleReason,
      ?line.account,
      if (t.memo.isNotEmpty) t.memo,
      if (t.pending && labelBeside(t.bankLabel, t.payee)) t.bankLabel,
    ];
    final detail = TextSpan(
      children: [
        if (line.category.isNotEmpty)
          TextSpan(
            text: line.category,
            style: TextStyle(color: line.unfiled ? c.warn : c.textTertiary),
          ),
        for (final (i, part) in tail.indexed)
          TextSpan(text: i == 0 && line.category.isEmpty ? part : ' · $part'),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MarkButton(
                line: line,
                height: 64,
                onTap: () => actions.toggle(t),
              ),
              Expanded(
                child: Tappable(
                  onTap: () => actions.open(t),
                  radius: 0,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 3,
                            children: [
                              Row(
                                spacing: 6,
                                children: [
                                  Flexible(
                                    child: Text(
                                      line.payee,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (t.flag != null) FlagDot(t.flag),
                                  if (t.isSplit) const SplitMark(),
                                ],
                              ),
                              if (detail.children!.isNotEmpty)
                                Text.rich(
                                  detail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ),
                                ),
                              if (line.duplicateOf case final entered?)
                                Text(
                                  l10n.registerDuplicateOf(
                                    shortDate(entered.date!),
                                  ),
                                  style: TextStyle(fontSize: 12, color: c.warn),
                                ),
                              if (t.pending) const PendingPill(),
                            ],
                          ),
                        ),
                        Amount(
                          t.amount,
                          plus: true,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: t.amount > 0 ? c.ok : c.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconAction(
                icon: PcIcon(PcIcons.more, stroke: 2.6, color: c.textTertiary),
                label: l10n.registerActions(line.payee),
                onTap: onMenu,
              ),
            ],
          ),
          if (line.asks)
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 8, 6),
              child: ReviewActions(line: line, actions: actions),
            ),
        ],
      ),
    );
  }
}

enum RegisterColumn {
  check,
  flag,
  date,
  payee,
  category,
  memo,
  amount,
  outflow,
  inflow,
  running,
  mark,
}

/// The columns of a register table and the share of the width each takes,
/// as the mock-ups lay them out: a touch table on a tablet, a dense one
/// with checks, outflow and inflow on a desktop.
typedef TableColumns = Map<RegisterColumn, int>;

TableColumns tableColumns({required bool desktop, required bool running}) =>
    !desktop
    ? const {
        RegisterColumn.flag: 5,
        RegisterColumn.date: 11,
        RegisterColumn.payee: 24,
        RegisterColumn.category: 21,
        RegisterColumn.memo: 15,
        RegisterColumn.amount: 17,
        RegisterColumn.mark: 7,
      }
    : running
    ? const {
        RegisterColumn.check: 4,
        RegisterColumn.flag: 3,
        RegisterColumn.date: 9,
        RegisterColumn.payee: 17,
        RegisterColumn.category: 18,
        RegisterColumn.memo: 14,
        RegisterColumn.outflow: 10,
        RegisterColumn.inflow: 10,
        RegisterColumn.running: 10,
        RegisterColumn.mark: 5,
      }
    : const {
        RegisterColumn.check: 4,
        RegisterColumn.flag: 3,
        RegisterColumn.date: 9,
        RegisterColumn.payee: 20,
        RegisterColumn.category: 21,
        RegisterColumn.memo: 18,
        RegisterColumn.outflow: 10,
        RegisterColumn.inflow: 10,
        RegisterColumn.mark: 5,
      };

bool _end(RegisterColumn column) =>
    column == RegisterColumn.amount ||
    column == RegisterColumn.outflow ||
    column == RegisterColumn.inflow ||
    column == RegisterColumn.running;

bool _center(RegisterColumn column) =>
    column == RegisterColumn.check ||
    column == RegisterColumn.flag ||
    column == RegisterColumn.mark;

/// One line of a register table, laid out on [columns].
class TableLine extends StatelessWidget {
  const TableLine({
    super.key,
    required this.columns,
    required this.cells,
    this.height,
    this.color,
    this.top = false,
  });

  final TableColumns columns;
  final Map<RegisterColumn, Widget> cells;
  final double? height;
  final Color? color;

  /// Cells aligned to the top, for an editor taller than a row.
  final bool top;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        // Beside the detail of a line, a tablet's table runs narrow.
        final gap = top ? 4.0 : (box.maxWidth < 640 ? 8.0 : 12.0);
        return Container(
          constraints: BoxConstraints(
            minHeight: height ?? context.metrics.rowHeight,
          ),
          decoration: BoxDecoration(
            color: color,
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            crossAxisAlignment: top
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              for (final MapEntry(key: column, value: share) in columns.entries)
                Expanded(
                  flex: share,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: _center(column) ? 2 : gap,
                      vertical: top ? 8 : 0,
                    ),
                    child: Align(
                      alignment: _center(column)
                          ? Alignment.center
                          : _end(column)
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      // An amount or a date is never cut: it shrinks to its
                      // column.
                      child:
                          (_end(column) || column == RegisterColumn.date) &&
                              !top
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: _end(column)
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: cells[column] ?? const SizedBox(),
                            )
                          : cells[column] ?? const SizedBox(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A box of the desktop tables, ticked to act on several transactions.
class CheckCell extends StatelessWidget {
  const CheckCell({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: 18,
        child: Checkbox(
          value: value,
          onChanged: (on) => onChanged(on ?? false),
          activeColor: c.accent,
          checkColor: c.onAccent,
          side: BorderSide(color: c.textTertiary, width: 1.5),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

/// The head of a register table.
class TableHead extends StatelessWidget {
  const TableHead({
    super.key,
    required this.columns,
    required this.allChecked,
    required this.onCheckAll,
  });

  final TableColumns columns;
  final bool allChecked;
  final ValueChanged<bool> onCheckAll;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget head(String text) =>
        FittedBox(fit: BoxFit.scaleDown, child: CapsLabel(text));
    Widget icon(String data, String label) => Semantics(
      label: label,
      child: PcIcon(data, size: 16, color: c.textTertiary),
    );
    return TableLine(
      columns: columns,
      height: 38,
      cells: {
        RegisterColumn.check: CheckCell(
          value: allChecked,
          label: l10n.commonSelectAll,
          onChanged: onCheckAll,
        ),
        RegisterColumn.flag: icon(PcIcons.flag, l10n.commonFlag),
        RegisterColumn.date: head(l10n.commonDate),
        RegisterColumn.payee: head(l10n.commonPayee),
        RegisterColumn.category: head(l10n.commonCategory),
        RegisterColumn.memo: head(l10n.commonNote),
        RegisterColumn.amount: head(l10n.commonAmount),
        RegisterColumn.outflow: head(l10n.commonOutflow),
        RegisterColumn.inflow: head(l10n.commonInflow),
        RegisterColumn.running: head(l10n.commonBalance),
        RegisterColumn.mark: icon(PcIcons.check, l10n.registerClearedColumn),
      },
    );
  }
}

/// A transaction as a line of a table: selecting it opens its detail on a
/// tablet, its editor on a desktop.
class RegisterTableRow extends StatelessWidget {
  const RegisterTableRow({
    super.key,
    required this.line,
    required this.columns,
    required this.actions,
    required this.selected,
    required this.checked,
    required this.onSelect,
    required this.onCheck,
  });

  final RegisterLine line;
  final TableColumns columns;
  final RegisterActions actions;
  final bool selected;
  final bool checked;
  final VoidCallback onSelect;
  final ValueChanged<bool> onCheck;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    final desktop = columns.containsKey(RegisterColumn.check);
    final size = desktop ? 13.5 : 14.0;
    Widget text(String value, Color color, {FontWeight? weight}) => Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: size, color: color, fontWeight: weight),
    );
    Widget amount(int cents, {Color? color, FontWeight? weight}) => Amount(
      cents,
      style: TextStyle(fontSize: size, color: color, fontWeight: weight),
    );
    final inflow = t.amount > 0;
    final row = TableLine(
      columns: columns,
      color: selected || checked ? c.accentSoft : null,
      cells: {
        RegisterColumn.check: CheckCell(
          value: checked,
          label: l10n.commonSelect(line.payee),
          onChanged: onCheck,
        ),
        RegisterColumn.flag: FlagDot(t.flag),
        RegisterColumn.date: text(
          t.date == null ? '' : shortDate(t.date!),
          c.textSecondary,
        ),
        RegisterColumn.payee: Row(
          spacing: 6,
          children: [
            Flexible(child: text(line.payee, c.text, weight: FontWeight.w500)),
            if (t.isSplit) const SplitMark(),
            if (t.pending) const PendingPill(),
          ],
        ),
        RegisterColumn.category: text(
          line.category,
          line.unfiled ? c.warn : c.textSecondary,
        ),
        RegisterColumn.memo: text(
          [?line.account, if (t.memo.isNotEmpty) t.memo].join(' · '),
          c.textTertiary,
        ),
        RegisterColumn.amount: Amount(
          t.amount,
          plus: true,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w600,
            color: inflow ? c.ok : c.text,
          ),
        ),
        if (!inflow && t.amount != 0) RegisterColumn.outflow: amount(-t.amount),
        if (inflow) RegisterColumn.inflow: amount(t.amount, color: c.ok),
        if (line.running case final running?)
          RegisterColumn.running: amount(running, color: c.textSecondary),
        RegisterColumn.mark: MarkButton(
          line: line,
          width: desktop ? 34 : 44,
          height: desktop ? 34 : 44,
          onTap: () => actions.toggle(t),
        ),
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          selected: selected,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onSelect,
              hoverColor: c.surfaceMuted.withValues(alpha: 0.6),
              child: row,
            ),
          ),
        ),
        if (line.asks)
          Container(
            padding: const EdgeInsets.fromLTRB(48, 2, 8, 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 8,
              children: [
                if (line.duplicateOf case final entered?)
                  Flexible(
                    child: Text(
                      l10n.registerDuplicateOf(shortDate(entered.date!)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.warn),
                    ),
                  )
                else if (labelBeside(t.bankLabel, t.payee))
                  Flexible(
                    child: Text(
                      t.bankLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: peculeMonoFontFamily,
                        color: c.textTertiary,
                      ),
                    ),
                  ),
                ReviewActions(line: line, actions: actions),
              ],
            ),
          ),
      ],
    );
  }
}

/// The selected line of the desktop table, turned into fields.
class InlineEditor extends ConsumerStatefulWidget {
  const InlineEditor({
    super.key,
    required this.line,
    required this.columns,
    required this.actions,
    required this.onDone,
  });

  final RegisterLine line;
  final TableColumns columns;
  final RegisterActions actions;
  final VoidCallback onDone;

  @override
  ConsumerState<InlineEditor> createState() => _InlineEditorState();
}

class _InlineEditorState extends ConsumerState<InlineEditor> {
  late final TransactionRow _t = widget.line.t;
  late final _payee = TextEditingController(text: payeeLabel(_t.payee));
  late final _memo = TextEditingController(text: _t.memo);
  late final _out = TextEditingController(
    text: _t.amount < 0 ? entryCents(-_t.amount) : '',
  );
  late final _in = TextEditingController(
    text: _t.amount > 0 ? entryCents(_t.amount) : '',
  );
  late var _date = _t.date!;
  late String? _category = _t.categoryId;
  late var _inflow = _t.inflow;
  var _invalid = false;

  @override
  void dispose() {
    _payee.dispose();
    _memo.dispose();
    _out.dispose();
    _in.dispose();
    super.dispose();
  }

  int? get _amount {
    final inn = _in.text.trim();
    final out = _out.text.trim();
    if (inn.isNotEmpty) return parseCents(inn);
    if (out.isEmpty) return 0;
    final cents = parseCents(out);
    return cents == null ? null : -cents;
  }

  Future<void> _save() async {
    final amount = _amount;
    if (amount == null) {
      setState(() => _invalid = true);
      return;
    }
    final data = widget.actions.data;
    final mirror = data.transactions
        .where((m) => m.id == _t.transferId)
        .firstOrNull;
    final repo = await ref.read(repositoryProvider.future);
    await repo.saveTransaction(
      TransactionInput(
        accountId: _t.accountId!,
        date: _date,
        amount: amount,
        payee: storedPayee(_payee.text.trim(), was: _t.payee),
        memo: _memo.text.trim(),
        categoryId: mirror == null ? _category : null,
        inflow: mirror == null && _inflow,
        cleared: _t.cleared,
        transferAccountId: mirror?.accountId,
      ),
      existing: _t,
    );
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final data = widget.actions.data;
    InputDecoration decoration(String? hint, {bool error = false}) =>
        fieldDecoration(context, hint: hint).copyWith(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 9,
          ),
          enabledBorder: error
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(m.radius),
                  borderSide: BorderSide(color: c.bad),
                )
              : null,
        );
    Widget field(
      String label,
      TextEditingController controller, {
      bool amount = false,
      String? hint,
    }) => Semantics(
      label: label,
      child: TextField(
        controller: controller,
        textAlign: amount ? TextAlign.right : TextAlign.start,
        style: amount
            ? const TextStyle(fontSize: 13).amount
            : const TextStyle(fontSize: 13),
        keyboardType: amount
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        inputFormatters: [LengthLimitingTextInputFormatter(amount ? 14 : 60)],
        onChanged: amount && _invalid
            ? (_) => setState(() => _invalid = false)
            : null,
        onSubmitted: (_) => _save(),
        decoration: decoration(hint, error: amount && _invalid),
      ),
    );
    Widget picker(String label, String value, VoidCallback? onTap) => Semantics(
      label: label,
      button: true,
      child: Tappable(
        onTap: onTap,
        child: Container(
          height: m.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: Row(
            spacing: 4,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              if (onTap != null)
                PcIcon(PcIcons.chevD, size: 14, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
    Widget small(String label, VoidCallback onTap, {bool primary = false}) =>
        Material(
          color: primary ? c.accent : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: primary ? BorderSide.none : BorderSide(color: c.line),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 28,
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: primary ? c.onAccent : c.text,
                ),
              ),
            ),
          ),
        );
    final transfer = _t.transferId != null;
    final categoryName = transfer
        ? l10n.commonTransfer
        : _inflow
        ? l10n.registerInflow
        : data.categories.where((x) => x.id == _category).firstOrNull?.name ??
              (_category == null ? splitCategoryLabel(_t) : null) ??
              l10n.commonNoCategory;
    final today = ref.read(todayProvider);
    return TableLine(
      columns: widget.columns,
      color: c.accentSoft,
      top: true,
      cells: {
        RegisterColumn.date: picker(
          l10n.commonDate,
          shortDate(_date),
          () => showDayPicker(
            context,
            selected: parseDay(_date),
            today: today,
            onPick: (day) => setState(() => _date = dayKey(day)),
          ),
        ),
        RegisterColumn.payee: field(l10n.commonPayee, _payee),
        RegisterColumn.category: picker(
          l10n.commonCategory,
          categoryName,
          transfer
              ? null
              : () => widget.actions.pickCategory(
                  title: l10n.registerCategoryFor(widget.line.payee),
                  month: budgetMonthOfDay(data, _date),
                  income: (_amount ?? 0) > 0,
                  selected: _inflow ? null : _category ?? '',
                  onPick: (category) => setState(() {
                    _category = category?.id;
                    _inflow = category == null;
                  }),
                ),
        ),
        RegisterColumn.memo: field(
          l10n.commonNote,
          _memo,
          hint: l10n.commonNote,
        ),
        RegisterColumn.outflow: Column(
          spacing: 6,
          children: [
            field(l10n.commonOutflow, _out, amount: true, hint: '0,00'),
            small(l10n.commonCancel, widget.onDone),
          ],
        ),
        RegisterColumn.inflow: Column(
          spacing: 6,
          children: [
            field(l10n.commonInflow, _in, amount: true, hint: '0,00'),
            small(l10n.commonSave, _save, primary: true),
          ],
        ),
        if (widget.line.running case final running?)
          RegisterColumn.running: Padding(
            padding: const EdgeInsets.only(top: 8, right: 8),
            child: Amount(
              running,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
          ),
        RegisterColumn.mark: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: ClearMark(transaction: _t),
        ),
      },
    );
  }
}
