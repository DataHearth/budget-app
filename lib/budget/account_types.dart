/// What the user picks for an account, and the family the budget puts it
/// in. The type is stored on the account as written here.
const accountTypes = <(String type, String kind)>[
  ('Compte courant', 'cash'),
  ('Épargne', 'cash'),
  ('Espèces', 'cash'),
  ('Carte de crédit', 'credit'),
  ('Placement', 'tracking'),
  ('Prêt', 'tracking'),
];

/// The family of [type]; an unknown type is a plain account of the budget.
String kindOfType(String type) =>
    accountTypes.where((t) => t.$1 == type).firstOrNull?.$2 ?? 'cash';
