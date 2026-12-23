import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/main.dart';
import 'package:pecule/ui/review/review_parts.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);

/// A Pixel phone of 1080 × 2400 pixels, in logical pixels.
const _pixel = Size(412, 915);

/// A phone long enough to build a whole register at once: its list is lazy,
/// and what sits above the transactions would push some out of reach.
const _tallPhone = Size(390, 1600);
const _narrow = Size(320, 640);
const _tablet = Size(1024, 800);
const _desktop = Size(1280, 824);

Finder _undo(String label) => find.byWidgetPredicate(
  (w) => w is Tooltip && (w.message ?? '').contains(label),
);

Finder _card(String payee) =>
    find.ancestor(of: find.text(payee), matching: find.byType(ReviewCard));

Finder _inCard(String payee, Finder finder) =>
    find.descendant(of: _card(payee), matching: finder);

Future<BudgetData> _load(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PeculeApp)),
  );
  return (await tester.runAsync(
    () => container.read(budgetDataProvider.future),
  ))!;
}

Future<void> _openReview(WidgetTester tester) async {
  await tapOn(tester, find.text('Comptes'));
  await tapOn(tester, find.text('À valider'));
}

void main() {
  testApp('bank lines are approved, filed and merged from their card', _phone, (
    tester,
  ) async {
    expect(find.widgetWithText(CountBadge, '5'), findsOneWidget);
    await _openReview(tester);
    expect(find.text('5 opérations en attente'), findsOneWidget);
    expect(find.text('EDF'), findsNothing);

    // Each line says where its category comes from.
    expect(
      _inCard('Free Mobile', find.text(l10n.reviewReasonScheduled)),
      findsOneWidget,
    );
    expect(
      _inCard('Carrefour City', find.text(l10n.settingsRuleReason)),
      findsOneWidget,
    );
    expect(
      _inCard('La Table du Canal', find.text(l10n.reviewReasonChosen)),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Valider 3 prêtes'));
    expect(find.text('3 opérations validées'), findsOneWidget);
    expect(find.text('2 opérations en attente'), findsOneWidget);
    expect(find.text('Free Mobile'), findsNothing);
    expect(find.widgetWithText(CountBadge, '2'), findsNothing);

    expect(
      _inCard('SNCF Connect', find.text(l10n.reviewChooseCategory)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Valider SNCF Connect'), findsNothing);
    await tapOn(tester, find.bySemanticsLabel('Catégoriser SNCF Connect'));
    expect(find.text('Catégorie pour SNCF Connect'), findsOneWidget);
    expect(
      find.text('${formatCents(-6400)} · Visa Premier · 14 déc.'),
      findsOneWidget,
    );
    // A category chosen by hand is remembered for the payee unless told
    // otherwise.
    expect(
      tester.widget<RuleToggle>(find.byType(RuleToggle)).on,
      isFalse,
      reason: 'nothing is chosen yet',
    );
    await tapOn(tester, find.text('Transport et carburant'));
    expect(
      _inCard('SNCF Connect', find.text(l10n.reviewReasonChosen)),
      findsOneWidget,
    );
    await tapOn(tester, find.bySemanticsLabel('Valider SNCF Connect'));
    expect(
      find.text('SNCF Connect validée${l10n.reviewRuleSaved}'),
      findsOneWidget,
    );
    final data = await _load(tester);
    final sncf = data.payees.singleWhere((p) => p.name == 'SNCF Connect');
    expect(
      data.payeeRules.singleWhere((r) => r.payeeId == sncf.id).pattern,
      'SNCF INTERNET PARIS',
    );
    expect(
      data.categories.singleWhere((c) => c.id == sncf.categoryId).name,
      'Transport et carburant',
    );

    expect(
      _inCard('Boulangerie', find.text(l10n.reviewDuplicateTitle)),
      findsOneWidget,
    );
    await tapOn(tester, find.bySemanticsLabel('Fusionner Boulangerie'));
    expect(find.text(l10n.reviewMergedToast), findsOneWidget);
    expect(find.text(l10n.reviewAllDone), findsOneWidget);

    // Back where the review was opened from.
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.bySemanticsLabel('Dépointer Boulangerie'), findsOneWidget);
  });

  testApp('the rule switch turned off approves without a rule', _phone, (
    tester,
  ) async {
    await _openReview(tester);
    await tapOn(
      tester,
      _inCard(
        'La Table du Canal',
        find.bySemanticsLabel('Modifier Restaurants'),
      ),
    );
    expect(tester.widget<RuleToggle>(find.byType(RuleToggle)).on, isTrue);
    await tapOn(tester, find.byType(RuleToggle));
    expect(tester.widget<RuleToggle>(find.byType(RuleToggle)).on, isFalse);
    await tapOn(tester, find.text('Restaurants').last);
    await tapOn(tester, find.bySemanticsLabel('Valider La Table du Canal'));
    expect(find.text('La Table du Canal validée'), findsOneWidget);
    final data = await _load(tester);
    expect(data.payees.where((p) => p.name == 'La Table du Canal'), isEmpty);
  });

  testApp(
    'a duplicate is kept, and a rejected line comes back with undo',
    _tallPhone,
    (tester) async {
      await _openReview(tester);
      await tapOn(tester, find.bySemanticsLabel('Tout garder Boulangerie'));
      expect(find.text(l10n.reviewKeptToast), findsOneWidget);
      expect(find.text('4 opérations en attente'), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel('Rejeter SNCF Connect'));
      expect(find.text('SNCF Connect rejetée'), findsOneWidget);
      expect(find.text('3 opérations en attente'), findsOneWidget);
      expect(find.text('SNCF Connect'), findsNothing);

      await tapOn(tester, _undo('Rejet de SNCF'));
      expect(find.text('4 opérations en attente'), findsOneWidget);
      expect(find.text('SNCF Connect'), findsOneWidget);
    },
  );

  testApp('a line is split between categories, then unsplit', _tallPhone, (
    tester,
  ) async {
    await _openReview(tester);
    await tapOn(tester, find.bySemanticsLabel('Catégoriser SNCF Connect'));
    await tapOn(tester, find.text('Ventiler…'));
    expect(find.text(l10n.reviewSplitTitle), findsOneWidget);
    expect(find.text(l10n.reviewBankText(formatCents(6400))), findsOneWidget);
    expect(find.text(l10n.reviewApply), findsOneWidget);

    Future<void> pick(int line, String category) async {
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('^${l10n.reviewLineCategory(line)}')),
      );
      await tapOn(tester, find.text(category).last);
    }

    await pick(1, 'Transport et carburant');
    await pick(2, 'Restaurants');
    await tester.enterText(
      find.descendant(
        of: find.bySemanticsLabel(l10n.reviewLineAmount(1)),
        matching: find.byType(TextField),
      ),
      '50',
    );
    await settle(tester);
    expect(find.text(l10n.reviewRestToShare), findsOneWidget);
    expect(find.text(formatCents(1400)), findsOneWidget);
    await tapOn(tester, find.text(l10n.reviewComplete));
    expect(find.text(l10n.reviewAllShared), findsOneWidget);
    await tapOn(tester, find.text(l10n.reviewApply));

    expect(
      find.descendant(
        of: find.byType(ToastPill),
        matching: find.text(l10n.transactionSplitValue(2)),
      ),
      findsOneWidget,
    );
    expect(
      _inCard('SNCF Connect', find.text('Ventilée sur 2 catégories')),
      findsOneWidget,
    );
    expect(
      _inCard(
        'SNCF Connect',
        find.text(
          'Transport et carburant ${formatCents(5000)} · '
          'Restaurants ${formatCents(1400)}',
        ),
      ),
      findsOneWidget,
    );
    var sncf = (await _load(tester)).transactions
        .singleWhere((t) => t.payee == 'SNCF Connect');
    expect([for (final s in sncf.splitShares) s.amount], [-5000, -1400]);

    await tapOn(
      tester,
      _inCard(
        'SNCF Connect',
        find.bySemanticsLabel('Modifier Ventilée sur 2 catégories'),
      ),
    );
    await tapOn(tester, find.text(l10n.commonRemove));
    expect(find.text(l10n.reviewUnsplitToast), findsOneWidget);
    sncf = (await _load(tester)).transactions
        .singleWhere((t) => t.payee == 'SNCF Connect');
    expect(sncf.isSplit, isFalse);
    expect(
      _inCard('SNCF Connect', find.text('Transport et carburant')),
      findsOneWidget,
    );
  });

  testApp(
    'a tablet shows the line selected, with what the bank sent',
    _tablet,
    (tester) async {
      Future<void> reach(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find
              .descendant(
                of: find.bySemanticsLabel(l10n.reviewSelected),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await settle(tester);
      }

      await tapOn(tester, find.bySemanticsLabel(RegExp('^À valider, 6')));
      expect(find.text(l10n.reviewBankData.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.reviewLabel), findsOneWidget);

      await tapOn(tester, find.text('CB EDF 16/12').first);
      expect(find.text('CB EDF 16/12'), findsNWidgets(2));
      expect(find.text('16 déc. 2026'), findsOneWidget);
      expect(find.text(l10n.reviewReference), findsOneWidget);
      expect(find.text('FR-FIT-42'), findsOneWidget);
      await reach(find.text(l10n.reviewPrevious.toUpperCase()));
      expect(find.text('12 déc.'), findsOneWidget);

      await tapOn(tester, find.text('Free Mobile').first);
      expect(find.text(l10n.reviewReference), findsNothing);
      await reach(find.text(l10n.reviewFirstOne));

      await tapOn(tester, find.text('Boulangerie').first);
      expect(find.text(l10n.reviewYourEntry.toUpperCase()), findsOneWidget);
      expect(find.text(l10n.reviewMergeKeeps), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('Garder les deux Boulangerie'));
      expect(find.text(l10n.reviewKeptToast), findsOneWidget);
      expect(find.text('5 opérations en attente'), findsOneWidget);

      // The category list of the pane files the line in place.
      await tapOn(tester, find.text('SNCF Connect').first);
      await tapOn(tester, find.text('Santé').last);
      expect(find.text('Visa Premier · 14 déc. · Santé'), findsOneWidget);
    },
    prepare: (repo) async {
      // The demo's rule names EDF's bank lines, which join its history;
      // without its category, the line waits for one.
      final before = await repo.watch().first;
      await repo.setPayeeCategory(
        payeeList(before).singleWhere((p) => p.name == 'EDF'),
        null,
      );
      final data = await repo.watch().first;
      final bank = data.accounts.singleWhere((a) => a.name == 'Compte courant');
      await repo.importStatement(
        bank,
        classifyLines(
          [
            const StatementLine(
              date: '2026-12-16',
              amount: -3100,
              label: 'CB EDF 16/12',
              reference: 'FR-FIT-42',
            ),
          ],
          bank.id,
          data.transactions,
          payees: data.payees,
          rules: data.payeeRules,
        ),
        pending: true,
      );
    },
  );

  testApp(
    'a desktop approves and rejects the lines ticked',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^À valider, 5')));
      expect(find.text(l10n.reviewCheckHint), findsOneWidget);
      for (final head in ['Date', 'Tiers', 'Catégorie', 'Montant', 'État']) {
        expect(find.text(head.toUpperCase()), findsWidgets);
      }

      await tapOn(tester, find.bySemanticsLabel('Sélectionner Free Mobile'));
      await tapOn(tester, find.bySemanticsLabel('Sélectionner SNCF Connect'));
      expect(find.text('2 sélectionnées'), findsOneWidget);
      // Only what is ready is approved.
      await tapOn(tester, find.text(l10n.reviewApproveChecked));
      expect(find.text('1 opération validée'), findsOneWidget);
      expect(find.textContaining('4 opérations en attente'), findsOneWidget);
      expect(find.widgetWithText(CountBadge, '4'), findsWidgets);

      await tapOn(tester, find.bySemanticsLabel('Tout sélectionner'));
      expect(find.text('4 sélectionnées'), findsOneWidget);
      await tapOn(tester, find.text(l10n.reviewRejectChecked));
      expect(find.text('4 opérations rejetées'), findsOneWidget);
      expect(find.text(l10n.reviewAllDone), findsOneWidget);
    },
  );

  testApp(
    'a desktop files a line from its row',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^À valider, 5')));
      await tapOn(tester, find.bySemanticsLabel('Catégorie de SNCF Connect'));
      expect(find.text('Catégorie pour SNCF Connect'), findsOneWidget);
      await tapOn(tester, find.text('Santé').last);
      expect(
        find.bySemanticsLabel('Valider SNCF Connect'),
        findsOneWidget,
        reason: 'the line selected is now ready',
      );
    },
  );

  testApp('accounts say what they ask and lead to it', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    expect(find.bySemanticsLabel(RegExp('4 à valider')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 à valider')), findsOneWidget);

    expect(find.text('5 lignes bancaires en attente'), findsOneWidget);
    await tapOn(tester, find.text('À valider'));
    expect(find.text('5 opérations en attente'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    await tapOn(tester, find.text('Visa Premier'));
    await tapOn(tester, find.text('1 ligne bancaire à valider'));
    expect(find.text('1 ligne bancaire à valider'), findsNothing);
    expect(find.text('SNCF Connect'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^(Pointer|Dépointer) ')), findsOne);
  });

  testApp('the review goes back to the budget it was opened from', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.bySemanticsLabel('Opérations à valider'));
    expect(find.text('5 opérations en attente'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel(l10n.commonBack));
    expect(find.text('Décembre 2026'), findsOneWidget);
  });

  testApp('a suspected duplicate is flagged until both are kept', _tallPhone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('Boulangerie'), findsNWidgets(2));
    expect(find.textContaining('Doublon possible'), findsOneWidget);
    expect(find.bySemanticsLabel('À valider, 4'), findsOneWidget);

    await tapOn(tester, find.bySemanticsLabel('Garder les deux Boulangerie'));
    await scrollToTop(tester);
    expect(find.bySemanticsLabel('À valider, 3'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('À valider, 3'));
    expect(find.text('Boulangerie'), findsNothing);
    await tapOn(tester, find.text('Toutes'));
    expect(find.text('Boulangerie'), findsNWidgets(2));
    expect(find.textContaining('Doublon possible'), findsNothing);
  });

  testApp(
    'income without a category opens its panel with nothing chosen',
    _pixel,
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      await settle(tester);
      await _openReview(tester);
      const payee = 'VIR SEPA MUTUELLE REMBT';
      expect(
        _inCard(payee, find.text(l10n.reviewChooseCategory)),
        findsOneWidget,
      );
      // The label is the payee: the card does not say it twice.
      expect(find.text(payee), findsOneWidget);
      await tapOn(tester, find.bySemanticsLabel('Catégoriser $payee'));
      // The rule switch at the foot of the panel clears the gesture bar.
      expect(
        tester.getRect(find.byType(RuleToggle)).bottom,
        lessThanOrEqualTo(_pixel.height - 24),
      );
      final toAssign = tester.widget<Tappable>(
        find.ancestor(
          of: find.text(l10n.commonToAssign),
          matching: find.byType(Tappable),
        ),
      );
      expect(toAssign.selected, isFalse);
      expect(
        tester
            .widgetList<Tappable>(
              find.descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Tappable),
              ),
            )
            .where((t) => t.selected ?? false),
        isEmpty,
      );

      await tapOn(tester, find.text(l10n.commonToAssign));
      expect(_inCard(payee, find.text(l10n.registerInflow)), findsOneWidget);
      await tapOn(
        tester,
        find.bySemanticsLabel('Modifier ${l10n.registerInflow}'),
      );
      expect(
        tester
            .widget<Tappable>(
              find.ancestor(
                of: find.text(l10n.commonToAssign),
                matching: find.byType(Tappable),
              ),
            )
            .selected,
        isTrue,
      );
    },
    prepare: (repo) async {
      final data = await repo.watch().first;
      final bank = data.accounts.singleWhere((a) => a.name == 'Compte courant');
      await repo.importStatement(
        bank,
        classifyLines(
          [
            const StatementLine(
              date: '2026-12-18',
              amount: 4500,
              label: 'VIR SEPA MUTUELLE REMBT',
            ),
          ],
          bank.id,
          data.transactions,
        ),
        pending: true,
      );
    },
  );

  testApp('an entry without a category is counted on its account', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Comptes'));
    await tapOn(tester, find.text('Compte courant'));
    expect(find.text('4 lignes bancaires à valider'), findsOneWidget);
    expect(find.bySemanticsLabel('Sans catégorie, 1'), findsNothing);

    await tapOn(tester, find.text('Ajouter'));
    await typeAmount(tester, '24');
    await pickPayee(tester, 'Marché');
    await tapOn(tester, find.text('Enregistrer'));
    await scrollToTop(tester);

    await tapOn(tester, find.bySemanticsLabel('Sans catégorie, 1'));
    expect(find.text('Marché'), findsOneWidget);
    expect(find.text('Free Mobile'), findsNothing);

    await tapOn(tester, find.bySemanticsLabel('Retour aux comptes'));
    expect(
      find.bySemanticsLabel(RegExp('4 à valider, 1 sans catégorie')),
      findsOneWidget,
    );
    // The navigation counts only what the bank sent.
    expect(find.widgetWithText(CountBadge, '5'), findsOneWidget);
  });

  testApp(
    'the pane keeps the date of your entry on one line at a larger text',
    _tablet,
    (tester) async {
      await tapOn(tester, find.bySemanticsLabel(RegExp('^À valider, ')).first);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await tapOn(tester, find.text('Boulangerie').first);
      final entry = find
          .ancestor(
            of: find.text(l10n.reviewYourEntry.toUpperCase()),
            matching: find.byType(Column),
          )
          .first;
      final date = find.descendant(
        of: entry,
        matching: find.byWidgetPredicate(
          (w) => w is Text && RegExp(r'^\d+ \S+$').hasMatch(w.data ?? ''),
        ),
      );
      final payee = find.descendant(
        of: entry,
        matching: find.text('Boulangerie'),
      );
      expect(
        tester.getSize(date).height,
        tester.getSize(payee).height,
        reason: 'the date takes one line, as the payee beside it',
      );
    },
  );

  testApp('a line is split on a 320 px phone with large text', _narrow, (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    await _openReview(tester);
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Catégoriser SNCF Connect'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapOn(tester, find.bySemanticsLabel('Catégoriser SNCF Connect'));
    await tapOn(tester, find.text('Ventiler…'));
    expect(find.text(l10n.reviewEqualParts), findsOneWidget);
  });
}
