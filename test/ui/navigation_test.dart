import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _tablet = Size(1024, 800);
const _desktop = Size(1280, 1000);

Color? _color(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).last).style?.color;

void main() {
  // The app's « Grande » size is 1.1 and a phone's own setting goes beyond.
  for (final (size, place) in [
    (const Size(768, 1024), 'the rail of a tablet'),
    (const Size(320, 640), 'the tab bar of a phone'),
  ]) {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testApp('$place holds a larger text', size, platform: platform, (
        tester,
      ) async {
        for (final scale in [1.1, 1.3]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await settle(tester);
          await tapOn(tester, find.text('Comptes').last);
          await tapOn(tester, find.text('Budget').last);
          expect(find.text('Comptes'), findsWidgets);
        }
      });
    }
  }

  for (final (platform, ios) in [
    (TargetPlatform.android, false),
    (TargetPlatform.iOS, true),
  ]) {
    testApp(
      'the tab of the screen open is ${ios ? 'tinted' : 'set on a pill'}',
      _phone,
      platform: platform,
      (tester) async {
        final c = tester.element(find.text('Budget').last).colors;
        expect(_color(tester, 'Budget'), ios ? c.accent : c.text);
        expect(_color(tester, 'Comptes'), c.textTertiary);
        final pills = find.byWidgetPredicate(
          (w) =>
              w is AnimatedContainer &&
              (w.decoration as BoxDecoration?)?.color == c.accentSoft,
        );
        expect(pills, ios ? findsNothing : findsOneWidget);
      },
    );
  }

  testApp('the rail names the amounts switch and opens the review', _tablet, (
    tester,
  ) async {
    expect(find.text(Prefs.amounts), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Masquer les montants'));
    expect(find.bySemanticsLabel('Afficher les montants'), findsOneWidget);
    final amounts = find.descendant(
      of: find.byType(Amount),
      matching: find.byType(ExcludeSemantics),
    );
    expect(amounts, findsWidgets);
    expect(
      tester.widgetList<ExcludeSemantics>(amounts).every((w) => w.excluding),
      isTrue,
    );

    await tapOn(
      tester,
      find.bySemanticsLabel('À valider, 5 opérations en attente'),
    );
    expect(find.text('5 opérations en attente'), findsOneWidget);
    expect(
      find.bySemanticsLabel(BankLabels.back),
      findsNothing,
      reason: 'the rail is the way back',
    );
  });

  testApp(
    'the sidebar opens the budget menu and its settings',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(find.text('Budget perso'), findsOneWidget);
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsNothing);
      await tapOn(
        tester,
        find.bySemanticsLabel(Prefs.switchBudget('Budget perso')),
      );
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsOneWidget);
      expect(find.text(Prefs.budgetOpen), findsOneWidget);
      expect(find.text('Budget perso'), findsNWidgets(2));

      await tapOn(tester, find.text(Prefs.devices));
      expect(find.text(Prefs.budgetsHere.toUpperCase()), findsNothing);
      expect(find.text(Prefs.syncState), findsOneWidget);

      await tapOn(
        tester,
        find.bySemanticsLabel(Prefs.switchBudget('Budget perso')),
      );
      await tapOn(tester, find.text(Prefs.budgetSettings));
      expect(find.text(Prefs.monthStart), findsOneWidget);
      expect(find.text(Prefs.syncState), findsNothing);
    },
  );
}
