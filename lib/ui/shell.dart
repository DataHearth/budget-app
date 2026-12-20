import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/backup.dart';
import '../app/bank_sync.dart';
import '../app/preferences.dart';
import '../app/providers.dart';
import '../theme/pecule_theme.dart';
import '../budget/budget_math.dart';
import '../budget/settings.dart';
import '../core/month.dart';
import '../data/database.dart';
import 'accounts/accounts_screen.dart';
import 'accounts/add_account.dart';
import 'accounts/register_screen.dart';
import 'bank/bank_screen.dart';
import 'budget/budget_screen.dart';
import 'budget/category_screen.dart';
import 'icons.dart';
import 'import/import_screen.dart';
import 'labels.dart';
import 'scheduled/scheduled_screen.dart';
import 'settings/settings_screen.dart';
import 'stats/stats_screen.dart';
import 'transactions/transaction_form.dart';
import 'widgets.dart';
import 'ynab/ynab_screen.dart';

enum Destination {
  budget('Budget', 'Budget', PcIcons.budget),
  accounts('Comptes', 'Tous les comptes', PcIcons.accounts),
  scheduled('Planifiées', 'Planifiées', PcIcons.repeat),
  reports('Stats', 'Statistiques', PcIcons.reports),
  bank('Banque', 'Synchro bancaire', PcIcons.sync),
  settings('Réglages', 'Réglages', PcIcons.settings);

  const Destination(this.short, this.title, this.icon);

  final String short;
  final String title;
  final String icon;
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
    this.connectBank = false,
  });

  /// Where the app opens, instead of the start screen of the preferences.
  final Destination? destination;
  final SettingsSection? section;

  /// Opens on the import of a bank file, over [destination].
  final bool importing;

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
        StartScreen.accounts || StartScreen.review => Destination.accounts,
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

  /// Set when the account opened is to show its reconciliation first.
  var _reconcile = false;

  /// The account a bank file is imported into, when one was chosen.
  String? _importInto;

  /// Set while a bank file is being imported, over whatever was shown.
  late bool _importing = widget.importing;

  /// The category opened over the budget, which keeps its place beneath.
  String? _category;

  /// Set while a YNAB budget is being taken over, over whatever was shown,
  /// which leaving it returns to.
  bool _ynab = false;

  /// Set when the bank screen is to open on the connection of a new bank.
  late bool _bankConnect = widget.connectBank;

  /// Bank connections are synced on their frequency while the app stays
  /// open, not only when it starts or comes back to the front.
  Timer? _bankTimer;

  @override
  void initState() {
    super.initState();
    if (widget.destination == null &&
        ref.read(prefsProvider).start == StartScreen.review) {
      _across = RegisterFilter.toReview;
    }
    WidgetsBinding.instance.addObserver(this);
    _enterDue();
    _backUp();
    _syncBanks();
    _bankTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _syncBanks(),
    );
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
    _enterDue();
    _backUp();
    _syncBanks();
  }

  /// A failure is logged by the sync itself, and tried again later.
  Future<void> _syncBanks() async {
    try {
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

  Future<void> _enterDue() async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.enterDue(ref.read(todayProvider));
    await repo.ensureCardCategories();
  }

  void _go(Destination destination) {
    setState(() {
      _destination = destination;
      _category = null;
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
    _importing = true;
    _importInto = accountId ?? _account;
  });

  void _showAcross(RegisterFilter filter) {
    setState(() {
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

  void _openCategory(String categoryId) =>
      setState(() => _category = categoryId);

  void _closeCategory() => setState(() => _category = null);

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
        onExit: () => setState(() => _importing = false),
        onOpenReview: () => _showAcross(RegisterFilter.toReview),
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
            onOpenCategory: _openCategory,
            onOpenReview: () => _showAcross(RegisterFilter.toReview),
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
        key: ValueKey(_across),
        filter: _across!,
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
        onOpenReview: () => _showAcross(RegisterFilter.toReview),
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
        onOpenReview: () => _showAcross(RegisterFilter.toReview),
        onOpenScheduled: () => _go(Destination.scheduled),
        onImport: _import,
        onOpenBank: _openBank,
        onOpenYnab: _openYnab,
      ),
    };

    return Theme(
      data: theme.copyWith(
        extensions: [theme.extension<PeculeColors>()!, metrics],
      ),
      child: Builder(
        builder: (context) => Scaffold(
          body: wide
              ? Row(
                  children: [
                    sidebar
                        ? _Sidebar(
                            current: _destination,
                            account: _account,
                            across: _across,
                            onShowAcross: _showAcross,
                            onGo: _go,
                            onOpenAccount: _openAccount,
                            onAdd: () => _addTransaction(context),
                            onConnectBank: () => _openBank(connect: true),
                          )
                        : _Rail(
                            current: _destination,
                            across: _across,
                            onShowAcross: _showAcross,
                            onGo: _go,
                            onAdd: () => _addTransaction(context),
                          ),
                    Expanded(child: screen),
                  ],
                )
              : screen,
          bottomNavigationBar: wide
              ? null
              : _BottomBar(
                  current: _destination,
                  onGo: _go,
                  onAdd: () => _addTransaction(context),
                ),
        ),
      ),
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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? c.accentSoft : null,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: PcIcon(
        icon,
        size: 24,
        color: selected ? c.accentText : c.textTertiary,
      ),
    );
  }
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
    Destination.scheduled => Destination.accounts,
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
                      child: _AddButton(onTap: onAdd),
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
                            Text(
                              tab == Destination.settings ? 'Plus' : tab.short,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: tab == _lit ? c.text : c.textTertiary,
                              ),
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
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Nouvelle opération',
      child: Material(
        color: c.accent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox.square(
            dimension: 52,
            child: Center(
              child: PcIcon(PcIcons.plus, size: 24, color: c.onAccent),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rail extends ConsumerWidget {
  const _Rail({
    required this.current,
    required this.across,
    required this.onGo,
    required this.onShowAcross,
    required this.onAdd,
  });

  final Destination current;
  final RegisterFilter? across;
  final ValueChanged<Destination> onGo;
  final ValueChanged<RegisterFilter> onShowAcross;
  final VoidCallback onAdd;

  bool get _reviewing =>
      current == Destination.accounts && across == RegisterFilter.toReview;

  Widget _item(BuildContext context, Destination destination) => _entry(
    context,
    label: destination.short,
    icon: destination.icon,
    selected:
        destination == current &&
        (destination != Destination.accounts || !_reviewing),
    onTap: () => onGo(destination),
  );

  Widget _entry(
    BuildContext context, {
    required String label,
    required String icon,
    required bool selected,
    required VoidCallback onTap,
    int count = 0,
  }) {
    final c = context.colors;
    final item = Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: count > 0 ? reviewEntry(label, count) : null,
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
              width: 56,
              height: 32,
              radius: 16,
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? c.text : c.textTertiary,
              ),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = ref.watch(hideAmountsProvider);
    final asked = totalAttention(ref.watch(accountAttentionProvider).values);
    final waiting = asked.toReview + asked.uncategorized;
    return Container(
      width: 80,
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
                child: _AddButton(onTap: onAdd),
              ),
              _item(context, Destination.budget),
              _item(context, Destination.accounts),
              _entry(
                context,
                label: AccountLabels.review,
                icon: PcIcons.inbox,
                selected: _reviewing,
                count: waiting,
                onTap: () => onShowAcross(RegisterFilter.toReview),
              ),
              _item(context, Destination.scheduled),
              _item(context, Destination.reports),
              const Spacer(),
              IconAction(
                icon: PcIcon(hidden ? PcIcons.eyeOff : PcIcons.eye, size: 24),
                label: hidden
                    ? 'Afficher les montants'
                    : 'Masquer les montants',
                selected: hidden,
                size: 56,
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
    required this.onShowAcross,
    required this.onGo,
    required this.onOpenAccount,
    required this.onAdd,
    required this.onConnectBank,
  });

  final Destination current;
  final String? account;
  final RegisterFilter? across;
  final ValueChanged<RegisterFilter> onShowAcross;
  final ValueChanged<Destination> onGo;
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
        height: height,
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
                mainAxisAlignment: MainAxisAlignment.center,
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
    final asked = totalAttention(ref.watch(accountAttentionProvider).values);
    final waiting = asked.toReview + asked.uncategorized;
    final data = ref.watch(budgetDataProvider).value;
    final balances = data == null
        ? const <String, int>{}
        : accountBalances(data);
    final reviewing =
        current == Destination.accounts && across == RegisterFilter.toReview;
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
      width: 248,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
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
                        (data == null
                                ? null
                                : readSettings(data.settings).name) ??
                            Prefs.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        Prefs.onlyHere,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(context.metrics.radius),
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
                              'Nouvelle opération',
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
                for (final destination in const [
                  Destination.budget,
                  Destination.reports,
                  Destination.accounts,
                  null,
                  Destination.scheduled,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: destination == null
                        ? _item(
                            context,
                            label: AccountLabels.review,
                            icon: PcIcons.inbox,
                            selected: reviewing,
                            onTap: () => onShowAcross(RegisterFilter.toReview),
                            count: waiting,
                          )
                        : _item(
                            context,
                            label: destination.title,
                            icon: destination.icon,
                            selected:
                                destination == current &&
                                (destination != Destination.accounts ||
                                    (account == null && !reviewing)),
                            onTap: () => onGo(destination),
                          ),
                  ),
                for (final (kind, label) in const [
                  ('cash', 'Liquidités'),
                  ('credit', 'Crédit'),
                  ('tracking', 'Suivi'),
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
                    for (final account in accounts.where((a) => a.kind == kind))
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
                            'Ajouter un compte',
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
                  label: hidden
                      ? 'Afficher les montants'
                      : 'Masquer les montants',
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
    );
  }
}
