import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'add_account.dart';
import 'attention_banner.dart';
import 'register_screen.dart';

const accountFamilies = [
  ('cash', 'Liquidités'),
  ('credit', 'Crédit'),
  ('tracking', 'Suivi'),
];

String accountType(AccountRow account) =>
    account.type ??
    switch (account.kind) {
      'credit' => 'Carte de crédit',
      'tracking' => 'Placement',
      _ => 'Compte courant',
    };

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({
    super.key,
    required this.wide,
    required this.onOpen,
    required this.onShowAcross,
    required this.onImport,
    required this.onOpenScheduled,
    this.onConnectBank,
  });

  final bool wide;
  final ValueChanged<String> onOpen;
  final VoidCallback onOpenScheduled;

  /// Offered when an account is added: its transactions then come by
  /// themselves.
  final VoidCallback? onConnectBank;

  /// Opens the transactions of all accounts, narrowed to a filter.
  final ValueChanged<RegisterFilter> onShowAcross;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final accounts = data.accounts.where((a) => !a.deleted).toList();
    final balances = accountBalances(data);
    int balance(AccountRow a) => balances[a.id] ?? 0;
    final assets = accounts.fold(
      0,
      (sum, a) => sum + (balance(a) > 0 ? balance(a) : 0),
    );
    final debts = accounts.fold(
      0,
      (sum, a) => sum + (balance(a) < 0 ? -balance(a) : 0),
    );
    void add() => showAddAccount(context, onConnectBank: onConnectBank);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: 'Annuler\u00A0: $undoable',
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );

    // A file is imported into an account of the budget: without one there
    // is nowhere to send it.
    final import = accounts.any((a) => a.kind != 'tracking')
        ? IconAction(
            icon: const PcIcon(PcIcons.upload),
            label: 'Importer un fichier bancaire',
            onTap: onImport,
          )
        : null;

    final asked = AttentionBanner(
      asked: totalAttention(ref.watch(accountAttentionProvider).values),
      onShowReview: () => onShowAcross(RegisterFilter.toReview),
      onShowUncategorized: () => onShowAcross(RegisterFilter.uncategorised),
    );
    final sections = [
      if (accounts.isEmpty)
        const _Empty()
      else ...[
        _AllTransactions(onTap: () => onShowAcross(RegisterFilter.all)),
        for (final (kind, label) in accountFamilies)
          if (accounts.any((a) => a.kind == kind))
            _Family(
              label: label,
              onOpen: onOpen,
              accounts: [
                for (final a in accounts)
                  if (a.kind == kind) (a, balance(a)),
              ],
            ),
      ],
    ];

    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 16,
              children: [
                Semantics(
                  header: true,
                  child: const Text(
                    'Comptes',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Container(width: 1, height: 36, color: c.line),
                _Figure('Patrimoine net', assets - debts, size: 16, bold: true),
                _Figure('Actifs', assets, color: c.textSecondary),
                _Figure('Dettes', debts, color: c.bad),
                const Spacer(),
                ?undo,
                ?import,
                _AddButton(onTap: add, filled: true),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        asked,
                        for (final section in sections) ...[
                          section,
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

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
                    child: const Text(
                      'Comptes',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
                ?undo,
                ?import,
                IconAction(
                  icon: const PcIcon(PcIcons.plus, size: 24),
                  label: 'Ajouter un compte',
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
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(
                      context.metrics.radiusLarge,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 12,
                    children: [
                      Expanded(
                        child: _Figure(
                          'Patrimoine net',
                          assets - debts,
                          size: 26,
                          bold: true,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 3,
                        children: [
                          _Inline('Actifs', assets, c.text),
                          _Inline('Dettes', debts, c.bad),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                asked,
                _ScheduledShortcut(
                  next: upcoming(data).firstOrNull,
                  onTap: onOpenScheduled,
                ),
                const SizedBox(height: 16),
                for (final section in sections) ...[
                  section,
                  const SizedBox(height: 16),
                ],
                _AddButton(onTap: add, filled: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
    title: 'Supprimer ${account.name} ?',
    text:
        'Ses opérations sont supprimées avec lui : son solde sort du '
        'budget et les dépenses qu’il portait ne comptent plus dans leurs '
        'catégories.',
  );
  if (!confirmed) return false;
  await (await ref.read(repositoryProvider.future)).deleteAccount(account);
  return true;
}

class _Family extends ConsumerWidget {
  const _Family({
    required this.label,
    required this.accounts,
    required this.onOpen,
  });

  final String label;
  final ValueChanged<String> onOpen;
  final List<(AccountRow, int)> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final attention = ref.watch(accountAttentionProvider);
    final data = ref.watch(budgetDataProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(child: CapsLabel(label, color: c.textSecondary)),
              Amount(
                accounts.fold(0, (sum, a) => sum + a.$2),
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
          ),
          child: Column(
            children: [
              for (final (index, (account, balance)) in accounts.indexed)
                Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsets.fromLTRB(14, 10, 2, 10),
                  decoration: BoxDecoration(
                    border: index == 0
                        ? null
                        : Border(top: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Tappable(
                          onTap: () => onOpen(account.id),
                          child: Row(
                            spacing: 12,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 4,
                                  children: [
                                    Text(
                                      account.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '${accountType(account)} · '
                                      '${accountSource(data == null ? null : linkedBankOf(account.id, connections: data.bankConnections, links: data.bankLinks))}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (attention[account.id] case final asked?)
                                CountBadge(
                                  asked.toReview + asked.uncategorized,
                                  soft: true,
                                  semanticLabel: attentionLabel(asked),
                                ),
                              Amount(
                                balance,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: balance < 0 ? c.bad : c.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconAction(
                        icon: const PcIcon(PcIcons.trash),
                        label: 'Supprimer ${account.name}',
                        onTap: () => deleteAccount(context, ref, account),
                      ),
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

/// Leads to the scheduled transactions, naming the next one.
class _ScheduledShortcut extends StatelessWidget {
  const _ScheduledShortcut({required this.next, required this.onTap});

  final ScheduledRow? next;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = this.next;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Tappable(
        onTap: onTap,
        radius: context.metrics.radiusLarge,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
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
                child: PcIcon(PcIcons.repeat, color: c.textSecondary),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    const Text(
                      Planned.tab,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      next == null
                          ? Planned.none
                          : Planned.nextOne(
                              next.payee.isEmpty ? Planned.noPayee : next.payee,
                              parseDay(next.date!),
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.textTertiary),
                    ),
                  ],
                ),
              ),
              PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Leads to the transactions of every account in one list.
class _AllTransactions extends StatelessWidget {
  const _AllTransactions({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Tappable(
        onTap: onTap,
        radius: context.metrics.radiusLarge,
        child: Container(
          constraints: BoxConstraints(minHeight: context.metrics.rowHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            spacing: 12,
            children: [
              const Expanded(
                child: Text(
                  'Toutes les opérations',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
              PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
            ],
          ),
        ),
      ),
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
          const Text(
            'Aucun compte pour l’instant',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          Text(
            'Ajoutez ceux que vous utilisez, avec leur solde d’aujourd’hui. '
            'L’argent des comptes courants, d’épargne et d’espèces devient '
            'votre «\u00A0Reste à attribuer\u00A0».',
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

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap, required this.filled});

  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final fg = filled ? c.onAccent : c.accentText;
    return Material(
      color: filled ? c.accent : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(m.radius),
        side: filled ? BorderSide.none : BorderSide(color: c.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(m.radius),
        child: Container(
          constraints: BoxConstraints(minHeight: filled ? m.controlHeight : 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: filled ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              PcIcon(PcIcons.plus, size: 16, color: fg),
              Text(
                'Ajouter un compte',
                style: TextStyle(
                  fontSize: filled ? 13.5 : 14.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
