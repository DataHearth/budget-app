import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/l10n/app_localizations_en.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/sync/pairing.dart';
import 'package:pecule/ui/budgets/broken_device.dart';
import 'package:pecule/ui/settings/lock.dart';
import 'package:pecule/ui/widgets.dart';
import 'package:pecule/ui/onboarding/start_file.dart';
import 'package:pecule/ui/ynab/ynab_screen.dart';
import 'package:pecule/app/backup.dart';
import 'package:pecule/app/updates.dart';

import '../demo_seed.dart';
import '../bank_fake.dart';
import '../update_fake.dart';
import 'harness.dart';
import 'sync_fake.dart';

const _phone = Size(390, 844);
const _narrow = Size(320, 640);
const _desktop = Size(1280, 824);

const _csv = '''
Date;Description;Debit;Credit
18/12/2026;GROCERY STORE;18,45;
09/12/2026;HEALTH REFUND;;21,50
''';

const _ynabDir = 'test/import/fixtures/ynab';
const _ynab = 'YNAB Export - Household as of 2026-12-20 0915.zip';

/// Every screen a phone shows, by what is tapped to reach it. The screens on
/// the way are looked at too.
const _phoneScreens = [
  ['December 2026', 'November 2026', 'Fix'],
  ['December 2026', 'January 2027'],
  ['Transactions to review', 'Approve 3 ready', 'Categorize', 'Split…'],
  ['Transactions to review', 'Approve 3 ready', 'Merge'],
  ['Auto-assign', 'Fill the goals', 'Apply to 6 categories'],
  ['Loyer', '+', '1', 'Details', 'Assign'],
  ['Loyer', 'Move', 'TO'],
  ['Loyer', 'Details', 'Category options', 'Move to another group'],
  ['Loyer', 'Details', 'Category options', 'Rename'],
  ['Loyer', 'Details', 'Category options', 'Delete category'],
  ['Underfunded', 'Nouvel ordinateur', 'Details', 'Edit'],
  ['Underfunded', 'Nouvel ordinateur', 'Details', 'Edit', 'Recurring bill'],
  ['Underfunded', 'Nouvel ordinateur', 'Details', 'Delete goal'],
  ['Overspent', 'Restaurants', 'Cover'],
  ['Accounts', 'Add an account', 'Manual account', 'Loan'],
  ['Accounts', 'Add an account', 'Connect a bank'],
  ['Accounts', 'Scheduled', 'New scheduled transaction'],
  ['Accounts', 'Scheduled', 'Virement vers Livret A'],
  ['Accounts', 'Compte courant', 'Manage the account', 'Rename the account'],
  ['Accounts', 'Compte courant', 'Reconcile', 'Yes, it is the same'],
  ['Accounts', 'Compte courant', 'Reconcile', 'No, it differs'],
  ['Accounts', 'Compte courant', 'Upcoming'],
  ['Accounts', 'Import a file', 'Browse', 'Continue', 'Point (23.60)'],
  [
    'Accounts',
    'Import a file',
    'Browse',
    'Continue',
    'The first row holds the titles',
  ],
  ['Accounts', 'Import a file', 'Browse', 'Continue', 'See the preview'],
  ['New transaction', 'Save'],
  ['New transaction', 'Payee'],
  ['New transaction', 'Category'],
  ['New transaction', 'Split across several categories'],
  ['New transaction', 'Date'],
  ['New transaction', 'Repeats', 'Every month'],
  ['New transaction', 'Flag'],
  ['New transaction', 'Payee', 'Transfer to Livret A', 'Income'],
  ['Stats', 'See details'],
  ['Stats', 'Advanced', 'Income'],
  ['Stats', 'Advanced', 'Net worth'],
  ['Stats', 'Advanced', 'Forecasts'],
  ['Stats', 'Advanced', 'Habits'],
  ['Stats', 'Advanced', 'All categories'],
  ['More', 'Budget perso', 'New budget'],
  ['More', 'Budget perso', 'Manage Budget perso', 'Delete…'],
  ['More', 'Bank sync', 'Enable Banking application'],
  ['More', 'Bank sync', 'Banque Populaire', 'Custom'],
  ['More', 'Bank sync', 'Change account', 'Livret A'],
  ['More', 'Bank sync', 'Change account', 'No account', 'Choose an account'],
  [
    'Accounts',
    'Compte courant',
    'Manage the account',
    'Link to a bank account',
  ],
  [
    'Accounts',
    'Import a file',
    'Coming from YNAB?',
    'Choose the archive exported from YNAB',
    'Read the content',
  ],
  ['More', 'Budget'],
  ['More', 'Devices and sync', 'Add'],
  ['More', 'Language and formats'],
  ['More', 'Categories', 'Delete the group Charges fixes'],
  ['More', 'Payees and rules', 'EDF'],
  ['More', 'Display'],
  ['More', 'Security', 'Lock with a code'],
  ['More', 'Import and export'],
  ['More', 'About'],
];

const _desktopScreens = [
  ['Budget perso'],
  ['Budget perso', 'Manage budgets', 'Manage Budget perso', 'Delete…'],
  ['New transaction'],
  ['Assign'],
  ['Auto-assign'],
  ['Recent moves'],
  ['December 2026'],
  ['Loyer'],
  ['Nouvel ordinateur'],
  ['Statistics', 'See details'],
  ['Statistics', 'Advanced', 'Net worth'],
  ['Statistics', 'Advanced', 'Forecasts'],
  ['Statistics', 'Advanced', 'Habits'],
  ['Search…', 'Select Carrefour City'],
  ['To review', 'Split the amount…'],
  ['Scheduled', 'Skip this time'],
  ['Scheduled', 'Schedule a transaction'],
  ['Compte courant', 'Manage the account', 'Rename the account'],
  ['Compte courant', 'Reconcile'],
  ['Compte courant', 'Import a file', 'Browse…', 'Continue', 'See the preview'],
  ['Bank sync'],
  ['Bank sync', 'Change account', 'Livret A'],
  ['Bank sync', 'Use here'],
  ['Bank sync', 'Withdraw access'],
  ['Settings', 'Devices and sync', 'Add'],
  ['Settings', 'Language and formats'],
  ['Settings', 'Categories'],
  ['Settings', 'Payees and rules', 'EDF'],
  ['Settings', 'Display'],
  ['Settings', 'Security'],
  ['Settings', 'Import and export'],
  ['Settings', 'About'],
];

const _setUpScreens = [
  ['Create a budget on this device', 'Continue', 'Continue', 'Later'],
  ['Import from YNAB', 'Direct access, with a token'],
  ['Import from YNAB', 'Choose the archive exported from YNAB'],
  ['Import a file', 'Read the content', 'Continue'],
  ['Join a device that already has the budget', 'Address'],
];

Map<String, Object?> _catalogue(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, Object?>;

final _onlyFrench = () {
  final english = {
    for (final text in _catalogue('en').values)
      if (text is String) text.toLowerCase(),
  };
  return {
    for (final text in _catalogue('fr').values)
      if (text is String && text.contains(RegExp('[A-Za-z]')))
        text.toLowerCase(),
  }.difference(english);
}();

/// Accents, guillemets, a space before a colon, or a word that only French
/// has: what a text put together from the catalogue still shows.
final _french = RegExp(
  '[àâçéèêëîïôùûœ«»]|\u00A0[:;?!]|'
  r'(?<![\p{L}’])(le|la|les|des|du|de|une|un|et|est|sont|vous|votre|vos|avec|'
  'pour|sur|dans|par|aucune?|ce|cette|ces|au|aux|qui|que|ne|pas|mois|jours?|'
  r'comptes?|chaque|en|il|elle|son|sa|ses)(?!\p{L})',
  unicode: true,
);

/// What the app says on screen, and to a screen reader.
Set<String> _said(WidgetTester tester) => {
  for (final widget in tester.allWidgets)
    ...switch (widget) {
      RichText(:final text) => [text.toPlainText(includePlaceholders: false)],
      EditableText(:final controller) => [controller.text],
      Tooltip(:final message) => [?message],
      Semantics(:final properties) => [
        ?properties.label,
        ?properties.value,
        ?properties.hint,
        ?properties.tooltip,
      ],
      _ => const <String>[],
    },
};

/// Amounts, and sentences holding some, that lost their end: with no « … » to
/// tell, what is left reads as another amount.
List<String> _clipped(WidgetTester tester) => [
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    find.descendant(of: find.byType(Amount), matching: find.byType(RichText)),
  ))
    if (!paragraph.softWrap &&
        paragraph.getMaxIntrinsicWidth(double.infinity) >
            paragraph.size.width + 0.5)
      paragraph.text.toPlainText(),
];

void _expectEnglish(WidgetTester tester, List<String> data) {
  expect(tester.takeException(), isNull);
  expect(_clipped(tester), isEmpty);
  final french = <String>[];
  for (final said in _said(tester)) {
    var text = said.toLowerCase();
    if (data.contains(text)) continue;
    if (_onlyFrench.contains(text)) {
      french.add(said);
      continue;
    }
    for (final value in data) {
      text = text.replaceAll(value, '');
    }
    if (_french.hasMatch(text)) french.add(said);
  }
  expect(french, isEmpty);
}

/// The names the demo budget holds, in French, the longest first. Those the
/// app gives itself are not among them.
List<String> _names(BudgetData data) =>
    {
        'budget perso',
        'pécule',
        'français',
        phone.name,
        'Portable du bureau',
        for (final account in data.accounts) account.name,
        for (final category in data.categories) category.name,
        for (final group in data.groups)
          if (group.id != cardGroupId) group.name,
        for (final t in data.transactions)
          if (t.payee != openingPayee) ...[t.payee, t.memo, t.bankLabel],
        for (final scheduled in data.scheduled) scheduled.payee,
      }.map((name) => name.toLowerCase()).where((name) => name != '').toList()
      ..sort((a, b) => b.length.compareTo(a.length));

Future<void> _tapLabel(WidgetTester tester, String label) {
  final text = find.text(label);
  final inSight = text.hitTestable();
  return tapOn(
    tester,
    inSight.evaluate().isNotEmpty
        ? inSight.last
        : text.evaluate().isNotEmpty
        ? text.last
        : find.bySemanticsLabel(label).first,
  );
}

void _sweep(
  String device,
  Size size,
  List<List<String>> screens, {
  double textScale = 1,
  TargetPlatform platform = TargetPlatform.android,
  bool demo = true,
}) {
  for (final path in screens) {
    var data = const <String>['pécule'];
    testApp(
      '$device: ${path.join(' > ')}',
      size,
      platform: platform,
      locale: const Locale('en', 'US'),
      seed: false,
      picked: (name: 'export.csv', bytes: utf8.encode(_csv)),
      prepare: !demo
          ? null
          : (repo) async {
              // The history is written in the language of the moment.
              l10n = AppLocalizationsEn();
              await seedDemoBudget(repo);
              await connectBank(repo);
              data = _names(await repo.load());
            },
      overrides: [
        fakeSync(
          () => FakeSync(
            syncState(
              devices: [deviceStatus(phone, waiting: 2)],
              hosting: offer(const PairingWaiting()),
            ),
          ),
        ),
        bankApiProvider.overrideWithValue((_) => FakeBankApi()),
        linkOpenerProvider.overrideWithValue((_) async => true),
        for (final picker in [ynabFilesPickerProvider, startFilePickerProvider])
          picker.overrideWithValue(
            () async => [
              (name: _ynab, bytes: File('$_ynabDir/$_ynab').readAsBytesSync()),
            ],
          ),
      ],
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await settle(tester);
        _expectEnglish(tester, data);
        for (final label in path) {
          await _tapLabel(tester, label);
          _expectEnglish(tester, data);
        }
      },
    );
  }
}

Future<void> connectBank(BudgetRepository repo) async {
  await testDevice.saveBankApp(testBankApp);
  await testDevice.keepBankConsents([
    BankConsent(
      sessionId: 'kept',
      bank: const BankInfo(name: 'Revolut', country: 'FR'),
      validUntil: DateTime.utc(2027, 6, 18),
    ),
  ]);
  final data = await repo.load();
  await repo.connectBank(
    bank: const BankInfo(
      name: 'Banque Populaire',
      country: 'FR',
      maxConsentDays: 180,
    ),
    session: BankSession(
      id: 'session-0',
      validUntil: DateTime.utc(2027, 6, 18),
      accounts: testAccounts,
    ),
    plans: [
      BankLinkPlan(
        account: testAccounts.first,
        target: IntoAccount(data.accounts.first.id),
        since: '2026-12-01',
      ),
    ],
    today: DateTime(2026, 12, 20),
  );
}

void main() {
  _sweep('phone', _phone, _phoneScreens);
  _sweep('small phone, large text', _narrow, _phoneScreens, textScale: 1.3);
  _sweep('desktop', _desktop, _desktopScreens, platform: TargetPlatform.linux);
  _sweep('new phone', _narrow, _setUpScreens, textScale: 1.3, demo: false);
  _sweep(
    'new desktop',
    _desktop,
    _setUpScreens,
    platform: TargetPlatform.linux,
    demo: false,
  );

  final code = {'lock_salt': 'salt', 'lock_hash': lockDigest('2468', 'salt')};
  for (final (name, prefs) in [
    ('a code', code),
    ('biometrics', {'biometrics': 'true'}),
    ('both', {...code, 'biometrics': 'true'}),
  ]) {
    testApp(
      'the lock with $name',
      _narrow,
      locale: const Locale('en', 'US'),
      biometrics: true,
      prefs: prefs,
      overrides: [
        biometricPromptProvider.overrideWithValue((_) async => false),
      ],
      (tester) async => _expectEnglish(tester, const ['pécule']),
    );
  }

  late FakeUpdates updates;
  var held = const <String>[];
  testApp(
    'the updates',
    _narrow,
    locale: const Locale('en', 'US'),
    seed: false,
    installed: fromApk,
    overrides: [updateFetchProvider.overrideWith((ref) => updates.fetch)],
    prepare: (repo) async {
      updates = FakeUpdates()..plug();
      l10n = AppLocalizationsEn();
      await seedDemoBudget(repo);
      held = _names(await repo.load());
    },
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      expect(find.text('New version'), findsOneWidget);
      _expectEnglish(tester, held);

      final apk = StreamController<List<int>>();
      updates.apk = () => apk.stream;
      await _tapLabel(tester, 'Install');
      expect(find.text('Downloading: 0 bytes of 1.2 MB'), findsOneWidget);
      _expectEnglish(tester, held);

      apk.addError(const SocketException('No network'));
      await settle(tester);
      expect(find.text(l10n.updateUnreachable), findsOneWidget);
      _expectEnglish(tester, held);

      for (final label in ['Later', 'More', 'About']) {
        await _tapLabel(tester, label);
      }
      expect(find.text(l10n.updateAuto), findsOneWidget);
      _expectEnglish(tester, held);
    },
  );

  testWidgets('the device whose database is broken', (tester) async {
    tester.view.physicalSize = _narrow;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..localesTestValue = [const Locale('en', 'US')]
      ..textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.runAsync(loadFonts);
    await tester.pumpWidget(
      ProviderScope(child: BrokenDeviceApp(onReset: () async {})),
    );
    await tester.pump();
    _expectEnglish(tester, const ['pécule']);
  });
}
