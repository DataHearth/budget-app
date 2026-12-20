import '../budget/budget_math.dart';
import '../budget/schedule.dart';
import '../core/money.dart';
import '../core/month.dart';
import '../data/database.dart';
import '../import/classify.dart';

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
      final due = category.goalMonth;
      if (due == null) return null;
      final m = Month.parse(due);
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

String toAssignHint(BudgetMonth budget) {
  final toAssign = budget.toAssign;
  if (toAssign < 0) {
    return 'Reprenez ${formatCents(-toAssign)} dans une catégorie';
  }
  if (toAssign == 0) return 'Plus rien à répartir ce mois-ci';
  final count = budget.underfunded.length;
  if (count == 0) return 'Tous les objectifs du mois sont financés';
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

String reviewLines(int count) =>
    count > 1 ? '$count opérations à valider' : '1 opération à valider';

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

/// `9 lignes · 2 Ko`.
String fileMeta(int lines, int bytes) {
  final size = bytes < 1000
      ? '$bytes octets'
      : bytes < 1000000
      ? '${(bytes / 1000).round()} Ko'
      : '${(bytes / 1000000).toStringAsFixed(1).replaceAll('.', ',')} Mo';
  return '${lines > 1 ? '$lines lignes' : '$lines ligne'} · $size';
}

String importAction(int count) => switch (count) {
  0 => 'Rien à importer',
  1 => 'Importer 1 opération',
  _ => 'Importer $count opérations',
};

String missingColumns(List<String> missing) =>
    'Il manque ${missing.join(', ')}. Associez ces colonnes pour continuer.';

String lineStatusLabel(LineStatus status) => switch (status) {
  LineStatus.fresh => 'Nouvelle',
  LineStatus.match => 'Correspond à une saisie',
  LineStatus.duplicate => 'Doublon',
  LineStatus.unreadable => 'Illisible',
};

String lineStatusCount(LineStatus status, int count) {
  final many = count > 1;
  return switch (status) {
    LineStatus.fresh => '$count ${many ? 'nouvelles' : 'nouvelle'}',
    LineStatus.match =>
      '$count ${many ? 'correspondent' : 'correspond'} à une saisie',
    LineStatus.duplicate =>
      '$count ${many ? 'doublons ignorés' : 'doublon ignoré'}',
    LineStatus.unreadable =>
      '$count ${many ? 'lignes illisibles' : 'ligne illisible'}',
  };
}

/// `Du 28 nov. au 15 déc. 2026`, from two `YYYY-MM-DD` dates.
String dateRange(String from, String to) {
  final year = to.substring(0, 4);
  if (from == to) return 'Le ${shortDate(to)} $year';
  final sameYear = from.startsWith(year);
  return 'Du ${shortDate(from)}${sameYear ? '' : ' ${from.substring(0, 4)}'} '
      'au ${shortDate(to)} $year';
}

String linesRead(int count, {required int shown}) {
  final read = count > 1
      ? '$count lignes lues dans le fichier'
      : '$count ligne lue dans le fichier';
  return count > shown ? '$read, les $shown premières affichées.' : '$read.';
}

String importDoneTitle(int added) => switch (added) {
  0 => 'Aucune opération ajoutée',
  1 => '1 opération ajoutée',
  _ => '$added opérations ajoutées',
};

String importDoneText(
  ImportCounts counts, {
  required String account,
  required bool toReview,
  required bool presetSaved,
}) {
  String plural(int n, String one, String many) => '$n ${n > 1 ? many : one}';
  return [
    if (counts.added > 0)
      'Dans $account${toReview ? ', en attente dans «\u00A0À valider\u00A0».' : ', déjà validées.'}',
    if (counts.merged > 0)
      '${plural(counts.merged, 'fusionnée', 'fusionnées')} avec votre saisie.',
    '${plural(counts.duplicates, 'doublon ignoré', 'doublons ignorés')}, '
        '${plural(counts.unreadable, 'ligne illisible', 'lignes illisibles')}.',
    if (presetSaved) 'Modèle de colonnes enregistré.',
  ].join(' ');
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

  static String weekOf(DateTime monday) => 'Semaine du ${dayMonth(monday)}';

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
