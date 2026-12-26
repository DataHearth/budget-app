import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../budget/stored_names.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../import/rules.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/split_view.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'account_widgets.dart';
import 'register_panels.dart';
import 'register_rows.dart';

enum RegisterFilter {
  all,
  toReview,
  uncleared,
  uncategorised,
  flagged;

  String get label => switch (this) {
    all => l10n.budgetFilterAll,
    toReview => l10n.commonToReview,
    uncleared => l10n.registerFilterUncleared,
    uncategorised => l10n.commonNoCategory,
    flagged => l10n.registerFilterFlagged,
  };
}

/// Widths of the wide register, inside its padding: under [_sumsFrom] the
/// header shows the balance alone; under [_labelledTools] the toolbar
/// buttons other than « Nouvelle opération » show their icon alone, and
/// under [_labelledNew] that one too.
const _sumsFrom = 600.0;
const _labelledTools = 830.0;
const _labelledNew = 560.0;

/// The transactions of one account, or of all the accounts of the budget,
/// most recent first. Bank lines are approved, merged or rejected from their
/// row. A phone lists them by day; a tablet shows a table whose selected
/// line opens beside it; a desktop shows a dense table, edited in place,
/// whose lines can be ticked to act on several at once.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    required this.wide,
    this.desktop = false,
    this.onBack,
    this.onGone,
    this.onImport,
    this.onOpenBank,
    this.accountId,
    this.filter = RegisterFilter.all,
    this.reconcile = false,
    this.focusSearch = false,
  });

  /// Null for the transactions of every account.
  final String? accountId;
  final bool wide;
  final bool desktop;

  /// Null where the screen is reached from the navigation itself.
  final VoidCallback? onBack;

  /// Leaves the account once it is closed or deleted.
  final VoidCallback? onGone;

  /// Imports a bank file into the account given, if any.
  final ValueChanged<String?>? onImport;

  /// Offered where nothing waits for a review: syncing brings new lines.
  final VoidCallback? onOpenBank;

  /// The filter the screen opens with.
  final RegisterFilter filter;

  /// Opens on the reconciliation of the account.
  final bool reconcile;

  /// Opens with the search field focused.
  final bool focusSearch;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _search = TextEditingController();
  late var _filter = widget.filter;
  var _upcomingOpen = false;
  var _running = false;

  /// The transaction opened beside the table, or edited in place.
  String? _selected;

  /// The transactions ticked on a desktop.
  final _checked = <String>{};

  @override
  void initState() {
    super.initState();
    if (widget.reconcile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reconcile());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reconcile() async {
    final data = await ref.read(budgetDataProvider.future);
    final account = data.accounts
        .where((a) => a.id == widget.accountId && !a.deleted)
        .firstOrNull;
    if (account == null || !mounted) return;
    await showReconcile(context, account);
  }

  String _categoryOf(BudgetData data, TransactionRow t) {
    if (t.transferId != null) return l10n.commonTransfer;
    final account = data.accounts.where((a) => a.id == t.accountId).firstOrNull;
    if (account?.kind == 'tracking') return '';
    if (t.inflow) return l10n.registerInflow;
    if (splitCategoryLabel(t) case final split?) return split;
    final category = data.categories
        .where((c) => c.id == t.categoryId)
        .firstOrNull;
    if (category != null) return category.name;
    return t.payee == openingPayee ? '' : l10n.commonNoCategory;
  }

  void _setFilter(RegisterFilter filter) => setState(() {
    _filter = filter;
    _selected = null;
    _checked.clear();
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = widget.wide;
    final desktop = wide && widget.desktop;
    final data = ref.watch(budgetDataProvider).value;
    final account = data?.accounts
        .where((a) => a.id == widget.accountId && !a.deleted)
        .firstOrNull;
    if (data == null || (account == null && widget.accountId != null)) {
      return PendingScreen(l10n.registerMissing);
    }
    final now = ref.read(clockProvider)();
    final today = ref.watch(todayProvider);
    final kinds = {for (final a in data.accounts) a.id: a.kind};
    // Across accounts, the list is the budget's: what is only tracked stays
    // on its own account.
    bool here(TransactionRow t) =>
        !t.deleted &&
        (account == null
            ? kinds[t.accountId] != 'tracking'
            : t.accountId == account.id);
    final counted = data.transactions.where(here).toList();
    final cleared = counted.fold(
      0,
      (sum, t) => sum + (t.cleared ? t.amount : 0),
    );
    final balance = counted.fold(0, (sum, t) => sum + t.amount);
    // The bank line of a suspected duplicate counts nowhere, but it is
    // listed: its row is where it gets merged or kept.
    final entered = {
      for (final d in data.duplicates)
        if (here(d.bank)) d.bank.id: d.entered,
    };
    final all = [...counted, ...data.duplicates.map((d) => d.bank).where(here)]
      ..sort(newestFirst);
    final running = <String, int>{};
    var sum = 0;
    for (final t in counted.toList()..sort((a, b) => newestFirst(b, a))) {
      sum += t.amount;
      running[t.id] = sum;
    }

    // A bank line is asked for under « à valider » until it is approved, so
    // that nothing is counted twice.
    final loose = {
      for (final t in uncategorized(data))
        if (!t.pending) t.id,
    };
    final names = {for (final a in data.accounts) a.id: a.name};
    RegisterLine lineOf(TransactionRow t) => RegisterLine(
      t: t,
      category: _categoryOf(data, t),
      account: account == null ? names[t.accountId] : null,
      duplicateOf: entered[t.id],
      byRule:
          t.pending &&
          t.categoryId != null &&
          payeeFor(
                t.bankLabel,
                data.payees,
                data.payeeRules,
                amount: t.amount,
                accountId: t.accountId,
              )?.categoryId ==
              t.categoryId,
      running: running[t.id],
    );
    final ready = [
      for (final t in all)
        if (t.pending &&
            !entered.containsKey(t.id) &&
            _categoryOf(data, t) != l10n.commonNoCategory)
          t,
    ];
    final toReview = all.where((t) => t.pending).length;
    bool matches(RegisterFilter filter, TransactionRow t) => switch (filter) {
      RegisterFilter.all => true,
      RegisterFilter.toReview => t.pending,
      RegisterFilter.uncleared => !t.cleared,
      RegisterFilter.uncategorised => loose.contains(t.id),
      RegisterFilter.flagged => t.flag != null,
    };
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final t in all)
        if (matches(_filter, t) &&
            (query.isEmpty ||
                '${payeeLabel(t.payee)} ${t.memo} ${t.bankLabel} ${_categoryOf(data, t)}'
                    .toLowerCase()
                    .contains(query)))
          lineOf(t),
    ];
    final actions = RegisterActions(context, ref, data);
    final linked = account == null
        ? null
        : accountFacts(
            data,
            lastSyncs: {
              for (final e
                  in (ref.watch(bankDeviceProvider).value?.times ?? const {})
                      .entries)
                e.key: e.value.success,
            },
          )[account.id];

    void add() => showTransactionForm(context, ref, accountId: account?.id);
    final importable = account == null
        ? data.accounts.any((a) => !a.deleted && a.kind != 'tracking')
        : account.kind != 'tracking';
    final onImport = widget.onImport == null || !importable
        ? null
        : () => widget.onImport!(account?.id);
    final onReconcile = account == null
        ? null
        : () => showReconcile(context, account);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: l10n.commonUndo(undoable),
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );
    final manage = account == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.more, stroke: 2.6),
            label: l10n.accountsManage,
            onTap: () => showAccountOptions(
              context,
              ref,
              account,
              balance: balance,
              onGone: widget.onGone ?? widget.onBack,
              onOpenBank: widget.onOpenBank,
            ),
          );
    final back = widget.onBack == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.back, size: 24),
            label: l10n.commonBackToAccounts,
            onTap: widget.onBack,
          );

    final syncText = account == null
        ? l10n.registerAllMeta
        : linked?.lastSync != null || (linked?.linked ?? false)
        ? linked!.line(now)
        : l10n.commonManualAccount;
    final reconcileText = account == null
        ? null
        : account.reconciledOn == null
        ? l10n.registerNeverReconciled
        : RegisterLabels.reconciledOn(account.reconciledOn!, today);
    final identity = account == null
        ? l10n.registerAllSub
        : [?linked?.bank, accountType(account)].join(' · ');
    Widget meta(String text, double size) => Row(
      spacing: 6,
      children: [
        SyncDot(linked: linked?.linked ?? false),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: size, color: c.textTertiary),
          ),
        ),
      ],
    );

    final chips = Semantics(
      label: l10n.registerFilters,
      container: true,
      child: Row(
        spacing: wide ? 6 : 8,
        children: [
          for (final filter in RegisterFilter.values)
            if (filter != RegisterFilter.toReview ||
                toReview > 0 ||
                _filter == filter)
              ChoicePill(
                label: filter.label,
                count: filter == RegisterFilter.all
                    ? null
                    : switch (all.where((t) => matches(filter, t)).length) {
                        0 => null,
                        final n => n,
                      },
                selected: filter == _filter,
                onTap: () => _setFilter(filter),
              ),
        ],
      ),
    );
    final search = Semantics(
      label: l10n.registerSearch,
      child: TextField(
        controller: _search,
        autofocus: widget.focusSearch,
        onChanged: (_) => setState(() {}),
        style: TextStyle(fontSize: wide ? 13.5 : 14.5),
        decoration: fieldDecoration(context, hint: l10n.registerSearchHint)
            .copyWith(
              prefixIcon: Padding(
                padding: EdgeInsets.only(left: wide ? 10 : 12, right: 8),
                child: PcIcon(
                  PcIcons.search,
                  size: wide ? 16 : 18,
                  color: c.textTertiary,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(),
            ),
      ),
    );
    final upcomingFold = switch (upcoming(data, accountId: account?.id)) {
      final soon when soon.isNotEmpty => _Upcoming(
        scheduled: soon.take(5).toList(),
        wide: wide,
        open: _upcomingOpen,
        onToggle: () => setState(() => _upcomingOpen = !_upcomingOpen),
      ),
      _ => null,
    };
    final approveReady = _filter == RegisterFilter.toReview && ready.isNotEmpty
        ? Padding(
            padding: EdgeInsets.only(bottom: wide ? 10 : 14),
            child: SecondaryButton(
              label: l10n.reviewApproveReady(ready.length),
              onTap: () => actions.approve(ready),
            ),
          )
        : null;
    final empty = shown.isEmpty
        ? _Empty(
            text: all.isEmpty
                ? l10n.commonNoTransactions
                : _filter == RegisterFilter.toReview && query.isEmpty
                ? l10n.registerAllReviewed
                : l10n.registerNoMatch,
            onOpenBank: _filter == RegisterFilter.toReview && query.isEmpty
                ? widget.onOpenBank
                : null,
            onClear: all.isEmpty
                ? null
                : () {
                    _search.clear();
                    _setFilter(RegisterFilter.all);
                  },
          )
        : null;

    final Widget body;
    if (wide) {
      final selected = shown.where((l) => l.t.id == _selected).firstOrNull;
      final columns = tableColumns(desktop: desktop, running: _running);
      final checked = [
        for (final l in shown)
          if (_checked.contains(l.t.id)) l.t,
      ];
      final figure = TextStyle(fontSize: 14, color: c.textSecondary);
      Widget sumOf(String label, Widget amount) => MergeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 1,
          children: [CapsLabel(label), amount],
        ),
      );
      final op = Text(
        '+',
        style: TextStyle(fontSize: 14, color: c.textTertiary),
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: EdgeInsets.only(left: back == null ? 20 : 8, right: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: LayoutBuilder(
              builder: (context, box) => Row(
                spacing: 16,
                children: [
                  ?back,
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            account?.name ?? l10n.commonAllAccounts,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        meta(
                          [
                            if (account != null) identity,
                            syncText,
                            ?reconcileText,
                          ].join(' · '),
                          12.5,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    spacing: 12,
                    children: [
                      if (box.maxWidth >= _sumsFrom) ...[
                        sumOf(
                          l10n.registerCleared,
                          Amount(cleared, style: figure),
                        ),
                        op,
                        sumOf(
                          l10n.commonUncleared,
                          Amount(balance - cleared, style: figure),
                        ),
                        Text(
                          '=',
                          style: TextStyle(fontSize: 14, color: c.textTertiary),
                        ),
                      ],
                      sumOf(
                        l10n.commonCurrentBalance,
                        Amount(
                          balance,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: balance < 0 ? c.bad : c.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (undo != null || manage != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [?undo, ?manage],
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final labelled = box.maxWidth >= _labelledTools;
                    return Row(
                      spacing: 8,
                      children: [
                        ToolButton(
                          label: l10n.commonNewTransaction,
                          icon: PcIcons.plus,
                          kind: ToolKind.primary,
                          iconOnly: box.maxWidth < _labelledNew,
                          onTap: add,
                        ),
                        if (onImport != null)
                          ToolButton(
                            label: l10n.commonImportFile,
                            icon: PcIcons.upload,
                            iconOnly: !labelled,
                            onTap: onImport,
                          ),
                        if (onReconcile != null)
                          ToolButton(
                            label: l10n.commonReconcile,
                            icon: PcIcons.lock,
                            iconOnly: !labelled,
                            onTap: onReconcile,
                          ),
                        if (toReview > 0 && _filter != RegisterFilter.toReview)
                          ToolButton(
                            label: l10n.registerReviewShort(toReview),
                            icon: PcIcons.inbox,
                            kind: ToolKind.warn,
                            iconOnly: !labelled,
                            onTap: () => _setFilter(RegisterFilter.toReview),
                          ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: SizedBox(
                                height: context.metrics.controlHeight,
                                child: search,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: chips,
                      ),
                    ),
                    if (desktop)
                      Semantics(
                        toggled: _running,
                        child: Tappable(
                          onTap: () => setState(() => _running = !_running),
                          child: Container(
                            height: context.metrics.controlHeight - 2,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _running ? c.accentSoft : null,
                              border: _running
                                  ? null
                                  : Border.all(color: c.line),
                              borderRadius: BorderRadius.circular(
                                context.metrics.radius,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 6,
                              children: [
                                PcIcon(
                                  PcIcons.reports,
                                  size: 16,
                                  color: _running
                                      ? c.accentText
                                      : c.textSecondary,
                                ),
                                Text(
                                  l10n.registerRunning,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _running
                                        ? c.accentText
                                        : c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (desktop && checked.isNotEmpty)
            _BulkBar(
              checked: checked,
              actions: actions,
              month: Month.of(today),
              onClear: () => setState(_checked.clear),
            ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    children: [
                      ?upcomingFold,
                      ?approveReady,
                      TableHead(
                        columns: columns,
                        allChecked:
                            shown.isNotEmpty && checked.length == shown.length,
                        onCheckAll: (on) => setState(() {
                          _checked.clear();
                          if (on) _checked.addAll(shown.map((l) => l.t.id));
                        }),
                      ),
                      for (final line in shown)
                        if (desktop && line.t.id == _selected)
                          InlineEditor(
                            key: ValueKey(line.t.id),
                            line: line,
                            columns: columns,
                            actions: actions,
                            onDone: () => setState(() => _selected = null),
                          )
                        else
                          RegisterTableRow(
                            key: ValueKey(line.t.id),
                            line: line,
                            columns: columns,
                            actions: actions,
                            selected: line.t.id == _selected,
                            checked: _checked.contains(line.t.id),
                            onSelect: () =>
                                setState(() => _selected = line.t.id),
                            onCheck: (on) => setState(
                              () => on
                                  ? _checked.add(line.t.id)
                                  : _checked.remove(line.t.id),
                            ),
                          ),
                      ?empty,
                    ],
                  ),
                ),
                if (!desktop && selected != null)
                  LineDetail(
                    key: ValueKey(selected.t.id),
                    line: selected,
                    accountName: names[selected.t.accountId],
                    actions: actions,
                    onClose: () => setState(() => _selected = null),
                  ),
              ],
            ),
          ),
        ],
      );
    } else {
      final byDay = <String, List<RegisterLine>>{};
      for (final line in shown) {
        byDay.putIfAbsent(line.t.date ?? '', () => []).add(line);
      }
      final thisYear = '${today.year}';
      final card = BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      );
      final small = TextStyle(fontSize: 12.5, color: c.textSecondary);
      body = SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: context.metrics.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: EdgeInsets.only(left: back == null ? 16 : 4, right: 8),
              child: Row(
                spacing: 2,
                children: [
                  ?back,
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 1,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            account?.name ?? l10n.commonAllAccounts,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        Text(
                          identity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  ?undo,
                  ?manage,
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: card,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        MergeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 3,
                            children: [
                              CapsLabel(l10n.commonCurrentBalance),
                              Amount(
                                balance,
                                style: TextStyle(
                                  fontSize: 26,
                                  height: 1.1,
                                  fontWeight: FontWeight.w600,
                                  color: balance < 0 ? c.bad : c.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        MergeSemantics(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(l10n.registerCleared, style: small),
                              Amount(
                                cleared,
                                style: small.copyWith(color: c.text),
                              ),
                              Text('+', style: small),
                              Text(l10n.commonUncleared, style: small),
                              Amount(
                                balance - cleared,
                                style: small.copyWith(color: c.text),
                              ),
                            ],
                          ),
                        ),
                        meta([syncText, ?reconcileText].join(' · '), 12),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        flex: 12,
                        child: ToolButton(
                          label: l10n.commonAdd,
                          icon: PcIcons.plus,
                          kind: ToolKind.primary,
                          height: 44,
                          padding: 8,
                          onTap: add,
                        ),
                      ),
                      if (onReconcile != null)
                        Expanded(
                          flex: 10,
                          child: ToolButton(
                            label: l10n.commonReconcileShort,
                            icon: PcIcons.lock,
                            height: 44,
                            padding: 8,
                            onTap: onReconcile,
                          ),
                        ),
                      if (onImport != null)
                        Expanded(
                          flex: 10,
                          child: ToolButton(
                            label: l10n.commonImport,
                            icon: PcIcons.upload,
                            height: 44,
                            padding: 8,
                            onTap: onImport,
                          ),
                        ),
                    ],
                  ),
                  if (toReview > 0 && _filter != RegisterFilter.toReview) ...[
                    const SizedBox(height: 14),
                    Material(
                      color: c.warnBackground,
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                      child: InkWell(
                        onTap: () => _setFilter(RegisterFilter.toReview),
                        borderRadius: BorderRadius.circular(
                          context.metrics.radius,
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.only(left: 14, right: 12),
                          child: Row(
                            spacing: 10,
                            children: [
                              PcIcon(PcIcons.inbox, color: c.warn),
                              Expanded(
                                child: Text(
                                  l10n.registerReviewLines(toReview),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: c.warn,
                                  ),
                                ),
                              ),
                              PcIcon(PcIcons.chevR, size: 16, color: c.warn),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  search,
                  const SizedBox(height: 14),
                  // The row runs to the edges of the screen as it scrolls;
                  // a pill is as tall as a control.
                  SizedBox(
                    height: context.metrics.controlHeight,
                    child: LayoutBuilder(
                      builder: (context, box) => OverflowBox(
                        minWidth: box.maxWidth + 32,
                        maxWidth: box.maxWidth + 32,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: chips,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ?upcomingFold,
                  ?approveReady,
                  ?empty,
                  for (final MapEntry(key: day, value: lines)
                      in byDay.entries) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                      child: CapsLabel(
                        day.isEmpty
                            ? l10n.registerNoDate
                            : day.startsWith(thisYear)
                            ? shortDate(day)
                            : '${shortDate(day)} ${Month.parse(day).year}',
                        color: c.textSecondary,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: card,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final (index, line) in lines.indexed)
                            PhoneRow(
                              key: ValueKey(line.t.id),
                              line: line,
                              actions: actions,
                              first: index == 0,
                              onMenu: () =>
                                  showLineMenu(context, line, actions),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    // The shell holds every back while this screen shows, and passes it on.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      child: body,
    );
  }
}

/// What a desktop does with the transactions ticked in its table.
class _BulkBar extends StatelessWidget {
  const _BulkBar({
    required this.checked,
    required this.actions,
    required this.month,
    required this.onClear,
  });

  final List<TransactionRow> checked;
  final RegisterActions actions;
  final Month month;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    Widget button(
      String label,
      String icon,
      VoidCallback onTap, {
      Color? color,
    }) => Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: m.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              PcIcon(icon, size: 16, color: color ?? c.text),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color ?? c.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: l10n.commonSelected(checked.length),
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        decoration: BoxDecoration(
          color: c.text,
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Row(
          spacing: 8,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.commonSelected(checked.length),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.background,
                ),
              ),
            ),
            const Spacer(),
            button(
              l10n.registerCategorize,
              PcIcons.chevD,
              () => actions.categorizeMany(checked, month),
            ),
            button(
              l10n.registerFlag,
              PcIcons.flag,
              () => actions.flagMany(checked),
            ),
            button(
              l10n.registerClear,
              PcIcons.check,
              () => actions.clearMany(checked),
            ),
            button(l10n.commonDelete, PcIcons.trash, () {
              onClear();
              actions.delete(checked);
            }, color: c.bad),
            IconAction(
              icon: PcIcon(PcIcons.x, size: 16, color: c.background),
              label: l10n.registerUnselectAll,
              size: m.controlHeight,
              onTap: onClear,
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.onOpenBank, this.onClear});

  final String text;
  final VoidCallback? onOpenBank;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        spacing: 8,
        children: [
          Text(text, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          if (onOpenBank != null)
            ToolButton(
              label: l10n.commonBankSync,
              icon: PcIcons.sync,
              onTap: onOpenBank,
            ),
          if (onClear != null)
            Tappable(
              onTap: onClear,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                child: Text(
                  l10n.registerClearFilters,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.accentText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The next scheduled transactions of the account, folded at first.
class _Upcoming extends StatelessWidget {
  const _Upcoming({
    required this.scheduled,
    required this.wide,
    required this.open,
    required this.onToggle,
  });

  final List<ScheduledRow> scheduled;
  final bool wide;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    String payee(ScheduledRow s) =>
        s.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(s.payee);
    final first = scheduled.first;
    final chevron = AnimatedRotation(
      turns: open ? 0 : -0.25,
      duration: const Duration(milliseconds: 220),
      curve: peculeCurve,
      child: PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
    );
    final count = Text(
      '${scheduled.length}',
      style: TextStyle(
        fontSize: wide ? 12.5 : 13,
        color: c.textTertiary,
      ).amount,
    );
    final head = Semantics(
      expanded: open,
      child: Tappable(
        onTap: onToggle,
        child: Container(
          constraints: BoxConstraints(minHeight: wide ? m.controlHeight : 48),
          padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 14),
          child: Row(
            spacing: 8,
            children: wide
                ? [
                    chevron,
                    Text(
                      l10n.scheduledUpcoming,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    count,
                    const Spacer(),
                    Flexible(
                      flex: 3,
                      child: Text(
                        l10n.scheduledNextOne(
                          payee(first),
                          dayMonth(parseDay(first.date!)),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ),
                  ]
                : [
                    PcIcon(PcIcons.repeat, size: 16, color: c.textTertiary),
                    Expanded(
                      child: Text(
                        l10n.scheduledUpcoming,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    count,
                    chevron,
                  ],
          ),
        ),
      ),
    );
    Widget row(ScheduledRow s) {
      final every = Text(
        repeatLabel(repeatOf(s.every)),
        style: TextStyle(fontSize: wide ? 12.5 : 12, color: c.textTertiary),
      );
      return Container(
        constraints: BoxConstraints(minHeight: wide ? m.controlHeight : 48),
        padding: EdgeInsets.fromLTRB(wide ? 36 : 14, 6, wide ? 12 : 14, 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: Row(
          spacing: wide ? 12 : 10,
          children: [
            SizedBox(
              width: wide ? 64 : 56,
              child: Text(
                shortDate(s.date!),
                style: TextStyle(
                  fontSize: wide ? 13 : 12.5,
                  color: c.textTertiary,
                ),
              ),
            ),
            Expanded(
              child: wide
                  ? Text(
                      payee(s),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payee(s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        every,
                      ],
                    ),
            ),
            if (wide) every,
            SizedBox(
              width: wide ? 110 : null,
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: wide ? null : 1,
                child: Amount(
                  s.amount,
                  plus: true,
                  style: TextStyle(
                    fontSize: wide ? 13 : 13.5,
                    color: s.amount > 0 ? c.ok : c.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: EdgeInsets.only(bottom: wide ? 6 : 16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(wide ? m.radius : m.radiusLarge),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          Fold(
            open: open,
            child: Column(children: [for (final s in scheduled) row(s)]),
          ),
        ],
      ),
    );
  }
}
