import '../app/device_sync.dart';
import '../app/preferences.dart';
import '../app/sealed_backup.dart';
import '../budget/budget_math.dart';
import '../budget/schedule.dart';
import '../budget/settings.dart';
import '../core/money.dart';
import '../core/month.dart';
import '../data/database.dart';
import '../import/bank_api.dart';
import '../import/bank_sync.dart';
import '../import/classify.dart';
import '../import/rules.dart';
import '../import/statement.dart';
import '../sync/problem.dart';
import '../sync/sync_store.dart';

// Every user-facing sentence lives here, in French, the source language.

const _monthNames = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String monthName(Month month) => _monthNames[month.month - 1];

/// `Décembre 2026`.
String monthTitle(Month month) {
  final name = monthName(month);
  return '${name[0].toUpperCase()}${name.substring(1)} ${month.year}';
}

const _shortMonthNames = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

/// `15 déc.`, from a `YYYY-MM-DD` date.
String shortDate(String date) {
  final day = int.parse(date.substring(8, 10));
  return '$day ${_shortMonthNames[int.parse(date.substring(5, 7)) - 1]}';
}

/// `1er` or `15`: a day of the month, as said in French.
String dayOfMonth(int day) => day == 1 ? '1er' : '$day';

/// `1er janv.`.
String dayMonth(DateTime date) =>
    '${dayOfMonth(date.day)} ${_shortMonthNames[date.month - 1]}';

/// `1er janv. 2027`.
String dayMonthYear(DateTime date) => '${dayMonth(date)} ${date.year}';

/// `janv.`.
String shortMonth(DateTime date) => _shortMonthNames[date.month - 1];

/// `25 nov. – 24 déc.`: the days of a budget month that does not start on
/// the 1st.
String periodLabel(({DateTime first, DateTime last}) period) =>
    '${dayMonth(period.first)}\u00A0– ${dayMonth(period.last)}';

String weekStartLabel(WeekStart start) => switch (start) {
  WeekStart.monday => 'Lundi',
  WeekStart.sunday => 'Dimanche',
};

String monthStartLabel(MonthStartKind kind) => switch (kind) {
  MonthStartKind.first => 'Le 1er',
  MonthStartKind.payday => 'Jour de paie',
  MonthStartKind.other => 'Autre jour',
};

/// The label of the field holding the day a budget month starts on.
String monthStartDayLabel(MonthStartKind kind) =>
    kind == MonthStartKind.payday ? 'Votre jour de paie' : 'Jour de début';

/// `Le 25`.
String dayOption(int day) => 'Le ${dayOfMonth(day)}';

/// What a budget month covers once it starts on another day than the 1st.
String periodSentence(Month month, ({DateTime first, DateTime last}) period) =>
    'Le mois de ${monthName(month)} ira du ${_longDayMonth(period.first)} au '
    '${_longDayMonth(period.last)}.';

String _longDayMonth(DateTime day) =>
    '${dayOfMonth(day.day)} ${_monthNames[day.month - 1]}';

/// `20 décembre 2026`.
String longDate(DateTime date) =>
    '${date.day == 1 ? '1er' : date.day} ${_monthNames[date.month - 1]} ${date.year}';

String statusLabel(CategoryStatus status) => switch (status) {
  CategoryStatus.over => 'Dépassée',
  CategoryStatus.under => 'À compléter',
  CategoryStatus.onTrack => 'En bonne voie',
  CategoryStatus.spent => 'Dépensé',
  CategoryStatus.empty => 'Vide',
  CategoryStatus.funded => 'Financée',
  CategoryStatus.available => 'Disponible',
  CategoryStatus.card => 'Paiement',
};

/// When the goal falls due, worded to follow « d’ici » or « pour ».
String? goalDue(CategoryRow category, Month month) {
  switch (category.goalKind) {
    case 'monthly':
      final day = category.goalDay;
      if (day == null) return 'la fin du mois';
      return day == 1 ? 'le 1er' : 'le $day';
    case 'yearly':
    case 'target':
      final m = goalDueMonth(category, month);
      if (m == null) return null;
      return '${monthName(m)} ${m.year}';
    default:
      return null;
  }
}

String goalText(CategoryRow category, Month month) {
  final amount = category.goalAmount;
  if (category.goalKind == null || amount == null) return 'Sans objectif';
  final due = goalDue(category, month);
  return switch (category.goalKind) {
    'monthly' => '${formatCents(amount)} chaque mois',
    'yearly' =>
      '${formatCents(amount)} par an${due == null ? '' : ' · prochaine échéance $due'}',
    'target' => '${formatCents(amount)}${due == null ? '' : ' pour $due'}',
    _ => 'Garder ${formatCents(amount)} de réserve',
  };
}

String statusHint(CategoryBudget line, Month month) {
  final due = goalDue(line.category, month);
  switch (line.status) {
    case CategoryStatus.over:
      return 'Dépassement de ${formatCents(-line.available)}';
    case CategoryStatus.under:
      return 'Encore ${formatCents(line.missing)}${due == null ? '' : ' d’ici $due'}';
    case CategoryStatus.onTrack:
      return '${line.percent} % de ${formatCents(line.category.goalAmount!)}${due == null ? '' : ' · $due'}';
    case CategoryStatus.card:
      return 'Réservé au prochain prélèvement de la carte';
    case CategoryStatus.spent:
      return 'Tout dépensé';
    case CategoryStatus.empty:
      return 'Rien d’attribué';
    case CategoryStatus.funded:
    case CategoryStatus.available:
      if (line.activity < 0) {
        return 'Dépensé ${formatCents(-line.activity)} sur ${formatCents(line.assigned + line.carry)}';
      }
      return line.hasGoal ? 'Financée' : 'Sans objectif';
  }
}

String toAssignLabel(int toAssign) => toAssign > 0
    ? 'Reste à attribuer'
    : toAssign < 0
    ? 'Trop attribué'
    : 'Tout est attribué';

String toAssignLine(int toAssign) => toAssign > 0
    ? 'Reste à attribuer : ${formatCents(toAssign)}'
    : toAssign < 0
    ? 'Trop attribué : ${formatCents(-toAssign)}'
    : 'Tout est attribué';

/// Under « Reste à attribuer » when no category of the month has a goal.
const toAssignNoGoal = 'À répartir entre vos catégories';

String toAssignHint(BudgetMonth budget) {
  final toAssign = budget.toAssign;
  if (toAssign < 0) {
    return 'Reprenez ${formatCents(-toAssign)} dans une catégorie';
  }
  if (toAssign == 0) return 'Plus rien à répartir ce mois-ci';
  final count = budget.underfunded.length;
  if (count == 0) {
    return budget.categories.any((c) => c.hasGoal && !c.isCard)
        ? 'Tous les objectifs du mois sont financés'
        : toAssignNoGoal;
  }
  final noun = count > 1 ? 'catégories' : 'catégorie';
  return '$count $noun à compléter : ${formatCents(budget.missing)}';
}

String uncategorizedLabel(int count) => count > 1
    ? '$count opérations sans catégorie'
    : '1 opération sans catégorie';

String reviewCount(int count) => switch (count) {
  0 => 'Aucune opération en attente',
  1 => '1 opération en attente',
  _ => '$count opérations en attente',
};

/// A navigation entry read aloud with what waits behind it.
String reviewEntry(String label, int count) =>
    '$label, ${reviewCount(count).toLowerCase()}';

/// What an account asks for, in a few words; empty when it asks nothing.
String attentionLabel(Attention attention) => [
  if (attention.toReview > 0) '${attention.toReview} à valider',
  if (attention.uncategorized > 0) '${attention.uncategorized} sans catégorie',
].join(', ');

String reviewReady(int count) =>
    count > 1 ? 'Valider $count prêtes' : 'Valider 1 prête';

/// What can be added to a category to satisfy its goal, each with its label.
List<(String, int)> goalFills(CategoryBudget line) {
  final goal = line.category.goalAmount;
  final whole = !line.hasGoal || line.category.goalKind == 'monthly'
      ? 0
      : goal! - line.available;
  return [
    if (line.missing > 0 && line.missing != whole)
      ('Compléter ce mois', line.missing),
    if (whole > 0) ('Atteindre l’objectif', whole),
  ];
}

/// `juil.`: the month under a bar of a chart.
String shortMonthName(Month month) => _shortMonthNames[month.month - 1];

/// The strings of the budget, of a category and of the panels that move
/// money.
abstract final class BudgetLabels {
  static const done = 'Terminé';
  static const cancel = 'Annuler';
  static const save = 'Enregistrer';
  static const delete = 'Supprimer';

  static const autoAssign = 'Attribution automatique';
  static const autoTool = 'Attribution auto';
  static const autoOptions = 'Options d’attribution automatique';
  static const movesTool = 'Derniers déplacements';
  static const noChange = 'Aucun changement';
  static const preview = 'Aperçu';
  static const nothingWouldChange = 'Rien ne changerait';
  static const toAssignAfter = 'Reste à attribuer ensuite';
  static const pickOption = 'Choisir une option';
  static const nothingToApply = 'Rien à appliquer';

  static (String, String) autoOption(AutoAssign option, Month month) {
    final previous = monthName(month.previous);
    return switch (option) {
      AutoAssign.goals => (
        'Compléter les objectifs',
        'Donner à chaque objectif ce qui lui manque',
      ),
      AutoAssign.lastMonth => (
        'Comme le mois dernier',
        'Reprendre les montants attribués en $previous',
      ),
      AutoAssign.spentLastMonth => (
        'Dépensé le mois dernier',
        'Attribuer ce qui a été dépensé en $previous',
      ),
      AutoAssign.averageAssigned => (
        'Moyenne attribuée',
        'Votre moyenne sur les $averageMonths derniers mois',
      ),
      AutoAssign.averageSpent => (
        'Dépense moyenne',
        'Ce que vous dépensez vraiment, sur $averageMonths mois',
      ),
      AutoAssign.reset => (
        'Remettre les montants à zéro',
        'Tous les montants attribués repassent à zéro',
      ),
      AutoAssign.emptyAvailable => (
        'Vider le disponible',
        'Renvoyer l’argent non dépensé vers le reste à attribuer',
      ),
    };
  }

  static String autoBatch(AutoAssign option, Month month) =>
      '$autoAssign : ${autoOption(option, month).$1.toLowerCase()}';

  static String changed(int count) =>
      count == 1 ? '1 catégorie modifiée' : '$count catégories modifiées';

  static String others(int count) =>
      count == 1 ? 'et 1 autre' : 'et $count autres';

  static String applyTo(int count) =>
      count == 1 ? 'Appliquer à 1 catégorie' : 'Appliquer à $count catégories';

  static const from = 'De :';
  static const to = 'Vers :';
  static const noMoves = 'Aucun déplacement ce mois-ci.';

  /// `Aujourd’hui, 11 h 58`, `Hier, 19 h 12` or `12 déc.`.
  static String movedAt(DateTime at, DateTime now) {
    final time = '${at.hour} h ${at.minute.toString().padLeft(2, '0')}';
    final days = daysBetween(at, now);
    if (days == 0) return 'Aujourd’hui, $time';
    if (days == 1) return 'Hier, $time';
    return dayMonth(at);
  }

  static String undoMove(int amount, String to) =>
      'Annuler le déplacement de ${formatCents(amount)} vers $to';

  static String copyTo(Month month) =>
      'Copier ce budget vers ${monthName(month)} ${month.year}';
  static String copyBatch(Month month) =>
      'Copie du budget vers ${monthName(month)} ${month.year}';
  static String monthNote(Month month) =>
      'Note de ${monthName(month)} ${month.year}';
  static const monthNoteHint =
      'Prime ce mois-ci, révision de la voiture, départ dans deux semaines…';

  static const options = 'Options de la catégorie';
  static const rename = 'Renommer';
  static const renameSub = 'Changer le nom de cette catégorie';
  static const moveGroup = 'Déplacer vers un autre groupe';
  static String inGroup(String group) => 'Actuellement dans $group';
  static const pickGroup = 'Déplacer vers un groupe';
  static const hide = 'Masquer la catégorie';
  static const hideSub = 'Conserve l’historique, la retire du budget';
  static const remove = 'Supprimer la catégorie';
  static const removeSub = 'Son argent retourne dans « Reste à attribuer »';
  static const renameTitle = 'Renommer la catégorie';
  static const name = 'Nom';
  static const nameHint = 'Nom de la catégorie';
  static String removeTitle(String name) => 'Supprimer « $name » ?';

  /// What deleting a category does, given what it holds and how many
  /// transactions of the month it has.
  static String removeText(int available, int transactions) => [
    if (available > 0)
      'Les ${formatCents(available)} disponibles retournent dans « Reste à attribuer ».',
    if (available < 0)
      'Le dépassement de ${formatCents(-available)} sera retiré de « Reste à attribuer ».',
    if (transactions == 1)
      'Son opération de ce mois devra changer de catégorie.',
    if (transactions > 1)
      'Ses $transactions opérations de ce mois devront changer de catégorie.',
    'L’objectif et la note sont supprimés.',
  ].join(' ');

  static const detail = 'Détail du disponible';
  static const available = 'Disponible';
  static const noGoalHint =
      'Un objectif indique combien attribuer chaque mois.';
  static const history = '6 derniers mois';
  static const assigned = 'Attribué';
  static const spent = 'Dépensé';

  static String historyNote(int spent, int assigned) => spent > 0
      ? 'En moyenne, ${formatCents(spent)} dépensés et ${formatCents(assigned)} attribués par mois.'
      : 'Aucune dépense en six mois — ${formatCents(assigned)} mis de côté par mois en moyenne.';

  static String historyLabel(Month first, Month last, String note) =>
      'Attribué et dépensé par mois, de ${monthName(first)} à ${monthName(last)}. $note';

  static const monthActivity = 'Activité du mois';
  static const add = 'Ajouter';
  static const noActivity = 'Aucune dépense dans cette catégorie ce mois-ci.';
  static String pending(String account) =>
      'En attente de validation · $account';
  static const note = 'Note';
  static const noteHint = 'À quoi sert cet argent, rappels…';

  static const backToBudget = 'Budget';
  static const thisMonth = 'Ce mois-ci';
  static const threeMonths = '3 mois';
  static const twelveMonths = '12 mois';
  static const period = 'Période';
  static String count(int n) => n > 1 ? '$n opérations' : '$n opération';
  static const addTransaction = 'Ajouter une opération';
  static const noTransactions =
      'Aucune opération dans cette catégorie sur cette période.';
  static const date = 'Date';
  static const payee = 'Tiers';
  static const account = 'Compte';
  static const memo = 'Note';
  static const amount = 'Montant';
  static const toReview = 'À valider';
  static String previous(String name) => 'Catégorie précédente : $name';
  static String next(String name) => 'Catégorie suivante : $name';

  static const repeat = 'Recommencer une fois atteint';
  static const repeatSub = 'Pour une dépense qui revient chaque année';
  static const snooze = 'Mettre en pause ce mois-ci';
  static String snoozeSub(Month next) =>
      'Ne plus rien demander avant ${monthName(next)} ${next.year}';
  static const snoozed = 'En pause : rien n’est demandé ce mois-ci.';

  static const nothingOver = 'Aucune catégorie n’est dépassée ce mois-ci.';

  static const fillGoal = 'Compléter l’objectif';
  static const likeLastMonth = 'Comme le mois dernier';
  static const averageSpent = 'Dépense moyenne';
  static const typeOperator =
      ' · tapez + − * / dans le champ pour changer d’opération';
  static const eraseDigit = 'Effacer le dernier chiffre';
  static const comma = 'Virgule';
  static const opAdd = 'Ajouter';
  static const opAddHint = 'Montant à ajouter';
  static const opTake = 'Reprendre';
  static const opTakeHint = 'Montant à reprendre';
  static const opTimes = 'Multiplier';
  static const opTimesHint = 'Multiplier l’attribué par';
  static const opDivide = 'Diviser';
  static const opDivideHint = 'Diviser l’attribué par';
  static const assignedCalc = 'Attribué :';
  static String assignTo(String name) => 'Attribuer à $name';
  static const toAssign = 'Reste à attribuer';
  static String availableIn(String name) => 'Disponible · $name';
  static const enterAmount = 'Saisir un montant';
  static const assign = 'Attribuer';
  static String assignOrTake(int delta) =>
      '${delta > 0 ? assign : opTake} ${formatCents(delta.abs())}';
  static String moveSide(String field, String? name) =>
      '$field : ${name ?? 'à choisir'}';
  static const currentMonthSuffix = ' · mois en cours';
  static const chooseCategory = 'Choisir une catégorie';
  static String readError(Object error) =>
      'Le budget n’a pas pu être lu : $error';
  static const pickMonth = 'Choisir un mois';
  static const reviewOps = 'Opérations à valider';
  static const noCategories =
      'Aucune catégorie pour l’instant. Créez-les dans les réglages.';
  static const noMatch = 'Aucune catégorie ne correspond à ce filtre.';
  static const addCategory = 'Ajouter une catégorie';
  static const fix = 'Corriger';
  static const filterAll = 'Toutes';
  static const filterUnder = 'À compléter';
  static const filterOver = 'Dépassées';
  static const filterBalance = 'Avec solde';
  static const filter = 'Filtrer les catégories';
  static String assignMoneyTo(String name) => 'Attribuer de l’argent à $name';
  static const previousMonth = 'Mois précédent';
  static const nextMonth = 'Mois suivant';
  static const nothingToUndo = 'Rien à annuler';
  static String undo(String label) => 'Annuler : $label';
  static const category = 'Catégorie';
  static const activity = 'Activité';
  static const selectHint = 'Sélectionnez une catégorie pour voir son détail.';
  static String carryFrom(String month) => 'Report de $month';
  static const monthIncome = 'Revenus du mois';
  static const availableInCategories = 'Disponible dans les catégories';
  static const closeDetail = 'Fermer le détail de la catégorie';
  static const assignedThisMonth = 'Attribué ce mois-ci';
  static const goal = 'Objectif';
  static const seeAll = 'Tout voir';
  static const noSpending = 'Aucune dépense ce mois-ci.';
  static const cover = 'Couvrir';
  static const move = 'Déplacer';
  static const missing = 'Catégorie introuvable';
  static const returnToBudget = 'Retour au budget';
  static const summary = 'Résumé de la catégorie';
  static const categoryOps = 'Opérations de la catégorie';
  static const goalMonthly = 'Chaque mois';
  static const goalMonthlyHint = 'Un montant fixe tous les mois';
  static const goalMonthlyAmount = 'Montant par mois';
  static const goalYearly = 'Chaque année';
  static const goalYearlyHint = 'Une facture qui tombe une fois par an';
  static const goalYearlyAmount = 'Montant par an';
  static const goalTarget = 'Montant à une date';
  static const goalTargetHint = 'Épargner pour une échéance';
  static const goalTargetAmount = 'Montant à atteindre';
  static const goalReserve = 'Réserve à garder';
  static const goalReserveHint = 'Remonter jusqu’à un niveau';
  static const edit = 'Modifier';
  static const addGoal = 'Ajouter un objectif';
  static const deleteGoal = 'Supprimer l’objectif';
  static const deleteGoalTitle = 'Supprimer cet objectif ?';
  static String deleteGoalText(String name) =>
      'L’argent déjà attribué à $name y reste. '
      'La catégorie ne demandera plus rien chaque mois.';
  static const goalHint =
      'Le budget vous indiquera quoi attribuer chaque mois.';
  static String goalBehind(int missing) =>
      'Attribuez ${formatCents(missing)} ce mois-ci pour tenir le rythme.';
  static const goalMet = 'Objectif tenu. Rien de plus à attribuer ce mois-ci.';
  static String goalOf(String name) => 'Objectif · $name';
  static const goalType = 'Type d’objectif';
  static const due = 'Échéance';
  static const endOfMonth = 'la fin du mois';
  static String dueDay(int day) => 'le ${dayOfMonth(day)}';
  static const otherDay = 'Autre jour';
  static const dayOfMonthLabel = 'Jour du mois';
  static const nextDue = 'Prochaine échéance';
  static const reachBy = 'À atteindre pour';
  static const dueEarlier = 'Échéance plus tôt';
  static const dueLater = 'Échéance plus tard';
  static const goalAmountNeeded =
      'Saisissez un montant pour définir l’objectif';
  static const moveFrom = 'Déplacer depuis';
  static const moveTo = 'Déplacer vers';
  static const notAssigned = 'Argent pas encore attribué';
  static String onlyMovable(int amount) =>
      'Il n’y a que ${formatCents(amount)} à déplacer.';
  static const all = 'Tout';
  static const moveTitle = 'Déplacer de l’argent';
  static const moveFromField = 'De';
  static const moveToField = 'Vers';
  static const swap = 'Inverser le sens';
  static const moveAmount = 'Montant à déplacer';
  static const pickDestination = 'Choisir la destination';
  static String moveAction(int amount) => 'Déplacer ${formatCents(amount)}';
  static const choose = 'Choisir…';
  static const coverTitle = 'Couvrir un dépassement';
  static String overspentBy(String name, int amount) =>
      '$name : dépassement de ${formatCents(amount)}';
  static const nothingLeft = 'Il ne reste d’argent nulle part ce mois-ci.';
  static const takeFrom = 'Prenez ce montant là où il reste de l’argent.';
  static String coversAll(int rest) =>
      'Couvre tout, il restera ${formatCents(rest)}';
  static String coversPart(int amount) =>
      'Couvre ${formatCents(amount)} seulement';
  static String alreadyTaken(int count) =>
      'Déjà ${count > 1 ? 'retirées' : 'retirée'} du reste à attribuer';
}

/// The strings of the import of a bank file.
abstract final class ImportLabels {
  static const title = 'Importer un fichier';
  static const exit = 'Retour aux comptes';
  static const close = 'Fermer';
  static const steps = 'Étapes';
  static const cancel = 'Annuler';
  static const back = 'Retour';
  static const proceed = 'Continuer';
  static const seePreview = 'Voir l’aperçu';
  static const importShort = 'Importer';
  static const busyShort = 'Import…';
  static const busy = 'Import en cours…';

  /// The name of each step, short in the header and long under it.
  static const stepFile = ('Fichier', 'Choisir le fichier');
  static const stepColumns = ('Colonnes', 'Associer les colonnes');
  static const stepDates = ('Format des dates', 'Régler le format des dates');
  static const stepPreview = ('Aperçu', 'Vérifier avant d’importer');
  static const stepDone = ('Terminé', 'Terminé');

  static String stepLine(int step, int steps, String name) =>
      'Étape $step sur $steps · $name';

  static const dropTitle = 'Déposez un fichier bancaire ici';
  static const pickTitle = 'Choisissez un fichier bancaire';
  static const dropText =
      'CSV, OFX, QFX ou QIF, exporté depuis le site de votre banque.';
  static const statementFiles = 'Relevés bancaires';
  static const browse = 'Parcourir';
  static const browseDesktop = 'Parcourir…';
  static const removeFile = 'Retirer le fichier';
  static const unreadableFile = 'Ce fichier ne peut pas être lu.';
  static const notStatement =
      'Ce n’est pas un relevé bancaire : déposez un fichier CSV, OFX, QFX '
      'ou QIF.';
  static const noLines =
      'Aucune ligne trouvée dans ce fichier. Vérifiez le type de fichier '
      'choisi.';

  static const fileType = 'Type de fichier';
  static const structuredFormats = 'OFX · QFX';
  static const structuredHelp = 'Fichiers structurés : rien à associer.';
  static const qifHelp = 'Les dates peuvent demander un format.';
  static const csvHelp =
      'Vous associez les colonnes une fois, puis vous enregistrez le modèle.';
  static const importInto = 'Importer dans';
  static String synced(String bank) => '$bank · déjà synchronisé';
  static const manual = 'Saisie manuelle';

  static const noAccount = 'Aucun compte où importer';
  static const noAccountText =
      'Un fichier bancaire s’importe dans un compte du budget. Ajoutez-en '
      'un, puis revenez ici.';
  static const addAccount = 'Ajouter un compte';

  static const detected = 'Détecté dans le fichier';
  static const change = 'Modifier';
  static const readingTitle = 'Lecture du fichier';
  static const separatorTitle = 'Séparateur des colonnes';
  static String separator(String name) => 'Séparateur : $name';
  static const separators = {
    ';': 'point-virgule',
    ',': 'virgule',
    '\t': 'tabulation',
  };
  static const encodingTitle = 'Encodage du fichier';
  static String encoding(String name) => 'Encodage : $name';
  static const encodings = {
    StatementEncoding.utf8: 'UTF-8',
    StatementEncoding.latin1: 'ISO-8859-1',
  };
  static const headerRow = 'La première ligne contient les titres';
  static const amounts = 'Montants';
  static const splitPhone = 'Deux colonnes';
  static const splitWide = 'Débit et crédit séparés';
  static const single = 'Une colonne';
  static const fileColumns = 'Colonnes du fichier';
  static const columnContent = 'Contenu de la colonne';
  static String column(Object name) => 'Colonne $name';
  static const emptyCell = '(vide)';
  static const fields = {
    CsvField.date: 'Date',
    CsvField.label: 'Libellé / tiers',
    CsvField.amount: 'Montant',
    CsvField.debit: 'Débit (sortie)',
    CsvField.credit: 'Crédit (entrée)',
    CsvField.memo: 'Note',
    CsvField.ignore: 'Ignorer',
  };
  static const needDate = 'la date';
  static const needLabel = 'le libellé';
  static const needSplit = 'le débit et le crédit';
  static const needAmount = 'le montant';
  static String missing(List<String> missing) =>
      'Il manque ${missing.join(', ')}. Associez ces colonnes pour continuer.';

  static const dateFormat = 'Format des dates';
  static const dateFormatOf = 'Format des dates du fichier';
  static const dateOrders = {
    DateOrder.dayFirst: 'JJ/MM/AAAA',
    DateOrder.monthFirst: 'MM/JJ/AAAA',
    DateOrder.yearFirst: 'AAAA-MM-JJ',
  };
  static String dateExample(String written, String read) =>
      'Exemple lu : $written → ${shortDate(read)}';
  static const datesUnread = 'Certaines dates ne se lisent pas avec ce format.';
  static const decimal = 'Séparateur décimal';
  static const decimalComma = 'Virgule (23,60)';
  static const decimalPoint = 'Point (23.60)';
  static const invert = 'Inverser le signe des montants';
  static const invertHint = 'Si la banque note les dépenses en positif.';
  static String savePreset(String name) =>
      'Enregistrer comme modèle pour $name';
  static String sample(int count) => count > 1
      ? 'Aperçu des $count premières lignes'
      : 'Aperçu de la première ligne';

  static const live = 'Aperçu en direct';
  static String liveText(int lines) =>
      '${lines > 1 ? '$lines lignes' : '$lines ligne'} · mis à jour à chaque '
      'réglage';
  static const number = 'N°';
  static const date = 'Date';
  static const bankLabel = 'Libellé bancaire';
  static const payee = 'Tiers';
  static const amount = 'Montant';
  static const state = 'État';

  static const misread =
      'Des lignes sont illisibles avec ces réglages. Revenez à l’étape '
      'précédente pour corriger le format des dates ou le séparateur décimal.';
  static const importFailed =
      'L’import n’a pas pu être enregistré. Rien n’a été modifié.';
  static const outflows = 'Sorties';
  static const inflows = 'Entrées';
  static const dateUnread = 'Date illisible';
  static const amountUnread = 'Montant illisible';
  static const afterImport = 'Après l’import';
  static const toReview = 'Envoyer dans «\u00A0À valider\u00A0»';
  static const toReviewText =
      'Vous vérifiez chaque opération avant qu’elle compte dans le budget.';
  static const direct = 'Valider directement';
  static const directText =
      'Les opérations entrent tout de suite dans le budget, avec les '
      'catégories de vos règles.';

  static const summaryFile = 'Fichier';
  static const summaryType = 'Type';
  static const summaryLines = 'Lignes';
  static const summaryAccount = 'Compte';
  static const summaryReview = 'À valider';
  static const summaryDirect = 'Validation directe';
  static const nextCsv =
      'Vous associez les colonnes du fichier aux champs d’une opération.';
  static const nextQif = 'Vous vérifiez le format des dates, puis l’aperçu.';
  static const nextStructured =
      'Ce format est structuré : vous passez directement à l’aperçu.';
  static const nextMap =
      'Vous vérifiez les lignes lues, les doublons et les lignes illisibles '
      'avant d’importer.';
  static const nextPreview =
      'Les doublons sont ignorés. Les opérations déjà saisies à la main sont '
      'fusionnées plutôt que dupliquées.';

  static const openReview = 'Ouvrir «\u00A0À valider\u00A0»';
  static const seeBudget = 'Voir le budget';
  static const backToBudget = 'Retour au budget';
  static const seeAccount = 'Voir le compte';
  static const seeAccountWide = 'Voir les opérations du compte';
  static const another = 'Autre fichier';

  /// `9 lignes · 2 Ko`.
  static String fileMeta(int lines, int bytes) {
    final size = bytes < 1000
        ? '$bytes octets'
        : bytes < 1000000
        ? '${(bytes / 1000).round()} Ko'
        : '${(bytes / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Mo';
    return '${lines > 1 ? '$lines lignes' : '$lines ligne'} · $size';
  }

  static String action(int count) => switch (count) {
    0 => 'Rien à importer',
    1 => 'Importer 1 opération',
    _ => 'Importer $count opérations',
  };

  static String status(LineStatus status) => switch (status) {
    LineStatus.fresh => 'Nouvelle',
    LineStatus.match => 'Correspond à une saisie',
    LineStatus.duplicate => 'Doublon',
    LineStatus.unreadable => 'Illisible',
  };

  /// What follows the count on a chip of the preview: `nouvelles`.
  static String statusCount(LineStatus status, int count) {
    final many = count > 1;
    return switch (status) {
      LineStatus.fresh => many ? 'nouvelles' : 'nouvelle',
      LineStatus.match =>
        '${many ? 'correspondent' : 'correspond'} à une saisie',
      LineStatus.duplicate => many ? 'doublons ignorés' : 'doublon ignoré',
      LineStatus.unreadable => many ? 'lignes illisibles' : 'ligne illisible',
    };
  }

  /// `Du 28 nov. au 15 déc. 2026`, from two `YYYY-MM-DD` dates.
  static String dateRange(String from, String to) {
    final year = to.substring(0, 4);
    if (from == to) return 'Le ${shortDate(to)} $year';
    final sameYear = from.startsWith(year);
    return 'Du ${shortDate(from)}${sameYear ? '' : ' ${from.substring(0, 4)}'} '
        'au ${shortDate(to)} $year';
  }

  static String linesRead(int count, {required int shown}) {
    final read = count > 1
        ? '$count lignes lues dans le fichier'
        : '$count ligne lue dans le fichier';
    return count > shown ? '$read, les $shown premières affichées.' : '$read.';
  }

  static String doneTitle(int added) => switch (added) {
    0 => 'Aucune opération ajoutée',
    1 => '1 opération ajoutée',
    _ => '$added opérations ajoutées',
  };

  static String doneText(
    ImportCounts counts, {
    required String account,
    required bool toReview,
    required bool presetSaved,
  }) {
    String plural(int n, String one, String many) => '$n ${n > 1 ? many : one}';
    return [
      if (counts.added > 0)
        'Dans $account${toReview ? ', en attente dans «\u00A0À valider\u00A0».' : ', déjà ${counts.added > 1 ? 'validées' : 'validée'}.'}',
      if (counts.merged > 0)
        '${plural(counts.merged, 'fusionnée', 'fusionnées')} avec votre saisie.',
      '${plural(counts.duplicates, 'doublon ignoré', 'doublons ignorés')}, '
          '${plural(counts.unreadable, 'ligne illisible', 'lignes illisibles')}.',
      if (presetSaved) 'Modèle de colonnes enregistré.',
    ].join(' ');
  }
}

/// Confirms what the transaction form just recorded.
String savedLabel(String payee, int amount, {required bool planned}) =>
    '${planned ? 'Opération planifiée' : 'Opération enregistrée'} · '
    '${payee.isEmpty ? 'Sans tiers' : payee} · ${formatCents(amount)}';

const _weekdays = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

/// The days of the week heading a calendar, Monday first.
const weekdayHeads = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];

/// As offered in the transaction form.
String repeatChoice(Repeat? every) => switch (every) {
  null => 'Jamais',
  Repeat.week => 'Chaque semaine',
  Repeat.twoWeeks => 'Toutes les 2 semaines',
  Repeat.month => 'Chaque mois',
  Repeat.quarter => 'Tous les 3 mois',
  Repeat.year => 'Chaque année',
};

/// As shown on a scheduled transaction.
String repeatLabel(Repeat? every) =>
    every == null ? 'Une seule fois' : repeatChoice(every);

/// `Chaque mois · le 5`: how often, and on which day.
String cadence(Repeat? every, DateTime next, int? day) {
  final on = switch (every) {
    Repeat.week || Repeat.twoWeeks => 'le ${_weekdays[next.weekday - 1]}',
    Repeat.month || Repeat.quarter => 'le ${dayOfMonth(day ?? next.day)}',
    Repeat.year || null => 'le ${dayMonth(next)}',
  };
  return '${repeatLabel(every)} · $on';
}

/// The strings of the scheduled transactions screen.
abstract final class Planned {
  static const tab = 'Planifiées';
  static const title = 'Opérations planifiées';
  static const add = 'Nouvelle opération planifiée';
  static const plan = 'Planifier une opération';
  static const formTitle = 'Opération planifiée';
  static const empty = 'Aucune opération planifiée.';
  static const none = 'Aucune opération planifiée';
  static const window = 'Solde · 30 prochains jours';
  static const windowShort = '30 jours';
  static const windowName = '30 prochains jours';
  static const inflow = 'Entrées';
  static const outflow = 'Sorties';
  static const net = 'Solde';
  static const enter = 'Saisir maintenant';
  static const skip = 'Passer cette fois';
  static const skipShort = 'Passer';
  static const edit = 'Modifier';
  static const delete = 'Supprimer';
  static const clear = 'Vider la sélection';
  static const selectAll = 'Tout sélectionner';
  static const back = 'Retour aux comptes';
  static const amount = 'Montant';
  static const next = 'Prochaine date';
  static const due = 'Échéance';
  static const payee = 'Tiers';
  static const category = 'Catégorie';
  static const account = 'Compte';
  static const repeat = 'Répétition';
  static const onDue = 'À l’échéance';
  static const onDueValue = 'Saisie automatique, non pointée';
  static const later = 'Prochaines échéances';
  static const detail = 'Détail de l’opération planifiée';
  static const entered = 'Saisie';
  static const skipped = 'Passée une fois';
  static const thisWeek = 'Cette semaine';
  static const farOff = 'Plus tard';
  static const calendar = 'Calendrier';
  static const currentMonth = 'Mois en cours';
  static const previousMonth = 'Mois précédent avec des opérations';
  static const fold = 'Réduire';
  static const upcoming = 'À venir';
  static const seeAll = 'Tout voir';
  static const future = 'Une date à venir enregistre une opération planifiée.';
  static const repeatHint = 'La suivante est créée automatiquement';
  static const deleteTitle = 'Supprimer cette opération ?';
  static const noPayee = 'Sans tiers';
  static const transfer = 'Virement';
  static const toAssign = 'À attribuer';
  static const noCategory = 'Sans catégorie';

  static String undo(String label) => 'Annuler\u00A0: $label';

  static String weekOf(DateTime first) => 'Semaine du ${dayMonth(first)}';

  static String count(int count, DateTime until) => switch (count) {
    0 => 'Aucune opération prévue d’ici le ${dayMonth(until)}',
    1 => '1 opération prévue d’ici le ${dayMonth(until)}',
    _ => '$count opérations prévues d’ici le ${dayMonth(until)}',
  };

  static String nextOn(DateTime date, int days) =>
      '${dayMonthYear(date)}${days > 1 ? ' · dans $days jours' : ''}';

  static String enteredOn(String account, DateTime next) =>
      'Saisie aujourd’hui sur $account, prochaine échéance le ${dayMonth(next)}';

  static String skippedTo(DateTime next) =>
      'Échéance passée, reportée au ${dayMonth(next)}';

  static String selected(int count) =>
      count > 1 ? '$count sélectionnées' : '1 sélectionnée';

  static String select(String payee) => 'Sélectionner $payee';

  static String nextOne(String payee, DateTime date) =>
      'Prochaine\u00A0: $payee, ${dayMonth(date)}';

  static String goTo(Month month) =>
      'Aller à ${monthName(month)} ${month.year}, prochain mois avec des opérations';

  static String more(int count) => count > 1 ? '+$count autres' : '+1 autre';

  static String moreLabel(int count, DateTime day) =>
      'Voir ${count > 1 ? '$count autres opérations' : '1 autre opération'} '
      'du ${dayMonth(day)}';

  static String foldLabel(DateTime day) =>
      'Réduire la journée du ${dayMonth(day)}';

  static String deleteText(String payee, int amount) =>
      '$payee · ${formatCents(amount)}. Elle ne sera plus créée automatiquement.';
}

/// `12,3 %`: a share with one decimal.
String percent1(double value) =>
    '${((value * 10).round() / 10).toStringAsFixed(1).replaceAll('.', ',')}\u00A0%';

/// `12 %`: a share rounded to the unit.
String percent0(double value) => '${value.round()}\u00A0%';

/// `+12,3 %` or `−4,0 %`.
String signedPercent(double value) {
  final sign = value > 0
      ? '+'
      : value < 0
      ? '\u2212'
      : '';
  return '$sign${percent1(value.abs())}';
}

String _plural(int n, String one, String many) => '$n ${n > 1 ? many : one}';

String _cap(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// `Déc.`: a month on a chart axis.
String monthAxis(Month month) => _cap(_shortMonthNames[month.month - 1]);

/// `décembre 2026`.
String monthYear(Month month) => '${monthName(month)} ${month.year}';

/// `De septembre` or `D’octobre`.
String _fromMonth(Month month) {
  final name = monthName(month);
  return 'aeiouéèêh'.contains(name[0]) ? 'D’$name' : 'De $name';
}

/// The strings of the statistics screen.
abstract final class Stats {
  static const title = 'Statistiques';
  static const simple = 'Vue simple';
  static const advanced = 'Vue avancée';
  static const detail = 'Niveau de détail';
  static const export = 'Exporter en CSV';
  static const exportView = 'Exporter cette vue en CSV';
  static const exportFailed = 'L’export n’a pas pu être enregistré';
  static const sections = 'Rubriques';
  static const section = 'Rubrique';
  static const filters = 'Filtres';
  static const period = 'Période';
  static const categories = 'Catégories';
  static const groups = 'Groupes';
  static const accounts = 'Comptes';
  static const allCategoriesShort = 'Toutes catégories';
  static const allAccountsShort = 'Tous comptes';
  static const allCategories = 'Toutes les catégories';
  static const allAccounts = 'Tous les comptes';
  static const thisMonth = 'Ce mois-ci';
  static const quarter = '3 derniers mois';
  static const year = 'Cette année';
  static const groupBy = 'Regrouper par';
  static const showTable = 'Voir en tableau';
  static const showChart = 'Voir le graphique';
  static const more = 'Voir le détail';
  static const hypotheses = 'Hypothèses';
  static const estimate = 'Estimation';
  static const others = 'Autres';
  static const total = 'Total';
  static const noCategory = 'Sans catégorie';
  static const noPayee = 'Sans tiers';
  static const today = 'Aujourd’hui';

  static String fileSaved(String file) => '$file enregistré';

  static String filterLabel(String what, String value) => '$what : $value';

  static String fromTo(Month from, Month to) =>
      '${_fromMonth(from)} à ${monthName(to)}';

  static String yearSince(Month first) => first.month == 1
      ? 'Depuis janvier'
      : 'Données depuis ${monthName(first)}';

  static String file(String section, Month month) =>
      'statistiques-$section-${month.key}.csv';

  // Simple view.
  static const now = 'Ce mois-ci';
  static const spent = 'Dépensé';
  static const income = 'Revenus';
  static const kept = 'Mis de côté';
  static const where = 'Où part l’argent ?';
  static const pace = 'Rythme du mois';
  static const held = 'Budget tenu ?';
  static const habits = 'Vos habitudes';
  static const fixedCharges = 'Charges fixes et abonnements';
  static const buffer = 'Matelas';
  static const worth = 'Patrimoine';
  static const goals = 'Objectifs';
  static const topPayeesNow = 'Vos cinq premiers tiers ce mois-ci';

  static String nowSay(String spent, String income) =>
      'Vous avez dépensé $spent sur $income de revenus.';

  static String spentVs(double change, int day, Month previous) =>
      '${percent0(change.abs())} ${change <= 0 ? 'de moins' : 'de plus'} '
      'qu’au ${dayOfMonth(day)} ${monthName(previous)}';

  static String noComparison(Month previous) =>
      'Rien à comparer en ${monthName(previous)}';

  static String incomeVs(int gap, String amount, Month previous) => gap == 0
      ? 'Comme en ${monthName(previous)}'
      : '$amount ${gap > 0 ? 'de plus' : 'de moins'} qu’en ${monthName(previous)}';

  static String keptShare(double share) =>
      '${percent0(share)} de vos revenus, à ce jour';

  static String topShare(String name, double share) =>
      '$name est votre premier poste : ${percent0(share)} de vos dépenses.';

  static const noSpending = 'Aucune dépense ce mois-ci.';

  static String paceSay(int day, int gap, String amount, Month previous) =>
      'Au ${dayOfMonth(day)}, vous avez dépensé $amount '
      '${gap <= 0 ? 'de moins' : 'de plus'} qu’en ${monthName(previous)} '
      'à la même date.';

  static String paceAria(int day, String now, String before, Month previous) =>
      'Dépenses cumulées jour par jour : $now au ${dayOfMonth(day)}, contre '
      '$before en ${monthName(previous)} à la même date';

  static String paceAlone(int day, String amount) =>
      'Au ${dayOfMonth(day)}, vous avez dépensé $amount. Le mois dernier '
      'servira de repère dès qu’il aura des dépenses.';

  static String todayMark(String amount) => 'Aujourd’hui : $amount';

  static String atDay(int day) => 'Au ${dayOfMonth(day)}';

  static const thisMonthLower = 'ce mois-ci';

  static String heldSay(int over, int count) => over == 0
      ? 'Toutes vos catégories sont dans les clous.'
      : '${_plural(count - over, 'catégorie', 'catégories')} sur $count dans les clous.';

  static String spentOf(String spent, String assigned) =>
      '$spent sur $assigned';

  static String overBy(String amount, List<String> who) =>
      'Dépassement de $amount (${who.join(', ')})';

  static String weekSay(int weekday, String amount) =>
      'Le ${_weekdays[weekday]} est votre jour le plus dépensier : $amount en '
      'moyenne, hors charges fixes.';

  static const noWeek = 'Pas encore de dépenses au quotidien à comparer.';

  static String payments(int count) =>
      _plural(count, 'opération', 'opérations');

  static String weekday(int weekday) => _cap(_weekdays[weekday]);

  static String weekdayShort(int weekday) =>
      '${_cap(_weekdays[weekday]).substring(0, 3)}.';

  static String weekdayAria(int weekday, String amount) =>
      '${_cap(_weekdays[weekday])} : $amount en moyenne';

  static const onAverage = 'en moyenne';

  static String fixedSay(String month, String year) =>
      '$month par mois, soit $year par an.';

  static const noFixed = 'Aucune opération récurrente planifiée.';

  static String chargeLine(String cadence, DateTime next, String? perMonth) =>
      '$cadence · prochaine échéance le ${dayMonth(next)}'
      '${perMonth == null ? '' : ' · soit $perMonth par mois'}';

  static String days(int days) => '$days ${days > 1 ? 'jours' : 'jour'}';

  static String bufferSay(int now, int? gap, Month? since) {
    final head = 'Vous avez ${days(now)} de dépenses d’avance';
    if (gap == null || since == null) return '$head.';
    return '$head, ${gap.abs()} ${gap >= 0 ? 'de plus' : 'de moins'} '
        'qu’en ${monthName(since)}.';
  }

  static const noBuffer =
      'Pas encore assez de dépenses pour mesurer votre avance.';

  static String worthSay(String change, int months) => months == 0
      ? 'Ce que vous possédez, moins ce que vous devez.'
      : 'Ce que vous possédez, moins ce que vous devez : $change en '
            '${months == 1 ? 'un mois' : '$months mois'}.';

  static String sparkAria(String from, String to, int months) =>
      'Évolution sur ${months == 1 ? 'un mois' : '$months mois'}, de $from à $to';

  static String goalsSay(int late, int count) => late == 0
      ? 'Tous vos objectifs sont dans les temps.'
      : '${_plural(late, 'objectif', 'objectifs')} sur $count '
            '${late > 1 ? 'arriveraient' : 'arriverait'} après leur échéance '
            'au rythme actuel.';

  static const noGoals = 'Aucun objectif d’épargne en cours.';

  static String reachedIn(Month month) =>
      'Au rythme actuel : atteint en ${monthYear(month)}';

  static const reached = 'Objectif atteint';
  static const noRate = 'Rien de versé ces trois derniers mois';

  static String lateBy(int months, Month due) =>
      '${_plural(months, 'mois', 'mois')} après l’échéance (${monthYear(due)})';

  // Advanced view.
  static const tabs = [
    ('Dépenses', 'Dépenses', 'Répartition, évolution, écarts'),
    ('Revenus', 'Revenus et épargne', 'Ce qu’il vous reste'),
    ('Patrimoine', 'Patrimoine', 'Actifs, dettes, comptes'),
    ('Projections', 'Projections', 'Fin de mois, trésorerie, objectifs'),
    ('Habitudes', 'Habitudes', 'Jours, semaine, tiers'),
  ];

  static const fileSections = [
    'depenses',
    'revenus',
    'patrimoine',
    'projections',
    'habitudes',
  ];

  static const breakdown = 'Répartition';
  static const changed = 'Ce qui a changé';
  static const category = 'Catégorie';
  static const group = 'Groupe';
  static const amount = 'Montant';
  static const share = 'Part';
  static const month = 'Mois';
  static const versusAverage = '/ moyenne';
  static const spentLower = 'dépensés';
  static String inProgressIf(String month, bool current) =>
      current ? '$month · en cours' : month;

  static String estimateIf(String label, bool estimate) =>
      estimate ? '$label · estimation' : label;

  static String monthAria(String month, String amount) => '$month : $amount';

  static String monthAxisYear(Month month) =>
      '${monthAxis(month)} ${month.year}';

  static String breakdownSay(
    String total,
    String period,
    String top,
    String share,
  ) => '$total dépensés · $period. $top en tête avec $share.';

  static const closeFilter = 'Fermer le filtre';

  static const noMatch = 'Aucune dépense ne correspond à ces filtres.';

  static String monthsTitle(int count) => switch (count) {
    1 => 'Ce mois-ci',
    2 => 'Deux derniers mois',
    3 => 'Trois derniers mois',
    6 => 'Six derniers mois',
    _ => '$count derniers mois',
  };

  static String averageSay(String amount, Month current) =>
      'En moyenne $amount par mois. ${_cap(monthName(current))} est en cours.';

  static String average(String amount) => 'Moyenne $amount';

  static String changedSay(String name) =>
      '$name est le poste qui s’écarte le plus de vos habitudes.';

  static const nothingChanged =
      'Rien ne s’écarte nettement de vos habitudes ce mois-ci.';
  static const noHistory = 'Pas encore de mois précédent pour comparer.';

  static String changedLine(int gap, String amount, String usual) =>
      '$amount ${gap > 0 ? 'de plus' : 'de moins'} que d’habitude à cette '
      'date ($usual)';

  static const up = 'En hausse';
  static const down = 'En baisse';
  static const usual = 'D’habitude';
  static const gap = 'Écart';

  static const incomeTitle = 'Revenus et dépenses';
  static const noIncome = 'Aucun revenu ni aucune dépense sur la période.';
  static const noWorth = 'Aucun compte n’a encore de solde.';

  static String incomeSay(double share) =>
      'Sur la période, vous avez gardé ${percent1(share)} de vos revenus.';

  static const saved = 'Épargné';
  static const savingRate = 'Taux d’épargne';
  static const ofIncome = 'des revenus';
  static const perMonth = 'Par mois';
  static const expenses = 'Dépenses';
  static const incomeLower = 'revenus';
  static const expensesLower = 'dépenses';

  static String savedLower(double share) => 'épargné (${percent1(share)})';

  static String incomeAria(
    String month,
    String income,
    String spent,
    String saved,
  ) => '$month : revenus $income, dépenses $spent, épargné $saved';

  static const worthTitle = 'Actifs, dettes et patrimoine net';
  static const assets = 'Actifs';
  static const debts = 'Dettes';
  static const net = 'Net';
  static const netWorth = 'Patrimoine net';

  static String worthAdvancedSay(String net, String change, Month since) =>
      'Patrimoine net : $net, soit $change depuis ${monthName(since)}.';

  static String worthAria(
    String month,
    String assets,
    String debts,
    String net,
  ) => '$month : actifs $assets, dettes $debts, patrimoine net $net';

  static const accountShares = 'Part de chaque compte';

  static String accountsSay(String assets, String debts) =>
      'Actifs : $assets. Dettes : $debts.';

  static String accountShare(String type, bool asset) =>
      '$type · ${asset ? 'part des actifs' : 'part des dettes'}';

  static const account = 'Compte';
  static const balance = 'Solde';

  static const endOfMonth = 'Fin de mois';

  static String endSay(
    String expected,
    String low,
    String high,
    int gap,
    String amount,
  ) =>
      'Au rythme actuel, vous finirez le mois à $expected (entre $low et '
      '$high), soit $amount ${gap > 0 ? 'de plus' : 'de moins'} que ce qui est '
      'attribué.';

  static const spentSeries = 'Dépensé';
  static const range = 'Fourchette';
  static const rangeLower = 'fourchette';
  static const expectedLower = 'attendu';
  static const spentSingular = 'dépensé';

  static String assigned(String amount) => 'Attribué $amount';

  static String endAria(int last, String expected, String assigned) =>
      'Dépenses cumulées et estimation jusqu’au $last : $expected attendus, '
      'pour $assigned attribués';

  static String estimateAt(int day) => 'Au $day · estimation';

  static String between(String low, String high) => '$low à $high';

  static const atRisk = 'Catégories qui risquent de dépasser';
  static const alreadyOver = 'Déjà dépassée';
  static const over = 'Dépassée';
  static const watch = 'À surveiller';

  static String runsOutOn(int day) => 'Le $day';

  static String overspent(String amount) => 'Dépassement de $amount';

  static String leftAt(String left, String perDay) =>
      'Reste $left, à $perDay par jour';

  static const dailySpending = 'Dépenses variables par jour';
  static const dailySpendingLower = 'dépenses variables par jour';

  static String endNote(String fixed) =>
      'Charges fixes déjà payées : $fixed. Fourchette : ±\u00A020\u00A0% sur les '
      'jours restants.';

  static const day = 'Jour';
  static const estimateColumn = 'Estimation';

  static String decrease(String what) => 'Diminuer : $what';

  static String increase(String what) => 'Augmenter : $what';

  static const cash = 'Trésorerie sur 90 jours';

  static String cashSay(String account, String low, DateTime on) =>
      'Solde de $account, jour par jour. Point bas : $low le ${_longDay(on)}.';

  static const underAlert = 'Le solde passerait sous votre seuil d’alerte';
  static const aboveAlert = 'Le solde reste au-dessus de votre seuil d’alerte';
  static const alert = 'Seuil d’alerte';
  static const alertLower = 'seuil d’alerte';
  static const lowPoint = 'Point bas';
  static const lowPointLower = ' · point bas';
  static const balanceLower = 'solde';
  static const expectedBalance = 'solde estimé';
  static const expectedBalanceTitle = 'Solde estimé';

  static String alertAt(String amount) => 'Seuil d’alerte $amount';

  static String on(DateTime day) => 'Le ${_longDay(day)}';

  static String longDay(DateTime day) => _cap(_longDay(day));

  static String cashAria(String account, String low, DateTime on) =>
      'Solde estimé de $account sur 90 jours, point bas $low le ${_longDay(on)}';

  static String cashNote(List<String> payees, String account) {
    final shown = payees.take(4).join(', ');
    final rest = payees.length - 4;
    final list = payees.isEmpty
        ? 'aucune'
        : rest > 0
        ? '$shown et ${_plural(rest, 'autre', 'autres')}'
        : shown;
    return 'Opérations planifiées comptées : $list. Les dépenses variables '
        'sont toutes débitées de $account.';
  }

  static const noCash = 'Aucun compte de liquidités à projeter.';
  static const date = 'Date';
  static const movement = 'Mouvement';

  static const goalsDateSay =
      'Date d’arrivée de chaque objectif au versement mensuel actuel.';

  static String goalsStatus(int late) => switch (late) {
    0 => 'Tous vos objectifs sont dans les temps',
    1 => '1 objectif arriverait après son échéance',
    _ => '$late objectifs arriveraient après leur échéance',
  };

  static const goalReached = 'Atteint';
  static const never = 'Pas à ce rythme';

  static String goalLine(String left, String rate, Month? due) =>
      'Reste $left, à $rate par mois'
      '${due == null ? '' : ' · échéance : ${monthYear(due)}'}';

  static String withExtra(String extra, Month? when, int sooner) =>
      'Avec $extra de plus : ${when == null ? 'pas avant longtemps' : monthYear(when)}'
      '${sooner > 0 ? ', ${_plural(sooner, 'mois', 'mois')} plus tôt' : ''}';

  static String monthsLate(int months) =>
      '${_plural(months, 'mois', 'mois')} après l’échéance';

  static const onTime = 'Dans les temps';
  static const whatIf = 'Et si j’ajoutais, par mois et par objectif ?';
  static const whatIfLower = 'versement supplémentaire';
  static const rateNote = 'Versement actuel : moyenne des trois derniers mois.';
  static const goal = 'Objectif';
  static const reachedOn = 'Atteint en';
  static const left = 'Reste';

  static const bufferAhead = 'Matelas dans six mois';

  static String bufferAheadSay(int now) =>
      'Contre ${days(now)} aujourd’hui, si vous continuez à épargner au même '
      'rythme.';

  static String bufferAria(int now, int later) =>
      'Matelas : ${days(now)} aujourd’hui, ${days(later)} estimés dans six mois';

  static const netSaving = 'Épargne nette par mois';
  static const netSavingLower = 'épargne nette par mois';

  static String bufferNote(double slope) {
    final rounded = (slope.abs() * 10).round() / 10;
    final text = rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toString().replaceAll('.', ',');
    return 'Rythme récent : ${slope >= 0 ? '+' : '\u2212'}$text '
        '${rounded >= 2 ? 'jours' : 'jour'} par mois, ajusté selon l’épargne '
        'nette.';
  }

  static const expectedPlural = 'attendus';

  static const worthAhead = 'Patrimoine à douze mois';

  static String worthAheadSay(
    String expected,
    String low,
    String high,
    String? loans,
  ) =>
      'Dans douze mois : $expected (entre $low et $high).'
      '${loans == null ? '' : ' Prêts : encore $loans à rembourser.'}';

  static const seen = 'Constaté';
  static const seenLower = 'constaté';

  static String worthAheadAria(String expected) =>
      'Patrimoine net constaté puis estimé sur douze mois : $expected attendus';

  static const repay = 'Remboursement des prêts par mois';
  static const repayLower = 'remboursement des prêts';
  static const worthNote =
      'Épargne nette : moyenne des derniers mois. Fourchette : ±\u00A030\u00A0%.';
  static const worthColumn = 'Patrimoine';

  static const heat = 'Le mois, jour par jour';

  static String heatSay(int day, String amount, int empty) =>
      'Jour le plus chargé : le ${dayOfMonth(day)} ($amount). '
      '${_plural(empty, 'jour', 'jours')} sans dépense.';

  static const heatEmpty = 'Aucune dépense ce mois-ci pour l’instant.';
  static const weekHeads = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  static String heatRead(DateTime day, String? amount, int count) =>
      '${_cap(_weekdays[day.weekday - 1])} ${dayOfMonth(day.day)}'
      '${amount == null ? ' : à venir' : ' : $amount · ${payments(count)}'}';

  static String heatAria(DateTime day, String? amount) =>
      '${_cap(_weekdays[day.weekday - 1])} ${dayOfMonth(day.day)}'
      '${amount == null ? ', à venir' : ' : $amount'}';

  static String heatRow(DateTime day) =>
      '${weekdayShort(day.weekday - 1)} ${dayOfMonth(day.day)}';

  static const operations = 'Opérations';
  static const byWeekday = 'Selon le jour de la semaine';
  static const averageColumn = 'Moyenne';
  static const payeesTitle = 'Vos premiers tiers';
  static const payeesSay =
      'Sur six mois : nombre d’opérations, total et panier moyen.';
  static const payee = 'Tiers';
  static const count = 'Nombre';
  static const basket = 'Panier moyen';
  static const noPayees = 'Aucune dépense sur six mois.';
}

String _longDay(DateTime day) =>
    '${dayOfMonth(day.day)} ${_monthNames[day.month - 1]}';

const manageCategories = 'Ajouter ou réorganiser des catégories';

/// The version shown in the settings; kept equal to pubspec.yaml's by a test.
const appVersion = '1.0.0';

/// Where the source code of the app lives.
const sourceUrl = 'https://github.com/DataHearth/pecule';

/// Where each new version is published.
const releasesUrl = '$sourceUrl/releases';

String currencyLabel(Currency c) => switch (c) {
  Currency.eur => 'EUR — euro (€)',
  Currency.chf => 'CHF — franc suisse',
  Currency.gbp => 'GBP — livre sterling (£)',
  Currency.usd => r'USD — dollar américain ($)',
};

String numberStyleLabel(NumberStyle s) => switch (s) {
  NumberStyle.french => '1\u202F234,56',
  NumberStyle.german => '1.234,56',
  NumberStyle.english => '1,234.56',
};

/// The strings of the list of budgets.
abstract final class BudgetsLabels {
  static const title = 'Budgets';
  static const open = 'Ouvert sur cet appareil';

  /// `Ouvert aujourd’hui`, `Ouvert hier`, `Ouvert le 3 déc.`.
  static String openedOn(DateTime day, DateTime now) => switch (daysBetween(
    day,
    now,
  )) {
    0 => 'Ouvert aujourd’hui',
    1 => 'Ouvert hier',
    _ =>
      'Ouvert le ${day.year == now.year ? dayMonth(day) : dayMonthYear(day)}',
  };
  static const create = 'Nouveau budget';
  static const createText = 'Partir de zéro ou importer un fichier';
  static const change = 'Changer de budget';
  static const card = 'Changer de budget ou en créer un';

  static String broken(String name) => '«\u00A0$name\u00A0» ne s’ouvre pas';
  static const brokenText =
      'Son fichier est absent ou illisible sur cet appareil. S’il a des '
      'copies automatiques, elles sont toujours là\u00A0: créez un budget, '
      'puis restaurez-en une depuis les réglages.';

  static const deviceBroken = 'Les réglages de cet appareil sont illisibles';
  static const deviceBrokenText =
      'Vos budgets ne sont pas touchés. Relancez d’abord l’application. Si '
      'rien ne change, repartez de réglages neufs\u00A0: vos budgets seront '
      'retrouvés, mais le thème, le code de verrouillage et le chiffrement '
      'des sauvegardes seront à choisir de nouveau.';
  static const deviceReset = 'Repartir de réglages neufs';
}

/// The strings of the settings.
abstract final class Prefs {
  static const appName = 'Pécule';
  static const title = 'Réglages';
  static const more = 'Plus';
  static const backHome = 'Retour à Plus';
  static const backFrom = 'Retour à l’écran précédent';
  static const sections = 'Rubriques des réglages';
  static const footer = 'Pécule $appVersion';
  static const untitled = 'Budget sans nom';
  static const searchShort = 'Rechercher…';
  static const budgetsHere = 'Budgets sur cet appareil';
  static const budgetOpen = 'Ouvert';
  static const budgetSettings = 'Réglages du budget';
  static const closeBudgets = 'Fermer le menu des budgets';
  static String switchBudget(String name) =>
      'Budget ouvert\u00A0: $name. Changer de budget';
  static const onlyHere = 'Sur cet appareil uniquement';
  static const notYet = 'Pas encore disponible';
  static const close = 'Fermer';
  static const cancel = 'Annuler';
  static String undo(String label) => 'Annuler\u00A0: $label';

  static const review = 'À valider';
  static String reviewDesc(int count) => switch (count) {
    0 => 'Rien à valider',
    1 => 'Ligne bancaire en attente de validation',
    _ => 'Lignes bancaires en attente de validation',
  };
  static const scheduled = 'Planifiées';
  static String scheduledDesc(String? payee, DateTime? next) => next == null
      ? 'Rien de planifié'
      : 'Prochaine\u00A0: ${payee == null || payee.isEmpty ? 'une opération' : payee} le ${dayMonth(next)}';
  static const bank = 'Synchro bancaire';
  static const importFile = 'Importer un fichier';
  static const importFileDesc = 'CSV, OFX, QFX ou QIF';

  static const budget = 'Budget';
  static const budgetSummary = 'Nom, devise et formats';
  static const devices = 'Appareils et synchro';
  static const language = 'Langue et formats';
  static const languageSummary = 'Français · formats régionaux';
  static const categories = 'Catégories';
  static String categoriesSummary(int groups, int categories) =>
      '${_plural(groups, 'groupe', 'groupes')} · '
      '${_plural(categories, 'catégorie', 'catégories')}';
  static const payees = 'Tiers et règles';
  static String payeesSummary(int payees, int rules) =>
      '$payees tiers · ${_plural(rules, 'règle', 'règles')}';
  static const display = 'Affichage';
  static const displaySummary = 'Thème, taille du texte, montants';
  static const security = 'Sécurité';
  static const securitySummary = 'Verrouillage et chiffrement';
  static const data = 'Import et export';
  static const dataSummary = 'Fichiers, sauvegardes, suppression';
  static const about = 'À propos';
  static const aboutSummary = 'Version $appVersion';

  static const name = 'Nom';
  static const nameHint = 'Par exemple Budget perso';
  static const nameLabel = 'Nom du budget';
  static const currency = 'Devise';
  static const currencyLabel = 'Devise';
  static const numbers = 'Format des nombres';
  static const numbersLabel = 'Format des nombres';
  static const weekStart = 'Premier jour de la semaine';
  static const monthStart = 'Début du mois budgétaire';
  static const upkeep = 'Entretien';
  static const exportBudget = 'Exporter le budget';
  static const exportBudgetDesc =
      'Opérations en CSV ou sauvegarde complète en JSON.';
  static const exportCta = 'Exporter';

  static const sync = 'Synchronisation';
  static const syncState = 'État';
  static const backups = 'Sauvegardes';
  static const lastBackup = 'Dernière sauvegarde';
  static const never = 'Jamais';
  static String backupWhen(DateTime at, DateTime today) {
    final time =
        '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    final sameDay =
        at.year == today.year && at.month == today.month && at.day == today.day;
    return sameDay ? 'Aujourd’hui à $time' : 'Le ${dayMonth(at)} à $time';
  }

  static const backupNow = 'Sauvegarder maintenant';
  static const backupNowDesc =
      'Enregistre une copie complète dans un fichier, sur cet appareil.';
  static const backupCta = 'Sauvegarder';
  static const backupRunning = 'Sauvegarde…';
  static const backupDone = 'Sauvegardé';
  static const backupFailed = 'La sauvegarde n’a pas pu être écrite';
  static const autoBackup = 'Sauvegardes automatiques';
  static const autoBackupDesc =
      'Une copie à l’ouverture de l’application, selon la fréquence choisie. '
      'Les 14 dernières sont conservées sur cet appareil.';
  static const backupEvery = 'Fréquence';
  static String backupEveryLabel(BackupEvery every) => switch (every) {
    BackupEvery.day => 'Chaque jour',
    BackupEvery.week => 'Chaque semaine',
    BackupEvery.month => 'Chaque mois',
  };
  static const restore = 'Restaurer une sauvegarde';
  static const restoreDesc =
      'Remplace ce budget par une copie antérieure. Annulable ensuite.';
  static const restoreDevices =
      'Vos autres appareils suivent à la prochaine synchro.';
  static const restoreCta = 'Restaurer';
  static const restorePick = 'Choisir une sauvegarde';
  static String restoreFrom(String? budget) => switch (budget) {
    null => 'D’un budget supprimé',
    '' => untitled,
    final name => 'De «\u00A0$name\u00A0»',
  };
  static const restoreOther = 'Autre fichier…';
  static const restoreOtherDesc = 'Une sauvegarde enregistrée ailleurs';
  static const restoreNone = 'Aucune copie sur cet appareil pour l’instant.';
  static String restoreTitle(String file) => 'Restaurer $file\u00A0?';
  static const restoreText =
      'Le budget reprend exactement l’état de cette copie. Ce que vous avez '
      'fait depuis disparaît, mais « Annuler » le rétablit.';
  static const restoreConfirm = 'Restaurer';
  static const restoreBad = 'Ce fichier n’est pas une sauvegarde de Pécule.';
  static const restoreDamaged =
      'Ce fichier de sauvegarde est abîmé ou incomplet.';
  static const restoreNewer =
      'Cette sauvegarde vient d’une version plus récente de Pécule.';
  static String backupProblem(BackupProblem problem) => switch (problem) {
    BackupProblem.unknown => restoreBad,
    BackupProblem.damaged => restoreDamaged,
    BackupProblem.newer => restoreNewer,
  };
  static const restoreSealed = 'Sauvegarde chiffrée';
  static const restoreSealedText =
      'Saisissez le mot de passe choisi pour chiffrer cette sauvegarde.';
  static const restoreOpen = 'Déchiffrer';
  static const wrongPassword = 'Mot de passe incorrect.';
  static const restored = 'Sauvegarde restaurée';

  static const appLanguage = 'Langue de l’application';
  static const french = 'Français';
  static const frenchDesc = 'Langue d’origine';
  static const frenchOnly =
      'Pécule n’existe qu’en français pour l’instant : les traductions '
      'viendront avec la contribution d’autres langues.';
  static const regional = 'Formats régionaux';
  static const regionalNote =
      'Montants et calendriers, dans toute l’application.';

  static const addGroup = 'Groupe';
  static const addCategory = 'Catégorie';
  static String addAria(String what) => 'Ajouter\u00A0: $what';
  static const newGroup = 'Nouveau groupe';
  static const newCategory = 'Nouvelle catégorie';
  static const groupName = 'Nom du groupe';
  static const categoryName = 'Nom de la catégorie';
  static const firstGroup =
      'Commencez par un groupe, par exemple «\u00A0Charges fixes\u00A0», puis '
      'ajoutez-y vos catégories.';
  static const dragTouch =
      'Maintenez une poignée et faites glisser pour réordonner.';
  static const dragPointer =
      'Faites glisser une poignée pour réordonner. Cliquez sur un nom pour '
      'le renommer.';
  static const emptyGroup = 'Aucune catégorie dans ce groupe pour l’instant.';
  static String addIn(String group) => 'Ajouter une catégorie dans $group';
  static String moveAria(String category) =>
      'Déplacer $category dans un autre groupe';
  static String moveTitle(String category) => 'Déplacer $category';
  static String hideAria(String category) => 'Masquer $category';
  static String deleteAria(String what) => 'Supprimer $what';
  static String deleteGroupAria(String group) => 'Supprimer le groupe $group';
  static String reorderAria(String what) => 'Réordonner $what';
  static const hidden = 'Masquées';
  static const show = 'Afficher';
  static String showAria(String category) => 'Afficher $category';
  static const hiddenNote =
      'Les catégories masquées gardent leur historique et n’apparaissent plus '
      'dans le budget ni dans les listes de choix.';
  static String deleteTitle(String what) => 'Supprimer $what\u00A0?';
  static const deleteCategoryText =
      'Ce qui lui est attribué revient dans «\u00A0Reste à attribuer\u00A0». '
      'Ses opérations restent sur leurs comptes, sans catégorie.';
  static String deleteGroupText(int count) => switch (count) {
    0 => 'Ce groupe ne contient aucune catégorie.',
    1 =>
      'Sa catégorie est supprimée avec lui. Ce qui lui est attribué revient '
          'dans «\u00A0Reste à attribuer\u00A0».',
    _ =>
      'Ses $count catégories sont supprimées avec lui. Ce qui leur est '
          'attribué revient dans «\u00A0Reste à attribuer\u00A0».',
  };

  static const searchPayee = 'Rechercher un tiers';
  static String mergeCount(int count) => 'Fusionner $count tiers';
  static String selectPayee(String name) => 'Sélectionner $name';
  static const noMatch = 'Aucun tiers ne correspond à cette recherche.';
  static const clearSearch = 'Effacer la recherche';
  static const noPayees =
      'Aucun tiers pour l’instant : ils viennent des opérations que vous '
      'saisissez ou importez.';
  static const rulesNote =
      'Une règle reconnaît une ligne bancaire dès son arrivée : elle la '
      'classe, et lui donne le nom du tiers si vous l’avez renommé. La ligne '
      'reste à valider de votre côté.';
  static const noDefault = 'Sans catégorie par défaut';
  static const noRule = 'sans règle';
  static String rulesCount(int count) => _plural(count, 'règle', 'règles');
  static String ruleKind(RuleKind kind) => switch (kind) {
    RuleKind.contains => 'contient',
    RuleKind.startsWith => 'commence par',
    RuleKind.endsWith => 'finit par',
    RuleKind.equals => 'est exactement',
    RuleKind.regex => 'correspond à l’expression',
  };
  static String ruleText(RuleKind kind, String pattern) =>
      'libellé ${ruleKind(kind)} «\u00A0$pattern\u00A0»';
  static String ruleOn(String account) => 'sur $account';
  static String ruleAmount(String? min, String? max) => switch ((min, max)) {
    (final min?, final max?) => 'montant de $min à $max',
    (final min?, null) => 'montant d’au moins $min',
    (null, final max?) => 'montant d’au plus $max',
    _ => '',
  };
  static const noRules =
      'Aucune règle : rien ne reconnaît encore les lignes de ce tiers.';
  static const addRule = 'Ajouter une règle';
  static String editRule(String rule) => 'Modifier la règle $rule';
  static const newRule = 'Nouvelle règle';
  static const changeRule = 'Modifier la règle';
  static const ruleWhen = 'Quand le libellé bancaire';
  static const rulePattern = 'Texte';
  static const ruleExpression = 'Expression régulière';
  static const patternHint = 'Par exemple CARREFOUR';
  static const expressionHint = 'Par exemple ^CB CARREFOUR';
  static const badExpression = 'Cette expression n’est pas valide.';
  static const ruleAccount = 'Sur le compte';
  static const anyAccount = 'Tous les comptes';
  static const ruleMin = 'Montant d’au moins';
  static const ruleMax = 'Et d’au plus';
  static const optional = 'Facultatif';
  static const amountNote =
      'Le montant se compare sans son signe : 100 vaut pour une dépense '
      'comme pour une rentrée.';
  static const badBounds = 'Le minimum dépasse le maximum.';
  static const badAmount = 'Montant illisible.';
  static String ruleCatches(int count) => count == 0
      ? 'N’attrape encore aucune ligne bancaire du budget.'
      : 'Attrape ${_plural(count, 'ligne bancaire', 'lignes bancaires')} du '
            'budget, par exemple :';
  static const save = 'Enregistrer';
  static const deleteRule = 'Supprimer la règle';
  static String opsShort(int count) => '$count op.';
  static String ops(int count) => _plural(count, 'opération', 'opérations');
  static const autoCategory = 'Catégorisation automatique';
  static const fileUnder = 'Alors classer dans';
  static const suggest = 'Proposer ce tiers à la saisie';
  static const suggestDesc =
      'Suggéré quand vous saisissez une nouvelle opération.';
  static const mergeWith = 'Fusionner avec un autre tiers';
  static const delete = 'Supprimer';
  static String mergeTitle(String name) =>
      'Fusionner «\u00A0$name\u00A0» avec…';
  static const mergeText =
      'Ses opérations et sa règle passent au tiers que vous choisissez.';
  static String mergeManyTitle(int count) => 'Fusionner $count tiers';
  static const mergeManyText =
      'Choisissez le nom à garder. Les autres disparaissent et leurs '
      'opérations sont regroupées.';
  static String deletePayeeTitle(String name) =>
      'Supprimer «\u00A0$name\u00A0»\u00A0?';
  static String deletePayeeText(int count) => switch (count) {
    0 =>
      'Aucune opération ne porte ce tiers\u00A0: il disparaît avec ses '
          'réglages.',
    1 =>
      'Son opération garde son montant et sa catégorie, mais perd le tiers '
          'et sa règle.',
    _ =>
      'Ses opérations ($count) gardent leur montant et leur catégorie, mais '
          'perdent le tiers et sa règle.',
  };
  static const ruleReason = 'Catégorie issue de votre règle';

  static const appearance = 'Apparence';
  static const theme = 'Thème';
  static const themeDesc = 'Système suit le thème de l’appareil.';
  static String themeLabel(ThemeChoice t) => switch (t) {
    ThemeChoice.system => 'Système',
    ThemeChoice.light => 'Clair',
    ThemeChoice.dark => 'Sombre',
  };
  static const accent = 'Couleur d’accent';
  static const accentDesc =
      'Boutons, liens et sélections. Les couleurs de statut ne changent pas.';
  static const textSize = 'Taille du texte';
  static const textSizes = ['Petite', 'Normale', 'Grande'];
  static const density = 'Densité';
  static const densityDesc =
      'Le mode compact affiche plus de lignes sur un grand écran.';
  static const densities = ['Confortable', 'Compacte'];
  static const amounts = 'Montants';
  static const hideDefault = 'Masquer les montants par défaut';
  static const hideDefaultDesc =
      'Les chiffres restent floutés tant que vous n’appuyez pas sur l’œil.';
  static const bars = 'Barres de progression dans le budget';
  static const barsDesc = 'Montrent où en est chaque catégorie.';
  static const startup = 'Démarrage';
  static const startScreen = 'Écran d’accueil';
  static String startLabel(StartScreen s) => switch (s) {
    StartScreen.budget => 'Budget',
    StartScreen.accounts => 'Comptes',
    StartScreen.review => 'À valider',
    StartScreen.reports => 'Statistiques',
  };

  static const locking = 'Verrouillage';
  static const lock = 'Verrouiller l’application';
  static const lockDesc =
      'Demande votre code avant d’afficher le moindre montant.';
  static const biometrics = 'Déverrouiller par biométrie';
  static const biometricsDesc = 'Empreinte ou visage, avec le code en secours.';
  static const biometricsReason = 'Pour ouvrir votre budget.';
  static const biometricsHint = 'Empreinte ou visage';
  static const biometricsFailed =
      'Biométrie non reconnue\u00A0: rien n’a changé';
  static const useCode = 'Utiliser le code';
  static const lockAfter = 'Verrouiller après';
  static const lockAfterDesc = 'Le temps passé hors de l’application.';
  static String lockAfterLabel(LockAfter a) => switch (a) {
    LockAfter.now => 'Aussitôt',
    LockAfter.minute => '1 min',
    LockAfter.five => '5 min',
    LockAfter.fifteen => '15 min',
  };
  static const hideInSwitcher =
      'Masquer le contenu dans le sélecteur d’applications';
  static String hideInSwitcherDesc({required bool blocksScreenshots}) =>
      'L’aperçu de Pécule y reste vide.'
      '${blocksScreenshots ? ' Sur cet appareil, cela empêche aussi de '
                'faire des captures d’écran dans Pécule.' : ''}';
  static const setCode = 'Choisir un code';
  static const setCodeText =
      'De 4 à 8 chiffres. Sans lui, plus moyen d’ouvrir l’application : '
      'gardez-le en tête.';
  static const code = 'Code';
  static const codeAgain = 'Le même code, encore';
  static const codeShort = 'Au moins 4 chiffres.';
  static const codeDiffers = 'Les deux codes diffèrent.';
  static const codeSave = 'Verrouiller avec ce code';
  static const removeCode = 'Retirer le verrouillage';
  static const removeCodeText = 'Saisissez votre code pour le retirer.';
  static const removeConfirm = 'Retirer';
  static const wrongCode = 'Code incorrect.';
  static const locked = 'Pécule est verrouillé';
  static const lockedText = 'Saisissez votre code pour continuer.';
  static const unlock = 'Déverrouiller';

  static const encryption = 'Chiffrement';
  static const encryptionNote =
      'Sans compte ni serveur, la sécurité tient à vos appareils.';
  static const encryptBackups = 'Chiffrer les sauvegardes';
  static const encryptBackupsDesc =
      'Les fichiers de sauvegarde sont illisibles sans leur mot de passe. '
      'L’export des opérations en CSV, lui, n’est jamais chiffré.';
  static const backupPassword = 'Mot de passe de sauvegarde';
  static const backupPasswordDesc =
      'Le changer ne vaut que pour les prochaines sauvegardes\u00A0: les '
      'précédentes gardent le leur.';
  static const backupPasswordCta = 'Changer';
  static const setPassword = 'Choisir un mot de passe';
  static const setPasswordText =
      'Il sera demandé pour restaurer une sauvegarde. Personne ne peut le '
      'retrouver\u00A0: si vous le perdez, les fichiers chiffrés avec lui '
      'sont illisibles pour toujours. Les sauvegardes déjà enregistrées '
      'restent comme elles sont.';
  static const password = 'Mot de passe';
  static const passwordAgain = 'Le même mot de passe, encore';
  static const passwordShort = 'Au moins 8 caractères.';
  static const passwordDiffers = 'Les deux mots de passe diffèrent.';
  static const passwordSave = 'Chiffrer avec ce mot de passe';
  static const stopEncrypting = 'Ne plus chiffrer les sauvegardes\u00A0?';
  static const stopEncryptingText =
      'Les prochaines sauvegardes seront lisibles par qui ouvre le fichier. '
      'Celles déjà chiffrées demanderont toujours leur mot de passe.';
  static const stopEncryptingConfirm = 'Ne plus chiffrer';

  static const importTitle = 'Importer';
  static const ynab = 'Budget YNAB';
  static const ynabDesc =
      'Comptes, catégories, attributions et historique, avec contrôle des '
      'soldes.';
  static const ynabCta = 'Reprendre';
  static const bankFile = 'Fichier bancaire';
  static const bankFileDesc =
      'CSV, OFX, QFX ou QIF téléchargé depuis votre banque.';
  static const importCta = 'Importer';
  static const exportTitle = 'Exporter';
  static const exportCsv = 'Opérations en CSV';
  static const exportCsvDesc = 'Toutes les opérations, une par ligne.';
  static const exportJson = 'Sauvegarde complète en JSON';
  static const exportJsonDesc =
      'Comptes, catégories, objectifs, règles et historique.';
  static const exportJsonSealed =
      '$exportJsonDesc Chiffrée avec votre mot de passe de sauvegarde.';
  static String exported(String file) => 'Enregistré\u00A0: $file';
  static const exportFailed = 'L’export n’a pas pu être enregistré';
  static const danger = 'Zone sensible';
  static const deleteBudget = 'Supprimer ce budget';
  static const deleteBudgetDesc =
      'Efface ses comptes, catégories et opérations de cet appareil.';
  static const deleteBudgetCta = 'Supprimer…';
  static String deleteBudgetTitle(String name) => 'Supprimer $name\u00A0?';
  static const deleteBudgetText =
      'Ses comptes, catégories et opérations sont effacés de cet '
      'appareil, avec l’historique qui permet d’annuler. Vos fichiers de '
      'sauvegarde ne sont pas touchés. Cette action est définitive.';
  static const deleteBudgetDevices =
      'Vos autres appareils gardent le budget ; celui-ci ne se '
      'synchronise plus avec eux.';
  static const deleteBudgetField = 'Saisissez le nom du budget pour confirmer';
  static const deleteBudgetConfirm = 'Supprimer le budget';
  static const csvHeader = [
    'Date',
    'Compte',
    'Tiers',
    'Catégorie',
    'Note',
    'Montant',
    'Pointée',
    'À valider',
  ];
  static const csvTitle = 'Opérations';
  static const yes = 'oui';
  static const no = 'non';
  static const inflow = 'À attribuer';
  static const transfer = 'Virement';

  static const version = 'Version';
  static const source = 'Code source';
  static const sourceDesc = 'Signalements et contributions bienvenus.';
  static const releases = 'Nouvelles versions';
  static const releasesDesc = 'Chaque version publiée, avec ce qui change.';
  static const openLink = 'Ouvrir';
  static const linkCopied = 'Rien n’a pu ouvrir ce lien\u00A0: il est copié';
  static String editValue(String label, String value) =>
      '$label\u00A0: $value. Modifier';
}

/// The parts the steps of an import or a takeover share.
abstract final class FlowLabels {
  static const summary = 'Récapitulatif';
  static const next = 'Ensuite';
  static String select(String label, String value) =>
      '$label\u00A0: $value. Changer';
}

/// `1 104`, with a narrow no-break space between thousands.
String thousands(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '\u202F');

String _count(int n, String one, String many) =>
    '${thousands(n)} ${n > 1 ? many : one}';

/// The strings of the takeover of a YNAB budget.
abstract final class Ynab {
  static const title = 'Reprendre depuis YNAB';
  static const wideTitle = 'Reprendre un budget YNAB';
  static const exit = 'Quitter la reprise';
  static const close = 'Fermer';
  static const cancel = 'Annuler';
  static const back = 'Retour';
  static const steps = ['Source', 'Contenu', 'Vérification', 'Terminé'];
  static const longSteps = [
    'Choisir la source',
    'Comptes et catégories',
    'Vérifier avant de reprendre',
    'Terminé',
  ];
  static String stepLine(int index) =>
      'Étape ${index + 1} sur ${steps.length} · ${longSteps[index]}';

  // Step 1.
  static const sourceTitle = 'D’où reprendre votre budget\u00A0?';
  static const sourceText =
      'Pécule ne fait que lire\u00A0: rien n’est modifié ni supprimé dans YNAB.';
  static const sourceGroup = 'Source de la reprise';
  static const fileSource = 'Fichier d’export';
  static const fileSourceText =
      'Le plus simple. Tout se passe hors ligne, sans rien connecter.';
  static const apiSource = 'Accès direct, avec un jeton';
  static const apiSourceText =
      'Le plus complet\u00A0: objectifs et opérations planifiées suivent aussi.';
  static const pickFile = 'Choisir l’archive exportée de YNAB';
  static const pickFileText =
      'L’archive .zip telle quelle, ou ses deux fichiers\u00A0: le plan et le '
      'registre.';
  static const removeFile = 'Retirer l’archive';
  static const fileTypes = 'Export YNAB';
  static String filesFound(int files, int bytes) {
    final size = bytes < 1000
        ? '$bytes octets'
        : bytes < 1000000
        ? '${(bytes / 1000).round()} Ko'
        : '${(bytes / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Mo';
    return '${_count(files, 'fichier reconnu', 'fichiers reconnus')} · $size';
  }

  static const plan = 'Plan';
  static const register = 'Registre';
  static String planFound(int months, int categories) =>
      '${_count(months, 'mois', 'mois')} · '
      '${_count(categories, 'catégorie', 'catégories')}';
  static String registerFound(int operations, int accounts) =>
      '${_count(operations, 'opération', 'opérations')} · '
      '${_count(accounts, 'compte', 'comptes')}';
  static String detected({
    required bool tabs,
    required bool decimalComma,
    required String dates,
  }) =>
      'Détecté\u00A0: colonnes séparées par des '
      '${tabs ? 'tabulations' : 'virgules'}, '
      '${decimalComma ? 'virgule' : 'point'} décimal'
      '${decimalComma ? 'e' : ''}, dates au format $dates.';
  static const howFile = 'Obtenir l’export';
  static const fileHow = [
    'Ouvrez YNAB dans un navigateur\u00A0: l’export n’existe pas dans ses '
        'applications mobiles.',
    'Cliquez sur le nom du plan, en haut à gauche, puis sur «\u00A0Export '
        'Plan\u00A0».',
    'Donnez ici l’archive téléchargée, telle quelle.',
  ];
  static const notYnab =
      'Ce fichier n’est pas un export de YNAB\u00A0: il n’a ni plan ni '
      'registre.';
  static const noRegister =
      'Il manque le registre, le fichier des opérations. Donnez l’archive '
      'entière, ou ses deux fichiers ensemble.';
  static const noPlan =
      'Il manque le plan, le fichier des catégories. Donnez l’archive '
      'entière, ou ses deux fichiers ensemble.';
  static const badArchive =
      'Cette archive ne s’ouvre pas. Téléchargez-la de nouveau depuis YNAB.';

  static const token = 'Jeton d’accès personnel';
  static const tokenField = 'Jeton d’accès personnel YNAB';
  static const tokenHint = 'Collez le jeton ici';
  static const readPlans = 'Lire mes plans';
  static const reread = 'Relire';
  static const reading = 'Lecture…';
  static String plansFound(int n) =>
      'Jeton valide · ${_count(n, 'plan trouvé', 'plans trouvés')}';
  static const planToTake = 'Plan à reprendre';
  static String modified(DateTime day) => 'Modifié le ${dayMonthYear(day)}';
  static const howToken = 'Créer le jeton';
  static const apiHow = [
    'Dans YNAB sur le web, ouvrez «\u00A0Account Settings\u00A0», puis '
        '«\u00A0Developer Settings\u00A0».',
    'Sous «\u00A0Personal Access Tokens\u00A0», créez un jeton avec '
        '«\u00A0New Token\u00A0». Un compte créé avec Google ou Apple doit '
        'd’abord se donner un mot de passe.',
    'Copiez-le aussitôt\u00A0: YNAB ne l’affiche en clair qu’une seule fois.',
  ];
  static const tokenNote =
      'Le jeton sert à une seule lecture, depuis cet appareil. Il n’est ni '
      'enregistré ni envoyé à vos autres appareils. Vous pouvez le révoquer '
      'dans YNAB dès la reprise terminée.';
  static const badToken =
      'YNAB refuse ce jeton. Vérifiez qu’il est copié en entier, ou créez-en '
      'un autre.';
  static const tooMany =
      'YNAB limite un jeton à 200 demandes par heure. Réessayez un peu plus '
      'tard.';
  static const notFound = 'Ce plan n’existe plus dans YNAB. Relisez vos plans.';
  static const unreachable =
      'YNAB ne répond pas. Vérifiez la connexion de cet appareil, puis '
      'réessayez.';
  static const noPlans = 'Ce compte YNAB n’a aucun plan à reprendre.';

  static const compareTitle = 'Ce que chaque source reprend';
  static const compareTable = 'Contenu repris selon la source';
  static const content = 'Contenu';
  static const file = 'Fichier';
  static const tokenShort = 'Jeton';
  static const carried = 'Repris';
  static const partly = 'Repris en partie';
  static const notCarried = 'Non repris';
  static const compareAccounts = 'Comptes, soldes et opérations';
  static const comparePayees = 'Tiers, notes, pointage';
  static const compareCategories =
      'Catégories, groupes, attributions de chaque mois';
  static const compareSplits = 'Ventilations';
  static const compareSplitsNote = 'Chaque part devient une opération';
  static const compareTypes = 'Type de chaque compte';
  static const compareTypesNote =
      'Absent du fichier\u00A0: à confirmer à l’étape suivante';
  static const compareHidden = 'Catégories masquées';
  static const compareHiddenNote = 'Le fichier ne dit pas lesquelles le sont';
  static const compareGoals = 'Objectifs';
  static const compareScheduled = 'Opérations planifiées';

  // Step 2.
  static const contentTitle = 'Voici ce qui a été lu';
  static String contentFromPlan(String plan) =>
      'Tout vient du plan «\u00A0$plan\u00A0». Décochez ce que vous ne voulez '
      'pas reprendre.';
  static const contentFromFile =
      'Tout vient des deux fichiers de l’archive. Décochez ce que vous ne '
      'voulez pas reprendre.';
  static const tileAccounts = ('compte', 'comptes');
  static const tileCategories = ('catégorie', 'catégories');
  static const tileOperations = ('opération', 'opérations');
  static const tileMonths = ('mois de budget', 'mois de budget');
  static const accounts = 'Comptes';
  static String accountsKept(int kept, int all) => '$kept sur $all repris';
  static String take(String name) => 'Reprendre $name';
  static const closed = 'Clôturé';
  static const tracking = 'Suivi';
  static String accountSub(int operations, {required bool tracking}) =>
      _count(operations, 'opération', 'opérations') +
      (tracking ? ' · hors budget' : '');
  static String typeOf(String name) => 'Type du compte $name';
  static const typeNote =
      'Le fichier ne dit pas de quel type est chaque compte\u00A0: il est '
      'déduit du nom et des opérations. Corrigez-le si besoin, surtout pour '
      'les cartes et les comptes de suivi.';
  static const categories = 'Catégories';
  static String categoriesHint(int groups, int categories) =>
      '${_count(groups, 'groupe', 'groupes')} · '
      '${_count(categories, 'catégorie', 'catégories')}';
  static const readyToAssign = 'Inflow: Ready to Assign';
  static const toAssign = 'Reste à attribuer';
  static const cardPayments = 'Credit Card Payments';
  static const cardPaymentsTo =
      'Pas repris\u00A0: la dépense à la carte est prise sur ses catégories';
  static String takeHidden(int n) =>
      'Reprendre ${n > 1 ? 'les $n catégories masquées' : 'la catégorie masquée'}';
  static String hiddenText(int n) => n > 1
      ? 'Elles arrivent masquées, avec leur historique.'
      : 'Elle arrive masquée, avec son historique.';
  static const words = 'Les mots changent, pas les données';
  static const wordPairs = [
    ('Payee', 'Tiers'),
    ('Memo', 'Note'),
    ('Cleared', 'Pointée'),
    ('Reconciled', 'Pointée'),
    ('Target', 'Objectif'),
    ('Ready to Assign', 'Reste à attribuer'),
  ];

  // Step 3.
  static const checkTitle = 'Vérifier avant de reprendre';
  static const checkText =
      'Les soldes calculés par Pécule sont comparés à ceux de YNAB, compte '
      'par compte.';
  static const history = 'Historique à reprendre';
  static const allHistory = 'Tout l’historique';
  static String allHistoryText(int months, String since) =>
      '${_count(months, 'mois', 'mois')}, depuis $since. Statistiques complètes '
      'dès le premier jour.';
  static String sinceYear(int year) => 'Depuis le 1er janvier $year';
  static const sinceYearText =
      'Un solde de départ par compte remplace ce qui précède.';
  static const balancesOnly = 'Les soldes seulement';
  static const balancesOnlyText =
      'Un nouveau départ\u00A0: comptes, catégories et attributions du mois en '
      'cours.';
  static String operationsShort(int n) =>
      n == 0 ? 'Aucune op.' : '${thousands(n)} op.';
  static const name = 'Nom du budget';
  static const nameNote =
      'Le nom que porte le budget dans Pécule, sur tous vos appareils.';
  static const nameMissing = 'Donnez un nom au budget.';
  static const replaceNote =
      'La reprise remplace le budget de cet appareil, en une seule action\u00A0: '
      '«\u00A0Annuler\u00A0» le remet tel qu’il était.';
  static const balanceCheck = 'Contrôle des soldes';
  static const balanceTable = 'Soldes dans YNAB et dans Pécule';
  static const account = 'Compte';
  static const ynab = 'YNAB';
  static const pecule = 'Pécule';
  static const same = 'Identiques';
  static const differ = 'Différents';
  static const notGiven = 'Non fourni';
  static String allMatch(int accounts, {required bool toAssign}) =>
      'Tout concorde au centime\u00A0: '
      '${_count(accounts, 'compte', 'comptes')}'
      '${toAssign ? ' et le reste à attribuer' : ''}.';
  static String mismatch(int n) =>
      n > 1 ? '$n montants diffèrent de YNAB.' : 'Un montant diffère de YNAB.';
  static const toAssignNotGiven =
      'L’export fichier ne donne pas le reste à attribuer de YNAB\u00A0: celui de '
      'Pécule est calculé à partir des attributions et des opérations.';
  static const toAssignCards =
      'Ce qui était attribué aux paiements des cartes revient au reste à '
      'attribuer\u00A0: Pécule n’a pas ces catégories.';
  static const toAssignChoices =
      'Les comptes ou catégories laissés de côté changent le reste à '
      'attribuer.';
  static const todo = 'À refaire à la main';
  static const todoGoals = 'Objectifs';
  static const todoGoalsText =
      'L’export fichier ne les contient pas. Les catégories arrivent sans '
      'objectif.';
  static const todoScheduled = 'Opérations planifiées';
  static const todoScheduledText =
      'Absentes du registre exporté\u00A0: à recréer dans Planifiées.';
  static String skippedGoals(int n) =>
      _count(n, 'objectif non repris', 'objectifs non repris');
  static String skippedGoalsText(List<String> names) =>
      '${_list(names)}\u00A0: Pécule ne suit pas ce genre d’objectif.';
  static String skippedScheduled(int n) => _count(
    n,
    'opération planifiée non reprise',
    'opérations planifiées non reprises',
  );
  static String skippedScheduledText(List<String> names) =>
      '${_list(names)}\u00A0: ${names.length > 1 ? 'ventilées' : 'ventilée'} '
      'ou d’un rythme que Pécule ne connaît pas.';
  static const useToken = 'Les reprendre aussi, avec un jeton d’accès';
  static String allIn(int goals, int scheduled) =>
      'Repris aussi grâce au jeton\u00A0: '
      '${_count(goals, 'objectif', 'objectifs')} et '
      '${_count(scheduled, 'opération planifiée', 'opérations planifiées')}. '
      'Rien à refaire à la main.';

  static String _list(List<String> names) {
    final named = [for (final n in names) n.isEmpty ? 'Sans tiers' : n];
    return named.length <= 3
        ? named.join(', ')
        : '${named.take(3).join(', ')} et '
              '${_plural(named.length - 3, 'autre', 'autres')}';
  }

  // Step 4.
  static const doneTitle = 'Budget repris';
  static const doneMatch =
      'Les soldes concordent avec YNAB. Votre abonnement et vos données '
      'là-bas ne sont pas touchés.';
  static const doneText =
      'Votre abonnement et vos données dans YNAB ne sont pas touchés.';
  static const doneAccounts = 'Comptes';
  static const doneCategories = 'Catégories';
  static const doneOperations = 'Opérations';
  static const openingsOnly = 'Soldes de départ';
  static const doneExtras = 'Objectifs · planifiées';
  static const openBudget = 'Ouvrir le budget';
  static const openBank = 'Connecter ma banque';
  static const openDevices = 'Ajouter mes autres appareils';

  // Summary and bar.
  static const source = 'Source';
  static const tokenSource = 'Jeton d’accès';
  static const toChoose = 'À choisir';
  static const period = 'Période';
  static const destination = 'Destination';
  static const newBudget = 'Nouveau budget';
  static const replacesBudget = 'Remplace ce budget';
  static String periodOf(String from, String to) => '$from – $to';
  static String balancesOn(DateTime day) => 'Soldes au ${dayMonthYear(day)}';
  static String operations(int n) => n == 0
      ? 'Soldes de départ seulement'
      : _count(n, 'opération', 'opérations');
  static String accountsOf(int kept, int all) => '$kept sur $all';
  static String barText(String source, int accounts, String operations) =>
      '$source · ${_count(accounts, 'compte', 'comptes')} · $operations';
  static const nextSource =
      'Pécule lit le contenu et vous montre les comptes et les catégories '
      'trouvés. Rien n’est encore créé.';
  static const nextContent =
      'Vous choisissez la profondeur d’historique, puis les soldes sont '
      'comparés à ceux de YNAB.';
  static const nextCheck =
      'Le budget est créé sur cet appareil. Vos autres appareils le recevront '
      'à leur prochaine synchro.';
  static const readContent = 'Lire le contenu';
  static const next = 'Continuer';
  static const takeOver = 'Reprendre le budget';
  static const takingOver = 'Reprise en cours…';
  static const takingOverShort = 'Reprise…';
  static const writing = 'Écriture du budget sur cet appareil…';
  static const readingContent = 'Lecture du contenu…';
  static const failed =
      'La reprise n’a pas pu être enregistrée. Rien n’a été modifié.';

  // Entry points.
  static const fromImport = 'Vous venez de YNAB\u00A0?';
  static const fromImportText =
      'Reprenez tout le budget d’un coup plutôt qu’un compte à la fois.';
  static const fromSetup = 'Reprendre un budget YNAB';
  static const fromSetupText =
      'Avec son fichier d’export ou un jeton d’accès. Les soldes sont '
      'vérifiés avant la reprise.';
  static const dayFirst = 'JJ/MM/AAAA';
  static const monthFirst = 'MM/JJ/AAAA';
  static const yearFirst = 'AAAA-MM-JJ';
}

String _two(int n) => n.toString().padLeft(2, '0');

String _clock(DateTime at) => '${_two(at.hour)}:${_two(at.minute)}';

/// The strings of bank sync.
abstract final class BankLabels {
  static const title = 'Synchro bancaire';
  static const subtitle = 'Accès en lecture seule, via Enable Banking';
  static const back = 'Retour';
  static const importFile = 'Importer un fichier';
  static const addBank = 'Ajouter une banque';
  static const ratherImport = 'Plutôt importer un fichier';
  static const connections = 'Connexions';
  static const configuration = 'Configuration';
  static const log = 'Journal de synchro';
  static const logEmpty = 'Aucune synchro pour l’instant.';

  /// `à l’instant`, `il y a 12 min`, `il y a 3 h`, `hier`, `il y a 4 jours`.
  static String ago(DateTime at, DateTime now) {
    final gap = now.difference(at);
    if (gap.inMinutes < 1) return 'à l’instant';
    if (gap.inMinutes < 60) return 'il y a ${gap.inMinutes}\u00A0min';
    if (gap.inHours < 24) return 'il y a ${gap.inHours}\u00A0h';
    final days = daysBetween(at, now);
    return days <= 1 ? 'hier' : 'il y a $days jours';
  }

  /// `Aujourd’hui 11:52`, `Hier 23:52`, `18 déc. 11:52`.
  static String logAt(DateTime at, DateTime now) {
    final days = daysBetween(at, now);
    final day = switch (days) {
      0 => 'Aujourd’hui',
      1 => 'Hier',
      _ => dayMonth(at),
    };
    return '$day ${_clock(at)}';
  }

  static String added(int n) => switch (n) {
    0 => 'Rien de nouveau',
    1 => '1 nouvelle opération',
    _ => '${thousands(n)} nouvelles opérations',
  };

  static String problem(BankProblem problem) => switch (problem) {
    BankProblem.refused =>
      'La banque refuse l’accès\u00A0: renouvelez le consentement',
    BankProblem.tooMany =>
      'Trop de demandes\u00A0: la banque limite les synchros, nouvel essai '
          'plus tard',
    BankProblem.rejected => 'La demande a été refusée',
    BankProblem.unreachable =>
      'La banque n’a pas répondu, nouvel essai plus tard',
  };

  static const expiredEntry = 'Consentement expiré\u00A0: synchro en pause';

  static const closedEntry = 'Déconnectée\u00A0: accès retiré à la banque';

  static String entry(BankLogEntry e) => e.closed
      ? closedEntry
      : e.expired
      ? expiredEntry
      : e.problem != null
      ? problem(e.problem!)
      : added(e.added);

  static const appTitle = 'Application Enable Banking';
  static String appSub(BankAppSettings app) {
    if (app.id.trim().isEmpty && app.pem.isEmpty) return 'Non configurée';
    if (app.key == null) return 'Clé privée à charger';
    if (app.id.trim().isEmpty) return 'Identifiant à renseigner';
    if (app.redirectUrl.trim().isEmpty) return 'URL de redirection manquante';
    final env = switch (app.environment) {
      BankEnvironment.sandbox => 'Bac à sable',
      BankEnvironment.production => 'Production',
      null => 'Non testée',
    };
    return '$env · clé chargée';
  }

  static String connectionSub(int accounts, DateTime? last, DateTime now) =>
      '${accounts == 1 ? '1 compte' : '$accounts comptes'} · '
      '${last == null ? 'jamais synchronisée' : 'synchro ${ago(last, now)}'}';

  static String status(BankStatus status) => switch (status) {
    BankStatus.connected => 'Connectée',
    BankStatus.renewSoon => 'À renouveler',
    BankStatus.failing => 'En erreur',
    BankStatus.expired => 'Expirée',
  };

  static const querying = 'Interrogation de la banque…';
  static String synced(DateTime? last, DateTime now) =>
      last == null ? 'Jamais synchronisée' : 'Synchronisée ${ago(last, now)}';
  static const sync = 'Synchroniser';
  static const syncing = 'Synchronisation…';
  static const toReview = 'À valider';
  static const notConfiguredSync =
      'Renseignez l’application Enable Banking pour synchroniser.';

  static const consent = 'Consentement';
  static String validUntil(DateTime day) => 'Valable jusqu’au ${longDate(day)}';
  static String endedOn(DateTime day) => 'Terminé le ${longDate(day)}';
  static const renew = 'Renouveler';
  static String daysLeft(int left, int total) =>
      ' ${left == 1 ? 'jour restant' : 'jours restants'} sur $total. Un rappel '
      'arrive $bankRenewNotice jours avant la fin.';
  static const expiredText =
      'La synchro est en pause. Renouvelez le consentement pour la reprendre.';
  static const whatIfExpires = 'Que se passe-t-il à l’expiration\u00A0?';
  static const expiryText =
      'La synchro se met en pause. Rien n’est supprimé\u00A0: comptes, '
      'opérations et catégories restent tels quels. Pour reprendre, '
      'reconnectez-vous chez votre banque\u00A0; les jours manqués sont '
      'récupérés à la synchro suivante. En attendant, vous pouvez saisir vos '
      'opérations à la main ou importer un fichier.';

  static const linked = 'Comptes liés';
  static const noLinks = 'Aucun compte lié.';
  static String since(String day) => 'Depuis le ${dayMonthYear(parseDay(day))}';
  static String importOf(String name) => 'Importer les opérations de $name';
  static String sinceOf(String name, String day) =>
      'Début de la synchro de $name\u00A0: ${dayMonthYear(parseDay(day))}. Changer';

  static const frequency = 'Fréquence';
  static const frequencyText =
      'Les nouvelles lignes arrivent dans «\u00A0À valider\u00A0», jamais '
      'directement dans le budget.';
  static const frequencyGroup = 'Fréquence de synchro';
  static String frequencyName(BankFrequency f) => switch (f) {
    BankFrequency.manual => 'Manuelle',
    BankFrequency.every6h => 'Toutes les 6\u00A0h',
    BankFrequency.daily => 'Chaque jour',
  };

  static const disconnect = 'Déconnecter cette banque';
  static String disconnectTitle(String bank) => 'Déconnecter $bank\u00A0?';
  static String disconnectText(String bank) =>
      'Pécule cesse de lire vos comptes chez $bank et y retire son accès. '
      'Vos comptes, opérations et catégories restent tels quels.';
  static const disconnectConfirm = 'Déconnecter';

  static const noConnection = 'Aucune banque connectée';
  static const noConnectionText =
      'Connectez une banque\u00A0: ses opérations arrivent d’elles-mêmes dans '
      '«\u00A0À valider\u00A0», jamais directement dans le budget.';
  static const notConfigured = 'Aucun fournisseur configuré';
  static const notConfiguredText =
      'Pour joindre une banque, Pécule passe par votre propre application '
      'Enable Banking. Renseignez d’abord son identifiant, sa clé privée et '
      'son URL de redirection.';
  static const configure = 'Configurer Enable Banking';

  static const appIntro =
      'Pécule joint votre banque par l’intermédiaire de votre propre '
      'application Enable Banking. Créez-la dans votre compte Enable '
      'Banking, puis indiquez ici son identifiant et sa clé privée. La clé '
      'reste sur cet appareil\u00A0: elle n’est ni synchronisée, ni '
      'sauvegardée, et n’est envoyée à personne. Seules les signatures '
      'faites avec elle partent vers Enable Banking.';
  static const appId = 'Identifiant de l’application';
  static const appIdHint = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
  static const notSet = 'Non renseigné';
  static const edit = 'Modifier';
  static const fill = 'Renseigner';
  static const save = 'Enregistrer';
  static const cancel = 'Annuler';
  static const key = 'Clé privée (.pem)';
  static const keyLoaded = 'Chargée';
  static const noKey = 'Aucune clé chargée';
  static const replace = 'Remplacer';
  static const load = 'Charger';
  static const keyTypes = 'Clé privée PEM';
  static const badKey =
      'Ce fichier n’est pas une clé privée RSA au format PEM, non chiffrée.';
  static const redirect = 'URL de redirection';
  static const redirectHint = 'https://exemple.fr/retour';
  static const redirectText =
      'Une adresse déclarée parmi les URL de redirection de votre '
      'application. Après l’autorisation, la banque vous y renvoie\u00A0: vous '
      'collez alors cette adresse dans Pécule.';
  static const badRedirect = 'Saisissez une adresse complète, en https://.';
  static const copy = 'Copier';
  static const copied = 'Copié';
  static const environment = 'Environnement';
  static const environmentText =
      'Le bac à sable utilise des banques de test et des comptes fictifs. La '
      'production joint les vraies banques. Il est fixé à la création de '
      'l’application chez Enable Banking\u00A0: le test de connexion le lit.';
  static const sandbox = 'Bac à sable';
  static const production = 'Production';
  static const environmentUnknown = 'Pas encore lu';
  static const test = 'Tester la connexion';
  static const testing = 'Test en cours…';
  static const accepted = 'Application acceptée par Enable Banking';
  static const testRefused = 'Enable Banking refuse l’identifiant ou la clé.';
  static const testInactive =
      'L’application n’est pas active chez Enable Banking.';
  static const testRedirect =
      'Cette URL de redirection n’est pas déclarée dans l’application.';
  static const testUnreachable =
      'Enable Banking n’a pas répondu. Vérifiez la connexion à Internet.';
  static const testTooMany =
      'Trop de demandes envoyées à Enable Banking\u00A0: réessayez plus tard.';
  static const incomplete =
      'Renseignez l’identifiant, la clé et l’URL de redirection d’abord.';

  static const flowLabel = 'Connecter une banque';
  static const steps = ['pick', 'consent', 'map', 'done'];
  static String stepLine(int index) => 'Étape ${index + 1} sur ${steps.length}';
  static const pickTitle = 'Choisir votre banque';
  static const consentTitle = 'Autoriser la lecture';
  static const waitingTitle = 'En attente de votre banque';
  static const mapTitle = 'Associer les comptes';
  static const doneTitle = 'C’est prêt';
  static const close = 'Fermer';
  static const country = 'Pays';
  static const countryLabel = 'Pays de la banque';
  static const countries = [
    ('FR', 'France'),
    ('BE', 'Belgique'),
    ('DE', 'Allemagne'),
    ('ES', 'Espagne'),
    ('IT', 'Italie'),
    ('LU', 'Luxembourg'),
    ('NL', 'Pays-Bas'),
    ('PT', 'Portugal'),
  ];
  static const bank = 'Banque';
  static const search = 'Rechercher une banque';
  static const noBanks =
      'Aucune banque ne correspond. Vérifiez l’orthographe, ou importez un '
      'fichier.';
  static const loadingBanks = 'Chargement des banques…';
  static const banksFailed = 'La liste des banques n’a pas pu être lue.';
  static const retry = 'Réessayer';
  static const next = 'Continuer';
  static String continueTo(String bank) => 'Continuer vers $bank';
  static const consentIntro =
      'Vous allez autoriser Pécule à lire vos comptes chez ';
  static List<(String, String, String)> facts(String bank, int? days) => [
    (
      'shield',
      'Vous vous connectez sur le site de votre banque',
      'Pécule vous envoie chez $bank et attend. Vous validez là-bas, avec vos '
          'codes habituels.',
    ),
    (
      'lock',
      'Votre mot de passe reste chez votre banque',
      'Pécule ne le voit jamais et ne le conserve pas.',
    ),
    (
      'eye',
      'Lecture seule',
      'Soldes et opérations uniquement. Aucun paiement ni virement ne peut '
          'partir d’ici.',
    ),
    (
      'clock',
      'Jusqu’à ${days ?? 180} jours, puis à renouveler',
      'Votre banque fixe la durée exacte. Vous pouvez retirer votre '
          'consentement à tout moment.',
    ),
  ];
  static const waitingHead = 'Terminez dans votre navigateur…';
  static String waitingText(String bank, {required bool opened}) => opened
      ? '$bank s’est ouverte dans votre navigateur. Connectez-vous et '
            'autorisez l’accès en lecture.'
      : 'Ouvrez ce lien dans votre navigateur, connectez-vous chez $bank et '
            'autorisez l’accès en lecture.';
  static const returnText =
      'Votre banque vous renvoie ensuite vers votre URL de redirection. '
      'Copiez l’adresse complète de cette page et collez-la ici.';
  static const returnField = 'Adresse de retour';
  static const returnHint = 'https://…?code=…';
  static const copyLink = 'Copier le lien';
  static const returnInvalid =
      'Cette adresse ne contient pas de code d’autorisation.';
  static const returnForeign =
      'Cette adresse ne vient pas de cette demande\u00A0: recommencez depuis '
      'Pécule.';
  static String denied(String reason) =>
      'La banque n’a pas donné l’accès\u00A0: $reason';
  static const finished = 'J’ai terminé chez ma banque';
  static String flowProblem(BankProblem problem) => switch (problem) {
    BankProblem.refused =>
      'Enable Banking refuse la demande. Vérifiez l’application dans '
          'Configuration.',
    BankProblem.tooMany => 'Trop de demandes\u00A0: réessayez dans un moment.',
    BankProblem.rejected =>
      'La demande a été refusée. Le code a peut-être déjà servi\u00A0: '
          'recommencez l’autorisation.',
    BankProblem.unreachable =>
      'Enable Banking n’a pas répondu. Vérifiez la connexion à Internet.',
  };
  static String shared(String bank, int n) =>
      '$bank a partagé ${n == 1 ? '1 compte' : '$n comptes'}. Choisissez où '
      'va chacun.';
  static const sharedNone = 'La banque n’a partagé aucun compte.';
  static String destination(String name) => 'Destination de $name';
  static String existing(String name) => 'Compte existant\u00A0: $name';
  static const newAccount = 'Créer un nouveau compte';
  static const skip = 'Ne pas importer ce compte';
  static String cashType(String type) => switch (type) {
    'CACC' => 'Compte courant',
    'SVGS' => 'Épargne',
    'CARD' => 'Carte',
    'LOAN' => 'Prêt',
    'CASH' => 'Espèces',
    _ => 'Autre',
  };
  static const duplicatesNote =
      'Les doublons sont détectés. Une ligne bancaire de même montant qu’une '
      'opération déjà saisie, à quelques jours près, lui est rapprochée\u00A0: '
      'elle n’est pas ajoutée une seconde fois.';
  static String connectAccounts(int n) => switch (n) {
    0 => 'Aucun compte à connecter',
    1 => 'Connecter 1 compte',
    _ => 'Connecter $n comptes',
  };
  static const connecting = 'Connexion en cours…';
  static String connected(String bank) => '$bank est connectée';
  static String renewed(String bank) => '$bank est reconnectée';
  static const linkedCount = 'Comptes liés';
  static const waitingLines = 'Lignes en attente dans «\u00A0À valider\u00A0»';
  static const nextAuto = 'Prochaine synchro automatique';
  static String nextIn(BankFrequency f) => switch (f) {
    BankFrequency.manual => 'Manuelle',
    BankFrequency.every6h => 'dans 6 heures',
    BankFrequency.daily => 'dans 24 heures',
  };
  static const openReview = 'Ouvrir «\u00A0À valider\u00A0»';

  static String settingsDesc(
    BankConnectionRow? first,
    DateTime? last,
    DateTime now, {
    required bool renew,
  }) {
    if (first == null) return noConnection;
    if (renew) return 'Consentement à renouveler';
    return last == null
        ? 'Jamais synchronisée'
        : 'Synchronisée ${ago(last, now)}';
  }

  static String sidebarSub(DateTime? last, DateTime now) =>
      last == null ? 'Jamais synchronisé' : 'Synchronisé ${ago(last, now)}';
  static String linkedTo(String bank) => 'Lié à $bank';
  static const connectChoice = 'Connecter une banque';
  static const connectChoiceText =
      'Soldes et opérations arrivent tout seuls, via Enable Banking.';
  static const manualChoice = 'Compte manuel';
  static const manualChoiceText =
      'Saisissez les opérations vous-même ou importez des fichiers CSV, OFX, '
      'QFX et QIF.';
}

/// The strings of the first-launch setup.
abstract final class Onboard {
  static const starterGroups = [
    'Charges fixes',
    'Quotidien',
    'Objectifs d’épargne',
    'Loisirs',
  ];

  static const back = 'Retour';
  static String stepOf(int step, int count) => '$step sur $count';

  static const appName = 'Pécule';
  static const intro =
      'Votre budget vit sur vos appareils. Pas de compte à créer, pas de '
      'serveur : ils se synchronisent entre eux, en Wi-Fi.';
  static const ways = 'Comment commencer';
  static const create = 'Créer un budget sur cet appareil';
  static const createText =
      'Votre premier appareil. Vous partez de zéro ou d’un import.';
  static const createAnotherText = 'Vous partez de zéro ou d’un import.';
  static const join = 'Rejoindre un appareil qui a déjà le budget';
  static String joinText({required bool camera}) => camera
      ? 'Scannez son code QR, ou retrouvez-le sur le Wi-Fi.'
      : 'Retrouvez-le sur le Wi-Fi, ou donnez son adresse.';
  static const private =
      'Rien ne quitte vos appareils : la synchro passe par votre réseau '
      'local et reste chiffrée de bout en bout.';

  static const budgetTitle = 'Votre budget';
  static const budgetText = 'Tout se modifie plus tard dans les réglages.';
  static const name = 'Nom';
  static const nameHint = 'Budget perso';
  static const currency = 'Devise';
  static const currencyLabel = 'Devise du budget';
  static const numbers = 'Format des nombres';
  static const sample = 'Les montants s’afficheront ainsi\u00A0: ';
  static const weekStart = 'Premier jour de la semaine';
  static const monthStart = 'Début du mois budgétaire';
  static const monthStartHint =
      'Choisissez votre jour de paie si vous raisonnez d’une paie à l’autre.';

  static const startTitle = 'Par où commencer\u00A0?';
  static const scratch = 'Partir de zéro';
  static const scratchText =
      'Quelques groupes de départ, à renommer à votre goût.';
  static String removeGroup(String group) => 'Retirer $group';
  static const restoreGroups = 'Tout remettre';
  static const import = 'Importer depuis une autre application de budget';
  static const importText =
      'Catégories, comptes, attributions et historique suivent.';
  static const importOther =
      'Une autre application\u00A0? Créez le budget, puis importez ses '
      'opérations en CSV depuis l’écran Comptes.';
  static const restore = 'Restaurer une sauvegarde Pécule';
  static const restoreText =
      'Reprendre exactement là où une copie de secours s’est arrêtée.';
  static const pickBackup = 'Choisir un fichier de sauvegarde';
  static const pickOther = 'Choisir un autre fichier';
  static String backupHolds(int accounts, int categories) =>
      '${_plural(accounts, 'compte', 'comptes')}, '
      '${_plural(categories, 'catégorie', 'catégories')}';
  static const backupWins =
      'Le nom, la devise et les formats de la sauvegarde remplacent ceux de '
      'l’étape précédente.';
  static const next = 'Continuer';

  static const bankTitle = 'Récupérer vos opérations';
  static const bankText =
      'Vous validez chaque ligne bancaire avant qu’elle n’entre dans le '
      'budget.';
  static const connect = 'Connecter une banque';
  static const connectText =
      'Automatique et en lecture seule, via Enable Banking.';
  static const importFile = 'Importer un fichier';
  static const importFileText =
      'CSV, OFX, QFX ou QIF téléchargé depuis votre banque.';
  static const manual = 'Plus tard, je saisis à la main';
  static const manualText =
      'Vous pourrez connecter une banque à tout moment depuis les réglages.';
  static const later = 'Plus tard';

  static const doneTitle = 'Votre budget est prêt';
  static const doneText = 'Trois choses à faire ensuite, dans cet ordre.';
  static const open = 'Ouvrir mon budget';
  static const addAccounts = (
    'Ajouter vos comptes',
    'Dans Comptes, avec leur solde d’aujourd’hui\u00A0: il devient votre '
        '«\u00A0Reste à attribuer\u00A0».',
  );
  static const createCategories = (
    'Créer vos catégories',
    'Dans Réglages, sous chacun de vos groupes.',
  );
  static const assignLater = (
    'Attribuer votre argent',
    'Dans Budget, répartissez ce qui reste à attribuer entre vos catégories.',
  );
  static (String, String) assign(String amount) => (
    'Attribuer votre argent',
    'Répartissez les $amount qui restent à attribuer entre vos catégories.',
  );
  static const review = (
    'Valider les lignes bancaires',
    'Validez ce que votre banque a envoyé et corrigez la catégorie quand la '
        'suggestion tombe à côté.',
  );
  static const goals = (
    'Fixer des objectifs',
    'Indiquez à chaque catégorie combien il lui faut, et pour quand.',
  );

  static const method = 'Le fonctionnement de Pécule';
  static const methodTitle =
      'Un plan pour l’argent que vous avez, pas pour celui que vous espérez.';
  static const methodLines = [
    (
      'Attribuer chaque euro disponible',
      'Seul l’argent déjà présent sur vos comptes reçoit une catégorie. Rien '
          'ne repose sur un revenu qui n’est pas encore arrivé.',
    ),
    (
      'Financer les vraies dépenses à l’avance',
      'Factures annuelles et réparations reçoivent un peu chaque mois\u00A0: '
          'elles cessent d’être des surprises.',
    ),
    (
      'Ajuster quand la vie s’en mêle',
      'Une catégorie dépassée\u00A0? Déplacez de l’argent depuis une autre. Le '
          'plan plie, il ne casse pas.',
    ),
    (
      'Constituer un matelas',
      'Visez de dépenser ce mois-ci ce que vous avez gagné le mois dernier, '
          'et regardez vos jours d’avance augmenter.',
    ),
  ];
  static String methodNumber(int index) => '${index + 1}'.padLeft(2, '0');
  static const free = 'Logiciel libre. Vos données restent sur vos appareils.';
}

/// The strings of the accounts overview and of the panel that adds one.
abstract final class AccountLabels {
  static const title = 'Comptes';
  static const netWorth = 'Patrimoine net';
  static const assets = 'Actifs';
  static const debts = 'Dettes';
  static const add = 'Ajouter un compte';
  static const importFile = 'Importer un fichier';
  static const importShort = 'Importer';
  static const importSub = 'CSV, OFX, QFX ou QIF de votre banque';
  static const review = 'À valider';
  static const nothingToReview = 'Rien à valider';
  static const manual = 'Manuel';
  static const manualAccount = 'Compte manuel';
  static const noBank = 'Sans banque liée';
  static const never = 'Jamais';
  static const closedFold = 'Comptes clôturés';
  static const reopen = 'Rouvrir';
  static const show = 'Afficher';
  static const hide = 'Masquer';
  static const selected = 'Compte sélectionné';
  static const synced = 'Synchronisé';
  static const balance = 'Solde courant';
  static const cleared = 'Solde pointé';
  static const uncleared = 'Non pointé';
  static const lastSync = 'Dernière synchro';
  static const lastReconcile = 'Dernier rapprochement';
  static const inBudget = 'Compté dans le budget';
  static const counted = 'Oui';
  static const trackedOnly = 'Non, suivi seulement';
  static const open = 'Ouvrir les opérations';
  static const reconcile = 'Rapprocher';
  static const recent = 'Dernières opérations';
  static const noTransaction = 'Aucune opération pour l’instant.';
  static const addOne = 'En ajouter une';
  static const back = 'Retour';
  static const manage = 'Gérer le compte';
  static const close = 'Clôturer le compte';
  static const closeText =
      'Il quitte les listes et garde son historique. Vous pourrez le rouvrir.';
  static const closeBlocked = 'Ramenez son solde à zéro pour le clôturer.';
  static const reopenAccount = 'Rouvrir le compte';
  static const delete = 'Supprimer le compte';

  /// The columns of the desktop table.
  static const columns = (
    account: 'Compte',
    type: 'Type',
    sync: 'Synchro',
    cleared: 'Pointé',
    uncleared: 'Non pointé',
    balance: 'Solde',
    reconciled: 'Rappr.',
  );

  static const cashHint =
      'Compté dans le budget\u00A0: son solde s’ajoute au «\u00A0Reste à '
      'attribuer\u00A0».';
  static const creditHint =
      'Les dépenses par carte sont mises de côté automatiquement dans une '
      'catégorie de paiement dédiée.';
  static const trackingHint =
      'Suivi seulement\u00A0: visible dans votre patrimoine net, jamais dans '
      'le budget.';

  static String reviewSub(int count) => switch (count) {
    0 => nothingToReview,
    1 => '1 ligne bancaire en attente',
    _ => '$count lignes bancaires en attente',
  };

  static String syncedAgo(String ago) => 'Synchronisé $ago';

  static String manualLine(String type) => '$type · $manual';

  static String pin(String name) => 'Épingler $name';

  static String unpin(String name) => 'Désépingler $name';

  /// `Épargne · Clôturé en mars 2025`.
  static String closedLine(String type, String closedOn) {
    final month = Month.parse(closedOn);
    return '$type · Clôturé en ${monthName(month)} ${month.year}';
  }

  static String hiddenClosed(int count) =>
      count > 1 ? '$count comptes clôturés masqués' : '1 compte clôturé masqué';

  /// `20 déc.`, `30 nov. 2025`: the day of the last reconciliation.
  static String reconciledDay(String? day, DateTime today) {
    if (day == null) return never;
    return day.startsWith('${today.year}')
        ? shortDate(day)
        : '${shortDate(day)} ${day.substring(0, 4)}';
  }

  static const cashFamily = 'Liquidités';
  static const creditFamily = 'Crédit';
  static const trackingFamily = 'Suivi';
  static String deleteTitle(String name) => 'Supprimer $name ?';
  static const deleteText =
      'Ses opérations sont supprimées avec lui : son solde sort du '
      'budget et les dépenses qu’il portait ne comptent plus dans leurs '
      'catégories.';
  static const emptyTitle = 'Aucun compte pour l’instant';
  static const emptyText =
      'Ajoutez ceux que vous utilisez, avec leur solde d’aujourd’hui. '
      'L’argent des comptes courants, d’épargne et d’espèces devient '
      'votre «\u00A0Reste à attribuer\u00A0».';
  static const name = 'Nom';
  static const nameHint = 'Compte joint';
  static const nameMissing = 'Donnez un nom au compte.';
  static const type = 'Type';
  static const balanceToday = 'Solde aujourd’hui';
  static const notAmount = 'Ce n’est pas un montant.';
  static const cancel = 'Annuler';
  static const create = 'Créer le compte';
}

/// The strings of the transactions of an account, or of all of them.
abstract final class RegisterLabels {
  static const allTitle = 'Tous les comptes';
  static const allSub = 'Liquidités et crédit';
  static const allMeta = 'Tous les comptes du budget';
  static const back = 'Retour aux comptes';
  static const cleared = 'Pointé';
  static const uncleared = 'Non pointé';
  static const balance = 'Solde courant';
  static const add = 'Ajouter';
  static const newOne = 'Nouvelle opération';
  static const reconcile = 'Rapprocher';
  static const importShort = 'Importer';
  static const importFile = 'Importer un fichier';
  static const search = 'Rechercher une opération';
  static const searchHint = 'Tiers, note ou catégorie';
  static const filters = 'Filtrer les opérations';
  static const running = 'Solde cumulé';
  static const noDate = 'Sans date';
  static const noPayee = 'Sans tiers';
  static const noCategory = 'Sans catégorie';
  static const inflow = 'Revenu · à attribuer';
  static const transfer = 'Virement';
  static const pending = 'À valider';
  static const empty = 'Aucune opération pour l’instant.';
  static const noMatch = 'Aucune opération ne correspond.';
  static const allReviewed = 'Tout est validé.';
  static const clearFilters = 'Effacer les filtres';

  static const flagColumn = 'Marqueur';
  static const clearedColumn = 'Pointage';
  static const date = 'Date';
  static const payee = 'Tiers';
  static const category = 'Catégorie';
  static const memo = 'Note';
  static const amount = 'Montant';
  static const outflow = 'Sortie';
  static const inflowColumn = 'Entrée';
  static const runningColumn = 'Solde';

  static const selectAll = 'Tout sélectionner';
  static const unselectAll = 'Tout désélectionner';
  static const categorize = 'Catégoriser…';
  static const categorizeTitle = 'Catégoriser la sélection';
  static const flag = 'Marquer';
  static const unflag = 'Démarquer';
  static const clear = 'Pointer';
  static const unclear = 'Dépointer';
  static const delete = 'Supprimer';
  static const edit = 'Modifier';
  static const duplicate = 'Dupliquer';
  static const addFlag = 'Ajouter un marqueur';
  static const removeFlag = 'Retirer le marqueur';
  static const cancel = 'Annuler';
  static const save = 'Enregistrer';

  static const detail = 'Détail de l’opération';
  static const closeDetail = 'Fermer le détail';
  static const state = 'État';
  static const origin = 'Origine';
  static const none = 'Aucune';
  static const fromBank = 'Importée de la banque';
  static const byHand = 'Saisie à la main';
  static const bankLabel = 'Libellé bancaire';
  static const isCleared = 'Pointée';
  static const isUncleared = 'Non pointée';
  static const isReconciled = 'Rapprochée';

  static const manualMeta = 'Compte manuel';
  static const neverReconciled = 'Jamais rapproché';
  static const reconciledToday = 'Rapproché aujourd’hui';

  static String reconciledOn(String day, DateTime today) => day == dayKey(today)
      ? reconciledToday
      : 'Rapproché le ${AccountLabels.reconciledDay(day, today)}';

  static String reviewLines(int count) => count > 1
      ? '$count lignes bancaires à valider'
      : '1 ligne bancaire à valider';

  static String reviewShort(int count) => '$count à valider';

  static String selected(int count) =>
      count > 1 ? '$count sélectionnées' : '1 sélectionnée';

  static String select(String payee) => 'Sélectionner $payee';

  static String actions(String payee) => 'Actions pour $payee';

  static String clearOne(String payee) => 'Pointer $payee';

  static String unclearOne(String payee) => 'Dépointer $payee';

  static String locked(String payee) => '$payee rapprochée, verrouillée';

  static String duplicateOf(String date) =>
      'Doublon possible de votre saisie du ${shortDate(date)}';

  // Reconciliation.
  static String reconcileTitle(String account) => 'Rapprocher $account';
  static const question =
      'Le solde pointé affiché par votre banque est-il exactement '
      'celui-ci\u00A0?';
  static const questionHelp =
      'Seules les opérations pointées comptent. Une fois rapprochées, elles '
      'sont verrouillées.';
  static const differs = 'Non, il diffère';
  static const same = 'Oui, c’est le même';
  static const backToList = 'Annuler et revenir aux opérations';
  static const bankBalance = 'Solde affiché par votre banque';
  static const gapPending = 'Écart\u00A0: à calculer';
  static const noGap = 'Aucun écart';
  static const gapHelp =
      'Une opération d’ajustement de ce montant sera ajoutée pour que les '
      'deux soldes correspondent.';
  static const noGapHelp =
      'Les deux soldes correspondent déjà, revenez en arrière pour confirmer.';
  static const enterHelp =
      'Saisissez le solde tel que votre banque l’affiche aujourd’hui.';
  static const notAmount = 'Ce n’est pas un montant.';
  static const stepBack = 'Retour';
  static const adjust = 'Créer l’ajustement';
  static const reconciled = 'Compte rapproché';
  static const undoReconcile = 'Annuler le rapprochement';
  static const finish = 'Terminer';

  static String gap(int cents) =>
      'Écart\u00A0: ${formatCents(cents, plus: true)}';

  static String reconciledText(int cleared, int locked) =>
      'Le solde pointé de ${formatCents(cleared)} correspond à votre banque. '
      '$locked opération${locked > 1 ? 's' : ''} '
      'verrouillée${locked > 1 ? 's' : ''}.';
  static const toAssign = 'À attribuer';
  static const toAssignSub = 'Un revenu à répartir dans le budget';
  static String categoryFor(String payee) => 'Catégorie pour $payee';
  static const merge = 'Fusionner';
  static const keepBoth = 'Garder les deux';
  static const categorizeLine = 'Catégoriser';
  static const approve = 'Valider';
  static const reject = 'Rejeter';
  static const filterAll = 'Toutes';
  static const filterUncleared = 'Non pointées';
  static const filterFlagged = 'Marquées';
  static const missing = 'Compte introuvable';
}

/// The strings of the transaction form.
abstract final class TxnLabels {
  static const newTitle = 'Nouvelle opération';
  static const editTitle = 'Modifier l’opération';
  static const kindGroup = 'Type d’opération';
  static const out = 'Sortie';
  static const income = 'Entrée';
  static const transfer = 'Virement';
  static const transferAmount = 'Montant du virement';
  static const amount = 'Montant';
  static const save = 'Enregistrer';
  static const saveAndNew = 'Enregistrer et nouvelle';
  static const cancel = 'Annuler';
  static const close = 'Fermer';
  static const delete = 'Supprimer';
  static const deleteTransaction = 'Supprimer l’opération';
  static const needAmount = 'Saisissez un montant.';
  static const twoAccounts = 'Choisissez deux comptes différents.';

  static const payee = 'Tiers';
  static const choosePayee = 'Choisir un tiers';
  static const payeeHint = 'Nom du tiers';
  static const searchPayee = 'Rechercher ou saisir un nouveau tiers';
  static const searchPayeeLabel = 'Rechercher un tiers';
  static const noPayeeMatch = 'Aucun tiers ne correspond. Créez-le ci-dessus.';
  static String createPayee(String name) => 'Créer « $name »';
  static String payeeRule(String category) => 'Règle : $category';
  static String payeeCount(int count) =>
      '$count opération${count > 1 ? 's' : ''}';

  static const category = 'Catégorie';
  static const chooseCategory = 'Choisir une catégorie';
  static const lineCategory = 'Catégorie de cette ligne';
  static const fromRule = 'Selon votre règle';
  static const toAssign = 'Reste à attribuer';
  static const toAssignHint = 'Revenu à répartir entre vos catégories';
  static const splitOption = 'Ventiler…';
  static const splitHint = 'Répartir ce montant entre plusieurs catégories';
  static String splitValue(int count) => 'Ventilée sur $count catégories';
  static const splitMark = 'Opération ventilée';
  static String splitShort(int count) => 'Ventilée · $count catégories';
  static String partOf(String memo, int whole) =>
      '${memo.isEmpty ? '' : '$memo · '}'
      'Part d’une opération de ${formatCents(whole.abs())}';

  static const available = 'Disponible';
  static String overspend(int cents) =>
      'Dépassement de ${formatCents(cents)} — à couvrir depuis une autre '
      'catégorie après l’enregistrement';
  static String change(int before, int after) =>
      '${formatCents(before)} → ${formatCents(after)}';

  static const split = 'Ventilation';
  static const addLine = 'Ajouter une ligne';
  static const removeLine = 'Retirer cette ligne';
  static const rest = 'Reste';
  static const fillRest = 'Reporter le reste sur la dernière ligne';
  static const lineAmount = 'Montant de cette ligne';
  static String lineAmountOf(String? category) =>
      'Montant pour ${category ?? 'cette ligne'}';

  static const account = 'Compte';
  static const fromAccount = 'Compte d’origine';
  static const toAccount = 'Compte de destination';
  static const chooseAccount = 'Choisir un compte';
  static String accountHint(String? bank, String type) =>
      bank == null ? type : '$bank · $type';

  static const date = 'Date';
  static const today = 'Aujourd’hui';
  static const yesterday = 'Hier';
  static const previousDay = 'Jour précédent';
  static const nextDay = 'Jour suivant';
  static const previousMonth = 'Mois précédent';
  static const nextMonth = 'Mois suivant';

  /// `Aujourd’hui · 20 déc.`, `Hier · 19 déc.`, `12 déc.`; the year when it
  /// is not that of [now].
  static String dateValue(DateTime date, DateTime now) {
    final day = date.year == now.year ? dayMonth(date) : dayMonthYear(date);
    if (date == now) return '$today · $day';
    if (date == DateTime(now.year, now.month, now.day - 1)) {
      return '$yesterday · $day';
    }
    return day;
  }

  /// `20 décembre`, with the year when it is not that of [now].
  static String dateLong(DateTime date, DateTime now) => date.year == now.year
      ? '${dayOfMonth(date.day)} ${_monthNames[date.month - 1]}'
      : longDate(date);

  static const flag = 'Marqueur';
  static const noFlag = 'Aucun marqueur';
  static const flagHint = 'Renommez un marqueur en modifiant son nom.';
  static const choose = 'Choisir';
  static const chosen = 'Choisi';
  static String flagNameLabel(String color) =>
      'Nom du marqueur ${flagColorName(color).toLowerCase()}';

  /// `Rouge`: what a marker is called until the user names it.
  static String flagColorName(String color) => switch (color) {
    'red' => 'Rouge',
    'orange' => 'Orange',
    'green' => 'Vert',
    'blue' => 'Bleu',
    'teal' => 'Turquoise',
    _ => 'Gris',
  };

  static const note = 'Note';
  static const noteHint = 'Ajouter une note';
  static const cleared = 'Pointée';
  static const clearedOn = 'Figure sur le relevé de la banque';
  static const clearedOff = 'Pas encore sur le relevé de la banque';

  static const deleteTitle = 'Supprimer cette opération ?';
  static const keep = 'Conserver';
  static String deleteText(
    String payee,
    int amount, {
    required bool transfer,
  }) =>
      '$payee · ${formatCents(amount)}. '
      '${transfer ? 'Le virement disparaît des deux comptes.' : 'Son montant revient à la catégorie et au solde du compte.'} '
      'Vous pouvez annuler depuis l’historique.';

  static const keypadErase = 'Effacer le dernier chiffre';
  static const keypadDone = 'Terminé';
  static const keypadPlus = 'Ajouter';
  static const keypadMinus = 'Soustraire';
  static const keypadComma = 'Virgule';
  static const noAccountTitle = 'Ajoutez d’abord un compte';
  static const noAccountText =
      'Une opération se range dans un compte. Créez celui où elle a eu '
      'lieu, avec son solde d’aujourd’hui.';
  static String transferLine(String from, String to) =>
      'Virement\u00A0: $from → $to';
}

/// The strings of the review of bank lines.
abstract final class ReviewLabels {
  static const title = 'À valider';
  static const importFile = 'Importer un fichier';
  static const importBank = 'Importer un fichier bancaire';
  static const allDone = 'Tout est validé';
  static const ready = 'Prête';
  static const toFile = 'À classer';
  static const duplicate = 'Doublon';
  static const duplicateTitle = 'Doublon possible';
  static const chooseCategory = 'Catégorie à choisir';
  static const change = 'Modifier';
  static const approve = 'Valider';
  static const categorize = 'Catégoriser';
  static const merge = 'Fusionner';
  static const keepBoth = 'Garder les deux';
  static const keepAll = 'Tout garder';
  static const approveChecked = 'Valider la sélection';
  static const rejectChecked = 'Rejeter la sélection';
  static const checkHint =
      'Cochez des lignes pour en valider ou en rejeter plusieurs à la fois.';
  static const selected = 'Opération sélectionnée';
  static const bankData = 'Données de la banque';
  static const label = 'Libellé';
  static const date = 'Date d’opération';
  static const account = 'Compte';
  static const reference = 'Référence';
  static const yourEntry = 'Votre saisie';
  static const mergeKeeps =
      'La fusion conserve votre catégorie et votre note, et marque '
      'l’opération comme pointée.';
  static const previous = 'Opérations précédentes de ce tiers';
  static const firstOne = 'Première opération avec ce tiers.';
  static const category = 'Catégorie';
  static const splitAmount = 'Ventiler le montant…';
  static const oneBankLine = '1 opération bancaire';
  static const editSplit = 'Modifier la ventilation';
  static const removeSplit = 'Retirer';
  static const reasonRule = Prefs.ruleReason;
  static const reasonScheduled = 'Correspond à une opération planifiée';
  static const reasonChosen = 'Choisie par vous';
  static const reasonMissing = 'Choisissez-en une pour pouvoir valider';
  static const reasonSplitWide = 'Chaque catégorie ne compte que sa part';
  static const mergedToast = 'Fusionnée avec votre saisie';
  static const keptToast = 'Les deux opérations sont conservées';
  static const unsplitToast = 'Ventilation retirée';
  static const ruleSaved = ' · règle enregistrée';

  static String reasonDuplicate(String date) =>
      'Correspond à l’opération que vous avez saisie le ${shortDate(date)}';
  static String lastSync(String ago) => 'Dernière synchro $ago';
  static String emptyText(String? ago, String? bank) => ago == null
      ? 'Aucune opération en attente.'
      : 'Aucune opération en attente. Dernière synchro $ago'
            '${bank == null ? '' : ' avec $bank'}.';
  static String rule(String payee) =>
      'Toujours utiliser cette catégorie pour $payee';
  static String ruleChooser(String payee) =>
      'Toujours utiliser la catégorie choisie pour $payee';
  static String reject(String payee) => 'Rejeter $payee';
  static String categoryOf(String payee) => 'Catégorie de $payee';
  static String editSplitOf(String payee) =>
      'Modifier la ventilation de $payee';
  static String parts(int count) => '$count catégories';
  static String approvedToast(String payee) => '$payee validée';
  static String rejectedToast(String payee) => '$payee rejetée';
  static String approvedMany(int count) =>
      count > 1 ? '$count opérations validées' : '1 opération validée';
  static String rejectedMany(int count) =>
      count > 1 ? '$count opérations rejetées' : '1 opération rejetée';
  static String splitToast(int count) => 'Ventilée sur $count catégories';
  static String filedToast(String category) => 'Classée en $category';

  // The split editor.
  static const splitTitle = 'Ventiler l’opération';
  static const splitClose = 'Fermer la ventilation';
  static const addLine = 'Ajouter une ligne';
  static const equalParts = 'Parts égales';
  static const allShared = 'Tout est réparti';
  static const restToShare = 'Reste à répartir';
  static const overBy = 'Dépasse le montant de';
  static const complete = 'Compléter';
  static const adjust = 'Ajuster';
  static const sharedAria = 'Tout le montant est réparti';
  static const apply = 'Appliquer';
  static const cancel = 'Annuler';
  static const pickCategory = 'Choisir une catégorie';
  static String bankText(int amount) =>
      'Côté banque et dans le compte, cela reste une seule opération de '
      '${formatCents(amount)}. Seules vos catégories se partagent le montant.';
  static String afterwards(int amount) =>
      'Disponible ensuite\u00A0: ${formatCents(amount)}';
  static String lineCategory(int line) => 'Catégorie de la ligne $line';
  static String lineAmount(int line) => 'Montant de la ligne $line';
  static String removeLine(int line) => 'Retirer la ligne $line';
  static String moveRest(int line) => 'Reporter l’écart sur la ligne $line';
}

abstract final class CommonLabels {
  static const close = 'Fermer';
  static const keep = 'Garder';
  static const delete = 'Supprimer';
  static const notYet = 'Cet écran n’est pas encore disponible.';
  static String undo(String label) => 'Annuler\u00A0: $label';
}

abstract final class NavLabels {
  static const budget = 'Budget';
  static const accounts = 'Comptes';
  static const allAccounts = 'Tous les comptes';
  static const review = 'À valider';
  static const scheduled = 'Planifiées';
  static const statsShort = 'Stats';
  static const stats = 'Statistiques';
  static const bankShort = 'Banque';
  static const bank = 'Synchro bancaire';
  static const settings = 'Réglages';
  static const more = 'Plus';
  static const showAmounts = 'Afficher les montants';
  static const hideAmounts = 'Masquer les montants';
}

abstract final class SyncLabels {
  /// A device whose system gives no name.
  static String unnamed(DeviceKind kind) => switch (kind) {
    DeviceKind.phone => 'Téléphone',
    DeviceKind.tablet => 'Tablette',
    DeviceKind.computer => 'Ordinateur',
  };

  static String name(DeviceInfo device) =>
      device.name.isEmpty ? unnamed(device.kind) : device.name;

  // Where the devices stand, beside the name of the budget.
  static const running = 'Synchro des appareils…';
  static const failing = 'Synchro à vérifier';
  static const behind = 'Modifications à envoyer';
  static const away = 'Aucun appareil à portée';
  static const elsewhere = 'Autre budget ouvert ailleurs';
  static String upToDate(String? ago) =>
      'Appareils à jour${ago == null ? '' : ' · $ago'}';

  static String summary(int devices) =>
      '${devices == 0 ? 'Aucun autre appareil' : _plural(devices, 'appareil appairé', 'appareils appairés')}'
      ' · sauvegardes';

  static const thisDevice = 'Cet appareil';
  static const deviceName = 'Nom de cet appareil';
  static const visible = 'Visible par mes autres appareils';
  static const visibleDesc =
      'Seulement sur le réseau où vous êtes. Masqué, il se synchronise encore '
      'avec ceux qui connaissent son adresse.';

  static const paired = 'Appareils appairés';
  static const pairedNote =
      'Pas de serveur\u00A0: vos appareils échangent leurs modifications entre '
      'eux, dès que Pécule est ouvert sur le même Wi-Fi.';
  static const exchanging = 'Échange en cours…';
  static String near(String? ago) => ago == null
      ? 'Sur ce Wi-Fi · jamais synchronisé'
      : 'Sur ce Wi-Fi · synchronisé $ago';
  static String silent(String? ago) => ago == null
      ? 'Sur ce Wi-Fi, sans réponse · jamais synchronisé'
      : 'Sur ce Wi-Fi, sans réponse · synchronisé $ago';
  static String far(String? ago) => ago == null
      ? 'Hors de portée · jamais synchronisé'
      : 'Hors de portée · synchronisé $ago';
  static String otherBudget(String? ago) => ago == null
      ? 'Un autre budget y est ouvert · jamais synchronisé'
      : 'Un autre budget y est ouvert · synchronisé $ago';
  static String toSend(int changes) =>
      '${_plural(changes, 'modification', 'modifications')} à lui envoyer';
  static const remove = 'Retirer';
  static String removeDevice(String name) => 'Retirer $name';
  static const add = 'Ajouter un appareil';
  static const addDesc =
      'Affiche un code QR à scanner depuis le nouvel appareil.';
  static const addCta = 'Ajouter';

  static String removeTitle(String name) =>
      'Retirer «\u00A0$name\u00A0»\u00A0?';
  static String removeText({required bool others}) =>
      'Il ne recevra plus vos modifications et n’enverra plus les siennes. Le '
      'budget qu’il contient déjà y reste, tant que vous ne l’effacez pas '
      'là-bas.'
      '${others ? ' S’il est aussi appairé à un autre de vos appareils, '
                'retirez-le là-bas également.' : ''}';
  static const removeConfirm = 'Retirer l’appareil';

  static String state(SyncStanding standing) => switch (standing) {
    SyncStanding.alone => 'Aucun appareil',
    SyncStanding.running => 'En cours',
    SyncStanding.failing => 'À vérifier',
    SyncStanding.away ||
    SyncStanding.elsewhere ||
    SyncStanding.behind => 'En attente',
    SyncStanding.upToDate => 'À jour',
  };
  static const stateAlone = 'Ce budget ne vit que sur cet appareil.';
  static const stateRunning = 'Échange avec les appareils à portée.';
  static const stateFailing =
      'Un échange n’a pas abouti\u00A0: voyez pourquoi sous le nom de '
      'l’appareil.';
  static const stateAway =
      'Aucun appareil appairé sur ce Wi-Fi pour l’instant.';
  static const stateSilent = 'Aucun appareil appairé ne répond pour l’instant.';
  static const stateElsewhere =
      'Un autre budget est ouvert sur l’appareil appairé. Ce budget se '
      'synchronisera dès qu’il sera ouvert des deux côtés.';
  static const stateBehind = 'Des modifications restent à envoyer.';
  static String stateUpToDate(String? ago) =>
      ago == null ? 'Tout est échangé.' : 'Dernier échange $ago.';
  static String waitingAway(int changes) => changes == 1
      ? '1 modification attend un appareil injoignable.'
      : '$changes modifications attendent un appareil injoignable.';
  static const syncNow = 'Synchroniser maintenant';
  static const syncNowDesc =
      'Cherche vos appareils sur le Wi-Fi et échange les modifications.';
  static const syncCta = 'Synchroniser';
  static const syncing = 'Synchro…';
  static const auto = 'Synchro automatique';
  static const autoDesc =
      'Dès que deux appareils appairés se retrouvent sur le même Wi-Fi. '
      'Désactivée ici, vos autres appareils peuvent encore la lancer.';

  static const nobody =
      'Aucun appareil n’a répondu. Ouvrez Pécule sur l’un d’eux, sur le même '
      'réseau, puis synchronisez à nouveau.';
  static const cannotListen =
      'Vos autres appareils ne peuvent pas joindre celui-ci\u00A0: aucun port '
      'réseau n’a pu être ouvert. Vérifiez que le système laisse Pécule accéder '
      'au réseau, puis relancez-le.';

  // On the security of the exchanges.
  static const encrypted = 'Synchro entre appareils';
  static const encryptedDesc =
      'Chaque paire d’appareils chiffre ses échanges avec sa propre clé. Elle '
      'est créée à l’appairage et transmise par une liaison déjà chiffrée, que '
      'vous vérifiez en comparant les six chiffres.';
  static const encryptedTag = 'Chiffrée';

  // On the device that holds the budget, while it waits for a new one.
  static const pairText =
      'Sur le nouvel appareil, ouvrez Pécule, choisissez «\u00A0Rejoindre un '
      'appareil\u00A0» et scannez ce code. Les deux appareils doivent être sur '
      'le même Wi-Fi.';
  static const hidden =
      'Cet appareil est masqué\u00A0: il n’apparaîtra pas dans la recherche '
      'Wi-Fi. Le code QR et l’adresse, eux, fonctionnent.';
  static const qr = 'Code QR d’appairage';
  static const preparing = 'Préparation du code…';
  static const noCamera = 'Sans appareil photo';
  static const code = 'Code d’appairage';
  static const waiting = 'En attente du nouvel appareil…';
  static String attempts(int left) => left == 1
      ? 'Encore 1 essai avant que ce code ne serve plus.'
      : 'Encore $left essais avant que ce code ne serve plus.';
  static String asks(String name) => '$name demande à rejoindre ce budget';
  static const compare =
      'Acceptez seulement si ce code s’affiche aussi sur le nouvel appareil';
  static String confirmThere(String name) =>
      'Confirmez aussi le code sur $name…';
  static const held =
      'Par sécurité, aucune autre demande n’est prise pour l’instant. À la '
      'prochaine, le code aura changé\u00A0: comparez-le de nouveau.';
  static const reopen = 'Attendre une nouvelle demande';
  static const refuse = 'Refuser';
  static const accept = 'Accepter';
  static const newCode = 'Afficher un nouveau code';
  static const retry = 'Réessayer';
  static const noNetwork =
      'Cet appareil n’est relié à aucun réseau local. Connectez-le au même '
      'Wi-Fi que le nouvel appareil, puis réessayez.';
  static String joined(String name) => '$name a rejoint ce budget';

  /// Two groups of three digits.
  static String digits(String code) => code.length == 6
      ? '${code.substring(0, 3)}\u00A0${code.substring(3)}'
      : code;

  /// One digit after the other: read as a number, it could not be compared.
  static String spokenDigits(String code) => code.split('').join(' ');

  // On the device that joins.
  static const join = 'Rejoindre un appareil';
  static const joinText =
      'Sur l’appareil qui a déjà votre budget, ouvrez Réglages, Appareils et '
      'synchro, puis Ajouter un appareil.';
  static const ways = 'Moyen d’appairage';
  static const wayQr = 'Code QR';
  static const wayWifi = 'Wi-Fi';
  static const wayAddress = 'Adresse';

  static const camera = 'Aperçu de l’appareil photo';
  static const aim = 'Visez le code QR affiché sur l’autre appareil';
  static const aimHint =
      'Pécule demande l’appareil photo uniquement pour lire ce code.';
  static const scanned = 'Code QR reconnu';
  static const scanAgain = 'Scanner à nouveau';
  static const cameraDenied = 'Pas d’accès à l’appareil photo';
  static const cameraDeniedHint =
      'Autorisez-le pour Pécule dans les réglages du système, ou passez par le '
      'Wi-Fi ou l’adresse.';
  static const cameraMissing = 'Appareil photo indisponible';
  static const cameraMissingHint =
      'Fermez les applications qui s’en servent, ou passez par le Wi-Fi ou '
      'l’adresse.';

  static const found = 'Appareils trouvés sur ce Wi-Fi';
  static const searching = 'Recherche de vos appareils…';
  static String notOffering(List<String> names) => names.length == 1
      ? '${names.single} est sur ce réseau, mais n’attend personne\u00A0: '
            'ouvrez-y Ajouter un appareil.'
      : 'Vos appareils sont sur ce réseau, mais aucun n’attend personne\u00A0: '
            'ouvrez Ajouter un appareil sur l’un d’eux.';
  static String foundDesc(DeviceKind kind, String host) =>
      '${unnamed(kind)} · $host';
  static const nothingFound =
      'Rien ne s’affiche\u00A0? Les Wi-Fi invités ou d’hôtel bloquent souvent '
      'la recherche, un pare-feu aussi. Certains systèmes demandent l’accès au '
      'réseau local\u00A0: acceptez-le, ou passez par un autre moyen.';

  static const address = 'Adresse de l’appareil';
  static const addressHint = '192.168.1.24:47800';
  static const addressBad = 'Une adresse s’écrit comme $addressHint.';
  static const codeHint = '4827-9153';
  static const codeBad = 'Le code a huit chiffres, comme $codeHint.';
  static const addressText =
      'Les deux sont écrits sous le code QR, sur l’autre appareil. Les deux '
      'appareils doivent être sur le même réseau.';
  static const joinCta = 'Rejoindre ce budget';
  static const cancel = 'Annuler';

  static const connecting = 'Connexion à l’autre appareil…';
  static const verification = 'Code de vérification';
  static String verifyHere(String name) =>
      'Regardez si $name affiche aussi ce code. S’il est différent, ou s’il '
      'n’y en a pas, annulez\u00A0: un autre appareil a répondu à sa place.';
  static const sameCode = 'C’est le même code';
  static String verify(String name) =>
      'Vérifiez que ce code s’affiche aussi sur $name, puis acceptez la '
      'demande là-bas.';

  static const receiving = 'Réception du budget';
  static String receivingText(String name) =>
      'Gardez Pécule ouvert ici et sur $name jusqu’à la fin.';
  static const receivingStart = 'L’autre appareil prépare l’envoi…';
  static String receivedShare(double percent) => '${percent0(percent)} reçus';
  static const stopTitle = 'Arrêter la réception\u00A0?';
  static const stopText =
      'Ce qui est déjà arrivé est effacé de cet appareil. L’autre garde son '
      'budget\u00A0; retirez-y cet appareil de la liste si vous ne le '
      'rejoignez plus.';
  static const stopConfirm = 'Arrêter et effacer';
  static const erasing = 'Effacement de ce qui était arrivé…';

  static const doneTitle = 'Budget reçu';
  static String doneText(String name) =>
      'Cet appareil et $name restent maintenant à jour l’un de l’autre.';
  static (String, String) arrived(int accounts, int categories, String name) =>
      (
        'Tout est arrivé',
        '${_plural(accounts, 'compte', 'comptes')}, '
            '${_plural(categories, 'catégorie', 'catégories')} et tout '
            'l’historique, reçus de $name.',
      );
  static const byItself = (
    'La synchro se fait toute seule',
    'Dès que deux de vos appareils ouvrent Pécule sur le même Wi-Fi, ils '
        'échangent leurs modifications.',
  );
  static const anywhere = (
    'Saisissez où que vous soyez',
    'Sans réseau, tout fonctionne. Vos saisies partent à la prochaine '
        'rencontre des appareils.',
  );
  static const cutTitle = 'Appareils appairés';
  static String cutText(String name) =>
      'Le budget de $name n’est pas encore arrivé en entier. La réception '
      'reprend dès que les deux appareils ouvrent Pécule sur le même réseau.';

  // Nothing proves these two: anyone on the network can answer them.
  static const _unsure =
      'Ouvrez Pécule sur l’autre appareil, vérifiez qu’il a toujours celui-ci '
      'dans ses Appareils appairés, puis synchronisez à nouveau. S’il ne l’a '
      'plus, ou si rien ne change, retirez-le ici, $_repair';
  static const _repair =
      'supprimez le budget sur l’appareil le moins à jour, puis, depuis '
      'celui-là, rejoignez l’autre.';
  static const _clocks =
      'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la '
      'date et l’heure de celui qui se trompe';
  static const _versions =
      'Les deux appareils ont des versions de Pécule trop différentes. '
      'Mettez-les à jour tous les deux';
  static const _local =
      'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de '
      'l’espace si besoin, relancez Pécule';
  static const _tampered =
      'Des données altérées en route ont été rejetées. Recommencez, de '
      'préférence sur un réseau de confiance.';

  /// Why the last exchange with a paired device failed, and what to do.
  static String exchangeProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.unreachable =>
      'Il est sur ce réseau, mais ne répond pas. Ouvrez-y Pécule\u00A0; s’il a '
          'un pare-feu, autorisez-y le port TCP 47800.',
    SyncProblem.connectionLost ||
    SyncProblem.timeout ||
    SyncProblem.cancelled ||
    SyncProblem.peerCancelled ||
    SyncProblem.busy =>
      'L’échange a été coupé avant la fin. Gardez Pécule ouvert sur les deux '
          'appareils, puis synchronisez à nouveau.',
    SyncProblem.protocol =>
      'Il a répondu de façon inattendue. Mettez Pécule à jour sur les deux '
          'appareils, puis synchronisez à nouveau.',
    SyncProblem.tampered => _tampered,
    SyncProblem.unsupportedVersion =>
      '$_versions, puis synchronisez à nouveau.',
    SyncProblem.cannotListen => cannotListen,
    SyncProblem.unknownDevice =>
      'Il ne reconnaît peut-être plus cet appareil, ou un autre a répondu à '
          'sa place. '
          '$_unsure',
    SyncProblem.otherBudget => stateElsewhere,
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode ||
    SyncProblem.badInvite ||
    SyncProblem.noOffer ||
    SyncProblem.tooManyAttempts ||
    SyncProblem.offerExpired ||
    SyncProblem.refused ||
    SyncProblem.notEmpty ||
    SyncProblem.peerNotEmpty =>
      'Les deux appareils n’ont peut-être plus la même clé, ou un autre a '
          'répondu à sa place. '
          '$_unsure',
    SyncProblem.localOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que lui. Mettez '
          'celle-ci à jour pour reprendre la synchro.',
    SyncProblem.peerOutdated =>
      'Il a une version de Pécule plus ancienne. Mettez-la à jour là-bas pour '
          'reprendre la synchro.',
    SyncProblem.clockSkew => '$_clocks, puis synchronisez à nouveau.',
    SyncProblem.sameDevice =>
      'Les deux appareils portent la même identité, sans doute parce que les '
          'données de l’un ont été copiées sur l’autre. Retirez-le ici, '
          '$_repair',
    SyncProblem.storeFailed => '$_local, puis synchronisez à nouveau.',
    SyncProblem.peerFailed =>
      'Il n’a pas pu lire ou écrire son budget. Libérez-y de l’espace si '
          'besoin, relancez-y Pécule, puis synchronisez à nouveau.',
  };

  /// Why this device could not join another, and what to do.
  static String joinProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.unreachable =>
      'L’autre appareil ne répond pas. Gardez-y ouvert Ajouter un appareil et '
          'vérifiez qu’ils sont sur le même réseau. S’il a un pare-feu, '
          'autorisez-y le port TCP 47800.',
    SyncProblem.connectionLost || SyncProblem.timeout =>
      'La connexion a été coupée avant la fin. Gardez Pécule ouvert sur les '
          'deux appareils, puis recommencez.',
    SyncProblem.protocol =>
      'L’autre appareil a répondu de façon inattendue. Vérifiez l’adresse, et '
          'mettez Pécule à jour sur les deux appareils.',
    SyncProblem.tampered => _tampered,
    SyncProblem.unsupportedVersion => '$_versions, puis recommencez.',
    SyncProblem.cannotListen =>
      'Aucun port réseau n’a pu être ouvert. Vérifiez que le système laisse '
          'Pécule accéder au réseau, puis relancez-le.',
    SyncProblem.unknownDevice ||
    SyncProblem.otherBudget ||
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode =>
      'Ce code n’est pas, ou plus, celui de l’autre appareil. Il change à '
          'chaque fois\u00A0: prenez celui qui s’y affiche en ce moment.',
    SyncProblem.localOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que l’autre. '
          'Mettez-la à jour ici, puis recommencez.',
    SyncProblem.peerOutdated =>
      'L’autre appareil a une version de Pécule plus ancienne. Mettez-la à '
          'jour là-bas, puis recommencez.',
    SyncProblem.clockSkew => '$_clocks, puis recommencez.',
    SyncProblem.sameDevice =>
      'Les deux appareils portent la même identité. Vérifiez l’adresse\u00A0; '
          'si elle est bonne, effacez les données de Pécule sur celui-ci dans '
          'les réglages du système, puis recommencez.',
    SyncProblem.notEmpty || SyncProblem.peerNotEmpty =>
      'Cet appareil contient déjà un budget, et deux budgets ne se mélangent '
          'pas. Supprimez-le d’abord dans Réglages, Import et export.',
    SyncProblem.badInvite =>
      'Ce n’est pas un code d’appairage de Pécule. Scannez celui qu’affiche '
          'Ajouter un appareil sur l’autre appareil.',
    SyncProblem.noOffer =>
      'L’autre appareil n’attend personne. Ouvrez-y Réglages, Appareils et '
          'synchro, puis Ajouter un appareil, et recommencez.',
    SyncProblem.busy =>
      'L’autre appareil répond déjà à un autre. Attendez un instant, puis '
          'recommencez.',
    SyncProblem.tooManyAttempts =>
      'Trop d’essais manqués\u00A0: ce code ne sert plus. Affichez-en un '
          'nouveau sur l’autre appareil, puis recommencez.',
    SyncProblem.offerExpired =>
      'Ce code a expiré. Affichez-en un nouveau sur l’autre appareil, puis '
          'recommencez.',
    SyncProblem.refused =>
      'La demande a été refusée sur l’autre appareil. Si les deux codes '
          'étaient bien les mêmes, recommencez et acceptez-la là-bas.',
    SyncProblem.cancelled =>
      'La demande a été annulée. Recommencez quand vous voulez.',
    SyncProblem.peerCancelled =>
      'La fenêtre s’est fermée sur l’autre appareil. Rouvrez-y Ajouter un '
          'appareil, puis recommencez.',
    SyncProblem.storeFailed => '$_local, puis recommencez.',
    SyncProblem.peerFailed =>
      'L’autre appareil n’a pas pu lire ou écrire son budget. Relancez-y '
          'Pécule, puis recommencez.',
  };

  /// Why a new device could not join this one, and what to do.
  static String hostProblem(SyncProblem problem) => switch (problem) {
    SyncProblem.connectionLost ||
    SyncProblem.timeout ||
    SyncProblem.unreachable ||
    SyncProblem.noOffer ||
    SyncProblem.busy =>
      'La connexion avec le nouvel appareil a été coupée. Gardez Pécule ouvert '
          'des deux côtés, puis recommencez là-bas.',
    SyncProblem.protocol =>
      'Un appareil a répondu de façon inattendue. Mettez Pécule à jour des '
          'deux côtés, puis recommencez là-bas.',
    SyncProblem.tampered => _tampered,
    SyncProblem.unsupportedVersion => '$_versions, puis recommencez là-bas.',
    SyncProblem.cannotListen => cannotListen,
    SyncProblem.unknownDevice ||
    SyncProblem.otherBudget ||
    SyncProblem.wrongKey ||
    SyncProblem.wrongCode ||
    SyncProblem.badInvite =>
      'Un appareil a donné un mauvais code. Vérifiez là-bas les chiffres '
          'saisis, puis recommencez.',
    SyncProblem.localOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que le nouveau. '
          'Mettez-la à jour ici, puis recommencez.',
    SyncProblem.peerOutdated =>
      'Le nouvel appareil a une version de Pécule plus ancienne. Mettez-la à '
          'jour là-bas, puis recommencez.',
    SyncProblem.clockSkew => '$_clocks, puis recommencez là-bas.',
    SyncProblem.sameDevice =>
      'Les deux appareils portent la même identité. Effacez les données de '
          'Pécule sur le nouveau dans les réglages de son système, puis '
          'recommencez.',
    SyncProblem.notEmpty || SyncProblem.peerNotEmpty =>
      'Le nouvel appareil contient déjà un budget, et deux budgets ne se '
          'mélangent pas. Supprimez-le d’abord là-bas, dans Réglages, Import '
          'et export.',
    SyncProblem.tooManyAttempts =>
      'Trop d’essais manqués\u00A0: ce code ne sert plus. Affichez-en un '
          'nouveau.',
    SyncProblem.offerExpired => 'Ce code a expiré. Affichez-en un nouveau.',
    SyncProblem.refused =>
      'Demande refusée. Le code reste valable\u00A0: recommencez là-bas si '
          'c’était une erreur.',
    SyncProblem.cancelled => 'Ce code ne sert plus. Affichez-en un nouveau.',
    SyncProblem.peerCancelled =>
      'Le nouvel appareil a abandonné. Recommencez là-bas quand vous voulez.',
    SyncProblem.storeFailed => '$_local, puis affichez un nouveau code.',
    SyncProblem.peerFailed =>
      'Le nouvel appareil n’a pas pu écrire le budget. Libérez-y de l’espace '
          'si besoin, relancez-y Pécule, puis recommencez.',
  };
}
