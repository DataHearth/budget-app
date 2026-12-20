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
import 'package:pecule/ui/import/import_screen.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/panel.dart';
import 'package:pecule/ui/ynab/ynab_screen.dart';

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
  await tapOn(tester, find.text(Prefs.more));
  await tapOn(tester, find.text(Prefs.data));
  await tapOn(tester, find.text(Prefs.ynabCta));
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
      expect(find.text(Ynab.title), findsOneWidget);
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(_enabled(tester, Ynab.readContent), isFalse);
      expect(find.text(Ynab.compareTitle.toUpperCase()), findsOneWidget);

      await tapOn(tester, find.text(Ynab.pickFile));
      expect(find.text('$_eur.zip'), findsOneWidget);
      expect(find.text(Ynab.planFound(3, 3)), findsOneWidget);
      expect(find.text(Ynab.registerFound(16, 4)), findsOneWidget);
      expect(
        find.text(
          Ynab.detected(tabs: true, decimalComma: true, dates: 'JJ/MM/AAAA'),
        ),
        findsOneWidget,
      );
      await tapOn(tester, _button(Ynab.readContent));

      expect(find.text(Ynab.stepLine(1)), findsOneWidget);
      expect(find.text(Ynab.contentFromFile), findsOneWidget);
      expect(find.text(Ynab.accountsKept(4, 4)), findsOneWidget);
      expect(find.text(Ynab.cardPaymentsTo), findsOneWidget);
      // The file cannot say which categories are hidden.
      expect(find.text(Ynab.takeHiddenLabel), findsNothing);
      await tapOn(tester, find.bySemanticsLabel(Ynab.take('Livret A')));
      expect(find.text(Ynab.accountsKept(3, 4)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(Ynab.take('Livret A')));
      await tapOn(
        tester,
        find.bySemanticsLabel(
          RegExp('^${Ynab.typeOf('Assurance vie')}\u00A0: '),
        ),
      );
      await tapOn(tester, find.text('Épargne').last);
      await tapOn(tester, _button(Ynab.next));

      expect(find.text(Ynab.stepLine(2)), findsOneWidget);
      expect(find.text(Ynab.allMatch(4, toAssign: false)), findsOneWidget);
      expect(find.text(Ynab.toAssignNotGiven), findsOneWidget);
      expect(find.text(Ynab.todoGoals), findsOneWidget);
      expect(find.text(Ynab.todoScheduled), findsOneWidget);
      // All of the history is from this year.
      expect(find.text(Ynab.operationsShort(16)), findsNWidgets(2));
      expect(find.text(Ynab.operationsShort(1)), findsOneWidget);
      expect(find.text(Ynab.replaceNote), findsOneWidget);

      final name = find.bySemanticsLabel(Ynab.name);
      await tester.enterText(find.byType(TextField).first, ' ');
      await settle(tester);
      expect(find.text(Ynab.nameMissing), findsOneWidget);
      expect(_enabled(tester, Ynab.takeOver), isFalse);
      expect(name, findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Mon budget');
      await settle(tester);
      await tapOn(tester, find.text(Ynab.balancesOnly));
      await tapOn(tester, _button(Ynab.takeOver));

      expect(find.text(Ynab.doneTitle), findsOneWidget);
      expect(find.text(Ynab.doneMatch), findsOneWidget);
      expect(find.text(Ynab.openingsOnly), findsNothing);
      await tapOn(tester, _button(Ynab.openBudget));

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
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      await tapOn(tester, _button(Ynab.next));
      await tester.ensureVisible(find.text('Compte courant'));
      await settle(tester);
      // On one line, below the name of its column.
      expect(tester.getSize(find.text('Compte courant')).height, lessThan(20));
      expect(
        tester.getTopLeft(find.text('Compte courant')).dy,
        lessThan(tester.getTopLeft(find.text('5\u202F008,50\u00A0€').first).dy),
      );

      await tapOn(tester, find.text(Ynab.useToken));
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(find.text(Ynab.tokenNote), findsOneWidget);
      expect(_enabled(tester, Ynab.readContent), isFalse);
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
      await tapOn(tester, find.text(Prefs.data));
      await tapOn(tester, find.text(Prefs.ynabCta));
      expect(find.text(Ynab.wideTitle), findsOneWidget);
      expect(find.text(Ynab.stepLine(0)), findsOneWidget);
      expect(find.text(FlowLabels.summary), findsNothing);
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      // Each account on one line: its type beside its name.
      final name = tester.getRect(find.text('Compte courant').first);
      final type = tester.getRect(find.text('Compte courant').last);
      expect(type.left, greaterThan(name.right));
      expect((type.center.dy - name.center.dy).abs(), lessThan(20));
      await tapOn(tester, _button(Ynab.next));
      await tapOn(tester, _button(Ynab.takeOver));
      expect(find.text(Ynab.doneTitle), findsOneWidget);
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
      await tapOn(tester, find.text(Prefs.data));
      await tapOn(tester, find.text(Prefs.ynabCta));
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      final name = tester.getRect(find.text('Compte courant').first);
      final type = tester.getRect(find.text('Compte courant').last);
      expect(type.top, greaterThan(name.bottom));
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
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      await tapOn(tester, _button(Ynab.next));
      await tapOn(tester, _button(Ynab.takeOver));
      expect(find.text(Ynab.failed), findsOneWidget);
      expect(find.text(Ynab.stepLine(2)), findsOneWidget);
      expect(_enabled(tester, Ynab.takeOver), isTrue);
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
      await tapOn(
        tester,
        find.bySemanticsLabel('Importer un fichier bancaire'),
      );
      await tapOn(tester, find.text(Ynab.fromImport));
      expect(find.text(Ynab.wideTitle), findsOneWidget);
      expect(find.text(Ynab.steps[2]), findsOneWidget);
      expect(find.text(FlowLabels.summary), findsOneWidget);
      expect(find.text(Ynab.nextSource), findsOneWidget);
      expect(find.text(Ynab.replacesBudget), findsOneWidget);

      await tapOn(tester, find.text(Ynab.apiSource));
      expect(find.text(Ynab.tokenNote), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'wrong');
      await settle(tester);
      await tapOn(tester, find.text(Ynab.readPlans));
      expect(find.text(Ynab.badToken), findsOneWidget);
      expect(_enabled(tester, Ynab.readContent), isFalse);

      await tester.enterText(find.byType(TextField), ' secret ');
      await settle(tester);
      expect(find.text(Ynab.badToken), findsNothing);
      await tapOn(tester, find.text(Ynab.readPlans));
      expect(find.text(Ynab.plansFound(2)), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp('^${Ynab.planToTake}\u00A0: Budget familial'),
        ),
        findsOneWidget,
      );
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('^${Ynab.planToTake}\u00A0: ')),
      );
      expect(find.text(Ynab.modified(DateTime(2024, 1, 2))), findsOneWidget);
      await tapOn(tester, find.text('Budget familial').last);
      _slow = Completer();
      await tapOn(tester, _button(Ynab.readContent));
      // While the plan is read, the button turns and cannot be pressed.
      final reading = tester.widget<PrimaryButton>(_button(Ynab.reading));
      expect(reading.busy, isTrue);
      expect(reading.onTap, isNull);
      expect(find.byType(SyncSpinner), findsOneWidget);
      expect(find.text(Ynab.readingContent), findsOneWidget);
      _slow!.complete();
      _slow = null;
      await settle(tester);
      expect(_asked, ['/v1/plans', '/v1/plans', '/v1/plans/plan-1']);
      // Going back and forth does not ask YNAB again.
      await tapOn(tester, find.widgetWithText(SecondaryButton, Ynab.back));
      await tapOn(tester, _button(Ynab.readContent));
      expect(_asked, hasLength(3));

      expect(find.text(Ynab.contentFromPlan('Budget familial')), findsOne);
      expect(find.text(Ynab.closed), findsOneWidget);
      expect(find.text(Ynab.takeHidden(2)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(Ynab.takeHiddenLabel));
      expect(find.text(Ynab.categoriesHint(2, 4)), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel(Ynab.takeHiddenLabel));
      await tapOn(tester, _button(Ynab.next));

      // What YNAB assigned to the card's payment is free again in Pécule.
      expect(find.text(Ynab.mismatch(1)), findsOneWidget);
      expect(find.text(Ynab.skippedGoals(1)), findsOneWidget);
      expect(find.text(Ynab.skippedScheduled(1)), findsOneWidget);
      expect(find.text(Ynab.toAssignCards), findsOneWidget);
      expect(find.text(Ynab.useToken), findsNothing);
      await tapOn(tester, _button(Ynab.takeOver));

      expect(find.text(Ynab.doneTitle), findsOneWidget);
      expect(find.text(Ynab.doneText), findsOneWidget);
      expect(find.text('2 · 1'), findsOneWidget);
      await tapOn(tester, find.text(Ynab.openDevices));
      expect(find.text(Prefs.syncNote), findsOneWidget);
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
          tapOn(tester, find.widgetWithText(SecondaryButton, Ynab.back));
      String name() => tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!
          .text;

      await tapOn(tester, find.text('Compte courant'));
      await tapOn(
        tester,
        find.bySemanticsLabel('Importer un fichier bancaire'),
      );
      await tapOn(tester, find.text(Ynab.fromImport));
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      await back();
      await tapOn(tester, find.text(Ynab.apiSource));
      await tester.enterText(find.byType(TextField), 'secret');
      await settle(tester);
      await tapOn(tester, find.text(Ynab.readPlans));
      await tapOn(tester, _button(Ynab.readContent));
      await back();
      await tapOn(tester, find.text(Ynab.fileSource));
      await tapOn(tester, _button(Ynab.readContent));
      await back();
      await tapOn(tester, find.text(Ynab.apiSource));
      await tapOn(tester, _button(Ynab.readContent));
      expect(find.text(Ynab.contentFromPlan('Budget familial')), findsOne);
      await tapOn(tester, _button(Ynab.next));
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
      await tapOn(
        tester,
        find.bySemanticsLabel('Importer un fichier bancaire').first,
      );
      await tapOn(tester, find.text(Ynab.fromImport));
      await tapOn(tester, find.text(Ynab.pickFile));
      expect(find.text(Ynab.noPlan), findsOneWidget);
      expect(_enabled(tester, Ynab.readContent), isFalse);
      await tapOn(tester, find.bySemanticsLabel(Ynab.removeFile));
      expect(find.text(Ynab.noPlan), findsNothing);

      await tapOn(tester, find.widgetWithText(SecondaryButton, Ynab.cancel));
      expect(find.text(Ynab.fromImport), findsOneWidget);
      await tapOn(tester, find.text(Ynab.fromImport));
      await tapOn(tester, find.bySemanticsLabel(Ynab.exit));
      expect(find.text(Ynab.fromImport), findsOneWidget);

      await tapOn(tester, find.text(Prefs.more));
      await tapOn(tester, find.text(Prefs.data));
      await tapOn(tester, find.text(Prefs.ynabCta));
      await tapOn(tester, find.bySemanticsLabel(Ynab.exit));
      expect(find.text(Prefs.ynabDesc), findsOneWidget);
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
      await tapOn(tester, find.text(Onboard.create));
      await tapOn(tester, find.text('1,234.56'));
      await tapOn(tester, find.text(Onboard.next));
      expect(find.text(Ynab.fromSetup), findsNothing);
      await tapOn(tester, find.text(Onboard.import));
      await tapOn(tester, find.text(Ynab.fromSetup));
      expect(find.text(Ynab.title), findsOneWidget);
      expect(find.text(Prefs.more), findsNothing);
      await tapOn(tester, find.bySemanticsLabel(Ynab.exit));
      expect(find.text(Onboard.startTitle), findsWidgets);

      await tapOn(tester, find.text(Ynab.fromSetup));
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      await tapOn(tester, _button(Ynab.next));
      expect(find.text(Ynab.replaceNote), findsNothing);
      await tapOn(tester, _button(Ynab.takeOver));
      await tapOn(tester, _button(Ynab.openBudget));

      expect(find.text(Prefs.more), findsOneWidget);
      expect(find.text('Courses'), findsWidgets);
      // The formats chosen before the takeover apply to the budget taken.
      expect(moneyFormat.style, NumberStyle.english);
    },
  );

  testApp(
    'leaving the takeover once done opens the budget taken over',
    _phone,
    seed: false,
    overrides: [
      _files(['$_eur.zip']),
    ],
    (tester) async {
      await tapOn(tester, find.text(Onboard.create));
      await tapOn(tester, find.text(Onboard.next));
      await tapOn(tester, find.text(Onboard.import));
      await tapOn(tester, find.text(Ynab.fromSetup));
      await tapOn(tester, find.text(Ynab.pickFile));
      await tapOn(tester, _button(Ynab.readContent));
      await tapOn(tester, _button(Ynab.next));
      await tapOn(tester, _button(Ynab.takeOver));
      await tapOn(tester, find.bySemanticsLabel(Ynab.exit));

      expect(find.text(Onboard.startTitle), findsNothing);
      expect(find.text(Prefs.more), findsOneWidget);
      expect(find.text('Courses'), findsWidgets);
    },
  );
}

final _asked = <String>[];

Completer<void>? _slow;

class _Refusing extends BudgetRepository {
  _Refusing(super.db, super.journal);

  @override
  Future<void> takeOver(BudgetData budget, {required String name}) =>
      Future.error(StateError('disk full'));
}
