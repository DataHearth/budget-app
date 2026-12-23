import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device_sync.dart';
import '../../app/providers.dart';
import '../../app/sealed_backup.dart';
import '../../budget/settings.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../l10n/l10n.dart';
import '../../sync/pairing.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../settings/backup_password.dart';
import '../settings/settings_screen.dart'
    show SettingsSection, backupPickerProvider;
import '../settings/settings_widgets.dart';
import '../shell.dart' show Destination;
import '../sync/qr_reader.dart';
import '../widgets.dart';
import '../ynab/ynab_entry.dart';
import '../ynab/ynab_screen.dart';
import 'join_step.dart';

enum _Step { welcome, join, budget, start, bank, done }

/// The steps of a budget created on this device.
const _creating = [
  _Step.welcome,
  _Step.budget,
  _Step.start,
  _Step.bank,
  _Step.done,
];

/// The steps of a device that joins one which already holds the budget.
const _joining = [_Step.welcome, _Step.join, _Step.done];

enum _Start { scratch, import, restore }

/// Where the app opens once set up, when not on its start screen.
class SetupOpening {
  const SetupOpening({
    this.destination,
    this.section,
    this.importing = false,
    this.connectBank = false,
  });

  final Destination? destination;
  final SettingsSection? section;

  /// On the import of a bank file.
  final bool importing;

  /// On the connection of a new bank.
  final bool connectBank;
}

typedef SetupDone = void Function(SetupOpening opening);

/// A backup file picked to start from.
typedef _Backup = ({String file, Map<String, Object?> content, String holds});

/// The number formats in the order the setup offers them.
const _numberStyles = [
  NumberStyle.french,
  NumberStyle.english,
  NumberStyle.german,
];

/// First launch: settles the budget's name and formats, then starts it from
/// a few groups, from a YNAB budget or from a backup, and points at where
/// its transactions will come from. Or receives it from another device.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onDone,
    this.joining = false,
    this.onLeave,
  });

  /// Starts on receiving the budget from another device.
  final bool joining;

  final SetupDone onDone;

  /// Gives up on a new budget from the first step; null when there is no
  /// other to go back to.
  final VoidCallback? onLeave;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late var _step = widget.joining ? _Step.join : _Step.welcome;

  /// Which way the last move went, for the entrance of the next step; null
  /// before any.
  bool? _forward;

  final _name = TextEditingController();
  var _currency = Currency.eur;
  var _numbers = NumberStyle.french;
  var _week = WeekStart.monday;
  var _monthKind = MonthStartKind.first;
  var _monthDay = 25;

  var _start = _Start.scratch;
  final _removed = <String>{};
  _Backup? _backup;
  BackupProblem? _backupProblem;

  final _form = JoinForm();

  /// How the join ended, once this device is paired.
  PairingDone? _joined;

  late final DeviceSync _sync = ref.read(deviceSyncProvider.notifier);

  /// Set while a YNAB budget is taken over instead.
  var _ynab = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _form.addListener(() => setState(() {}));
    if (widget.joining) scheduleMicrotask(_sync.look);
  }

  @override
  void dispose() {
    _name.dispose();
    _form.dispose();
    if (_step == _Step.join) scheduleMicrotask(_sync.stopLooking);
    super.dispose();
  }

  void _go(_Step step) => setState(() {
    _forward = step.index > _step.index;
    _step = step;
  });

  List<_Step> get _steps =>
      _step == _Step.join || _joined != null ? _joining : _creating;

  bool get _canBack => switch (_step) {
    _Step.welcome => widget.onLeave != null,
    _Step.done => false,
    _ => true,
  };

  void _back() {
    if (_step == _Step.welcome) {
      widget.onLeave?.call();
    } else if (_step == _Step.join) {
      unawaited(_leaveJoin());
    } else if (_canBack) {
      _go(_steps[_steps.indexOf(_step) - 1]);
    }
  }

  void _openJoin() {
    _form.clear();
    unawaited(_sync.look());
    _go(_Step.join);
  }

  /// Once the budget is on its way, this device belongs to the others: going
  /// back takes erasing what arrived.
  Future<void> _leaveJoin() async {
    if (_busy) return;
    if (ref.read(deviceSyncProvider).joining is PairingAccepted) {
      final sure = await askPanel(
        context,
        title: l10n.syncStopTitle,
        text: l10n.syncStopText,
        confirm: l10n.syncStopConfirm,
        danger: true,
      );
      // Everything may have arrived meanwhile.
      if (!sure || !mounted || _step != _Step.join) return;
      setState(() => _busy = true);
      try {
        await _sync.erase();
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
    } else {
      unawaited(_sync.stopLooking());
    }
    _go(_Step.welcome);
  }

  void _onJoining(PairingState? state) {
    if (state is! PairingDone || _step != _Step.join) return;
    _joined = state;
    unawaited(_sync.stopLooking());
    _go(_Step.done);
  }

  MonthStart get _monthStart => _monthKind == MonthStartKind.first
      ? firstOfMonth
      : (kind: _monthKind, day: _monthDay);

  Map<String, String> _settings({bool name = true}) {
    final typed = _name.text.trim();
    final month = monthStartValue(_monthStart);
    return {
      if (name && typed.isNotEmpty) SettingKey.name: typed,
      SettingKey.currency: _currency.name,
      SettingKey.numbers: _numbers.name,
      SettingKey.weekStart: _week.name,
      SettingKey.monthStart: ?month,
    };
  }

  /// Creates the budget as chosen. A restored backup brings its own
  /// settings.
  Future<void> _create() async {
    final repo = await ref.read(repositoryProvider.future);
    // A join given up at the very moment it was accepted leaves this device
    // paired: a second budget would mix with the one of the other device.
    if (!await repo.needsSetup()) return;
    final backup = _backup;
    if (_start == _Start.restore && backup != null) {
      await repo.restore(backup.content);
      await repo.finishSetup(const []);
    } else {
      await repo.finishSetup([
        for (final group in Onboard.starterGroups)
          if (!_removed.contains(group)) group,
      ], settings: _settings());
    }
  }

  Future<void> _finish(SetupOpening? opening) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _create();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (opening == null) {
      _go(_Step.done);
    } else {
      widget.onDone(opening);
    }
  }

  Future<void> _pickBackup() async {
    final picked = await ref.read(backupPickerProvider)();
    if (picked == null || !mounted) return;
    try {
      final content = await openBackup(context, picked.bytes);
      if (content == null || !mounted) return;
      final tables = content['tables']! as Map;
      int live(String table) => (tables[table] as List? ?? const [])
          .whereType<Map>()
          .where((r) => r['deleted'] != true && r['deleted'] != 1)
          .length;
      setState(() {
        _backupProblem = null;
        _backup = (
          file: picked.name,
          content: content,
          holds: l10n.onboardingBackupHolds(
            live('accounts'),
            live('categories'),
          ),
        );
      });
    } on BackupException catch (e) {
      setState(() {
        _backupProblem = e.problem;
        _backup = null;
      });
    }
  }

  /// A YNAB budget taken over keeps its name unless one was typed; the
  /// formats chosen here apply to it.
  Future<void> _afterYnab(SetupOpening opening) async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.finishSetup(
      const [],
      settings: _settings(name: _name.text.trim().isNotEmpty),
    );
    widget.onDone(opening);
  }

  /// Leaving the takeover before its end goes back to the choice, unless the
  /// budget was taken over already.
  Future<void> _leaveYnab() async {
    final repo = await ref.read(repositoryProvider.future);
    if (!await repo.needsSetup()) {
      return _afterYnab(const SetupOpening(destination: Destination.budget));
    }
    if (mounted) setState(() => _ynab = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final width = MediaQuery.sizeOf(context).width;
    final phone = width < 600;
    final desktop = width >= 1100;
    final padX = phone ? 20.0 : 32.0;
    final platform = Theme.of(context).platform;
    final apple =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

    if (_ynab) {
      return YnabScreen(
        wide: !phone,
        setup: true,
        onExit: _leaveYnab,
        onOpenBudget: () =>
            _afterYnab(const SetupOpening(destination: Destination.budget)),
        onOpenBank: () =>
            _afterYnab(const SetupOpening(destination: Destination.bank)),
        onOpenDevices: () => _afterYnab(
          const SetupOpening(
            destination: Destination.settings,
            section: SettingsSection.devices,
          ),
        ),
      );
    }

    if (_step == _Step.join) {
      ref.listen<PairingState?>(
        deviceSyncProvider.select((s) => s.joining),
        (_, state) => _onJoining(state),
      );
    }

    final joining = _step == _Step.join
        ? ref.watch(deviceSyncProvider.select((s) => s.joining))
        : null;
    final Widget? footer = switch (_step) {
      _Step.welcome => null,
      _Step.join => _busy ? null : joinFooter(_form, joining, _sync),
      _Step.budget => PrimaryButton(
        label: l10n.commonContinue,
        onTap: () => _go(_Step.start),
      ),
      _Step.start => PrimaryButton(
        label: l10n.commonContinue,
        onTap: _start == _Start.restore && _backup == null
            ? null
            : () => _go(_Step.bank),
      ),
      _Step.bank => SecondaryButton(
        label: l10n.commonLater,
        onTap: _busy ? null : () => _finish(null),
      ),
      _Step.done => PrimaryButton(
        label: l10n.onboardingOpen,
        onTap: () => widget.onDone(const SetupOpening()),
      ),
    };

    // On a tablet the card is as tall as its step, up to the screen.
    final form = Column(
      mainAxisSize: phone || desktop ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(phone ? 4 : 16, 12, padX, 0),
          child: Row(
            spacing: 8,
            children: [
              // The budget exists once on the last step: there is nothing to
              // go back to.
              if (_canBack)
                IconAction(
                  icon: PcIcon(apple ? PcIcons.chevL : PcIcons.back, size: 24),
                  label: l10n.commonBack,
                  onTap: _back,
                )
              else
                const SizedBox(width: 12, height: 44),
              Expanded(
                child: Row(
                  spacing: 6,
                  children: [
                    for (final step in _steps)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 4,
                          decoration: BoxDecoration(
                            color: step.index <= _step.index
                                ? c.accent
                                : c.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 52),
                child: Text(
                  l10n.onboardingStepOf(
                    _steps.indexOf(_step) + 1,
                    _steps.length,
                  ),
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: c.textTertiary).amount,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          fit: phone || desktop ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padX, 16, padX, 24),
            child: _Entrance(
              key: ValueKey(_step),
              from: switch (_forward) {
                null => const Offset(0, 8),
                true => const Offset(24, 0),
                false => const Offset(-24, 0),
              },
              duration: Duration(milliseconds: _forward == null ? 300 : 260),
              child: switch (_step) {
                _Step.welcome => _Welcome(
                  first: widget.onLeave == null,
                  onCreate: () => _go(_Step.budget),
                  onJoin: _openJoin,
                ),
                _Step.join => JoinStep(_form, erasing: _busy),
                _Step.budget => _budget(context),
                _Step.start => _startChoice(context),
                _Step.bank => _Bank(
                  busy: _busy,
                  onConnect: () => _finish(
                    const SetupOpening(
                      destination: Destination.bank,
                      connectBank: true,
                    ),
                  ),
                  onImport: () => _finish(
                    const SetupOpening(
                      destination: Destination.accounts,
                      importing: true,
                    ),
                  ),
                  onManual: () => _finish(null),
                ),
                _Step.done => switch (_joined) {
                  final joined? => _Joined(joined),
                  null => const _Done(),
                },
              },
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: EdgeInsets.fromLTRB(padX, 12, padX, 24),
            child: footer,
          ),
      ],
    );

    return PopScope(
      canPop: !_canBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: desktop
              ? Row(
                  children: [
                    Container(
                      width: 420,
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border(right: BorderSide(color: c.line)),
                      ),
                      child: form,
                    ),
                    const Expanded(child: _Method()),
                  ],
                )
              : phone
              ? ColoredBox(color: c.surface, child: form)
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _Entrance(
                      from: Offset.zero,
                      scale: 0.97,
                      duration: const Duration(milliseconds: 280),
                      child: Container(
                        width: 560,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: c.surface,
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(m.radiusLarge),
                          boxShadow: _cardShadow(Theme.of(context).brightness),
                        ),
                        child: form,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _budget(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(todayProvider);
    final month = budgetMonthOf(today, _monthStart.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        StepTitle(l10n.onboardingBudgetTitle, text: l10n.onboardingBudgetText),
        LabeledField(
          label: l10n.commonName,
          controller: _name,
          hint: l10n.onboardingNameHint,
        ),
        _Labeled(
          label: l10n.commonCurrency,
          children: [
            SelectBox(
              value: currencyLabel(_currency),
              label: l10n.onboardingCurrencyLabel,
              width: double.infinity,
              fontSize: 15,
              onTap: () => showPicker<Currency>(
                context,
                title: l10n.commonCurrency,
                options: [
                  for (final x in Currency.values)
                    PickOption(x, currencyLabel(x)),
                ],
                selected: _currency,
                onPick: (x) => setState(() => _currency = x),
              ),
            ),
          ],
        ),
        _Labeled(
          label: l10n.commonNumberFormat,
          children: [
            Segments<NumberStyle>(
              label: l10n.commonNumberFormat,
              fill: true,
              options: [
                for (final x in _numberStyles) (x, numberStyleLabel(x)),
              ],
              selected: _numbers,
              onPick: (x) => setState(() => _numbers = x),
            ),
            Text.rich(
              TextSpan(
                text: l10n.onboardingSample,
                children: [
                  amountSpan(
                    formatCents(
                      123456,
                      format: (currency: _currency, style: _numbers),
                    ),
                    style: TextStyle(
                      color: c.text,
                      fontWeight: FontWeight.w500,
                    ).amount,
                  ),
                ],
              ),
              style: TextStyle(fontSize: 12.5, color: c.textTertiary),
            ),
          ],
        ),
        _Labeled(
          label: l10n.commonWeekStart,
          children: [
            Segments<WeekStart>(
              label: l10n.commonWeekStart,
              fill: true,
              options: [
                for (final x in WeekStart.values) (x, weekStartLabel(x)),
              ],
              selected: _week,
              onPick: (x) => setState(() => _week = x),
            ),
          ],
        ),
        _Labeled(
          label: l10n.commonMonthStart,
          children: [
            Segments<MonthStartKind>(
              label: l10n.commonMonthStart,
              fill: true,
              options: [
                for (final x in MonthStartKind.values) (x, monthStartLabel(x)),
              ],
              selected: _monthKind,
              onPick: (x) => setState(() => _monthKind = x),
            ),
            Text(
              l10n.onboardingMonthStartHint,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: c.textTertiary,
              ),
            ),
          ],
        ),
        Fold(
          open: _monthKind != MonthStartKind.first,
          child: _Labeled(
            label: monthStartDayLabel(_monthKind),
            children: [
              SelectBox(
                value: dayOption(_monthDay),
                label: monthStartDayLabel(_monthKind),
                width: double.infinity,
                fontSize: 15,
                onTap: () => showPicker<int>(
                  context,
                  title: monthStartDayLabel(_monthKind),
                  options: [
                    for (var d = 2; d <= lastMonthStart; d++)
                      PickOption(d, dayOption(d)),
                  ],
                  selected: _monthDay,
                  onPick: (d) => setState(() => _monthDay = d),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  periodSentence(month, monthPeriod(month, _monthDay)),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _startChoice(BuildContext context) {
    final c = context.colors;
    final hint = TextStyle(fontSize: 12.5, height: 1.4, color: c.textTertiary);
    void pick(_Start start) => setState(() => _start = start);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        StepTitle(l10n.onboardingStartTitle),
        Semantics(
          container: true,
          label: l10n.onboardingStartTitle,
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              _Choice(
                title: l10n.onboardingScratch,
                text: l10n.onboardingScratchText,
                selected: _start == _Start.scratch,
                onPick: () => pick(_Start.scratch),
                child: _Groups(
                  removed: _removed,
                  onRemove: (g) => setState(() => _removed.add(g)),
                  onRestore: () => setState(_removed.clear),
                ),
              ),
              _Choice(
                title: l10n.onboardingImport,
                text: l10n.onboardingImportText,
                selected: _start == _Start.import,
                onPick: () => pick(_Start.import),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    YnabEntry(
                      title: l10n.commonYnabBudget,
                      text: l10n.ynabFromSetupText,
                      onTap: () => setState(() => _ynab = true),
                    ),
                    Text(l10n.onboardingImportOther, style: hint),
                  ],
                ),
              ),
              _Choice(
                title: l10n.onboardingRestore,
                text: l10n.onboardingRestoreText,
                selected: _start == _Start.restore,
                onPick: () => pick(_Start.restore),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    _DashedButton(
                      label: _backup == null
                          ? l10n.onboardingPickBackup
                          : l10n.onboardingPickOther,
                      onTap: _pickBackup,
                    ),
                    if (_backup case final backup?) ...[
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            PcIcon(PcIcons.check, size: 16, color: c.ok),
                            Expanded(
                              child: Text(
                                '${backup.file} · ${backup.holds}',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                  color: c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(l10n.onboardingBackupWins, style: hint),
                    ],
                    if (_backupProblem case final problem?)
                      WarnNote(Prefs.backupProblem(problem)),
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

List<BoxShadow> _cardShadow(Brightness brightness) =>
    brightness == Brightness.dark
    ? const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 32,
          offset: Offset(0, 12),
        ),
      ]
    : const [
        BoxShadow(
          color: Color(0x0F14201C),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
        BoxShadow(
          color: Color(0x1A14201C),
          blurRadius: 28,
          offset: Offset(0, 10),
        ),
      ];

/// Fades its child in while moving it [from] that offset and growing it
/// from [scale], once, when it first appears.
class _Entrance extends StatefulWidget {
  const _Entrance({
    super.key,
    required this.from,
    required this.duration,
    required this.child,
    this.scale = 1,
  });

  final Offset from;
  final double scale;
  final Duration duration;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward();
  late final _t = CurvedAnimation(parent: _controller, curve: peculeCurve);

  @override
  void dispose() {
    _t.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final t = _t.value;
        return Opacity(
          opacity: t.clamp(0, 1),
          child: Transform.translate(
            offset: widget.from * (1 - t),
            child: Transform.scale(
              scale: widget.scale + (1 - widget.scale) * t,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// A control, or several, under the label of a field.
class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.colors.textSecondary,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.first,
    required this.onCreate,
    required this.onJoin,
  });

  /// The device holds no budget yet.
  final bool first;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.accent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: PcIcon(PcIcons.budget, size: 30, color: c.onAccent),
        ),
        Semantics(
          header: true,
          child: const Text(
            appName,
            style: TextStyle(
              fontSize: 34,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
        ),
        Text(
          l10n.onboardingIntro,
          style: TextStyle(
            fontSize: 15.5,
            height: 1.45,
            color: c.textSecondary,
          ),
        ),
        Semantics(
          container: true,
          label: l10n.onboardingWays,
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              _WayIn(
                icon: PcIcons.plus,
                title: l10n.onboardingCreate,
                text: first
                    ? l10n.onboardingCreateText
                    : l10n.onboardingCreateAnotherText,
                lead: true,
                onTap: onCreate,
              ),
              _WayIn(
                icon: PcIcons.devices,
                title: l10n.onboardingJoin,
                text: (canReadQrCodes
                    ? l10n.onboardingJoinCamera
                    : l10n.onboardingJoinAddress),
                onTap: onJoin,
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: PcIcon(PcIcons.lock, size: 16, color: c.textTertiary),
            ),
            Expanded(
              child: Text(
                l10n.onboardingPrivate,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: c.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One of the two ways in, on the first step.
class _WayIn extends StatelessWidget {
  const _WayIn({
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
    this.lead = false,
  });

  final String icon;
  final String title;
  final String text;
  final VoidCallback onTap;

  /// The usual one, in the full accent.
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      onTap: onTap,
      radius: m.radiusLarge,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radiusLarge),
        ),
        child: Row(
          spacing: 14,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lead ? c.accent : c.accentSoft,
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: PcIcon(
                icon,
                size: 24,
                color: lead ? c.onAccent : c.accentText,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// One of the exclusive ways to start, which unfolds what it needs once
/// picked.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.text,
    required this.selected,
    required this.onPick,
    required this.child,
  });

  final String title;
  final String text;
  final bool selected;
  final VoidCallback onPick;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final radius = BorderRadius.circular(m.radiusLarge);
    const duration = Duration(milliseconds: 200);
    return AnimatedContainer(
      duration: duration,
      decoration: BoxDecoration(
        color: selected ? c.accentSoft : c.background,
        borderRadius: radius,
      ),
      // Over the content, so that the thicker line of the chosen card does
      // not shift what it holds.
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          color: selected ? c.accent : c.line,
          width: selected ? 1.5 : 1,
        ),
        borderRadius: radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: selected,
            child: Tappable(
              onTap: onPick,
              radius: m.radiusLarge,
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? c.accent : c.textTertiary,
                          width: 2,
                        ),
                      ),
                      child: AnimatedScale(
                        duration: duration,
                        curve: peculeCurve,
                        scale: selected ? 1 : 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            text,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Fold(
            open: selected,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Groups extends StatelessWidget {
  const _Groups({
    required this.removed,
    required this.onRemove,
    required this.onRestore,
  });

  final Set<String> removed;
  final ValueChanged<String> onRemove;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final group in Onboard.starterGroups)
              if (!removed.contains(group))
                Container(
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        group,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      IconAction(
                        icon: const PcIcon(PcIcons.x, size: 16),
                        label: l10n.onboardingRemoveGroup(group),
                        size: 36,
                        onTap: () => onRemove(group),
                      ),
                    ],
                  ),
                ),
          ],
        ),
        if (removed.isNotEmpty)
          Tappable(
            onTap: onRestore,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  PcIcon(PcIcons.undo, size: 16, color: c.accentText),
                  Text(
                    l10n.onboardingRestoreGroups,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The button that asks for a file, drawn as a place to drop one.
class _DashedButton extends StatelessWidget {
  const _DashedButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return CustomPaint(
      foregroundPainter: _Dashes(color: c.textTertiary, radius: m.radius),
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(m.radius),
        child: Tappable(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                PcIcon(PcIcons.download, size: 24, color: c.accentText),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dashes extends CustomPainter {
  const _Dashes({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color || old.radius != radius;
}

class _Bank extends StatelessWidget {
  const _Bank({
    required this.busy,
    required this.onConnect,
    required this.onImport,
    required this.onManual,
  });

  final bool busy;
  final VoidCallback onConnect;
  final VoidCallback onImport;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    Widget way(
      String icon,
      String title,
      String text,
      VoidCallback onTap, {
      bool lead = false,
    }) => Tappable(
      onTap: busy ? null : onTap,
      radius: 0,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lead ? c.accentSoft : c.surfaceMuted,
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: PcIcon(icon, color: lead ? c.accentText : c.textSecondary),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        StepTitle(l10n.onboardingBankTitle, text: l10n.onboardingBankText),
        LinedCard(
          large: true,
          children: [
            way(
              PcIcons.link,
              l10n.commonConnectBank,
              l10n.onboardingConnectText,
              onConnect,
              lead: true,
            ),
            way(
              PcIcons.upload,
              l10n.commonImportFile,
              l10n.commonBankFileText,
              onImport,
            ),
            way(
              PcIcons.edit,
              l10n.onboardingManual,
              l10n.onboardingManualText,
              onManual,
            ),
          ],
        ),
      ],
    );
  }
}

class _Numbered extends StatelessWidget {
  const _Numbered(this.items);

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LinedCard(
      large: true,
      children: [
        for (final (index, (title, text)) in items.indexed)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ).amount,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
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
    );
  }
}

/// What to do next: with accounts, as a restored budget has, the money to
/// assign; without, the accounts to add first.
class _Done extends ConsumerWidget {
  const _Done();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    final toAssign = ref.watch(budgetMonthProvider).value?.toAssign ?? 0;
    final accounts = data?.accounts.any((a) => !a.deleted) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.okBackground,
            shape: BoxShape.circle,
          ),
          child: PcIcon(PcIcons.check, size: 24, color: c.ok),
        ),
        StepTitle(l10n.onboardingDoneTitle, text: l10n.onboardingDoneText),
        _Numbered(
          accounts
              ? [
                  toAssign > 0
                      ? (
                          l10n.onboardingAssign,
                          l10n.onboardingAssignText(formatCents(toAssign)),
                        )
                      : (l10n.onboardingAssign, l10n.onboardingAssignLaterText),
                  (l10n.onboardingReview, l10n.onboardingReviewText),
                  (l10n.onboardingGoals, l10n.onboardingGoalsText),
                ]
              : [
                  (l10n.onboardingAddAccounts, l10n.onboardingAddAccountsText),
                  (
                    l10n.onboardingCreateCategories,
                    l10n.onboardingCreateCategoriesText,
                  ),
                  (l10n.onboardingAssign, l10n.onboardingAssignLaterText),
                ],
        ),
      ],
    );
  }
}

/// What a device that joined holds, or why the budget is still on its way.
class _Joined extends ConsumerWidget {
  const _Joined(this.joined);

  final PairingDone joined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    final name = SyncLabels.name(joined.device.info);
    final problem = joined.syncProblem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: problem == null ? c.okBackground : c.warnBackground,
            shape: BoxShape.circle,
          ),
          child: PcIcon(
            problem == null ? PcIcons.check : PcIcons.sync,
            size: 24,
            color: problem == null ? c.ok : c.warn,
          ),
        ),
        if (problem == null)
          StepTitle(l10n.syncDoneTitle, text: l10n.syncDoneText(name))
        else ...[
          StepTitle(l10n.commonPairedDevices, text: l10n.syncCutText(name)),
          WarnNote(SyncLabels.exchangeProblem(problem)),
        ],
        _Numbered([
          if (problem == null)
            (
              l10n.syncArrived,
              l10n.syncArrivedText(
                data?.accounts.where((a) => !a.deleted).length ?? 0,
                data?.categories.where((c) => !c.deleted).length ?? 0,
                name,
              ),
            ),
          (l10n.syncByItself, l10n.syncByItselfText),
          (l10n.syncAnywhere, l10n.syncAnywhereText),
        ]),
      ],
    );
  }
}

class _Method extends StatelessWidget {
  const _Method();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: l10n.onboardingMethod,
      explicitChildNodes: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 72, vertical: 64),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 28,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    CapsLabel(l10n.onboardingMethod),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.onboardingMethodTitle,
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    for (final (index, (title, text))
                        in Onboard.methodLines.indexed)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          border: index == 0
                              ? null
                              : Border(top: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: 8,
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${index + 1}'.padLeft(2, '0'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: c.accentText,
                                ).amount,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 3,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    text,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.5,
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
                Row(
                  spacing: 8,
                  children: [
                    PcIcon(PcIcons.devices, size: 16, color: c.textTertiary),
                    Expanded(
                      child: Text(
                        l10n.onboardingFree,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
