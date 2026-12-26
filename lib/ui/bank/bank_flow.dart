import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/bank_return.dart';
import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../import/bank_api.dart';
import '../../import/bank_sync.dart';
import '../../import/statement.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/accounts_screen.dart' show accountType;
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/day_picker.dart';
import '../widgets.dart';
import 'bank_widgets.dart';

enum _Step { pick, consent, map, done }

/// The consent a connection asks for: what the bank allows, and never more
/// than this.
const maxConsentDays = 180;

/// Connects a bank in four steps: the bank, the consent given on its site,
/// where each shared account goes, and what came in. Renewing a connection
/// starts at the consent, and taking up one given earlier right after it.
class BankFlow extends ConsumerStatefulWidget {
  const BankFlow({
    super.key,
    required this.wide,
    required this.onClose,
    required this.onOpenReview,
    this.renew,
    this.resume,
  }) : assert(renew == null || resume == null);

  final bool wide;
  final VoidCallback onClose;
  final VoidCallback onOpenReview;
  final BankConnectionRow? renew;

  /// The consent to take up.
  final BankConsent? resume;

  @override
  ConsumerState<BankFlow> createState() => _BankFlowState();
}

class _BankFlowState extends ConsumerState<BankFlow> {
  late var _step = _opensOn == null ? _Step.pick : _Step.consent;
  late var _country = _opensOn?.country ?? 'FR';
  var _query = '';
  List<BankInfo>? _banks;
  BankProblem? _banksError;
  late BankInfo? _bank = _opensOn;

  /// The bank the flow opens on, past the first step.
  BankInfo? get _opensOn => switch (widget.renew) {
    final r? => BankInfo(name: r.bank, country: r.country ?? 'FR'),
    null => widget.resume?.bank,
  };

  /// While the accounts of [BankFlow.resume] are read.
  late var _resuming = widget.resume != null;

  /// The bank no longer honours [BankFlow.resume].
  var _lapsed = false;

  var _waiting = false;
  String? _state;
  Uri? _authUrl;
  var _opened = false;
  BankReturnListener? _listener;
  final _pasted = TextEditingController();
  String? _returnError;

  BankSession? _session;
  var _plans = <BankLinkPlan>[];

  /// The transactions each account of the session gives, by uid: null for one
  /// that could not be read.
  var _histories = <String, Future<List<StatementLine>?>>{};

  /// What came of [_histories] so far.
  final _known = <String, List<StatementLine>?>{};

  /// The accounts of the session, by uid, whose destination the user chose.
  final _chosen = <String>{};
  var _busy = false;
  BankApiException? _error;
  BankLogEntry? _result;

  @override
  void initState() {
    super.initState();
    _loadBanks();
    if (widget.resume case final consent?) unawaited(_resume(consent));
  }

  @override
  void dispose() {
    unawaited(_listener?.close());
    _pasted.dispose();
    super.dispose();
  }

  Future<void> _loadBanks() async {
    setState(() {
      _banks = null;
      _banksError = null;
    });
    final country = _country;
    final api = await ref.read(bankSyncProvider).api();
    try {
      if (api == null) throw const BankApiException(BankProblem.refused);
      final banks = await api.banks(country);
      if (!mounted || country != _country) return;
      setState(() {
        _banks = banks;
        // Renewing knows the bank by name only: the list says how long a
        // consent it grants.
        if (_bank case final bank? when bank.maxConsentDays == null) {
          _bank = banks.where((b) => b.name == bank.name).firstOrNull ?? bank;
        }
      });
    } on BankApiException catch (e) {
      if (mounted && country == _country) {
        setState(() => _banksError = e.problem);
      }
    }
  }

  Future<void> _run(Future<void> Function(BankApi api) body) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = await ref.read(bankSyncProvider).api();
      if (api == null) throw const BankApiException(BankProblem.refused);
      await body(api);
    } on BankApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resume(BankConsent consent) async {
    await _run((api) async {
      final session = await ref.read(bankSyncProvider).resume(consent);
      if (!mounted) return;
      if (session == null) return setState(() => _lapsed = true);
      await _open(api, session);
    });
    if (mounted) setState(() => _resuming = false);
  }

  Future<void> _startAuth() => _run((api) async {
    final bank = _bank!;
    final app = await ref.read(deviceDatabaseProvider).bankApp();
    final days = (bank.maxConsentDays ?? maxConsentDays).clamp(
      1,
      maxConsentDays,
    );
    final state = const Uuid().v4();
    final redirect = app.redirectUrl.trim();
    final url = await api.authorize(
      bank: bank,
      validUntil: ref.read(clockProvider)().add(Duration(days: days)),
      state: state,
      redirectUrl: redirect,
    );
    final listener = await ref.read(bankReturnProvider)(
      Uri.parse(redirect),
      state: state,
    );
    if (!mounted) return unawaited(listener?.close());
    _listener = listener;
    final opened = await ref.read(linkOpenerProvider)(url);
    if (!mounted) return;
    setState(() {
      _state = state;
      _authUrl = url;
      _opened = opened;
      _waiting = true;
      _pasted.clear();
      _returnError = null;
    });
    unawaited(listener?.arrived.then(_comeBack));
  });

  /// The browser came back to this device: as if its address had been pasted.
  Future<void> _comeBack(Uri address) async {
    if (!mounted || !_waiting) return;
    _pasted.text = '$address';
    await _finish();
  }

  void _stopWaiting() {
    unawaited(_listener?.close());
    _listener = null;
    _waiting = false;
  }

  Future<void> _finish() async {
    final back = readBankReturn(_pasted.text, state: _state!);
    switch (back) {
      case null:
        return setState(() => _returnError = l10n.bankReturnInvalid);
      case BankForeign():
        return setState(() => _returnError = l10n.bankReturnForeign);
      case BankDenied(:final reason):
        return setState(() => _returnError = l10n.bankDenied(reason));
      case BankCode(:final code):
        setState(() => _returnError = null);
        await _run((api) async {
          await _open(api, await api.openSession(code));
        });
    }
  }

  /// Proposes where each account of [session] goes.
  Future<void> _open(BankApi api, BankSession session) async {
    final data = await (await ref.read(repositoryProvider.future)).load();
    final today = ref.read(todayProvider);
    final renew = widget.renew?.id;
    if (!mounted) return;
    setState(() {
      _session = session;
      _chosen.clear();
      _known.clear();
      _plans = [
        for (final account in session.accounts)
          () {
            final target = proposedTarget(
              account,
              accounts: data.accounts,
              links: data.bankLinks,
              connectionId: renew,
            );
            final held = data.bankLinks
                .where(
                  (l) =>
                      !l.deleted &&
                      l.accountId != null &&
                      l.connectionId == renew &&
                      renew != null &&
                      l.hash == account.hash,
                )
                .firstOrNull;
            return BankLinkPlan(
              account: account,
              target: target,
              since: held?.since ?? _startOf(target, data, today),
            );
          }(),
      ];
      _stopWaiting();
      _step = _Step.map;
    });
    _histories = {
      for (final account in session.accounts)
        account.uid: _loadHistory(api, session, account),
    };
    for (final account in session.accounts) {
      _loadBalance(api, account);
    }
  }

  String _startOf(BankTarget target, BudgetData? data, DateTime today) =>
      linkStart(
        target is IntoAccount ? target.accountId : '',
        data?.transactions ?? const [],
        today,
      );

  /// [plan] with the balance the bank gave. One meant for a new account goes
  /// to the only account of the budget with that balance, unless the user
  /// chose: imported accounts seldom bear the name the bank gives them.
  BankLinkPlan _withBalance(BankLinkPlan plan, int balance, BudgetData? data) {
    var target = plan.target;
    if (data != null &&
        target is NewAccount &&
        !_chosen.contains(plan.account.uid)) {
      final taken = {
        for (final l in data.bankLinks)
          if (!l.deleted) l.accountId,
        for (final p in _plans)
          if (p.target case IntoAccount(:final accountId)) accountId,
      };
      final balances = accountBalances(data);
      final id = likelyAccount(
        [
          for (final a in data.accounts)
            if (!a.deleted && a.closedOn == null && !taken.contains(a.id))
              (id: a.id, name: a.name, balance: balances[a.id] ?? 0),
        ],
        names: [plan.account.name],
        balance: balance,
      );
      if (id != null) target = IntoAccount(id);
    }
    return BankLinkPlan(
      account: plan.account,
      target: target,
      since: target == plan.target
          ? plan.since
          : _startOf(target, data, ref.read(todayProvider)),
      balance: balance,
    );
  }

  Future<List<StatementLine>?> _loadHistory(
    BankApi api,
    BankSession session,
    RemoteAccount account,
  ) async {
    List<StatementLine>? lines;
    try {
      lines = await api.history(account.uid);
    } on BankApiException {
      lines = null;
    }
    if (mounted && identical(_session, session)) {
      setState(() => _known[account.uid] = lines);
    }
    return lines;
  }

  /// The day of the oldest transaction the bank gives of an account; null
  /// while it is not known, or when it gives none.
  String? _oldest(String uid) => (_known[uid] ?? const <StatementLine>[])
      .map((l) => l.date)
      .nonNulls
      .fold(
        null,
        (first, d) => first == null || d.compareTo(first) < 0 ? d : first,
      );

  String? _historyText(String uid) {
    if (!_known.containsKey(uid)) return l10n.bankHistoryLoading;
    if (_known[uid] == null) return null;
    return switch (_oldest(uid)) {
      final day? => l10n.bankHistorySince(dayMonthYear(parseDay(day))),
      null => l10n.bankHistoryNone,
    };
  }

  Future<void> _loadBalance(BankApi api, RemoteAccount account) async {
    int? balance;
    try {
      balance = await api.balance(account.uid);
    } on BankApiException {
      return;
    }
    if (!mounted || balance == null) return;
    final known = balance;
    final data = ref.read(budgetDataProvider).value;
    setState(() {
      _plans = [
        for (final p in _plans)
          p.account.uid == account.uid ? _withBalance(p, known, data) : p,
      ];
    });
  }

  Future<void> _connect() => _run((api) async {
    final sync = ref.read(bankSyncProvider);
    final plans = _plans;
    // One still being read is waited for rather than asked for again: banks
    // allow few calls.
    final history = {
      for (final p in plans)
        if (p.target is! SkipAccount)
          p.account.uid: ?await _histories[p.account.uid],
    };
    final (_, entry) = await sync.connect(
      bank: _bank!,
      session: _session!,
      plans: plans,
      connectionId: widget.renew?.id,
      history: history,
    );
    if (mounted) {
      setState(() {
        _result = entry;
        _step = _Step.done;
      });
    }
  });

  void _back() {
    if (_busy && !_resuming) return;
    if (_waiting) return setState(_stopWaiting);
    setState(() => _error = null);
    switch (_step) {
      case _Step.consent when _opensOn == null:
        setState(() => _step = _Step.pick);
      case _Step.map when widget.resume == null:
        setState(() => _step = _Step.consent);
      default:
        widget.onClose();
    }
  }

  void _pickCountry() {
    showPicker<String>(
      context,
      title: l10n.bankCountryLabel,
      options: [
        for (final (code, name) in BankLabels.countries) PickOption(code, name),
      ],
      selected: _country,
      onPick: (code) {
        if (code == _country) return;
        setState(() {
          _country = code;
          _bank = null;
        });
        _loadBanks();
      },
    );
  }

  void _pickTarget(BankLinkPlan plan, List<AccountRow> accounts) {
    final data = ref.read(budgetDataProvider).value;
    final today = ref.read(todayProvider);
    showPicker<BankTarget>(
      context,
      title: l10n.bankDestination(plan.account.name),
      options: [
        PickOption(const NewAccount(), l10n.bankNewAccount),
        for (final a in accounts)
          PickOption(
            IntoAccount(a.id),
            l10n.bankExisting(a.name),
            subtitle: accountType(a),
          ),
        PickOption(const SkipAccount(), l10n.bankSkip),
      ],
      selected: plan.target,
      onPick: (target) => setState(() {
        _chosen.add(plan.account.uid);
        if (target == plan.target) return;
        _plans = [
          for (final p in _plans)
            p.account.uid == plan.account.uid
                ? p.copyWith(
                    target: target,
                    since: _startOf(target, data, today),
                  )
                : p,
        ];
      }),
    );
  }

  void _pickSince(BankLinkPlan plan) {
    final oldest = _oldest(plan.account.uid);
    showDayPicker(
      context,
      first: oldest == null
          ? null
          : parseDay(oldest.compareTo(plan.since) < 0 ? oldest : plan.since),
      selected: parseDay(plan.since),
      today: ref.read(todayProvider),
      onPick: (day) => setState(() {
        _plans = [
          for (final p in _plans)
            p == plan ? p.copyWith(since: dayKey(day)) : p,
        ];
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = widget.wide;
    final index = _step.index;
    final bankName = _bank?.name ?? '';
    final closes =
        _step == _Step.done ||
        _step == _Step.pick ||
        (_step == _Step.consent && _opensOn != null && !_waiting) ||
        (_step == _Step.map && widget.resume != null);
    final linkedCount = _plans.where((p) => p.target is! SkipAccount).length;

    final title = switch (_step) {
      _Step.pick => l10n.bankPickTitle,
      _Step.consent when _waiting => l10n.bankWaitingTitle,
      _Step.consent when _resuming => l10n.bankMapTitle,
      _Step.consent => l10n.bankConsentTitle,
      _Step.map => l10n.bankMapTitle,
      _Step.done => l10n.bankDoneTitle,
    };

    final (String primary, VoidCallback? onPrimary) = switch (_step) {
      _Step.pick => (
        l10n.commonContinue,
        _bank == null
            ? null
            : () {
                setState(() => _step = _Step.consent);
              },
      ),
      _Step.consent when _waiting => (
        l10n.bankFinished,
        _pasted.text.trim().isEmpty ? null : _finish,
      ),
      _Step.consent when _resuming => (l10n.commonContinue, null),
      _Step.consent => (l10n.bankContinueTo(bankName), _startAuth),
      _Step.map => (
        _busy ? l10n.bankConnecting : l10n.bankConnectAccounts(linkedCount),
        linkedCount == 0 ? null : _connect,
      ),
      _Step.done => (l10n.commonOpenReview, widget.onOpenReview),
    };
    final secondary = _waiting
        ? (l10n.commonCancel, () => setState(_stopWaiting))
        : _step == _Step.done
        ? (l10n.commonClose, widget.onClose)
        : null;

    final Widget content = switch (_step) {
      _Step.pick => _pickStep(c),
      _Step.consent when _waiting => _waitingStep(c, bankName),
      _Step.consent when _resuming => _resumingStep(c),
      _Step.consent => _consentStep(c, bankName),
      _Step.map => _mapStep(c, bankName),
      _Step.done => _doneStep(c, bankName),
    };

    final head = Padding(
      padding: EdgeInsets.fromLTRB(wide ? 8 : 4, 12, wide ? 20 : 16, 10),
      child: Row(
        spacing: 4,
        children: [
          IconAction(
            icon: PcIcon(closes ? PcIcons.x : PcIcons.back, size: 24),
            label: closes ? l10n.commonClose : l10n.commonBack,
            onTap: _back,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(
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
                Text(
                  l10n.bankStepLine(index + 1, _Step.values.length),
                  style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final dots = ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
        child: Row(
          spacing: 6,
          children: [
            for (final s in _Step.values)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  decoration: BoxDecoration(
                    color: s.index <= index ? c.accent : c.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final foot = Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, wide ? 20 : 16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          spacing: 10,
          children: [
            if (secondary != null)
              Expanded(
                flex: 2,
                child: SecondaryButton(
                  label: secondary.$1,
                  onTap: _busy ? null : secondary.$2,
                ),
              ),
            Expanded(
              flex: 3,
              child: PrimaryButton(
                label: primary,
                busy: _busy,
                onTap: onPrimary,
              ),
            ),
          ],
        ),
      ),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        dots,
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (_error case final error?)
                  WarnNote(
                    // The code was accepted: it is the transactions that
                    // were not given.
                    _step == _Step.map && error.problem == BankProblem.rejected
                        ? [l10n.bankMapRejected, ?error.message].join('\n')
                        : BankLabels.flowProblem(error.problem),
                  ),
                if (_lapsed && _step == _Step.consent)
                  WarnNote(l10n.bankKeptLapsed(bankName)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: peculeCurve,
                  child: KeyedSubtree(
                    key: ValueKey((_step, _waiting, _resuming)),
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        ),
        foot,
      ],
    );

    final flow = Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l10n.commonConnectBank,
      child: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: wide
          ? ColoredBox(
              color: c.scrim,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 560,
                      maxHeight: 640,
                    ),
                    child: Material(
                      color: c.background,
                      clipBehavior: Clip.antiAlias,
                      borderRadius: BorderRadius.circular(
                        context.metrics.radiusLarge,
                      ),
                      child: flow,
                    ),
                  ),
                ),
              ),
            )
          : Material(
              color: c.background,
              child: SafeArea(bottom: false, child: flow),
            ),
    );
  }

  Widget _pickStep(PeculeColors c) {
    final q = _query.trim().toLowerCase();
    final banks = (_banks ?? const <BankInfo>[])
        .where((b) => q.isEmpty || b.name.toLowerCase().contains(q))
        .toList();
    final countryName = BankLabels.countries
        .firstWhere((e) => e.$1 == _country)
        .$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        LabeledBlock(
          l10n.bankCountry,
          SelectBox(
            value: countryName,
            label: l10n.bankCountryLabel,
            width: null,
            fontSize: 15,
            onTap: _pickCountry,
          ),
        ),
        LabeledBlock(
          l10n.commonBank,
          Semantics(
            label: l10n.bankSearch,
            child: TextField(
              onChanged: (text) => setState(() => _query = text),
              decoration: fieldDecoration(context, hint: l10n.bankSearch)
                  .copyWith(
                    prefixIcon: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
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
        ),
        if (_banksError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              WarnNote(
                '${l10n.bankBanksFailed} '
                '${BankLabels.flowProblem(_banksError!)}',
              ),
              TextAction(label: l10n.commonRetry, onTap: _loadBanks),
            ],
          )
        else
          LinedCard(
            large: true,
            children: [
              if (_banks == null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    spacing: 10,
                    children: [
                      SyncSpinner(color: c.textTertiary),
                      Text(
                        l10n.bankLoadingBanks,
                        style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                      ),
                    ],
                  ),
                )
              else if (banks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.bankNoBanks,
                    style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                  ),
                )
              else
                for (final bank in banks)
                  Tappable(
                    radius: 0,
                    selected: bank.name == _bank?.name,
                    onTap: () => setState(() => _bank = bank),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      color: bank.name == _bank?.name ? c.accentSoft : null,
                      child: Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Text(
                              bank.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: bank.name == _bank?.name
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (bank.name == _bank?.name)
                            PcIcon(PcIcons.check, color: c.accentText),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
      ],
    );
  }

  Widget _consentStep(PeculeColors c, String bankName) {
    const icons = {
      'shield': PcIcons.shield,
      'lock': PcIcons.lock,
      'eye': PcIcons.eye,
      'clock': PcIcons.clock,
    };
    final days = _bank?.maxConsentDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text.rich(
          TextSpan(
            text: l10n.bankConsentIntro,
            children: [
              TextSpan(
                text: bankName,
                style: TextStyle(color: c.text, fontWeight: FontWeight.w600),
              ),
              const TextSpan(text: '.'),
            ],
          ),
          style: TextStyle(fontSize: 14.5, height: 1.5, color: c.textSecondary),
        ),
        LinedCard(
          large: true,
          children: [
            for (final (icon, title, text) in BankLabels.facts(
              bankName,
              days?.clamp(1, maxConsentDays),
            ))
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    IconTile(icons[icon]!),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            text,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _resumingStep(PeculeColors c) => Row(
    spacing: 10,
    children: [
      SyncSpinner(color: c.textTertiary),
      Expanded(
        child: Text(
          l10n.bankKeptReading,
          style: TextStyle(fontSize: 13.5, color: c.textTertiary),
        ),
      ),
    ],
  );

  Widget _waitingStep(PeculeColors c, String bankName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
          child: Column(
            spacing: 14,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Transform.scale(
                  scale: 1.5,
                  child: SyncSpinner(color: c.accentText),
                ),
              ),
              Text(
                l10n.bankWaitingHead,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  '${(_opened ? l10n.bankWaitingOpened : l10n.bankWaitingLink)(bankName)} '
                  '${_listener == null ? l10n.bankReturnText : l10n.bankReturnAlone}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_authUrl != null)
          BankSection(
            spacing: 4,
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
            children: [
              SelectableText(
                '$_authUrl',
                minLines: 1,
                maxLines: 3,
                style: TextStyle(fontSize: 12, color: c.textSecondary).amount,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextAction(
                  label: l10n.bankCopyLink,
                  icon: PcIcons.note,
                  onTap: () =>
                      Clipboard.setData(ClipboardData(text: '$_authUrl')),
                ),
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.bankReturnField,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ),
            Semantics(
              label: l10n.bankReturnField,
              child: TextField(
                controller: _pasted,
                onChanged: (_) => setState(() => _returnError = null),
                keyboardType: TextInputType.url,
                style: const TextStyle(fontSize: 13.5).amount,
                decoration: fieldDecoration(
                  context,
                  hint: BankLabels.returnHint,
                ).copyWith(errorText: _returnError, errorMaxLines: 3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _mapStep(PeculeColors c, String bankName) {
    final data = ref.watch(budgetDataProvider).value;
    final accounts = [
      for (final a in data?.accounts ?? const <AccountRow>[])
        if (!a.deleted && a.closedOn == null) a,
    ];
    final names = {for (final a in accounts) a.id: a.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          _plans.isEmpty
              ? l10n.bankSharedNone
              : l10n.bankShared(bankName, _plans.length),
          style: TextStyle(fontSize: 14.5, height: 1.5, color: c.textSecondary),
        ),
        for (final plan in _plans)
          BankSection(
            spacing: 10,
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      plan.account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (plan.balance != null)
                    Amount(
                      plan.balance!,
                      style: TextStyle(
                        fontSize: 14,
                        color: plan.balance! < 0 ? c.bad : c.text,
                      ),
                    ),
                ],
              ),
              Text(
                [
                  ?maskIban(plan.account.iban),
                  BankLabels.cashType(plan.account.type),
                ].join(' · '),
                style: TextStyle(fontSize: 12, color: c.textTertiary).amount,
              ),
              if (_historyText(plan.account.uid) case final text?)
                Text(
                  text,
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              _TargetRow(
                children: [
                  SelectBox(
                    width: double.infinity,
                    fontSize: 14,
                    label: l10n.bankDestination(plan.account.name),
                    value: switch (plan.target) {
                      NewAccount() => l10n.bankNewAccount,
                      SkipAccount() => l10n.bankSkip,
                      IntoAccount(:final accountId) => l10n.bankExisting(
                        names[accountId] ?? '',
                      ),
                    },
                    muted: plan.target is SkipAccount,
                    onTap: () => _pickTarget(plan, accounts),
                  ),
                  if (plan.target is! SkipAccount)
                    Tappable(
                      onTap: () => _pickSince(plan),
                      semanticLabel: l10n.bankSinceOf(
                        plan.account.name,
                        dayMonthYear(parseDay(plan.since)),
                      ),
                      child: ExcludeSemantics(
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: context.metrics.controlHeight,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: c.background,
                            border: Border.all(color: c.line),
                            borderRadius: BorderRadius.circular(
                              context.metrics.radius,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              PcIcon(
                                PcIcons.calendar,
                                size: 16,
                                color: c.textTertiary,
                              ),
                              Flexible(
                                child: Text(
                                  l10n.bankSince(
                                    dayMonthYear(parseDay(plan.since)),
                                  ),
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        BankNote(
          l10n.bankDuplicatesNote,
          icon: PcIcons.info,
          fg: c.info,
          bg: c.infoBackground,
        ),
      ],
    );
  }

  Widget _doneStep(PeculeColors c, String bankName) {
    final waiting = ref.watch(reviewCountProvider);
    final frequency = frequencyOf(widget.renew?.frequency);
    final rows = [
      (
        l10n.bankLinked,
        '${_plans.where((p) => p.target is! SkipAccount).length}',
      ),
      (l10n.bankWaitingLines, '$waiting'),
      (l10n.bankNextAuto, BankLabels.nextIn(frequency)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 24, 12, 8),
          child: Column(
            spacing: 12,
            children: [
              IconTile(
                PcIcons.check,
                size: 64,
                iconSize: 28,
                round: true,
                foreground: c.ok,
                background: c.okBackground,
              ),
              Text(
                widget.renew == null
                    ? l10n.bankConnected(bankName)
                    : l10n.bankRenewed(bankName),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
              if (_result case final result?)
                Text(
                  l10n.bankAdded(result.added),
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
            ],
          ),
        ),
        LinedCard(
          large: true,
          children: [
            for (final (key, value) in rows)
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        key,
                        style: TextStyle(fontSize: 14, color: c.textSecondary),
                      ),
                    ),
                    Text.rich(
                      amountSpan(value),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ).amount,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Where an account goes, filling the line, and the day it starts from
/// beside it; one under the other when the line is too short for both.
class _TargetRow extends StatelessWidget {
  const _TargetRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 420
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: children,
            )
          : Row(
              spacing: 8,
              children: [
                Expanded(child: children.first),
                ...children.skip(1),
              ],
            ),
    );
  }
}
