import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart';
import '../../import/rules.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'accounts_screen.dart';
import 'attention_banner.dart';

const _noCategory = 'Sans catégorie';

String _payee(TransactionRow t) => t.payee.isEmpty ? 'Sans tiers' : t.payee;

enum RegisterFilter {
  all('Toutes'),
  toReview('À valider'),
  uncleared('Non pointées'),
  uncategorised('Sans catégorie');

  const RegisterFilter(this.label);

  final String label;
}

/// The transactions of one account, or of all of them, most recent first.
/// Bank lines are approved, merged or rejected from their row.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    required this.wide,
    this.onBack,
    this.onImport,
    this.onOpenBank,
    this.accountId,
    this.filter = RegisterFilter.all,
  });

  /// Null for the transactions of every account.
  final String? accountId;
  final bool wide;

  /// Null where the screen is reached from the navigation itself.
  final VoidCallback? onBack;
  final VoidCallback? onImport;

  /// Offered where nothing waits for a review: syncing brings new lines.
  final VoidCallback? onOpenBank;

  /// The filter the screen opens with.
  final RegisterFilter filter;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _search = TextEditingController();
  late var _filter = widget.filter;
  var _upcomingOpen = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _categoryOf(BudgetData data, TransactionRow t) {
    if (t.transferId != null) return 'Virement';
    final account = data.accounts.where((a) => a.id == t.accountId).firstOrNull;
    if (account?.kind == 'tracking') return '';
    if (t.inflow) return 'À attribuer';
    final category = data.categories
        .where((c) => c.id == t.categoryId)
        .firstOrNull;
    if (category != null) return category.name;
    return t.payee == openingPayee ? '' : _noCategory;
  }

  /// Where [t] can be filed: « à attribuer » for money coming in, then
  /// every category with what it holds the month of the transaction.
  void _categorize(BudgetData data, TransactionRow t) {
    final budget = computeBudget(data, budgetMonthOfDay(data, t.date!));
    showPicker<String?>(
      context,
      title: 'Catégorie pour ${_payee(t)}',
      selected: t.inflow ? null : t.categoryId,
      options: [
        if (t.amount > 0)
          const PickOption(
            null,
            'À attribuer',
            subtitle: 'Un revenu à répartir dans le budget',
          ),
        for (final group in budget.groups)
          for (final (index, c) in group.categories.indexed)
            PickOption(
              c.category.id,
              c.category.name,
              header: index == 0 ? group.group.name : null,
              amount: c.available,
            ),
      ],
      onPick: (id) async {
        final category = data.categories.where((c) => c.id == id).firstOrNull;
        (await ref.read(repositoryProvider.future))
            .categorize(t, category: category, inflow: category == null);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = widget.wide;
    final data = ref.watch(budgetDataProvider).value;
    final account = data?.accounts
        .where((a) => a.id == widget.accountId && !a.deleted)
        .firstOrNull;
    if (data == null || (account == null && widget.accountId != null)) {
      return const PendingScreen('Compte introuvable');
    }
    bool here(TransactionRow t) =>
        !t.deleted && (account == null || t.accountId == account.id);
    final counted = data.transactions.where(here);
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
      ..sort((a, b) {
        final byDate = (b.date ?? '').compareTo(a.date ?? '');
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });

    // A bank line is asked for under « à valider » until it is approved, so
    // that nothing is counted twice.
    final loose = {
      for (final t in uncategorized(data))
        if (!t.pending) t.id,
    };
    final attention = ref.watch(accountAttentionProvider);
    final asked = account == null
        ? totalAttention(attention.values)
        : attention[account.id] ?? (toReview: 0, uncategorized: 0);
    final ready = [
      for (final t in all)
        if (t.pending &&
            !entered.containsKey(t.id) &&
            _categoryOf(data, t) != _noCategory)
          t,
    ];
    final names = {for (final a in data.accounts) a.id: a.name};
    bool matches(RegisterFilter filter, TransactionRow t) => switch (filter) {
      RegisterFilter.all => true,
      RegisterFilter.toReview => t.pending,
      RegisterFilter.uncleared => !t.cleared,
      RegisterFilter.uncategorised => loose.contains(t.id),
    };
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final t in all)
        if (matches(_filter, t) &&
            (query.isEmpty ||
                '${t.payee} ${t.memo} ${t.bankLabel} ${_categoryOf(data, t)}'
                    .toLowerCase()
                    .contains(query)))
          t,
    ];
    final byDay = <String, List<TransactionRow>>{};
    for (final t in shown) {
      byDay.putIfAbsent(t.date ?? '', () => []).add(t);
    }
    final thisYear = '${ref.watch(todayProvider).year}';

    void add() => showTransactionForm(context, ref, accountId: account?.id);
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
              for (final filter in RegisterFilter.values)
                ChoicePill(
                  label: switch (all.where((t) => matches(filter, t)).length) {
                    final n when filter != RegisterFilter.all && n > 0 =>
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
      if (_filter == RegisterFilter.all || _filter == RegisterFilter.uncleared)
        AttentionBanner(
          asked: asked,
          onShowReview: () => setState(() => _filter = RegisterFilter.toReview),
          onShowUncategorized: () =>
              setState(() => _filter = RegisterFilter.uncategorised),
        ),
      ...tools,
      if (upcoming(data, accountId: account?.id) case final soon
          when soon.isNotEmpty)
        _Upcoming(
          scheduled: soon.take(5).toList(),
          wide: wide,
          open: _upcomingOpen,
          onToggle: () => setState(() => _upcomingOpen = !_upcomingOpen),
        ),
      if (_filter == RegisterFilter.toReview && ready.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SecondaryButton(
            label: reviewReady(ready.length),
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).approve(ready),
          ),
        ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            spacing: 8,
            children: [
              Text(
                all.isEmpty
                    ? 'Aucune opération pour l’instant.'
                    : _filter == RegisterFilter.toReview && query.isEmpty
                    ? 'Tout est validé.'
                    : 'Aucune opération ne correspond.',
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
              if (_filter == RegisterFilter.toReview &&
                  query.isEmpty &&
                  widget.onOpenBank != null)
                Tappable(
                  onTap: widget.onOpenBank,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        const PcIcon(PcIcons.sync, size: 16),
                        Text(
                          BankLabels.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (all.isNotEmpty)
                Tappable(
                  onTap: () => setState(() {
                    _search.clear();
                    _filter = RegisterFilter.all;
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
                  category: _categoryOf(data, t),
                  account: account == null ? names[t.accountId] : null,
                  duplicateOf: entered[t.id],
                  byRule:
                      t.pending &&
                      t.categoryId != null &&
                      ruleFor(t.bankLabel, data.payees)?.categoryId ==
                          t.categoryId,
                  onCategorize: () => _categorize(data, t),
                  first: index == 0,
                ),
            ],
          ),
        ),
      ],
    ];

    final linkedBank = account == null
        ? null
        : linkedBankOf(
            account.id,
            connections: data.bankConnections,
            links: data.bankLinks,
          );
    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Semantics(
          header: true,
          child: Text(
            account?.name ?? 'Toutes les opérations',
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
          account == null
              ? 'Tous les comptes'
              : '${accountType(account)} · ${accountSource(linkedBank)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: c.textTertiary),
        ),
      ],
    );
    final back = widget.onBack == null
        ? const SizedBox(width: 4)
        : IconAction(
            icon: const PcIcon(PcIcons.back, size: 24),
            label: 'Retour aux comptes',
            onTap: widget.onBack,
          );
    final delete = account == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.trash),
            label: 'Supprimer ${account.name}',
            onTap: () async {
              if (await deleteAccount(context, ref, account)) {
                widget.onBack?.call();
              }
            },
          );

    // Tracking accounts stay out of the budget, and so out of imports.
    final importable = account == null
        ? data.accounts.any((a) => !a.deleted && a.kind != 'tracking')
        : account.kind != 'tracking';
    final import = widget.onImport == null || !importable
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.upload),
            label: 'Importer un fichier bancaire',
            onTap: widget.onImport,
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
                ?import,
                ?delete,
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
                  ?import,
                  ?delete,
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
        if (!didPop) widget.onBack?.call();
      },
      child: body,
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    required this.transaction,
    required this.category,
    required this.account,
    required this.duplicateOf,
    required this.byRule,
    required this.onCategorize,
    required this.first,
  });

  final TransactionRow transaction;
  final String category;

  /// Named on the row when the list mixes accounts.
  final String? account;

  /// The transaction entered by hand that this bank line seems to repeat.
  final TransactionRow? duplicateOf;

  /// A bank line waiting for a review whose category its payee's rule gave.
  final bool byRule;
  final VoidCallback onCategorize;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = transaction;
    final payee = _payee(t);
    final entered = duplicateOf;
    final unfiled = category == _noCategory;
    final detail = [
      if (entered != null)
        'Doublon possible de votre saisie du ${shortDate(entered.date!)}'
      else if (t.pending)
        'À valider',
      category,
      if (byRule) Prefs.ruleReason,
      ?account,
      t.memo,
      if (t.pending) t.bankLabel,
    ].where((s) => s.isNotEmpty).join(' · ');
    Future<void> act(
      Future<void> Function(BudgetRepository repo) action,
    ) async => action(await ref.read(repositoryProvider.future));
    final actions = [
      if (entered != null) ...[
        _RowAction(
          'Fusionner',
          payee,
          onTap: () => act((repo) => repo.mergeDuplicate(t, entered)),
        ),
        _RowAction(
          'Garder les deux',
          payee,
          onTap: () => act((repo) => repo.approve([t])),
        ),
      ] else if (unfiled)
        _RowAction('Catégoriser', payee, onTap: onCategorize)
      else if (t.pending)
        _RowAction(
          'Valider',
          payee,
          onTap: () => act((repo) => repo.approve([t])),
        ),
      if (t.pending)
        _RowAction(
          'Rejeter',
          payee,
          color: c.bad,
          onTap: () => act((repo) => repo.reject([t])),
        ),
    ];
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconAction(
                icon: PcIcon(
                  t.cleared ? PcIcons.check : PcIcons.circle,
                  size: 18,
                  color: t.cleared ? c.ok : c.textTertiary,
                ),
                label: t.cleared ? 'Dépointer $payee' : 'Pointer $payee',
                selected: t.cleared,
                onTap: () => act((repo) => repo.setCleared(t, !t.cleared)),
              ),
              Expanded(
                child: Tappable(
                  onTap: () =>
                      showTransactionForm(context, ref, transaction: t),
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
                                    color: t.pending || unfiled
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
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 8, 6),
              child: Wrap(spacing: 4, children: actions),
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
    String payee(ScheduledRow s) => s.payee.isEmpty ? Planned.noPayee : s.payee;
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
                    const Text(
                      Planned.upcoming,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    count,
                    const Spacer(),
                    Flexible(
                      flex: 3,
                      child: Text(
                        Planned.nextOne(payee(first), parseDay(first.date!)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ),
                  ]
                : [
                    PcIcon(PcIcons.repeat, size: 16, color: c.textTertiary),
                    const Expanded(
                      child: Text(
                        Planned.upcoming,
                        style: TextStyle(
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
      margin: EdgeInsets.only(bottom: wide ? 14 : 16),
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

/// One of the things a row lets the user do without opening it.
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
