import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';

enum _State {
  duplicate('Doublon'),
  ready('Prête'),
  toSort('À classer');

  const _State(this.label);

  final String label;
}

/// One bank line waiting for a review, with what the screen says about it.
class _Line {
  const _Line({
    required this.transaction,
    required this.account,
    required this.state,
    required this.category,
    this.entered,
  });

  final TransactionRow transaction;
  final String account;
  final _State state;

  /// Where the money is filed; empty while it is filed nowhere.
  final String category;

  /// The transaction this line probably repeats.
  final TransactionRow? entered;

  String get payee =>
      transaction.payee.isEmpty ? 'Sans tiers' : transaction.payee;

  String get meta => [
    if (account.isNotEmpty) account,
    shortDate(transaction.date!),
  ].join(' · ');

  String get title => switch (state) {
    _State.duplicate => 'Doublon possible',
    _State.ready => category,
    _State.toSort => 'Catégorie à choisir',
  };

  String get reason => switch (state) {
    _State.duplicate =>
      'Correspond à l’opération que vous avez saisie le ${shortDate(entered!.date!)}',
    _State.ready => 'Prête à valider',
    _State.toSort => 'Choisissez-en une pour pouvoir valider',
  };

  String get icon => switch (state) {
    _State.duplicate => PcIcons.link,
    _State.ready => PcIcons.tag,
    _State.toSort => PcIcons.warn,
  };

  String get primaryLabel => switch (state) {
    _State.duplicate => 'Fusionner',
    _State.ready => 'Valider',
    _State.toSort => 'Catégoriser',
  };
}

(Color, Color) _tone(PeculeColors c, _State state) => switch (state) {
  _State.duplicate => (c.info, c.infoBackground),
  _State.ready => (c.ok, c.okBackground),
  _State.toSort => (c.warn, c.warnBackground),
};

String _categoryOf(BudgetData data, TransactionRow t) {
  if (t.transferId != null) return 'Virement';
  if (t.inflow) return 'À attribuer';
  final category = data.categories
      .where((c) => c.id == t.categoryId && !c.deleted)
      .firstOrNull;
  if (category != null) return category.name;
  final account = data.accounts.where((a) => a.id == t.accountId).firstOrNull;
  return account?.kind == 'tracking' ? 'Hors budget' : '';
}

List<_Line> _lines(BudgetData data) {
  final accounts = {for (final a in data.accounts) a.id: a.name};
  final loose = {for (final t in uncategorized(data)) t.id};
  final entered = {for (final d in data.duplicates) d.bank.id: d.entered};
  return [
    for (final t in awaitingReview(data))
      _Line(
        transaction: t,
        account: accounts[t.accountId] ?? '',
        entered: entered[t.id],
        category: _categoryOf(data, t),
        state: entered.containsKey(t.id)
            ? _State.duplicate
            : loose.contains(t.id) || _categoryOf(data, t).isEmpty
            ? _State.toSort
            : _State.ready,
      ),
  ];
}

/// The bank lines waiting for the user: each one is approved, merged with
/// the transaction it repeats, or rejected.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    required this.wide,
    required this.onBack,
    required this.onShowAll,
    this.accountId,
  });

  final bool wide;
  final VoidCallback onBack;

  /// Narrows the review to the bank lines of one account.
  final String? accountId;

  /// Leaves [accountId] for the lines of every account.
  final VoidCallback onShowAll;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  String? _selected;

  Future<BudgetRepository> get _repo => ref.read(repositoryProvider.future);

  Future<void> _approve(List<_Line> lines) async =>
      (await _repo).approve([for (final l in lines) l.transaction]);

  Future<void> _reject(_Line line) async =>
      (await _repo).reject([line.transaction]);

  Future<void> _merge(_Line line) async =>
      (await _repo).mergeDuplicate(line.transaction, line.entered!);

  void _edit(_Line line) =>
      showTransactionForm(context, ref, transaction: line.transaction);

  Future<void> _file(_Line line, String? categoryId) async {
    final data = ref.read(budgetDataProvider).value;
    final category = data?.categories
        .where((c) => c.id == categoryId)
        .firstOrNull;
    (await _repo).categorize(
      line.transaction,
      category: category,
      inflow: category == null,
    );
  }

  /// Where [line] can be filed: « à attribuer » for money coming in, then
  /// every category with what it holds the month of the transaction.
  List<PickOption<String?>> _choices(BudgetData data, _Line line) {
    final t = line.transaction;
    final budget = computeBudget(data, Month.parse(t.date!));
    return [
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
    ];
  }

  void _choose(BudgetData data, _Line line) {
    showPicker<String?>(
      context,
      title: 'Catégorie pour ${line.payee}',
      selected: line.transaction.inflow ? null : line.transaction.categoryId,
      options: _choices(data, line),
      onPick: (value) => _file(line, value),
    );
  }

  void _primary(BudgetData data, _Line line) => switch (line.state) {
    _State.duplicate => _merge(line),
    _State.ready => _approve([line]),
    _State.toSort => _choose(data, line),
  };

  Widget _actions(BudgetData data, _Line line) {
    final c = context.colors;
    final m = context.metrics;
    final duplicate = line.state == _State.duplicate;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: PrimaryButton(
            label: line.primaryLabel,
            onTap: () => _primary(data, line),
          ),
        ),
        Expanded(
          child: SecondaryButton(
            label: duplicate ? 'Tout garder' : 'Modifier',
            onTap: () => duplicate ? _approve([line]) : _edit(line),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: IconAction(
            icon: PcIcon(PcIcons.trash, color: c.bad),
            label: 'Rejeter ${line.payee}',
            size: m.controlHeight + 2,
            onTap: () => _reject(line),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = widget.wide;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox.shrink();
    final all = _lines(data);
    // Once the account has nothing left to review, the lines of the others
    // are worth more than an empty screen.
    final account = data.accounts
        .where(
          (a) =>
              a.id == widget.accountId &&
              all.any((l) => l.transaction.accountId == a.id),
        )
        .firstOrNull;
    final lines = account == null
        ? all
        : all.where((l) => l.transaction.accountId == account.id).toList();
    final elsewhere = all.length - lines.length;
    final ready = lines.where((l) => l.state == _State.ready).toList();
    final count = account == null
        ? reviewCount(lines.length)
        : '${reviewCount(lines.length)} · ${account.name}';
    final showAll = account == null
        ? null
        : Tappable(
            onTap: widget.onShowAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text(
                elsewhere > 0
                    ? 'Tous les comptes · $elsewhere de plus'
                    : 'Tous les comptes',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c.accentText,
                ),
              ),
            ),
          );

    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: 'Annuler\u00A0: $undoable',
            onTap: () async => (await _repo).undo(),
          );
    final approveReady = ready.isEmpty
        ? null
        : PrimaryButton(
            label: reviewReady(ready.length),
            onTap: () => _approve(ready),
          );

    final Widget body;
    if (wide) {
      final selected =
          lines.where((l) => l.transaction.id == _selected).firstOrNull ??
          lines.firstOrNull;
      body = Column(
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
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          'À valider',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        count,
                        style: TextStyle(fontSize: 12, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
                ?showAll,
                ?undo,
                if (approveReady != null)
                  SizedBox(
                    width: 190,
                    // Left to itself the button takes the height of the bar.
                    height: context.metrics.controlHeight + 4,
                    child: approveReady,
                  ),
              ],
            ),
          ),
          Expanded(
            child: selected == null
                ? const _AllDone()
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: c.surface,
                                border: Border.all(color: c.line),
                                borderRadius: BorderRadius.circular(
                                  context.metrics.radiusLarge,
                                ),
                              ),
                              child: Column(
                                children: [
                                  for (final (index, line) in lines.indexed)
                                    _ListRow(
                                      line: line,
                                      first: index == 0,
                                      selected: line == selected,
                                      onTap: () => setState(
                                        () => _selected = line.transaction.id,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 360,
                        decoration: BoxDecoration(
                          color: c.surface,
                          border: Border(left: BorderSide(color: c.line)),
                        ),
                        child: _Detail(
                          key: ValueKey(selected.transaction.id),
                          data: data,
                          line: selected,
                          choices: selected.state == _State.duplicate
                              ? const []
                              : _choices(data, selected),
                          onFile: (value) => _file(selected, value),
                          actions: _actions(data, selected),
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
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: 'Retour',
                    onTap: widget.onBack,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: const Text(
                        'À valider',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                  ?undo,
                ],
              ),
            ),
            Expanded(
              child: lines.isEmpty
                  ? const _AllDone()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      children: [
                        Text(
                          count,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (showAll != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: showAll,
                          ),
                        if (approveReady != null) ...[
                          const SizedBox(height: 10),
                          approveReady,
                        ],
                        for (final line in lines) ...[
                          const SizedBox(height: 14),
                          _Card(
                            key: ValueKey(line.transaction.id),
                            line: line,
                            onChoose: () => _choose(data, line),
                            actions: _actions(data, line),
                          ),
                        ],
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

class _AllDone extends StatelessWidget {
  const _AllDone();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Align(
      alignment: const Alignment(0, -0.4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.okBackground,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: PcIcon(PcIcons.check, size: 24, color: c.ok),
              ),
            ),
            const Text(
              'Tout est validé',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            Text(
              'Aucune opération en attente.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BankLabel extends StatelessWidget {
  const _BankLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'IBM Plex Mono',
        fontSize: 11.5,
        color: context.colors.textTertiary,
      ),
    );
  }
}

class _LineAmount extends StatelessWidget {
  const _LineAmount(this.cents, {this.fontSize = 15});

  final int cents;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Amount(
      cents,
      plus: true,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        color: cents > 0 ? c.ok : c.text,
      ),
    );
  }
}

class _StateTag extends StatelessWidget {
  const _StateTag(this.state);

  final _State state;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _tone(context.colors, state);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          state.label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// What the app makes of a line: its category, a missing one, or the
/// transaction it repeats.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.line, this.onChoose});

  final _Line line;
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fg, bg) = _tone(c, line.state);
    final plain = line.state == _State.ready;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(
        color: plain ? c.background : bg,
        borderRadius: BorderRadius.circular(context.metrics.radius),
      ),
      child: Row(
        spacing: 10,
        children: [
          PcIcon(line.icon, size: 18, color: plain ? c.text : fg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                Text(
                  line.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: plain ? c.text : fg,
                  ),
                ),
                Text(
                  line.reason,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (onChoose != null)
            Tappable(
              onTap: onChoose,
              semanticLabel: 'Catégorie de ${line.payee}',
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                child: ExcludeSemantics(
                  child: Text(
                    'Modifier',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.line,
    required this.onChoose,
    required this.actions,
  });

  final _Line line;
  final VoidCallback onChoose;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.transaction;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  line.payee,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _LineAmount(t.amount),
            ],
          ),
          if (t.bankLabel.isNotEmpty) _BankLabel(t.bankLabel),
          Text(
            line.meta,
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
          _Verdict(
            line: line,
            onChoose: line.state == _State.duplicate ? null : onChoose,
          ),
          actions,
        ],
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    required this.line,
    required this.first,
    required this.selected,
    required this.onTap,
  });

  final _Line line;
  final bool first;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.transaction;
    return Container(
      decoration: BoxDecoration(
        color: selected ? c.accentSoft : null,
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Tappable(
        onTap: onTap,
        selected: selected,
        radius: 0,
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      line.payee,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (t.bankLabel.isNotEmpty) _BankLabel(t.bankLabel),
                    Text(
                      '${line.meta} · ${line.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [_LineAmount(t.amount), _StateTag(line.state)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything known about the selected line, next to the list.
class _Detail extends StatelessWidget {
  const _Detail({
    super.key,
    required this.data,
    required this.line,
    required this.choices,
    required this.onFile,
    required this.actions,
  });

  final BudgetData data;
  final _Line line;
  final List<PickOption<String?>> choices;
  final ValueChanged<String?> onFile;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.transaction;
    final entered = line.entered;
    final filed = t.inflow ? null : t.categoryId;
    final hasChoice = t.inflow || t.categoryId != null;
    final earlier =
        data.transactions
            .where(
              (o) =>
                  !o.deleted &&
                  !o.pending &&
                  o.date != null &&
                  o.payee == t.payee &&
                  o.id != entered?.id,
            )
            .toList()
          ..sort((a, b) => b.date!.compareTo(a.date!));

    Widget fact(String label, String value, {bool mono = false}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: mono ? 'IBM Plex Mono' : null,
                fontSize: mono ? 12 : 13,
              ),
            ),
          ),
        ],
      ),
    );

    Widget smallRow(String date, String label, int cents) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              date,
              style: TextStyle(fontSize: 12.5, color: c.textTertiary),
            ),
          ),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Amount(cents, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: Text(
                        line.payee,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _StateTag(line.state),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _LineAmount(t.amount, fontSize: 24),
                ),
                const SizedBox(height: 18),
                const CapsLabel('Données de la banque'),
                if (t.bankLabel.isNotEmpty)
                  fact('Libellé', t.bankLabel, mono: true),
                fact('Date d’opération', longDate(DateTime.parse(t.date!))),
                fact('Compte', line.account),
                const SizedBox(height: 16),
                _Verdict(line: line),
                if (entered != null) ...[
                  const SizedBox(height: 18),
                  const CapsLabel('Votre saisie'),
                  smallRow(
                    shortDate(entered.date!),
                    [
                      entered.payee,
                      if (entered.memo.isNotEmpty)
                        entered.memo
                      else
                        _categoryOf(data, entered),
                    ].where((s) => s.isNotEmpty).join(' · '),
                    entered.amount,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'La fusion conserve votre catégorie et votre note, et marque l’opération comme pointée.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
                if (choices.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const CapsLabel('Catégorie'),
                  const SizedBox(height: 6),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final option in choices) ...[
                          if (option.header != null)
                            Container(
                              color: c.background,
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                              child: CapsLabel(option.header!),
                            ),
                          _Choice(
                            option: option,
                            selected: hasChoice && option.value == filed,
                            onTap: () => onFile(option.value),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const CapsLabel('Opérations précédentes de ce tiers'),
                for (final o in earlier.take(3))
                  smallRow(shortDate(o.date!), _categoryOf(data, o), o.amount),
                if (earlier.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Première opération avec ce tiers.',
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: actions,
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final PickOption<String?> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = option.amount;
    return Container(
      decoration: BoxDecoration(
        color: selected ? c.accentSoft : null,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Tappable(
        onTap: onTap,
        selected: selected,
        radius: 0,
        child: Container(
          constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? c.accent : null,
                  border: Border.all(
                    color: selected ? c.accentSoft : c.line,
                    width: selected ? 3 : 1.5,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  option.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? c.accentText : c.text,
                  ),
                ),
              ),
              if (amount != null)
                Amount(
                  amount,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: amount < 0
                        ? c.bad
                        : amount > 0
                        ? c.ok
                        : c.textTertiary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
