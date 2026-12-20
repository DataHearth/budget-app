import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';

/// Five months of salary and spending before the demo's December, each
/// line assigned to its category the same month, so the statistics have a
/// history to compare with.
Future<void> addHistory(BudgetRepository repo) async {
  final data = await repo.watch().first;
  final bank = data.accounts.firstWhere((a) => a.name == 'Compte courant').id;
  final card = data.accounts.firstWhere((a) => a.name == 'Visa Premier').id;
  final categories = {for (final c in data.categories) c.name: c};
  final held = {
    for (final a in data.assignments) '${a.categoryId}|${a.month}': a.amount,
  };

  const months = [
    Month(2026, 7),
    Month(2026, 8),
    Month(2026, 9),
    Month(2026, 10),
    Month(2026, 11),
  ];
  // (day, payee, category, amount per month, card)
  const lines = <(int, String, String, List<int>, bool)>[
    (5, 'Propriétaire', 'Loyer', [72000, 72000, 72000, 72000, 72000], false),
    (5, 'MAIF', 'Assurances', [5800, 5800, 5800, 5800, 5800], false),
    (12, 'EDF', 'Électricité', [4980, 4870, 5320, 6010, 6640], false),
    (
      15,
      'Free Mobile',
      'Internet et mobile',
      [1299, 1299, 1299, 1299, 1299],
      false,
    ),
    (2, 'Netflix', 'Abonnements', [1349, 1349, 1349, 1349, 1349], false),
    (3, 'Lidl', 'Courses', [9120, 10340, 8870, 9950, 11280], false),
    (11, 'Biocoop', 'Courses', [7430, 6980, 8120, 7560, 8340], false),
    (19, 'Carrefour', 'Courses', [11240, 12890, 10450, 13120, 12560], false),
    (26, 'Carrefour City', 'Courses', [6210, 7350, 5990, 6840, 7120], false),
    (
      9,
      'Le Petit Bistrot',
      'Restaurants',
      [4850, 6120, 3980, 5240, 7450],
      true,
    ),
    (22, 'Deliveroo', 'Restaurants', [2890, 3540, 2650, 4120, 3890], true),
    (
      8,
      'TotalEnergies',
      'Transport et carburant',
      [5120, 8340, 4760, 5310, 4980],
      false,
    ),
    (16, 'Pharmacie', 'Santé', [1850, 0, 3240, 1290, 2460], false),
    (24, 'Leroy Merlin', 'Maison', [0, 6450, 2310, 0, 3780], false),
    (13, 'Decathlon', 'Passe-temps', [3990, 0, 2450, 5990, 0], true),
    (27, 'Fnac', 'Cadeaux', [0, 0, 0, 4590, 8990], true),
    (21, 'Steam', 'Jeux et médias', [1999, 0, 3499, 0, 2499], true),
  ];
  // Put aside each month, so that the goals have a rate.
  const saved = <String, int>{
    'Épargne de précaution': 20000,
    'Vacances': 15000,
    'Nouvel ordinateur': 8000,
  };

  for (final (i, month) in months.indexed) {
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
    final spent = <String, int>{};
    for (final (day, payee, category, amounts, onCard) in lines) {
      final amount = amounts[i];
      if (amount == 0) continue;
      await repo.saveTransaction(
        TransactionInput(
          accountId: onCard ? card : bank,
          date: '${month.key}-${day.toString().padLeft(2, '0')}',
          amount: -amount,
          payee: payee,
          categoryId: categories[category]!.id,
          cleared: true,
        ),
      );
      spent[category] = (spent[category] ?? 0) + amount;
    }
    for (final name in {...spent.keys, ...saved.keys}) {
      final category = categories[name]!;
      final before = held['${category.id}|${month.key}'] ?? 0;
      await repo.assign(
        category,
        month,
        before + (spent[name] ?? 0) + (saved[name] ?? 0),
      );
    }
  }
}
