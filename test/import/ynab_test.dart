import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/loans.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/import/ynab.dart';
import 'package:pecule/import/ynab_api.dart';
import 'package:pecule/import/ynab_takeover.dart';
import 'package:pecule/import/zip.dart';

const _dir = 'test/import/fixtures/ynab';
const _eur = 'YNAB Export - Budget perso as of 2026-12-20 0915';
const _usd = 'YNAB Export - Household as of 2026-12-20 0915';

ZipEntry _file(String name) =>
    (name: name, bytes: File('$_dir/$name').readAsBytesSync());

YnabPlan _euros() => readYnabExport([_file('$_eur.zip')]);

YnabAccount _account(YnabPlan plan, String name) =>
    plan.accounts.singleWhere((a) => a.name == name);

String _category(YnabPlan plan, String name) =>
    plan.categories.singleWhere((c) => c.name == name).id;

final _today = DateTime(2026, 12, 20);

BudgetData _convert(YnabPlan plan, YnabChoices choices, {DateTime? today}) {
  var n = 0;
  return ynabBudget(
    plan,
    choices,
    today: today ?? _today,
    newId: () => 'id${n++}',
  );
}

Map<String, int> _balancesByName(BudgetData data) {
  final balances = accountBalances(data);
  return {for (final a in data.accounts) a.name: balances[a.id] ?? 0};
}

Map<String, Object?> _apiPlan() =>
    jsonDecode(File('$_dir/api_plan.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  group('the export file', () {
    test('a ZIP archive with decimal commas and tabs is read', () {
      final plan = _euros();
      expect(plan.name, 'Budget perso');
      expect(plan.source, YnabSource.file);
      expect(plan.files, 2);
      expect(plan.format, (
        tabs: true,
        decimalComma: true,
        dateOrder: DateOrder.dayFirst,
      ));
      expect(plan.months, 3);
      expect(plan.toAssign, isNull);
      expect(plan.groups.map((g) => g.name), [
        'Charges fixes',
        'Quotidien',
        'Loisirs',
      ]);
      expect(plan.categories.map((c) => c.name), [
        'Électricité',
        'Courses',
        'Sorties',
      ]);
      expect(plan.cardCategories, ['Visa']);
      expect(plan.categories.any((c) => c.goal != null), isFalse);
      expect(plan.scheduled, isEmpty);
      expect(plan.assignments[(_category(plan, 'Courses'), '2026-10')], 15000);
      expect(plan.assignments[(_category(plan, 'Sorties'), '2026-12')], 3000);
    });

    test('accounts get their balance and a likely type', () {
      final plan = _euros();
      expect(
        {for (final a in plan.accounts) a.name: (a.type, a.balance)},
        {
          'Compte courant': ('Compte courant', 500850),
          'Livret A': ('Épargne', 320000),
          'Visa': ('Carte de crédit', -3550),
          'Assurance vie': ('Placement', 1004512),
        },
      );
    });

    test('lines keep their date, amount, category, note and pointing', () {
      final plan = _euros();
      final courant = _account(plan, 'Compte courant').id;
      final groceries = plan.transactions.firstWhere(
        (t) => t.accountId == courant && t.payee == 'Carrefour',
      );
      expect(groceries.date, '2026-10-05');
      expect(groceries.amount, -8420);
      expect(groceries.memo, 'Semaine 40');
      expect(groceries.categoryId, _category(plan, 'Courses'));
      expect(groceries.cleared, isTrue);
      expect(groceries.inflow, isFalse);

      final pay = plan.transactions.firstWhere(
        (t) => t.payee == 'Employeur' && t.date == '2026-10-25',
      );
      expect(pay.inflow, isTrue);
      expect(pay.categoryId, isNull);
      expect(pay.amount, 210000);

      final late = plan.transactions.firstWhere((t) => t.date == '2026-12-02');
      expect(late.cleared, isFalse);
    });

    test('each part of a split is a line, its memo without the prefix', () {
      final plan = _euros();
      final parts = plan.transactions.where((t) => t.payee == 'Amazon');
      expect(parts.map((t) => (t.memo, t.amount)), [
        ('Livre', -2000),
        ('Câble', -1550),
      ]);
    });

    test('both halves of a transfer are paired', () {
      final plan = _euros();
      final courant = _account(plan, 'Compte courant').id;
      final livret = _account(plan, 'Livret A').id;
      final out = plan.transactions.singleWhere(
        (t) => t.accountId == courant && t.payee == 'Transfer : Livret A',
      );
      final into = plan.transactions.singleWhere((t) => t.id == out.transferId);
      expect(into.accountId, livret);
      expect(into.transferId, out.id);
      expect(into.amount, -out.amount);
    });

    test('the two files given apart read like the archive', () {
      final apart = readYnabExport([
        _file('$_eur - Plan.tsv'),
        _file('$_eur - Register.tsv'),
      ]);
      final zipped = _euros();
      expect(apart.name, 'Budget perso');
      expect(apart.files, 2);
      expect(
        apart.accounts.map((a) => (a.name, a.balance)),
        zipped.accounts.map((a) => (a.name, a.balance)),
      );
      expect(apart.assignments, zipped.assignments);
    });

    test('a plan in dollars has commas, a decimal point, months first', () {
      final plan = readYnabExport([_file('$_usd.zip')]);
      expect(plan.name, 'Household');
      expect(plan.format, (
        tabs: false,
        decimalComma: false,
        dateOrder: DateOrder.monthFirst,
      ));
      expect(
        {for (final a in plan.accounts) a.name: (a.type, a.balance)},
        {'Checking': ('Compte courant', 463766), 'Savings': ('Épargne', 50000)},
      );
      final whole = plan.transactions.firstWhere(
        (t) => t.payee == 'Whole Foods',
      );
      expect(whole.date, '2026-09-03');
      expect(whole.amount, -101234);
      expect(
        plan.assignments[(_category(plan, 'Groceries'), '2026-09')],
        110000,
      );
      expect(plan.hiddenCategories, 1);
    });

    test('what is not an export says what is missing', () {
      YnabFileProblem? problem(List<ZipEntry> files) {
        try {
          readYnabExport(files);
          return null;
        } on YnabFileException catch (e) {
          return e.problem;
        }
      }

      expect(problem([_file('$_eur - Register.tsv')]), YnabFileProblem.noPlan);
      expect(problem([_file('$_eur - Plan.tsv')]), YnabFileProblem.noRegister);
      expect(
        problem([
          (
            name: 'releve.csv',
            bytes: Uint8List.fromList(
              utf8.encode('Date;Libellé;Montant\n15/12/2026;CB;-18,45\n'),
            ),
          ),
        ]),
        YnabFileProblem.notYnab,
      );
      final zip = File('$_dir/$_eur.zip').readAsBytesSync();
      expect(
        problem([(name: 'cut.zip', bytes: zip.sublist(0, zip.length ~/ 2))]),
        YnabFileProblem.badArchive,
      );
    });
  });

  group('the API', () {
    YnabPlan plan() =>
        ynabPlanFromApi(_apiPlan(), current: const Month(2026, 12));

    test('accounts keep their type, balance and closing', () {
      expect(
        {
          for (final a in plan().accounts)
            a.name: (a.type, a.balance, a.closed),
        },
        {
          'Joint': ('Compte courant', 153000, false),
          'Amex': ('Carte de crédit', -500, false),
          'Maison': ('Placement', 25000000, false),
          'Crédit auto': ('Prêt', 0, true),
        },
      );
    });

    test('categories keep goals Pécule follows and say which are hidden', () {
      final p = plan();
      expect(p.groups.map((g) => g.name), ['Factures', 'Ancien']);
      expect(p.cardCategories, ['Amex']);
      final byName = {for (final c in p.categories) c.name: c};
      expect(byName.keys, [
        'Loyer',
        'Courses',
        'Vacances',
        'Prêt étudiant',
        'Abonnements',
        'Club',
      ]);
      expect(byName['Loyer']!.goal, (
        kind: 'monthly',
        amount: 85000,
        day: 5,
        month: null,
        every: null,
        refill: false,
        snoozed: null,
      ));
      expect(byName['Vacances']!.goal, (
        kind: 'target',
        amount: 120000,
        day: null,
        month: '2027-07',
        every: null,
        refill: false,
        snoozed: null,
      ));
      expect(byName['Prêt étudiant']!.goal, isNull);
      expect(p.skippedGoals, ['Prêt étudiant']);
      expect(byName['Abonnements']!.hidden, isTrue);
      expect(byName['Club']!.hidden, isTrue);
      expect(p.hiddenCategories, 2);
      expect(p.goals, 2);
    });

    group('a goal of what is needed for spending', () {
      /// The goal read from [fields], or null when it is skipped.
      YnabGoal? goal(Map<String, Object?> fields) {
        final json = _apiPlan();
        final category = (json['categories']! as List).cast<Map>().singleWhere(
          (c) => c['name'] == 'Courses',
        );
        for (final MapEntry(:key, :value) in {
          'goal_type': 'NEED',
          'goal_target': 240000,
          ...fields,
        }.entries) {
          category[key] = value;
        }
        final p = ynabPlanFromApi(json, current: const Month(2026, 12));
        final read = p.categories.singleWhere((c) => c.name == 'Courses').goal;
        expect(p.skippedGoals.contains('Courses'), read == null);
        return read;
      }

      test('refills when YNAB does not ask for the whole amount again', () {
        for (final (whole, refill) in [
          (true, false),
          (false, true),
          (null, false),
        ]) {
          final read = goal({
            'goal_cadence': 1,
            'goal_cadence_frequency': 1,
            'goal_needs_whole_amount': whole,
          })!;
          expect((read.kind, read.refill), ('monthly', refill));
        }
      });

      test('comes back at the pace YNAB gives, due when its months end', () {
        for (final (cadence, frequency, every) in [
          (13, 1, null),
          (13, 2, 24),
          (14, null, 24),
          (1, 3, 3),
          (3, null, 2),
          (7, null, 6),
          (12, null, 11),
        ]) {
          final read = goal({
            'goal_cadence': cadence,
            'goal_cadence_frequency': frequency,
            'goal_months_to_budget': 4,
          })!;
          expect(
            (read.kind, read.every, read.month),
            ('yearly', every, '2027-03'),
            reason: '$cadence × $frequency',
          );
        }
        expect(
          goal({
            'goal_cadence': 13,
            'goal_months_to_budget': 4,
            'goal_target_date': '2027-05-11',
          })!.month,
          '2027-05',
        );
      });

      test('is due once, or left out when it comes back every week', () {
        final once = goal({'goal_cadence': 0, 'goal_months_to_budget': 1})!;
        expect((once.kind, once.month), ('target', '2026-12'));
        expect(goal({'goal_cadence': 2, 'goal_months_to_budget': 1}), isNull);
      });

      test('stays paused for the month it was paused in', () {
        final paused = goal({
          'goal_cadence': 1,
          'goal_snoozed_at': '2026-12-15T12:00:00Z',
        })!;
        expect(paused.snoozed, '2026-12');
      });
    });

    test('assignments and what is left to assign this month', () {
      final p = plan();
      expect(p.months, 3);
      expect(p.toAssign, 45500);
      expect(p.assignments, {
        ('c-rent', '2026-11'): 85000,
        ('c-food', '2026-11'): 30000,
        ('c-rent', '2026-12'): 85000,
        ('c-rent', '2027-01'): 12000,
      });
    });

    test('a split becomes its parts, a transfer from it pairs with one', () {
      final p = plan();
      final byId = {for (final t in p.transactions) t.id: t};
      expect(byId.containsKey('t-split'), isFalse);
      expect(byId.containsKey('t-erased'), isFalse);
      expect(byId['s-food']!.amount, -8000);
      expect(byId['s-food']!.payee, 'Costco');
      expect(byId['s-food']!.memo, 'Gros plein');
      expect(byId['s-pay']!.transferId, 't-card-in');
      expect(byId['t-card-in']!.transferId, 's-pay');
      expect(byId['t-start']!.inflow, isTrue);
      expect(byId['t-start']!.payee, ynabStartingBalance);
      expect(byId['s-food']!.cleared, isFalse);
    });

    test('scheduled transactions come with a rhythm Pécule knows', () {
      final p = plan();
      expect(p.scheduled.single.id, 'st-rent');
      expect(p.scheduled.single.every, Repeat.month);
      expect(p.scheduled.single.date, '2027-01-05');
      expect(p.skippedScheduled, ['Basic-Fit']);
    });

    test('the plans of a token, most recently changed first', () async {
      final asked = <(Uri, String)>[];
      final api = YnabApi((uri, token) async {
        asked.add((uri, token));
        return (
          status: 200,
          body: jsonEncode({
            'data': {
              'plans': [
                {
                  'id': 'a',
                  'name': 'Ancien',
                  'last_modified_on': '2025-03-01T10:00:00+00:00',
                },
                {
                  'id': 'b',
                  'name': 'Actuel',
                  'last_modified_on': '2026-12-18T10:00:00+00:00',
                },
              ],
            },
          }),
        );
      }, '  secret \n');
      final plans = await api.plans();
      expect(plans.map((p) => p.name), ['Actuel', 'Ancien']);
      expect(asked.single, (
        Uri.parse('https://api.ynab.com/v1/plans'),
        'secret',
      ));
    });

    test('a plan is read in one request', () async {
      final asked = <Uri>[];
      final api = YnabApi((uri, token) async {
        asked.add(uri);
        return (
          status: 200,
          body: jsonEncode({
            'data': {'plan': _apiPlan(), 'server_knowledge': 12},
          }),
        );
      }, 'secret');
      final p = await api.plan('plan-1', current: const Month(2026, 12));
      expect(p.name, 'Budget familial');
      expect(asked, [Uri.parse('https://api.ynab.com/v1/plans/plan-1')]);
    });

    test('refusals and failures are told apart', () async {
      Future<YnabApiProblem?> problem(YnabFetch fetch) async {
        try {
          await YnabApi(fetch, 'secret').plans();
          return null;
        } on YnabApiException catch (e) {
          return e.problem;
        }
      }

      YnabFetch status(int code, [String body = '{}']) =>
          (_, _) async => (status: code, body: body);
      expect(await problem(status(401)), YnabApiProblem.token);
      expect(await problem(status(403)), YnabApiProblem.token);
      expect(await problem(status(404)), YnabApiProblem.notFound);
      expect(await problem(status(429)), YnabApiProblem.tooMany);
      expect(await problem(status(500)), YnabApiProblem.unreachable);
      expect(await problem(status(200, '<html>')), YnabApiProblem.unreachable);
      expect(
        await problem((_, _) => throw const SocketException('offline')),
        YnabApiProblem.unreachable,
      );
    });
  });

  group('the budget a plan becomes', () {
    test('every balance is the one YNAB has', () {
      final plan = _euros();
      final data = _convert(plan, const YnabChoices());
      expect(_balancesByName(data), {
        for (final a in plan.accounts) a.name: a.balance,
      });
      expect(
        {for (final a in data.accounts) a.name: (a.type, a.kind)},
        {
          'Compte courant': ('Compte courant', 'cash'),
          'Livret A': ('Épargne', 'cash'),
          'Visa': ('Carte de crédit', 'credit'),
          'Assurance vie': ('Placement', 'tracking'),
        },
      );
    });

    test('transfers are linked, opening balances named as in Pécule', () {
      final data = _convert(_euros(), const YnabChoices());
      final byId = {for (final t in data.transactions) t.id: t};
      final transfers = data.transactions.where((t) => t.transferId != null);
      expect(transfers, hasLength(4));
      for (final t in transfers) {
        expect(byId[t.transferId]!.transferId, t.id);
        expect(t.payee, '');
      }
      expect(
        data.transactions.where((t) => t.payee == openingPayee),
        hasLength(4),
      );
      expect(
        data.transactions.where((t) => t.payee.startsWith('Transfer')),
        isEmpty,
      );
    });

    test('what was reconciled stays locked, on the day it was', () {
      final json = _apiPlan();
      (json['accounts']! as List).cast<Map>().singleWhere(
        (a) => a['name'] == 'Joint',
      )['last_reconciled_at'] = DateTime(
        2026,
        11,
        30,
        12,
      ).toUtc().toIso8601String();
      final plan = ynabPlanFromApi(json, current: const Month(2026, 12));
      final data = _convert(plan, const YnabChoices());
      final joint = data.accounts.singleWhere((a) => a.name == 'Joint');
      expect(joint.reconciledOn, '2026-11-30');
      expect(
        data.accounts.singleWhere((a) => a.name == 'Amex').reconciledOn,
        isNull,
      );
      Iterable<(String?, bool, bool)> lines(BudgetData data) => [
        for (final t in data.transactions)
          if (t.accountId == joint.id && t.date!.compareTo('2026-11-05') <= 0)
            (t.date, t.cleared, t.reconciled),
      ];
      expect(lines(data), [
        ('2026-11-01', true, true),
        ('2026-11-05', true, false),
      ]);
    });

    test('the export file says what was reconciled too', () {
      final lines = _euros().transactions;
      expect(
        {for (final t in lines) (t.cleared, t.reconciled)},
        {(true, true), (true, false), (false, false)},
      );
      for (final t in lines.where((t) => t.payee == ynabStartingBalance)) {
        expect(t.reconciled, isTrue);
      }
    });

    test('a balance that sums lines up is locked if they all were', () {
      final data = _convert(
        ynabPlanFromApi(_apiPlan(), current: const Month(2026, 12)),
        const YnabChoices(range: YnabRange.balances),
      );
      final names = {for (final a in data.accounts) a.id: a.name};
      final opening = {
        for (final t in data.transactions)
          if (t.payee == openingPayee) names[t.accountId]: t.reconciled,
      };
      expect(opening['Joint'], isFalse);
      expect(opening['Maison'], isTrue);
    });

    test('nothing is left without a category that YNAB had filed', () {
      final data = _convert(_euros(), const YnabChoices());
      expect(uncategorized(data), isEmpty);
    });

    test('what is left to assign is the same with less history', () {
      final plan = _euros();
      final whole = _convert(plan, const YnabChoices());
      final month = Month.of(_today);
      final full = computeBudget(whole, month);
      for (final range in [YnabRange.year, YnabRange.balances]) {
        final cut = _convert(plan, YnabChoices(range: range));
        final short = computeBudget(cut, month);
        expect(short.toAssign, full.toAssign, reason: '$range');
        expect(
          {for (final c in short.categories) c.category.name: c.available},
          {for (final c in full.categories) c.category.name: c.available},
          reason: '$range',
        );
        expect(_balancesByName(cut), _balancesByName(whole), reason: '$range');
      }

      final balances = _convert(
        plan,
        const YnabChoices(range: YnabRange.balances),
      );
      expect(
        balances.transactions.every(
          (t) => t.date!.compareTo('2026-12-01') >= 0,
        ),
        isTrue,
      );
      expect(balances.assignments.every((a) => a.month == '2026-12'), isTrue);
      // The card's debt and the tracking account stay out of the budget.
      final visa = balances.accounts.singleWhere((a) => a.name == 'Visa').id;
      expect(
        {
          for (final t in balances.transactions)
            if (t.accountId == visa) (t.amount, t.inflow),
        },
        {(21450, true), (-25000, false)},
      );
    });

    test('a new year opens on the balances of the last', () {
      final plan = _euros();
      final later = DateTime(2027, 2, 10);
      final whole = _convert(plan, const YnabChoices(), today: later);
      final cut = _convert(
        plan,
        const YnabChoices(range: YnabRange.year),
        today: later,
      );
      expect(cut.transactions.every((t) => t.payee == openingPayee), isTrue);
      expect(
        computeBudget(cut, Month.of(later)).toAssign,
        computeBudget(whole, Month.of(later)).toAssign,
      );
      expect(_balancesByName(cut), _balancesByName(whole));
    });

    test('accounts left out take their lines along, transfers unlinked', () {
      final plan = _euros();
      final livret = _account(plan, 'Livret A').id;
      final data = _convert(plan, YnabChoices(off: {livret}));
      expect(data.accounts.map((a) => a.name), isNot(contains('Livret A')));
      final out = data.transactions.singleWhere(
        (t) => t.payee == 'Virement\u00A0: Livret A',
      );
      expect(out.transferId, isNull);
      expect(out.amount, -20000);
    });

    test('a changed type changes the kind of account', () {
      final plan = _euros();
      final av = _account(plan, 'Assurance vie').id;
      final data = _convert(plan, YnabChoices(types: {av: 'Épargne'}));
      final account = data.accounts.singleWhere(
        (a) => a.name == 'Assurance vie',
      );
      expect((account.type, account.kind), ('Épargne', 'cash'));
    });

    test('a loan that owes more than its lines opens on what YNAB says', () {
      final json = _apiPlan();
      final loan = (json['accounts']! as List).cast<Map>().singleWhere(
        (a) => a['name'] == 'Crédit auto',
      );
      loan['balance'] = -14000120;
      final plan = ynabPlanFromApi(json, current: const Month(2026, 12));
      for (final range in YnabRange.values) {
        final data = _convert(plan, YnabChoices(range: range));
        expect(_balancesByName(data), {
          'Joint': 153000,
          'Amex': -500,
          'Maison': 25000000,
          'Crédit auto': -1400012,
        }, reason: '$range');
        expect(
          data.transactions.where((t) => t.payee == adjustmentPayee),
          hasLength(1),
          reason: '$range',
        );
        expect(uncategorized(data), isEmpty, reason: '$range');
      }
    });

    group('the interest YNAB estimates on a loan', () {
      Map<String, Object?> line(
        String id,
        String date,
        int amount, {
        String? type,
        String? payee,
      }) => {
        'id': id,
        'date': date,
        'amount': amount,
        'cleared': 'cleared',
        'account_id': 'acc-loan',
        'payee_id': payee,
        'category_id': null,
        'debt_transaction_type': type,
        'deleted': false,
      };

      YnabPlan loan(int balance) {
        final json = _apiPlan();
        (json['accounts']! as List).cast<Map>().singleWhere(
            (a) => a['name'] == 'Crédit auto',
          )
          ..['closed'] = false
          ..['balance'] = balance
          ..['debt_interest_rates'] = {'2026-01-01': 6000}
          ..['debt_escrow_amounts'] = <String, Object?>{};
        (json['transactions']! as List).addAll([
          line('l0', '2026-09-30', -10000000, payee: 'p-start'),
          line('l1', '2026-10-04', 500000, type: 'payment'),
          line('l2', '2026-10-31', -49000, type: 'interest'),
          line('l3', '2026-11-04', 500000, type: 'payment'),
          line('l4', '2026-12-04', 500000, type: 'payment'),
        ]);
        return ynabPlanFromApi(json, current: const Month(2026, 12));
      }

      // 0.5 % of 9 549,00 in November, then of 9 096,75 in December.
      const owed = -854900 - 4775 - 4548;

      for (final (what, balance) in [
        ('left out of its balance', -8549000),
        ('counted in its balance', owed * 10),
        ('counted in fractions of a cent', owed * 10 + 14),
      ]) {
        test('is written month by month when $what', () {
          final plan = loan(balance);
          final data = _convert(plan, const YnabChoices());
          final account = data.accounts.singleWhere(
            (a) => a.name == 'Crédit auto',
          );
          final rounding = balance == owed * 10 + 14 ? 1 : 0;
          expect(
            [
              for (final t in data.transactions)
                if (t.accountId == account.id && t.payee == interestPayee)
                  (t.date, t.amount),
            ],
            [
              ('2026-10-31', -4900),
              ('2026-11-04', -4775),
              ('2026-12-04', -4548 + rounding),
            ],
          );
          expect(_balancesByName(data)['Crédit auto'], owed + rounding);
          expect(_account(plan, 'Crédit auto').balance, owed + rounding);
          expect(
            data.transactions.where((t) => t.payee == adjustmentPayee),
            isEmpty,
          );
          expect((account.loanRate, account.loanFrom), (6000, '2026-12'));
          // The app takes over without charging the month a second time.
          expect(loanCharges(account, data.transactions, _today), isEmpty);
        });
      }
    });

    test('a closed account closes on its last line', () {
      final json = _apiPlan();
      (json['accounts']! as List).cast<Map>().singleWhere(
        (a) => a['name'] == 'Joint',
      )['closed'] = true;
      final plan = ynabPlanFromApi(json, current: const Month(2026, 12));
      final id = _account(plan, 'Joint').id;
      final last = [
        for (final t in plan.transactions)
          if (t.accountId == id) t.date,
      ]..sort();
      final data = _convert(plan, const YnabChoices());
      final joint = data.accounts.singleWhere((a) => a.name == 'Joint');
      expect(joint.closedOn, last.last);
      expect(last.last, isNot('2026-12-20'));
    });

    test('the insurance of a loan told by its memo gets its payee', () {
      final json = _apiPlan();
      Map<String, Object?> line(
        String id,
        String account,
        String memo, {
        int amount = -15000,
        String? payee,
      }) => {
        'id': id,
        'date': '2026-12-05',
        'date_next': '2027-01-05',
        'frequency': 'monthly',
        'amount': amount,
        'memo': memo,
        'account_id': account,
        'payee_id': payee,
        'deleted': false,
      };
      (json['transactions']! as List).addAll([
        line('i1', 'acc-loan', 'Assurance '),
        line('i2', 'acc-loan', 'Frais'),
        line('i3', 'acc-loan', 'Assurance', amount: 15000),
        line('i4', 'acc-loan', 'Assurance', payee: 'p-rent'),
        line('i5', 'acc-checking', 'Assurance'),
      ]);
      (json['scheduled_transactions']! as List).add(
        line('s1', 'acc-loan', 'insurance'),
      );
      final plan = ynabPlanFromApi(json, current: const Month(2026, 12));
      expect(
        [
          for (final t in plan.transactions)
            if (t.id.startsWith('i')) (t.id, t.payee),
        ],
        [
          ('i1', insurancePayee),
          ('i2', ''),
          ('i3', ''),
          ('i4', 'Foncia'),
          ('i5', ''),
        ],
      );
      expect(
        plan.scheduled.singleWhere((s) => s.id == 's1').payee,
        insurancePayee,
      );
    });

    test('from the API, goals, hidden categories and schedules follow', () {
      final plan = ynabPlanFromApi(_apiPlan(), current: const Month(2026, 12));
      final data = _convert(plan, const YnabChoices());
      final rent = data.categories.singleWhere((c) => c.name == 'Loyer');
      expect(
        (rent.goalKind, rent.goalAmount, rent.goalDay),
        ('monthly', 85000, 5),
      );
      expect(data.categories.where((c) => c.hidden).map((c) => c.name), [
        'Abonnements',
        'Club',
      ]);
      final scheduled = data.scheduled.single;
      expect(
        (scheduled.every, scheduled.day, scheduled.categoryId),
        ('month', 5, rent.id),
      );
      expect(_balancesByName(data), {
        'Joint': 153000,
        'Amex': -500,
        'Maison': 25000000,
        'Crédit auto': 0,
      });
      expect(
        {for (final a in data.accounts) a.name: a.closedOn},
        {
          'Joint': null,
          'Amex': null,
          'Maison': null,
          'Crédit auto': '2026-12-20',
        },
      );

      final without = _convert(plan, const YnabChoices(hidden: false));
      expect(without.categories.where((c) => c.hidden), isEmpty);
      expect(without.categories, hasLength(4));
    });
  });
}
