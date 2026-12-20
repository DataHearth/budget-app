import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'data/demo_seed.dart';
import 'theme/pecule_theme.dart';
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
      home: const AppShell(),
    );
  }
}
