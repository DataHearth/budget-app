import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../core/money.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart';
import '../accounts/register_rows.dart' show RegisterActions;
import '../icons.dart';
import '../labels.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'review_lines.dart';
import 'review_pane.dart';
import 'review_parts.dart';
import 'split_editor.dart';

/// How long a line takes to fade out once approved, merged or rejected.
const _fade = Duration(milliseconds: 200);

/// The bank lines waiting for a review, across every account: approved,
/// filed, split, merged or rejected one at a time or all at once. A phone
/// shows one card per line; a tablet a list, and a desktop a table whose
/// lines can be ticked, beside the line selected.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    required this.wide,
    this.desktop = false,
    this.onBack,
    this.onImport,
    this.onOpenBank,
  });

  final bool wide;
  final bool desktop;

  /// Null where the screen is reached from the navigation itself.
  final VoidCallback? onBack;
  final VoidCallback? onImport;
  final VoidCallback? onOpenBank;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  String? _selected;
  final _checked = <String>{};

  /// The switch « Toujours utiliser cette catégorie », where the user
  /// turned it; otherwise it is on for a category they chose.
  final _rule = <String, bool>{};

  /// Lines on their way out, kept where they were while they fade.
  final _leaving = <String, ({ReviewLine line, int index})>{};
  var _order = <String>[];

  String? _toast;
  final _timers = <Timer>[];
  Timer? _toastTimer;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _toastTimer?.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() => _toast = text);
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _leave(
    List<ReviewLine> lines,
    Future<void> Function(BudgetRepository repo) action,
    String toast,
  ) async {
    if (lines.isEmpty) return;
    final ids = {for (final l in lines) l.t.id};
    setState(() {
      for (final l in lines) {
        _leaving[l.t.id] = (line: l, index: _order.indexOf(l.t.id));
      }
      _checked.removeAll(ids);
    });
    _timers.add(
      Timer(_fade + const Duration(milliseconds: 20), () {
        if (!mounted) return;
        setState(() => _leaving.removeWhere((id, _) => ids.contains(id)));
      }),
    );
    await action(await ref.read(repositoryProvider.future));
    _say(toast);
  }

  bool _ruleOn(ReviewLine l) =>
      _rule[l.t.id] ?? l.reason == ReviewReason.chosen;

  bool _recordsRule(ReviewLine l) =>
      _ruleOn(l) && l.t.categoryId != null && !l.split && l.t.payee.isNotEmpty;

  void _approve(ReviewLine l) {
    final rule = _recordsRule(l);
    _leave(
      [l],
      (repo) => rule ? repo.approveWithRule(l.t) : repo.approve([l.t]),
      l10n.reviewApprovedToast(l.payee) + (rule ? l10n.reviewRuleSaved : ''),
    );
  }

  void _approveMany(List<ReviewLine> lines) {
    final ready = lines.where((l) => l.ready).toList();
    _leave(
      ready,
      (repo) => repo.approve([for (final l in ready) l.t]),
      l10n.reviewApprovedMany(ready.length),
    );
  }

  void _rejectMany(List<ReviewLine> lines) => _leave(
    lines,
    (repo) => repo.reject([for (final l in lines) l.t]),
    l10n.reviewRejectedMany(lines.length),
  );

  String _facts(ReviewLine l) =>
      [l.payee, formatCents(l.t.amount, plus: true), lineMeta(l)].join(' · ');

  ReviewHandlers _handlers(BudgetData data, RegisterActions actions) {
    void split(ReviewLine l) => showSplitEditor(
      context,
      t: l.t,
      data: data,
      facts: _facts(l),
      onDone: _say,
    );
    return ReviewHandlers(
      primary: (l) => l.duplicate
          ? _leave(
              [l],
              (repo) => repo.mergeDuplicate(l.t, l.entered!),
              l10n.reviewMergedToast,
            )
          : l.ready
          ? _approve(l)
          : _choose(l, actions, split),
      second: (l) => l.duplicate
          ? _leave([l], (repo) => repo.approve([l.t]), l10n.reviewKeptToast)
          : showTransactionForm(context, ref, transaction: l.t),
      reject: (l) => _leave(
        [l],
        (repo) => repo.reject([l.t]),
        l10n.reviewRejectedToast(l.payee),
      ),
      choose: (l) => l.split ? split(l) : _choose(l, actions, split),
      split: split,
      unsplit: (l) async {
        final first = l.t.splitShares.first.categoryId;
        final repo = await ref.read(repositoryProvider.future);
        await repo.categorize(
          l.t,
          category: data.categories.where((c) => c.id == first).firstOrNull,
        );
        _say(l10n.reviewUnsplitToast);
      },
      pick: (l, category) async {
        final repo = await ref.read(repositoryProvider.future);
        await repo.categorize(
          l.t,
          category: category,
          inflow: category == null,
        );
      },
      ruleOn: _ruleOn,
      toggleRule: (l) => setState(() => _rule[l.t.id] = !_ruleOn(l)),
    );
  }

  void _choose(
    ReviewLine l,
    RegisterActions actions,
    ValueChanged<ReviewLine> split,
  ) {
    actions.categorize(
      l.t,
      leading: l.splittable
          ? (panel) => SplitChoice(
              onTap: () {
                Navigator.of(panel).pop();
                split(l);
              },
            )
          : null,
      footer: l.t.payee.isEmpty
          ? null
          : (panel) => StatefulBuilder(
              builder: (panel, rebuild) => Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: panel.colors.line)),
                ),
                child: RuleToggle(
                  text: l10n.reviewRuleChooser(l.payee),
                  on: _ruleOn(l),
                  fontSize: 13.5,
                  minHeight: 60,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  onTap: () {
                    final on = !_ruleOn(l);
                    rebuild(() {});
                    setState(() => _rule[l.t.id] = on);
                  },
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox.shrink();
    final wide = widget.wide;
    final desktop = wide && widget.desktop;
    final lines = reviewLines(data);
    final live = {for (final l in lines) l.t.id};
    final shown = [...lines];
    final ghosts = _leaving.entries.where((e) => !live.contains(e.key)).toList()
      ..sort((a, b) => a.value.index.compareTo(b.value.index));
    for (final g in ghosts) {
      final at = g.value.index < 0 ? shown.length : g.value.index;
      shown.insert(at.clamp(0, shown.length), g.value.line);
    }
    _order = [for (final l in shown) l.t.id];
    _checked.retainAll(live);
    final waiting = [
      for (final l in lines)
        if (!_leaving.containsKey(l.t.id)) l,
    ];
    final ready = waiting.where((l) => l.ready).toList();
    final actions = RegisterActions(context, ref, data);
    final handlers = _handlers(data, actions);

    final connections = data.bankConnections.where((b) => !b.deleted).toList();
    final times = ref.watch(bankDeviceProvider).value?.times ?? const {};
    BankConnectionRow? lastBank;
    DateTime? last;
    for (final b in connections) {
      final at = times[b.id]?.success;
      if (at != null && (last == null || at.isAfter(last))) {
        last = at;
        lastBank = b;
      }
    }
    final now = ref.read(clockProvider)();
    final ago = last == null ? null : BankLabels.ago(last, now);
    final syncText = ago == null ? null : l10n.reviewLastSync(ago);
    final count = l10n.commonWaiting(waiting.length);
    final empty = waiting.isEmpty && ghosts.isEmpty;

    Widget faded(String id, Widget child) => AnimatedOpacity(
      key: ValueKey('fade-$id'),
      opacity: _leaving.containsKey(id) ? 0 : 1,
      duration: _fade,
      child: child,
    );

    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: l10n.commonUndo(undoable),
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );
    final approveReady = ready.isEmpty
        ? null
        : ToolButton(
            label: l10n.reviewApproveReady(ready.length),
            icon: PcIcons.check,
            kind: ToolKind.primary,
            height: wide ? null : 44,
            fontSize: wide ? 13.5 : 14.5,
            onTap: () => _approveMany(ready),
          );

    final emptyState = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.okBackground,
            shape: BoxShape.circle,
          ),
          child: PcIcon(PcIcons.check, size: 24, color: c.ok),
        ),
        Semantics(
          header: true,
          child: Text(
            l10n.reviewAllDone,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 320 : 280),
          child: Text(
            ReviewLabels.emptyText(ago, lastBank?.bank),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
        ),
        if (widget.onOpenBank != null)
          ToolButton(
            label: l10n.commonBankSync,
            icon: PcIcons.sync,
            height: wide ? null : 44,
            padding: wide ? 16 : 18,
            fontSize: wide ? 13.5 : 14.5,
            onTap: widget.onOpenBank,
          ),
      ],
    );

    final back = widget.onBack == null
        ? null
        : IconAction(
            icon: PcIcon(m.ios ? PcIcons.chevL : PcIcons.back, size: 24),
            label: l10n.commonBack,
            onTap: widget.onBack,
          );

    final Widget body;
    if (!wide) {
      body = SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: m.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: EdgeInsets.only(left: back == null ? 16 : 4, right: 4),
              child: Row(
                spacing: 4,
                children: [
                  ?back,
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.commonToReview,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  ?undo,
                  if (widget.onImport != null)
                    IconAction(
                      icon: PcIcon(
                        PcIcons.upload,
                        size: 24,
                        color: c.textSecondary,
                      ),
                      label: l10n.reviewImportBank,
                      onTap: widget.onImport,
                    ),
                ],
              ),
            ),
            Expanded(
              child: empty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 72, 16, 24),
                      child: Center(child: emptyState),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 10,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  count,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (syncText != null)
                                  Text(
                                    syncText,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: c.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                            ?approveReady,
                          ],
                        ),
                        for (final l in shown)
                          Padding(
                            key: ValueKey(l.t.id),
                            padding: const EdgeInsets.only(top: 14),
                            child: faded(
                              l.t.id,
                              ReviewCard(
                                line: l,
                                data: data,
                                handlers: handlers,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      );
    } else {
      final selected =
          waiting.where((l) => l.t.id == _selected).firstOrNull ??
          waiting.firstOrNull;
      final checked = [
        for (final l in waiting)
          if (_checked.contains(l.t.id)) l,
      ];
      void select(String id) => setState(() => _selected = id);
      final list = desktop
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Text(
                          checked.isEmpty
                              ? l10n.reviewCheckHint
                              : l10n.commonSelected(checked.length),
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      if (checked.isNotEmpty) ...[
                        ToolButton(
                          label: l10n.reviewApproveChecked,
                          kind: ToolKind.primary,
                          padding: 12,
                          fontSize: 13,
                          onTap: () => _approveMany(checked),
                        ),
                        ToolButton(
                          label: l10n.reviewRejectChecked,
                          kind: ToolKind.danger,
                          padding: 12,
                          fontSize: 13,
                          onTap: () => _rejectMany(checked),
                        ),
                      ],
                    ],
                  ),
                ),
                ReviewTable(
                  lines: shown,
                  selected: selected?.t.id,
                  checked: _checked,
                  handlers: handlers,
                  onSelect: select,
                  onCheck: (id, on) => setState(
                    () => on ? _checked.add(id) : _checked.remove(id),
                  ),
                  onCheckAll: (on) => setState(() {
                    _checked.clear();
                    if (on) _checked.addAll(waiting.map((l) => l.t.id));
                  }),
                  faded: faded,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(m.radiusLarge),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, l) in shown.indexed)
                        faded(
                          l.t.id,
                          ReviewListRow(
                            key: ValueKey(l.t.id),
                            line: l,
                            first: i == 0,
                            selected: l.t.id == selected?.t.id,
                            onSelect: () => select(l.t.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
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
            child: Row(
              spacing: 16,
              children: [
                ?back,
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.commonToReview,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        [count, ?syncText].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  spacing: 8,
                  children: [
                    ?undo,
                    if (widget.onImport != null)
                      ToolButton(
                        label: l10n.commonImportFile,
                        icon: PcIcons.upload,
                        padding: 12,
                        onTap: widget.onImport,
                      ),
                    ?approveReady,
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: empty
                ? Center(child: emptyState)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: list),
                      if (selected != null)
                        ReviewPane(
                          key: ValueKey('pane-${selected.t.id}'),
                          line: selected,
                          data: data,
                          handlers: handlers,
                          width: desktop ? 320 : 400,
                        ),
                    ],
                  ),
          ),
        ],
      );
    }

    // The shell holds every back while this screen shows, and passes it on.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      child: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: IgnorePointer(
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _toast == null
                      ? const SizedBox.shrink()
                      : ToastPill(_toast!, key: ValueKey(_toast)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
