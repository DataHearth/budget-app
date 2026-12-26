import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/backup.dart';
import '../app/bank_sync.dart';
import '../app/budgets.dart';
import '../app/device_sync.dart';
import '../app/preferences.dart';
import '../app/providers.dart';
import '../app/updates.dart';
import '../l10n/l10n.dart';
import '../theme/pecule_theme.dart';
import '../budget/budget_math.dart';
import '../budget/loans.dart';
import '../budget/settings.dart';
import '../core/month.dart';
import '../data/database.dart';
import '../import/bank_sync.dart';
import 'accounts/accounts_screen.dart';
import 'accounts/add_account.dart';
import 'accounts/register_screen.dart';
import 'bank/bank_key.dart';
import 'bank/bank_screen.dart';
import 'budget/budget_screen.dart';
import 'budget/category_screen.dart';
import 'budgets/budgets_panel.dart';
import 'icons.dart';
import 'import/import_screen.dart';
import 'review/review_screen.dart';
import 'labels.dart';
import 'scheduled/scheduled_screen.dart';
import 'settings/settings_screen.dart';
import 'stats/stats_screen.dart';
import 'sync/sync_line.dart';
import 'transactions/transaction_form.dart';
import 'update.dart';
import 'widgets.dart';
import 'ynab/ynab_screen.dart';

enum Destination {
  budget(PcIcons.budget),
  accounts(PcIcons.accounts),
  review(PcIcons.inbox),
  scheduled(PcIcons.repeat),
  reports(PcIcons.reports),
  bank(PcIcons.sync),
  settings(PcIcons.settings);

  const Destination(this.icon);

  final String icon;

  String get short => switch (this) {
    budget => l10n.commonBudget,
    accounts => l10n.commonAccounts,
    review => l10n.commonToReview,
    scheduled => l10n.commonScheduled,
    reports => l10n.navStatsShort,
    bank => l10n.commonBank,
    settings => l10n.commonSettings,
  };

  String get title => switch (this) {
    budget => l10n.commonBudget,
    accounts => l10n.commonAllAccounts,
    review => l10n.commonToReview,
    scheduled => l10n.commonScheduled,
    reports => l10n.commonStatistics,
    bank => l10n.commonBankSync,
    settings => l10n.commonSettings,
  };
}

/// Below this width the app is laid out for a phone, with a bottom bar.
const _railFrom = 600.0;

/// From this width the rail becomes a sidebar with labels and accounts.
const _sidebarFrom = 1100.0;

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    this.destination,
    this.section,
    this.importing = false,
    this.statement,
    this.connectBank = false,
  });

  /// Where the app opens, instead of the start screen of the preferences.
  final Destination? destination;
  final SettingsSection? section;

  /// Opens on the import of a bank file, over [destination].
  final bool importing;

  /// The bank file to import, already picked: opens on it.
  final PickedStatement? statement;

  /// Opens bank sync on the connection of a new bank.
  final bool connectBank;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  late var _destination =
      widget.destination ??
      switch (ref.read(prefsProvider).start) {
        StartScreen.budget => Destination.budget,
        StartScreen.accounts => Destination.accounts,
        StartScreen.review => Destination.review,
        StartScreen.reports => Destination.reports,
      };

  /// The settings section shown; null shows the home of « Plus ».
  late SettingsSection? _section = widget.section;

  /// Where a section opened straight from another screen leads back to.
  Destination? _settingsFrom;

  /// The account whose transactions are shown in place of the accounts.
  String? _account;

  /// Set when the transactions of all accounts were asked for, with the
  /// filter they open on.
  RegisterFilter? _across;

  /// Bumped to open the transactions of all accounts on their search.
  var _search = 0;

  /// Where the review was opened from, which its back button returns to.
  Destination? _reviewFrom;

  /// Set when the account opened is to show its reconciliation first.
  var _reconcile = false;

  /// The account a bank file is imported into, when one was chosen.
  String? _importInto;

  /// Set while a bank file is being imported, over whatever was shown.
  late bool _importing = widget.importing || widget.statement != null;

  /// The file that import starts with, until another one is asked for.
  late PickedStatement? _statement = widget.statement;

  /// The category opened over the budget, which keeps its place beneath.
  String? _category;

  /// The category whose amount is typed under the budget.
  String? _assigning;

  /// The navigation comes back up as the keypad goes down, rather than at once
  /// as it does with another screen.
  bool _navRises = false;

  /// The navigation has gone down under the keypad. Only then is it taken off:
  /// at once, the budget would jump into its place before the keypad comes.
  bool _navGone = false;

  /// Set while a YNAB budget is being taken over, over whatever was shown,
  /// which leaving it returns to.
  bool _ynab = false;

  /// Set when the bank screen is to open on the connection of a new bank.
  late bool _bankConnect = widget.connectBank;

  /// Bank connections are synced on their frequency while the app stays
  /// open, not only when it starts or comes back to the front.
  Timer? _bankTimer;

  /// Set while the paired devices are given a chance to say what they did.
  var _catchingUp = false;

  /// One at a time: two at once would enter the same occurrences twice.
  Future<void> _entering = Future.value();

  /// Below the theme that carries the metrics, which a panel opened from the
  /// shell needs.
  final _scaffold = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _backUp();
    _catchUp();
    _offerUpdate();
    _bankTimer = Timer.periodic(bankCheckEvery, (_) => _syncBanks());
    // What the end of an exchange lets through, see [_catchUp].
    ref.listenManual(deviceSyncProvider.select((s) => s.running), (was, now) {
      if ((was ?? false) && !now && !_catchingUp) _writeOwn();
    });
    // A payment just entered is charged at once, not at the next launch.
    ref.listenManual(budgetDataProvider, (_, now) {
      final data = now.value;
      if (data == null || _catchingUp || ref.read(deviceSyncProvider).running) {
        return;
      }
      final today = ref.read(todayProvider);
      if (data.accounts.any(
        (a) => loanCharges(
          a,
          data.transactions,
          today,
          scheduled: data.scheduled,
        ).isNotEmpty,
      )) {
        _enterDue();
      }
    });
  }

  @override
  void dispose() {
    _bankTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // A phone keeps the app open for days: what fell due meanwhile is entered
  // when it comes back to the front, not only at launch. todayProvider is
  // cached, so a new day has to be pushed into it first.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = ref.read(clockProvider)();
    if (dayKey(now) != dayKey(ref.read(todayProvider))) {
      ref.invalidate(todayProvider);
    }
    _backUp();
    _catchUp();
    _offerUpdate();
  }

  /// Syncs with the paired devices before the app writes anything on its own:
  /// an occurrence entered here, or a bank line imported, would win over what
  /// another device did of the same one earlier.
  Future<void> _catchUp() async {
    _catchingUp = true;
    await ref.read(deviceSyncProvider.notifier).catchUp();
    _catchingUp = false;
    if (mounted) _writeOwn();
  }

  void _writeOwn() {
    _enterDue();
    _syncBanks();
    _tellBankKey();
  }

  /// Whether a panel nobody asked for can open: not in the middle of
  /// something.
  bool get _idle {
    final typing =
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>() !=
        null;
    return !typing &&
        !_ynab &&
        !_importing &&
        _assigning == null &&
        _destination != Destination.bank &&
        !Navigator.of(context).canPop();
  }

  /// Says once of a bank connected on another device that this one lacks its
  /// key, which is never synced.
  Future<void> _tellBankKey() async {
    final repo = await ref.read(repositoryProvider.future);
    if (await repo.halfMerged() || !mounted || !_idle) return;
    if ((await ref.read(deviceDatabaseProvider).bankApp()).complete) return;
    final banks = await repo.takeMissingBankKeys();
    if (banks.isEmpty || !mounted) return;
    final add = await showMissingBankKey(_scaffold.currentContext!, [
      for (final name in {for (final b in banks) b.bank}) name,
    ]);
    // Without an application, the flow of a new bank starts with it.
    if (add && mounted) _openBank(connect: true);
  }

  /// A failure is logged by the sync itself, and tried again later.
  Future<void> _syncBanks() async {
    // Android wakes a phone's app in the background now and then, but keeps it
    // off the network: the timer would log a failure, which then holds off the
    // sync due when the app comes back. Only phones go through paused.
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) {
      return;
    }
    try {
      final repo = await ref.read(repositoryProvider.future);
      if (await repo.halfMerged() || !mounted) return;
      await ref.read(bankSyncProvider).ifDue();
    } catch (_) {}
  }

  /// A failed automatic copy is tried again at the next launch or return to
  /// the front; the settings say when the last one was taken.
  Future<void> _backUp() async {
    try {
      await ref.read(backupsProvider).ifDue();
    } catch (_) {}
  }

  /// Offers a newer build once, unless the user is in the middle of
  /// something: it then waits for the next time the app comes to the front.
  Future<void> _offerUpdate() async {
    await ref.read(updatesProvider).ifDue();
    if (!mounted) return;
    final build = ref.read(updateProvider)?.build;
    final prefs = ref.read(prefsProvider);
    if (build == null || !prefs.updateCheck || build == prefs.updateOffered) {
      return;
    }
    if (!_idle) return;
    await showUpdate(_scaffold.currentContext!);
  }

  Future<void> _enterDue() =>
      _entering = _entering.catchError((_) {}).then((_) async {
        if (!mounted) return;
        final repo = await ref.read(repositoryProvider.future);
        if (!mounted) return;
        await repo.enterDue(ref.read(todayProvider));
        if (!mounted) return;
        await repo.enterLoanCharges(ref.read(todayProvider));
        await repo.ensureCardCategories();
      });

  void _go(Destination destination) {
    setState(() {
      if (destination == Destination.review && _destination != destination) {
        _reviewFrom = _destination;
      }
      _destination = destination;
      _category = null;
      _assigning = null;
      _account = null;
      _across = null;
      _reconcile = false;
      _importing = false;
      _ynab = false;
      _section = null;
      _settingsFrom = null;
      _bankConnect = false;
    });
  }

  /// Opens bank sync, on the connection of a new bank when [connect].
  void _openBank({bool connect = false}) {
    _go(Destination.bank);
    setState(() => _bankConnect = connect);
  }

  /// Opens [section] of the settings from another screen, which its back
  /// button returns to on a phone.
  void _openSettings(SettingsSection section) {
    setState(() {
      _assigning = null;
      _settingsFrom = _destination == Destination.settings
          ? null
          : _destination;
      _destination = Destination.settings;
      _section = section;
      _account = null;
      _across = null;
      _importing = false;
      _ynab = false;
    });
  }

  void _import([String? accountId]) => setState(() {
    _assigning = null;
    _importing = true;
    _statement = null;
    _importInto = accountId ?? _account;
  });

  void _openReview() => _go(Destination.review);

  /// The transactions of all accounts, on their search.
  void _openSearch() {
    _showAcross(RegisterFilter.all);
    setState(() => _search++);
  }

  void _showAcross(RegisterFilter filter) {
    if (filter == RegisterFilter.toReview) return _openReview();
    setState(() {
      _assigning = null;
      _destination = Destination.accounts;
      _account = null;
      _across = filter;
      _reconcile = false;
      _importing = false;
      _ynab = false;
    });
  }

  void _openAccount(String accountId, {bool reconcile = false}) {
    setState(() {
      _assigning = null;
      _destination = Destination.accounts;
      _account = accountId;
      _across = null;
      _reconcile = reconcile;
      _importing = false;
      _ynab = false;
    });
  }

  void _openYnab() => setState(() => _ynab = true);

  /// Opens the form from [inner], under the theme that carries the
  /// metrics: the shell's own context sits above it.
  void _addTransaction(BuildContext inner) {
    showTransactionForm(inner, ref, accountId: _account);
  }

  void _openCategory(String categoryId) => setState(() {
    _category = categoryId;
    _assigning = null;
  });

  void _assign(String? categoryId) => setState(() {
    if (_assigning == null) _navGone = false;
    _assigning = categoryId;
    _navRises = categoryId == null;
  });

  void _closeCategory() => setState(() => _category = null);

  /// Whether the screen shown answers the system back itself: to close what
  /// it opened, or to return where it was reached from. Mirrors the back
  /// callbacks handed to the screens in [build].
  bool _screenTakesBack({required bool wide, required bool sidebar}) =>
      _ynab ||
      _importing ||
      switch (_destination) {
        Destination.budget => _category != null || _assigning != null,
        Destination.accounts when _account != null => !sidebar,
        Destination.accounts => _across != null && !wide,
        Destination.review || Destination.scheduled => !wide,
        Destination.bank => true,
        Destination.settings => !wide && _section != null,
        Destination.reports => false,
      };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= _railFrom;
    final sidebar = width >= _sidebarFrom;
    final theme = Theme.of(context);
    final platform = theme.platform;
    final desktop =
        platform == TargetPlatform.linux ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.windows;
    final metrics = PeculeMetrics.of(
      form: desktop
          ? PeculeForm.desktop
          : wide
          ? PeculeForm.tablet
          : PeculeForm.phone,
      ios: platform == TargetPlatform.iOS || platform == TargetPlatform.macOS,
      wide: wide,
      compact: ref.watch(prefsProvider).compact,
    );

    final screen = switch (_destination) {
      _ when _ynab => YnabScreen(
        wide: wide,
        onExit: () => setState(() => _ynab = false),
        onOpenBudget: () => _go(Destination.budget),
        onOpenBank: _openBank,
        onOpenDevices: () => _openSettings(SettingsSection.devices),
      ),
      _ when _importing => ImportScreen(
        wide: wide,
        desktop: desktop,
        accountId: _importInto,
        file: _statement,
        onExit: () => setState(() => _importing = false),
        onOpenReview: _openReview,
        onOpenBudget: () => _go(Destination.budget),
        onOpenAccount: _openAccount,
        onOpenYnab: _openYnab,
        onConnectBank: () => _openBank(connect: true),
      ),
      Destination.budget => IndexedStack(
        index: _category == null ? 0 : 1,
        sizing: StackFit.expand,
        children: [
          BudgetScreen(
            wide: wide,
            assigning: _assigning,
            onAssign: _assign,
            onOpenCategory: _openCategory,
            onOpenReview: _openReview,
            onOpenUncategorized: () =>
                _showAcross(RegisterFilter.uncategorised),
            onOpenScheduled: () => _go(Destination.scheduled),
            onManageCategories: () => _openSettings(SettingsSection.categories),
          ),
          if (_category case final id?)
            PopScope(
              canPop: false,
              onPopInvokedWithResult: (popped, _) {
                if (!popped) _closeCategory();
              },
              child: CategoryScreen(
                key: ValueKey(id),
                categoryId: id,
                wide: wide,
                desktop: desktop,
                onBack: _closeCategory,
                onOpen: _openCategory,
              ),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
      Destination.accounts when _account != null => RegisterScreen(
        key: ValueKey(_account),
        accountId: _account!,
        wide: wide,
        desktop: sidebar,
        reconcile: _reconcile,
        // The sidebar lists the accounts and leads back to them.
        onBack: sidebar ? null : () => _go(Destination.accounts),
        onGone: () => _go(Destination.accounts),
        onImport: _import,
        onOpenBank: _openBank,
      ),
      Destination.accounts when _across != null => RegisterScreen(
        key: ValueKey((_across, _search)),
        filter: _across!,
        focusSearch: _search > 0,
        wide: wide,
        desktop: sidebar,
        onBack: wide ? null : () => _go(Destination.accounts),
        onImport: _import,
        onOpenBank: _openBank,
      ),
      Destination.accounts => AccountsScreen(
        wide: wide,
        desktop: sidebar,
        onOpen: _openAccount,
        onReconcile: (id) => _openAccount(id, reconcile: true),
        onShowAcross: _showAcross,
        onImport: _import,
        onOpenScheduled: () => _go(Destination.scheduled),
        onConnectBank: () => _openBank(connect: true),
      ),
      Destination.review => ReviewScreen(
        wide: wide,
        desktop: sidebar,
        onBack: wide
            ? null
            : () => _go(switch (_reviewFrom) {
                final from? when from != Destination.review => from,
                _ => Destination.accounts,
              }),
        onImport: _import,
        onOpenBank: _openBank,
      ),
      Destination.scheduled => ScheduledScreen(
        wide: wide,
        desktop: sidebar,
        onBack: wide ? null : () => _go(Destination.accounts),
      ),
      Destination.reports => StatsScreen(wide: wide, desktop: sidebar),
      Destination.bank => BankScreen(
        key: ValueKey(_bankConnect),
        wide: wide,
        connect: _bankConnect,
        onBack: wide ? null : () => _go(Destination.settings),
        onLeave: () => _go(Destination.budget),
        onOpenReview: _openReview,
        onImport: _import,
      ),
      Destination.settings => SettingsScreen(
        wide: wide,
        desktop: desktop && wide,
        section: _section,
        onSection: (section) => setState(() {
          _section = section;
          if (section == null) _settingsFrom = null;
        }),
        onBack: switch (_settingsFrom) {
          final from? => () => _go(from),
          null => null,
        },
        onOpenReview: _openReview,
        onOpenScheduled: () => _go(Destination.scheduled),
        onImport: _import,
        onOpenBank: _openBank,
        onOpenYnab: _openYnab,
      ),
    };

    // The keypad of the budget takes the place of the navigation.
    final typing =
        _assigning != null &&
        _destination == Destination.budget &&
        !_ynab &&
        !_importing;

    // Back on the root of a tab goes to the budget; only the budget's own
    // root leaves the app. Every PopScope of the route hears a back that one
    // of them holds, so this one stands aside when the screen answers it.
    final root = !_screenTakesBack(wide: wide, sidebar: sidebar);
    final home = root && _destination == Destination.budget;
    return PopScope(
      canPop: home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && root && !home) _go(Destination.budget);
      },
      child: Theme(
        data: theme.copyWith(
          extensions: [theme.extension<PeculeColors>()!, metrics],
        ),
        child: Builder(
          builder: (context) => Scaffold(
            key: _scaffold,
            body: wide
                ? _WideFrame(
                    nav: sidebar
                        ? _Sidebar(
                            current: _destination,
                            account: _account,
                            across: _across,
                            onGo: _go,
                            onSearch: _openSearch,
                            onOpenSettings: _openSettings,
                            onOpenAccount: _openAccount,
                            onAdd: () => _addTransaction(context),
                            onConnectBank: () => _openBank(connect: true),
                          )
                        : _Rail(
                            current: _destination,
                            onGo: _go,
                            onAdd: () => _addTransaction(context),
                          ),
                    screen: screen,
                  )
                : screen,
            bottomNavigationBar: wide || (typing && _navGone)
                ? null
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: _navRises ? 0 : 1, end: typing ? 0 : 1),
                    duration: dockDuration,
                    curve: dockCurve,
                    onEnd: typing
                        ? () => setState(() => _navGone = true)
                        : null,
                    // The keypad stood clear of the system bar: the
                    // navigation starts from there, or the keypad would jump.
                    builder: (context, shown, child) => ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      child: ClipRect(
                        child: ColoredBox(
                          color: context.colors.surface,
                          child: Align(
                            alignment: Alignment.topCenter,
                            heightFactor: shown,
                            child: Opacity(opacity: shown, child: child),
                          ),
                        ),
                      ),
                    ),
                    child: IgnorePointer(
                      ignoring: typing,
                      child: _BottomBar(
                        current: _destination,
                        onGo: _go,
                        onAdd: () => _addTransaction(context),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The wide layouts, drawn under the system bars: the rail or the sidebar
/// runs under them and keeps its own content clear of them, and the screen
/// beside it is kept clear of every one of them here, once, so that no
/// screen insets itself from them.
class _WideFrame extends StatelessWidget {
  const _WideFrame({required this.nav, required this.screen});

  final Widget nav;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        nav,
        Expanded(
          child: _StatusBand(
            height: bars.top,
            page: context.colors.background,
            child: Padding(
              padding: EdgeInsets.only(right: bars.right, bottom: bars.bottom),
              child: MediaQuery.removePadding(
                context: context,
                removeLeft: true,
                removeTop: true,
                removeRight: true,
                removeBottom: true,
                child: screen,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lays its child out below a band of [height], the status bar's, painted
/// in the colour found at the top edge of the child: the surface of a
/// screen's header, or the [page] where a screen has none.
class _StatusBand extends SingleChildRenderObjectWidget {
  const _StatusBand({
    required this.height,
    required this.page,
    required super.child,
  });

  final double height;
  final Color page;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStatusBand(height, page);

  @override
  void updateRenderObject(BuildContext context, _RenderStatusBand band) => band
    ..height = height
    ..page = page;
}

class _RenderStatusBand extends RenderShiftedBox {
  _RenderStatusBand(this._height, this._page) : super(null);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  Color _page;
  set page(Color value) {
    if (value == _page) return;
    _page = value;
    markNeedsPaint();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null) return;
    child.layout(constraints.deflate(EdgeInsets.only(top: _height)));
    (child.parentData! as BoxParentData).offset = Offset(0, _height);
  }

  /// The colour of what the child paints at its top left corner, found as a
  /// tap there would find it. What scrolls is left out: it passes under the
  /// band, which would change colour without being repainted.
  Color _top(RenderBox child) {
    final result = BoxHitTestResult();
    child.hitTest(result, position: const Offset(1, 0.5));
    Color? found;
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderAbstractViewport) {
        found = null;
        continue;
      }
      if (found != null) continue;
      final color = switch (target) {
        RenderDecoratedBox(
          decoration: BoxDecoration(:final color?),
          position: DecorationPosition.background,
        ) =>
          color,
        RenderPhysicalShape(:final color) => color,
        RenderPhysicalModel(:final color) => color,
        _ => null,
      };
      if (color != null && color.a > 0) found = color;
    }
    return found ?? _page;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final child = this.child;
    if (_height <= 0 || child == null) return;
    context.canvas.drawRect(
      offset & Size(size.width, _height),
      Paint()..color = _top(child),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.icon,
    required this.selected,
    required this.width,
    required this.height,
    required this.radius,
  });

  final String icon;
  final bool selected;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ios = context.metrics.ios;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected && !ios ? c.accentSoft : null,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: PcIcon(
        icon,
        size: 24,
        color: !selected
            ? c.textTertiary
            : ios
            ? c.accent
            : c.accentText,
      ),
    );
  }
}

/// The label under a tab or a rail item: tinted with the accent when it is
/// current on iOS, darker on Android, whose pill already says it.
Color _navLabel(BuildContext context, bool selected) {
  final c = context.colors;
  if (!selected) return c.textTertiary;
  return context.metrics.ios ? c.accent : c.text;
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.onGo,
    required this.onAdd,
  });

  final Destination current;
  final ValueChanged<Destination> onGo;
  final VoidCallback onAdd;

  static const _tabs = [
    Destination.budget,
    Destination.accounts,
    Destination.reports,
    Destination.settings,
  ];

  /// Screens without a tab of their own light the tab they are reached from.
  Destination get _lit => switch (current) {
    Destination.scheduled || Destination.review => Destination.accounts,
    Destination.bank => Destination.settings,
    _ => current,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: context.metrics.navHeight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final tab in _tabs) ...[
                  if (tab == Destination.reports)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: _AddButton(
                        onTap: onAdd,
                        width: 52,
                        height: 44,
                        radius: context.metrics.ios ? 22 : 14,
                      ),
                    ),
                  Expanded(
                    child: Tappable(
                      onTap: () => onGo(tab),
                      selected: tab == _lit,
                      child: SizedBox(
                        height: 52,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 3,
                          children: [
                            _NavPill(
                              icon: tab.icon,
                              selected: tab == _lit,
                              width: 56,
                              height: 30,
                              radius: 15,
                            ),
                            _NavLabel(
                              tab == Destination.settings
                                  ? l10n.commonMore
                                  : tab.short,
                              selected: tab == _lit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The square accent button that opens a new transaction.
class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.onTap,
    required this.width,
    required this.height,
    required this.radius,
  });

  final VoidCallback onTap;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: l10n.commonNewTransaction,
      child: Material(
        color: c.accent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: width,
            height: height,
            child: Center(
              child: PcIcon(PcIcons.plus, size: 24, color: c.onAccent),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name under the icon of a navigation item. The item keeps its height
/// whatever the size of text: a larger one, from the system or from the
/// app's own setting, shrinks the name into what is left of it.
class _NavLabel extends StatelessWidget {
  const _NavLabel(
    this.label, {
    required this.selected,
    this.excludeSemantics = false,
  });

  final String label;
  final bool selected;
  final bool excludeSemantics;

  @override
  Widget build(BuildContext context) => Flexible(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: ExcludeSemantics(
        excluding: excludeSemantics,
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _navLabel(context, selected),
          ),
        ),
      ),
    ),
  );
}

class _Rail extends ConsumerWidget {
  const _Rail({required this.current, required this.onGo, required this.onAdd});

  final Destination current;
  final ValueChanged<Destination> onGo;
  final VoidCallback onAdd;

  Widget _entry(
    BuildContext context, {
    required String label,
    required String icon,
    required bool selected,
    required VoidCallback onTap,
    String? semanticLabel,
    int count = 0,
  }) {
    final item = Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: count > 0 ? reviewEntry(label, count) : semanticLabel,
      child: SizedBox(
        width: 72,
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            _NavPill(
              icon: icon,
              selected: selected,
              width: 40,
              height: 40,
              radius: context.metrics.radiusLarge,
            ),
            _NavLabel(
              label,
              selected: selected,
              excludeSemantics: semanticLabel != null || count > 0,
            ),
          ],
        ),
      ),
    );
    if (count == 0) return item;
    return Stack(
      children: [
        item,
        Positioned(top: 4, right: 10, child: CountBadge(count)),
      ],
    );
  }

  Widget _item(
    BuildContext context,
    Destination destination, {
    int count = 0,
  }) => _entry(
    context,
    label: destination.short,
    icon: destination.icon,
    selected: destination == current,
    count: count,
    onTap: () => onGo(destination),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = ref.watch(hideAmountsProvider);
    return Container(
      // A display cutout on the left widens the rail rather than crowd it.
      width: 80 + MediaQuery.paddingOf(context).left,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 12),
          child: Column(
            spacing: 4,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _AddButton(
                  onTap: onAdd,
                  width: 56,
                  height: 56,
                  radius: 16,
                ),
              ),
              _item(context, Destination.budget),
              _item(context, Destination.accounts),
              _item(
                context,
                Destination.review,
                count: ref.watch(reviewCountProvider),
              ),
              _item(context, Destination.scheduled),
              _item(context, Destination.reports),
              const Spacer(),
              _entry(
                context,
                label: l10n.importAmounts,
                icon: hidden ? PcIcons.eyeOff : PcIcons.eye,
                selected: false,
                semanticLabel: hidden
                    ? l10n.navShowAmounts
                    : l10n.navHideAmounts,
                onTap: ref.read(hideAmountsProvider.notifier).toggle,
              ),
              _item(context, Destination.bank),
              _item(context, Destination.settings),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.current,
    required this.account,
    required this.across,
    required this.onGo,
    required this.onSearch,
    required this.onOpenSettings,
    required this.onOpenAccount,
    required this.onAdd,
    required this.onConnectBank,
  });

  final Destination current;
  final String? account;
  final RegisterFilter? across;
  final ValueChanged<Destination> onGo;
  final VoidCallback onSearch;
  final ValueChanged<SettingsSection> onOpenSettings;
  final ValueChanged<String> onOpenAccount;
  final VoidCallback onAdd;
  final VoidCallback onConnectBank;

  Widget _item(
    BuildContext context, {
    required String label,
    required String icon,
    required bool selected,
    required VoidCallback onTap,
    double height = 38,
    int count = 0,
    String? sub,
  }) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: count > 0 ? reviewEntry(label, count) : null,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          spacing: 10,
          children: [
            PcIcon(icon, color: selected ? c.accentText : c.text),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? c.accentText : c.text,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: c.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            if (count > 0) CountBadge(count, soft: true),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = ref.watch(hideAmountsProvider);
    final waiting = ref.watch(reviewCountProvider);
    final data = ref.watch(budgetDataProvider).value;
    final balances = data == null
        ? const <String, int>{}
        : accountBalances(data);
    final open = [
      for (final a in data?.accounts ?? const <AccountRow>[])
        if (!a.deleted && a.closedOn == null) a,
    ];
    final accounts = [
      for (final a in open)
        if (a.pinned) a,
      for (final a in open)
        if (!a.pinned) a,
    ];
    final attention = ref.watch(accountAttentionProvider);
    final connections = (data?.bankConnections ?? const []).where(
      (b) => !b.deleted,
    );
    final linked = {
      for (final l in data?.bankLinks ?? const <BankLinkRow>[])
        if (!l.deleted && connections.any((b) => b.id == l.connectionId))
          l.accountId,
    };
    final times = ref.watch(bankDeviceProvider).value?.times ?? const {};
    final lastSync = [for (final b in connections) times[b.id]?.success]
        .nonNulls
        .fold<DateTime?>(
          null,
          (last, t) => last == null || t.isAfter(last) ? t : last,
        );

    return Container(
      width: 248 + MediaQuery.paddingOf(context).left,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BudgetSwitcher(
              name:
                  (data == null ? null : readSettings(data.settings).name) ??
                  l10n.settingsUntitled,
              onOpenSettings: onOpenSettings,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                      child: InkWell(
                        onTap: onAdd,
                        borderRadius: BorderRadius.circular(
                          context.metrics.radius,
                        ),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            spacing: 10,
                            children: [
                              PcIcon(PcIcons.plus, size: 16, color: c.onAccent),
                              Text(
                                l10n.commonNewTransaction,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.onAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Tappable(
                      onTap: onSearch,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(
                            context.metrics.radius,
                          ),
                        ),
                        child: Row(
                          spacing: 8,
                          children: [
                            PcIcon(
                              PcIcons.search,
                              size: 16,
                              color: c.textTertiary,
                            ),
                            Text(
                              l10n.settingsSearchShort,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  for (final destination in const [
                    Destination.budget,
                    Destination.reports,
                    Destination.accounts,
                    Destination.review,
                    Destination.scheduled,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _item(
                        context,
                        label: destination.title,
                        icon: destination.icon,
                        selected:
                            destination == current &&
                            (destination != Destination.accounts ||
                                account == null),
                        count: destination == Destination.review ? waiting : 0,
                        onTap: () => onGo(destination),
                      ),
                    ),
                  for (final (kind, label) in [
                    ('cash', l10n.accountsCashFamily),
                    ('credit', l10n.accountsCreditFamily),
                    ('tracking', l10n.commonTracking),
                  ])
                    if (accounts.any((a) => a.kind == kind)) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 16, 10, 6),
                        child: Row(
                          children: [
                            Expanded(child: CapsLabel(label)),
                            Amount(
                              accounts
                                  .where((a) => a.kind == kind)
                                  .fold(
                                    0,
                                    (sum, a) => sum + (balances[a.id] ?? 0),
                                  ),
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final account in accounts.where(
                        (a) => a.kind == kind,
                      ))
                        Tappable(
                          onTap: () => onOpenAccount(account.id),
                          selected: account.id == this.account,
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: account.id == this.account
                                  ? c.accentSoft
                                  : null,
                              borderRadius: BorderRadius.circular(
                                context.metrics.radius,
                              ),
                            ),
                            child: Row(
                              spacing: 10,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: linked.contains(account.id)
                                        ? c.ok
                                        : c.line,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    account.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                if (attention[account.id] case final asked?)
                                  CountBadge(
                                    asked.toReview + asked.uncategorized,
                                    soft: true,
                                    semanticLabel: attentionLabel(asked),
                                  ),
                                Amount(
                                  balances[account.id] ?? 0,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: (balances[account.id] ?? 0) < 0
                                        ? c.bad
                                        : c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Tappable(
                      onTap: () =>
                          showAddAccount(context, onConnectBank: onConnectBank),
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          spacing: 8,
                          children: [
                            PcIcon(PcIcons.plus, size: 16, color: c.accentText),
                            Text(
                              l10n.commonAddAccount,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: c.accentText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Column(
                spacing: 2,
                children: [
                  _item(
                    context,
                    label: hidden ? l10n.navShowAmounts : l10n.navHideAmounts,
                    icon: hidden ? PcIcons.eyeOff : PcIcons.eye,
                    selected: false,
                    height: 44,
                    onTap: ref.read(hideAmountsProvider.notifier).toggle,
                  ),
                  for (final destination in const [
                    Destination.bank,
                    Destination.settings,
                  ])
                    _item(
                      context,
                      label: destination.title,
                      icon: destination.icon,
                      selected: destination == current,
                      height: 44,
                      onTap: () => onGo(destination),
                      sub:
                          destination == Destination.bank &&
                              connections.isNotEmpty
                          ? BankLabels.sidebarSub(
                              lastSync,
                              ref.read(clockProvider)(),
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The budget open, at the top of the sidebar, and the menu it unfolds.
class _BudgetSwitcher extends ConsumerWidget {
  const _BudgetSwitcher({required this.name, required this.onOpenSettings});

  final String name;
  final ValueChanged<SettingsSection> onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final sync = ref.watch(deviceSyncProvider.select(sidebarSyncLine));
    final (dot, _) = standingColors(
      c,
      ref.watch(deviceSyncProvider.select((s) => s.standing)),
    );
    final budgets = ref.watch(budgetsProvider);
    final item = MenuItemButton.styleFrom(
      minimumSize: Size(224, m.controlHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
    Widget action(String icon, String label, VoidCallback onPressed) =>
        MenuItemButton(
          onPressed: onPressed,
          style: item,
          leadingIcon: PcIcon(icon, size: 16, color: c.text),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: c.text,
            ),
          ),
        );
    return MenuAnchor(
      alignmentOffset: const Offset(8, -6),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(m.radius),
            side: BorderSide(color: c.line),
          ),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: CapsLabel(l10n.settingsBudgetsHere),
        ),
        for (final b in ref.watch(budgetEntriesProvider))
          Semantics(
            checked: b.open,
            child: MenuItemButton(
              onPressed: b.open ? () {} : () => budgets.switchTo(b.id),
              style: item.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(224, 44)),
                visualDensity: VisualDensity.standard,
                backgroundColor: WidgetStatePropertyAll(
                  b.open ? c.accentSoft : null,
                ),
              ),
              trailingIcon: b.open
                  ? PcIcon(PcIcons.check, size: 16, color: c.accentText)
                  : null,
              child: SizedBox(
                width: 176,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: b.open ? FontWeight.w600 : FontWeight.w500,
                        color: b.open ? c.accentText : c.text,
                      ),
                    ),
                    if (b.open ? l10n.settingsBudgetOpen : b.closed
                        case final note?)
                      Text(
                        note,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: c.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        action(PcIcons.plus, l10n.commonNewBudget, budgets.create),
        action(
          PcIcons.devices,
          l10n.syncJoin,
          () => budgets.create(joining: true),
        ),
        action(PcIcons.edit, l10n.budgetsManage, () => showBudgets(context)),
        Container(
          height: 1,
          width: 224,
          margin: const EdgeInsets.symmetric(vertical: 4),
          color: c.line,
        ),
        action(
          PcIcons.devices,
          l10n.settingsDevices,
          () => onOpenSettings(SettingsSection.devices),
        ),
        action(
          PcIcons.settings,
          l10n.settingsBudgetSettings,
          () => onOpenSettings(SettingsSection.budget),
        ),
      ],
      builder: (context, menu, _) => Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Semantics(
          expanded: menu.isOpen,
          value: sync,
          child: Tappable(
            radius: 0,
            semanticLabel: l10n.settingsSwitchBudget(name),
            onTap: () => menu.isOpen ? menu.close() : menu.open(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: ExcludeSemantics(
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: PcIcon(PcIcons.budget, color: c.onAccent),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            spacing: 6,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: dot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  sync,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: menu.isOpen ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      curve: peculeCurve,
                      child: PcIcon(
                        PcIcons.chevD,
                        size: 16,
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
