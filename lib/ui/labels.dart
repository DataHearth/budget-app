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
