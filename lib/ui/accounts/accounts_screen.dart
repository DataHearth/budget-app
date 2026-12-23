import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../budget/stored_names.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'account_widgets.dart';
import 'add_account.dart';
import 'register_screen.dart';

export 'account_widgets.dart' show accountFamilies, accountType;

/// The accounts, by family, with what the budget is worth. On a tablet the
/// one selected is previewed beside the list; on a desktop each family is a
/// table, with the preview on the side.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({
    super.key,
    required this.wide,
    this.desktop = false,
    required this.onOpen,
    required this.onReconcile,
    required this.onShowAcross,
    required this.onImport,
    required this.onOpenScheduled,
    this.onConnectBank,
  });

  final bool wide;
  final bool desktop;
  final ValueChanged<String> onOpen;

  /// Opens the transactions of an account on its reconciliation.
  final ValueChanged<String> onReconcile;
  final VoidCallback onOpenScheduled;

  /// Offered when an account is added: its transactions then come by
  /// themselves.
  final VoidCallback? onConnectBank;

  /// Opens the transactions of all accounts, narrowed to a filter.
  final ValueChanged<RegisterFilter> onShowAcross;

  /// Imports a bank file, into the account given if any.
  final ValueChanged<String?> onImport;

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  String? _selected;
  var _closedOpen = false;

  Future<void> _pin(AccountRow account) async =>
      (await ref.read(repositoryProvider.future))
          .setPinned(account, !account.pinned);

  Future<void> _reopen(AccountRow account) async =>
      (await ref.read(repositoryProvider.future)).reopenAccount(account);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final times = ref.watch(bankDeviceProvider).value?.times ?? const {};
    final now = ref.read(clockProvider)();
    final facts = accountFacts(
      data,
      lastSyncs: {for (final e in times.entries) e.key: e.value.success},
    );
    final families = [
      for (final (kind, label) in accountFamilies)
        if (familyOf(facts.values, kind) case final list when list.isNotEmpty)
          (label, list),
    ];
    final open = [for (final (_, list) in families) ...list];
    final closed = [
      for (final f in facts.values)
        if (f.closed) f,
    ];
    final assets = open.fold(
      0,
      (sum, f) => sum + (f.balance > 0 ? f.balance : 0),
    );
    final debts = open.fold(
      0,
      (sum, f) => sum + (f.balance < 0 ? -f.balance : 0),
    );
    void add() => showAddAccount(context, onConnectBank: widget.onConnectBank);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: l10n.commonUndo(undoable),
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );

    if (!widget.wide) {
      return _phone(
        context,
        data: data,
        families: families,
        closed: closed,
        assets: assets,
        debts: debts,
        now: now,
        undo: undo,
        add: add,
      );
    }

    final chosen = facts[_selected];
    final selected = chosen != null && !chosen.closed
        ? chosen
        : open.firstOrNull;
    final header = Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final labelled = box.maxWidth >= _labelledHeader;
          final allFigures = box.maxWidth >= _allFiguresHeader;
          return Row(
            spacing: 16,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.commonAccounts,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(width: 1, height: 36, color: c.line),
              // Shrinks rather than push the buttons out, for amounts
              // longer than the widths above were measured with.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      spacing: 16,
                      children: [
                        _Figure(
                          l10n.commonNetWorth,
                          assets - debts,
                          size: 16,
                          bold: true,
                        ),
                        if (allFigures) ...[
                          _Figure(
                            l10n.commonAssets,
                            assets,
                            color: c.textSecondary,
                          ),
                          _Figure(l10n.commonDebts, debts, color: c.bad),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              ?undo,
              ToolButton(
                label: l10n.commonImportFile,
                icon: PcIcons.upload,
                iconOnly: !labelled,
                onTap: () => widget.onImport(selected?.account.id),
              ),
              ToolButton(
                label: l10n.commonAddAccount,
                icon: PcIcons.plus,
                kind: ToolKind.primary,
                iconOnly: !labelled,
                onTap: add,
              ),
            ],
          );
        },
      ),
    );
    if (open.isEmpty && closed.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const Padding(padding: EdgeInsets.all(20), child: _Empty()),
        ],
      );
    }

    final preview = selected == null
        ? null
        : _Preview(
            key: ValueKey(selected.account.id),
            facts: selected,
            data: data,
            now: now,
            tablet: !widget.desktop,
            onOpen: () => widget.onOpen(selected.account.id),
            onReconcile: () => widget.onReconcile(selected.account.id),
            onImport: () => widget.onImport(selected.account.id),
            onAdd: () => showTransactionForm(
              context,
              ref,
              accountId: selected.account.id,
            ),
          );
    void select(String id) => setState(() => _selected = id);

    final Widget body;
    if (widget.desktop) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tables(
              families: families,
              closed: closed,
              selected: selected?.account.id,
              now: now,
              closedOpen: _closedOpen,
              onToggleClosed: () => setState(() => _closedOpen = !_closedOpen),
              onSelect: select,
              onOpen: widget.onOpen,
              onPin: _pin,
              onReopen: _reopen,
            ),
          ),
          if (preview != null)
            Semantics(
              label: l10n.accountsSelected,
              container: true,
              child: Container(
                width: 272,
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(left: BorderSide(color: c.line)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: preview,
                ),
              ),
            ),
        ],
      );
    } else {
      body = LayoutBuilder(
        builder: (context, box) {
          // Without room for the preview, an account opens instead.
          final side = box.maxWidth >= _paneWidth + _previewWidth;
          final list = Container(
            width: side ? _paneWidth : null,
            decoration: BoxDecoration(
              color: c.surface,
              border: side ? Border(right: BorderSide(color: c.line)) : null,
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (label, list) in families) ...[
                  _FamilyHead(label, list, padding: 8),
                  const SizedBox(height: 4),
                  for (final f in list)
                    _PaneRow(
                      facts: f,
                      now: now,
                      selected: side && f.account.id == selected?.account.id,
                      onTap: side
                          ? () => select(f.account.id)
                          : () => widget.onOpen(f.account.id),
                    ),
                  const SizedBox(height: 16),
                ],
                if (closed.isNotEmpty)
                  _ClosedFold(
                    closed: closed,
                    open: _closedOpen,
                    padding: 8,
                    onToggle: () => setState(() => _closedOpen = !_closedOpen),
                    onReopen: _reopen,
                    flat: true,
                  ),
              ],
            ),
          );
          if (!side) return list;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              list,
              Expanded(
                child: preview == null
                    ? const SizedBox()
                    : Semantics(
                        label: l10n.accountsSelected,
                        container: true,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: preview,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: body),
      ],
    );
  }

  Widget _phone(
    BuildContext context, {
    required BudgetData data,
    required List<(String, List<AccountFacts>)> families,
    required List<AccountFacts> closed,
    required int assets,
    required int debts,
    required DateTime now,
    required Widget? undo,
    required VoidCallback add,
  }) {
    final c = context.colors;
    final toReview = awaitingReview(data).length;
    final next = upcoming(data).firstOrNull;
    final card = BoxDecoration(
      color: c.surface,
      border: Border.all(color: c.line),
      borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
    );
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: context.metrics.barHeight,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.commonAccounts,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
                ?undo,
                IconAction(
                  icon: const PcIcon(PcIcons.plus, size: 24),
                  label: l10n.commonAddAccount,
                  onTap: add,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: card,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: _Figure(
                          l10n.commonNetWorth,
                          assets - debts,
                          size: 26,
                          bold: true,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 3,
                        children: [
                          _Inline(l10n.commonAssets, assets, c.text),
                          _Inline(l10n.commonDebts, debts, c.bad),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: card,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _Shortcut(
                        icon: PcIcons.inbox,
                        label: l10n.commonToReview,
                        sub: l10n.accountsReviewSub(toReview),
                        badge: toReview,
                        onTap: () =>
                            widget.onShowAcross(RegisterFilter.toReview),
                      ),
                      _Shortcut(
                        icon: PcIcons.repeat,
                        label: l10n.commonScheduled,
                        sub: next == null
                            ? l10n.scheduledNone
                            : l10n.scheduledNextOne(
                                next.payee.isEmpty
                                    ? l10n.commonNoPayee
                                    : payeeLabel(next.payee),
                                dayMonth(parseDay(next.date!)),
                              ),
                        onTap: widget.onOpenScheduled,
                      ),
                      _Shortcut(
                        icon: PcIcons.upload,
                        label: l10n.commonImportFile,
                        sub: l10n.accountsImportSub,
                        last: true,
                        onTap: () => widget.onImport(null),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (families.isEmpty && closed.isEmpty) ...[
                  const _Empty(),
                  const SizedBox(height: 16),
                ],
                for (final (label, list) in families) ...[
                  _FamilyHead(label, list, padding: 4),
                  const SizedBox(height: 6),
                  Container(
                    decoration: card,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final (i, f) in list.indexed)
                          _PhoneRow(
                            facts: f,
                            now: now,
                            first: i == 0,
                            onOpen: () => widget.onOpen(f.account.id),
                            onPin: () => _pin(f.account),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (closed.isNotEmpty) ...[
                  _ClosedFold(
                    closed: closed,
                    open: _closedOpen,
                    padding: 4,
                    onToggle: () => setState(() => _closedOpen = !_closedOpen),
                    onReopen: _reopen,
                    flat: false,
                  ),
                  const SizedBox(height: 16),
                ],
                ToolButton(
                  label: l10n.commonAddAccount,
                  icon: PcIcons.plus,
                  height: 48,
                  onTap: add,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The width inside the wide header from which its buttons have room for
/// their labels, undo shown, and from which it shows the assets and the
/// debts beside the net worth.
const _labelledHeader = 840.0;
const _allFiguresHeader = 580.0;

/// The list of accounts of a tablet, and the least the preview beside it
/// needs, its padding included.
const _paneWidth = 360.0;
const _previewWidth = 300.0;

class _Figure extends StatelessWidget {
  const _Figure(
    this.label,
    this.cents, {
    this.size = 14,
    this.bold = false,
    this.color,
  });

  final String label;
  final int cents;
  final double size;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          CapsLabel(label),
          Amount(
            cents,
            style: TextStyle(
              fontSize: size,
              height: 1.1,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _Inline extends StatelessWidget {
  const _Inline(this.label, this.cents, this.color);

  final String label;
  final int cents;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12.5,
      color: context.colors.textSecondary,
    );
    return MergeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Text(label, style: style),
          Amount(cents, style: style.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Deletes [account] once the user confirmed it; tells whether it was.
Future<bool> deleteAccount(
  BuildContext context,
  WidgetRef ref,
  AccountRow account,
) async {
  final confirmed = await confirmPanel(
    context,
    title: l10n.accountsDeleteTitle(account.name),
    text: l10n.accountsDeleteText,
  );
  if (!confirmed) return false;
  await (await ref.read(repositoryProvider.future)).deleteAccount(account);
  return true;
}

/// One entry of the shortcuts card of the phone.
class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
    this.badge = 0,
    this.last = false,
  });

  final String icon;
  final String label;
  final String sub;
  final VoidCallback onTap;
  final int badge;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 0,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(context.metrics.radius),
              ),
              child: PcIcon(icon, color: c.textSecondary),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.textTertiary),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              ExcludeSemantics(
                child: Container(
                  height: 22,
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: c.warnBackground,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      '$badge',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: c.warn,
                      ),
                    ),
                  ),
                ),
              ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// The name of a family of accounts and what they hold together.
class _FamilyHead extends StatelessWidget {
  const _FamilyHead(this.label, this.accounts, {required this.padding});

  final String label;
  final List<AccountFacts> accounts;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Row(
        children: [
          Expanded(child: CapsLabel(label, color: c.textSecondary)),
          Amount(
            accounts.fold(0, (sum, f) => sum + f.balance),
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The name of an account, and below it how it is kept up to date.
class _NameLines extends StatelessWidget {
  const _NameLines({required this.facts, required this.now});

  final AccountFacts facts;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          facts.account.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        Row(
          spacing: 6,
          children: [
            SyncDot(linked: facts.linked),
            Flexible(
              child: Text(
                facts.line(now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.textTertiary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PhoneRow extends ConsumerWidget {
  const _PhoneRow({
    required this.facts,
    required this.now,
    required this.first,
    required this.onOpen,
    required this.onPin,
  });

  final AccountFacts facts;
  final DateTime now;
  final bool first;
  final VoidCallback onOpen;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final account = facts.account;
    final asked = ref.watch(accountAttentionProvider)[account.id];
    return Container(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Tappable(
              onTap: onOpen,
              radius: 0,
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: _NameLines(facts: facts, now: now),
                    ),
                    if (asked != null)
                      CountBadge(
                        asked.toReview + asked.uncategorized,
                        soft: true,
                        semanticLabel: attentionLabel(asked),
                      ),
                    Amount(
                      facts.balance,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: facts.balance < 0 ? c.bad : c.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PinButton(account: account, onTap: onPin, height: 64),
        ],
      ),
    );
  }
}

/// An account of the list beside the preview: selecting it shows it there.
class _PaneRow extends StatelessWidget {
  const _PaneRow({
    required this.facts,
    required this.now,
    required this.selected,
    required this.onTap,
  });

  final AccountFacts facts;
  final DateTime now;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: _NameLines(facts: facts, now: now),
            ),
            Amount(
              facts.balance,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: facts.balance < 0 ? c.bad : c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The closed accounts, folded at first, each with a way to reopen it.
class _ClosedFold extends StatelessWidget {
  const _ClosedFold({
    required this.closed,
    required this.open,
    required this.padding,
    required this.onToggle,
    required this.onReopen,
    required this.flat,
  });

  final List<AccountFacts> closed;
  final bool open;
  final double padding;
  final VoidCallback onToggle;
  final ValueChanged<AccountRow> onReopen;

  /// On the background of the list pane rather than in a card.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Semantics(
          expanded: open,
          child: Tappable(
            onTap: onToggle,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: EdgeInsets.symmetric(horizontal: padding),
              child: Row(
                spacing: 6,
                children: [
                  AnimatedRotation(
                    turns: open ? 0 : -0.25,
                    duration: const Duration(milliseconds: 220),
                    curve: peculeCurve,
                    child: PcIcon(
                      PcIcons.chevD,
                      size: 16,
                      color: c.textTertiary,
                    ),
                  ),
                  Expanded(
                    child: CapsLabel(
                      l10n.accountsClosedFold,
                      color: c.textSecondary,
                    ),
                  ),
                  Text(
                    '${closed.length}',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.textTertiary,
                    ).amount,
                  ),
                ],
              ),
            ),
          ),
        ),
        Fold(
          open: open,
          child: Column(
            spacing: 6,
            children: [
              for (final f in closed)
                Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: EdgeInsets.symmetric(
                    horizontal: flat ? 12 : 14,
                    vertical: flat ? 8 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: flat ? c.background : c.surface,
                    border: flat ? null : Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(
                      flat ? m.radius : m.radiusLarge,
                    ),
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Text(
                              f.account.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: c.textSecondary,
                              ),
                            ),
                            Text(
                              l10n.accountsClosedLine(
                                accountType(f.account),
                                monthYear(Month.parse(f.account.closedOn!)),
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Reopen(account: f.account, onReopen: onReopen),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Reopen extends StatelessWidget {
  const _Reopen({required this.account, required this.onReopen});

  final AccountRow account;
  final ValueChanged<AccountRow> onReopen;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: () => onReopen(account),
      semanticLabel: '${l10n.accountsReopen} ${account.name}',
      child: Container(
        constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        child: ExcludeSemantics(
          child: Text(
            l10n.accountsReopen,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: context.colors.accentText,
            ),
          ),
        ),
      ),
    );
  }
}

/// The share of the width each column of the desktop tables takes.
const _columns = [40, 29, 31, 30, 24, 30, 16];

/// One table per family of accounts, their figures in the head, and the
/// closed accounts after them.
class _Tables extends StatelessWidget {
  const _Tables({
    required this.families,
    required this.closed,
    required this.selected,
    required this.now,
    required this.closedOpen,
    required this.onToggleClosed,
    required this.onSelect,
    required this.onOpen,
    required this.onPin,
    required this.onReopen,
  });

  final List<(String, List<AccountFacts>)> families;
  final List<AccountFacts> closed;
  final String? selected;
  final DateTime now;
  final bool closedOpen;
  final VoidCallback onToggleClosed;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onOpen;
  final ValueChanged<AccountRow> onPin;
  final ValueChanged<AccountRow> onReopen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final secondary = TextStyle(fontSize: 12.5, color: c.textSecondary);
    Widget line(
      List<Widget> cells, {
      double? height,
      Color? color,
      double left = 12,
    }) => Container(
      height: height ?? m.rowHeight,
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(
              flex: _columns[i],
              child: Padding(
                padding: EdgeInsets.only(
                  left: switch (i) {
                    0 => left,
                    _ when i == cells.length - 1 => 0,
                    _ => 12,
                  },
                  right: switch (i) {
                    0 => 4,
                    _ when i == cells.length - 1 => 8,
                    _ => 12,
                  },
                ),
                child: Align(
                  alignment: i < 3
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  // An amount is never cut: it shrinks to its column.
                  child: i >= 3 && i < 6
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: cell,
                        )
                      : cell,
                ),
              ),
            ),
        ],
      ),
    );
    Widget head(String text) =>
        FittedBox(fit: BoxFit.scaleDown, child: CapsLabel(text));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        line(height: 38, [
          head(l10n.commonAccount),
          head(l10n.commonType),
          head(l10n.accountsColumnSync),
          head(l10n.registerCleared),
          head(l10n.commonUncleared),
          head(l10n.commonBalance),
          head(l10n.accountsColumnReconciled),
        ]),
        for (final (label, list) in families) ...[
          const SizedBox(height: 14),
          line(height: 38, [
            CapsLabel(label, color: c.textSecondary),
            const SizedBox(),
            const SizedBox(),
            for (final sum in [
              list.fold(0, (s, f) => s + f.cleared),
              list.fold(0, (s, f) => s + f.uncleared),
              list.fold(0, (s, f) => s + f.balance),
            ])
              Amount(sum, style: secondary),
            const SizedBox(),
          ]),
          for (final f in list)
            Semantics(
              selected: f.account.id == selected,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => onSelect(f.account.id),
                  onDoubleTap: () => onOpen(f.account.id),
                  hoverColor: c.surfaceMuted.withValues(alpha: 0.6),
                  child: line(
                    left: 4,
                    color: f.account.id == selected ? c.accentSoft : null,
                    [
                      Row(
                        spacing: 4,
                        children: [
                          PinButton(
                            account: f.account,
                            onTap: () => onPin(f.account),
                            width: 28,
                            height: 28,
                            size: 16,
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 1,
                              children: [
                                Text(
                                  f.account.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  f.bank ?? l10n.accountsNoBank,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        accountType(f.account),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                      Row(
                        spacing: 6,
                        children: [
                          SyncDot(linked: f.linked),
                          Flexible(
                            child: Text(
                              f.syncShort(now),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Amount(f.cleared, style: secondary),
                      Amount(f.uncleared, style: secondary),
                      Amount(
                        f.balance,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: f.balance < 0 ? c.bad : c.text,
                        ),
                      ),
                      Text(
                        AccountLabels.reconciledDay(
                          f.account.reconciledOn,
                          now,
                        ),
                        maxLines: 1,
                        style: TextStyle(fontSize: 12, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        if (closed.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                Text(
                  l10n.accountsHiddenClosed(closed.length),
                  style: TextStyle(fontSize: 12, color: c.textTertiary),
                ),
                Tappable(
                  onTap: onToggleClosed,
                  child: Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    child: Text(
                      closedOpen ? l10n.accountsHide : l10n.commonShow,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Fold(
            open: closedOpen,
            child: Column(
              spacing: 6,
              children: [
                for (final f in closed)
                  Container(
                    constraints: BoxConstraints(minHeight: m.rowHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Text(
                          f.account.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: c.textSecondary,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            [
                              ?f.bank,
                              l10n.accountsClosedLine(
                                accountType(f.account),
                                monthYear(Month.parse(f.account.closedOn!)),
                              ),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textTertiary,
                            ),
                          ),
                        ),
                        Amount(
                          f.balance,
                          style: TextStyle(fontSize: 13, color: c.textTertiary),
                        ),
                        _Reopen(account: f.account, onReopen: onReopen),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The account selected in a wide layout: its figures, what can be done
/// with it, and its latest transactions.
class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    required this.facts,
    required this.data,
    required this.now,
    required this.tablet,
    required this.onOpen,
    required this.onReconcile,
    required this.onImport,
    required this.onAdd,
  });

  final AccountFacts facts;
  final BudgetData data;
  final DateTime now;
  final bool tablet;
  final VoidCallback onOpen;
  final VoidCallback onReconcile;
  final VoidCallback onImport;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final account = facts.account;
    final tracked = account.kind == 'tracking';
    final recent = [
      for (final t in data.transactions)
        if (!t.deleted && t.accountId == account.id) t,
    ]..sort(newestFirst);
    final linked = facts.linked;
    // The dates line up in a column that grows with the text.
    final dateWidth = MediaQuery.textScalerOf(context).scale(52);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      account.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Text(
                    [
                      ?facts.bank,
                      accountType(account),
                      ?facts.iban,
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: linked ? c.okBackground : c.surfaceMuted,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                linked ? l10n.accountsSynced : l10n.accountsManual,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: linked ? c.ok : c.textSecondary,
                ),
              ),
            ),
          ],
        ),
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              CapsLabel(l10n.commonCurrentBalance),
              Amount(
                facts.balance,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: facts.balance < 0 ? c.bad : c.text,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FactRow(l10n.accountsCleared, '', amount: facts.cleared),
            FactRow(l10n.commonUncleared, '', amount: facts.uncleared),
            FactRow(
              l10n.accountsLastSync,
              linked ? facts.syncShort(now) : l10n.commonManualAccount,
            ),
            FactRow(
              l10n.accountsLastReconcile,
              AccountLabels.reconciledDay(account.reconciledOn, now),
            ),
            FactRow(
              l10n.accountsInBudget,
              tracked ? l10n.accountsTrackedOnly : l10n.accountsCounted,
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            ToolButton(
              label: l10n.accountsOpen,
              icon: PcIcons.chevR,
              trailing: true,
              kind: ToolKind.primary,
              height: m.controlHeight + 6,
              onTap: onOpen,
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: ToolButton(
                    label: l10n.commonReconcile,
                    icon: PcIcons.lock,
                    padding: 8,
                    onTap: onReconcile,
                  ),
                ),
                // A file goes into an account of the budget.
                if (!tracked)
                  Expanded(
                    child: ToolButton(
                      label: l10n.commonImport,
                      icon: PcIcons.upload,
                      padding: 8,
                      onTap: onImport,
                    ),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            CapsLabel(l10n.accountsRecent),
            for (final t in recent.take(6))
              MergeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      SizedBox(
                        width: dateWidth,
                        child: Text(
                          t.date == null ? '' : shortDate(t.date!),
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(fontSize: 13, color: c.textTertiary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          t.payee.isEmpty
                              ? l10n.commonNoPayee
                              : payeeLabel(t.payee),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Amount(
                        t.amount,
                        plus: true,
                        style: TextStyle(
                          fontSize: 13,
                          color: t.amount > 0 ? c.ok : c.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.commonNoTransactions,
                        style: TextStyle(fontSize: 13, color: c.textTertiary),
                      ),
                    ),
                    Tappable(
                      onTap: onAdd,
                      child: Container(
                        constraints: BoxConstraints(minHeight: m.controlHeight),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        child: Text(
                          l10n.accountsAddOne,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: c.accentText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            l10n.accountsEmptyTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          Text(
            l10n.accountsEmptyText,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
