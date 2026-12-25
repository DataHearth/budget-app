import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart' show accountType;
import '../panel.dart';

/// The bank accounts the budget is connected to, linked to an account or
/// not, each with its bank.
List<(BankLinkRow, BankConnectionRow)> bankAccountsOf(BudgetData data) {
  final connections = {
    for (final b in data.bankConnections)
      if (!b.deleted) b.id: b,
  };
  return [
    for (final l in data.bankLinks)
      if (!l.deleted)
        if (connections[l.connectionId] case final connection?) (l, connection),
  ];
}

String bankAccountName(BankLinkRow link, BankConnectionRow connection) =>
    '${connection.bank} · ${link.name}';

/// Lets the user choose the account the bank account of [link] leads to.
/// Tells whether it now leads to another one.
Future<bool> pickAccountOfBank(
  BuildContext context,
  WidgetRef ref,
  BankLinkRow link,
) async {
  final data = ref.read(budgetDataProvider).value;
  if (data == null) return false;
  final current = _liveAccount(data, link.accountId);
  final feeds = {
    for (final (l, b) in bankAccountsOf(data))
      if (l.id != link.id) l.accountId: bankAccountName(l, b),
  };
  final picked = await _pick<String?>(
    context,
    title: l10n.bankDestination(link.name),
    selected: current?.id,
    options: [
      for (final a in data.accounts)
        if (!a.deleted && (a.closedOn == null || a.id == current?.id))
          PickOption(
            a.id,
            a.name,
            subtitle: switch (feeds[a.id]) {
              final feed? => l10n.bankAlreadyLinked(feed),
              null => accountType(a),
            },
          ),
      PickOption(null, l10n.bankNoAccount),
    ],
  );
  if (picked == null || !context.mounted) return false;
  return _link(context, ref, data, link, picked.$1);
}

/// Lets the user choose the bank account that feeds [account]. Tells whether
/// another one now does, in which case its transactions are asked for.
Future<bool> pickBankOfAccount(
  BuildContext context,
  WidgetRef ref,
  AccountRow account,
) async {
  final data = ref.read(budgetDataProvider).value;
  if (data == null) return false;
  final banks = bankAccountsOf(data);
  final current = banks
      .where((b) => b.$1.accountId == account.id)
      .firstOrNull
      ?.$1;
  final picked = await _pick<String?>(
    context,
    title: l10n.bankOfAccount(account.name),
    selected: current?.id,
    options: [
      for (final (l, b) in banks)
        PickOption(
          l.id,
          bankAccountName(l, b),
          subtitle: [
            ?l.iban,
            switch (_liveAccount(data, l.accountId)) {
              final other? when other.id != account.id =>
                l10n.bankAlreadyLinked(other.name),
              null => l10n.bankUnlinked,
              _ => null,
            },
          ].nonNulls.join(' · '),
        ),
      PickOption(null, l10n.bankNoBankAccount),
    ],
  );
  if (picked == null || !context.mounted) return false;
  final chosen = banks.where((b) => b.$1.id == picked.$1).firstOrNull;
  if (chosen == null) {
    return current != null && await _link(context, ref, data, current, null);
  }
  final sync = ref.read(bankSyncProvider);
  final linked = await _link(context, ref, data, chosen.$1, account.id);
  if (linked) await sync.sync(chosen.$2);
  return linked;
}

AccountRow? _liveAccount(BudgetData data, String? id) =>
    data.accounts.where((a) => a.id == id && !a.deleted).firstOrNull;

/// What was picked, in a record since null is a choice; null when the panel
/// was closed without one.
Future<(T,)?> _pick<T>(
  BuildContext context, {
  required String title,
  required T selected,
  required List<PickOption<T>> options,
}) async {
  (T,)? picked;
  await showPicker<T>(
    context,
    title: title,
    options: options,
    selected: selected,
    onPick: (value) => picked = (value,),
  );
  return picked;
}

Future<bool> _link(
  BuildContext context,
  WidgetRef ref,
  BudgetData data,
  BankLinkRow link,
  String? accountId,
) async {
  final old = _liveAccount(data, link.accountId);
  if (accountId == old?.id) return false;
  final today = ref.read(todayProvider);
  final repository = ref.read(repositoryProvider.future);
  final target = _liveAccount(data, accountId);
  var delete = false;
  if (old != null && target != null) {
    final answer = await _askReplaced(context, old, target);
    if (answer == null) return false;
    delete = answer;
  }
  await (await repository).linkBankAccount(
    link,
    accountId,
    since: accountId == null
        ? null
        : linkStart(accountId, data.transactions, today),
    replaced: delete ? old : null,
  );
  return true;
}

/// Whether to delete [old], whose bank account goes to [target] from now on;
/// null when the user gives up on the change.
Future<bool?> _askReplaced(
  BuildContext context,
  AccountRow old,
  AccountRow target,
) {
  return showPanel<bool>(
    context,
    (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.bankReplacedTitle(old.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Text(
              l10n.bankReplacedText(old.name, target.name),
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.commonDelete,
                  danger: true,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  label: l10n.commonKeep,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
