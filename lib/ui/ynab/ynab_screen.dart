import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../budget/account_types.dart';
import '../../budget/budget_math.dart';
import '../../budget/stored_names.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart';
import '../../import/ynab.dart';
import '../../import/ynab_api.dart';
import '../../import/ynab_takeover.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../bank/bank_link.dart';
import '../flow.dart';
import '../icons.dart';
import '../import/import_screen.dart' show PickedStatement;
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

part 'ynab_steps.dart';

Future<List<PickedStatement>> _pickFiles() async {
  final desktop =
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;
  final files = await openFiles(
    acceptedTypeGroups: [
      // Phones filter by MIME type, and TSV has none they agree on.
      if (desktop)
        XTypeGroup(
          label: l10n.ynabFileTypes,
          extensions: const ['zip', 'csv', 'tsv'],
        ),
    ],
  );
  return [for (final f in files) (name: f.name, bytes: await f.readAsBytes())];
}

/// Overridden in tests, which cannot open the system's file dialog.
final ynabFilesPickerProvider =
    Provider<Future<List<PickedStatement>> Function()>((ref) => _pickFiles);

/// Overridden in tests, which do not reach YNAB.
final ynabFetchProvider = Provider<YnabFetch>((ref) => ynabHttpGet);

enum _Step { source, content, check, done }

/// From this width of the wide layout, the header names every step.
const _stepNamesFrom = 920.0;

/// From this width of the wide layout, the summary stands beside the step.
const _summaryFrom = 840.0;

/// From this width of a step, an account fits on one line and the figures
/// read stand four in a row.
const _roomyFrom = 520.0;

/// Below this width of a step, an account name in the balance check takes
/// a line of its own, above its amounts.
const _narrowBelow = 340.0;

/// Takes over a YNAB plan, from its export file or through the API, in four
/// steps: where from, what was read, a check of the balances, and the
/// budget written as one action that undo reverts.
class YnabScreen extends ConsumerStatefulWidget {
  const YnabScreen({
    super.key,
    required this.wide,
    required this.onExit,
    required this.onOpenBudget,
    this.onOpenBank,
    this.onOpenDevices,
    this.setup = false,
    this.files = const [],
  });

  final bool wide;

  /// Opened from the first-launch setup: no navigation around it.
  final bool setup;

  /// The files of an export, when they were already picked.
  final List<PickedStatement> files;
  final VoidCallback onExit;
  final VoidCallback onOpenBudget;
  final VoidCallback? onOpenBank;
  final VoidCallback? onOpenDevices;

  @override
  ConsumerState<YnabScreen> createState() => _YnabScreenState();
}

typedef _Done = ({
  int accounts,
  int categories,
  int operations,
  bool match,

  /// Bank accounts that lead to an account taken over; null without a bank.
  int? linked,
});

class _YnabScreenState extends ConsumerState<YnabScreen> {
  var _step = _Step.source;
  var _source = YnabSource.file;

  List<PickedStatement>? _files;
  YnabPlan? _filePlan;

  /// Why the files given are not a plan, as told to the user.
  String? _fileProblem;

  final _token = TextEditingController();
  var _tokenBusy = false;
  List<YnabPlanSummary>? _plans;
  String? _planId;
  YnabApiProblem? _apiProblem;
  YnabPlan? _apiPlan;

  var _choices = const YnabChoices();

  /// The account of the plan the user chose for a bank account, or none, by
  /// the id of its link.
  final _linked = <String, String?>{};
  final _name = TextEditingController();
  var _reading = false;
  var _writing = false;
  var _failed = false;
  _Done? _done;

  ({YnabPlan plan, YnabChoices choices, BudgetData data})? _preview;

  @override
  void initState() {
    super.initState();
    if (widget.files.isNotEmpty) _read(widget.files);
  }

  @override
  void dispose() {
    _token.dispose();
    _name.dispose();
    super.dispose();
  }

  YnabPlan? get _plan => _source == YnabSource.file ? _filePlan : _apiPlan;

  bool get _busy => _reading || _writing || _tokenBusy;

  DateTime get _today => ref.read(todayProvider);

  /// The budget the plan becomes, computed again only when the choices
  /// change: ids are counted so that accounts come out in the plan's order.
  BudgetData _budget(YnabPlan plan) {
    final held = _preview;
    if (held != null &&
        identical(held.plan, plan) &&
        identical(held.choices, _choices)) {
      return held.data;
    }
    var n = 0;
    final data = ynabBudget(
      plan,
      _choices,
      today: _today,
      newId: () => 'p${n++}',
    );
    _preview = (plan: plan, choices: _choices, data: data);
    return data;
  }

  /// The plan the choices and the name were made for.
  YnabPlan? _used;

  void _usePlan(YnabPlan plan) {
    _used = plan;
    _choices = const YnabChoices();
    _linked.clear();
    _name.text = plan.name;
  }

  /// The account of [plan] each bank account of the budget will lead to, by
  /// the id of its link: the one chosen, else the one it most likely is.
  Map<String, String?> _linkTargets(YnabPlan plan, BudgetData? data) {
    if (data == null) return const {};
    final open = [
      for (final a in plan.accounts)
        if (!a.closed && !_choices.off.contains(a.id))
          (id: a.id, name: a.name, balance: a.balance),
    ];
    final ids = {for (final a in open) a.id};
    final names = {for (final a in data.accounts) a.id: a.name};
    final balances = accountBalances(data);
    final targets = {
      for (final MapEntry(:key, :value) in _linked.entries)
        key: ids.contains(value) ? value : null,
    };
    for (final (link, _) in bankAccountsOf(data)) {
      if (targets.containsKey(link.id)) continue;
      targets[link.id] = likelyAccount(
        [
          for (final a in open)
            if (!targets.containsValue(a.id)) a,
        ],
        names: [link.name, ?names[link.accountId]],
        balance: balances[link.accountId],
      );
    }
    return targets;
  }

  Future<void> _pick() async {
    final files = await ref.read(ynabFilesPickerProvider)();
    if (files.isEmpty || !mounted) return;
    setState(() => _read(files));
  }

  void _read(List<PickedStatement> files) {
    _files = files;
    _fileProblem = null;
    _filePlan = null;
    try {
      _filePlan = readYnabExport([
        for (final f in files) (name: f.name, bytes: f.bytes),
      ]);
    } on YnabFileException catch (e) {
      _fileProblem = switch (e.problem) {
        YnabFileProblem.notYnab => l10n.ynabNotYnab,
        YnabFileProblem.noRegister => l10n.ynabNoRegister,
        YnabFileProblem.noPlan => l10n.ynabNoPlan,
        YnabFileProblem.badArchive => l10n.ynabBadArchive,
      };
    }
  }

  void _dropFiles() => setState(() {
    _files = null;
    _filePlan = null;
    _fileProblem = null;
  });

  Future<void> _readPlans() async {
    if (_token.text.trim().isEmpty || _tokenBusy) return;
    setState(() {
      _tokenBusy = true;
      _apiProblem = null;
      _plans = null;
      _apiPlan = null;
    });
    try {
      final plans = await YnabApi(
        ref.read(ynabFetchProvider),
        _token.text,
      ).plans();
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _planId = plans.firstOrNull?.id;
      });
    } on YnabApiException catch (e) {
      if (mounted) setState(() => _apiProblem = e.problem);
    } finally {
      if (mounted) setState(() => _tokenBusy = false);
    }
  }

  bool get _canNext {
    final plan = _plan;
    return switch (_step) {
      _Step.source =>
        _source == YnabSource.file ? _filePlan != null : _planId != null,
      _Step.content =>
        plan != null && plan.accounts.any((a) => !_choices.off.contains(a.id)),
      _Step.check => _name.text.trim().isNotEmpty,
      _Step.done => false,
    };
  }

  Future<void> _next() async {
    if (!_canNext || _busy) return;
    switch (_step) {
      case _Step.source when _source == YnabSource.file:
        if (!identical(_used, _filePlan)) _usePlan(_filePlan!);
        setState(() => _step = _Step.content);
      // Read once per plan chosen: a token allows 200 requests an hour.
      case _Step.source when _apiPlan != null:
        if (!identical(_used, _apiPlan)) _usePlan(_apiPlan!);
        setState(() => _step = _Step.content);
      case _Step.source:
        setState(() {
          _reading = true;
          _apiProblem = null;
        });
        try {
          final plan = await YnabApi(
            ref.read(ynabFetchProvider),
            _token.text,
          ).plan(_planId!, current: Month.of(_today));
          if (!mounted) return;
          setState(() {
            _apiPlan = plan;
            _usePlan(plan);
            _step = _Step.content;
          });
        } on YnabApiException catch (e) {
          if (mounted) setState(() => _apiProblem = e.problem);
        } finally {
          if (mounted) setState(() => _reading = false);
        }
      case _Step.content:
        setState(() => _step = _Step.check);
      case _Step.check:
        await _write();
      case _Step.done:
    }
  }

  Future<void> _write() async {
    final plan = _plan!;
    final preview = _budget(plan);
    final check = _check(plan, _choices, preview, _today);
    final held = ref.read(budgetDataProvider).value;
    setState(() {
      _writing = true;
      _failed = false;
    });
    try {
      const uuid = Uuid();
      final data = ynabBudget(plan, _choices, today: _today, newId: uuid.v4);
      final repo = await ref.read(repositoryProvider.future);
      final targets = _linkTargets(plan, held);
      // The budget lists the accounts kept in the order of the plan.
      final accounts = {
        for (final (i, a)
            in plan.accounts.where((a) => !_choices.off.contains(a.id)).indexed)
          a.id: data.accounts[i].id,
      };
      final links = <String, LinkRead>{
        for (final MapEntry(key: link, value: target) in targets.entries)
          if (accounts[target] case final account?)
            link: (
              since: linkStart(account, data.transactions, _today),
              account: account,
            ),
      };
      await repo.takeOver(data, name: _name.text.trim(), links: links);
      if (!mounted) return;
      setState(() {
        _done = (
          accounts: data.accounts.length,
          categories: data.categories.length,
          operations: _countFrom(plan, _choices, _today),
          match: check.differ == 0,
          linked: targets.isEmpty ? null : links.length,
        );
        _step = _Step.done;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  void _back() {
    if (_busy) return;
    final index = _Step.values.indexOf(_step);
    if (index == 0 || _step == _Step.done) return widget.onExit();
    setState(() => _step = _Step.values[index - 1]);
  }

  void _useToken() => setState(() {
    _source = YnabSource.api;
    _step = _Step.source;
  });

  void _setChoices(YnabChoices choices) => setState(() => _choices = choices);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final wide = widget.wide;
    final data = ref.watch(budgetDataProvider).value;
    final plan = _plan;
    final index = _step.index;
    final preview = plan == null || _step == _Step.source
        ? null
        : _budget(plan);
    final kept = plan == null
        ? 0
        : plan.accounts.where((a) => !_choices.off.contains(a.id)).length;
    final operations = plan == null
        ? 0
        : _countFrom(plan, _choices, ref.watch(todayProvider));
    final replaces =
        data != null &&
        (data.accounts.any((a) => !a.deleted) ||
            data.groups.any((g) => !g.deleted));

    Widget content(double width) => switch (_step) {
      _Step.source => _SourceStep(
        source: _source,
        files: _files,
        plan: _filePlan,
        problem: _fileProblem,
        token: _token,
        tokenBusy: _tokenBusy,
        plans: _plans,
        planId: _planId,
        apiProblem: _apiProblem,
        onSource: (s) => setState(() => _source = s),
        onPick: _pick,
        onDrop: _dropFiles,
        onToken: () => setState(() {
          _plans = null;
          _planId = null;
          _apiPlan = null;
          _apiProblem = null;
        }),
        onReadPlans: _readPlans,
        onPlan: (id) => setState(() {
          _planId = id;
          _apiPlan = null;
        }),
      ),
      _Step.content => _ContentStep(
        plan: plan!,
        choices: _choices,
        roomy: width >= _roomyFrom,
        banks: data == null ? const [] : bankAccountsOf(data),
        targets: _linkTargets(plan, data),
        onChoices: _setChoices,
        onLink: (link, account) => setState(() => _linked[link] = account),
      ),
      _Step.check => _CheckStep(
        plan: plan!,
        choices: _choices,
        budget: preview!,
        check: _check(plan, _choices, preview, ref.watch(todayProvider)),
        today: ref.watch(todayProvider),
        roomy: width >= _roomyFrom,
        narrow: width < _narrowBelow,
        name: _name,
        replaces: replaces,
        failed: _failed,
        onName: () => setState(() {}),
        onChoices: _setChoices,
        onUseToken: _useToken,
      ),
      _Step.done => _DoneStep(
        done: _done!,
        extras: plan?.source == YnabSource.api
            ? (plan!.goals, plan.scheduled.length)
            : null,
        onOpenBudget: widget.onOpenBudget,
        onOpenBank: widget.onOpenBank,
        onOpenDevices: widget.onOpenDevices,
      ),
    };

    final body = SingleChildScrollView(
      // Each step starts at its top.
      key: ValueKey(_step),
      padding: wide
          ? const EdgeInsets.fromLTRB(28, 24, 28, 28)
          : const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Align(
        alignment: _step == _Step.done
            ? Alignment.topCenter
            : Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 600 : double.infinity),
          child: LayoutBuilder(
            builder: (context, box) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: peculeCurve,
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: content(box.maxWidth),
              ),
            ),
          ),
        ),
      ),
    );

    final sourceName = _source == YnabSource.file
        ? l10n.ynabFileSource
        : l10n.ynabTokenSource;
    final opsText = l10n.ynabOperations(operations);
    final bar = _step == _Step.done
        ? null
        : Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 20 : 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    if (wide)
                      Expanded(
                        child: Text(
                          _writing
                              ? l10n.ynabWriting
                              : _reading
                              ? l10n.ynabReadingContent
                              : plan == null
                              ? sourceName
                              : l10n.ynabBarText(sourceName, kept, opsText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: 110,
                      child: SecondaryButton(
                        label: index == 0 ? l10n.commonCancel : l10n.commonBack,
                        onTap: _busy ? null : _back,
                      ),
                    ),
                    _expanded(
                      !wide,
                      SizedBox(
                        width: wide ? 200 : null,
                        child: PrimaryButton(
                          busy: _reading || _writing,
                          label: _writing
                              ? (wide
                                    ? l10n.ynabTakingOver
                                    : l10n.ynabTakingOverShort)
                              : _reading
                              ? l10n.ynabReading
                              : switch (_step) {
                                  _Step.source => l10n.ynabReadContent,
                                  _Step.check => l10n.ynabTakeOver,
                                  _ => l10n.commonContinue,
                                },
                          onTap: _canNext && !_busy ? _next : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_writing)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: -1,
                  child: SizedBox(height: 3, child: LinearProgressIndicator()),
                ),
            ],
          );

    final Widget screen;
    if (wide) {
      final first = plan == null ? null : _firstMonth(plan);
      final cut = firstKept(_choices.range, _today);
      final today = _today;
      screen = LayoutBuilder(
        builder: (context, box) => Column(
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
                spacing: 24,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.commonYnabBudget,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Expanded(
                    child: box.maxWidth >= _stepNamesFrom
                        ? Row(
                            spacing: 10,
                            children: [
                              for (final (i, label) in Ynab.steps.indexed) ...[
                                if (i > 0)
                                  Container(
                                    width: 28,
                                    height: 1,
                                    color: c.line,
                                  ),
                                StepDot(
                                  number: i + 1,
                                  label: label,
                                  past: i < index,
                                  current: i == index,
                                ),
                              ],
                            ],
                          )
                        : Text(
                            Ynab.stepLine(index),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                  ),
                  SizedBox(
                    width: 96,
                    height: m.controlHeight + 4,
                    child: SecondaryButton(
                      label: l10n.commonClose,
                      onTap: _busy ? null : widget.onExit,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: body),
                  if (_step != _Step.done && box.maxWidth >= _summaryFrom)
                    FlowSummary(
                      rows: [
                        (l10n.ynabSource, sourceName),
                        (
                          l10n.ynabPlan,
                          plan?.name ??
                              (_source == YnabSource.api
                                  ? _plans
                                        ?.where((p) => p.id == _planId)
                                        .firstOrNull
                                        ?.name
                                  : null) ??
                              l10n.ynabToChoose,
                        ),
                        (
                          l10n.commonPeriod,
                          switch (cut) {
                            _ when _choices.range == YnabRange.balances =>
                              l10n.ynabBalancesOn(dayMonthYear(today)),
                            final from? =>
                              '${_monthShort(from)} – ${_monthShort(Month.of(today))}',
                            null when first != null =>
                              '${_monthShort(first)} – ${_monthShort(Month.of(today))}',
                            null => '—',
                          },
                        ),
                        (
                          l10n.commonAccounts,
                          plan == null
                              ? '—'
                              : l10n.ynabAccountsOf(kept, plan.accounts.length),
                        ),
                        (l10n.commonTransactions, plan == null ? '—' : opsText),
                        (
                          l10n.ynabDestination,
                          replaces
                              ? l10n.ynabReplacesBudget
                              : l10n.commonNewBudget,
                        ),
                      ],
                      next: switch (_step) {
                        _Step.source => l10n.ynabNextSource,
                        _Step.content => l10n.ynabNextContent,
                        _ => l10n.ynabNextCheck,
                      },
                    ),
                ],
              ),
            ),
            ?bar,
          ],
        ),
      );
    } else {
      screen = SafeArea(
        bottom: widget.setup,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: m.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.only(left: 4, right: 16),
              child: Row(
                spacing: 4,
                children: [
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: l10n.ynabExit,
                    onTap: _busy ? null : widget.onExit,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.ynabTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    Ynab.stepLine(index),
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                  Row(
                    spacing: 4,
                    children: [
                      for (final i in Ynab.steps.indexed.map((e) => e.$1))
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= index ? c.accent : c.line,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: body),
            ?bar,
          ],
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: widget.setup
          ? Scaffold(backgroundColor: c.background, body: screen)
          : screen,
    );
  }
}

Widget _expanded(bool expand, Widget child) =>
    expand ? Expanded(child: child) : child;

String _monthShort(Month month) =>
    '${shortMonth(DateTime(month.year, month.month))} ${month.year}';

/// The first month the plan has anything in.
Month? _firstMonth(YnabPlan plan) {
  String? first;
  for (final t in plan.transactions) {
    if (first == null || t.date.compareTo(first) < 0) first = t.date;
  }
  for (final (_, month) in plan.assignments.keys) {
    if (first == null || month.compareTo(first) < 0) first = month;
  }
  return first == null ? null : Month.parse(first);
}

/// How many lines of [plan] the accounts and the range of [choices] keep.
int _countFrom(YnabPlan plan, YnabChoices choices, DateTime today) {
  final first = firstKept(choices.range, today);
  final start = first == null ? '' : '${first.key}-01';
  return plan.transactions
      .where(
        (t) =>
            !choices.off.contains(t.accountId) && t.date.compareTo(start) >= 0,
      )
      .length;
}

typedef _Check = ({
  List<(String name, int ynab, int pecule)> accounts,
  int? ynabToAssign,
  int toAssign,
  int differ,
});

_Check _check(
  YnabPlan plan,
  YnabChoices choices,
  BudgetData budget,
  DateTime today,
) {
  final balances = accountBalances(budget);
  // The budget lists the accounts kept in the order of the plan.
  final kept = [
    for (final a in plan.accounts)
      if (!choices.off.contains(a.id)) a,
  ];
  final accounts = [
    for (final (i, a) in kept.indexed)
      (a.name, a.balance, balances[budget.accounts[i].id] ?? 0),
  ];
  // YNAB gives what is left before the later months take their share.
  final toAssign = computeBudget(budget, Month.of(today)).unassigned;
  final differ =
      accounts.where((a) => a.$2 != a.$3).length +
      (plan.toAssign != null && plan.toAssign != toAssign ? 1 : 0);
  return (
    accounts: accounts,
    ynabToAssign: plan.toAssign,
    toAssign: toAssign,
    differ: differ,
  );
}
