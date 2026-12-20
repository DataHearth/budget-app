import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'data/demo_seed.dart';
import 'theme/pecule_theme.dart';
import 'ui/onboarding/onboarding_screen.dart';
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

class PeculeApp extends StatelessWidget {
  const PeculeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pécule',
      debugShowCheckedModeBanner: false,
      theme: peculeTheme(brightness: Brightness.light),
      darkTheme: peculeTheme(brightness: Brightness.dark),
      home: const _Home(),
    );
  }
}

/// The budget, or its setup on a device that never held one.
class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  var _setUp = false;

  @override
  Widget build(BuildContext context) {
    final needsSetup = ref.watch(needsSetupProvider).value;
    if (needsSetup == null) return const Scaffold();
    if (needsSetup && !_setUp) {
      return OnboardingScreen(onDone: () => setState(() => _setUp = true));
    }
    return const AppShell();
  }
}
