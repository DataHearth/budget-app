import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/preferences.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/language.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);
const _english = Locale('en', 'US');

/// Changes the language of the system while the app runs.
Future<void> _system(WidgetTester tester, Locale locale) async {
  tester.platformDispatcher.localesTestValue = [locale];
  await settle(tester);
}

/// Tells nobody that it reads a text.
class _Quiet extends StatelessWidget {
  const _Quiet();

  @override
  Widget build(BuildContext context) => Text(l10n.commonCancel);
}

void main() {
  testWidgets('a text whose widget listens to nothing changes too', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.localesTestValue = [const Locale('fr')];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeResolutionCallback: appLocale,
        builder: (context, child) => LanguageScope(child: child!),
        home: const _Quiet(),
      ),
    );
    expect(find.text('Annuler'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = [_english];
    await tester.pump();
    expect(find.text('Cancel'), findsOneWidget);
  });

  testApp('a system in another language than French gives English', _phone, (
    tester,
  ) async {
    expect(find.text('LEFT TO ASSIGN'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    // The amounts follow the budget, not the language.
    expect(find.text('184,00\u00A0€'), findsOneWidget);
    expect(
      MaterialLocalizations.of(tester.element(find.byType(Navigator)))
          .pasteButtonLabel,
      'Paste',
    );

    await _system(tester, const Locale('fr', 'BE'));
    expect(find.text('RESTE À ATTRIBUER'), findsOneWidget);
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(
      MaterialLocalizations.of(tester.element(find.byType(Navigator)))
          .pasteButtonLabel,
      'Coller',
    );
  }, locale: const Locale('de', 'DE'));

  testApp('the language chosen holds whatever the system speaks', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Plus'));
    await tapOn(tester, find.text('Langue et formats'));
    await tapOn(tester, find.text('English'));
    expect(find.text('System language'), findsOneWidget);
    expect(find.text('Langue du système'), findsNothing);
    await _system(tester, const Locale('fr'));
    expect(find.text('System language'), findsOneWidget);

    await _system(tester, _english);
    await tapOn(tester, find.text('Français'));
    expect(find.text('Langue du système'), findsOneWidget);
    await tapOn(tester, find.text('Langue du système'));
    expect(find.text('System language'), findsOneWidget);
  });

  testApp('a panel left open changes language', _phone, (tester) async {
    await tapOn(tester, find.text('Décembre 2026'));
    expect(find.text('Choisir un mois'), findsOneWidget);
    expect(find.text('Janvier 2027'), findsOneWidget);
    await _system(tester, _english);
    expect(find.text('Choose a month'), findsOneWidget);
    expect(find.text('January 2027'), findsOneWidget);
  });

  testApp(
    'the language outlives a switch of budget',
    _desktop,
    (tester) async {
      await tapOn(
        tester,
        find.bySemanticsLabel(l10n.settingsSwitchBudget('Budget perso')),
      );
      await tapOn(tester, find.text('New budget'));
      expect(find.text(l10n.onboardingCreateAnotherText), findsOneWidget);
      expect(l10n.localeName, 'en');
      expect(
        ProviderScope.containerOf(tester.element(find.byType(PeculeApp)))
            .read(prefsProvider)
            .values,
        containsPair('language', 'english'),
      );
    },
    platform: TargetPlatform.linux,
    prefs: {'language': 'english'},
  );
}
