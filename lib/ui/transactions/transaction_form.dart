import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../budget/schedule.dart';
import '../../budget/settings.dart';
import '../../budget/split.dart';
import '../../budget/stored_names.dart';
import '../../core/calc.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart';
import '../accounts/add_account.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'form_parts.dart';
import 'pickers.dart';

enum _Kind {
  out,
  income;

  String get label => switch (this) {
    out => l10n.transactionOut,
    income => l10n.transactionIncome,
  };
}

/// Full screen with the keypad under it, a dialog with the keypad beside
/// it, or a two-column dialog typed into from the keyboard.
enum _Layout { phone, tablet, desktop }

/// What a picker chooses.
enum _Sheet { payee, category, account, date, repeat, flag }

/// One line of a split: a category and what it gets.
class _Line {
  _Line(this.category, String amount)
    : amount = TextEditingController(text: amount);

  String? category;
  final TextEditingController amount;

  int get cents => parseCents(amount.text) ?? 0;
}

/// [cents] as typed in a field: `52,10`, empty for nothing.
String _typed(int cents) => cents == 0
    ? ''
    : formatCents(
        cents.abs(),
        bare: true,
      ).replaceAll(moneyFormat.style.thousands, '');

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
  final c = context.colors;
  final layout = switch (context.metrics.form) {
    PeculeForm.phone => _Layout.phone,
    PeculeForm.tablet => _Layout.tablet,
    PeculeForm.desktop => _Layout.desktop,
  };
  final form = _TransactionForm(
    accountId: accountId,
    categoryId: categoryId,
    transaction: transaction,
    scheduled: scheduled,
    planned: planned,
    layout: layout,
  );
  if (layout == _Layout.phone) {
    // The route sits above the shell, whose theme carries the metrics.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => InheritedTheme.captureAll(
          context,
          Scaffold(
            backgroundColor: c.background,
            body: SafeArea(child: form),
          ),
        ),
      ),
    );
    return;
  }
  final tablet = layout == _Layout.tablet;
  await showDialog<void>(
    context: context,
    barrierColor: c.scrim,
    builder: (dialog) => Dialog(
      backgroundColor: tablet ? c.background : c.surface,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dialog.metrics.radiusLarge),
      ),
      child: ConstrainedBox(
        constraints: tablet
            ? const BoxConstraints(maxWidth: 640, maxHeight: 640)
            : const BoxConstraints(maxWidth: 720),
        child: tablet ? SizedBox(width: 640, height: 640, child: form) : form,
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
        PanelHeader(title: l10n.transactionNoAccountTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Text(
            l10n.transactionNoAccountText,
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
            label: l10n.commonAddAccount,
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

/// Keeps digits and one decimal separator, two decimals at most, the
/// separator written as [moneyFormat] writes it.
class _AmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final decimal = moneyFormat.style.decimal;
    var text = newValue.text
        .replaceAll(RegExp('[.,]'), decimal)
        .replaceAll(RegExp('[^0-9${RegExp.escape(decimal)}]'), '');
    final at = text.indexOf(decimal);
    if (at >= 0) {
      final decimals = text.substring(at + 1).replaceAll(decimal, '');
      text =
          '${text.substring(0, at + 1)}'
          '${decimals.length > 2 ? decimals.substring(0, 2) : decimals}';
    }
    if (text.length > 10) return oldValue;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({
    required this.accountId,
    required this.categoryId,
    required this.transaction,
    required this.scheduled,
    required this.planned,
    required this.layout,
  });

  final String? accountId;
  final String? categoryId;
  final TransactionRow? transaction;
  final ScheduledRow? scheduled;
  final bool planned;
  final _Layout layout;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  /// The amount as typed on a desktop.
  final _amount = TextEditingController();

  /// The amount as typed on the keypad of a touch screen.
  var _tape = const AmountTape(0);
  final _payee = TextEditingController();
  final _memo = TextEditingController();
  final _amountFocus = FocusNode();
  final _payeeFocus = FocusNode();
  final _memoFocus = FocusNode();
  final _categoryFocus = FocusNode();
  final _payeeLink = LayerLink();
  final _payeeDrop = OverlayPortalController();
  var _payeeOpen = false;
  var _payeeWidth = 300.0;

  /// The row being changed; for a transfer, the half money leaves from.
  TransactionRow? _editing;

  /// The scheduled transaction being changed.
  ScheduledRow? _planned;
  Repeat? _repeat;
  var _kind = _Kind.out;
  late String _account;

  /// The account at the other end of a transfer, chosen among the payees:
  /// money goes to it on [_Kind.out] and comes from it on [_Kind.income].
  String? _other;

  /// Null on income is « Reste à attribuer ».
  String? _category;
  var _split = false;
  final _lines = <_Line>[];

  /// The category came from the rule of the payee.
  var _fromRule = false;
  String? _flag;
  late DateTime _date;
  var _cleared = false;
  String? _error;
  String? _saved;

  /// The keypad of a phone is unfolded.
  var _pad = true;

  /// The split line the keypad types into; -1 for the amount.
  var _target = -1;

  /// Nothing was typed into the split line yet: digits write over it.
  var _fresh = true;

  /// The picker open beside the form of a tablet, and the split line it
  /// chooses for, or -1.
  _Sheet? _sheet;
  var _sheetLine = -1;
  var _shakeAmount = 0;
  var _shakeSplit = 0;

  bool get _touch => widget.layout != _Layout.desktop;
  bool get _tablet => widget.layout == _Layout.tablet;
  bool get _transfer => _other != null;
  bool get _splittable => _kind == _Kind.out && !_transfer;
  bool get _isSplit => _splittable && _split;

  /// Money that comes into the budget, rather than from another account.
  bool get _earned => _kind == _Kind.income && !_transfer;

  /// The ends of a transfer; [_into] is null when there is none.
  String get _from => _kind == _Kind.income ? _other ?? _account : _account;
  String? get _into => _kind == _Kind.income && _transfer ? _account : _other;

  int get _total =>
      _touch ? max(0, _tape.total) : parseCents(_amount.text) ?? 0;
  int get _rest => _total - _lines.fold(0, (sum, l) => sum + l.cents);

  DateTime get _today {
    final now = ref.read(todayProvider);
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _memoFocus.addListener(() {
      if (_memoFocus.hasFocus && widget.layout == _Layout.phone) {
        setState(() => _pad = false);
      }
    });
    _payeeFocus.addListener(() => _showPayees(_payeeFocus.hasFocus));
    final data = ref.read(budgetDataProvider).value!;
    final accounts = data.accounts
        .where((a) => !a.deleted && a.closedOn == null)
        .toList();
    _date = _today;
    if (widget.scheduled case final s?) {
      _planned = s;
      _repeat = repeatOf(s.every);
      _kind = s.amount > 0 ? _Kind.income : _Kind.out;
      _account = s.accountId ?? accounts.first.id;
      _other = s.transferAccountId;
      _payee.text = _transfer ? _transferLabel(data) : payeeLabel(s.payee);
      _category = data.categories
          .where((c) => c.id == s.categoryId && !c.deleted)
          .firstOrNull
          ?.id;
      _setAmount(s.amount.abs());
      _setSplit(s.splitShares);
      _flag = s.flag;
      _memo.text = s.memo;
      if (s.date != null) _date = parseDay(s.date!);
      return;
    }
    if (widget.planned) {
      _date = _today.add(const Duration(days: 1));
      _repeat = Repeat.month;
    }
    // A category's list hands over a split transaction as its share there.
    final opened = switch (widget.transaction) {
      final t? => data.transactions.where((r) => r.id == t.id).firstOrNull ?? t,
      null => null,
    };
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
    _kind = row.amount > 0 ? _Kind.income : _Kind.out;
    _account = row.accountId ?? accounts.first.id;
    _other = mirror?.accountId;
    _payee.text = _transfer ? _transferLabel(data) : payeeLabel(row.payee);
    if (mirror != null && _kind == _Kind.income) row = mirror;
    _editing = row;
    _category = row.categoryId;
    _setAmount(row.amount.abs());
    _setSplit(row.splitShares);
    _flag = row.flag;
    _memo.text = row.memo;
    _cleared = row.cleared;
    if (row.date != null) _date = parseDay(row.date!);
  }

  void _setAmount(int cents) {
    _tape = AmountTape(cents);
    _amount.text = _typed(cents);
  }

  void _setSplit(List<SplitShare> shares) {
    if (shares.isEmpty) return;
    _split = true;
    _category = null;
    for (final s in shares) {
      _lines.add(_Line(s.categoryId, _typed(s.amount.abs())));
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _payee.dispose();
    _memo.dispose();
    _amountFocus.dispose();
    _payeeFocus.dispose();
    _memoFocus.dispose();
    _categoryFocus.dispose();
    for (final l in _lines) {
      l.amount.dispose();
    }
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
  bool _categorised(BudgetData data) =>
      !_tracked(data, _from) && (!_transfer || _tracked(data, _into));

  String _transferLabel(BudgetData data) => transferChoice(
    _accountName(data, _other) ?? '',
    income: _kind == _Kind.income,
  );

  void _setKind(_Kind kind) {
    if (kind == _kind) return;
    setState(() {
      if (kind == _Kind.income) {
        _category = null;
        _split = false;
      }
      _fromRule = false;
      _kind = kind;
      if (_transfer) {
        _payee.text = _transferLabel(ref.read(budgetDataProvider).value!);
      }
    });
  }

  // Keypad.

  void _press(String key) {
    if (key == FormKeypad.done) {
      setState(() {
        _tape = AmountTape(_total);
        _pad = false;
        _target = -1;
      });
      return;
    }
    if (_target >= 0 && _target < _lines.length) {
      if (key == CalcKey.plus || key == CalcKey.minus) return;
      final line = _lines[_target];
      final from = _fresh && key != CalcKey.erase ? 0 : line.cents;
      setState(() {
        line.amount.text = _typed(typeCents(from, key));
        _fresh = false;
      });
      return;
    }
    setState(() {
      _tape = _tape.press(key);
      if (_error == l10n.transactionNeedAmount) _error = null;
    });
  }

  void _typeInto(int target) {
    FocusScope.of(context).unfocus();
    setState(() {
      // Coming back to an amount: digits write a new one.
      if (!_pad || _target != target) {
        _tape = AmountTape(_total);
        _fresh = true;
      }
      _pad = true;
      _target = target;
      _sheet = null;
    });
  }

  // Pickers.

  String _sheetTitle(_Sheet sheet, int line) => switch (sheet) {
    _Sheet.payee => l10n.commonPayee,
    _Sheet.category when line >= 0 => l10n.transactionLineCategory,
    _Sheet.category => l10n.commonCategory,
    _Sheet.account => l10n.commonAccount,
    _Sheet.date => l10n.commonDate,
    _Sheet.repeat => l10n.scheduledRepeat,
    _Sheet.flag => l10n.commonFlag,
  };

  Future<void> _open(_Sheet sheet, {int line = -1}) async {
    FocusScope.of(context).unfocus();
    if (_tablet) {
      setState(() {
        _sheet = sheet;
        _sheetLine = line;
        _target = -1;
      });
      return;
    }
    setState(() {
      if (widget.layout == _Layout.phone) _pad = false;
      _target = -1;
    });
    await showPickerPanel(
      context,
      title: _sheetTitle(sheet, line),
      child: (close) => _picker(sheet, line, close),
    );
  }

  void _closeSheet() => setState(() => _sheet = null);

  /// What [sheet] offers; a choice is applied, then [close] is called.
  Widget _picker(_Sheet sheet, int line, VoidCallback close) {
    void then(VoidCallback change) {
      if (!mounted) return;
      setState(change);
      close();
    }

    final month = budgetMonthOfDay(
      ref.read(budgetDataProvider).value!,
      dayKey(_date),
    );
    return switch (sheet) {
      _Sheet.payee => PayeeChooser(
        current: _payee.text,
        account: _account,
        other: _other,
        income: _kind == _Kind.income,
        onPick: (name) {
          _pickPayee(name);
          close();
        },
        onTransfer: (account) {
          _pickTransfer(account);
          close();
        },
      ),
      _Sheet.category => CategoryChooser(
        month: month,
        selected: line >= 0 ? _lines[line].category : _category,
        inflow: line < 0 && _earned && _category == null,
        onInflow: line < 0 && _earned
            ? () => then(() {
                _category = null;
                _fromRule = false;
              })
            : null,
        onSplit: line < 0 && _splittable ? () => then(_startSplit) : null,
        onPick: (id) => then(() {
          if (line >= 0) {
            _lines[line].category = id;
          } else {
            _category = id;
            _split = false;
            _fromRule = false;
          }
        }),
      ),
      _Sheet.account => AccountChooser(
        selected: _account,
        except: _other,
        onPick: (id) => then(() => _account = id),
      ),
      _Sheet.date => DateChooser(
        selected: _date,
        today: _today,
        future: _futureAllowed,
        onPick: (date) => then(() => _setDate(date)),
      ),
      _Sheet.repeat => RepeatChooser(
        selected: _repeat,
        onPick: (every) => then(() => _repeat = every),
      ),
      _Sheet.flag => FlagChooser(
        selected: _flag,
        onPick: (color) => then(() => _flag = color),
      ),
    };
  }

  void _setDate(DateTime date) {
    if (_futureAllowed || !date.isAfter(_today)) _date = date;
  }

  /// Takes [name] as the payee. Its rule, if it has one, files an expense.
  void _pickPayee(String name) {
    final data = ref.read(budgetDataProvider).value!;
    final rule = _kind == _Kind.out && !_isSplit
        ? payeeCategory(data, storedPayee(name))
        : null;
    setState(() {
      _other = null;
      _payee.text = payeeLabel(name);
      _fromRule = rule != null;
      if (rule != null) _category = rule;
    });
    _showPayees(false);
    if (!_touch && rule == null) _categoryFocus.requestFocus();
  }

  /// Makes this a transfer with [account].
  void _pickTransfer(String account) {
    final data = ref.read(budgetDataProvider).value!;
    setState(() {
      _other = account;
      _payee.text = _transferLabel(data);
      if (_fromRule) _category = null;
      _fromRule = false;
    });
    _showPayees(false);
    if (!_touch && _categorised(data)) _categoryFocus.requestFocus();
  }

  void _showPayees(bool open) {
    if (_touch || !mounted) return;
    _payeeOpen = open && _payeeFocus.hasFocus;
    if (_payeeOpen) {
      _payeeDrop.show();
    } else if (_payeeDrop.isShowing) {
      _payeeDrop.hide();
    }
    setState(() {});
  }

  // Split.

  void _startSplit() {
    final first = _category;
    final total = _total;
    for (final l in _lines) {
      l.amount.dispose();
    }
    _lines
      ..clear()
      ..add(_Line(first, total == 0 ? '' : _typed(total)))
      ..add(_Line(null, ''));
    _split = true;
    _category = null;
    _fromRule = false;
  }

  void _splitFromForm() => setState(() {
    _pad = false;
    _target = -1;
    _sheet = null;
    _startSplit();
  });

  void _addLine() => setState(() => _lines.add(_Line(null, '')));

  void _removeLine(int index) => setState(() {
    _lines.removeAt(index).amount.dispose();
    _target = -1;
    if (_lines.isEmpty) _split = false;
  });

  void _fillRest() {
    final rest = _rest;
    if (rest <= 0 || _lines.isEmpty) return;
    final last = _lines.last;
    setState(() => last.amount.text = _typed(last.cents + rest));
  }

  // Saving.

  Future<bool> _save() async {
    final data = ref.read(budgetDataProvider).value!;
    String name(String? id) =>
        data.accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
    if (_touch) _tape = AmountTape(_total);
    final cents = _total;
    final error = cents == 0 ? l10n.transactionNeedAmount : null;
    setState(() {
      _error = error;
      _saved = null;
      if (cents == 0) _shakeAmount++;
    });
    if (error != null) return false;
    final categorised = _categorised(data);
    final splitting = categorised && _isSplit;
    if (splitting && (_rest != 0 || _lines.any((l) => l.category == null))) {
      setState(() => _shakeSplit++);
      return false;
    }
    // A transfer is saved from the account money leaves.
    final sign = _earned ? 1 : -1;
    final shares = <SplitShare>[
      if (splitting)
        for (final l in _lines)
          if (l.cents != 0) (categoryId: l.category!, amount: sign * l.cents),
    ];
    final payee = _transfer
        ? transferPayee(name(_from), name(_into))
        : storedPayee(
            _payee.text.trim(),
            was: _editing?.payee ?? _planned?.payee ?? '',
          );
    final amount = sign * cents;
    final repo = await ref.read(repositoryProvider.future);
    final schedules = _schedules;
    final input = TransactionInput(
      accountId: _from,
      date: dayKey(_date),
      amount: amount,
      payee: payee,
      memo: _memo.text.trim(),
      categoryId: !categorised
          ? null
          : splitting
          ? (shares.length == 1 ? shares.single.categoryId : null)
          : _category,
      inflow: categorised && !splitting && _earned && _category == null,
      cleared: !schedules && _cleared,
      transferAccountId: _into,
      split: shares.length > 1 ? shares : const [],
      flag: (color: _flag),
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
    _saved = savedLabel(
      _transfer ? _transferLabel(data) : payeeLabel(payee),
      _kind == _Kind.income ? cents : -cents,
      planned: schedules,
    );
    return true;
  }

  Future<void> _saveAndClose() async {
    if (await _save() && mounted) Navigator.of(context).pop();
  }

  Future<void> _saveAndNew() async {
    if (!await _save() || !mounted) return;
    setState(() {
      _kind = _Kind.out;
      _setAmount(0);
      _other = null;
      _payee.clear();
      _memo.clear();
      _category = null;
      _split = false;
      _fromRule = false;
      _flag = null;
      _cleared = false;
      _date = widget.planned ? _today.add(const Duration(days: 1)) : _today;
      _repeat = widget.planned ? Repeat.month : null;
    });
    _amountFocus.requestFocus();
  }

  Future<void> _delete() async {
    if (_planned case final planned?) {
      final confirmed = await confirmPanel(
        context,
        title: l10n.commonDeleteTransaction,
        text: l10n.scheduledDeleteText(
          planned.payee.isEmpty
              ? l10n.commonNoPayee
              : payeeLabel(planned.payee),
          formatCents(planned.amount),
        ),
        keep: l10n.transactionKeep,
        danger: true,
      );
      if (!confirmed) return;
      await (await ref.read(repositoryProvider.future))
          .deleteScheduled(planned);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final editing = _editing!;
    final confirmed = await confirmPanel(
      context,
      title: l10n.commonDeleteTransaction,
      text:
          (editing.transferId != null
          ? l10n.transactionDeleteTransferText
          : l10n.transactionDeleteText)(
            editing.payee.isEmpty
                ? l10n.commonNoPayee
                : payeeLabel(editing.payee),
            formatCents(editing.amount),
          ),
      keep: l10n.transactionKeep,
      danger: true,
    );
    if (!confirmed) return;
    await (await ref.read(repositoryProvider.future))
        .deleteTransaction(editing);
    if (mounted) Navigator.of(context).pop();
  }

  // What the form shows.

  /// What the category had and will have once this is saved, for an
  /// expense filed under a single category of the budget.
  ({int before, int after})? _impact(BudgetData data) {
    final category = _category;
    if (_kind != _Kind.out ||
        _isSplit ||
        _schedules ||
        category == null ||
        !_categorised(data)) {
      return null;
    }
    final month = budgetMonthOfDay(data, dayKey(_date));
    final line = lineOf(computeBudget(data, month), category);
    if (line == null || line.isCard) return null;
    var before = line.available;
    final old = _editing;
    if (old != null &&
        old.date != null &&
        !_tracked(data, old.accountId) &&
        budgetMonthOfDay(data, old.date!) == month) {
      before -= old.partFor(category)?.amount ?? 0;
    }
    return (before: before, after: before - _total);
  }

  String? _categoryValue(BudgetData data) {
    if (_isSplit) return l10n.transactionSplitValue(_lines.length);
    if (_earned && _category == null) {
      return l10n.commonLeftToAssign;
    }
    return data.categories.where((c) => c.id == _category).firstOrNull?.name;
  }

  String? _accountName(BudgetData data, String? id) =>
      data.accounts.where((a) => a.id == id).firstOrNull?.name;

  String get _title => _planned != null
      ? l10n.scheduledFormTitle
      : _schedules
      ? l10n.scheduledAdd
      : _editing == null
      ? l10n.commonNewTransaction
      : l10n.transactionEditTitle;

  String get _amountLabel => switch (_kind) {
    _Kind.out => l10n.transactionOut,
    _Kind.income => l10n.transactionIncome,
  };

  String get _sign => switch (_kind) {
    _Kind.out => '−',
    _Kind.income => '+',
  };

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    return switch (widget.layout) {
      _Layout.phone => _phone(context, data),
      _Layout.tablet => _tabletLayout(context, data),
      _Layout.desktop => _desktop(context, data),
    };
  }

  // Touch: phone and tablet.

  Widget _header(BuildContext context, {required bool tablet}) {
    final c = context.colors;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    // On a narrow phone the title shrinks to stay whole on its line, between
    // the two buttons.
    final title = Semantics(
      header: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: ios ? Alignment.center : Alignment.centerLeft,
        child: Text(
          _title,
          maxLines: 1,
          textAlign: ios ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: ios ? 17 : 20,
            fontWeight: FontWeight.w600,
            letterSpacing: ios ? 0 : -0.2,
          ),
        ),
      ),
    );
    Widget textButton(String label, VoidCallback onTap, {bool bold = false}) =>
        Tappable(
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: c.accentText,
              ),
            ),
          ),
        );
    return Container(
      height: tablet ? 64 : context.metrics.barHeight,
      margin: EdgeInsets.only(top: tablet ? 0 : 12),
      padding: EdgeInsets.fromLTRB(tablet ? 8 : 4, 0, 12, 0),
      decoration: tablet
          ? BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            )
          : null,
      child: Row(
        spacing: 4,
        children: [
          if (ios)
            textButton(l10n.commonCancel, () => Navigator.of(context).pop())
          else
            IconAction(
              icon: const PcIcon(PcIcons.x, size: 24),
              label: l10n.commonCancel,
              onTap: () => Navigator.of(context).pop(),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: ios ? 0 : 4),
              child: title,
            ),
          ),
          if (ios)
            textButton(l10n.commonSave, _saveAndClose, bold: true)
          else
            Semantics(
              button: true,
              child: Material(
                color: c.accent,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: _saveAndClose,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    alignment: Alignment.center,
                    child: Text(
                      l10n.commonSave,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: c.onAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The fields of a touch form, top to bottom.
  Widget _touchFields(BuildContext context, BudgetData data) {
    final c = context.colors;
    final categorised = _categorised(data);
    final impact = _impact(data);
    final padOpen = _tablet || _pad;
    final flagColorOf = _flag == null ? null : flagColor(c, _flag);
    bool active(_Sheet sheet) => _tablet && _sheet == sheet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Segmented(
          label: l10n.transactionKindGroup,
          choices: [for (final k in _Kind.values) k.label],
          selected: _kind.index,
          onPick: (i) => _setKind(_Kind.values[i]),
        ),
        AmountBox(
          label: _amountLabel,
          tape: _tape,
          sign: _sign,
          typing: padOpen && _target < 0,
          income: _kind == _Kind.income,
          shake: _shakeAmount,
          error: _error,
          onTap: () => _typeInto(-1),
        ),
        FormCard(
          children: [
            FieldRow(
              icon: _transfer ? PcIcons.swap : PcIcons.user,
              label: l10n.commonPayee,
              value: _payee.text.trim().isEmpty ? null : _payee.text.trim(),
              placeholder: l10n.transactionChoosePayee,
              active: active(_Sheet.payee),
              onTap: () => _open(_Sheet.payee),
            ),
            if (categorised)
              FieldRow(
                icon: PcIcons.tag,
                label: l10n.commonCategory,
                value: _categoryValue(data),
                placeholder: l10n.commonChooseCategory,
                tag: _fromRule && !_isSplit ? l10n.transactionFromRule : null,
                below: impact == null
                    ? null
                    : ImpactLine(before: impact.before, after: impact.after),
                active: active(_Sheet.category) && _sheetLine < 0,
                onTap: () => _open(_Sheet.category),
              ),
            if (categorised && _splittable && !_split)
              SplitButton(onTap: _splitFromForm),
            FieldRow(
              icon: PcIcons.accounts,
              label: l10n.commonAccount,
              value: _accountName(data, _account),
              placeholder: l10n.transactionChooseAccount,
              active: active(_Sheet.account),
              onTap: () => _open(_Sheet.account),
            ),
            FieldRow(
              icon: PcIcons.calendar,
              label: l10n.commonDate,
              value: TxnLabels.dateValue(_date, _today),
              placeholder: '',
              active: active(_Sheet.date),
              onTap: () => _open(_Sheet.date),
            ),
            if (_editing == null)
              FieldRow(
                icon: PcIcons.repeat,
                label: l10n.scheduledRepeat,
                value: repeatChoice(_repeat),
                placeholder: '',
                active: active(_Sheet.repeat),
                onTap: () => _open(_Sheet.repeat),
              ),
            FieldRow(
              icon: PcIcons.flag,
              label: l10n.commonFlag,
              value: _flag == null ? null : flagLabel(data, _flag!),
              placeholder: l10n.transactionNoFlag,
              dot: flagColorOf,
              active: active(_Sheet.flag),
              onTap: () => _open(_Sheet.flag),
            ),
          ],
        ),
        if (_isSplit && categorised) _touchSplit(context, data),
        FormCard(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                spacing: 12,
                children: [
                  PcIcon(PcIcons.note, color: c.textTertiary),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            l10n.commonNote,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textTertiary,
                            ),
                          ),
                        ),
                        Semantics(
                          label: l10n.commonNote,
                          child: TextField(
                            controller: _memo,
                            focusNode: _memoFocus,
                            textCapitalization: TextCapitalization.sentences,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(60),
                            ],
                            style: const TextStyle(fontSize: 15),
                            decoration: InputDecoration.collapsed(
                              hintText: l10n.transactionNoteHint,
                              hintStyle: TextStyle(color: c.textTertiary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!_schedules)
              Semantics(
                toggled: _cleared,
                child: Tappable(
                  radius: 0,
                  onTap: () => setState(() => _cleared = !_cleared),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        PcIcon(PcIcons.check, color: c.textTertiary),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                l10n.commonCleared,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                _cleared
                                    ? l10n.transactionClearedOn
                                    : l10n.transactionClearedOff,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TrackSwitch(on: _cleared),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_editing != null || _planned != null)
          Center(
            child: Tappable(
              onTap: _delete,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    PcIcon(PcIcons.trash, size: 18, color: c.bad),
                    Text(
                      l10n.transactionDeleteTransaction,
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
          ),
      ],
    );
  }

  Widget _touchSplit(BuildContext context, BudgetData data) {
    final c = context.colors;
    final m = context.metrics;
    final padOpen = _tablet || _pad;
    final names = {for (final cat in data.categories) cat.id: cat.name};
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(m.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              spacing: 8,
              children: [
                PcIcon(PcIcons.split, size: 16, color: c.textTertiary),
                CapsLabel(l10n.transactionSplit),
              ],
            ),
          ),
          for (final (i, line) in _lines.indexed)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: Tappable(
                      onTap: () => _open(_Sheet.category, line: i),
                      selected:
                          _tablet &&
                          _sheet == _Sheet.category &&
                          _sheetLine == i,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          names[line.category] ?? l10n.commonChooseCategory,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: line.category == null
                                ? c.accentText
                                : c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    label: l10n.transactionLineAmountOf(
                      names[line.category] ?? l10n.transactionThisLine,
                    ),
                    value: '${line.amount.text} ${moneyFormat.currency.symbol}',
                    button: true,
                    excludeSemantics: true,
                    child: Tappable(
                      onTap: () => _typeInto(i),
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 104,
                          minHeight: 40,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          color: c.background,
                          border: Border.all(
                            color: padOpen && _target == i ? c.accent : c.line,
                            width: padOpen && _target == i ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(m.radius),
                        ),
                        child: Amount.text(
                          '${line.amount.text.isEmpty ? formatCents(0, bare: true) : line.amount.text}'
                          '\u00A0${moneyFormat.currency.symbol}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ).amount,
                        ),
                      ),
                    ),
                  ),
                  IconAction(
                    icon: PcIcon(PcIcons.x, size: 16, color: c.textTertiary),
                    label: l10n.transactionRemoveLine,
                    onTap: () => _removeLine(i),
                  ),
                ],
              ),
            ),
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
            child: Row(
              children: [
                AddLineButton(onTap: _addLine),
                const Spacer(),
                RestChip(rest: _rest, shake: _shakeSplit, onTap: _fillRest),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _keypad({required bool tall}) => FormKeypad(
    onKey: _press,
    operator: _target < 0 ? _tape.operator : null,
    tall: tall,
  );

  Widget _phone(BuildContext context, BudgetData data) {
    final c = context.colors;
    return Column(
      children: [
        _header(context, tablet: false),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: _touchFields(context, data),
          ),
        ),
        Fold(
          open: _pad,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: _keypad(tall: false),
          ),
        ),
      ],
    );
  }

  Widget _tabletLayout(BuildContext context, BudgetData data) {
    final c = context.colors;
    final sheet = _sheet;
    return Column(
      children: [
        _header(context, tablet: true),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: _touchFields(context, data),
                      ),
                    ),
                    Container(
                      width: 300,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.surfaceMuted,
                        border: Border(left: BorderSide(color: c.line)),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: _keypad(tall: true),
                      ),
                    ),
                  ],
                ),
              ),
              if (sheet != null)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: 300,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey((sheet, _sheetLine)),
                    tween: Tween(begin: 1, end: 0),
                    duration: const Duration(milliseconds: 240),
                    curve: peculeCurve,
                    builder: (context, t, child) => FractionalTranslation(
                      translation: Offset(t * 0.3, 0),
                      child: Opacity(opacity: 1 - t, child: child),
                    ),
                    child: Material(
                      color: c.surface,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(left: BorderSide(color: c.line)),
                        ),
                        child: PickerFrame(
                          title: _sheetTitle(sheet, _sheetLine),
                          onClose: _closeSheet,
                          child: _picker(sheet, _sheetLine, _closeSheet),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // Desktop.

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (!_payeeOpen) return KeyEventResult.ignored;
      _showPayees(false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_payeeOpen) {
        _showPayees(false);
      } else {
        _saveAndClose();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _desktop(BuildContext context, BudgetData data) {
    final c = context.colors;
    final m = context.metrics;
    final categorised = _categorised(data);
    final impact = _impact(data);
    final editing = _editing != null || _planned != null;

    final amount = _DeskField(
      label: _amountLabel,
      error: _error,
      child: Shake(
        count: _shakeAmount,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(
              color: _error == l10n.transactionNeedAmount ? c.bad : c.line,
            ),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: Row(
            spacing: 6,
            children: [
              ExcludeSemantics(
                child: Text(
                  _sign,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _kind == _Kind.income ? c.ok : c.text,
                  ).amount,
                ),
              ),
              Expanded(
                child: Semantics(
                  label: _amountLabel,
                  child: TextField(
                    controller: _amount,
                    focusNode: _amountFocus,
                    autofocus: !editing,
                    onChanged: (_) => setState(() {
                      if (_error == l10n.transactionNeedAmount) _error = null;
                    }),
                    inputFormatters: [_AmountFormatter()],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: _kind == _Kind.income ? c.ok : c.text,
                    ).amount,
                    decoration: InputDecoration.collapsed(
                      hintText: '0${moneyFormat.style.decimal}00',
                      hintStyle: TextStyle(color: c.textTertiary),
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  moneyFormat.currency.symbol,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.textTertiary,
                  ).amount,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final payees = knownPayees(data);
    final typed = _payee.text.trim();
    final shown = matchingPayees(payees, typed, 6);
    final accounts = transferAccounts(
      data,
      from: _account,
      income: _kind == _Kind.income,
      query: typed,
      keep: _other,
    );
    final canCreate =
        typed.isNotEmpty && !_transfer && !isKnownPayee(payees, typed);
    final payee = _DeskField(
      label: l10n.commonPayee,
      child: LayoutBuilder(
        builder: (context, box) {
          _payeeWidth = box.maxWidth;
          return OverlayPortal(
            controller: _payeeDrop,
            overlayChildBuilder: (_) => _payeeDropdown(
              context,
              data,
              accounts,
              shown,
              canCreate ? typed : null,
            ),
            child: CompositedTransformTarget(
              link: _payeeLink,
              child: Semantics(
                label: l10n.commonPayee,
                child: TextField(
                  controller: _payee,
                  focusNode: _payeeFocus,
                  onChanged: (text) {
                    _fromRule = false;
                    _other = transferNamed(
                      data,
                      text,
                      from: _account,
                      income: _kind == _Kind.income,
                    );
                    _showPayees(true);
                  },
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [LengthLimitingTextInputFormatter(60)],
                  style: _deskText,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: _deskDecoration(
                    context,
                    l10n.transactionPayeeHint,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    final offersSplit = _splittable && !_split;
    final category = _DeskField(
      label: l10n.commonCategory,
      tag: _fromRule && !_isSplit ? l10n.transactionFromRule : null,
      below: impact == null && !offersSplit
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (impact != null)
                  ImpactLine(before: impact.before, after: impact.after),
                if (offersSplit)
                  SplitButton(onTap: _splitFromForm, dense: true),
              ],
            ),
      child: _SelectBox(
        label: l10n.commonCategory,
        value: _categoryValue(data),
        placeholder: l10n.commonChooseCategory,
        focusNode: _categoryFocus,
        onTap: () => _open(_Sheet.category),
      ),
    );

    Widget select(_Sheet sheet, String label, String? value) => _DeskField(
      label: label,
      child: _SelectBox(
        label: label,
        value: value,
        placeholder: l10n.transactionChooseAccount,
        onTap: () => _open(sheet),
      ),
    );
    final account = select(
      _Sheet.account,
      l10n.commonAccount,
      _accountName(data, _account),
    );
    final repeat = _editing == null
        ? select(_Sheet.repeat, l10n.scheduledRepeat, repeatChoice(_repeat))
        : null;

    final today = _today;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    Widget arrow(String icon, String label, VoidCallback? onTap) => Tappable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: m.controlHeight,
        height: m.controlHeight,
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Center(
          child: PcIcon(
            icon,
            size: 16,
            color: onTap == null ? c.textTertiary : c.textSecondary,
          ),
        ),
      ),
    );
    final date = _DeskField(
      label: l10n.commonDate,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          arrow(
            PcIcons.chevL,
            l10n.transactionPreviousDay,
            () => setState(
              () => _date = DateTime(_date.year, _date.month, _date.day - 1),
            ),
          ),
          Tappable(
            onTap: () => _open(_Sheet.date),
            semanticLabel: '${l10n.commonDate}, ${longDate(_date)}',
            child: Container(
              height: m.controlHeight,
              constraints: const BoxConstraints(minWidth: 132),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  PcIcon(PcIcons.calendar, size: 16, color: c.textTertiary),
                  ExcludeSemantics(
                    child: Text(
                      TxnLabels.dateLong(_date, today),
                      style: const TextStyle(fontSize: 13.5).amount,
                    ),
                  ),
                ],
              ),
            ),
          ),
          arrow(
            PcIcons.chevR,
            l10n.transactionNextDay,
            _futureAllowed || _date.isBefore(today)
                ? () => setState(
                    () => _date = DateTime(
                      _date.year,
                      _date.month,
                      _date.day + 1,
                    ),
                  )
                : null,
          ),
          for (final (day, label) in [
            (today, l10n.commonToday),
            (yesterday, l10n.transactionYesterday),
          ])
            DayChip(
              label: label,
              dense: true,
              selected: _date == day,
              onTap: () => setState(() => _date = day),
            ),
          if (_date.isAfter(today))
            Text(
              l10n.scheduledFuture,
              style: TextStyle(fontSize: 12.5, color: c.info),
            ),
        ],
      ),
    );

    final flag = _DeskField(
      label: l10n.commonFlag,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final color in flagColors)
            Tappable(
              selected: _flag == color,
              semanticLabel: flagLabel(data, color),
              onTap: () =>
                  setState(() => _flag = _flag == color ? null : color),
              child: Container(
                width: m.controlHeight,
                height: m.controlHeight,
                decoration: BoxDecoration(
                  color: _flag == color ? c.accentSoft : null,
                  border: Border.all(
                    color: _flag == color ? c.accent : c.line,
                    width: _flag == color ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(m.radius),
                ),
                child: Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: flagColor(c, color),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: ExcludeSemantics(
              child: Text(
                _flag == null
                    ? l10n.transactionNoFlag
                    : flagLabel(data, _flag!),
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );

    final note = _DeskField(
      label: l10n.commonNote,
      child: Semantics(
        label: l10n.commonNote,
        child: TextField(
          controller: _memo,
          focusNode: _memoFocus,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          style: _deskText,
          textAlignVertical: TextAlignVertical.center,
          decoration: _deskDecoration(context, l10n.transactionNoteHint),
        ),
      ),
    );

    final cleared = _schedules
        ? null
        : Semantics(
            checked: _cleared,
            label: l10n.commonCleared,
            excludeSemantics: true,
            child: Tappable(
              onTap: () => setState(() => _cleared = !_cleared),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  spacing: 8,
                  children: [
                    SizedBox.square(
                      dimension: 16,
                      child: Checkbox(
                        value: _cleared,
                        onChanged: (v) => setState(() => _cleared = v!),
                        activeColor: c.accent,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    Text(
                      l10n.commonCleared,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    Flexible(
                      child: Text(
                        _cleared
                            ? l10n.transactionClearedOn
                            : l10n.transactionClearedOff,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [amount, payee, if (categorised) category],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: account),
            if (repeat != null) Expanded(child: repeat),
          ],
        ),
        date,
        flag,
        note,
        ?cleared,
      ],
    );

    return Focus(
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      _title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 264,
                  child: Segmented(
                    label: l10n.transactionKindGroup,
                    dense: true,
                    choices: [for (final k in _Kind.values) k.label],
                    selected: _kind.index,
                    onPick: (i) => _setKind(_Kind.values[i]),
                  ),
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.x),
                  label: l10n.commonClose,
                  size: m.controlHeight,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    child: LayoutBuilder(
                      builder: (context, box) => box.maxWidth < 560
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 14,
                              children: [left, right],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 20,
                              children: [
                                Expanded(child: left),
                                Expanded(child: right),
                              ],
                            ),
                    ),
                  ),
                  if (_isSplit && categorised) _desktopSplit(context, data),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: c.background,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _saved == null
                      ? const SizedBox(height: 20)
                      : Row(
                          spacing: 6,
                          children: [
                            PcIcon(PcIcons.check, size: 16, color: c.ok),
                            Flexible(
                              child: Amount.text(
                                _saved!,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: c.ok,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                if (editing)
                  _DeskButton(
                    label: l10n.commonDelete,
                    style: _DeskStyle.danger,
                    onTap: _delete,
                  ),
                _DeskButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
                if (!editing)
                  _DeskButton(
                    label: l10n.transactionSaveAndNew,
                    onTap: _saveAndNew,
                  ),
                _DeskButton(
                  label: l10n.commonSave,
                  style: _DeskStyle.primary,
                  onTap: _saveAndClose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _payeeDropdown(
    BuildContext context,
    BudgetData data,
    List<AccountRow> accounts,
    List<PayeeEntry> shown,
    String? create,
  ) {
    final c = context.colors;
    final m = context.metrics;
    if (accounts.isEmpty && shown.isEmpty && create == null) {
      return const SizedBox.shrink();
    }
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: CapsLabel(text),
    );
    return CompositedTransformFollower(
      link: _payeeLink,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, 4),
      child: Align(
        alignment: Alignment.topLeft,
        child: TextFieldTapRegion(
          child: Container(
            width: _payeeWidth,
            constraints: const BoxConstraints(maxHeight: 360),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(m.radius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A14201C),
                  blurRadius: 28,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  if (accounts.isNotEmpty) ...[
                    heading(l10n.transactionTransfers),
                    for (final a in accounts)
                      Tappable(
                        radius: 6,
                        selected: a.id == _other,
                        onTap: () => _pickTransfer(a.id),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 32),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: a.id == _other ? c.accentSoft : null,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            spacing: 8,
                            children: [
                              PcIcon(
                                PcIcons.swap,
                                size: 16,
                                color: c.textTertiary,
                              ),
                              Expanded(
                                child: Text(
                                  transferChoice(
                                    a.name,
                                    income: _kind == _Kind.income,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (shown.isNotEmpty) heading(l10n.transactionPayeeGroup),
                  ],
                  for (final p in shown)
                    Tappable(
                      radius: 6,
                      selected: p.label == _payee.text.trim(),
                      onTap: () => _pickPayee(p.name),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: p.label == _payee.text.trim()
                              ? c.accentSoft
                              : null,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          spacing: 10,
                          children: [
                            Expanded(
                              child: Text(
                                p.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: p.label == _payee.text.trim()
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: p.label == _payee.text.trim()
                                      ? c.accentText
                                      : c.text,
                                ),
                              ),
                            ),
                            if (payeeHint(data, p) case final hint?)
                              Text(
                                hint,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textTertiary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (create != null)
                    Tappable(
                      radius: 6,
                      onTap: () => _pickPayee(create),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          spacing: 8,
                          children: [
                            PcIcon(PcIcons.plus, size: 16, color: c.accentText),
                            Expanded(
                              child: Text(
                                l10n.transactionCreatePayee(create),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.accentText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopSplit(BuildContext context, BudgetData data) {
    final c = context.colors;
    final m = context.metrics;
    final names = {for (final cat in data.categories) cat.id: cat.name};
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(m.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, line) in _lines.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _SelectBox(
                      label: l10n.transactionLineCategory,
                      value: names[line.category],
                      placeholder: l10n.commonChooseCategory,
                      onTap: () => _open(_Sheet.category, line: i),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: Semantics(
                      label: l10n.transactionLineAmount,
                      child: TextField(
                        controller: line.amount,
                        onChanged: (_) => setState(() {}),
                        inputFormatters: [_AmountFormatter()],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.right,
                        style: _deskText.amount,
                        textAlignVertical: TextAlignVertical.center,
                        decoration: _deskDecoration(
                          context,
                          '0${moneyFormat.style.decimal}00',
                        ),
                      ),
                    ),
                  ),
                  IconAction(
                    icon: PcIcon(PcIcons.x, size: 16, color: c.textTertiary),
                    label: l10n.transactionRemoveLine,
                    size: m.controlHeight,
                    onTap: () => _removeLine(i),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                AddLineButton(onTap: _addLine, dense: true),
                const Spacer(),
                RestChip(
                  rest: _rest,
                  shake: _shakeSplit,
                  dense: true,
                  onTap: _fillRest,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The text of a desktop field, on a line of a set height so the field
/// comes out as tall as the controls beside it.
const _deskText = TextStyle(fontSize: 13.5, height: _deskLine / 13.5);
const _deskLine = 18.0;

InputDecoration _deskDecoration(BuildContext context, String hint) {
  // The decorator takes the visual density's adjustment off the padding:
  // given back here, the field is exactly as tall as the controls.
  final density = Theme.of(context).visualDensity.baseSizeAdjustment.dy;
  return fieldDecoration(context, hint: hint).copyWith(
    contentPadding: EdgeInsets.symmetric(
      horizontal: 10,
      vertical: (context.metrics.controlHeight - _deskLine - density) / 2,
    ),
  );
}

/// A field of the desktop form: its label above it, what it does below.
class _DeskField extends StatelessWidget {
  const _DeskField({
    required this.label,
    required this.child,
    this.tag,
    this.below,
    this.error,
  });

  final String label;
  final Widget child;
  final String? tag;
  final Widget? below;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 5,
      children: [
        Row(
          spacing: 8,
          children: [
            ExcludeSemantics(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ),
            if (tag case final text?) InfoTag(text, dense: true),
          ],
        ),
        child,
        ?below,
        if (error case final text?)
          Text(text, style: TextStyle(fontSize: 12.5, color: c.bad)),
      ],
    );
  }
}

/// A desktop field whose value is chosen in a picker.
class _SelectBox extends StatelessWidget {
  const _SelectBox({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.focusNode,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Semantics(
      label: label,
      value: value,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: c.line),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: InkWell(
          focusNode: focusNode,
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radius),
          focusColor: c.accentSoft,
          hoverColor: c.surfaceMuted.withValues(alpha: 0.6),
          child: Container(
            height: m.controlHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: value == null ? c.textTertiary : c.text,
                    ),
                  ),
                ),
                PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _DeskStyle { plain, primary, danger }

class _DeskButton extends StatelessWidget {
  const _DeskButton({
    required this.label,
    required this.onTap,
    this.style = _DeskStyle.plain,
  });

  final String label;
  final VoidCallback onTap;
  final _DeskStyle style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final radius = BorderRadius.circular(m.radius);
    return Semantics(
      button: true,
      child: Material(
        color: switch (style) {
          _DeskStyle.primary => c.accent,
          _DeskStyle.plain => c.surface,
          _DeskStyle.danger => Colors.transparent,
        },
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: style == _DeskStyle.plain
              ? BorderSide(color: c.line)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            height: m.controlHeight,
            padding: EdgeInsets.symmetric(
              horizontal: style == _DeskStyle.primary ? 16 : 12,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: switch (style) {
                  _DeskStyle.primary => c.onAccent,
                  _DeskStyle.plain => c.text,
                  _DeskStyle.danger => c.bad,
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
