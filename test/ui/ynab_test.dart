import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/import/import_screen.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/panel.dart';
import 'package:pecule/ui/onboarding/start_file.dart';
import 'package:pecule/ui/ynab/ynab_screen.dart';

import '../bank_fake.dart';
import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 800);

const _dir = 'test/import/fixtures/ynab';
const _eur = 'YNAB Export - Budget perso as of 2026-12-20 0915';

PickedStatement _picked(String name) =>
    (name: name, bytes: File('$_dir/$name').readAsBytesSync());

/// The system's dialog handing back [names].
Override _files(List<String> names) => ynabFilesPickerProvider
    .overrideWithValue(() async => [for (final n in names) _picked(n)]);

/// YNAB answering with the fixture plan to the token `secret`, refusing
/// any other; [asked] collects the paths requested. While [_slow] is set,
/// the plan itself waits for it.
Override _ynab(List<String> asked) =>
    ynabFetchProvider.overrideWithValue((uri, token) async {
      asked.add(uri.path);
      if (uri.path != '/v1/plans') await _slow?.future;
      if (token != 'secret') return (status: 401, body: '{}');
      if (uri.path == '/v1/plans') {
        return (
          status: 200,
          body: jsonEncode({
            'data': {
              'plans': [
                {
                  'id': 'plan-1',
                  'name': 'Budget familial',
                  'last_modified_on': '2026-12-18T09:00:00Z',
                },
                {
                  'id': 'plan-0',
                  'name': 'Ancien budget',
                  'last_modified_on': '2024-01-02T09:00:00Z',
                },
              ],
            },
          }),
        );
      }
      return (
        status: 200,
        body: jsonEncode({
          'data': {
            'plan': jsonDecode(File('$_dir/api_plan.json').readAsStringSync()),
          },
        }),
      );
    });

Finder _button(String label) => find.widgetWithText(PrimaryButton, label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<PrimaryButton>(_button(label)).onTap != null;

Future<void> _fromSettings(WidgetTester tester) async {
  await tapOn(tester, find.text(l10n.commonMore));
  await tapOn(tester, find.text(l10n.settingsData));
  await tapOn(tester, find.text(l10n.settingsYnabCta));
}

void main() {
  testApp(
    'an export file is taken over on a phone, from the settings',
    _phone,
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await _fromSettings(tester);
      expect(find.text(l10n.ynabTitle), findsOneWidget);
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(_enabled(tester, l10n.ynabReadContent), isFalse);
      expect(find.text(l10n.ynabCompareTitle.toUpperCase()), findsOneWidget);

      await tapOn(tester, find.text(l10n.ynabPickFile));
      expect(find.text('$_eur.zip'), findsOneWidget);
      expect(find.text(l10n.ynabPlanFound(3, 3)), findsOneWidget);
      expect(find.text(l10n.ynabRegisterFound(16, 4)), findsOneWidget);
      expect(
        find.text(
          Ynab.detected(tabs: true, decimalComma: true, dates: 'JJ/MM/AAAA'),
        ),
        findsOneWidget,
      );
      await tapOn(tester, _button(l10n.ynabReadContent));

      expect(find.text(Ynab.stepLine(1)), findsOneWidget);
      expect(find.text(l10n.ynabContentFromFile), findsOneWidget);
      expect(find.text(l10n.ynabAccountsKept(4, 4)), findsOneWidget);
      expect(find.text(l10n.ynabCardPaymentsTo), findsOneWidget);
      // The file cannot say which categories are hidden.
      expect(find.textContaining('masquée'), findsNothing);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTake('Livret A')));
      expect(find.text(l10n.ynabAccountsKept(3, 4)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTake('Livret A')));
      await tapOn(
        tester,
        find.bySemanticsLabel(
          RegExp('^${l10n.ynabTypeOf('Assurance vie')}\u00A0: '),
        ),
      );
      await tapOn(tester, find.text('Épargne').last);
      await tapOn(tester, _button(l10n.commonContinue));

      expect(find.text(Ynab.stepLine(2)), findsOneWidget);
      expect(find.text(Ynab.allMatch(4, toAssign: false)), findsOneWidget);
      expect(find.text(l10n.ynabToAssignNotGiven), findsOneWidget);
      expect(find.text(l10n.commonGoals), findsOneWidget);
      expect(find.text(l10n.commonScheduledTransactions), findsOneWidget);
      // All of the history is from this year.
      expect(find.text(l10n.ynabOperationsShort(16)), findsNWidgets(2));
      expect(find.text(l10n.ynabOperationsShort(1)), findsOneWidget);
      expect(find.text(l10n.ynabReplaceNote), findsOneWidget);

      final name = find.bySemanticsLabel(l10n.commonBudgetName);
      await tester.enterText(find.byType(TextField).first, ' ');
      await settle(tester);
      expect(find.text(l10n.ynabNameMissing), findsOneWidget);
      expect(_enabled(tester, l10n.ynabTakeOver), isFalse);
      expect(name, findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Mon budget');
      await settle(tester);
      await tapOn(tester, find.text(l10n.ynabBalancesOnly));
      await tapOn(tester, _button(l10n.ynabTakeOver));

      expect(find.text(l10n.ynabDoneTitle), findsOneWidget);
      expect(find.text(l10n.ynabDoneMatch), findsOneWidget);
      expect(find.text(l10n.ynabOpeningsOnly), findsNothing);
      await tapOn(tester, _button(l10n.ynabOpenBudget));

      expect(find.text('Courses'), findsWidgets);
      await tapOn(tester, find.text('Comptes'));
      expect(find.text('Assurance vie'), findsOneWidget);
      expect(find.text('Livret A'), findsOneWidget);
      expect(find.text('Visa'), findsOneWidget);
      // The demo budget is replaced, as one action that undo reverts.
      expect(find.text('Visa Premier'), findsNothing);
      expect(find.text('PEA'), findsNothing);
      await tapOn(
        tester,
        find.bySemanticsLabel('Annuler\u00A0: Reprise depuis YNAB'),
      );
      expect(find.text('Visa Premier'), findsOneWidget);
      expect(find.text('Assurance vie'), findsNothing);
    },
  );

  testApp(
    'a narrow phone stacks the balances, and the token is offered after',
    const Size(320, 640),
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await _fromSettings(tester);
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await tapOn(tester, _button(l10n.commonContinue));
      await tester.ensureVisible(find.text('Compte courant'));
      await settle(tester);
      // On one line, below the name of its column.
      expect(tester.getSize(find.text('Compte courant')).height, lessThan(20));
      expect(
        tester.getTopLeft(find.text('Compte courant')).dy,
        lessThan(tester.getTopLeft(find.text('5\u202F008,50\u00A0€').first).dy),
      );

      await tapOn(tester, find.text(l10n.ynabUseToken));
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(find.text(l10n.ynabTokenNote), findsOneWidget);
      expect(_enabled(tester, l10n.ynabReadContent), isFalse);
    },
  );

  testApp(
    'on a tablet the step keeps the room the summary would take',
    const Size(768, 1024),
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^Réglages')).first);
      await tapOn(tester, find.text(l10n.settingsData));
      await tapOn(tester, find.text(l10n.settingsYnabCta));
      expect(find.text(l10n.commonYnabBudget), findsOneWidget);
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(find.text(l10n.flowSummary), findsNothing);
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      // Each account on one line: its type beside its name.
      final name = tester.getRect(find.text('Compte courant').first);
      final type = tester.getRect(find.text('Compte courant').last);
      expect(type.left, greaterThan(name.right));
      expect((type.center.dy - name.center.dy).abs(), lessThan(20));
      await tapOn(tester, _button(l10n.commonContinue));
      await tapOn(tester, _button(l10n.ynabTakeOver));
      expect(find.text(l10n.ynabDoneTitle), findsOneWidget);
    },
  );

  testApp(
    'on a small tablet each account puts its type below its name',
    const Size(600, 960),
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^Réglages')).first);
      await tapOn(tester, find.text(l10n.settingsData));
      await tapOn(tester, find.text(l10n.settingsYnabCta));
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      final name = tester.getRect(find.text('Compte courant').first);
      final type = tester.getRect(find.text('Compte courant').last);
      expect(type.top, greaterThan(name.bottom));
    },
  );

  late BudgetRepository repo;

  testApp(
    'connected banks follow into the accounts taken over, and undo brings '
    'them back',
    _phone,
    overrides: [
      _files(['$_eur.zip']),
    ],
    prepare: (r) async {
      repo = r;
      await testDevice.saveBankApp(testBankApp);
      final data = await r.load();
      await r.connectBank(
        bank: const BankInfo(name: 'Banque Populaire', country: 'FR'),
        session: BankSession(
          id: 'session-0',
          validUntil: DateTime.utc(2027, 6, 18),
          accounts: testAccounts,
        ),
        plans: [
          BankLinkPlan(
            account: testAccounts[0],
            target: IntoAccount(
              data.accounts.firstWhere((a) => a.name == 'Compte courant').id,
            ),
            since: '2026-12-05',
          ),
          BankLinkPlan(
            account: testAccounts[1],
            target: const NewAccount(),
            since: '2026-12-05',
          ),
        ],
        today: DateTime(2026, 12, 20),
      );
    },
    (tester) async {
      Future<Map<String?, (String?, String?)>> links() async {
        final data = (await tester.runAsync(repo.load))!;
        expect(data.bankConnections.single.deleted, isFalse);
        final names = {
          for (final a in data.accounts)
            if (!a.deleted) a.id: a.name,
        };
        return {
          for (final l in data.bankLinks)
            if (!l.deleted) l.hash: (names[l.accountId], l.since),
        };
      }

      final before = await links();
      await _fromSettings(tester);
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      expect(find.text(l10n.ynabBanksText), findsOneWidget);
      // The first bears the name of an account of the plan, the other none.
      Finder box(String bank, String value) => find.bySemanticsLabel(
        l10n.flowSelect(l10n.bankDestination(bank), value),
      );
      expect(box('Compte courant', 'Compte courant'), findsOneWidget);
      await tapOn(tester, box('Livret Bleu', l10n.ynabLinkLater));
      // The one taken by the other bank account is not offered.
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Compte courant'),
        ),
        findsNothing,
      );
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Livret A'),
        ),
      );
      expect(box('Livret Bleu', 'Livret A'), findsOneWidget);

      // An account left out feeds nothing.
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTake('Livret A')));
      expect(box('Livret Bleu', l10n.ynabLinkLater), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTake('Livret A')));

      await tapOn(tester, _button(l10n.commonContinue));
      await tapOn(tester, _button(l10n.ynabTakeOver));
      expect(find.text(l10n.bankLinked), findsOneWidget);
      expect(find.text(l10n.ynabOpenBank), findsNothing);
      expect(await links(), {
        'hash-courant': ('Compte courant', '2026-12-01'),
        // Its last transaction there, so that no day is missed.
        'hash-livret': ('Livret A', '2026-10-10'),
      });

      await tester.runAsync(repo.undo);
      expect(await links(), before);
    },
  );

  testApp(
    'a takeover that cannot be written says so and changes nothing',
    _phone,
    overrides: [
      _files(['$_eur.zip']),
      repositoryProvider.overrideWith((ref) async {
        final db = ref.watch(databaseProvider);
        return _Refusing(db, await Journal.open(db));
      }),
    ],
    (tester) async {
      await _fromSettings(tester);
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await tapOn(tester, _button(l10n.commonContinue));
      await tapOn(tester, _button(l10n.ynabTakeOver));
      expect(find.text(l10n.ynabFailed), findsOneWidget);
      expect(find.text(Ynab.stepLine(2)), findsOneWidget);
      expect(_enabled(tester, l10n.ynabTakeOver), isTrue);
    },
  );

  testApp(
    'a token reads a plan on a desktop, from the import of a bank file',
    _desktop,
    platform: TargetPlatform.linux,
    overrides: [_ynab(_asked)],
    (tester) async {
      _asked.clear();
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.text('Importer un fichier'));
      await tapOn(tester, find.text(l10n.ynabFromImport));
      expect(find.text(l10n.commonYnabBudget), findsOneWidget);
      expect(find.text(Ynab.steps[2]), findsOneWidget);
      expect(find.text(l10n.flowSummary), findsOneWidget);
      expect(find.text(l10n.ynabNextSource), findsOneWidget);
      expect(find.text(l10n.ynabReplacesBudget), findsOneWidget);

      await tapOn(tester, find.text(l10n.ynabApiSource));
      expect(find.text(l10n.ynabTokenNote), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'wrong');
      await settle(tester);
      await tapOn(tester, find.text(l10n.ynabReadPlans));
      expect(find.text(l10n.ynabBadToken), findsOneWidget);
      expect(_enabled(tester, l10n.ynabReadContent), isFalse);

      await tester.enterText(find.byType(TextField), ' secret ');
      await settle(tester);
      expect(find.text(l10n.ynabBadToken), findsNothing);
      await tapOn(tester, find.text(l10n.ynabReadPlans));
      expect(find.text(l10n.ynabPlansFound(2)), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp('^${l10n.ynabPlanToTake}\u00A0: Budget familial'),
        ),
        findsOneWidget,
      );
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('^${l10n.ynabPlanToTake}\u00A0: ')),
      );
      expect(
        find.text(l10n.ynabModified(dayMonthYear(DateTime(2024, 1, 2)))),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Budget familial').last);
      _slow = Completer();
      await tapOn(tester, _button(l10n.ynabReadContent));
      // While the plan is read, the button turns and cannot be pressed.
      final reading = tester.widget<PrimaryButton>(_button(l10n.ynabReading));
      expect(reading.busy, isTrue);
      expect(reading.onTap, isNull);
      expect(find.byType(SyncSpinner), findsOneWidget);
      expect(find.text(l10n.ynabReadingContent), findsOneWidget);
      _slow!.complete();
      _slow = null;
      await settle(tester);
      expect(_asked, ['/v1/plans', '/v1/plans', '/v1/plans/plan-1']);
      // Going back and forth does not ask YNAB again.
      await tapOn(
        tester,
        find.widgetWithText(SecondaryButton, l10n.commonBack),
      );
      await tapOn(tester, _button(l10n.ynabReadContent));
      expect(_asked, hasLength(3));

      expect(find.text(l10n.ynabContentFromPlan('Budget familial')), findsOne);
      expect(find.text(l10n.ynabClosed), findsOneWidget);
      expect(find.text(l10n.ynabTakeHidden(2)), findsOneWidget);
      expect(find.text(l10n.ynabHiddenText(2)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTakeHidden(2)));
      expect(find.text(l10n.ynabCategoriesHint(2, 4)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabTakeHidden(2)));
      await tapOn(tester, _button(l10n.commonContinue));

      // What YNAB assigned to the card's payment is free again in Pécule.
      expect(find.text(l10n.ynabMismatch(1)), findsOneWidget);
      expect(find.text(l10n.ynabSkippedGoals(1)), findsOneWidget);
      expect(find.text(l10n.ynabSkippedScheduled(1)), findsOneWidget);
      expect(find.text(l10n.ynabToAssignCards), findsOneWidget);
      // As YNAB, before January takes what it already assigned.
      expect(find.text(formatCents(50000)), findsOneWidget);
      expect(find.text(l10n.ynabUseToken), findsNothing);
      await tapOn(tester, _button(l10n.ynabTakeOver));

      expect(find.text(l10n.ynabDoneTitle), findsOneWidget);
      expect(find.text(l10n.ynabDoneText), findsOneWidget);
      expect(find.text('2 · 1'), findsOneWidget);
      await tapOn(tester, find.text(l10n.ynabOpenDevices));
      expect(find.text(l10n.syncPairedNote), findsOneWidget);
    },
  );

  testApp(
    'going from one source to the other keeps each plan its own name',
    _desktop,
    platform: TargetPlatform.linux,
    overrides: [
      _files(['$_eur.zip']),
      _ynab(_asked),
    ],
    (tester) async {
      Future<void> back() =>
          tapOn(tester, find.widgetWithText(SecondaryButton, l10n.commonBack));
      String name() => tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!
          .text;

      await tapOn(tester, find.text('Compte courant'));
      await tapOn(tester, find.text('Importer un fichier'));
      await tapOn(tester, find.text(l10n.ynabFromImport));
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await back();
      await tapOn(tester, find.text(l10n.ynabApiSource));
      await tester.enterText(find.byType(TextField), 'secret');
      await settle(tester);
      await tapOn(tester, find.text(l10n.ynabReadPlans));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await back();
      await tapOn(tester, find.text(l10n.ynabFileSource));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await back();
      await tapOn(tester, find.text(l10n.ynabApiSource));
      await tapOn(tester, _button(l10n.ynabReadContent));
      expect(find.text(l10n.ynabContentFromPlan('Budget familial')), findsOne);
      await tapOn(tester, _button(l10n.commonContinue));
      expect(name(), 'Budget familial');
    },
  );

  testApp(
    'leaving the takeover returns where it was opened',
    _phone,
    overrides: [
      _files(['$_eur - Register.tsv']),
    ],
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(tester, find.text('Importer un fichier'));
      await tapOn(tester, find.text(l10n.ynabFromImport));
      await tapOn(tester, find.text(l10n.ynabPickFile));
      expect(find.text(l10n.ynabNoPlan), findsOneWidget);
      expect(_enabled(tester, l10n.ynabReadContent), isFalse);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabRemoveFile));
      expect(find.text(l10n.ynabNoPlan), findsNothing);

      await tapOn(
        tester,
        find.widgetWithText(SecondaryButton, l10n.commonCancel),
      );
      expect(find.text(l10n.ynabFromImport), findsOneWidget);
      await tapOn(tester, find.text(l10n.ynabFromImport));
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabExit));
      expect(find.text(l10n.ynabFromImport), findsOneWidget);

      await tapOn(tester, find.text(l10n.commonMore));
      await tapOn(tester, find.text(l10n.settingsData));
      await tapOn(tester, find.text(l10n.settingsYnabCta));
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabExit));
      expect(find.text(l10n.settingsYnabDesc), findsOneWidget);
    },
  );

  testApp(
    'a new device takes a YNAB budget over instead of starting empty',
    _phone,
    seed: false,
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await tapOn(tester, find.text(l10n.onboardingCreate));
      await tapOn(tester, find.text('1,234.56'));
      await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
      await tapOn(tester, find.text(l10n.onboardingYnab));
      expect(find.text(l10n.ynabTitle), findsOneWidget);
      expect(find.text(l10n.commonMore), findsNothing);
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabExit));
      expect(find.text(l10n.onboardingCreate), findsOneWidget);

      await tapOn(tester, find.text(l10n.onboardingYnab));
      await tapOn(tester, find.text(l10n.ynabPickFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await tapOn(tester, _button(l10n.commonContinue));
      expect(find.text(l10n.ynabReplaceNote), findsNothing);
      await tapOn(tester, _button(l10n.ynabTakeOver));
      await tapOn(tester, _button(l10n.ynabOpenBudget));

      expect(find.text(l10n.commonMore), findsOneWidget);
      expect(find.text('Courses'), findsWidgets);
      // The formats chosen before the takeover apply to the budget taken.
      expect(moneyFormat.style, NumberStyle.english);
    },
  );

  testApp(
    'an export picked on a new device is ready to be read',
    _phone,
    seed: false,
    overrides: [
      startFilePickerProvider.overrideWithValue(
        () async => [_picked('$_eur.zip')],
      ),
    ],
    (tester) async {
      await tapOn(tester, find.text(l10n.commonImportFile));
      await tapOn(tester, _button(l10n.ynabReadContent));
      await tapOn(tester, _button(l10n.commonContinue));
      await tapOn(tester, _button(l10n.ynabTakeOver));
      await tapOn(tester, find.bySemanticsLabel(l10n.ynabExit));

      expect(find.text(l10n.onboardingCreate), findsNothing);
      expect(find.text(l10n.commonMore), findsOneWidget);
      expect(find.text('Courses'), findsWidgets);
    },
  );
}

final _asked = <String>[];

Completer<void>? _slow;

class _Refusing extends BudgetRepository {
  _Refusing(super.db, super.journal);

  @override
  Future<void> takeOver(
    BudgetData budget, {
    required String name,
    Map<String, LinkRead> links = const {},
  }) => Future.error(StateError('disk full'));
}
