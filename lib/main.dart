import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_switcher.dart';
import 'app/preferences.dart';
import 'app/providers.dart';
import 'budget/settings.dart';
import 'core/money.dart';
import 'core/month.dart';
import 'data/demo_seed.dart';
import 'theme/pecule_theme.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'ui/settings/lock.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  if (kDebugMode) {
    final repo = await container.read(repositoryProvider.future);
    if (await repo.isEmpty) await seedDemoBudget(repo);
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const PeculeApp()),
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
          child: _FormatScope(child: child!),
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
      void rebuild(Element element) {
        element.markNeedsBuild();
        element.visitChildren(rebuild);
      }

      if (mounted) (context as Element).visitChildren(rebuild);
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The budget, or its setup on a device that never held one.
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
    // Erasing the budget asks for the setup again.
    ref.listen(needsSetupProvider, (_, next) {
      if (next.value ?? false) setState(() => _setUp = false);
    });
    final needsSetup = ref.watch(needsSetupProvider).value;
    final prefs = ref.watch(preferencesProvider);
    if (needsSetup == null || !prefs.hasValue) return const Scaffold();
    // One gate for both, so that setting up again after an erase does not
    // ask for the code a second time.
    return LockGate(
      child: needsSetup && !_setUp
          ? OnboardingScreen(
              onDone: (opening) => setState(() {
                _setUp = true;
                _opening = opening;
              }),
            )
          : AppShell(
              destination: _opening?.destination,
              section: _opening?.section,
              importing: _opening?.importing ?? false,
              connectBank: _opening?.connectBank ?? false,
            ),
    );
  }
}
