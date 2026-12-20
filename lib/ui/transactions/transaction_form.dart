import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../budget/schedule.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/add_account.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'day_picker.dart';

enum _Kind {
  out('Sortie'),
  income('Entrée'),
  transfer('Virement');

  const _Kind(this.label);

  final String label;
}

/// Opens the form for a new transaction, on [accountId] when given, for
/// changing [transaction], or for changing the [scheduled] one: full screen
/// on a phone, a dialog otherwise. A new transaction is [planned] when it is
/// asked for from the scheduled ones: it then starts tomorrow, every month.
/// A new transaction starts in [categoryId] when given.
Future<void> showTransactionForm(
  BuildContext context,
  WidgetRef ref, {
  String? accountId,
  String? categoryId,
  TransactionRow? transaction,
  ScheduledRow? scheduled,
  bool planned = false,
}) async {
  final data = ref.read(budgetDataProvider).value;
  if (data == null) return;
  if (!data.accounts.any((a) => !a.deleted && a.closedOn == null)) {
    return _askForAccount(context);
  }
  if (MediaQuery.sizeOf(context).width < 600) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: context.colors.surface,
          body: SafeArea(
            child: _TransactionForm(
              accountId: accountId,
              categoryId: categoryId,
              transaction: transaction,
              scheduled: scheduled,
              planned: planned,
              fullScreen: true,
            ),
          ),
        ),
      ),
    );
    return;
  }
  final c = context.colors;
  await showDialog<void>(
    context: context,
    barrierColor: c.scrim,
    builder: (context) => Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: _TransactionForm(
          accountId: accountId,
          categoryId: categoryId,
          transaction: transaction,
          scheduled: scheduled,
          planned: planned,
          fullScreen: false,
        ),
      ),
    ),
  );
}

Future<void> _askForAccount(BuildContext context) {
  return showPanel(
    context,
    (panel) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(title: 'Ajoutez d’abord un compte'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Text(
            'Une opération se range dans un compte. Créez celui où elle a eu '
            'lieu, avec son solde d’aujourd’hui.',
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: panel.colors.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            label: 'Ajouter un compte',
            onTap: () {
              Navigator.of(panel).pop();
              showAddAccount(context);
            },
          ),
        ),
      ],
    ),
  );
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({
    required this.accountId,
    required this.categoryId,
    required this.transaction,
    required this.scheduled,
    required this.planned,
    required this.fullScreen,
  });

  final String? accountId;
  final String? categoryId;
  final TransactionRow? transaction;
  final ScheduledRow? scheduled;
  final bool planned;
  final bool fullScreen;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  final _amount = TextEditingController();
  final _payee = TextEditingController();
  final _memo = TextEditingController();
  final _payeeFocus = FocusNode();

  /// The row being changed; for a transfer, the half money leaves from.
  TransactionRow? _editing;

  /// The scheduled transaction being changed.
  ScheduledRow? _planned;
  Repeat? _repeat;
  var _kind = _Kind.out;
  late String _account;
  String? _to;
  String? _category;
  late DateTime _date;
  var _cleared = false;
  String? _error;
  String? _saved;

  DateTime get _today {
    final now = ref.read(todayProvider);
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _payeeFocus.addListener(() => setState(() {}));
    final data = ref.read(budgetDataProvider).value!;
    final accounts = data.accounts
        .where((a) => !a.deleted && a.closedOn == null)
        .toList();
    _date = _today;
    if (widget.scheduled case final s?) {
      _planned = s;
      _repeat = repeatOf(s.every);
      _kind = s.transferAccountId != null
          ? _Kind.transfer
          : s.amount > 0
          ? _Kind.income
          : _Kind.out;
      _account = s.accountId ?? accounts.first.id;
      _to = s.transferAccountId;
      if (_kind != _Kind.transfer) _payee.text = s.payee;
      _category = s.categoryId;
      _amount.text = formatCents(s.amount.abs(), bare: true);
      _memo.text = s.memo;
      if (s.date != null) _date = parseDay(s.date!);
      return;
    }
    if (widget.planned) {
      _date = _today.add(const Duration(days: 1));
      _repeat = Repeat.month;
    }
    final opened = widget.transaction;
    if (opened == null) {
      final last = data.transactions
          .where((t) => !t.deleted && accounts.any((a) => a.id == t.accountId))
          .fold<TransactionRow?>(
            null,
            (last, t) =>
                last == null || (t.date ?? '').compareTo(last.date ?? '') > 0
                ? t
                : last,
          );
      _account = widget.accountId ?? last?.accountId ?? accounts.first.id;
      _category = widget.categoryId;
      return;
    }
    var row = opened;
    final mirror = data.transactions
        .where((t) => t.id == row.transferId && !t.deleted)
        .firstOrNull;
    if (mirror != null) {
      _kind = _Kind.transfer;
      final incoming = row.amount > 0;
      _to = (incoming ? row : mirror).accountId;
      if (incoming) row = mirror;
    } else {
      _kind = row.amount > 0 ? _Kind.income : _Kind.out;
      _payee.text = row.payee;
    }
    _editing = row;
    _account = row.accountId ?? accounts.first.id;
    _category = row.categoryId;
    _amount.text = formatCents(row.amount.abs(), bare: true);
    _memo.text = row.memo;
    _cleared = row.cleared;
    if (row.date != null) _date = parseDay(row.date!);
  }

  @override
  void dispose() {
    _amount.dispose();
    _payee.dispose();
    _memo.dispose();
    _payeeFocus.dispose();
    super.dispose();
  }

  bool _tracked(BudgetData data, String? accountId) =>
      data.accounts.any((a) => a.id == accountId && a.kind == 'tracking');

  /// A transaction already entered stays in the past; a new one can be
  /// planned.
  bool get _futureAllowed => _editing == null;

  /// Whether saving records a scheduled transaction rather than one that
  /// happened.
  bool get _schedules =>
      _planned != null ||
      (_editing == null && (_date.isAfter(_today) || _repeat != null));

  /// Whether the budget needs to know what this money is for.
  bool _categorised(BudgetData data) => _kind == _Kind.transfer
      ? !_tracked(data, _account) && _tracked(data, _to)
      : !_tracked(data, _account);

  Future<bool> _save() async {
    final data = ref.read(budgetDataProvider).value!;
    String name(String? id) =>
        data.accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
    final cents = parseCents(_amount.text.trim());
    final transfer = _kind == _Kind.transfer;
    final error = cents == null || cents == 0
        ? 'Saisissez un montant.'
        : transfer && (_to == null || _to == _account)
        ? 'Choisissez deux comptes différents.'
        : null;
    setState(() {
      _error = error;
      _saved = null;
    });
    if (error != null) return false;
    final categorised = _categorised(data);
    final payee = transfer
        ? 'Virement\u00A0: ${name(_account)} → ${name(_to)}'
        : _payee.text.trim();
    final amount = _kind == _Kind.income ? cents! : -cents!;
    final repo = await ref.read(repositoryProvider.future);
    final schedules = _schedules;
    final input = TransactionInput(
      accountId: _account,
      date: dayKey(_date),
      amount: amount,
      payee: payee,
      memo: _memo.text.trim(),
      categoryId: categorised ? _category : null,
      inflow: categorised && _kind == _Kind.income && _category == null,
      cleared: !schedules && _cleared,
      transferAccountId: transfer ? _to : null,
    );
    if (schedules) {
      await repo.saveScheduled(
        input,
        every: _repeat,
        existing: _planned,
        today: _today,
      );
    } else {
      await repo.saveTransaction(input, existing: _editing);
    }
    _saved = savedLabel(payee, amount, planned: schedules);
    return true;
  }

  Future<void> _saveAndClose() async {
    if (await _save() && mounted) Navigator.of(context).pop();
  }

  Future<void> _saveAndNew() async {
    if (!await _save() || !mounted) return;
    setState(() {
      _amount.clear();
      _payee.clear();
      _memo.clear();
      _category = null;
      _cleared = false;
    });
  }

  Future<void> _delete() async {
    if (_planned case final planned?) {
      final confirmed = await confirmPanel(
        context,
        title: Planned.deleteTitle,
        text: Planned.deleteText(
          planned.payee.isEmpty ? Planned.noPayee : planned.payee,
          planned.amount,
        ),
      );
      if (!confirmed) return;
      await (await ref.read(repositoryProvider.future))
          .deleteScheduled(planned);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final confirmed = await confirmPanel(
      context,
      title: 'Supprimer cette opération ?',
      text: _kind == _Kind.transfer
          ? 'Le virement disparaît des deux comptes.'
          : 'Elle sort du solde du compte et de sa catégorie.',
    );
    if (!confirmed) return;
    await (await ref.read(repositoryProvider.future))
        .deleteTransaction(_editing!);
    if (mounted) Navigator.of(context).pop();
  }

  /// Payees already used that match what is being typed.
  List<TransactionRow> _suggestions(BudgetData data) {
    final typed = _payee.text.trim().toLowerCase();
    if (!_payeeFocus.hasFocus || typed.isEmpty) return const [];
    final latest = <String, TransactionRow>{};
    final unsuggested = {
      for (final p in data.payees)
        if (!p.deleted && !p.suggest) p.name,
    };
    for (final t in data.transactions) {
      if (unsuggested.contains(t.payee) ||
          t.deleted ||
          t.transferId != null ||
          t.payee == openingPayee ||
          !t.payee.toLowerCase().contains(typed) ||
          t.payee.toLowerCase() == typed) {
        continue;
      }
      final known = latest[t.payee];
      if (known == null || (t.date ?? '').compareTo(known.date ?? '') > 0) {
        latest[t.payee] = t;
      }
    }
    return (latest.values.toList()
          ..sort((a, b) => (b.date ?? '').compareTo(a.date ?? '')))
        .take(4)
        .toList();
  }

  void _pickCategory(BudgetData data) {
    final budget = computeBudget(data, budgetMonthOfDay(data, dayKey(_date)));
    showPicker<String?>(
      context,
      title: 'Catégorie',
      selected: _category,
      onPick: (value) => setState(() => _category = value),
      options: [
        _kind == _Kind.income
            ? const PickOption(
                null,
                'À attribuer',
                subtitle: 'Un revenu à répartir dans le budget',
              )
            : const PickOption(
                null,
                'Sans catégorie',
                subtitle: 'À ranger plus tard',
              ),
        for (final group in budget.groups)
          for (final (index, line)
              in group.categories.where((l) => !l.isCard).indexed)
            PickOption(
              line.category.id,
              line.category.name,
              header: index == 0 ? group.group.name : null,
              amount: line.available,
            ),
      ],
    );
  }

  void _pickAccount(BudgetData data, {required bool destination}) {
    final balances = accountBalances(data);
    showPicker<String?>(
      context,
      title: destination ? 'Compte de destination' : 'Compte',
      selected: destination ? _to : _account,
      onPick: (value) => setState(() {
        if (destination) {
          _to = value;
        } else {
          _account = value!;
        }
      }),
      options: [
        for (final account in data.accounts.where(
          (a) =>
              !a.deleted &&
              (a.closedOn == null || a.id == (destination ? _to : _account)),
        ))
          PickOption(
            account.id,
            account.name,
            amount: balances[account.id] ?? 0,
          ),
      ],
    );
  }

  void _setDate(DateTime date) {
    if (_futureAllowed || !date.isAfter(_today)) setState(() => _date = date);
  }

  void _pickRepeat() {
    showPicker<Repeat?>(
      context,
      title: Planned.repeat,
      selected: _repeat,
      onPick: (value) => setState(() => _repeat = value),
      options: [
        for (final every in [null, ...Repeat.values])
          PickOption(
            every,
            repeatChoice(every),
            subtitle: every == null ? null : Planned.repeatHint,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final title = _planned != null
        ? Planned.formTitle
        : _editing == null
        ? 'Nouvelle opération'
        : 'Modifier l’opération';
    String name(String? id) =>
        data.accounts.where((a) => a.id == id).firstOrNull?.name ?? 'Choisir';
    final category = data.categories
        .where((x) => x.id == _category)
        .firstOrNull;
    final today = _today;
    final yesterday = today.subtract(const Duration(days: 1));
    final transfer = _kind == _Kind.transfer;

    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Semantics(
          label: 'Type d’opération',
          container: true,
          child: Row(
            spacing: 8,
            children: [
              for (final kind in _Kind.values)
                Expanded(
                  child: ChoicePill(
                    label: kind.label,
                    selected: kind == _kind,
                    onTap: () => setState(() => _kind = kind),
                  ),
                ),
            ],
          ),
        ),
        LabeledField(
          label: switch (_kind) {
            _Kind.out => 'Sortie',
            _Kind.income => 'Entrée',
            _Kind.transfer => 'Montant du virement',
          },
          controller: _amount,
          hint: '0,00',
          amount: true,
          autofocus: _editing == null && _planned == null,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _saveAndClose(),
        ),
        if (!transfer) ...[
          LabeledField(
            label: 'Tiers',
            controller: _payee,
            focusNode: _payeeFocus,
            hint: 'Nom du tiers',
            onChanged: (_) => setState(() {}),
          ),
          for (final known in _suggestions(data))
            Tappable(
              onTap: () => setState(() {
                _payee.text = known.payee;
                _payeeFocus.unfocus();
                if (_kind == _Kind.out) {
                  _category ??=
                      payeeCategory(data, known.payee) ?? known.categoryId;
                }
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(known.payee, style: const TextStyle(fontSize: 14)),
              ),
            ),
        ],
        _PickRow(
          icon: PcIcons.accounts,
          label: transfer ? 'Depuis' : 'Compte',
          value: name(_account),
          onTap: () => _pickAccount(data, destination: false),
        ),
        if (transfer)
          _PickRow(
            icon: PcIcons.swap,
            label: 'Vers',
            value: name(_to),
            onTap: () => _pickAccount(data, destination: true),
          ),
        if (_categorised(data))
          _PickRow(
            icon: PcIcons.budget,
            label: 'Catégorie',
            value:
                category?.name ??
                (_kind == _Kind.income ? 'À attribuer' : 'Sans catégorie'),
            onTap: () => _pickCategory(data),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                IconAction(
                  icon: const PcIcon(PcIcons.chevL),
                  label: 'Jour précédent',
                  onTap: () =>
                      _setDate(_date.subtract(const Duration(days: 1))),
                ),
                Expanded(
                  child: _PickRow(
                    icon: PcIcons.calendar,
                    label: 'Date',
                    value: longDate(_date),
                    onTap: () => showDayPicker(
                      context,
                      selected: _date,
                      today: today,
                      onPick: _setDate,
                      future: _futureAllowed,
                    ),
                  ),
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.chevR),
                  label: 'Jour suivant',
                  onTap: _futureAllowed || _date.isBefore(today)
                      ? () => _setDate(
                          DateTime(_date.year, _date.month, _date.day + 1),
                        )
                      : null,
                ),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                ChoicePill(
                  label: 'Aujourd’hui',
                  selected: _date == today,
                  onTap: () => _setDate(today),
                ),
                ChoicePill(
                  label: 'Hier',
                  selected: _date == yesterday,
                  onTap: () => _setDate(yesterday),
                ),
              ],
            ),
            if (_date.isAfter(today))
              Row(
                spacing: 8,
                children: [
                  PcIcon(PcIcons.clock, size: 16, color: c.info),
                  Expanded(
                    child: Text(
                      Planned.future,
                      style: TextStyle(fontSize: 12.5, color: c.info),
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (_editing == null)
          _PickRow(
            icon: PcIcons.repeat,
            label: Planned.repeat,
            value: repeatChoice(_repeat),
            onTap: _pickRepeat,
          ),
        LabeledField(
          label: 'Note',
          controller: _memo,
          hint: 'Ajouter une note',
        ),
        if (!_schedules)
          Tappable(
            selected: _cleared,
            onTap: () => setState(() => _cleared = !_cleared),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                spacing: 12,
                children: [
                  PcIcon(
                    _cleared ? PcIcons.check : PcIcons.circle,
                    color: _cleared ? c.ok : c.textTertiary,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        const Text(
                          'Pointée',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _cleared
                              ? 'Figure sur le relevé de la banque'
                              : 'Pas encore sur le relevé de la banque',
                          style: TextStyle(fontSize: 12, color: c.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_editing != null || _planned != null)
          Tappable(
            onTap: _delete,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                spacing: 8,
                children: [
                  PcIcon(PcIcons.trash, size: 18, color: c.bad),
                  Text(
                    'Supprimer l’opération',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: c.bad,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.fullScreen)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
            child: Row(
              spacing: 4,
              children: [
                IconAction(
                  icon: const PcIcon(PcIcons.x, size: 24),
                  label: 'Annuler',
                  onTap: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 128,
                  child: PrimaryButton(
                    label: 'Enregistrer',
                    onTap: _saveAndClose,
                  ),
                ),
              ],
            ),
          )
        else
          PanelHeader(title: title),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: fields,
          ),
        ),
        if (!widget.fullScreen)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (_saved != null)
                  Amount.text(
                    _saved!,
                    style: TextStyle(fontSize: 12.5, color: c.ok),
                  ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: 'Annuler',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    if (_editing == null && _planned == null)
                      Expanded(
                        flex: 2,
                        child: SecondaryButton(
                          label: 'Enregistrer et nouvelle',
                          onTap: _saveAndNew,
                        ),
                      ),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Enregistrer',
                        onTap: _saveAndClose,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A field whose value is chosen in a panel.
class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          spacing: 12,
          children: [
            PcIcon(icon, color: c.textSecondary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}
