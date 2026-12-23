import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../budget/stored_names.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../widgets.dart';
import '../../budget/account_types.dart';

/// What the screens say about one account: its figures, and the bank it is
/// synced with.
class AccountFacts {
  const AccountFacts({
    required this.account,
    required this.balance,
    required this.cleared,
    this.bank,
    this.lastSync,
    this.iban,
  });

  final AccountRow account;
  final int balance;
  final int cleared;
  int get uncleared => balance - cleared;

  /// The bank of the connection it is linked to; null for a manual account.
  final String? bank;
  final DateTime? lastSync;

  /// Masked, as the link keeps it.
  final String? iban;

  bool get linked => bank != null;
  bool get closed => account.closedOn != null;

  /// `Synchronisé il y a 12 min`, or `Compte courant · Manuel`.
  String line(DateTime now) => switch (lastSync) {
    final at? => l10n.accountsSyncedAgo(BankLabels.ago(at, now)),
    null when linked => BankLabels.sidebarSub(null, now),
    null => l10n.accountsManualLine(accountType(account)),
  };

  /// `il y a 12 min`, or `Manuel`.
  String syncShort(DateTime now) => switch (lastSync) {
    final at? => BankLabels.ago(at, now),
    null when linked => BankLabels.sidebarSub(null, now),
    null => l10n.accountsManual,
  };
}

String accountType(AccountRow account) => accountTypeLabel(
  account.type ??
      switch (account.kind) {
        'credit' => creditCardType,
        'tracking' => investmentType,
        _ => checkingType,
      },
);

/// The facts of every account of [data] that is not deleted, by id.
/// [lastSyncs] holds when each bank connection last synced, by its id.
Map<String, AccountFacts> accountFacts(
  BudgetData data, {
  Map<String, DateTime?> lastSyncs = const {},
}) {
  final balances = <String, int>{};
  final cleared = <String, int>{};
  for (final t in data.transactions) {
    final id = t.accountId;
    if (t.deleted || id == null) continue;
    balances[id] = (balances[id] ?? 0) + t.amount;
    if (t.cleared) cleared[id] = (cleared[id] ?? 0) + t.amount;
  }
  final connections = {
    for (final b in data.bankConnections)
      if (!b.deleted) b.id: b,
  };
  return {
    for (final a in data.accounts)
      if (!a.deleted)
        a.id: () {
          final link = data.bankLinks
              .where(
                (l) =>
                    !l.deleted &&
                    l.accountId == a.id &&
                    connections.containsKey(l.connectionId),
              )
              .firstOrNull;
          return AccountFacts(
            account: a,
            balance: balances[a.id] ?? 0,
            cleared: cleared[a.id] ?? 0,
            bank: link == null ? null : connections[link.connectionId]!.bank,
            lastSync: link == null ? null : lastSyncs[link.connectionId],
            iban: link?.iban,
          );
        }(),
  };
}

/// Open accounts of [kind], pinned ones first, in the order they came.
List<AccountFacts> familyOf(Iterable<AccountFacts> facts, String kind) {
  final open = [
    for (final f in facts)
      if (!f.closed && f.account.kind == kind) f,
  ];
  return [
    for (final f in open)
      if (f.account.pinned) f,
    for (final f in open)
      if (!f.account.pinned) f,
  ];
}

List<(String, String)> get accountFamilies => [
  ('cash', l10n.accountsCashFamily),
  ('credit', l10n.accountsCreditFamily),
  ('tracking', l10n.commonTracking),
];

/// Green when the account is synced with its bank, a hollow ring when it is
/// kept by hand.
class SyncDot extends StatelessWidget {
  const SyncDot({super.key, required this.linked});

  final bool linked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: linked ? c.ok : null,
        border: linked ? null : Border.all(color: c.textTertiary),
      ),
    );
  }
}

enum ToolKind { primary, outline, warn, danger }

/// A button of a toolbar or a pane: an icon and a label.
class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = ToolKind.outline,
    this.height,
    this.padding = 14,
    this.trailing = false,
    this.semanticLabel,
    this.fontSize = 13.5,
    this.iconOnly = false,
  });

  final String label;
  final String? icon;
  final VoidCallback? onTap;
  final ToolKind kind;

  /// The height of a control by default.
  final double? height;

  /// On each side of the label.
  final double padding;

  /// The icon after the label instead of before.
  final bool trailing;

  /// Read in place of [label], where several buttons share it.
  final String? semanticLabel;
  final double fontSize;

  /// A square with the [icon] alone, where a toolbar runs short of room:
  /// the label is then a tooltip, and what screen readers say.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final enabled = onTap != null;
    final side = height ?? m.controlHeight;
    final (bg, fg) = !enabled
        ? (c.surfaceMuted, c.textTertiary)
        : switch (kind) {
            ToolKind.primary => (c.accent, c.onAccent),
            ToolKind.outline => (c.surface, c.text),
            ToolKind.warn => (c.warnBackground, c.warn),
            ToolKind.danger => (c.surface, c.bad),
          };
    final outlined =
        enabled && (kind == ToolKind.outline || kind == ToolKind.danger);
    final glyph = icon == null ? null : PcIcon(icon!, size: 16, color: fg);
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: iconOnly ? semanticLabel ?? label : semanticLabel,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(m.radius),
          side: outlined ? BorderSide(color: c.line) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radius),
          child: Container(
            constraints: BoxConstraints(
              minHeight: side,
              minWidth: iconOnly ? side : 0,
            ),
            padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0 : padding),
            child: iconOnly
                ? Center(widthFactor: 1, heightFactor: 1, child: glyph)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 8,
                    children: [
                      if (!trailing) ?glyph,
                      // A label never wraps: where room runs short, as in the
                      // three buttons of a phone, it shrinks rather than lose
                      // its end.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ExcludeSemantics(
                            excluding: semanticLabel != null,
                            child: Text(
                              label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (trailing) ?glyph,
                    ],
                  ),
          ),
        ),
      ),
    );
    return iconOnly
        ? Tooltip(message: label, excludeFromSemantics: true, child: button)
        : button;
  }
}

/// Where a transaction stands against the bank: a filled circle with a
/// check once cleared, a lock once reconciled, a ring otherwise.
class ClearMark extends StatelessWidget {
  const ClearMark({super.key, required this.transaction});

  final TransactionRow transaction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = transaction;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: !t.reconciled && t.cleared ? c.accent : null,
        border: t.cleared || t.reconciled
            ? null
            : Border.all(color: c.textTertiary, width: 1.5),
      ),
      child: t.reconciled
          ? PcIcon(PcIcons.lock, size: 16, color: c.textTertiary)
          : t.cleared
          ? PcIcon(PcIcons.check, size: 16, color: c.onAccent)
          : null,
    );
  }
}

Color? flagColor(PeculeColors c, String? flag) => switch (flag) {
  null => null,
  'red' => c.bad,
  'orange' => c.warn,
  'green' => c.ok,
  'teal' => c.accent,
  'grey' => c.textTertiary,
  _ => c.info,
};

/// The marker of a transaction: a coloured dot, or room for one.
class FlagDot extends StatelessWidget {
  const FlagDot(this.flag, {super.key});

  final String? flag;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: flagColor(context.colors, flag),
      ),
    );
  }
}

/// The star that pins an account first in its family.
class PinButton extends StatelessWidget {
  const PinButton({
    super.key,
    required this.account,
    required this.onTap,
    this.width = 44,
    this.height = 44,
    this.size = 20,
  });

  final AccountRow account;
  final VoidCallback onTap;
  final double width;
  final double height;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pinned = account.pinned;
    final label = pinned
        ? l10n.accountsUnpin(account.name)
        : l10n.accountsPin(account.name);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Tappable(
        onTap: onTap,
        semanticLabel: label,
        selected: pinned,
        child: SizedBox(
          width: width,
          height: height,
          child: Center(
            child: PcIcon(
              PcIcons.star,
              size: size,
              fill: pinned,
              color: pinned ? c.warn : c.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

/// A key and its value, on one line of a pane.
class FactRow extends StatelessWidget {
  const FactRow(
    this.label,
    this.value, {
    super.key,
    this.color,
    this.amount,
    this.fontSize = 13,
  });

  final String label;
  final String value;
  final Color? color;

  /// Shown instead of [value], as an amount.
  final int? amount;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: fontSize, color: c.textSecondary),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: amount != null
                    ? Amount(
                        amount!,
                        style: TextStyle(fontSize: fontSize, color: color),
                      )
                    : Text(
                        value,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: fontSize,
                          color: color ?? c.text,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
