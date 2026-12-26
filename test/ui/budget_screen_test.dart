import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/budget/assign_pad.dart';
import 'package:pecule/ui/budget/assign_sheet.dart';
import 'package:pecule/ui/budget/assigned_cell.dart';
import 'package:pecule/ui/widgets.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

Finder _assignTo(String category) =>
    find.bySemanticsLabel(RegExp('Attribuer de l’argent à $category'));

/// The assigned amount being typed in the table.
final _cell = find.descendant(
  of: find.byType(AssignedCell),
  matching: find.byType(TextField),
);

Future<void> _typeCell(
  WidgetTester tester,
  String text,
  LogicalKeyboardKey key,
) async {
  await tester.enterText(_cell, text);
  await tester.sendKeyEvent(key);
  await settle(tester);
}

void main() {
  testApp('phone shows the month, what is left and the categories', _phone, (
    tester,
  ) async {
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.text('RESTE À ATTRIBUER'), findsOneWidget);
    expect(find.text(formatCents(18400)), findsOneWidget);
    expect(find.text('CHARGES FIXES'), findsOneWidget);
    expect(find.text('Loyer'), findsOneWidget);
    expect(find.text('Tout dépensé'), findsWidgets);
    expect(
      find.text('Encore ${formatCents(1200)} d’ici la fin du mois'),
      findsOneWidget,
    );
  });

  for (final (size, platform) in [
    (_phone, TargetPlatform.android),
    (_desktop, TargetPlatform.linux),
  ]) {
    testApp(
      'a group without a category offers to add one, on ${platform.name}',
      size,
      platform: platform,
      (tester) async {
        expect(find.text('VACANCES'), findsOneWidget);
        final add = find.text(l10n.budgetAddCategory);
        expect(add, findsOneWidget);
        // Its categories are hidden, not missing.
        expect(find.text('CACHÉ'), findsNothing);

        await tapOn(tester, add);
        expect(find.text(l10n.commonGroup), findsWidgets);
        expect(find.widgetWithText(TextField, 'Vacances'), findsOneWidget);
      },
      prepare: (repo) async {
        await repo.createGroup('Vacances', position: -2);
        final hidden = await repo.createGroup('Caché', position: -1);
        final id = await repo.createCategory(
          'Vieux',
          groupId: hidden,
          position: 0,
        );
        final data = await repo.watch().first;
        await repo.setCategoryHidden(
          data.categories.firstWhere((c) => c.id == id),
          true,
        );
      },
    );
  }

  testApp('a filter leaves out the groups without a category', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text(l10n.budgetFilterUnder));
    expect(find.text(l10n.budgetAddCategory), findsNothing);
  }, prepare: (repo) => repo.createGroup('Vacances', position: -1));

  testApp('a row is one target, that opens the keypad under the list', _phone, (
    tester,
  ) async {
    final row = find.ancestor(
      of: find.text('Courses'),
      matching: find.byType(InkWell),
    );
    // The amount belongs to it: a second target would light up on its own.
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text(formatCents(17793))),
      findsOneWidget,
    );

    await tapOn(tester, find.text(formatCents(17793)));
    expect(find.text('Attribuer à Courses'), findsOneWidget);
    expect(find.text('Report de novembre'), findsNothing);
    // The list is still there, the navigation is not.
    expect(find.text('Courses').hitTestable(), findsOneWidget);
    expect(find.text('Comptes'), findsNothing);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Attribuer à Courses'), findsNothing);
    expect(find.text('Comptes'), findsOneWidget);
  });

  testApp('the row typed on stays in sight as lines are added', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Courses'));
    await typeKeys(tester, '+1+2+3');
    expect(find.text('Courses').hitTestable(), findsOneWidget);
    final row = tester.getRect(
      find.ancestor(of: find.text('Courses'), matching: find.byType(InkWell)),
    );
    expect(
      row.bottom,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(AssignPad)).dy + 1),
    );
  });

  testApp('another row keeps what was typed, the cross drops it', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Courses'));
    await typeKeys(tester, '40000');
    await tapOn(tester, find.text('Restaurants'));
    expect(find.text('Attribuer à Restaurants'), findsOneWidget);
    expect(
      find.text('Dépensé ${formatCents(20207)} sur ${formatCents(40000)}'),
      findsOneWidget,
    );

    await typeKeys(tester, '5');
    await tapOn(tester, find.bySemanticsLabel('Annuler'));
    expect(find.text('Dépassement de ${formatCents(10760)}'), findsOneWidget);
    await scrollToTop(tester);
    expect(find.text(formatCents(16400)), findsOneWidget);
  });

  testApp('the keypad comes up as the navigation goes down', _phone, (
    tester,
  ) async {
    await reveal(tester, find.text('Courses'));
    await settle(tester);
    final bar = tester.getTopLeft(find.text('Comptes')).dy;
    await tester.tap(find.text('Courses'));
    await tester.pump();
    await tester.pump();
    double top() => tester.getTopLeft(find.byType(AssignPad)).dy;
    var last = top();
    // From the top edge of the navigation, just over its labels.
    expect(last, inExclusiveRange(bar - 60, bar));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(top(), lessThan(last));
      last = top();
    }
    await settle(tester);
    expect(find.text('Comptes'), findsNothing);
    expect(find.text('Courses').hitTestable(), findsOneWidget);
  });

  testApp('the total of a group lines up with the amounts under it', _phone, (
    tester,
  ) async {
    final amounts = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Amount),
    );
    final tag = find.byType(AvailableTag).first;
    final row = tester.getRect(
      find.descendant(of: tag, matching: find.byType(Amount)),
    );
    // The first two are the banner's and the total of the first group.
    expect(
      tester.getRect(amounts.at(1)).right,
      moreOrLessEquals(row.right, epsilon: 0.5),
    );
    expect(tester.getRect(amounts.at(1)).bottom, lessThan(row.top));
  });

  testApp('the keypad goes down as the navigation comes back up', _phone, (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    await tapOn(tester, find.text('Courses'));
    double top() => tester.getTopLeft(find.byType(AssignPad)).dy;
    var last = top();
    final open = last;

    await tester.tap(find.bySemanticsLabel('Annuler'));
    await tester.pump();
    expect(top(), moreOrLessEquals(open, epsilon: 1));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(top(), greaterThan(last));
      last = top();
    }
    await settle(tester);
    expect(find.byType(AssignPad), findsNothing);
    expect(find.text('Comptes').hitTestable(), findsOneWidget);
  });

  testApp('a row tapped as the keypad goes down saves nothing', _phone, (
    tester,
  ) async {
    await tapOn(tester, find.text('Courses'));
    await typeKeys(tester, '40000');
    await reveal(tester, find.text('Restaurants'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Annuler'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byType(AssignPad), findsOneWidget);
    await tester.tap(find.text('Restaurants'));
    await settle(tester);

    expect(find.text('Attribuer à Restaurants'), findsOneWidget);
    expect(find.textContaining(formatCents(40000)), findsNothing);
  });

  testApp(
    'three shortcuts of the keypad hold without sliding',
    const Size(411, 918),
    (tester) async {
      await tester.scrollUntilVisible(
        find.text('Cadeaux'),
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tapOn(tester, find.text('Cadeaux'));
      final pad = find.byType(AssignPad);
      expect(
        find.descendant(of: pad, matching: find.text(l10n.budgetDetails)),
        findsOneWidget,
      );
      final goal = find.descendant(of: pad, matching: find.byType(QuickAmount));
      expect(goal, findsOneWidget);
      expect(tester.getRect(goal).right, lessThanOrEqualTo(411 - 16));
      expect(
        find.descendant(of: pad, matching: find.byType(Scrollable)),
        findsNothing,
      );
    },
  );

  testApp('every bar has the same length, whatever the amount', _phone, (
    tester,
  ) async {
    final bars = find.byType(Meter);
    expect(bars.evaluate().length, greaterThan(3));
    expect({
      for (var i = 0; i < bars.evaluate().length; i++)
        tester.getSize(bars.at(i)).width,
    }, hasLength(1));
  });

  testApp('leaving the budget puts the keypad away', _phone, (tester) async {
    await tapOn(tester, find.text('Courses'));
    await tapOn(tester, find.bySemanticsLabel(RegExp('Opérations à valider')));
    await tapOn(tester, find.text('Budget'));
    expect(find.byType(AssignPad), findsNothing);
    expect(find.text('Comptes'), findsOneWidget);
  });

  testApp(
    'a tablet turned to the table and back has no keypad left open',
    const Size(800, 1280),
    (tester) async {
      await tapOn(tester, find.text('Courses'));
      expect(find.byType(AssignPad), findsOneWidget);
      tester.view.physicalSize = const Size(1280, 800);
      await settle(tester);
      expect(find.byType(AssignPad), findsNothing);
      tester.view.physicalSize = const Size(800, 1280);
      await settle(tester);
      expect(find.byType(AssignPad), findsNothing);
    },
  );

  testApp(
    'what January assigned is not left to assign in December',
    _phone,
    (tester) async {
      expect(find.text(l10n.budgetAllAssigned.toUpperCase()), findsOneWidget);
      expect(find.text(formatCents(0)), findsWidgets);
      expect(
        find.text(l10n.budgetTakenLater(formatCents(18400))),
        findsOneWidget,
      );
      await tapOn(tester, find.bySemanticsLabel(RegExp('^Choisir un mois')));
      await tapOn(tester, find.text('Janvier 2027'));
      expect(find.text(l10n.budgetOverassigned.toUpperCase()), findsOneWidget);
    },
    prepare: (repo) async {
      final data = await repo.load();
      final rent = data.categories.firstWhere((c) => c.name == 'Loyer');
      await repo.assign(rent, const Month(2027, 1), 20000);
    },
  );

  testApp(
    'a paused goal is told as paused, not as funded',
    _phone,
    (tester) async {
      expect(find.text(l10n.budgetGoalsPaused(1)), findsOneWidget);
      expect(find.text(l10n.budgetGoalsFunded), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Fonds de secours'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(l10n.budgetHintPaused), findsOneWidget);
    },
    seed: false,
    prepare: (repo) async {
      await repo.finishSetup(const ['Projets']);
      await repo.createAccount(
        'Courant',
        kind: 'cash',
        balance: 100000,
        today: DateTime(2026, 12, 1),
      );
      final group = (await repo.load()).groups.first;
      await repo.createCategory(
        'Fonds de secours',
        groupId: group.id,
        position: 0,
      );
      final fund = (await repo.load()).categories.firstWhere(
        (c) => c.name == 'Fonds de secours',
      );
      await repo.assign(fund, const Month(2026, 12), 20000);
      await repo.setGoal(
        fund,
        kind: 'monthly',
        amount: 50000,
        snoozed: '2026-12',
      );
    },
  );

  testApp('assigning money updates the category and what is left', _phone, (
    tester,
  ) async {
    await tapOn(tester, _assignTo('Abonnements'));
    expect(find.text('Attribuer à Abonnements'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await typeKeys(tester, '+1200');
    expect(find.text('+ ${formatCents(1200)}'), findsOneWidget);
    await typeKeys(tester, '=');

    expect(find.text('Attribuer à Abonnements'), findsNothing);
    await scrollToTop(tester);
    expect(find.text(formatCents(17200)), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Abonnements'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Dépensé ${formatCents(1798)} sur ${formatCents(3200)}'),
      findsOneWidget,
    );
  });

  testApp(
    'typing an operator switches the operation',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Courses'));
      await tapOn(tester, find.text('Attribuer').last);
      expect(find.byType(AssignPad), findsNothing);
      expect(find.textContaining('tapez + − * /'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '-80');
      await settle(tester);

      expect(find.text('Reprendre ${formatCents(8000)}'), findsOneWidget);
      expect(
        find.text('${formatCents(38000)} − 80 € = ${formatCents(30000)}'),
        findsOneWidget,
      );
    },
  );

  testApp('the keypad starts from the cents, takes away and erases', _phone, (
    tester,
  ) async {
    await tapOn(tester, _assignTo('Courses'));
    await typeKeys(tester, '1250');
    expect(find.text(formatCents(1250)), findsOneWidget);
    await typeKeys(tester, '<<<<<<');
    expect(find.text(formatCents(1250)), findsNothing);
    await typeKeys(tester, '380000<-80005<=');

    expect(find.text('Attribuer à Courses'), findsNothing);
    await scrollToTop(tester);
    expect(find.text(formatCents(26400)), findsOneWidget);
  });

  testApp('filters keep only the matching categories', _phone, (tester) async {
    await tapOn(tester, find.text('Dépassées'));

    expect(find.text('Restaurants'), findsOneWidget);
    expect(find.text('Loyer'), findsNothing);
    expect(find.text('CHARGES FIXES'), findsNothing);
  });

  testApp('the filters of a phone hold on one line', _phone, (tester) async {
    final lines = {
      for (final label in [
        l10n.budgetFilterAll,
        l10n.budgetFilterUnder,
        l10n.budgetFilterOver,
        l10n.budgetFilterBalance,
      ])
        tester.getTopLeft(find.text(label)).dy,
    };
    expect(lines, hasLength(1));
  });

  testApp(
    'a category spent to the last cent is darker than one with money left',
    _phone,
    (tester) async {
      Color bar(String category) => tester
          .widget<Meter>(
            find.descendant(
              of: find
                  .ancestor(
                    of: find.text(category),
                    matching: find.byType(Column),
                  )
                  .first,
              matching: find.byType(Meter),
            ),
          )
          .color;

      final c = PeculeColors.of(Brightness.light);
      expect(bar('Électricité'), c.accent);
      final spent = HSLColor.fromColor(bar('Loyer'));
      final accent = HSLColor.fromColor(c.accent);
      expect(spent.lightness, lessThan(accent.lightness * 0.7));
      expect(spent.hue, closeTo(accent.hue, 3));
    },
  );

  testApp('folding a group hides its categories', _phone, (tester) async {
    await tapOn(tester, find.text('CHARGES FIXES'));

    expect(find.text('Loyer').hitTestable(), findsNothing);
    expect(find.text('Courses').hitTestable(), findsOneWidget);
  });

  testApp('a category opens its detail', _phone, (tester) async {
    await openCategory(tester, 'Restaurants');

    expect(find.text('DISPONIBLE'), findsOneWidget);
    expect(find.text('Dépassée'), findsOneWidget);
    expect(find.text('Report de novembre'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('La Table du Canal'), 200);
    expect(find.text('La Table du Canal'), findsOneWidget);
  });

  testApp(
    'a category lists the transactions of its budget month',
    _phone,
    (tester) async {
      expect(find.text('12 déc.\u00A0– 11 janv.'), findsOneWidget);
      await openCategory(tester, 'Courses');
      await tester.scrollUntilVisible(find.text('ACTIVITÉ DU MOIS'), 200);
      expect(find.text('Boulangerie'), findsWidgets);
      // Dated the 11th, it belongs to November.
      expect(find.text('Biocoop'), findsNothing);
    },
    prepare: (repo) =>
        repo.setSetting(SettingKey.monthStart, 'other:12', label: 'Mois'),
  );

  testApp(
    'the month list marks the budget month of today',
    _phone,
    (tester) async {
      expect(find.text('Janvier 2027'), findsOneWidget);
      await tapOn(tester, find.text('Janvier 2027'));
      expect(find.text('Janvier 2027 · mois en cours'), findsOneWidget);
      expect(find.text('Décembre 2026 · mois en cours'), findsNothing);
    },
    prepare: (repo) =>
        repo.setSetting(SettingKey.monthStart, 'payday:18', label: 'Mois'),
  );

  testApp(
    'desktop selects a category in the inspector and undoes',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      expect(
        find.text('Sélectionnez une catégorie pour voir son détail.'),
        findsOneWidget,
      );
      expect(find.text('Tous les comptes'), findsOneWidget);

      await tapOn(tester, find.text('Courses'));
      expect(find.text('Attribué ce mois-ci'), findsOneWidget);
      expect(find.text('Biocoop'), findsOneWidget);

      await tapOn(tester, _assignTo('Courses'));
      await _typeCell(tester, '+20', LogicalKeyboardKey.enter);
      expect(find.text(formatCents(16400)), findsOneWidget);

      await scrollToTop(tester);
      expect(
        find.bySemanticsLabel(RegExp('Annuler : Attribution à Courses')),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Annuler'));
      expect(find.text(formatCents(18400)), findsOneWidget);
    },
  );

  testApp(
    'an assigned amount is typed in its cell, the arrows go on to the next',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, _assignTo('Courses'));
      expect(find.byType(Dialog), findsNothing);
      final field = tester.widget<TextField>(_cell).controller!;
      expect(field.text, '380,00');
      expect(
        field.selection,
        const TextSelection(baseOffset: 0, extentOffset: 6),
      );
      expect(find.text('Attribué ce mois-ci'), findsOneWidget);

      await _typeCell(tester, '400', LogicalKeyboardKey.arrowDown);
      expect(find.text(formatCents(16400)), findsOneWidget);
      // Restaurants, under Courses.
      expect(tester.widget<TextField>(_cell).controller!.text, '120,00');
      expect(tester.widget<TextField>(_cell).focusNode!.hasFocus, isTrue);

      await _typeCell(tester, '120*2-100', LogicalKeyboardKey.arrowUp);
      expect(find.text(formatCents(14400)), findsOneWidget);
      expect(tester.widget<TextField>(_cell).controller!.text, '400,00');

      await _typeCell(tester, '1', LogicalKeyboardKey.escape);
      expect(_cell, findsNothing);
      expect(find.text(formatCents(14400)), findsOneWidget);
    },
  );

  testApp(
    'a cell keeps what is typed when left, and stays on what it cannot read',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, _assignTo('Courses'));
      await _typeCell(tester, '380+', LogicalKeyboardKey.enter);
      expect(_cell, findsOneWidget);
      expect(find.text(formatCents(18400)), findsOneWidget);

      await tester.enterText(_cell, '390');
      await tapOn(tester, find.text('Loyer'));
      expect(_cell, findsNothing);
      expect(find.text(formatCents(17400)), findsOneWidget);
    },
  );

  testApp(
    'the amounts of a category line up with the total of its group',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      double right(int cents) =>
          tester.getRect(find.text(formatCents(cents))).right;
      // Assigned, activity and available: Quotidien, then Courses.
      expect(right(38000), moreOrLessEquals(right(65500), epsilon: 0.5));
      expect(right(-20207), moreOrLessEquals(right(-52247), epsilon: 0.5));
      expect(right(17793), moreOrLessEquals(right(24053), epsilon: 0.5));
      // A coloured tag lines up on its figures too, not on its edge.
      expect(right(-10760), moreOrLessEquals(right(24053), epsilon: 0.5));
    },
  );

  testApp(
    'the links of the side panel end where its amounts do',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      double right(String text) => tester.getRect(find.text(text).last).right;
      final edge = right(formatCents(295000, plus: true));
      expect(right('Tout voir'), moreOrLessEquals(edge, epsilon: 0.5));

      await tapOn(tester, find.text('Courses'));
      expect(right('Tout voir'), moreOrLessEquals(edge, epsilon: 0.5));
      expect(right(formatCents(-5412)), moreOrLessEquals(edge, epsilon: 0.5));
    },
  );

  testApp(
    'a mouse lights up the assigned cell, not the row',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      final row = find.ancestor(
        of: find.text('Courses'),
        matching: find.byType(InkWell),
      );
      expect(tester.widget<InkWell>(row).hoverColor, Colors.transparent);

      expect(find.text('+ −\n× ÷'), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(_assignTo('Courses')));
      await settle(tester);
      expect(find.text('+ −\n× ÷'), findsOneWidget);
      await mouse.moveTo(tester.getCenter(find.text('Courses')));
      await settle(tester);
      expect(find.text('+ −\n× ÷'), findsNothing);
    },
  );

  testApp(
    'a funded category has a full bar, and its amount stands out',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      final c = tester.element(find.text('Santé')).colors;
      (int, Color, Color?) look(String category) {
        final row = find
            .ancestor(of: find.text(category), matching: find.byType(Tappable))
            .first;
        final meter = tester.widget<Meter>(
          find.descendant(of: row, matching: find.byType(Meter)),
        );
        final tag = tester.widget<Container>(
          find.descendant(
            of: find.descendant(of: row, matching: find.byType(AvailableTag)),
            matching: find.byType(Container),
          ),
        );
        return (
          meter.percent,
          meter.color,
          (tag.decoration! as BoxDecoration).color,
        );
      }

      // Nothing spent yet, some of it, and all of it.
      expect(look('Santé'), (100, c.accent, c.okBackground));
      expect(look('Courses'), (100, c.accent, c.okBackground));
      expect(look('Loyer'), (100, meterColor(c, CategoryStatus.spent), null));
      expect(look('Maison'), (100, c.bad, c.badBackground));
    },
  );

  testApp(
    'an overspent category without a goal has an empty goal meter',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Restaurants'));
      final inspector = find.ancestor(
        of: find.text('OBJECTIF'),
        matching: find.byType(Column),
      );
      final meter = tester.widget<Meter>(
        find.descendant(of: inspector.first, matching: find.byType(Meter)),
      );
      expect(meter.percent, 0);
      expect(find.text(l10n.budgetNoGoalHint), findsOneWidget);
    },
  );

  testApp(
    'an amount keeps narrow spaces in its monospace font',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      final amount = formatCents(624986);
      final text = tester.renderObject<RenderParagraph>(find.text(amount));
      double width(int at) => text
          .getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + 1),
          )
          .fold(0, (sum, box) => sum + box.right - box.left);
      // `6 249,86 €`: a narrow space after the 6, a space before the €.
      expect(width(1) / width(0), lessThan(0.3));
      expect(width(amount.length - 2) / width(0), lessThan(0.5));
    },
  );

  /// Whether [amount], in the budget table, is drawn whole and clear of
  /// the padding of its cell, which only its tag goes into.
  void expectWhole(WidgetTester tester, String amount) {
    final found = find.text(amount);
    final text = tester.renderObject<RenderParagraph>(found);
    expect(
      text.size.width,
      greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity) - 0.5),
      reason: amount,
    );
    final tag = tester.getRect(
      find.ancestor(of: found, matching: find.byType(AvailableTag)),
    );
    final row = tester.getRect(
      find.ancestor(of: found, matching: find.byType(Tappable)).first,
    );
    // A tag that shrinks has less padding, and its figures end a hair further.
    expect(
      tester.getRect(found).right,
      lessThanOrEqualTo(row.right - 12 + 1),
      reason: amount,
    );
    expect(tag.right, lessThanOrEqualTo(row.right - 4 + 0.5), reason: amount);
  }

  testApp(
    'a tablet shows an overspent amount whole in its cell',
    const Size(1024, 768),
    platform: TargetPlatform.iOS,
    (tester) async => expectWhole(tester, formatCents(-10760)),
  );

  testApp(
    'a tablet shrinks an amount too long for its cell',
    const Size(1024, 768),
    platform: TargetPlatform.iOS,
    prepare: (repo) async {
      final data = await repo.load();
      await repo.saveTransaction(
        TransactionInput(
          accountId: data.accounts
              .firstWhere((a) => a.name == 'Compte courant')
              .id,
          date: '2026-12-18',
          amount: -1000000,
          payee: 'Traiteur',
          categoryId: data.categories
              .firstWhere((c) => c.name == 'Restaurants')
              .id,
        ),
      );
      await repo.assign(
        data.categories.firstWhere((c) => c.name == 'Loyer'),
        const Month(2026, 12),
        9999900,
      );
    },
    (tester) async {
      expectWhole(tester, formatCents(-1010760));
      final assigned = tester.renderObject<RenderParagraph>(
        find.text(formatCents(9999900)),
      );
      expect(
        assigned.size.width,
        greaterThanOrEqualTo(
          assigned.getMaxIntrinsicWidth(double.infinity) - 0.5,
        ),
      );
    },
  );

  testApp(
    'a window too narrow for the table falls back to the list',
    const Size(748, 700),
    (tester) async {
      expect(find.text('CATÉGORIE'), findsNothing);
      expect(find.text('Loyer'), findsOneWidget);
      expect(find.text('Planifiées'), findsOneWidget);
    },
  );

  testApp('hiding amounts takes them out of reach of screen readers', _phone, (
    tester,
  ) async {
    expect(find.bySemanticsLabel(RegExp('184,00')), findsWidgets);
    await tapOn(tester, find.bySemanticsLabel(RegExp('Masquer les montants')));

    expect(find.bySemanticsLabel(RegExp('184,00')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('Afficher les montants')),
      findsOneWidget,
    );
  });

  testApp('an overspent category is covered in one tap', _phone, (
    tester,
  ) async {
    await openCategory(tester, 'Restaurants');
    await tapOn(tester, find.text('Couvrir'));
    expect(find.text('Couvrir un dépassement'), findsOneWidget);
    expect(find.textContaining('Couvre tout, il restera'), findsWidgets);

    await tapOn(tester, find.text('Reste à attribuer'));
    expect(find.text('Couvrir un dépassement'), findsNothing);
    expect(find.text('Dépassée'), findsNothing);
    await scrollToTop(tester);
    expect(find.text('Tout dépensé'), findsOneWidget);
    expect(find.text('Couvrir'), findsNothing);
  });

  testApp('money moves from one category to another', _phone, (tester) async {
    await openCategory(tester, 'Courses');
    await tapOn(tester, find.text('Déplacer'));
    expect(find.text('Déplacer de l’argent'), findsOneWidget);
    expect(find.text('Choisir la destination'), findsOneWidget);

    await tapOn(tester, find.text('Choisir…'));
    expect(find.text('Déplacer vers'), findsOneWidget);
    await tapOn(tester, find.text('Abonnements').last);
    await tapOn(tester, find.text('Compléter l’objectif'));
    await tapOn(tester, find.text('Déplacer ${formatCents(1200)}'));

    expect(find.text('Déplacer de l’argent'), findsNothing);
    await tapOn(tester, find.bySemanticsLabel('Retour au budget'));
    await scrollToTop(tester);
    expect(find.text(formatCents(18400)), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Abonnements'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Dépensé ${formatCents(1798)} sur ${formatCents(3200)}'),
      findsOneWidget,
    );
  });

  testApp('a goal is added to a category, then removed', _phone, (
    tester,
  ) async {
    await tester.scrollUntilVisible(
      find.text('Passe-temps'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await openCategory(tester, 'Passe-temps');
    expect(find.text('Sans objectif'), findsWidgets);
    await tapOn(tester, find.text('Ajouter un objectif'));
    expect(find.text('Objectif · Passe-temps'), findsOneWidget);
    expect(
      find.text('Saisissez un montant pour définir l’objectif'),
      findsOneWidget,
    );

    await tester.enterText(find.widgetWithText(TextField, '0,00'), '75');
    await settle(tester);
    expect(
      find.text(
        'Attribuez ${formatCents(1500)} ce mois-ci pour tenir le rythme.',
      ),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Autre jour'));
    await tapOn(tester, find.text('23'));
    expect(find.text('le 23'), findsOneWidget);
    await tapOn(tester, find.text('Enregistrer'));

    await scrollToTop(tester);
    expect(find.text('À compléter'), findsOneWidget);
    // Under the amount available, and again under the goal.
    expect(
      find.text('Encore ${formatCents(1500)} d’ici le 23'),
      findsNWidgets(2),
    );
    await tester.scrollUntilVisible(find.text('OBJECTIF'), 100);
    expect(find.text('${formatCents(7500)} chaque mois'), findsOneWidget);

    await tapOn(tester, find.text('Compléter ce mois : ${formatCents(1500)}'));
    expect(find.text('À compléter'), findsNothing);
    expect(find.textContaining('Compléter ce mois'), findsNothing);

    await tapOn(tester, find.text('Modifier'));
    await tapOn(tester, find.text('Supprimer l’objectif'));
    expect(find.text('Sans objectif'), findsWidgets);
    expect(find.text('À compléter'), findsNothing);
  });

  testApp(
    'a dated goal spreads what is missing over the months left',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      await tapOn(tester, find.text('Restaurants'));
      await tapOn(tester, find.text('Ajouter un objectif'));
      await tapOn(tester, find.text('Montant à une date'));
      await tester.enterText(find.widgetWithText(TextField, '0,00'), '1200');
      await settle(tester);
      expect(find.text('juin 2027'), findsOneWidget);

      await tapOn(tester, find.bySemanticsLabel('Échéance plus tôt'));
      expect(find.text('${formatCents(120000)} pour mai 2027'), findsOneWidget);
      expect(
        find.text(
          'Attribuez ${formatCents(8000)} ce mois-ci pour tenir le rythme.',
        ),
        findsOneWidget,
      );
      await tapOn(tester, find.text('Enregistrer'));
      expect(find.text('${formatCents(120000)} pour mai 2027'), findsOneWidget);

      await tapOn(
        tester,
        find.text('Atteindre l’objectif : ${formatCents(130760)}'),
      );
      expect(find.text('En bonne voie'), findsWidgets);
      expect(find.textContaining('Atteindre l’objectif'), findsNothing);

      await tapOn(tester, find.bySemanticsLabel('Supprimer l’objectif'));
      expect(find.text('Supprimer cet objectif ?'), findsOneWidget);
      await tapOn(tester, find.text('Supprimer'));
      expect(find.text('Sans objectif'), findsWidgets);
      expect(find.bySemanticsLabel('Supprimer l’objectif'), findsNothing);
    },
  );

  testApp(
    'the banner claims funded goals only when there are goals',
    _phone,
    (tester) async {
      expect(find.text(l10n.budgetToShareOut), findsOneWidget);
      expect(find.textContaining('objectifs'), findsNothing);
    },
    prepare: (repo) async {
      for (final category in (await repo.watch().first).categories) {
        await repo.setGoal(category);
      }
    },
  );

  testApp(
    'the banner says goals are funded once they are',
    _phone,
    (tester) async {
      expect(
        find.text('Tous les objectifs du mois sont financés'),
        findsOneWidget,
      );
    },
    prepare: (repo) async {
      for (final category in (await repo.watch().first).categories) {
        await repo.setGoal(category);
      }
      final rent = (await repo.watch().first).categories.singleWhere(
        (c) => c.name == 'Loyer',
      );
      await repo.setGoal(rent, kind: 'monthly', amount: 100);
    },
  );

  testApp(
    'a narrow phone with a larger text keeps the amount left whole',
    const Size(320, 640),
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      final amount = tester.renderObject<RenderParagraph>(
        find.text(formatCents(18400)),
      );
      expect(
        amount.size.width,
        greaterThanOrEqualTo(amount.getMaxIntrinsicWidth(double.infinity)),
        reason: 'the amount is laid out whole, not cut',
      );
      expect(
        tester.getRect(find.text(formatCents(18400))).right,
        lessThan(tester.getRect(find.text(l10n.budgetAssign).first).left),
        reason: 'the amount stops short of the button',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testApp(
    'the way to the categories fits a narrow phone with a larger text',
    const Size(320, 640),
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text(l10n.settingsManageCategories),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
