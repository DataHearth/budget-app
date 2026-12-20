import '../core/month.dart';
import 'budget_repository.dart';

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
/// screens can be checked against them. Debug builds only.
Future<void> seedDemoBudget(BudgetRepository repo) async {
  const month = Month(2026, 12);
  final previous = month.previous;

  final bank = await repo.createAccount('Compte courant', kind: 'cash');
  await repo.createAccount('Livret A', kind: 'cash');
  final card = await repo.createAccount('Visa Premier', kind: 'credit');
  await repo.createAccount('PEA', kind: 'tracking');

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

  // Money assigned the month before stands in for the carry-overs of the
  // mock-ups; the opening balance is sized so that 184,00 € is left to assign.
  await repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: '${previous.key}-01',
      amount: carried + 18400 + 210300 - 295000,
      payee: 'Solde initial',
      inflow: true,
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

  const spending = <(int, String, String, int, bool)>[
    (15, 'La Table du Canal', 'Restaurants', -8600, false),
    (15, 'Carrefour City', 'Courses', -2360, false),
    (15, 'Free Mobile', 'Internet et mobile', -1299, false),
    (13, 'Boulangerie', 'Courses', -480, false),
    (13, 'Le Petit Bistrot', 'Restaurants', -4850, true),
    (12, 'EDF', 'Électricité', -6130, false),
    (12, 'Free', 'Internet et mobile', -2999, false),
    (11, 'Biocoop', 'Courses', -5412, false),
    (10, 'Steam', 'Jeux et médias', -3000, true),
    (9, 'Leroy Merlin', 'Maison', -3890, false),
    (8, 'TotalEnergies', 'Transport et carburant', -4350, false),
    (7, 'Fnac', 'Cadeaux', -4599, true),
    (5, 'Propriétaire', 'Loyer', -72000, false),
    (5, 'MAIF', 'Assurances', -5800, false),
    (4, 'Deliveroo', 'Restaurants', -2890, true),
    (3, 'Lidl', 'Courses', -6745, false),
    (2, 'Chez Fonfon', 'Restaurants', -6420, true),
    (2, 'Netflix', 'Abonnements', -1349, false),
    (2, 'Proton', 'Abonnements', -449, false),
    (1, 'Carrefour', 'Courses', -5210, false),
    (1, 'Carrefour', 'Maison', -1040, false),
    (1, 'Decathlon', 'Passe-temps', -2450, true),
  ];
  for (final (day, payee, category, amount, onCard) in spending) {
    await repo.saveTransaction(
      TransactionInput(
        accountId: onCard ? card : bank,
        date: '${month.key}-${day.toString().padLeft(2, '0')}',
        amount: amount,
        payee: payee,
        categoryId: ids[category],
      ),
    );
  }
}
