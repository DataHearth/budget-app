import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/demo_seed.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/import/import_screen.dart';

Future<void> loadFonts() async {
  for (final (family, files) in const [
    ('IBM Plex Sans', ['Regular', 'Medium', 'SemiBold', 'Bold']),
    ('IBM Plex Mono', ['Regular', 'Medium', 'SemiBold']),
  ]) {
    final loader = FontLoader(family);
    for (final weight in files) {
      final name = '${family.replaceAll(' ', '')}-$weight.ttf';
      final bytes = File('assets/fonts/$name').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// What the device's clock says in a [testApp] test. Set it, then bring the
/// app back to the front, to let days go by.
var clock = DateTime(2026, 12, 20);

/// Runs [body] against the app on 20 December 2026, showing the demo budget
/// or, without [seed], as a device that never held one. [picked] is the file
/// the system's dialog hands back when the app asks for a bank statement.
/// [prepare] writes to the budget before the app starts. [overrides] stand
/// in for what the device would do. [backups] is the folder backups go to;
/// without it there is none.
void testApp(
  String description,
  Size size,
  Future<void> Function(WidgetTester tester) body, {
  TargetPlatform platform = TargetPlatform.android,
  bool seed = true,
  PickedStatement? picked,
  Future<void> Function(BudgetRepository repo)? prepare,
  List<Override> overrides = const [],
  Directory? Function()? backups,
}) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    clock = DateTime(2026, 12, 20);
    moneyFormat = defaultMoneyFormat;
    firstWeekday = DateTime.monday;

    // Not closed at the end: closing completes outside the fake clock of
    // widget tests and would hang them. The in-memory database dies with the
    // test.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      await loadFonts();
      final repo = BudgetRepository(db, await Journal.open(db));
      if (seed) await seedDemoBudget(repo);
      await prepare?.call(repo);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => clock),
          statementPickerProvider.overrideWithValue(() async => picked),
          // Without a folder, no test writes backups unless it asks to.
          backupDirectoryProvider.overrideWithValue(
            () async => backups?.call(),
          ),
          ...overrides,
        ],
        child: const PeculeApp(),
      ),
    );
    await settle(tester);
    try {
      await body(tester);
    } finally {
      semantics.dispose();
      // drift defers the clean-up of a cancelled query stream with a timer,
      // which the framework reports as pending unless it runs before the
      // test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    }
  }, variant: TargetPlatformVariant.only(platform));
}

/// Goes through the first-launch setup with every default: a budget from
/// scratch, with all the starter groups and no bank.
Future<void> setUpBudget(WidgetTester tester) async {
  await tapOn(tester, find.text('Créer un budget sur cet appareil'));
  await tapOn(tester, find.text('Continuer'));
  await tapOn(tester, find.text('Continuer'));
  await tapOn(tester, find.text('Plus tard'));
  await tapOn(tester, find.text('Ouvrir mon budget'));
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> scrollToTop(WidgetTester tester) async {
  for (final scrollable in tester.stateList<ScrollableState>(
    find.byType(Scrollable),
  )) {
    scrollable.position.jumpTo(0);
  }
  await settle(tester);
}

/// Lets database reads, which complete outside the fake clock, reach the
/// widgets, then runs the animations to their end. Bounded on purpose:
/// `pumpAndSettle` would spin for ten minutes on a loading indicator.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
