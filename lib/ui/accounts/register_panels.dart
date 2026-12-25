import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/account_types.dart';
import '../../budget/split.dart';
import '../../core/money.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/split_view.dart';
import '../widgets.dart';
import 'account_widgets.dart';
import '../bank/bank_link.dart';
import 'accounts_screen.dart' show deleteAccount;
import 'loan_fields.dart';
import 'register_rows.dart';

/// What can be done with one transaction, in a sheet over the phone's list.
Future<void> showLineMenu(
  BuildContext context,
  RegisterLine line,
  RegisterActions actions,
) {
  return showPanel(context, (sheet) {
    final c = sheet.colors;
    final t = line.t;
    Widget item(
      String icon,
      String label,
      VoidCallback onTap, {
      Color? color,
    }) => Tappable(
      onTap: () {
        Navigator.of(sheet).pop();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          spacing: 14,
          children: [
            PcIcon(icon, color: color ?? c.text),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: color ?? c.text,
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: l10n.registerActions(line.payee),
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          line.payee,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          [
                            if (t.date != null) shortDate(t.date!),
                            if (line.category.isNotEmpty) line.category,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Amount(
                    t.amount,
                    plus: true,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: t.amount > 0 ? c.ok : c.text,
                    ),
                  ),
                ],
              ),
            ),
            item(PcIcons.edit, l10n.commonEdit, () => actions.open(t)),
            item(
              PcIcons.plus,
              l10n.registerDuplicate,
              () => actions.duplicate(t),
            ),
            item(
              PcIcons.flag,
              t.flag == null ? l10n.registerAddFlag : l10n.registerRemoveFlag,
              () => actions.toggleFlag(t),
            ),
            if (!t.reconciled)
              item(
                PcIcons.check,
                t.cleared ? l10n.registerUnclear : l10n.registerClear,
                () => actions.toggle(t),
              ),
            item(
              PcIcons.trash,
              l10n.commonDelete,
              () => actions.delete([t]),
              color: c.bad,
            ),
          ],
        ),
      ),
    );
  });
}

/// Everything about the transaction selected in the tablet's table, and
/// what can be done with it.
class LineDetail extends StatelessWidget {
  const LineDetail({
    super.key,
    required this.line,
    required this.accountName,
    required this.actions,
    required this.onClose,
  });

  final RegisterLine line;
  final String? accountName;
  final RegisterActions actions;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    final state = t.pending
        ? l10n.commonToReview
        : t.reconciled
        ? l10n.registerIsReconciled
        : t.cleared
        ? l10n.commonCleared
        : l10n.registerIsUncleared;
    return Semantics(
      label: l10n.registerDetail,
      container: true,
      child: Container(
        width: 320,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(left: BorderSide(color: c.line)),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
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
                          line.payee,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        [
                          if (t.date != null) shortDate(t.date!),
                          ?accountName,
                        ].join(' · '),
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                // Its own node: a list item would otherwise fold the button
                // into the heading beside it.
                Semantics(
                  container: true,
                  child: Transform.translate(
                    offset: const Offset(10, -8),
                    child: IconAction(
                      icon: const PcIcon(PcIcons.x),
                      label: l10n.registerCloseDetail,
                      onTap: onClose,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Amount(
              t.amount,
              plus: true,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: t.amount > 0 ? c.ok : c.text,
              ),
            ),
            const SizedBox(height: 18),
            FactRow(
              l10n.commonCategory,
              line.category.isEmpty ? '—' : line.category,
              fontSize: 13.5,
              color: line.unfiled ? c.warn : null,
            ),
            FactRow(
              l10n.commonNote,
              t.memo.isEmpty ? l10n.registerNone : t.memo,
              fontSize: 13.5,
              color: t.memo.isEmpty ? c.textTertiary : null,
            ),
            FactRow(
              l10n.commonStatus,
              state,
              fontSize: 13.5,
              color: t.pending ? c.warn : null,
            ),
            FactRow(
              l10n.registerOrigin,
              t.bankLabel.isEmpty ? l10n.registerByHand : l10n.registerFromBank,
              fontSize: 13.5,
            ),
            if (t.isSplit) ...[
              const SizedBox(height: 18),
              SplitDetail(t: t, data: actions.data),
            ],
            if (t.bankLabel.isNotEmpty) ...[
              const SizedBox(height: 18),
              CapsLabel(l10n.commonBankLabel),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: BorderRadius.circular(context.metrics.radius),
                ),
                child: Text(
                  t.bankLabel,
                  style: TextStyle(
                    fontFamily: peculeMonoFontFamily,
                    fontSize: 12,
                    height: 1.4,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
            if (line.asks) ...[
              const SizedBox(height: 10),
              ReviewActions(line: line, actions: actions),
            ],
            const SizedBox(height: 18),
            ToolButton(
              label: l10n.commonEdit,
              icon: PcIcons.edit,
              kind: ToolKind.primary,
              onTap: () => actions.open(t),
            ),
            const SizedBox(height: 8),
            Row(
              spacing: 8,
              children: [
                if (!t.reconciled)
                  Expanded(
                    child: ToolButton(
                      label: t.cleared
                          ? l10n.registerUnclear
                          : l10n.registerClear,
                      onTap: () => actions.toggle(t),
                    ),
                  ),
                Expanded(
                  child: ToolButton(
                    label: t.flag == null
                        ? l10n.registerFlag
                        : l10n.registerUnflag,
                    icon: PcIcons.flag,
                    onTap: () => actions.toggleFlag(t),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ToolButton(
              label: l10n.commonDelete,
              icon: PcIcons.trash,
              kind: ToolKind.danger,
              onTap: () {
                onClose();
                actions.delete([t]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Renaming, closing, reopening or deleting an account.
Future<void> showAccountOptions(
  BuildContext context,
  WidgetRef ref,
  AccountRow account, {
  required int balance,
  VoidCallback? onGone,
  VoidCallback? onOpenBank,
}) {
  final data = ref.read(budgetDataProvider).value;
  final banks = data == null
      ? const <(BankLinkRow, BankConnectionRow)>[]
      : bankAccountsOf(data);
  final bank = banks.where((b) => b.$1.accountId == account.id).firstOrNull;
  return showPanel(context, (panel) {
    final c = panel.colors;
    final closed = account.closedOn != null;
    final canClose = closed || balance == 0;
    Widget option(
      String label,
      String icon,
      VoidCallback? onTap, {
      String? sub,
      Color? color,
    }) => Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: panel.metrics.rowHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          spacing: 14,
          children: [
            PcIcon(
              icon,
              color: onTap == null ? c.textTertiary : color ?? c.text,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: onTap == null ? c.textTertiary : color ?? c.text,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: account.name, subtitle: l10n.accountsManage),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              option(l10n.accountsRename, PcIcons.edit, () {
                Navigator.of(panel).pop();
                showPanel(context, (_) => _RenameAccount(account: account));
              }),
              if (account.type == loanType)
                option(l10n.accountsLoanTerms, PcIcons.edit, () {
                  Navigator.of(panel).pop();
                  showLoanTerms(context, account);
                }, sub: l10n.accountsLoanTermsText),
              if (!closed && banks.isNotEmpty)
                option(
                  l10n.accountsLinkBank,
                  PcIcons.sync,
                  () {
                    Navigator.of(panel).pop();
                    pickBankOfAccount(context, ref, account);
                  },
                  sub: bank == null
                      ? l10n.accountsLinkBankText
                      : bankAccountName(bank.$1, bank.$2),
                )
              else if (!closed && onOpenBank != null)
                option(l10n.commonConnectBank, PcIcons.sync, () {
                  Navigator.of(panel).pop();
                  onOpenBank();
                }, sub: l10n.accountsConnectBankText),
              option(
                closed ? l10n.accountsReopenAccount : l10n.accountsClose,
                PcIcons.lock,
                canClose
                    ? () async {
                        Navigator.of(panel).pop();
                        final repo = await ref.read(repositoryProvider.future);
                        if (closed) {
                          await repo.reopenAccount(account);
                        } else {
                          await repo.closeAccount(
                            account,
                            today: ref.read(todayProvider),
                          );
                          onGone?.call();
                        }
                      }
                    : null,
                sub: closed
                    ? null
                    : canClose
                    ? l10n.accountsCloseText
                    : l10n.accountsCloseBlocked,
              ),
              option(l10n.accountsDelete, PcIcons.trash, () async {
                Navigator.of(panel).pop();
                if (await deleteAccount(context, ref, account)) {
                  onGone?.call();
                }
              }, color: c.bad),
            ],
          ),
        ),
      ],
    );
  });
}

class _RenameAccount extends ConsumerStatefulWidget {
  const _RenameAccount({required this.account});

  final AccountRow account;

  @override
  ConsumerState<_RenameAccount> createState() => _RenameAccountState();
}

class _RenameAccountState extends ConsumerState<_RenameAccount> {
  late final _name = TextEditingController(text: widget.account.name);
  var _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    final repo = await ref.read(repositoryProvider.future);
    await repo.renameAccount(widget.account, name);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.accountsRename),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: LabeledField(
            label: l10n.commonName,
            controller: _name,
            hint: l10n.accountsNameHint,
            autofocus: true,
            error: _missing ? l10n.accountsNameMissing : null,
            onChanged: (_) {
              if (_missing) setState(() => _missing = false);
            },
            onSubmitted: (_) => _save(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: PrimaryButton(label: l10n.commonSave, onTap: _save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Step { ask, enter, done }

/// Checks the cleared balance of [account] against the bank's, then locks
/// its cleared transactions: a sheet on a phone, a dialog elsewhere.
Future<void> showReconcile(BuildContext context, AccountRow account) =>
    showPanel(context, (_) => _Reconcile(account: account));

class _Reconcile extends ConsumerStatefulWidget {
  const _Reconcile({required this.account});

  final AccountRow account;

  @override
  ConsumerState<_Reconcile> createState() => _ReconcileState();
}

class _ReconcileState extends ConsumerState<_Reconcile> {
  var _step = _Step.ask;
  final _typed = TextEditingController();
  Reconciliation? _done;
  var _busy = false;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  int _cleared() {
    final data = ref.read(budgetDataProvider).value!;
    return data.transactions
        .where(
          (t) => !t.deleted && t.cleared && t.accountId == widget.account.id,
        )
        .fold(0, (sum, t) => sum + t.amount);
  }

  Future<void> _reconcile({int adjustment = 0}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = await ref.read(repositoryProvider.future);
    final done = await repo.reconcile(
      widget.account,
      adjustment: adjustment,
      today: ref.read(todayProvider),
    );
    if (!mounted) return;
    setState(() {
      _done = done;
      _busy = false;
      _step = _Step.done;
    });
  }

  Future<void> _undo() async {
    final done = _done;
    if (done == null) return;
    await (await ref.read(repositoryProvider.future)).undoReconcile(done);
    if (!mounted) return;
    setState(() {
      _done = null;
      _typed.clear();
      _step = _Step.ask;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    ref.watch(budgetDataProvider);
    final cleared = _cleared();
    final phone = MediaQuery.sizeOf(context).width < 600;
    final tall = phone ? 48.0 : m.controlHeight + 4;
    Widget pair(Widget ghost, Widget primary) => Row(
      spacing: 8,
      children: [
        Expanded(flex: 10, child: ghost),
        Expanded(flex: 13, child: primary),
      ],
    );
    final Widget body;
    switch (_step) {
      case _Step.ask:
        body = Column(
          key: const ValueKey(_Step.ask),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              l10n.registerQuestion,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
            Amount(
              cleared,
              style: const TextStyle(
                fontSize: 32,
                height: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              l10n.registerQuestionHelp,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: c.textTertiary,
              ),
            ),
            pair(
              ToolButton(
                label: l10n.registerDiffers,
                height: tall,
                onTap: () => setState(() => _step = _Step.enter),
              ),
              ToolButton(
                label: l10n.registerSame,
                kind: ToolKind.primary,
                height: tall,
                onTap: _busy ? null : () => _reconcile(),
              ),
            ),
            Center(
              child: Tappable(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      PcIcon(PcIcons.back, size: 16, color: c.textSecondary),
                      Flexible(
                        child: Text(
                          l10n.registerBackToList,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      case _Step.enter:
        final text = _typed.text.trim();
        final typed = text.isEmpty ? null : parseSignedCents(text);
        final gap = typed == null ? null : typed - cleared;
        final canAdjust = gap != null && gap != 0;
        body = Column(
          key: const ValueKey(_Step.enter),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            LabeledField(
              label: l10n.registerBankBalance,
              controller: _typed,
              hint: entryCents(cleared),
              amount: true,
              autofocus: true,
              error: text.isNotEmpty && typed == null
                  ? l10n.commonNotAnAmount
                  : null,
              onChanged: (_) => setState(() {}),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Amount.text(
                    gap == null
                        ? l10n.registerGapPending
                        : gap == 0
                        ? l10n.registerNoGap
                        : l10n.registerGap(formatCents(gap, plus: true)),
                    wrap: true,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: canAdjust
                          ? c.bad
                          : gap != null
                          ? c.ok
                          : c.textSecondary,
                    ).amount,
                  ),
                  Text(
                    canAdjust
                        ? l10n.registerGapHelp
                        : gap != null
                        ? l10n.registerNoGapHelp
                        : l10n.registerEnterHelp,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            pair(
              ToolButton(
                label: l10n.commonBack,
                icon: PcIcons.back,
                height: tall,
                onTap: () => setState(() => _step = _Step.ask),
              ),
              ToolButton(
                label: l10n.registerAdjust,
                kind: ToolKind.primary,
                height: tall,
                onTap: canAdjust && !_busy
                    ? () => _reconcile(adjustment: gap)
                    : null,
              ),
            ),
          ],
        );
      case _Step.done:
        final locked = _done?.locked.length ?? 0;
        body = Column(
          key: const ValueKey(_Step.done),
          spacing: 12,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.okBackground,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: PcIcon(
                  PcIcons.check,
                  size: 24,
                  stroke: 2.4,
                  color: c.ok,
                ),
              ),
            ),
            Text(
              l10n.registerReconciled,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Amount.text(
                l10n.registerReconciledText(formatCents(cleared), locked),
                wrap: true,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            // One above the other: side by side, the label of the undo
            // does not fit a phone, nor the dialog.
            SizedBox(
              width: double.infinity,
              child: ToolButton(
                label: l10n.registerFinish,
                kind: ToolKind.primary,
                height: tall,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ToolButton(
                label: l10n.registerUndoReconcile,
                icon: PcIcons.undo,
                height: tall,
                onTap: _undo,
              ),
            ),
          ],
        );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.registerReconcileTitle(widget.account.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: body,
            ),
          ),
        ),
      ],
    );
  }
}
