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
import 'package:pecule/l10n/l10n.dart';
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
    tapOn(tester, find.text(l10n.statsAdvanced));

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

    expect(find.text(l10n.commonStatistics), findsOneWidget);
    expect(
      find.text(l10n.statsNowSay(formatEuros(158722), formatEuros(295000))),
      findsOneWidget,
    );
    expect(find.text(l10n.statsWhere), findsOneWidget);
    for (final title in [
      l10n.statsPace,
      l10n.statsHeld,
      l10n.statsHabits,
      l10n.statsFixedCharges,
      l10n.statsBuffer,
      l10n.statsWorth,
      l10n.commonGoals,
    ]) {
      await tester.scrollUntilVisible(find.text(title), 300);
      expect(find.text(title), findsOneWidget);
    }
    // Advanced figures stay out of the simple view.
    expect(find.text(l10n.statsExportView), findsNothing);
    expect(_label(l10n.statsExportView), findsNothing);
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
      await tester.scrollUntilVisible(find.text(l10n.statsHeld), 300);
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
    expect(find.text(l10n.statsTotal), findsOneWidget);
    expect(find.text(formatEuros(22760)), findsOneWidget);

    await tapOn(tester, find.text('Restaurants'));
    expect(find.text(l10n.statsTotal), findsNothing);
    expect(find.text('Restaurants'), findsNWidgets(2));
    expect(find.text(formatEuros(22760)), findsNWidgets(2));

    await tapOn(tester, find.text('Restaurants').last);
    expect(find.text(l10n.statsTotal), findsOneWidget);

    await tapOn(tester, find.text(l10n.statsGroups).first);
    expect(find.text('Charges fixes'), findsWidgets);
    expect(find.text('Restaurants'), findsNothing);
  }, prepare: addHistory);

  testApp('« Voir le détail » opens the matching section', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await tapOn(tester, find.text(l10n.statsMore).at(1));
    expect(find.text(l10n.statsBreakdown), findsOneWidget);
    expect(find.text(l10n.statsAdvanced), findsOneWidget);

    await tapOn(tester, find.text(l10n.statsSimple));
    await tester.scrollUntilVisible(find.text(l10n.statsWorth), 300);
    await tapOn(
      tester,
      find.descendant(
        of: find.ancestor(
          of: find.text(l10n.statsWorth),
          matching: find.byType(StatCardView),
        ),
        matching: find.text(l10n.statsMore),
      ),
    );
    expect(find.text(l10n.statsWorthTitle), findsOneWidget);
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
    expect(find.text(l10n.statsHeat), findsOneWidget);

    await tapOn(tester, find.text('Budget'));
    expect(find.text(l10n.statsHeat), findsNothing);
    await _openStats(tester);
    expect(find.text(l10n.statsHeat), findsOneWidget);
  }, prepare: addHistory);

  testApp(
    'on a desktop the sections are listed beside the cards',
    _desktop,
    (tester) async {
      await _openStats(tester, desktop: true);
      expect(find.text(l10n.statsExport), findsNothing);
      await _advanced(tester);

      expect(find.text(l10n.statsExport), findsOneWidget);
      for (final (_, label, desc) in Stats.tabs) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(desc), findsOneWidget);
      }
      await tapOn(tester, find.text('Revenus et épargne'));
      expect(find.text(l10n.statsIncomeTitle), findsOneWidget);
      expect(find.text(l10n.statsSavingRate.toUpperCase()), findsOneWidget);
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

      await tapOn(tester, find.text(l10n.statsAllCategoriesShort));
      expect(find.text(l10n.statsAllCategories), findsOneWidget);
      await tester.tapAt(const Offset(1200, 700));
      await settle(tester);
      expect(find.text(l10n.statsAllCategories), findsNothing);

      await tapOn(tester, find.text(l10n.statsAllCategoriesShort));
      await tapOn(tester, find.text('Quotidien').last);
      expect(find.text(l10n.statsAllCategories), findsNothing);
      expect(
        _label(l10n.commonLabelValue(l10n.commonCategories, 'Quotidien')),
        findsOneWidget,
      );
      expect(find.text('Loyer'), findsNothing);
      expect(find.text('Restaurants'), findsWidgets);

      await tapOn(tester, find.text('Décembre 2026'));
      await tapOn(tester, find.text(l10n.statsYear).last);
      expect(find.text(l10n.statsYear), findsNWidgets(2));
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a phone filter opens a sheet', _phone, (tester) async {
    await _openStats(tester);
    await _advanced(tester);
    await tapOn(tester, find.text(l10n.statsAllAccountsShort));
    expect(find.text(l10n.commonAllAccounts), findsOneWidget);
    await tapOn(tester, find.text('Visa Premier').last);

    expect(find.text(l10n.commonAllAccounts), findsNothing);
    expect(
      _label(l10n.commonLabelValue(l10n.commonAccounts, 'Visa Premier')),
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
    expect(find.text(l10n.commonAmount), findsNothing);

    await tapOn(tester, find.text(l10n.statsShowTable).first);
    expect(find.text(l10n.commonAmount.toUpperCase()), findsOneWidget);
    // Rounded to the euro, as every table off a desktop.
    expect(find.text(formatEuros(72000)), findsOneWidget);

    await tapOn(tester, find.text(l10n.statsShowChart));
    expect(find.text(l10n.commonAmount.toUpperCase()), findsNothing);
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
        _label(l10n.statsIncrease(l10n.statsDailySpendingLower)).first,
      );
      expect(find.text(formatCents(3607)), findsNothing);
      expect(find.text(formatCents(4107)), findsNWidgets(2));

      expect(find.text(l10n.statsAlertAt(formatEuros(50000))), findsOneWidget);
      await tapOn(tester, _label(l10n.statsDecrease(l10n.statsAlertLower)));
      expect(find.text(l10n.statsAlertAt(formatEuros(40000))), findsOneWidget);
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
        find.text(l10n.statsByWeekday),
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
        of: find.text(l10n.statsByWeekday),
        matching: find.byType(StatCardView),
      );
      await tapOn(
        tester,
        find.descendant(of: card, matching: find.text(l10n.statsShowTable)),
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
      await tapOn(tester, _label(l10n.statsExportView));

      final name = l10n.statsFile('depenses', _december.key);
      expect(saved.single.$1, name);
      expect(find.text(l10n.statsFileSaved(name)), findsOneWidget);
      final csv = saved.single.$2;
      expect(csv, startsWith('\uFEFF${l10n.statsBreakdown}\r\n'));
      expect(csv, contains('\r\nLoyer;720,00;45,4\u00A0%\r\n'));
      expect(csv, contains('\r\n${l10n.statsChanged}\r\n'));

      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(find.text(l10n.statsFileSaved(name)), findsNothing);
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
      await tapOn(tester, _label(l10n.statsExportView));
      expect(find.textContaining('enregistré'), findsNothing);
      expect(find.text(l10n.commonExportFailed), findsNothing);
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
      await tapOn(tester, _label(l10n.statsExportView));
      expect(find.text(l10n.commonExportFailed), findsOneWidget);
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
      expect(find.text(l10n.commonNoSpending), findsOneWidget);
      for (final text in [
        l10n.statsNoFixed,
        l10n.statsNoBuffer,
        l10n.statsNoGoals,
      ]) {
        await tester.scrollUntilVisible(find.text(text), 300);
        expect(find.text(text), findsOneWidget);
      }

      await scrollToTop(tester);
      await _advanced(tester);
      expect(find.text(l10n.statsNoMatch), findsOneWidget);
      expect(find.text(l10n.statsNoHistory), findsOneWidget);
      await tapOn(tester, find.text('Revenus'));
      expect(find.text(l10n.statsNoIncome), findsOneWidget);
      expect(find.byType(ColumnChart), findsNothing);
      await tapOn(tester, find.text('Patrimoine'));
      expect(find.text(l10n.statsNoWorth), findsNWidgets(2));
      expect(find.byType(ColumnChart), findsNothing);
      await tapOn(tester, find.text('Projections'));
      expect(find.text(l10n.commonNoSpending), findsOneWidget);
      expect(find.text(l10n.statsNoCash), findsOneWidget);
      await _scrollThrough(tester);
      expect(find.text(l10n.statsNoWorth), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      await scrollToTop(tester);
      await tapOn(tester, find.text('Habitudes'));
      expect(find.text(l10n.statsNoPayees), findsOneWidget);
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
      while (find.text(l10n.statsShowTable).evaluate().isNotEmpty) {
        await tapOn(tester, find.text(l10n.statsShowTable).first);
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
      expect(find.text(l10n.statsEstimateAt(31)), findsOneWidget);

      // The plot starts after a 50 px gutter of amounts.
      final chart = tester.getRect(find.byType(LineChart).first);
      final start = Offset(chart.left + 51, chart.top + 60);
      final mouse = await _mouse(tester);
      await mouse.moveTo(start);
      await settle(tester);
      expect(find.text(l10n.statsAtDay(dayOfMonth(1))), findsOneWidget);
      expect(find.text(l10n.statsEstimateAt(31)), findsNothing);

      await mouse.down(start);
      await mouse.up();
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(tester);
      expect(find.text(l10n.statsAtDay(dayOfMonth(3))), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(tester);
      expect(find.text(l10n.statsAtDay(dayOfMonth(2))), findsOneWidget);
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
    final start = Offset(chart.left + 2, chart.top + 60);
    final finger = await tester.startGesture(start);
    await finger.moveBy(Offset(chart.width / 2 - 2, 0));
    await settle(tester);
    // Halfway through a 31-day month.
    expect(find.text(l10n.statsAtDay(dayOfMonth(16))), findsOneWidget);
    await finger.up();
    await settle(tester);
    expect(find.byType(TipBox), findsNothing);

    final still = await tester.startGesture(start);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(l10n.statsAtDay(dayOfMonth(1))), findsOneWidget);
    await still.up();
    await settle(tester);
    expect(find.byType(TipBox), findsNothing);
  }, prepare: addHistory);

  testApp('a finger held on a chart goes past today and back', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    await tester.ensureVisible(find.byType(LineChart).first);
    await settle(tester);

    final chart = tester.getRect(find.byType(LineChart).first);
    Offset at(int day) =>
        Offset(chart.left + chart.width * (day - 1) / 30, chart.top + 60);
    final finger = await tester.startGesture(at(4));
    // Far enough to be taken for a drag, which the first move only starts.
    await finger.moveTo(at(10));
    for (final day in [12, 15, 20, 24, 20, 8]) {
      await finger.moveTo(at(day));
      await settle(tester);
      expect(
        find.text(l10n.statsAtDay(dayOfMonth(day))),
        findsOneWidget,
        reason: '$day',
      );
    }
    await finger.up();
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

    final legend = tester.getRect(_inCard(l10n.statsExpenses));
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
      expect(find.text(l10n.statsLowPoint), findsNothing);
      expect(find.textContaining(l10n.statsLowPointLower), findsOneWidget);

      final chart = tester.getRect(cash);
      final mouse = await _mouse(tester);
      await mouse.moveTo(Offset(chart.left + 51, chart.top + 100));
      await settle(tester);
      expect(find.text(l10n.statsLowPoint), findsOneWidget);
      expect(find.textContaining(l10n.statsLowPointLower), findsNothing);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );

  testApp('a month without a month before it compares with nothing', _phone, (
    tester,
  ) async {
    await _openStats(tester);
    expect(
      find.text(l10n.statsNoComparison(monthName(const Month(2026, 11)))),
      findsNWidgets(2),
    );
    await tester.ensureVisible(find.text(l10n.statsPace));
    await settle(tester);
    expect(find.text(l10n.commonThisMonth), findsWidgets);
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
      expect(find.text(l10n.statsBreakdown), findsOneWidget);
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
      await tapOn(tester, find.text(l10n.statsAllCategoriesShort));
      expect(_label(l10n.statsCloseFilter), findsOneWidget);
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
      expect(find.text(l10n.statsAllCategoriesShort), findsOneWidget);
      expect(find.text('Loyer'), findsOneWidget);
    },
    platform: TargetPlatform.linux,
    prepare: addHistory,
  );
}
