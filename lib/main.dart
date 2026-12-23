import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_switcher.dart';
import 'app/budgets.dart';
import 'app/preferences.dart';
import 'app/providers.dart';
import 'budget/settings.dart';
import 'core/money.dart';
import 'core/month.dart';
import 'data/budget_files.dart';
import 'data/demo_seed.dart';
import 'data/device_database.dart';
import 'l10n/l10n.dart';
import 'theme/pecule_theme.dart';
import 'ui/budgets/broken_device.dart';
import 'ui/budgets/budgets_panel.dart';
import 'ui/language.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'ui/settings/lock.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _launch();
}

Future<void> _launch() async {
  final device = DeviceDatabase.defaults();
  final budgets = Budgets(device, const BudgetFiles());
  try {
    await budgets.load();
  } catch (error) {
    // Not opened anyway: the lock is among what cannot be read.
    debugPrint('Device: $error');
    try {
      await device.close();
    } catch (_) {}
    runApp(
      ProviderScope(
        child: BrokenDeviceApp(
          onReset: () async {
            await DeviceDatabase.setAside();
            await _launch();
          },
        ),
      ),
    );
    return;
  }
  if (kDebugMode && budgets.open!.needsSetup) {
    final container = budgets.open!.container;
    await seedDemoBudget(await container.read(repositoryProvider.future));
    await budgets.keep();
  }
  runApp(BudgetsApp(budgets));
}

/// The app on the budget open. Opening another one starts it over: nothing on
/// screen outlives a budget.
class BudgetsApp extends StatefulWidget {
  const BudgetsApp(this.budgets, {super.key});

  final Budgets budgets;

  @override
  State<BudgetsApp> createState() => _BudgetsAppState();
}

class _BudgetsAppState extends State<BudgetsApp> {
  @override
  void initState() {
    super.initState();
    final container = widget.budgets.open!.container;
    if (container.read(prefsProvider).hideInSwitcher) {
      container.read(appSwitcherHiderProvider)(true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.budgets,
    builder: (context, _) => switch (widget.budgets.open) {
      final open? => _BudgetView(open, key: ObjectKey(open)),
      null => const SizedBox(),
    },
  );
}

class _BudgetView extends StatefulWidget {
  const _BudgetView(this.budget, {super.key});

  final OpenBudget budget;

  @override
  State<_BudgetView> createState() => _BudgetViewState();
}

class _BudgetViewState extends State<_BudgetView> {
  @override
  void initState() {
    super.initState();
    widget.budget.appear();
  }

  @override
  void dispose() {
    widget.budget.disappear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
    container: widget.budget.container,
    child: const LockedBack(child: PeculeApp()),
  );
}

class PeculeApp extends ConsumerWidget {
  const PeculeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider);
    ref.listen(prefsProvider.select((p) => p.hideInSwitcher), (_, hidden) {
      ref.read(appSwitcherHiderProvider)(hidden);
    });
    return MaterialApp(
      title: 'Pécule',
      debugShowCheckedModeBanner: false,
      locale: switch (prefs.language) {
        Language.system => null,
        Language.french => const Locale('fr'),
        Language.english => const Locale('en'),
      },
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: appLocale,
      themeMode: switch (prefs.theme) {
        ThemeChoice.system => ThemeMode.system,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
      },
      theme: peculeTheme(brightness: Brightness.light, accent: prefs.accent),
      darkTheme: peculeTheme(brightness: Brightness.dark, accent: prefs.accent),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(
              media.textScaler.scale(1) * peculeTextScales[prefs.textSize],
            ),
          ),
          child: LanguageScope(
            child: _FormatScope(child: LockGate(child: child!)),
          ),
        );
      },
      home: const _Home(),
    );
  }
}

/// Keeps [moneyFormat] and [firstWeekday] on the budget's settings, and
/// redraws every amount and calendar when they change: both are read by
/// plain functions, which no widget would otherwise know to rebuild for.
class _FormatScope extends ConsumerStatefulWidget {
  const _FormatScope({required this.child});

  final Widget child;

  @override
  ConsumerState<_FormatScope> createState() => _FormatScopeState();
}

class _FormatScopeState extends ConsumerState<_FormatScope> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(budgetDataProvider, (_, next) {
      final data = next.value;
      if (data == null) return;
      final settings = readSettings(data.settings);
      final weekday = settings.weekStart.weekday;
      if (settings.format == moneyFormat && weekday == firstWeekday) return;
      moneyFormat = settings.format;
      firstWeekday = weekday;
      if (mounted) redrawBelow(context);
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The budget, or its setup when it is a new one.
class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  var _setUp = false;

  /// Where the setup asked the budget to open.
  SetupOpening? _opening;

  @override
  Widget build(BuildContext context) {
    final budget = ref.watch(openBudgetProvider);
    final broken =
        budget.problem != null ||
        ref.watch(budgetDataProvider.select((d) => d.hasError && !d.hasValue));
    final budgets = ref.watch(budgetsProvider);
    return broken
        ? const BrokenBudgetScreen()
        : budget.needsSetup && !_setUp
        ? OnboardingScreen(
            joining: budget.joining,
            onDone: (opening) {
              unawaited(budgets.keep());
              setState(() {
                _setUp = true;
                _opening = opening;
              });
            },
            onLeave: budgets.canLeave ? budgets.leave : null,
          )
        : AppShell(
            destination: _opening?.destination,
            section: _opening?.section,
            importing: _opening?.importing ?? false,
            connectBank: _opening?.connectBank ?? false,
          );
  }
}
