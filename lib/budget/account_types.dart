/// What the user picks for an account, and the family the budget puts it
/// in. The type is stored on the account as written here.
const checkingType = 'Compte courant';
const savingsType = 'Épargne';
const cashType = 'Espèces';
const creditCardType = 'Carte de crédit';
const investmentType = 'Placement';
const loanType = 'Prêt';

const accountTypes = <(String type, String kind)>[
  (checkingType, 'cash'),
  (savingsType, 'cash'),
  (cashType, 'cash'),
  (creditCardType, 'credit'),
  (investmentType, 'tracking'),
  (loanType, 'tracking'),
];

/// The family of [type]; an unknown type is a plain account of the budget.
String kindOfType(String type) =>
    accountTypes.where((t) => t.$1 == type).firstOrNull?.$2 ?? 'cash';
