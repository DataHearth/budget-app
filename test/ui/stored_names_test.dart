import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/account_types.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/stored_names.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/transactions/form_parts.dart';

import 'harness.dart';

const _phone = Size(390, 1600);
const _desktop = Size(1280, 1000);
const _english = Locale('en');

/// A payee written by a reconciliation, one the user could pick again.
Future<void> _adjusted(BudgetRepository repo) async {
  final data = await repo.load();
  await repo.saveTransaction(
    TransactionInput(
      accountId: data.accounts
          .singleWhere((a) => a.name == 'Compte courant')
          .id,
      date: '2026-12-20',
      amount: -1234,
      payee: adjustmentPayee,
    ),
  );
}

Future<BudgetData> _stored(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PeculeApp)),
  );
  return (await tester.runAsync(
    () async => (await container.read(repositoryProvider.future)).load(),
  ))!;
}

Future<Map<String, String>> _payees(WidgetTester tester) async => {
  for (final t in (await _stored(tester)).transactions) t.id: t.payee,
};

void main() {
  test('only the names the app writes are translated', () {
    addTearDown(() => l10n = lookupAppLocalizations(const Locale('fr')));
    const written = [
      openingPayee,
      adjustmentPayee,
      'Virement\u00A0: Courant → Livret',
      'Solde de départ en vacances',
      '',
    ];
    expect(written.map(payeeLabel), [
      openingPayee,
      'Ajustement du solde',
      ...written.skip(2),
    ]);

    l10n = lookupAppLocalizations(_english);
    expect(written.map(payeeLabel), [
      'Opening balance',
      'Reconciliation adjustment',
      'Transfer: Courant → Livret',
      'Solde de départ en vacances',
      '',
    ]);
    for (final payee in written) {
      expect(storedPayee(payeeLabel(payee), was: payee), payee);
    }
    // Written by the user, whatever it looks like.
    expect(
      storedPayee('Opening balance', was: 'Opening balance'),
      'Opening balance',
    );
    expect(
      storedPayee('Reconciliation adjustment', was: 'EDF'),
      adjustmentPayee,
    );
    expect(storedPayee('EDF'), 'EDF');
    expect(accountTypes.map((t) => accountTypeLabel(t.$1)), [
      'Checking',
      'Savings',
      'Cash',
      'Credit card',
      'Investment',
      'Loan',
    ]);
  });

  testApp(
    'the register shows them, finds them and stores them as they were',
    _desktop,
    platform: TargetPlatform.linux,
    locale: _english,
    prepare: _adjusted,
    (tester) async {
      final before = await _payees(tester);
      await tapOn(tester, find.text('Compte courant').first);
      expect(find.text('Solde de départ'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, l10n.registerSearchHint),
        'reconciliation adj',
      );
      await settle(tester);
      expect(find.text('Opening balance'), findsNothing);
      await tapOn(tester, find.text('Reconciliation adjustment'));
      await tapOn(tester, find.text('Save'));
      expect(await _payees(tester), before);

      await tester.enterText(
        find.widgetWithText(TextField, l10n.registerSearchHint),
        'opening',
      );
      await settle(tester);
      await tapOn(tester, find.text('Opening balance'));
      await tapOn(tester, find.text('Save'));
      expect(await _payees(tester), before);
    },
  );

  testApp(
    'the form keeps the payee it opened and offers it by the name on screen',
    _phone,
    locale: _english,
    prepare: _adjusted,
    (tester) async {
      final before = await _payees(tester);
      await tapOn(tester, find.text('Accounts'));
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Reconciliation adjustment'));
      await tapOn(tester, find.text('Save'));
      expect(await _payees(tester), before);

      await tapOn(tester, find.text('EDF'));
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(FieldRow),
          matching: find.text('Payee'),
        ),
      );
      await tester.enterText(find.byType(TextField).last, 'reconc');
      await settle(tester);
      await tapOn(tester, find.text('Reconciliation adjustment').last);
      await tapOn(tester, find.text('Save'));
      expect(
        (await _payees(tester)).values.where((p) => p == adjustmentPayee),
        hasLength(2),
      );
    },
  );

  testApp(
    'the group of the cards is renamed by its user only',
    _phone,
    locale: _english,
    (tester) async {
      Future<String?> name() async =>
          (await _stored(tester)).groups
              .singleWhere((g) => g.id == cardGroupId)
              .name;
      await tapOn(tester, find.text('More'));
      await tapOn(tester, find.text('Categories'));
      final field = find.widgetWithText(TextField, 'Card payments');
      await tapOn(tester, field);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(await name(), cardGroupName);
      await tester.enterText(field, 'Cards');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(await name(), 'Cards');
      expect(find.widgetWithText(TextField, 'Cards'), findsOneWidget);
    },
  );

  testApp(
    'an account added in English is stored like any other',
    _phone,
    locale: _english,
    (tester) async {
      await tapOn(tester, find.text('Accounts'));
      await tapOn(tester, find.bySemanticsLabel(l10n.commonAddAccount).first);
      await tapOn(tester, find.text(l10n.commonManualAccount));
      await tester.enterText(find.byType(TextField).first, 'Rainy day');
      await tapOn(tester, find.text('Savings'));
      await tester.enterText(find.byType(TextField).last, '100');
      await tapOn(tester, find.text(l10n.accountsCreate));
      final data = await _stored(tester);
      final account = data.accounts.singleWhere((a) => a.name == 'Rainy day');
      expect(account.type, savingsType);
      expect(
        data.transactions.singleWhere((t) => t.accountId == account.id).payee,
        openingPayee,
      );
    },
  );
}
