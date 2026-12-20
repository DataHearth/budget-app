import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/ui/labels.dart';
import 'package:pecule/ui/stats/charts.dart';
import 'package:pecule/ui/stats/stats_cards.dart';
import 'package:pecule/ui/stats/stats_export.dart';
import 'package:pecule/ui/stats/stats_screen.dart';

import 'harness.dart';
import 'stats_history.dart';

const _phone = Size(390, 844);
const _tablet = Size(820, 1180);
const _desktop = Size(1280, 800);
const _december = Month(2026, 12);

Future<void> _openStats(WidgetTester tester, {bool desktop = false}) =>
    tapOn(tester, find.text(desktop ? 'Statistiques' : 'Stats').first);

Future<void> _advanced(WidgetTester tester) =>
    tapOn(tester, find.text(Stats.advanced));

Finder _label(String label) => find.bySemanticsLabel(label);

Finder _inCard(String text) =>
    find.descendant(of: find.byType(StatCardView), matching: find.text(text));

/// Scrolls the cards from top to bottom, so that every one is laid out.
Future<void> _scrollThrough(WidgetTester tester) async {
  final body = find.byWidgetPredicate(
    (w) => w is ListView && w.key is PageStorageKey<String>,
  );
  final position = tester
      .state<ScrollableState>(
        find.descendant(of: body, matching: find.byType(Scrollable)).first,
      )
      .position;
  position.jumpTo(0);
  await settle(tester);
  while (position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      (position.pixels + position.viewportDimension / 2).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    await settle(tester);
  }
}

Future<TestGesture> _mouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

late BudgetRepository statsRepo;

void main() {
  testApp('the simple view sums up the month from the journal', _phone, (
    tester,
  ) async {
    await _openStats(tester);

    expect(find.text(Stats.title), findsOneWidget);
    expect(
      find.text(Stats.nowSay(formatEuros(158722), formatEuros(295000))),
      findsOneWidget,
    );
    expect(find.text(Stats.where), findsOneWidget);
    for (final title in [
      Stats.pace,
      Stats.held,
      Stats.habits,
      Stats.fixedCharges,
      Stats.buffer,
      Stats.worth,
      Stats.goals,
    ]) {
      await tester.scrollUntilVisible(find.text(title), 300);
      expect(find.text(title), findsOneWidget);
    }
    // Advanced figures stay out of the simple view.
    expect(find.text(Stats.exportView), findsNothing);
    expect(_label(Stats.exportView), findsNothing);
  }, prepare: addHistory);

  testApp(
    'what categories hold is read in the budget month of today',
    _phone,
    (tester) async {
      final data = (await tester.runAsync(statsRepo.load))!;
      String held(Month month) {
        final budget = computeBudget(data, month);
        return Stats.heldSay(budget.overspent.length, budget.categories.length);
      }

      // From the 18th, today is in January, where nothing is overspent yet.
      expect(held(const Month(2027, 1)), isNot(held(_december)));
      await _openStats(tester);
      await tester.scrollUntilVisible(find.text(Stats.held), 300);
      expect(_inCard(held(const Month(2027, 1))), findsOneWidget);
      expect(_inCard(held(_december)), findsNothing);
    },
    prepare: (repo) async {
      statsRepo = repo;
      await repo.setSetting(SettingKey.monthStart, 'payday:18', label: 'Mois');
    },
  );

  testApp('a slice of the ring is picked from its line', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    expect(find.text(Stats.total), findsOneWidget);
    expect(find.text(formatEuros(22760)), findsOneWidget);

    await tapOn(tester, find.text('Restaurants'));
    expect(find.text(Stats.total), findsNothing);
    expect(find.text('Restaurants'), findsNWidgets(2));
    expect(find.text(formatEuros(22760)), findsNWidgets(2));

    await tapOn(tester, find.text('Restaurants').last);
    expect(find.text(Stats.total), findsOneWidget);

    await tapOn(tester, find.text(Stats.groups).first);
    expect(find.text('Charges fixes'), findsWidgets);
    expect(find.text('Restaurants'), findsNothing);
  }, prepare: addHistory);

  testApp('« Voir le détail » opens the matching section', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await tapOn(tester, find.text(Stats.more).at(1));
    expect(find.text(Stats.breakdown), findsOneWidget);
    expect(find.text(Stats.advanced), findsOneWidget);

    await tapOn(tester, find.text(Stats.simple));
    await tester.scrollUntilVisible(find.text(Stats.worth), 300);
    await tapOn(
      tester,
      find.descendant(
        of: find.ancestor(
          of: find.text(Stats.worth),
          matching: find.byType(StatCardView),
        ),
        matching: find.text(Stats.more),
      ),
    );
    expect(find.text(Stats.worthTitle), findsOneWidget);
  }, prepare: addHistory);

  testApp('the view is kept when coming back to the screen', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await _advanced(tester);
    // The picked section is brought to the middle of the row.
    await tapOn(tester, find.text('Patrimoine'));
    expect(tester.getCenter(find.text('Patrimoine')).dx, closeTo(195, 25));
    await tapOn(tester, find.text('Habitudes'));
    expect(find.text(Stats.heat), findsOneWidget);

    await tapOn(tester, find.text('Budget'));
    expect(find.text(Stats.heat), findsNothing);
    await _openStats(tester);
    expect(find.text(Stats.heat), findsOneWidget);
  }, prepare: addHistory);

  testApp(
    'on a desktop the sections are listed beside the cards',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      expect(find.text(Stats.export), findsNothing);
      await _advanced(tester);

      expect(find.text(Stats.export), findsOneWidget);
      for (final (_, label, desc) in Stats.tabs) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(desc), findsOneWidget);
      }
      await tapOn(tester, find.text('Revenus et épargne'));
      expect(find.text(Stats.incomeTitle), findsOneWidget);
      expect(find.text(Stats.savingRate.toUpperCase()), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp(
    'a desktop filter opens a menu that a click outside closes',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      expect(find.text('Loyer'), findsOneWidget);

      await tapOn(tester, find.text(Stats.allCategoriesShort));
      expect(find.text(Stats.allCategories), findsOneWidget);
      await tester.tapAt(const Offset(1200, 700));
      await settle(tester);
      expect(find.text(Stats.allCategories), findsNothing);

      await tapOn(tester, find.text(Stats.allCategoriesShort));
      await tapOn(tester, find.text('Quotidien').last);
      expect(find.text(Stats.allCategories), findsNothing);
      expect(
        _label(Stats.filterLabel(Stats.categories, 'Quotidien')),
        findsOneWidget,
      );
      expect(find.text('Loyer'), findsNothing);
      expect(find.text('Restaurants'), findsWidgets);

      await tapOn(tester, find.text('Décembre 2026'));
      await tapOn(tester, find.text(Stats.year).last);
      expect(find.text(Stats.year), findsNWidgets(2));
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a phone filter opens a sheet', _phone, (tester) async {
    await _openStats(tester);
    await _advanced(tester);
    await tapOn(tester, find.text(Stats.allAccountsShort));
    expect(find.text(Stats.allAccounts), findsOneWidget);
    await tapOn(tester, find.text('Visa Premier').last);

    expect(find.text(Stats.allAccounts), findsNothing);
    expect(
      _label(Stats.filterLabel(Stats.accounts, 'Visa Premier')),
      findsOneWidget,
    );
    // Only what was paid by card is left.
    expect(find.text('Loyer'), findsNothing);
    expect(find.text('Restaurants'), findsWidgets);
  }, prepare: addHistory);

  testApp('a card switches between its chart and its table', _tablet, (
    tester,
  ) async {
    await _openStats(tester);
    await _advanced(tester);
    expect(find.text(Stats.amount), findsNothing);

    await tapOn(tester, find.text(Stats.showTable).first);
    expect(find.text(Stats.amount.toUpperCase()), findsOneWidget);
    // Rounded to the euro, as every table off a desktop.
    expect(find.text(formatEuros(72000)), findsOneWidget);

    await tapOn(tester, find.text(Stats.showChart));
    expect(find.text(Stats.amount.toUpperCase()), findsNothing);
  }, prepare: addHistory);

  testApp(
    'the hypotheses of a projection can be changed',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      await tapOn(tester, find.text('Projections'));

      expect(find.text(formatCents(3607)), findsNWidgets(2));
      await tapOn(
        tester,
        _label(Stats.increase(Stats.dailySpendingLower)).first,
      );
      expect(find.text(formatCents(3607)), findsNothing);
      expect(find.text(formatCents(4107)), findsNWidgets(2));

      expect(find.text(Stats.alertAt(formatEuros(50000))), findsOneWidget);
      await tapOn(tester, _label(Stats.decrease(Stats.alertLower)));
      expect(find.text(Stats.alertAt(formatEuros(40000))), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp(
    'the habits start their weeks on the day the budget says',
    _phone,
    (tester) async {
      await _openStats(tester);
      await _advanced(tester);
      await tapOn(tester, find.text('Habitudes'));
      double x(Finder f) => tester.getTopLeft(f).dx;
      expect(x(find.text('D').first), lessThan(x(find.text('L').first)));
      // 1 December 2026 is a Tuesday: third column once weeks start on Sunday.
      final first = find.bySemanticsLabel(RegExp('^Mardi 1er'));
      final third = find.bySemanticsLabel(RegExp('^Mardi 8'));
      expect(x(first), closeTo(x(third), 1));
      final sunday = x(find.bySemanticsLabel(RegExp('^Dimanche 6')));
      final monday = x(find.bySemanticsLabel(RegExp('^Lundi 7')));
      expect(sunday, lessThan(monday));
      expect(x(first) - sunday, closeTo(2 * (monday - sunday), 1));
      await tester.scrollUntilVisible(
        find.text(Stats.byWeekday),
        300,
        scrollable: find
            .descendant(
              of: find.byWidgetPredicate(
                (w) => w is ListView && w.key is PageStorageKey<String>,
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        x(find.bySemanticsLabel(RegExp('^Dimanche : '))),
        lessThan(x(find.bySemanticsLabel(RegExp('^Lundi : ')))),
      );

      final card = find.ancestor(
        of: find.text(Stats.byWeekday),
        matching: find.byType(StatCardView),
      );
      await tapOn(
        tester,
        find.descendant(of: card, matching: find.text(Stats.showTable)),
      );
      double y(String day) => tester
          .getTopLeft(find.descendant(of: card, matching: find.text(day)))
          .dy;
      expect(y('Dimanche'), lessThan(y('Lundi')));
    },
    prepare: (repo) async {
      await addHistory(repo);
      await repo.setSetting(SettingKey.weekStart, 'sunday', label: 'Semaine');
    },
  );

  testApp('a day of the month is read from the calendar', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await _advanced(tester);
    await tapOn(tester, find.text('Habitudes'));
    final fifth = DateTime(2026, 12, 5);
    expect(
      find.text(Stats.heatRead(DateTime(2026, 12, 20), formatCents(0), 0)),
      findsOneWidget,
    );

    await tapOn(tester, _label(Stats.heatAria(fifth, formatCents(77800))));
    expect(
      find.text(Stats.heatRead(fifth, formatCents(77800), 2)),
      findsOneWidget,
    );
  }, prepare: addHistory);

  final saved = <(String, String)>[];
  testApp(
    'the advanced view is exported as a CSV file',
    _phone,
    (tester) async {
      saved.clear();
      await _openStats(tester);
      await _advanced(tester);
      await tapOn(tester, _label(Stats.exportView));

      final name = Stats.file('depenses', _december);
      expect(saved.single.$1, name);
      expect(find.text(Stats.fileSaved(name)), findsOneWidget);
      final csv = saved.single.$2;
      expect(csv, startsWith('\uFEFF${Stats.breakdown}\r\n'));
      expect(csv, contains('\r\nLoyer;720,00;45,4\u00A0%\r\n'));
      expect(csv, contains('\r\n${Stats.changed}\r\n'));

      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(find.text(Stats.fileSaved(name)), findsNothing);
    },
    prepare: addHistory,
    overrides: [
      fileSaverProvider.overrideWithValue((name, content) async {
        saved.add((name, content));
        return name;
      }),
    ],
  );

  testApp(
    'a cancelled export says nothing',
    _phone,
    (tester) async {
      await _openStats(tester);
      await _advanced(tester);
      await tapOn(tester, _label(Stats.exportView));
      expect(find.textContaining('enregistré'), findsNothing);
      expect(find.text(Stats.exportFailed), findsNothing);
    },
    overrides: [
      fileSaverProvider.overrideWithValue((name, content) async => null),
    ],
  );

  testApp(
    'a failed export says so',
    _phone,
    (tester) async {
      await _openStats(tester);
      await _advanced(tester);
      await tapOn(tester, _label(Stats.exportView));
      expect(find.text(Stats.exportFailed), findsOneWidget);
    },
    overrides: [
      fileSaverProvider.overrideWithValue(
        (name, content) async => throw const FileSystemException('denied'),
      ),
    ],
  );

  testApp(
    'an empty budget says what is missing instead of drawing',
    _phone,
    (tester) async {
      await _openStats(tester);
      expect(find.text(Stats.noSpending), findsOneWidget);
      for (final text in [Stats.noFixed, Stats.noBuffer, Stats.noGoals]) {
        await tester.scrollUntilVisible(find.text(text), 300);
        expect(find.text(text), findsOneWidget);
      }

      await scrollToTop(tester);
      await _advanced(tester);
      expect(find.text(Stats.noMatch), findsOneWidget);
      expect(find.text(Stats.noHistory), findsOneWidget);
      await tapOn(tester, find.text('Revenus'));
      expect(find.text(Stats.noIncome), findsOneWidget);
      expect(find.byType(ColumnChart), findsNothing);
      await tapOn(tester, find.text('Patrimoine'));
      expect(find.text(Stats.noWorth), findsNWidgets(2));
      expect(find.byType(ColumnChart), findsNothing);
      await tapOn(tester, find.text('Projections'));
      expect(find.text(Stats.noSpending), findsOneWidget);
      expect(find.text(Stats.noCash), findsOneWidget);
      await _scrollThrough(tester);
      expect(find.text(Stats.noWorth), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      await scrollToTop(tester);
      await tapOn(tester, find.text('Habitudes'));
      expect(find.text(Stats.noPayees), findsOneWidget);
    },
    seed: false,
    prepare: (repo) => repo.finishSetup(['Courant']),
  );

  testApp('every view fits a 320 px wide phone', const Size(320, 640), (
    tester,
  ) async {
    await _openStats(tester);
    await _scrollThrough(tester);
    await scrollToTop(tester);
    await _advanced(tester);
    for (final (chip, _, _) in Stats.tabs) {
      await tapOn(tester, find.text(chip).first);
      await _scrollThrough(tester);
      while (find.text(Stats.showTable).evaluate().isNotEmpty) {
        await tapOn(tester, find.text(Stats.showTable).first);
      }
      await _scrollThrough(tester);
      // Names may end in an ellipsis; a figure or a heading is never cut.
      final cells = tester.renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(TableView),
          matching: find.byType(RichText),
        ),
      );
      for (final cell in cells) {
        if (cell.overflow == TextOverflow.ellipsis) continue;
        expect(
          cell.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(cell.size.width + 0.5),
          reason: cell.text.toPlainText(),
        );
      }
      await scrollToTop(tester);
    }
  }, prepare: addHistory);

  testApp(
    'a line chart follows the pointer and the arrow keys',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      await tapOn(tester, find.text('Projections'));
      expect(find.text(Stats.estimateAt(31)), findsOneWidget);

      // The plot starts after a 50 px gutter of amounts.
      final chart = tester.getRect(find.byType(LineChart).first);
      final start = Offset(chart.left + 51, chart.top + 60);
      final mouse = await _mouse(tester);
      await mouse.moveTo(start);
      await settle(tester);
      expect(find.text(Stats.atDay(1)), findsOneWidget);
      expect(find.text(Stats.estimateAt(31)), findsNothing);

      await tester.tapAt(start);
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(find.text(Stats.atDay(3)), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(find.text(Stats.atDay(2)), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a finger dragged along a chart reads it', _phone, (tester) async {
    await _openStats(tester);
    await tester.ensureVisible(find.byType(LineChart).first);
    await settle(tester);
    expect(find.byType(TipBox), findsNothing);

    final chart = tester.getRect(find.byType(LineChart).first);
    await tester.dragFrom(
      Offset(chart.left + 2, chart.top + 60),
      Offset(chart.width / 2 - 2, 0),
    );
    await settle(tester);
    // Halfway through a 31-day month.
    expect(find.text(Stats.atDay(16)), findsOneWidget);
  }, prepare: addHistory);

  testApp(
    'a column and a day of the calendar are read under the mouse',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      await tapOn(tester, find.text('Habitudes'));
      final mouse = await _mouse(tester);

      final fifth = DateTime(2026, 12, 5);
      await mouse.moveTo(
        tester.getCenter(_label(Stats.heatAria(fifth, formatCents(77800)))),
      );
      await settle(tester);
      expect(
        find.text(Stats.heatRead(fifth, formatCents(77800), 2)),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byType(ColumnChart));
      await settle(tester);
      expect(find.text(Stats.weekday(1)), findsOneWidget);
      final columns = tester.getRect(find.byType(ColumnChart));
      await mouse.moveTo(
        Offset(columns.left + columns.width / 14, columns.bottom - 50),
      );
      await settle(tester);
      expect(find.text(Stats.weekday(0)), findsOneWidget);
      expect(find.text(Stats.weekday(1)), findsNothing);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a tooltip over columns stays under the legend', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await _advanced(tester);
    await tapOn(tester, find.text('Revenus'));
    await tester.ensureVisible(find.byType(ColumnChart));
    await settle(tester);

    final legend = tester.getRect(_inCard(Stats.expenses));
    expect(
      tester.getRect(find.byType(TipBox)).top,
      greaterThanOrEqualTo(legend.bottom),
    );
    // The grid steps by a round thousand, up to the largest it holds.
    expect(_inCard(formatEuros(100000)), findsOneWidget);
    expect(_inCard(formatEuros(200000)), findsOneWidget);
    expect(_inCard(formatEuros(50000)), findsNothing);
  }, prepare: addHistory);

  testApp(
    'a label under the tooltip of its point is left to the tooltip',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      await tapOn(tester, find.text('Projections'));
      final cash = find.byType(LineChart).at(1);
      await tester.ensureVisible(cash);
      await settle(tester);
      expect(find.text(Stats.lowPoint), findsNothing);
      expect(find.textContaining(Stats.lowPointLower), findsOneWidget);

      final chart = tester.getRect(cash);
      final mouse = await _mouse(tester);
      await mouse.moveTo(Offset(chart.left + 51, chart.top + 100));
      await settle(tester);
      expect(find.text(Stats.lowPoint), findsOneWidget);
      expect(find.textContaining(Stats.lowPointLower), findsNothing);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a month without a month before it compares with nothing', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    expect(
      find.text(Stats.noComparison(const Month(2026, 11))),
      findsNWidgets(2),
    );
    await tester.ensureVisible(find.text(Stats.pace));
    await settle(tester);
    expect(find.text(Stats.thisMonth), findsWidgets);
    expect(find.text('Novembre'), findsNothing);
  });

  testApp(
    'the section chips scroll under a mouse drag',
    _phone,
    (tester) async {
      await _openStats(tester);
      await _advanced(tester);
      final before = tester.getTopLeft(find.text('Habitudes')).dx;

      await tester.dragFrom(
        tester.getCenter(find.text('Revenus')),
        const Offset(-150, 0),
        kind: PointerDeviceKind.mouse,
      );
      await settle(tester);
      expect(
        tester.getTopLeft(find.text('Habitudes')).dx,
        lessThan(before - 100),
      );
      // A drag picks nothing.
      expect(find.text(Stats.breakdown), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp(
    'a filter on a group that is then deleted no longer narrows anything',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      await _advanced(tester);
      await tapOn(tester, find.text(Stats.allCategoriesShort));
      expect(_label(Stats.closeFilter), findsOneWidget);
      await tapOn(tester, find.text('Loisirs').last);
      expect(find.text('Loyer'), findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(StatsScreen)),
      );
      await tester.runAsync(() async {
        final repo = await container.read(repositoryProvider.future);
        final data = await repo.watch().first;
        final group = data.groups.firstWhere((g) => g.name == 'Loisirs');
        await repo.deleteGroup(group, [
          for (final c in data.categories)
            if (c.groupId == group.id) c,
        ]);
      });
      await settle(tester);
      expect(find.text(Stats.allCategoriesShort), findsOneWidget);
      expect(find.text('Loyer'), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );
}
