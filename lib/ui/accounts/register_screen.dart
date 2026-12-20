import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'accounts_screen.dart';

enum _Filter {
  all('Toutes'),
  uncleared('Non pointées'),
  uncategorised('Sans catégorie');

  const _Filter(this.label);

  final String label;
}

/// The transactions of one account, most recent first.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    required this.accountId,
    required this.wide,
    required this.onBack,
    required this.onOpenReview,
  });

  final String accountId;
  final bool wide;
  final VoidCallback onBack;

  /// Opens the review on the bank lines of this account.
  final VoidCallback onOpenReview;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _search = TextEditingController();
  var _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _categoryOf(BudgetData data, AccountRow account, TransactionRow t) {
    if (t.transferId != null) return 'Virement';
    if (account.kind == 'tracking') return '';
    if (t.inflow) return 'À attribuer';
    final category = data.categories
        .where((c) => c.id == t.categoryId)
        .firstOrNull;
    if (category != null) return category.name;
    return t.payee == openingPayee ? '' : 'Sans catégorie';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = widget.wide;
    final data = ref.watch(budgetDataProvider).value;
    final account = data?.accounts
        .where((a) => a.id == widget.accountId && !a.deleted)
        .firstOrNull;
    if (data == null || account == null) {
      return const PendingScreen('Compte introuvable');
    }
    final all =
        data.transactions
            .where((t) => !t.deleted && t.accountId == account.id)
            .toList()
          ..sort((a, b) {
            final byDate = (b.date ?? '').compareTo(a.date ?? '');
            return byDate != 0 ? byDate : b.id.compareTo(a.id);
          });
    final cleared = all.fold(0, (sum, t) => sum + (t.cleared ? t.amount : 0));
    final balance = all.fold(0, (sum, t) => sum + t.amount);

    // A bank line gets its category in the review; until then it is counted
    // there, not here.
    final loose = {
      for (final t in uncategorized(data))
        if (!t.pending) t.id,
    };
    final asked = ref.watch(accountAttentionProvider)[account.id];
    bool matches(_Filter filter, TransactionRow t) => switch (filter) {
      _Filter.all => true,
      _Filter.uncleared => !t.cleared,
      _Filter.uncategorised => loose.contains(t.id),
    };
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final t in all)
        if (matches(_filter, t) &&
            (query.isEmpty ||
                '${t.payee} ${t.memo} ${_categoryOf(data, account, t)}'
                    .toLowerCase()
                    .contains(query)))
          t,
    ];
    final byDay = <String, List<TransactionRow>>{};
    for (final t in shown) {
      byDay.putIfAbsent(t.date ?? '', () => []).add(t);
    }
    final thisYear = '${ref.watch(todayProvider).year}';

    void add() => showTransactionForm(context, ref, accountId: account.id);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: 'Annuler\u00A0: $undoable',
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );

    Widget figure(String label, int cents, {bool strong = false}) =>
        MergeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              CapsLabel(label),
              Amount(
                cents,
                style: TextStyle(
                  fontSize: strong ? (wide ? 16 : 26) : 14,
                  height: 1.1,
                  fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
                  color: cents < 0
                      ? c.bad
                      : strong
                      ? c.text
                      : c.textSecondary,
                ),
              ),
            ],
          ),
        );

    final tools = [
      Semantics(
        label: 'Rechercher une opération',
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14.5),
          decoration: fieldDecoration(context, hint: 'Tiers, note ou catégorie')
              .copyWith(
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 8),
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
      const SizedBox(height: 10),
      Semantics(
        label: 'Filtrer les opérations',
        container: true,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final filter in _Filter.values)
                ChoicePill(
                  label: switch (all.where((t) => matches(filter, t)).length) {
                    final n when filter != _Filter.all && n > 0 =>
                      '${filter.label} · $n',
                    _ => filter.label,
                  },
                  selected: filter == _filter,
                  onTap: () => setState(() => _filter = filter),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
    ];

    final list = [
      if (asked != null)
        _Asked(
          asked: asked,
          onOpenReview: widget.onOpenReview,
          onShowUncategorized: () =>
              setState(() => _filter = _Filter.uncategorised),
        ),
      ...tools,
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            spacing: 8,
            children: [
              Text(
                all.isEmpty
                    ? 'Aucune opération pour l’instant.'
                    : 'Aucune opération ne correspond.',
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
              if (all.isNotEmpty)
                Tappable(
                  onTap: () => setState(() {
                    _search.clear();
                    _filter = _Filter.all;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Effacer les filtres',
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
        ),
      for (final MapEntry(key: day, value: rows) in byDay.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
          child: CapsLabel(
            day.isEmpty
                ? 'Sans date'
                : day.startsWith(thisYear)
                ? shortDate(day)
                : '${shortDate(day)} ${Month.parse(day).year}',
            color: c.textSecondary,
          ),
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
          ),
          child: Column(
            children: [
              for (final (index, t) in rows.indexed)
                _Row(
                  transaction: t,
                  category: _categoryOf(data, account, t),
                  first: index == 0,
                ),
            ],
          ),
        ),
      ],
    ];

    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Semantics(
          header: true,
          child: Text(
            account.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: wide ? 18 : 19,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
        Text(
          '${accountType(account)} · Manuel',
          style: TextStyle(fontSize: 12, color: c.textTertiary),
        ),
      ],
    );
    final back = IconAction(
      icon: const PcIcon(PcIcons.back, size: 24),
      label: 'Retour aux comptes',
      onTap: widget.onBack,
    );

    final Widget body;
    if (wide) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.only(left: 8, right: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 16,
              children: [
                back,
                Flexible(child: title),
                Container(width: 1, height: 36, color: c.line),
                figure('Pointé', cleared),
                figure('Non pointé', balance - cleared),
                figure('Solde courant', balance, strong: true),
                const Spacer(),
                ?undo,
                SizedBox(
                  width: 190,
                  // Left to itself the button takes the height of the bar.
                  height: context.metrics.controlHeight + 4,
                  child: PrimaryButton(label: 'Nouvelle opération', onTap: add),
                ),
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
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: list,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      body = SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: context.metrics.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Row(
                spacing: 4,
                children: [
                  back,
                  Expanded(child: title),
                  ?undo,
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        figure('Solde courant', balance, strong: true),
                        Row(
                          spacing: 24,
                          children: [
                            figure('Pointé', cleared),
                            figure('Non pointé', balance - cleared),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(label: 'Ajouter une opération', onTap: add),
                  const SizedBox(height: 14),
                  ...list,
                ],
              ),
            ),
          ],
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: body,
    );
  }
}

/// Says what the account still asks of the user, and leads to it.
class _Asked extends StatelessWidget {
  const _Asked({
    required this.asked,
    required this.onOpenReview,
    required this.onShowUncategorized,
  });

  final Attention asked;
  final VoidCallback onOpenReview;
  final VoidCallback onShowUncategorized;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    Widget row(String label, String hint, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: m.rowHeight),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: c.warn,
                    ),
                  ),
                  Text(hint, style: TextStyle(fontSize: 12.5, color: c.warn)),
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.warn),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: c.warnBackground,
        borderRadius: BorderRadius.circular(m.radiusLarge),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (asked.toReview > 0)
              row(
                reviewLines(asked.toReview),
                'Reçues de la banque, à vérifier',
                onOpenReview,
              ),
            if (asked.uncategorized > 0)
              row(
                uncategorizedLabel(asked.uncategorized),
                'Afficher ces opérations',
                onShowUncategorized,
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    required this.transaction,
    required this.category,
    required this.first,
  });

  final TransactionRow transaction;
  final String category;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = transaction;
    final payee = t.payee.isEmpty ? 'Sans tiers' : t.payee;
    final detail = [
      if (t.pending) 'À valider',
      category,
      t.memo,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          IconAction(
            icon: PcIcon(
              t.cleared ? PcIcons.check : PcIcons.circle,
              size: 18,
              color: t.cleared ? c.ok : c.textTertiary,
            ),
            label: t.cleared ? 'Dépointer $payee' : 'Pointer $payee',
            selected: t.cleared,
            onTap: () async =>
                (await ref.read(repositoryProvider.future))
                    .setCleared(t, !t.cleared),
          ),
          Expanded(
            child: Tappable(
              onTap: () => showTransactionForm(context, ref, transaction: t),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 14, 10),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            payee,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (detail.isNotEmpty)
                            Text(
                              detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: t.pending || category == 'Sans catégorie'
                                    ? c.warn
                                    : c.textTertiary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Amount(
                      t.amount,
                      plus: true,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: t.amount > 0 ? c.ok : c.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
