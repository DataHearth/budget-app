import 'package:pecule/budget/budget_math.dart' show openingPayee;
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/settings.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/import/rules.dart';

typedef _Cat = (
  String name,
  int assigned,
  int carry, {
  String? kind,
  int? amount,
  int? day,
  String? due,
});

/// Fills an empty budget with the figures of the design mock-ups, so the
/// screens can be checked against them.
Future<void> seedDemoBudget(BudgetRepository repo) async {
  const month = Month(2026, 12);
  final previous = month.previous;

  const groups = <(String, List<_Cat>)>[
    (
      'Charges fixes',
      [
        ('Loyer', 72000, 0, kind: 'monthly', amount: 72000, day: 5, due: null),
        (
          'Électricité',
          6500,
          1200,
          kind: 'monthly',
          amount: 6500,
          day: 12,
          due: null,
        ),
        (
          'Internet et mobile',
          4500,
          1299,
          kind: 'monthly',
          amount: 4500,
          day: 15,
          due: null,
        ),
        (
          'Assurances',
          5800,
          0,
          kind: 'monthly',
          amount: 5800,
          day: 5,
          due: null,
        ),
        (
          'Abonnements',
          2000,
          0,
          kind: 'monthly',
          amount: 3200,
          day: null,
          due: null,
        ),
      ],
    ),
    (
      'Quotidien',
      [
        (
          'Courses',
          38000,
          0,
          kind: 'monthly',
          amount: 38000,
          day: null,
          due: null,
        ),
        (
          'Restaurants',
          12000,
          0,
          kind: null,
          amount: null,
          day: null,
          due: null,
        ),
        (
          'Transport et carburant',
          9000,
          2300,
          kind: 'monthly',
          amount: 9000,
          day: null,
          due: null,
        ),
        (
          'Santé',
          4000,
          6500,
          kind: 'monthly',
          amount: 4000,
          day: null,
          due: null,
        ),
        (
          'Maison',
          2500,
          2000,
          kind: 'monthly',
          amount: 5000,
          day: null,
          due: null,
        ),
      ],
    ),
    (
      'Objectifs d’épargne',
      [
        (
          'Épargne de précaution',
          20000,
          420000,
          kind: 'balance',
          amount: 600000,
          day: null,
          due: null,
        ),
        (
          'Vacances',
          12000,
          52000,
          kind: 'target',
          amount: 150000,
          day: null,
          due: '2027-07',
        ),
        (
          'Nouvel ordinateur',
          0,
          31000,
          kind: 'target',
          amount: 140000,
          day: null,
          due: '2027-12',
        ),
        (
          'Entretien véhicule',
          5000,
          23500,
          kind: 'yearly',
          amount: 60000,
          day: null,
          due: '2027-04',
        ),
      ],
    ),
    (
      'Loisirs',
      [
        (
          'Passe-temps',
          6000,
          0,
          kind: null,
          amount: null,
          day: null,
          due: null,
        ),
        (
          'Cadeaux',
          8000,
          3000,
          kind: 'target',
          amount: 15000,
          day: null,
          due: '2026-12',
        ),
        (
          'Jeux et médias',
          3000,
          0,
          kind: null,
          amount: null,
          day: null,
          due: null,
        ),
      ],
    ),
  ];

  final ids = <String, String>{};
  var carried = 0;
  for (final (g, (groupName, cats)) in groups.indexed) {
    final groupId = await repo.createGroup(groupName, position: g);
    for (final (i, cat) in cats.indexed) {
      final id = await repo.createCategory(
        cat.$1,
        groupId: groupId,
        position: i,
        goalKind: cat.kind,
        goalAmount: cat.amount,
        goalDay: cat.day,
        goalMonth: cat.due,
      );
      ids[cat.$1] = id;
      carried += cat.$3;
    }
  }

  // After the groups: the card's payment category goes in a group of its
  // own, which comes last.
  final bank = await repo.createAccount('Compte courant', kind: 'cash');
  final savings = await repo.createAccount('Livret A', kind: 'cash');
  final card = await repo.createAccount('Visa Premier', kind: 'credit');
  await repo.createAccount('PEA', kind: 'tracking');

  // Money assigned the month before stands in for the carry-overs of the
  // mock-ups; the opening balance is sized so that 184,00 € is left to
  // assign, once the uncategorized train ticket is taken out of it.
  await repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: '${previous.key}-01',
      amount: carried + 18400 + 6400 + 210300 - 295000,
      payee: openingPayee,
      inflow: true,
      cleared: true,
    ),
  );
  await repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: '${month.key}-01',
      amount: 295000,
      payee: 'ACME SAS',
      memo: 'Salaire',
      inflow: true,
    ),
  );

  final data = await repo.watch().first;
  final byId = {for (final c in data.categories) c.id: c};
  for (final (_, cats) in groups) {
    for (final cat in cats) {
      final row = byId[ids[cat.$1]]!;
      if (cat.$3 != 0) await repo.assign(row, previous, cat.$3);
      if (cat.$2 != 0) await repo.assign(row, month, cat.$2);
    }
  }

  // A bank label marks a line the bank sent, still waiting for a review.
  const spending = <(int, String, String?, int, bool, String?)>[
    (
      15,
      'La Table du Canal',
      'Restaurants',
      -8600,
      false,
      'CB LA TABLE DU CANAL TOULOUSE 14/12',
    ),
    (
      15,
      'Carrefour City',
      'Courses',
      -2360,
      false,
      'CB CARREFOUR CITY TOULOUSE 14/12',
    ),
    (
      15,
      'Free Mobile',
      'Internet et mobile',
      -1299,
      false,
      'PRLV SEPA FREE MOBILE',
    ),
    (14, 'SNCF Connect', null, -6400, true, 'CB SNCF INTERNET PARIS'),
    (14, 'Boulangerie', 'Courses', -480, false, 'CB BOULANGERIE 13/12'),
    (13, 'Boulangerie', 'Courses', -480, false, null),
    (13, 'Le Petit Bistrot', 'Restaurants', -4850, true, null),
    (12, 'EDF', 'Électricité', -6130, false, null),
    (12, 'Free', 'Internet et mobile', -2999, false, null),
    (11, 'Biocoop', 'Courses', -5412, false, null),
    (10, 'Steam', 'Jeux et médias', -3000, true, null),
    (9, 'Leroy Merlin', 'Maison', -3890, false, null),
    (8, 'TotalEnergies', 'Transport et carburant', -4350, false, null),
    (7, 'Fnac', 'Cadeaux', -4599, true, null),
    (5, 'Propriétaire', 'Loyer', -72000, false, null),
    (5, 'MAIF', 'Assurances', -5800, false, null),
    (4, 'Deliveroo', 'Restaurants', -2890, true, null),
    (3, 'Lidl', 'Courses', -6745, false, null),
    (2, 'Chez Fonfon', 'Restaurants', -6420, true, null),
    (2, 'Netflix', 'Abonnements', -1349, false, null),
    (2, 'Proton', 'Abonnements', -449, false, null),
    (1, 'Decathlon', 'Passe-temps', -2450, true, null),
  ];
  for (final (day, payee, category, amount, onCard, label) in spending) {
    await repo.saveTransaction(
      TransactionInput(
        accountId: onCard ? card : bank,
        date: '${month.key}-${day.toString().padLeft(2, '0')}',
        amount: amount,
        payee: payee,
        categoryId: ids[category],
        pending: label != null,
        bankLabel: label ?? '',
      ),
    );
  }
  await repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: '${month.key}-01',
      amount: -6250,
      payee: 'Carrefour',
      memo: 'Grosses courses du mois',
      split: [
        (categoryId: ids['Courses']!, amount: -5210),
        (categoryId: ids['Maison']!, amount: -1040),
      ],
    ),
  );

  for (final (payee, category, label) in const [
    ('Carrefour City', 'Courses', 'CARREFOUR CITY'),
    ('Free Mobile', 'Internet et mobile', 'FREE MOBILE'),
    ('EDF', 'Électricité', 'EDF'),
    ('Lidl', 'Courses', 'LIDL'),
    ('Deliveroo', 'Restaurants', 'DELIVEROO'),
  ]) {
    await repo.savePayeeRule(PayeeEntry(payee), (
      kind: RuleKind.contains,
      pattern: label,
      accountId: null,
      amountMin: null,
      amountMax: null,
    ));
    final data = await repo.watch().first;
    await repo.setPayeeCategory(
      PayeeEntry(payee, row: data.payees.singleWhere((p) => p.name == payee)),
      ids[category],
    );
  }
  await repo.setSetting(
    SettingKey.name,
    'Budget perso',
    label: 'Nom du budget',
  );

  // A null category is income to assign, except on the transfer.
  const planned = <(String, String, int, String?, Repeat)>[
    ('2026-12-28', 'ACME SAS', 295000, null, Repeat.month),
    ('2027-01-02', 'Netflix', -1349, 'Abonnements', Repeat.month),
    ('2027-01-05', 'Propriétaire', -72000, 'Loyer', Repeat.month),
    ('2027-01-05', 'MAIF', -5800, 'Assurances', Repeat.month),
    ('2027-01-05', 'EDF', -6130, 'Électricité', Repeat.month),
    ('2027-01-05', 'Salle de sport', -2990, 'Passe-temps', Repeat.month),
    ('2027-01-06', 'Virement vers Livret A', -20000, null, Repeat.month),
    ('2027-01-15', 'Free Mobile', -1299, 'Internet et mobile', Repeat.month),
    ('2027-04-14', 'Assurance moto', -48000, 'Entretien véhicule', Repeat.year),
  ];
  for (final (date, payee, amount, category, every) in planned) {
    final transfer = payee.startsWith('Virement');
    await repo.saveScheduled(
      TransactionInput(
        accountId: bank,
        date: date,
        amount: amount,
        payee: payee,
        categoryId: ids[category],
        inflow: amount > 0,
        transferAccountId: transfer ? savings : null,
      ),
      every: every,
      today: DateTime(2026, 12, 20),
    );
  }
}
