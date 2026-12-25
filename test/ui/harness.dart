import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/budgets.dart';
import 'package:pecule/app/device_name.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/app/updates.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/l10n/app_localizations_fr.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/main.dart';
import 'package:pecule/sync/sync_store.dart';
import 'package:pecule/ui/import/import_screen.dart';
import 'package:pecule/ui/settings/lock.dart';
import 'package:pecule/ui/transactions/form_parts.dart';
import 'package:pecule/ui/transactions/pickers.dart';

import '../demo_seed.dart';
import '../app/budget_files.dart';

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

/// The files of the device in a [testApp] test.
late MemoryBudgetFiles budgetFiles;

/// Runs [body] against the app on 20 December 2026, showing the demo budget
/// or, without [seed], as a device that never held one. [picked] is the file
/// the system's dialog hands back when the app asks for a bank statement.
/// [prepare] writes to the budget before the app starts, on a device whose
/// preferences are [prefs]. [overrides] stand
/// in for what the device would do. [backups] is the folder backups go to;
/// without it there is none. [biometrics] tells whether a fingerprint or a
/// face is enrolled, [locale] what the system speaks, [installed] how the app
/// was installed, when it was on Android.
void testApp(
  String description,
  Size size,
  Future<void> Function(WidgetTester tester) body, {
  TargetPlatform platform = TargetPlatform.android,
  bool seed = true,
  PickedStatement? picked,
  Future<void> Function(BudgetRepository repo)? prepare,
  Map<String, String> prefs = const {},
  List<Override> overrides = const [],
  Directory? Function()? backups,
  bool biometrics = false,
  InstalledApp? installed,
  Locale locale = const Locale('fr', 'FR'),
}) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final semantics = tester.ensureSemantics();
    clock = DateTime(2026, 12, 20);
    l10n = AppLocalizationsFr();
    moneyFormat = defaultMoneyFormat;
    firstWeekday = DateTime.monday;

    // Not closed at the end: closing completes outside the fake clock of
    // widget tests and would hang them. The in-memory database dies with the
    // test.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final files = budgetFiles = MemoryBudgetFiles();
    final device = DeviceDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      await loadFonts();
      if (seed || prepare != null) {
        final db = AppDatabase(files.open(firstBudget));
        final repo = BudgetRepository(db, await Journal.open(db));
        if (seed) await seedDemoBudget(repo);
        await prepare?.call(repo);
      }
      for (final MapEntry(:key, :value) in prefs.entries) {
        await device.setPreference(key, value);
      }
    });
    final budgets = TestBudgets(
      device,
      files,
      () => [
        clockProvider.overrideWithValue(() => clock),
        statementPickerProvider.overrideWithValue(() async => picked),
        // Without a folder, no test writes backups unless it asks to.
        backupRootProvider.overrideWithValue(() async => backups?.call()),
        // Off the network unless a test asks for it.
        syncSocketsProvider.overrideWithValue(null),
        systemDeviceProvider.overrideWithValue(
          () async => (name: 'Cet appareil', kind: DeviceKind.phone),
        ),
        biometricsEnrolledProvider.overrideWith((ref) => biometrics),
        installedAppProvider.overrideWith((ref) => installed),
        ...overrides,
      ],
    );
    final loaded = budgets.load();
    await settle(tester);
    await loaded;
    await tester.pumpWidget(BudgetsApp(budgets));
    await settle(tester);
    try {
      await body(tester);
    } finally {
      semantics.dispose();
      // drift defers the clean-up of a cancelled query stream with a timer,
      // which the framework reports as pending unless it runs before the
      // test ends.
      await tester.pumpWidget(const SizedBox());
      budgets.open?.container.dispose();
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

/// The opening balance of the demo's current account, cleared from the
/// start: what its cleared balance holds before anything is pointed.
Future<int> demoOpening(BudgetRepository repo) async =>
    (await repo.watch().first).transactions
        .singleWhere((t) => t.payee == openingPayee)
        .amount;

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

/// Scrolls [finder] into view only as far as it takes, as the user would:
/// `ensureVisible` brings it to the top of every scroll view around it, even
/// one it was already whole in, and leaves the screen in a state the user
/// never sees.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  final element = tester.element(finder);
  await Scrollable.ensureVisible(
    element,
    alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
  );
  await Scrollable.ensureVisible(
    element,
    alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  );
}

/// Opens the page of a category from the budget of a phone, where a tap on
/// its row types an amount.
Future<void> openCategory(WidgetTester tester, String name) async {
  await tapOn(tester, find.text(name));
  await tapOn(tester, find.text(l10n.budgetDetails));
}

/// Presses [keys] on the keypad of an amount typed from its cents: `<` erases
/// and `=` is « Terminé ».
Future<void> typeTape(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(
      find.descendant(
        of: find.byType(FormKeypad),
        matching: switch (key) {
          '<' => find.bySemanticsLabel(l10n.commonEraseDigit),
          '=' => find.bySemanticsLabel(l10n.commonDone),
          '-' => find.text('−'),
          _ => find.text(key),
        },
      ),
    );
    await tester.pump();
  }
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

/// Types [amount], as written on screen (`12,34`), on the keypad of the
/// transaction form, over what it held.
Future<void> typeAmount(WidgetTester tester, String amount) async {
  await tapOn(tester, find.byType(AmountBox));
  final erase = find.bySemanticsLabel('Effacer le dernier chiffre');
  for (var i = 0; i < 12; i++) {
    await tester.tap(erase);
    await tester.pump();
  }
  await typeKeys(tester, amount);
}

/// Presses [keys], one character each, on the keypad of the transaction
/// form.
Future<void> typeKeys(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(
      find.descendant(
        of: find.byType(FormKeypad),
        matching: find.text(key == '-' ? '−' : key),
      ),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// Opens the payee of the transaction form on a touch screen and picks
/// [name], creating it when it is new.
Future<void> pickPayee(WidgetTester tester, String name) async {
  await tapOn(
    tester,
    find.descendant(of: find.byType(FieldRow), matching: find.text('Tiers')),
  );
  await tester.enterText(
    find.widgetWithText(TextField, 'Rechercher ou saisir un nouveau tiers'),
    name,
  );
  await settle(tester);
  final create = find.text('Créer « $name »');
  await tapOn(
    tester,
    create.evaluate().isEmpty
        ? find.descendant(of: find.byType(OptionRow), matching: find.text(name))
        : create,
  );
}

/// Opens the field of the transaction form labelled [label] on a touch
/// screen.
Future<void> openField(WidgetTester tester, String label) => tapOn(
  tester,
  find.descendant(of: find.byType(FieldRow), matching: find.text(label)),
);

/// Six transactions of Livret A on one day, entered in no particular order:
/// their ids, drawn at random, say nothing of the order they show in.
const sameDay = ['Alpha', 'Bravo', 'Charlie', 'Delta', 'Echo', 'Foxtrot'];

Future<void> enterSameDay(BudgetRepository repo) async {
  final data = await repo.watch().first;
  final livret = data.accounts.singleWhere((a) => a.name == 'Livret A');
  for (final payee in sameDay.reversed) {
    await repo.saveTransaction(
      TransactionInput(
        accountId: livret.id,
        date: '2026-12-19',
        amount: -1000,
        payee: payee,
      ),
    );
  }
}

/// The [names] found by [of], top to bottom.
List<String> topToBottom(
  WidgetTester tester,
  List<String> names, {
  Finder? of,
}) {
  double top(String name) => tester
      .getTopLeft(
        of == null
            ? find.text(name).first
            : find.descendant(of: of, matching: find.text(name)).first,
      )
      .dy;
  return [...names]..sort((a, b) => top(a).compareTo(top(b)));
}
