// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String commonSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '$count sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String commonSelect(String name) {
    return 'Sélectionner $name';
  }

  @override
  String get commonKeep => 'Garder';

  @override
  String get commonNotYet => 'Cet écran n’est pas encore disponible.';

  @override
  String commonUndo(String label) {
    return 'Annuler : $label';
  }

  @override
  String commonLabelValue(String label, String value) {
    return '$label : $value';
  }

  @override
  String commonOverspentBy(String amount) {
    return 'Dépassement de $amount';
  }

  @override
  String commonAndOthers(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres',
      one: '$count autre',
    );
    return '$names et $_temp0';
  }

  @override
  String get commonEveryDay => 'Chaque jour';

  @override
  String get commonEveryWeek => 'Chaque semaine';

  @override
  String get commonEveryMonth => 'Chaque mois';

  @override
  String get commonEveryYear => 'Chaque année';

  @override
  String commonFileBytes(int count) {
    return '$count octets';
  }

  @override
  String commonFileKilobytes(int count) {
    return '$count Ko';
  }

  @override
  String commonFileMegabytes(String count) {
    return '$count Mo';
  }

  @override
  String commonWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations en attente',
      one: '1 opération en attente',
      zero: 'Aucune opération en attente',
    );
    return '$_temp0';
  }

  @override
  String commonUncategorized(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations',
      one: '1 opération',
    );
    return '$_temp0 sans catégorie';
  }

  @override
  String get commonDone => 'Terminé';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonName => 'Nom';

  @override
  String get commonCategoryName => 'Nom de la catégorie';

  @override
  String get commonAvailable => 'Disponible';

  @override
  String get commonSpent => 'Dépensé';

  @override
  String get commonAdd => 'Ajouter';

  @override
  String get commonNote => 'Note';

  @override
  String get commonBudget => 'Budget';

  @override
  String get commonThisMonth => 'Ce mois-ci';

  @override
  String get commonPeriod => 'Période';

  @override
  String get commonDate => 'Date';

  @override
  String get commonPayee => 'Tiers';

  @override
  String get commonAccount => 'Compte';

  @override
  String get commonAmount => 'Montant';

  @override
  String get commonToReview => 'À valider';

  @override
  String get commonEraseDigit => 'Effacer le dernier chiffre';

  @override
  String get commonLeftToAssign => 'Reste à attribuer';

  @override
  String get commonChooseCategory => 'Choisir une catégorie';

  @override
  String get commonPreviousMonth => 'Mois précédent';

  @override
  String get commonNextMonth => 'Mois suivant';

  @override
  String get commonCategory => 'Catégorie';

  @override
  String get commonGoal => 'Objectif';

  @override
  String get commonSeeAll => 'Tout voir';

  @override
  String get commonNoSpending => 'Aucune dépense ce mois-ci.';

  @override
  String get commonBackToBudget => 'Retour au budget';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonDue => 'Échéance';

  @override
  String get commonImportFile => 'Importer un fichier';

  @override
  String get commonBackToAccounts => 'Retour aux comptes';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonContinue => 'Continuer';

  @override
  String get commonImport => 'Importer';

  @override
  String get commonAddAccount => 'Ajouter un compte';

  @override
  String get commonBankLabel => 'Libellé bancaire';

  @override
  String get commonStatus => 'État';

  @override
  String get commonOutflows => 'Sorties';

  @override
  String get commonInflows => 'Entrées';

  @override
  String get commonFile => 'Fichier';

  @override
  String get commonType => 'Type';

  @override
  String get commonOpenReview => 'Ouvrir « À valider »';

  @override
  String get commonScheduled => 'Planifiées';

  @override
  String get commonScheduledTransactions => 'Opérations planifiées';

  @override
  String get commonSelectAll => 'Tout sélectionner';

  @override
  String get commonLater => 'Plus tard';

  @override
  String get commonDeleteTransaction => 'Supprimer cette opération ?';

  @override
  String get commonNoPayee => 'Sans tiers';

  @override
  String get commonTransfer => 'Virement';

  @override
  String get commonToAssign => 'À attribuer';

  @override
  String get commonNoCategory => 'Sans catégorie';

  @override
  String get commonAccounts => 'Comptes';

  @override
  String get commonAllAccounts => 'Tous les comptes';

  @override
  String get commonStatistics => 'Statistiques';

  @override
  String get commonBank => 'Banque';

  @override
  String get commonBankSync => 'Synchro bancaire';

  @override
  String get commonSettings => 'Réglages';

  @override
  String get commonMore => 'Plus';

  @override
  String get commonNewBudget => 'Nouveau budget';

  @override
  String get commonExportFailed => 'L’export n’a pas pu être enregistré';

  @override
  String get commonCategories => 'Catégories';

  @override
  String get commonToday => 'Aujourd’hui';

  @override
  String get commonGoals => 'Objectifs';

  @override
  String get commonGroup => 'Groupe';

  @override
  String get commonAssets => 'Actifs';

  @override
  String get commonDebts => 'Dettes';

  @override
  String get commonNetWorth => 'Patrimoine net';

  @override
  String get commonBalance => 'Solde';

  @override
  String get commonTransactions => 'Opérations';

  @override
  String get commonBudgetName => 'Nom du budget';

  @override
  String get commonCurrency => 'Devise';

  @override
  String get commonNumberFormat => 'Format des nombres';

  @override
  String get commonWeekStart => 'Premier jour de la semaine';

  @override
  String get commonMonthStart => 'Début du mois budgétaire';

  @override
  String get commonExport => 'Exporter';

  @override
  String get commonNever => 'Jamais';

  @override
  String get commonFrequency => 'Fréquence';

  @override
  String get commonRestore => 'Restaurer';

  @override
  String get commonShow => 'Afficher';

  @override
  String get commonSearchPayee => 'Rechercher un tiers';

  @override
  String get commonRemove => 'Retirer';

  @override
  String get commonBankFileText =>
      'CSV, OFX, QFX ou QIF téléchargé depuis votre banque.';

  @override
  String get commonYnabBudget => 'Reprendre un budget YNAB';

  @override
  String get commonTracking => 'Suivi';

  @override
  String get commonSync => 'Synchroniser';

  @override
  String get commonConnectBank => 'Connecter une banque';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonManualAccount => 'Compte manuel';

  @override
  String get commonCurrentBalance => 'Solde courant';

  @override
  String get commonUncleared => 'Non pointé';

  @override
  String get commonReconcile => 'Vérifier le solde';

  @override
  String get commonReconcileShort => 'Vérifier';

  @override
  String get commonNoTransactions => 'Aucune opération pour l’instant.';

  @override
  String get commonNotAnAmount => 'Ce n’est pas un montant.';

  @override
  String get commonNewTransaction => 'Nouvelle opération';

  @override
  String get commonFlag => 'Marqueur';

  @override
  String get commonOutflow => 'Sortie';

  @override
  String get commonInflow => 'Entrée';

  @override
  String get commonCleared => 'Pointée';

  @override
  String get commonMerge => 'Fusionner';

  @override
  String get commonKeepBoth => 'Garder les deux';

  @override
  String get commonCategorize => 'Catégoriser';

  @override
  String get commonApprove => 'Valider';

  @override
  String get commonAddLine => 'Ajouter une ligne';

  @override
  String get commonPairedDevices => 'Appareils appairés';

  @override
  String dateMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'janvier',
      '2': 'février',
      '3': 'mars',
      '4': 'avril',
      '5': 'mai',
      '6': 'juin',
      '7': 'juillet',
      '8': 'août',
      '9': 'septembre',
      '10': 'octobre',
      '11': 'novembre',
      'other': 'décembre',
    });
    return '$_temp0';
  }

  @override
  String dateShortMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'janv.',
      '2': 'févr.',
      '3': 'mars',
      '4': 'avr.',
      '5': 'mai',
      '6': 'juin',
      '7': 'juil.',
      '8': 'août',
      '9': 'sept.',
      '10': 'oct.',
      '11': 'nov.',
      'other': 'déc.',
    });
    return '$_temp0';
  }

  @override
  String dateWeekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      '1': 'lundi',
      '2': 'mardi',
      '3': 'mercredi',
      '4': 'jeudi',
      '5': 'vendredi',
      '6': 'samedi',
      'other': 'dimanche',
    });
    return '$_temp0';
  }

  @override
  String dateShortWeekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      '1': 'lun.',
      '2': 'mar.',
      '3': 'mer.',
      '4': 'jeu.',
      '5': 'ven.',
      '6': 'sam.',
      'other': 'dim.',
    });
    return '$_temp0';
  }

  @override
  String dateMonthYear(String month, int year) {
    return '$month $year';
  }

  @override
  String dateShort(int day, String month) {
    return '$day $month';
  }

  @override
  String dateDayMonth(int day, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day',
      one: '1er',
    );
    return '$_temp0 $month';
  }

  @override
  String dateWithYear(String date, int year) {
    return '$date $year';
  }

  @override
  String dateDayOfMonth(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {'1': '1er', 'other': '$day'});
    return '$_temp0';
  }

  @override
  String datePeriod(String first, String last) {
    return '$first – $last';
  }

  @override
  String dateTheDay(String day) {
    return 'le $day';
  }

  @override
  String dateOnTheDay(String day) {
    return 'le $day';
  }

  @override
  String dateOnWeekday(String weekday) {
    return 'le $weekday';
  }

  @override
  String dateOnDate(String date) {
    return 'le $date';
  }

  @override
  String dateTime(String hour, String minute) {
    return '$hour h $minute';
  }

  @override
  String dateTodayAt(String time) {
    return 'Aujourd’hui, $time';
  }

  @override
  String dateYesterdayAt(String time) {
    return 'Hier, $time';
  }

  @override
  String get dateJustNow => 'à l’instant';

  @override
  String dateMinutesAgo(int count) {
    return 'il y a $count min';
  }

  @override
  String dateHoursAgo(int count) {
    return 'il y a $count h';
  }

  @override
  String get dateYesterday => 'hier';

  @override
  String dateDaysAgo(int count) {
    return 'il y a $count jours';
  }

  @override
  String numberPercent(String value) {
    return '$value %';
  }

  @override
  String get numberDecimalSeparator => ',';

  @override
  String numberThousands(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString';
  }

  @override
  String get currencyEur => 'EUR — euro (€)';

  @override
  String get currencyChf => 'CHF — franc suisse';

  @override
  String get currencyGbp => 'GBP — livre sterling (£)';

  @override
  String get currencyUsd => 'USD — dollar américain (\$)';

  @override
  String get accountsImportSub => 'CSV, OFX, QFX ou QIF de votre banque';

  @override
  String get accountsManual => 'Manuel';

  @override
  String get accountsNoBank => 'Sans banque liée';

  @override
  String get accountsClosedFold => 'Comptes clôturés';

  @override
  String get accountsReopen => 'Rouvrir';

  @override
  String get accountsHide => 'Masquer';

  @override
  String get accountsSelected => 'Compte sélectionné';

  @override
  String get accountsSynced => 'Synchronisé';

  @override
  String get accountsCleared => 'Solde pointé';

  @override
  String get accountsLastSync => 'Dernière synchro';

  @override
  String get accountsLastReconcile => 'Dernière vérification';

  @override
  String get accountsInBudget => 'Compté dans le budget';

  @override
  String get accountsCounted => 'Oui';

  @override
  String get accountsTrackedOnly => 'Non, suivi seulement';

  @override
  String get accountsOpen => 'Ouvrir les opérations';

  @override
  String get accountsRecent => 'Dernières opérations';

  @override
  String get accountsAddOne => 'En ajouter une';

  @override
  String get accountsManage => 'Gérer le compte';

  @override
  String get accountsRename => 'Renommer le compte';

  @override
  String get accountsClose => 'Clôturer le compte';

  @override
  String get accountsCloseText =>
      'Il quitte les listes et garde son historique. Vous pourrez le rouvrir.';

  @override
  String get accountsCloseBlocked =>
      'Ramenez son solde à zéro pour le clôturer.';

  @override
  String get accountsLinkBank => 'Lier à un compte bancaire';

  @override
  String get accountsLinkBankText =>
      'Ses opérations arriveront de la banque, dans « À valider ».';

  @override
  String get accountsConnectBankText =>
      'Connectez une banque, puis choisissez ce compte à l’étape « Associer les comptes ».';

  @override
  String get accountsReopenAccount => 'Rouvrir le compte';

  @override
  String get accountsDelete => 'Supprimer le compte';

  @override
  String get accountsCashHint =>
      'Compté dans le budget : son solde s’ajoute au « Reste à attribuer ».';

  @override
  String get accountsCreditHint =>
      'Les dépenses par carte sont mises de côté automatiquement dans une catégorie de paiement dédiée.';

  @override
  String get accountsTrackingHint =>
      'Suivi seulement : visible dans votre patrimoine net, jamais dans le budget.';

  @override
  String accountsReviewSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes bancaires en attente',
      one: '$count ligne bancaire en attente',
      zero: 'Rien à valider',
    );
    return '$_temp0';
  }

  @override
  String accountsSyncedAgo(String when) {
    return 'Synchronisé $when';
  }

  @override
  String accountsManualLine(String type) {
    return '$type · Manuel';
  }

  @override
  String accountsPin(String name) {
    return 'Épingler $name';
  }

  @override
  String accountsUnpin(String name) {
    return 'Désépingler $name';
  }

  @override
  String accountsClosedLine(String type, String month) {
    return '$type · Clôturé en $month';
  }

  @override
  String accountsHiddenClosed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes clôturés masqués',
      one: '$count compte clôturé masqué',
    );
    return '$_temp0';
  }

  @override
  String get accountsCashFamily => 'Liquidités';

  @override
  String get accountsCreditFamily => 'Crédit';

  @override
  String accountsDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get accountsDeleteText =>
      'Ses opérations sont supprimées avec lui : son solde sort du budget et les dépenses qu’il portait ne comptent plus dans leurs catégories.';

  @override
  String get accountsEmptyTitle => 'Aucun compte pour l’instant';

  @override
  String get accountsEmptyText =>
      'Ajoutez ceux que vous utilisez, avec leur solde d’aujourd’hui. L’argent des comptes courants, d’épargne et d’espèces devient votre « Reste à attribuer ».';

  @override
  String get accountsNameHint => 'Compte joint';

  @override
  String get accountsNameMissing => 'Donnez un nom au compte.';

  @override
  String get accountsBalanceToday => 'Solde aujourd’hui';

  @override
  String get accountsLoanTerms => 'Intérêts et frais du prêt';

  @override
  String get accountsLoanTermsText =>
      'Taux, assurance et autres frais, déduits à chaque mensualité.';

  @override
  String get accountsLoanRate => 'Taux d’intérêt annuel (%)';

  @override
  String get accountsLoanInsurance => 'Assurance par mois';

  @override
  String get accountsLoanOther => 'Autre, par mois';

  @override
  String get accountsLoanHint =>
      'Déduits de chaque mensualité, dès ce mois-ci. « Autre » s’ajoute à la dette ; mettez un moins pour une réduction.';

  @override
  String get accountsLoanRateInvalid => 'Un taux entre 0 et 99,999.';

  @override
  String get accountsCreate => 'Créer le compte';

  @override
  String get accountsColumnSync => 'Synchro';

  @override
  String get accountsColumnReconciled => 'Vérifié';

  @override
  String get bankSubtitle => 'Accès en lecture seule, via Enable Banking';

  @override
  String get bankAddBank => 'Ajouter une banque';

  @override
  String get bankRatherImport => 'Plutôt importer un fichier';

  @override
  String get bankConnections => 'Connexions';

  @override
  String get bankConfiguration => 'Configuration';

  @override
  String get bankLog => 'Journal de synchro';

  @override
  String get bankLogEmpty => 'Aucune synchro pour l’instant.';

  @override
  String bankAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString nouvelles opérations',
      one: '$countString nouvelle opération',
      zero: 'Rien de nouveau',
    );
    return '$_temp0';
  }

  @override
  String get bankExpiredEntry => 'Consentement expiré : synchro en pause';

  @override
  String get bankClosedEntry => 'Déconnectée : accès retiré à la banque';

  @override
  String get bankAppTitle => 'Application Enable Banking';

  @override
  String get bankQuerying => 'Interrogation de la banque…';

  @override
  String get bankSyncing => 'Synchronisation…';

  @override
  String get bankKeyMissing => 'Clé absente';

  @override
  String get bankKeyMissingHere => 'Clé absente sur cet appareil';

  @override
  String get bankKeyMissingTitle => 'Il manque la clé de votre banque';

  @override
  String bankKeyMissingText(String banks) {
    return 'Votre budget est relié à $banks depuis un autre appareil, mais la clé Enable Banking (.pem) ne quitte jamais l’appareil où elle a été saisie. Ajoutez-la ici pour que cet appareil interroge aussi la banque. Sinon, il recevra les opérations des autres appareils, à chaque synchro.';
  }

  @override
  String get bankKeyMissingNote =>
      'Cet appareil n’a pas la clé Enable Banking : il ne peut pas interroger la banque, et reçoit seulement les opérations de vos autres appareils.';

  @override
  String get bankKeyAdd => 'Ajouter la clé';

  @override
  String get bankConsent => 'Consentement';

  @override
  String bankValidUntil(String day) {
    return 'Valable jusqu’au $day';
  }

  @override
  String bankEndedOn(String day) {
    return 'Terminé le $day';
  }

  @override
  String get bankRenew => 'Renouveler';

  @override
  String bankDaysLeft(int left, int total, int notice) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'jours restants',
      one: 'jour restant',
      zero: 'jours restants',
    );
    return ' $_temp0 sur $total. Un rappel arrive $notice jours avant la fin.';
  }

  @override
  String get bankExpiredText =>
      'La synchro est en pause. Renouvelez le consentement pour la reprendre.';

  @override
  String get bankWhatIfExpires => 'Que se passe-t-il à l’expiration ?';

  @override
  String get bankExpiryText =>
      'La synchro se met en pause. Rien n’est supprimé : comptes, opérations et catégories restent tels quels. Pour reprendre, reconnectez-vous chez votre banque ; les jours manqués sont récupérés à la synchro suivante. En attendant, vous pouvez saisir vos opérations à la main ou importer un fichier.';

  @override
  String get bankLinked => 'Comptes liés';

  @override
  String get bankNoLinks => 'Aucun compte lié.';

  @override
  String get bankUnlinked => 'Non lié';

  @override
  String get bankChangeAccount => 'Changer de compte';

  @override
  String get bankPickAccount => 'Choisir un compte';

  @override
  String get bankNoAccount => 'Aucun compte';

  @override
  String get bankNoBankAccount => 'Aucun compte bancaire';

  @override
  String bankAlreadyLinked(String name) {
    return 'Déjà lié à $name';
  }

  @override
  String bankOfAccount(String name) {
    return 'Compte bancaire de $name';
  }

  @override
  String bankReplacedTitle(String name) {
    return 'Garder « $name » ?';
  }

  @override
  String bankReplacedText(String old, String target) {
    return 'La banque alimentera désormais « $target ». Si « $old » est le même compte, supprimez-le avec ses opérations : sinon elles compteraient deux fois. Si c’est un autre compte, gardez-le ; il ne sera plus synchronisé.';
  }

  @override
  String bankSince(String day) {
    return 'Depuis le $day';
  }

  @override
  String bankImportOf(String name) {
    return 'Importer les opérations de $name';
  }

  @override
  String bankSinceOf(String name, String day) {
    return 'Début de la synchro de $name : $day. Changer';
  }

  @override
  String get bankFrequencyText =>
      'Les nouvelles lignes arrivent dans « À valider », jamais directement dans le budget.';

  @override
  String get bankFrequencyGroup => 'Fréquence de synchro';

  @override
  String get bankDisconnect => 'Déconnecter cette banque';

  @override
  String bankDisconnectTitle(String bank) {
    return 'Déconnecter $bank ?';
  }

  @override
  String bankDisconnectText(String bank) {
    return 'Pécule cesse de lire vos comptes chez $bank et y retire son accès. Vos comptes, opérations et catégories restent tels quels.';
  }

  @override
  String get bankDisconnectConfirm => 'Déconnecter';

  @override
  String get bankKept => 'Accès conservés';

  @override
  String bankKeptText(String day) {
    return 'Accordé pour un budget supprimé depuis. Valable jusqu’au $day.';
  }

  @override
  String get bankKeptResume => 'Utiliser ici';

  @override
  String get bankKeptReading => 'Lecture des comptes partagés…';

  @override
  String bankKeptLapsed(String bank) {
    return '$bank ne reconnaît plus l’accès accordé : autorisez-le de nouveau.';
  }

  @override
  String get bankKeptWithdraw => 'Retirer l’accès';

  @override
  String bankKeptWithdrawTitle(String bank) {
    return 'Retirer l’accès à $bank ?';
  }

  @override
  String bankKeptWithdrawText(String bank) {
    return 'Pécule ne pourra plus lire vos comptes chez $bank sans une nouvelle autorisation.';
  }

  @override
  String get bankNoConnection => 'Aucune banque connectée';

  @override
  String get bankNoConnectionText =>
      'Connectez une banque : ses opérations arrivent d’elles-mêmes dans « À valider », jamais directement dans le budget.';

  @override
  String get bankNotConfigured => 'Aucun fournisseur configuré';

  @override
  String get bankNotConfiguredText =>
      'Pour joindre une banque, Pécule passe par votre propre application Enable Banking. Renseignez d’abord son identifiant et sa clé privée.';

  @override
  String get bankConfigure => 'Configurer Enable Banking';

  @override
  String get bankAppIntro =>
      'Pécule joint votre banque par l’intermédiaire de votre propre application Enable Banking. Créez-la dans votre compte Enable Banking, puis indiquez ici son identifiant et sa clé privée. La clé reste sur cet appareil : elle n’est ni synchronisée, ni sauvegardée, et n’est envoyée à personne. Seules les signatures faites avec elle partent vers Enable Banking.';

  @override
  String get bankAppId => 'Identifiant de l’application';

  @override
  String get bankNotSet => 'Non renseigné';

  @override
  String get bankFill => 'Renseigner';

  @override
  String get bankKey => 'Clé privée (.pem)';

  @override
  String get bankKeyLoaded => 'Chargée';

  @override
  String get bankNoKey => 'Aucune clé chargée';

  @override
  String get bankReplace => 'Remplacer';

  @override
  String get bankLoad => 'Charger';

  @override
  String get bankKeyTypes => 'Clé privée PEM';

  @override
  String get bankBadKey =>
      'Ce fichier n’est pas une clé privée RSA au format PEM, non chiffrée.';

  @override
  String get bankRedirect => 'URL de redirection';

  @override
  String get bankRedirectText =>
      'À déclarer telle quelle parmi les URL de redirection de votre application Enable Banking. Celle proposée, une page de Pécule hébergée par GitHub, ramène à cet appareil : Pécule reçoit la réponse de la banque sans rien vous demander. Avec une autre, vous copiez l’adresse de retour vous-même.';

  @override
  String get bankBadRedirect =>
      'Saisissez une adresse complète, en https://, ou en http://localhost avec un port.';

  @override
  String get bankCopy => 'Copier';

  @override
  String get bankCopied => 'Copié';

  @override
  String get bankEnvironment => 'Environnement';

  @override
  String get bankEnvironmentText =>
      'Le bac à sable utilise des banques de test et des comptes fictifs. La production joint les vraies banques. Il est fixé à la création de l’application chez Enable Banking : le test de connexion le lit.';

  @override
  String get bankSandbox => 'Bac à sable';

  @override
  String get bankProduction => 'Production';

  @override
  String get bankEnvironmentUnknown => 'Pas encore lu';

  @override
  String get bankTest => 'Tester la connexion';

  @override
  String get bankTesting => 'Test en cours…';

  @override
  String get bankAccepted => 'Application acceptée par Enable Banking';

  @override
  String get bankTestRefused =>
      'Enable Banking refuse l’identifiant ou la clé.';

  @override
  String get bankTestInactive =>
      'L’application n’est pas active chez Enable Banking.';

  @override
  String get bankTestRedirect =>
      'Cette URL de redirection n’est pas déclarée dans l’application.';

  @override
  String get bankTestUnreachable =>
      'Enable Banking n’a pas répondu. Vérifiez la connexion à Internet.';

  @override
  String get bankTestTooMany =>
      'Trop de demandes envoyées à Enable Banking : réessayez plus tard.';

  @override
  String get bankIncomplete => 'Renseignez l’identifiant et la clé d’abord.';

  @override
  String bankStepLine(int step, int steps) {
    return 'Étape $step sur $steps';
  }

  @override
  String get bankPickTitle => 'Choisir votre banque';

  @override
  String get bankConsentTitle => 'Autoriser la lecture';

  @override
  String get bankWaitingTitle => 'En attente de votre banque';

  @override
  String get bankMapTitle => 'Associer les comptes';

  @override
  String get bankDoneTitle => 'C’est prêt';

  @override
  String get bankCountry => 'Pays';

  @override
  String get bankCountryLabel => 'Pays de la banque';

  @override
  String get bankSearch => 'Rechercher une banque';

  @override
  String get bankNoBanks =>
      'Aucune banque ne correspond. Vérifiez l’orthographe, ou importez un fichier.';

  @override
  String get bankLoadingBanks => 'Chargement des banques…';

  @override
  String get bankBanksFailed => 'La liste des banques n’a pas pu être lue.';

  @override
  String bankContinueTo(String bank) {
    return 'Continuer vers $bank';
  }

  @override
  String get bankConsentIntro =>
      'Vous allez autoriser Pécule à lire vos comptes chez ';

  @override
  String get bankWaitingHead => 'Terminez dans votre navigateur…';

  @override
  String get bankReturnText =>
      'Votre banque vous renvoie ensuite vers votre URL de redirection. Copiez l’adresse complète de cette page et collez-la ici.';

  @override
  String get bankReturnAlone =>
      'Pécule continue tout seul dès que votre banque a répondu. Si votre navigateur affiche une erreur à la fin, copiez l’adresse complète de la page et collez-la ici.';

  @override
  String get bankPageGranted => 'Votre banque a donné son accord';

  @override
  String get bankPageDenied => 'L’accès n’a pas été accordé';

  @override
  String get bankPageBack =>
      'Vous pouvez fermer cette page et revenir dans Pécule.';

  @override
  String get bankReturnField => 'Adresse de retour';

  @override
  String get bankCopyLink => 'Copier le lien';

  @override
  String get bankReturnInvalid =>
      'Cette adresse ne contient pas de code d’autorisation.';

  @override
  String get bankReturnForeign =>
      'Cette adresse ne vient pas de cette demande : recommencez depuis Pécule.';

  @override
  String bankDenied(String reason) {
    return 'La banque n’a pas donné l’accès : $reason';
  }

  @override
  String get bankFinished => 'J’ai terminé chez ma banque';

  @override
  String bankShared(String bank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes',
      one: '1 compte',
    );
    return '$bank a partagé $_temp0. Choisissez où va chacun.';
  }

  @override
  String get bankSharedNone => 'La banque n’a partagé aucun compte.';

  @override
  String bankDestination(String name) {
    return 'Destination de $name';
  }

  @override
  String bankExisting(String name) {
    return 'Compte existant : $name';
  }

  @override
  String get bankNewAccount => 'Créer un nouveau compte';

  @override
  String get bankSkip => 'Ne pas importer ce compte';

  @override
  String get bankDuplicatesNote =>
      'Les doublons sont détectés. Une ligne bancaire de même montant qu’une opération déjà saisie, à quelques jours près, lui est associée : elle n’est pas ajoutée une seconde fois.';

  @override
  String bankConnectAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connecter $count comptes',
      one: 'Connecter $count compte',
      zero: 'Aucun compte à connecter',
    );
    return '$_temp0';
  }

  @override
  String get bankConnecting => 'Connexion en cours…';

  @override
  String bankConnected(String bank) {
    return '$bank est connectée';
  }

  @override
  String bankRenewed(String bank) {
    return '$bank est reconnectée';
  }

  @override
  String get bankWaitingLines => 'Lignes en attente dans « À valider »';

  @override
  String get bankNextAuto => 'Prochaine synchro automatique';

  @override
  String get bankConnectChoiceText =>
      'Soldes et opérations arrivent tout seuls, via Enable Banking.';

  @override
  String get bankManualChoiceText =>
      'Saisissez les opérations vous-même ou importez des fichiers CSV, OFX, QFX et QIF.';

  @override
  String get bankRefused =>
      'La banque refuse l’accès : renouvelez le consentement';

  @override
  String get bankTooMany =>
      'Trop de demandes : la banque limite les synchros, nouvel essai plus tard';

  @override
  String get bankRejected => 'La demande a été refusée';

  @override
  String get bankUnreachable =>
      'La banque n’a pas répondu, nouvel essai plus tard';

  @override
  String get bankAppNotSet => 'Non configurée';

  @override
  String get bankAppNoKey => 'Clé privée à charger';

  @override
  String get bankAppNoId => 'Identifiant à renseigner';

  @override
  String get bankAppNotTested => 'Non testée';

  @override
  String bankAppReady(String environment) {
    return '$environment · clé chargée';
  }

  @override
  String bankAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes',
      one: '$count compte',
      zero: '$count comptes',
    );
    return '$_temp0';
  }

  @override
  String bankSyncedShort(String when) {
    return 'synchro $when';
  }

  @override
  String get bankNeverSyncedShort => 'jamais synchronisée';

  @override
  String bankSynced(String when) {
    return 'Synchronisée $when';
  }

  @override
  String get bankNeverSynced => 'Jamais synchronisée';

  @override
  String get bankAccountNeverSynced => 'Jamais synchronisé';

  @override
  String get bankStatusConnected => 'Connectée';

  @override
  String get bankStatusRenew => 'À renouveler';

  @override
  String get bankStatusFailing => 'En erreur';

  @override
  String get bankStatusExpired => 'Expirée';

  @override
  String get bankManual => 'Manuelle';

  @override
  String bankEveryMinutes(int count) {
    return 'Toutes les $count min';
  }

  @override
  String bankEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count h',
      one: 'Toutes les heures',
    );
    return '$_temp0';
  }

  @override
  String bankEveryDays(int count) {
    return 'Tous les $count jours';
  }

  @override
  String bankEveryWeeks(int count) {
    return 'Toutes les $count semaines';
  }

  @override
  String get bankUnitMinutes => 'minutes';

  @override
  String get bankUnitHours => 'heures';

  @override
  String get bankUnitDays => 'jours';

  @override
  String get bankUnitWeeks => 'semaines';

  @override
  String bankFrequencyHours(int count) {
    return '$count h';
  }

  @override
  String get bankFrequencyDay => '1 jour';

  @override
  String get bankFrequencyCustom => 'Autre';

  @override
  String get bankFrequencyOpen =>
      'Tant que Pécule est ouvert, sinon dès sa prochaine ouverture.';

  @override
  String get bankFrequencyCount => 'Intervalle';

  @override
  String get bankFrequencyUnit => 'Unité';

  @override
  String get bankFrequencyInvalid => 'Choisissez entre 15 minutes et un an.';

  @override
  String get bankFrequencyLimit =>
      'Beaucoup de banques n’autorisent que 4 synchros automatiques par jour. Au-delà, elles les refusent un moment, et Pécule réessaie plus tard.';

  @override
  String get bankFrance => 'France';

  @override
  String get bankBelgium => 'Belgique';

  @override
  String get bankGermany => 'Allemagne';

  @override
  String get bankSpain => 'Espagne';

  @override
  String get bankItaly => 'Italie';

  @override
  String get bankLuxembourg => 'Luxembourg';

  @override
  String get bankNetherlands => 'Pays-Bas';

  @override
  String get bankPortugal => 'Portugal';

  @override
  String get bankFactSite => 'Vous vous connectez sur le site de votre banque';

  @override
  String bankFactSiteText(String bank) {
    return 'Pécule vous envoie chez $bank et attend. Vous validez là-bas, avec vos codes habituels.';
  }

  @override
  String get bankFactPassword => 'Votre mot de passe reste chez votre banque';

  @override
  String get bankFactPasswordText =>
      'Pécule ne le voit jamais et ne le conserve pas.';

  @override
  String get bankFactReadOnly => 'Lecture seule';

  @override
  String get bankFactReadOnlyText =>
      'Soldes et opérations uniquement. Aucun paiement ni virement ne peut partir d’ici.';

  @override
  String bankFactDays(int days) {
    return 'Jusqu’à $days jours, puis à renouveler';
  }

  @override
  String get bankFactDaysText =>
      'Votre banque fixe la durée exacte. Vous pouvez retirer votre consentement à tout moment.';

  @override
  String bankWaitingOpened(String bank) {
    return '$bank s’est ouverte dans votre navigateur. Connectez-vous et autorisez l’accès en lecture.';
  }

  @override
  String bankWaitingLink(String bank) {
    return 'Ouvrez ce lien dans votre navigateur, connectez-vous chez $bank et autorisez l’accès en lecture.';
  }

  @override
  String get bankFlowRefused =>
      'Enable Banking refuse la demande. Vérifiez l’application dans Configuration.';

  @override
  String get bankFlowTooMany => 'Trop de demandes : réessayez dans un moment.';

  @override
  String get bankFlowRejected =>
      'La demande a été refusée. Le code a peut-être déjà servi : recommencez l’autorisation.';

  @override
  String get bankMapRejected =>
      'La banque n’a pas donné les opérations demandées. Choisissez une date de début plus récente, puis réessayez.';

  @override
  String get bankHistoryLoading => 'Lecture de l’historique…';

  @override
  String bankHistorySince(String day) {
    return 'Opérations disponibles depuis le $day';
  }

  @override
  String get bankHistoryNone => 'Aucune opération disponible';

  @override
  String get bankCard => 'Carte';

  @override
  String get bankOther => 'Autre';

  @override
  String bankInMinutes(int count) {
    return 'dans $count minutes';
  }

  @override
  String bankInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dans $count heures',
      one: 'dans $count heure',
    );
    return '$_temp0';
  }

  @override
  String bankInDays(int count) {
    return 'dans $count jours';
  }

  @override
  String bankInWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dans $count semaines',
      one: 'dans $count semaine',
    );
    return '$_temp0';
  }

  @override
  String get bankRenewConsent => 'Consentement à renouveler';

  @override
  String get budgetAutoAssign => 'Attribution automatique';

  @override
  String get budgetAutoTool => 'Attribution auto';

  @override
  String get budgetAutoOptions => 'Options d’attribution automatique';

  @override
  String get budgetMovesTool => 'Derniers déplacements';

  @override
  String get budgetNoChange => 'Aucun changement';

  @override
  String get budgetPreview => 'Aperçu';

  @override
  String get budgetNothingWouldChange => 'Rien ne changerait';

  @override
  String get budgetToAssignAfter => 'Reste à attribuer ensuite';

  @override
  String get budgetPickOption => 'Choisir une option';

  @override
  String get budgetNothingToApply => 'Rien à appliquer';

  @override
  String budgetChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories modifiées',
      one: '$count catégorie modifiée',
    );
    return '$_temp0';
  }

  @override
  String budgetOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'et $count autres',
      one: 'et $count autre',
    );
    return '$_temp0';
  }

  @override
  String budgetApplyTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Appliquer à $count catégories',
      one: 'Appliquer à $count catégorie',
    );
    return '$_temp0';
  }

  @override
  String get budgetFrom => 'De :';

  @override
  String get budgetTo => 'Vers :';

  @override
  String get budgetNoMoves => 'Aucun déplacement ce mois-ci.';

  @override
  String get budgetUndoTool => 'Annuler';

  @override
  String budgetUndoMove(String amount, String to) {
    return 'Annuler le déplacement de $amount vers $to';
  }

  @override
  String budgetCopyTo(String month) {
    return 'Copier ce budget vers $month';
  }

  @override
  String budgetCopyBatch(String month) {
    return 'Copie du budget vers $month';
  }

  @override
  String budgetMonthNote(String month) {
    return 'Note de $month';
  }

  @override
  String get budgetMonthNoteHint =>
      'Prime ce mois-ci, révision de la voiture, départ dans deux semaines…';

  @override
  String get budgetOptions => 'Options de la catégorie';

  @override
  String get budgetRename => 'Renommer';

  @override
  String get budgetRenameSub => 'Changer le nom de cette catégorie';

  @override
  String get budgetMoveGroup => 'Déplacer vers un autre groupe';

  @override
  String budgetInGroup(String group) {
    return 'Actuellement dans $group';
  }

  @override
  String get budgetPickGroup => 'Déplacer vers un groupe';

  @override
  String get budgetHide => 'Masquer la catégorie';

  @override
  String get budgetHideSub => 'Conserve l’historique, la retire du budget';

  @override
  String get budgetRemove => 'Supprimer la catégorie';

  @override
  String get budgetRemoveSub =>
      'Son argent retourne dans « Reste à attribuer »';

  @override
  String get budgetRenameTitle => 'Renommer la catégorie';

  @override
  String budgetRemoveTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get budgetDetails => 'Détails';

  @override
  String get budgetDetail => 'Détail du disponible';

  @override
  String get budgetNoGoalHint =>
      'Un objectif indique combien attribuer chaque mois.';

  @override
  String get budgetHistory => '6 derniers mois';

  @override
  String get budgetAssigned => 'Attribué';

  @override
  String budgetHistoryLabel(String first, String last, String note) {
    return 'Attribué et dépensé par mois, de $first à $last. $note';
  }

  @override
  String get budgetMonthActivity => 'Activité du mois';

  @override
  String get budgetNoActivity =>
      'Aucune dépense dans cette catégorie ce mois-ci.';

  @override
  String budgetPending(String account) {
    return 'En attente de validation · $account';
  }

  @override
  String get budgetNoteHint => 'À quoi sert cet argent, rappels…';

  @override
  String get budgetThreeMonths => '3 mois';

  @override
  String get budgetTwelveMonths => '12 mois';

  @override
  String get budgetAddTransaction => 'Ajouter une opération';

  @override
  String get budgetNoTransactions =>
      'Aucune opération dans cette catégorie sur cette période.';

  @override
  String budgetPrevious(String name) {
    return 'Catégorie précédente : $name';
  }

  @override
  String budgetNext(String name) {
    return 'Catégorie suivante : $name';
  }

  @override
  String get budgetRepeat => 'Recommencer une fois atteint';

  @override
  String get budgetRepeatSub => 'Pour une dépense qui revient chaque année';

  @override
  String get budgetSnooze => 'Mettre en pause ce mois-ci';

  @override
  String budgetSnoozeSub(String month) {
    return 'Ne plus rien demander avant $month';
  }

  @override
  String get budgetSnoozed => 'En pause : rien n’est demandé ce mois-ci.';

  @override
  String get budgetNothingOver => 'Aucune catégorie n’est dépassée ce mois-ci.';

  @override
  String get budgetFillGoal => 'Compléter l’objectif';

  @override
  String get budgetLikeLastMonth => 'Comme le mois dernier';

  @override
  String get budgetAverageSpent => 'Dépense moyenne';

  @override
  String get budgetTypeOperator =>
      ' · tapez + − * / dans le champ pour changer d’opération';

  @override
  String get budgetOpAddHint => 'Montant à ajouter';

  @override
  String get budgetOpTake => 'Reprendre';

  @override
  String get budgetOpTakeHint => 'Montant à reprendre';

  @override
  String get budgetOpTimes => 'Multiplier';

  @override
  String get budgetOpTimesHint => 'Multiplier l’attribué par';

  @override
  String get budgetOpDivide => 'Diviser';

  @override
  String get budgetOpDivideHint => 'Diviser l’attribué par';

  @override
  String get budgetAssignedCalc => 'Attribué :';

  @override
  String budgetAssignTo(String name) {
    return 'Attribuer à $name';
  }

  @override
  String budgetAvailableIn(String name) {
    return 'Disponible · $name';
  }

  @override
  String get budgetEnterAmount => 'Saisir un montant';

  @override
  String get budgetAssign => 'Attribuer';

  @override
  String get budgetCurrentMonthSuffix => ' · mois en cours';

  @override
  String budgetReadError(String error) {
    return 'Le budget n’a pas pu être lu : $error';
  }

  @override
  String get budgetPickMonth => 'Choisir un mois';

  @override
  String get budgetReviewOps => 'Opérations à valider';

  @override
  String get budgetNoCategories =>
      'Aucune catégorie pour l’instant. Créez-les dans les réglages.';

  @override
  String get budgetNoMatch => 'Aucune catégorie ne correspond à ce filtre.';

  @override
  String get budgetAddCategory => 'Ajouter une catégorie';

  @override
  String get budgetFix => 'Corriger';

  @override
  String get budgetFilterAll => 'Toutes';

  @override
  String get budgetFilterUnder => 'À compléter';

  @override
  String get budgetFilterOver => 'Dépassées';

  @override
  String get budgetFilterBalance => 'Avec solde';

  @override
  String get budgetFilter => 'Filtrer les catégories';

  @override
  String budgetAssignMoneyTo(String name) {
    return 'Attribuer de l’argent à $name';
  }

  @override
  String get budgetNothingToUndo => 'Rien à annuler';

  @override
  String budgetUndo(String label) {
    return 'Annuler : $label';
  }

  @override
  String get budgetActivity => 'Activité';

  @override
  String get budgetSelectHint =>
      'Sélectionnez une catégorie pour voir son détail.';

  @override
  String budgetCarryFrom(String month) {
    return 'Report de $month';
  }

  @override
  String get budgetMonthIncome => 'Revenus du mois';

  @override
  String get budgetAvailableInCategories => 'Disponible dans les catégories';

  @override
  String get budgetCloseDetail => 'Fermer le détail de la catégorie';

  @override
  String get budgetAssignedThisMonth => 'Attribué ce mois-ci';

  @override
  String get budgetCover => 'Couvrir';

  @override
  String get budgetMove => 'Déplacer';

  @override
  String get budgetMissing => 'Catégorie introuvable';

  @override
  String get budgetSummary => 'Résumé de la catégorie';

  @override
  String get budgetCategoryOps => 'Opérations de la catégorie';

  @override
  String get budgetGoalMonthlyHint => 'Un montant fixe tous les mois';

  @override
  String get budgetGoalMonthlyAmount => 'Montant par mois';

  @override
  String get budgetGoalYearly => 'Échéance régulière';

  @override
  String get budgetComesBack => 'Revient';

  @override
  String budgetEveryMonths(int count) {
    return 'tous les $count mois';
  }

  @override
  String budgetEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tous les $count ans',
      one: 'chaque année',
    );
    return '$_temp0';
  }

  @override
  String get budgetRefill => 'Compter ce qui reste';

  @override
  String get budgetRefillSub =>
      'Demander seulement ce qui manque pour revenir au montant';

  @override
  String budgetGoalTextRefill(String amount) {
    return 'Revenir à $amount chaque mois';
  }

  @override
  String get budgetGoalYearlyHint => 'Une facture qui revient à date fixe';

  @override
  String get budgetGoalYearlyAmount => 'Montant à chaque échéance';

  @override
  String get budgetGoalTarget => 'Montant à une date';

  @override
  String get budgetGoalTargetHint => 'Épargner pour une échéance';

  @override
  String get budgetGoalTargetAmount => 'Montant à atteindre';

  @override
  String get budgetGoalReserve => 'Réserve à garder';

  @override
  String get budgetGoalReserveHint => 'Remonter jusqu’à un niveau';

  @override
  String get budgetAddGoal => 'Ajouter un objectif';

  @override
  String get budgetDeleteGoal => 'Supprimer l’objectif';

  @override
  String get budgetDeleteGoalTitle => 'Supprimer cet objectif ?';

  @override
  String budgetDeleteGoalText(String name) {
    return 'L’argent déjà attribué à $name y reste. La catégorie ne demandera plus rien chaque mois.';
  }

  @override
  String get budgetGoalHint =>
      'Le budget vous indiquera quoi attribuer chaque mois.';

  @override
  String budgetGoalBehind(String amount) {
    return 'Attribuez $amount ce mois-ci pour tenir le rythme.';
  }

  @override
  String get budgetGoalMet =>
      'Objectif tenu. Rien de plus à attribuer ce mois-ci.';

  @override
  String budgetGoalOf(String name) {
    return 'Objectif · $name';
  }

  @override
  String get budgetGoalType => 'Type d’objectif';

  @override
  String get budgetEndOfMonth => 'la fin du mois';

  @override
  String get budgetOtherDay => 'Autre jour';

  @override
  String get budgetDayOfMonthLabel => 'Jour du mois';

  @override
  String get budgetNextDue => 'Prochaine échéance';

  @override
  String get budgetReachBy => 'À atteindre pour';

  @override
  String get budgetDueEarlier => 'Échéance plus tôt';

  @override
  String get budgetDueLater => 'Échéance plus tard';

  @override
  String get budgetGoalAmountNeeded =>
      'Saisissez un montant pour définir l’objectif';

  @override
  String get budgetMoveFrom => 'Déplacer depuis';

  @override
  String get budgetMoveTo => 'Déplacer vers';

  @override
  String get budgetNotAssigned => 'Argent pas encore attribué';

  @override
  String budgetOnlyMovable(String amount) {
    return 'Il n’y a que $amount à déplacer.';
  }

  @override
  String get budgetAll => 'Tout';

  @override
  String get budgetMoveTitle => 'Déplacer de l’argent';

  @override
  String get budgetMoveFromField => 'De';

  @override
  String get budgetMoveToField => 'Vers';

  @override
  String get budgetSwap => 'Inverser le sens';

  @override
  String get budgetMoveAmount => 'Montant à déplacer';

  @override
  String get budgetPickDestination => 'Choisir la destination';

  @override
  String budgetMoveAction(String amount) {
    return 'Déplacer $amount';
  }

  @override
  String get budgetChoose => 'Choisir…';

  @override
  String get budgetCoverTitle => 'Couvrir un dépassement';

  @override
  String budgetOverspentBy(String name, String amount) {
    return '$name : dépassement de $amount';
  }

  @override
  String get budgetNothingLeft => 'Il ne reste d’argent nulle part ce mois-ci.';

  @override
  String get budgetTakeFrom => 'Prenez ce montant là où il reste de l’argent.';

  @override
  String budgetCoversAll(String rest) {
    return 'Couvre tout, il restera $rest';
  }

  @override
  String budgetCoversPart(String amount) {
    return 'Couvre $amount seulement';
  }

  @override
  String budgetAlreadyTaken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Déjà retirées du reste à attribuer',
      one: 'Déjà retirée du reste à attribuer',
    );
    return '$_temp0';
  }

  @override
  String get budgetStatusOver => 'Dépassée';

  @override
  String get budgetStatusOnTrack => 'En bonne voie';

  @override
  String get budgetStatusEmpty => 'Vide';

  @override
  String get budgetStatusFunded => 'Financée';

  @override
  String get budgetStatusPaused => 'En pause';

  @override
  String get budgetStatusCard => 'Paiement';

  @override
  String get budgetNoGoal => 'Sans objectif';

  @override
  String budgetGoalTextMonthly(String amount) {
    return '$amount chaque mois';
  }

  @override
  String budgetGoalTextEvery(String amount, String every) {
    return '$amount $every';
  }

  @override
  String budgetGoalTextEveryDue(String amount, String every, String due) {
    return '$amount $every · prochaine échéance $due';
  }

  @override
  String budgetGoalTextTarget(String amount, String due) {
    return '$amount pour $due';
  }

  @override
  String budgetGoalTextReserve(String amount) {
    return 'Garder $amount de réserve';
  }

  @override
  String budgetHintUnder(String amount) {
    return 'Encore $amount';
  }

  @override
  String budgetHintUnderDue(String amount, String due) {
    return 'Encore $amount d’ici $due';
  }

  @override
  String budgetHintOnTrack(int percent, String goal) {
    return '$percent % de $goal';
  }

  @override
  String budgetHintOnTrackDue(int percent, String goal, String due) {
    return '$percent % de $goal · $due';
  }

  @override
  String get budgetHintCard => 'Réservé au prochain prélèvement de la carte';

  @override
  String get budgetHintSpent => 'Tout dépensé';

  @override
  String get budgetHintEmpty => 'Rien d’attribué';

  @override
  String get budgetHintPaused => 'En pause ce mois-ci';

  @override
  String budgetHintSpentOf(String spent, String total) {
    return 'Dépensé $spent sur $total';
  }

  @override
  String get budgetOverassigned => 'Trop attribué';

  @override
  String get budgetAllAssigned => 'Tout est attribué';

  @override
  String budgetTakeBackFrom(String amount) {
    return 'Reprenez $amount dans une catégorie';
  }

  @override
  String get budgetShort => 'Il manque';

  @override
  String budgetShortToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations à valider n’ont',
      one: '1 opération à valider n’a',
    );
    return '$_temp0 pas encore de catégorie';
  }

  @override
  String get budgetShortOverspent =>
      'Plus d’argent est sorti qu’il n’en est entré';

  @override
  String get budgetShortCheck => 'Vérifier';

  @override
  String get budgetNothingToShare => 'Plus rien à répartir ce mois-ci';

  @override
  String get budgetGoalsFunded => 'Tous les objectifs du mois sont financés';

  @override
  String budgetTakenLater(String amount) {
    return '$amount déjà attribués aux mois suivants';
  }

  @override
  String budgetGoalsPaused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objectifs en pause, rien d’autre à compléter',
      one: '$count objectif en pause, rien d’autre à compléter',
    );
    return '$_temp0';
  }

  @override
  String budgetUnderfunded(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories',
      one: '$count catégorie',
    );
    return '$_temp0 à compléter : $amount';
  }

  @override
  String budgetUncategorizedShort(int count) {
    return '$count sans catégorie';
  }

  @override
  String get budgetFillMonth => 'Compléter ce mois';

  @override
  String get budgetReachGoal => 'Atteindre l’objectif';

  @override
  String get budgetAutoGoals => 'Compléter les objectifs';

  @override
  String get budgetAutoGoalsText =>
      'Donner à chaque objectif ce qui lui manque';

  @override
  String budgetAutoLastMonthText(String month) {
    return 'Reprendre les montants attribués en $month';
  }

  @override
  String get budgetAutoSpent => 'Dépensé le mois dernier';

  @override
  String budgetAutoSpentText(String month) {
    return 'Attribuer ce qui a été dépensé en $month';
  }

  @override
  String get budgetAutoAverage => 'Moyenne attribuée';

  @override
  String budgetAutoAverageText(int count) {
    return 'Votre moyenne sur les $count derniers mois';
  }

  @override
  String budgetAutoAverageSpentText(int count) {
    return 'Ce que vous dépensez vraiment, sur $count mois';
  }

  @override
  String get budgetAutoReset => 'Remettre les montants à zéro';

  @override
  String get budgetAutoResetText =>
      'Tous les montants attribués repassent à zéro';

  @override
  String get budgetAutoEmpty => 'Vider le disponible';

  @override
  String get budgetAutoEmptyText =>
      'Renvoyer l’argent non dépensé vers le reste à attribuer';

  @override
  String budgetAutoBatch(String option) {
    return 'Attribution automatique : $option';
  }

  @override
  String budgetRemoveAvailable(String amount) {
    return 'Les $amount disponibles retournent dans « Reste à attribuer ».';
  }

  @override
  String budgetRemoveOverspent(String amount) {
    return 'Le dépassement de $amount sera retiré de « Reste à attribuer ».';
  }

  @override
  String budgetRemoveTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ses $count opérations de ce mois devront changer de catégorie.',
      one: 'Son opération de ce mois devra changer de catégorie.',
    );
    return '$_temp0';
  }

  @override
  String get budgetRemoveGoal => 'L’objectif et la note sont supprimés.';

  @override
  String budgetHistoryAverage(String spent, String assigned) {
    return 'En moyenne, $spent dépensés et $assigned attribués par mois.';
  }

  @override
  String budgetHistoryNoSpending(String assigned) {
    return 'Aucune dépense en six mois — $assigned mis de côté par mois en moyenne.';
  }

  @override
  String budgetAssignAmount(String amount) {
    return 'Attribuer $amount';
  }

  @override
  String budgetTakeAmount(String amount) {
    return 'Reprendre $amount';
  }

  @override
  String get budgetToChoose => 'à choisir';

  @override
  String get budgetToShareOut => 'À répartir entre vos catégories';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get budgetsOpen => 'Ouvert sur cet appareil';

  @override
  String get budgetsCreateText => 'Partir de zéro ou importer un fichier';

  @override
  String get budgetsJoinText => 'Recevoir son budget ici, à côté des autres';

  @override
  String get budgetsChange => 'Changer de budget';

  @override
  String get budgetsCard => 'Ouvrir, créer, renommer ou supprimer';

  @override
  String get budgetsManage => 'Gérer les budgets';

  @override
  String budgetsManageOne(String name) {
    return 'Gérer $name';
  }

  @override
  String get budgetsRenameFailed =>
      'Ce budget ne s’ouvre pas : son nom n’a pas changé.';

  @override
  String budgetsBroken(String name) {
    return '« $name » ne s’ouvre pas';
  }

  @override
  String get budgetsBrokenText =>
      'Son fichier est absent ou illisible sur cet appareil. S’il a des copies automatiques, elles sont toujours là : créez un budget, puis restaurez-en une depuis les réglages.';

  @override
  String get budgetsDeviceBroken =>
      'Les réglages de cet appareil sont illisibles';

  @override
  String get budgetsDeviceBrokenText =>
      'Vos budgets ne sont pas touchés. Relancez d’abord l’application. Si rien ne change, repartez de réglages neufs : vos budgets seront retrouvés, mais le thème, le code de verrouillage et le chiffrement des sauvegardes seront à choisir de nouveau.';

  @override
  String get budgetsDeviceReset => 'Repartir de réglages neufs';

  @override
  String get budgetsOpenedToday => 'Ouvert aujourd’hui';

  @override
  String get budgetsOpenedYesterday => 'Ouvert hier';

  @override
  String budgetsOpenedOn(String date) {
    return 'Ouvert le $date';
  }

  @override
  String get flowSummary => 'Récapitulatif';

  @override
  String get flowNext => 'Ensuite';

  @override
  String flowSelect(String label, String value) {
    return '$label : $value. Changer';
  }

  @override
  String get importSteps => 'Étapes';

  @override
  String get importSeePreview => 'Voir l’aperçu';

  @override
  String get importBusyShort => 'Import…';

  @override
  String get importBusy => 'Import en cours…';

  @override
  String importStepLine(int step, int steps, String name) {
    return 'Étape $step sur $steps · $name';
  }

  @override
  String get importDropTitle => 'Déposez un fichier bancaire ici';

  @override
  String get importPickTitle => 'Choisissez un fichier bancaire';

  @override
  String get importDropText =>
      'CSV, OFX, QFX ou QIF, exporté depuis le site de votre banque.';

  @override
  String get importStatementFiles => 'Relevés bancaires';

  @override
  String get importBrowse => 'Parcourir';

  @override
  String get importBrowseDesktop => 'Parcourir…';

  @override
  String get importRemoveFile => 'Retirer le fichier';

  @override
  String get importUnreadableFile => 'Ce fichier ne peut pas être lu.';

  @override
  String get importNotStatement =>
      'Ce n’est pas un relevé bancaire : déposez un fichier CSV, OFX, QFX ou QIF.';

  @override
  String get importNoLines =>
      'Aucune ligne trouvée dans ce fichier. Vérifiez le type de fichier choisi.';

  @override
  String get importFileType => 'Type de fichier';

  @override
  String get importStructuredHelp => 'Fichiers structurés : rien à associer.';

  @override
  String get importQifHelp => 'Les dates peuvent demander un format.';

  @override
  String get importCsvHelp =>
      'Vous associez les colonnes une fois, puis vous enregistrez le modèle.';

  @override
  String get importImportInto => 'Importer dans';

  @override
  String importSynced(String bank) {
    return '$bank · déjà synchronisé';
  }

  @override
  String get importManual => 'Saisie manuelle';

  @override
  String get importNoAccount => 'Aucun compte où importer';

  @override
  String get importNoAccountText =>
      'Un fichier bancaire s’importe dans un compte du budget. Ajoutez-en un, puis revenez ici.';

  @override
  String get importDetected => 'Détecté dans le fichier';

  @override
  String get importReadingTitle => 'Lecture du fichier';

  @override
  String get importSeparatorTitle => 'Séparateur des colonnes';

  @override
  String importSeparator(String name) {
    return 'Séparateur : $name';
  }

  @override
  String get importEncodingTitle => 'Encodage du fichier';

  @override
  String importEncoding(String name) {
    return 'Encodage : $name';
  }

  @override
  String get importHeaderRow => 'La première ligne contient les titres';

  @override
  String get importAmounts => 'Montants';

  @override
  String get importSplitPhone => 'Deux colonnes';

  @override
  String get importSplitWide => 'Débit et crédit séparés';

  @override
  String get importSingle => 'Une colonne';

  @override
  String get importFileColumns => 'Colonnes du fichier';

  @override
  String get importColumnContent => 'Contenu de la colonne';

  @override
  String importColumn(String name) {
    return 'Colonne $name';
  }

  @override
  String get importEmptyCell => '(vide)';

  @override
  String get importNeedDate => 'la date';

  @override
  String get importNeedLabel => 'le libellé';

  @override
  String get importNeedSplit => 'le débit et le crédit';

  @override
  String get importNeedAmount => 'le montant';

  @override
  String importMissing(String columns) {
    return 'Il manque $columns. Associez ces colonnes pour continuer.';
  }

  @override
  String get importDateFormat => 'Format des dates';

  @override
  String get importDateFormatOf => 'Format des dates du fichier';

  @override
  String importDateExample(String written, String read) {
    return 'Exemple lu : $written → $read';
  }

  @override
  String get importDatesUnread =>
      'Certaines dates ne se lisent pas avec ce format.';

  @override
  String get importDecimal => 'Séparateur décimal';

  @override
  String get importDecimalComma => 'Virgule (23,60)';

  @override
  String get importDecimalPoint => 'Point (23.60)';

  @override
  String get importInvert => 'Inverser le signe des montants';

  @override
  String get importInvertHint => 'Si la banque note les dépenses en positif.';

  @override
  String importSavePreset(String name) {
    return 'Enregistrer comme modèle pour $name';
  }

  @override
  String importSample(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aperçu des $count premières lignes',
      one: 'Aperçu de la première ligne',
    );
    return '$_temp0';
  }

  @override
  String get importLive => 'Aperçu en direct';

  @override
  String importLiveText(int lines) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines lignes',
      one: '$lines ligne',
    );
    return '$_temp0 · mis à jour à chaque réglage';
  }

  @override
  String get importNumber => 'N°';

  @override
  String get importMisread =>
      'Des lignes sont illisibles avec ces réglages. Revenez à l’étape précédente pour corriger le format des dates ou le séparateur décimal.';

  @override
  String get importImportFailed =>
      'L’import n’a pas pu être enregistré. Rien n’a été modifié.';

  @override
  String get importDateUnread => 'Date illisible';

  @override
  String get importAmountUnread => 'Montant illisible';

  @override
  String get importAfterImport => 'Après l’import';

  @override
  String get importToReview => 'Envoyer dans « À valider »';

  @override
  String get importToReviewText =>
      'Vous vérifiez chaque opération avant qu’elle compte dans le budget.';

  @override
  String get importDirect => 'Valider directement';

  @override
  String get importDirectText =>
      'Les opérations entrent tout de suite dans le budget, avec les catégories de vos règles.';

  @override
  String get importSummaryLines => 'Lignes';

  @override
  String get importSummaryDirect => 'Validation directe';

  @override
  String get importNextCsv =>
      'Vous associez les colonnes du fichier aux champs d’une opération.';

  @override
  String get importNextQif =>
      'Vous vérifiez le format des dates, puis l’aperçu.';

  @override
  String get importNextStructured =>
      'Ce format est structuré : vous passez directement à l’aperçu.';

  @override
  String get importNextMap =>
      'Vous vérifiez les lignes lues, les doublons et les lignes illisibles avant d’importer.';

  @override
  String get importNextPreview =>
      'Les doublons sont ignorés. Les opérations déjà saisies à la main sont fusionnées plutôt que dupliquées.';

  @override
  String get importSeeBudget => 'Voir le budget';

  @override
  String get importSeeAccount => 'Voir le compte';

  @override
  String get importSeeAccountWide => 'Voir les opérations du compte';

  @override
  String get importAnother => 'Autre fichier';

  @override
  String importAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importer $count opérations',
      one: 'Importer $count opération',
      zero: 'Rien à importer',
    );
    return '$_temp0';
  }

  @override
  String importDoneTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations ajoutées',
      one: '$count opération ajoutée',
      zero: 'Aucune opération ajoutée',
    );
    return '$_temp0';
  }

  @override
  String get importStepFile => 'Choisir le fichier';

  @override
  String get importStepColumns => 'Colonnes';

  @override
  String get importStepColumnsLong => 'Associer les colonnes';

  @override
  String get importStepDates => 'Régler le format des dates';

  @override
  String get importStepPreview => 'Vérifier avant d’importer';

  @override
  String get importSemicolon => 'point-virgule';

  @override
  String get importComma => 'virgule';

  @override
  String get importTab => 'tabulation';

  @override
  String get importFieldLabel => 'Libellé / tiers';

  @override
  String get importFieldDebit => 'Débit (sortie)';

  @override
  String get importFieldCredit => 'Crédit (entrée)';

  @override
  String get importFieldIgnore => 'Ignorer';

  @override
  String get importDayFirst => 'JJ/MM/AAAA';

  @override
  String get importMonthFirst => 'MM/JJ/AAAA';

  @override
  String get importYearFirst => 'AAAA-MM-JJ';

  @override
  String importLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes',
      one: '$count ligne',
    );
    return '$_temp0';
  }

  @override
  String get importStatusFresh => 'Nouvelle';

  @override
  String get importStatusMatch => 'Correspond à une saisie';

  @override
  String get importStatusUnreadable => 'Illisible';

  @override
  String importCountFresh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nouvelles',
      one: 'nouvelle',
    );
    return '$_temp0';
  }

  @override
  String importCountMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'correspondent à une saisie',
      one: 'correspond à une saisie',
    );
    return '$_temp0';
  }

  @override
  String importCountDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'doublons ignorés',
      one: 'doublon ignoré',
    );
    return '$_temp0';
  }

  @override
  String importCountUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lignes illisibles',
      one: 'ligne illisible',
    );
    return '$_temp0';
  }

  @override
  String importDateRange(String from, String to) {
    return 'Du $from au $to';
  }

  @override
  String importLinesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes lues',
      one: '$count ligne lue',
    );
    return '$_temp0 dans le fichier.';
  }

  @override
  String importLinesReadSome(int count, int shown) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes lues',
      one: '$count ligne lue',
    );
    return '$_temp0 dans le fichier, les $shown premières affichées.';
  }

  @override
  String importDoneWaiting(String account) {
    return 'Dans $account, en attente dans « À valider ».';
  }

  @override
  String importDoneApproved(int count, String account) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dans $account, déjà validées.',
      one: 'Dans $account, déjà validée.',
    );
    return '$_temp0';
  }

  @override
  String importDoneMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fusionnées',
      one: '$count fusionnée',
    );
    return '$_temp0 avec votre saisie.';
  }

  @override
  String importDoneSkipped(int duplicates, int unreadable) {
    String _temp0 = intl.Intl.pluralLogic(
      duplicates,
      locale: localeName,
      other: '$duplicates doublons ignorés',
      one: '$duplicates doublon ignoré',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unreadable,
      locale: localeName,
      other: '$unreadable lignes illisibles',
      one: '$unreadable ligne illisible',
    );
    return '$_temp0, $_temp1.';
  }

  @override
  String get importDonePreset => 'Modèle de colonnes enregistré.';

  @override
  String journalUndone(String label) {
    return 'Annulation : $label';
  }

  @override
  String get journalTheTransaction => 'l’opération';

  @override
  String get journalTheScheduled => 'l’opération planifiée';

  @override
  String journalAssign(String name) {
    return 'Attribution à $name';
  }

  @override
  String journalNote(String name) {
    return 'Note de $name';
  }

  @override
  String journalMove(String name) {
    return 'Déplacement vers $name';
  }

  @override
  String get journalToAssign => 'le reste à attribuer';

  @override
  String journalCreate(String name) {
    return 'Création de $name';
  }

  @override
  String journalNewAccount(String name) {
    return 'Nouveau compte $name';
  }

  @override
  String journalDelete(String name) {
    return 'Suppression de $name';
  }

  @override
  String journalDeleteMany(int count) {
    return 'Suppression de $count opérations';
  }

  @override
  String journalRename(String name) {
    return 'Renommage de $name';
  }

  @override
  String journalLoanTerms(String name) {
    return 'Intérêts et frais de $name';
  }

  @override
  String get journalLoanCharges => 'Intérêts et frais de prêt';

  @override
  String journalDeleteGoal(String name) {
    return 'Suppression de l’objectif de $name';
  }

  @override
  String journalGoal(String name) {
    return 'Objectif de $name';
  }

  @override
  String get journalCreateBudget => 'Création du budget';

  @override
  String journalTransaction(String payee) {
    return 'Opération $payee';
  }

  @override
  String journalEdit(String name) {
    return 'Modification de $name';
  }

  @override
  String journalScheduled(String payee) {
    return 'Opération planifiée $payee';
  }

  @override
  String journalEditScheduled(String name) {
    return 'Modification de $name (planifiée)';
  }

  @override
  String journalEnter(String name) {
    return 'Saisie de $name';
  }

  @override
  String journalEnterMany(int count) {
    return 'Saisie de $count opérations planifiées';
  }

  @override
  String journalSkip(String name) {
    return 'Échéance passée de $name';
  }

  @override
  String journalSkipMany(int count) {
    return '$count échéances passées';
  }

  @override
  String journalClear(String name) {
    return 'Pointage de $name';
  }

  @override
  String journalClearMany(int count) {
    return 'Pointage de $count opérations';
  }

  @override
  String journalUnflag(String name) {
    return 'Marqueur retiré de $name';
  }

  @override
  String journalUnflagMany(int count) {
    return 'Marqueur retiré de $count opérations';
  }

  @override
  String journalFlag(String name) {
    return 'Marqueur sur $name';
  }

  @override
  String journalFlagMany(int count) {
    return 'Marqueur sur $count opérations';
  }

  @override
  String journalCategory(String name) {
    return 'Catégorie de $name';
  }

  @override
  String journalCategoryMany(int count) {
    return 'Catégorie de $count opérations';
  }

  @override
  String journalDuplicate(String name) {
    return 'Duplication de $name';
  }

  @override
  String journalReconcile(String name) {
    return 'Vérification du solde de $name';
  }

  @override
  String get journalUndoneReconcile => 'Annulation : vérification du solde';

  @override
  String journalPin(String name) {
    return 'Épinglage de $name';
  }

  @override
  String journalUnpin(String name) {
    return 'Fin de l’épinglage de $name';
  }

  @override
  String journalClose(String name) {
    return 'Clôture de $name';
  }

  @override
  String journalReopen(String name) {
    return 'Réouverture de $name';
  }

  @override
  String journalApprove(String name) {
    return 'Validation de $name';
  }

  @override
  String journalApproveMany(int count) {
    return 'Validation de $count opérations';
  }

  @override
  String journalSplit(String name) {
    return 'Ventilation de $name';
  }

  @override
  String journalReject(String name) {
    return 'Rejet de $name';
  }

  @override
  String journalRejectMany(int count) {
    return 'Rejet de $count opérations';
  }

  @override
  String journalMerge(String name) {
    return 'Fusion de $name';
  }

  @override
  String journalImport(String account, String what) {
    return 'Import dans $account ($what)';
  }

  @override
  String journalImportAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations ajoutées',
      one: '1 opération ajoutée',
    );
    return '$_temp0';
  }

  @override
  String journalImportMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations fusionnées',
      one: '1 opération fusionnée',
    );
    return '$_temp0';
  }

  @override
  String journalImportAlsoMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fusionnées',
      one: '1 fusionnée',
    );
    return '$_temp0';
  }

  @override
  String get journalFlagName => 'Nom du marqueur';

  @override
  String journalHide(String name) {
    return 'Masquage de $name';
  }

  @override
  String journalShow(String name) {
    return 'Affichage de $name';
  }

  @override
  String journalMoveCategory(String name, String group) {
    return 'Déplacement de $name vers $group';
  }

  @override
  String get journalCategoryOrder => 'Ordre des catégories';

  @override
  String get journalGroupOrder => 'Ordre des groupes';

  @override
  String journalRule(String name) {
    return 'Règle de $name';
  }

  @override
  String journalDeleteRule(String name) {
    return 'Suppression d’une règle de $name';
  }

  @override
  String journalSuggest(String name) {
    return 'Suggestion de $name';
  }

  @override
  String journalUnsuggest(String name) {
    return 'Fin de la suggestion de $name';
  }

  @override
  String journalMergePayee(String name, String into) {
    return 'Fusion de $name avec $into';
  }

  @override
  String journalMergePayees(int count) {
    return 'Fusion de $count tiers';
  }

  @override
  String get journalRestore => 'Restauration d’une sauvegarde';

  @override
  String get journalYnab => 'Reprise depuis YNAB';

  @override
  String journalConnect(String name) {
    return 'Connexion de $name';
  }

  @override
  String journalRenew(String name) {
    return 'Renouvellement de $name';
  }

  @override
  String journalSyncFrequency(String name) {
    return 'Fréquence de synchro de $name';
  }

  @override
  String journalResumeSync(String name) {
    return 'Synchro de $name reprise';
  }

  @override
  String journalPauseSync(String name) {
    return 'Synchro de $name suspendue';
  }

  @override
  String journalSyncStart(String name) {
    return 'Début de la synchro de $name';
  }

  @override
  String journalDisconnect(String name) {
    return 'Déconnexion de $name';
  }

  @override
  String journalLink(String name) {
    return 'Liaison de $name';
  }

  @override
  String journalUnlink(String name) {
    return 'Fin de la liaison de $name';
  }

  @override
  String get navStatsShort => 'Stats';

  @override
  String get navShowAmounts => 'Afficher les montants';

  @override
  String get navHideAmounts => 'Masquer les montants';

  @override
  String onboardingStepOf(int step, int count) {
    return '$step sur $count';
  }

  @override
  String get onboardingIntro =>
      'Votre budget vit sur vos appareils. Pas de compte à créer, pas de serveur : ils se synchronisent entre eux, en Wi-Fi.';

  @override
  String get onboardingWays => 'Comment commencer';

  @override
  String get onboardingCreate => 'Créer un budget sur cet appareil';

  @override
  String get onboardingCreateText =>
      'Votre premier appareil. Vous partez de zéro.';

  @override
  String get onboardingCreateAnotherText => 'Vous partez de zéro.';

  @override
  String get onboardingJoin => 'Rejoindre un appareil qui a déjà le budget';

  @override
  String get onboardingPrivate =>
      'Rien ne quitte vos appareils : la synchro passe par votre réseau local et reste chiffrée de bout en bout.';

  @override
  String get onboardingBudgetTitle => 'Votre budget';

  @override
  String get onboardingBudgetText =>
      'Tout se modifie plus tard dans les réglages.';

  @override
  String get onboardingNameHint => 'Budget perso';

  @override
  String get onboardingCurrencyLabel => 'Devise du budget';

  @override
  String get onboardingSample => 'Les montants s’afficheront ainsi : ';

  @override
  String get onboardingMonthStartHint =>
      'Choisissez votre jour de paie si vous raisonnez d’une paie à l’autre.';

  @override
  String get onboardingYnab => 'Importer depuis YNAB';

  @override
  String get onboardingYnabText =>
      'Avec un jeton d’accès ou son fichier d’export.';

  @override
  String get onboardingFileText =>
      'Sauvegarde Pécule, export YNAB ou relevé de votre banque.';

  @override
  String get onboardingFileTypes => 'Budgets et relevés';

  @override
  String get onboardingFileUnknown =>
      'Pécule ne reconnaît pas ce fichier. Donnez une sauvegarde Pécule, un export YNAB, ou un relevé bancaire CSV, OFX, QFX ou QIF.';

  @override
  String get onboardingGroupsTitle => 'Vos groupes de départ';

  @override
  String get onboardingGroupsText =>
      'Vos catégories s’y rangeront. Tout se renomme à votre goût.';

  @override
  String onboardingRemoveGroup(String group) {
    return 'Retirer $group';
  }

  @override
  String get onboardingRestoreGroups => 'Tout remettre';

  @override
  String onboardingBackupHolds(int accounts, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts comptes',
      one: '$accounts compte',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories catégories',
      one: '$categories catégorie',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get onboardingBankTitle => 'Récupérer vos opérations';

  @override
  String get onboardingBankText =>
      'Vous validez chaque ligne bancaire avant qu’elle n’entre dans le budget.';

  @override
  String get onboardingConnectText =>
      'Automatique et en lecture seule, via Enable Banking.';

  @override
  String get onboardingManual => 'Plus tard, je saisis à la main';

  @override
  String get onboardingManualText =>
      'Vous pourrez connecter une banque à tout moment depuis les réglages.';

  @override
  String get onboardingDoneTitle => 'Votre budget est prêt';

  @override
  String get onboardingDoneText =>
      'Trois choses à faire ensuite, dans cet ordre.';

  @override
  String get onboardingOpen => 'Ouvrir mon budget';

  @override
  String get onboardingMethod => 'Le fonctionnement de Pécule';

  @override
  String get onboardingMethodTitle =>
      'Un plan pour l’argent que vous avez, pas pour celui que vous espérez.';

  @override
  String get onboardingFree =>
      'Logiciel libre. Vos données restent sur vos appareils.';

  @override
  String get onboardingGroupFixed => 'Charges fixes';

  @override
  String get onboardingGroupEveryday => 'Quotidien';

  @override
  String get onboardingGroupSavings => 'Objectifs d’épargne';

  @override
  String get onboardingGroupLeisure => 'Loisirs';

  @override
  String get onboardingJoinCamera =>
      'Scannez son code QR, ou retrouvez-le sur le Wi-Fi.';

  @override
  String get onboardingJoinAddress =>
      'Retrouvez-le sur le Wi-Fi, ou donnez son adresse.';

  @override
  String get onboardingAddAccounts => 'Ajouter vos comptes';

  @override
  String get onboardingAddAccountsText =>
      'Dans Comptes, avec leur solde d’aujourd’hui : il devient votre « Reste à attribuer ».';

  @override
  String get onboardingCreateCategories => 'Créer vos catégories';

  @override
  String get onboardingCreateCategoriesText =>
      'Dans Réglages, sous chacun de vos groupes.';

  @override
  String get onboardingAssign => 'Attribuer votre argent';

  @override
  String get onboardingAssignLaterText =>
      'Dans Budget, répartissez ce qui reste à attribuer entre vos catégories.';

  @override
  String onboardingAssignText(String amount) {
    return 'Répartissez les $amount qui restent à attribuer entre vos catégories.';
  }

  @override
  String get onboardingReview => 'Valider les lignes bancaires';

  @override
  String get onboardingReviewText =>
      'Validez ce que votre banque a envoyé et corrigez la catégorie quand la suggestion tombe à côté.';

  @override
  String get onboardingGoals => 'Fixer des objectifs';

  @override
  String get onboardingGoalsText =>
      'Indiquez à chaque catégorie combien il lui faut, et pour quand.';

  @override
  String get onboardingMethodAssign => 'Attribuer chaque euro disponible';

  @override
  String get onboardingMethodAssignText =>
      'Seul l’argent déjà présent sur vos comptes reçoit une catégorie. Rien ne repose sur un revenu qui n’est pas encore arrivé.';

  @override
  String get onboardingMethodAhead => 'Financer les vraies dépenses à l’avance';

  @override
  String get onboardingMethodAheadText =>
      'Factures annuelles et réparations reçoivent un peu chaque mois : elles cessent d’être des surprises.';

  @override
  String get onboardingMethodAdjust => 'Ajuster quand la vie s’en mêle';

  @override
  String get onboardingMethodAdjustText =>
      'Une catégorie dépassée ? Déplacez de l’argent depuis une autre. Le plan plie, il ne casse pas.';

  @override
  String get onboardingMethodBuffer => 'Constituer un matelas';

  @override
  String get onboardingMethodBufferText =>
      'Visez de dépenser ce mois-ci ce que vous avez gagné le mois dernier, et regardez vos jours d’avance augmenter.';

  @override
  String get registerAllSub => 'Liquidités et crédit';

  @override
  String get registerAllMeta => 'Tous les comptes du budget';

  @override
  String get registerCleared => 'Pointé';

  @override
  String get registerSearch => 'Rechercher une opération';

  @override
  String get registerSearchHint => 'Tiers, note ou catégorie';

  @override
  String get registerFilters => 'Filtrer les opérations';

  @override
  String get registerRunning => 'Solde cumulé';

  @override
  String get registerNoDate => 'Sans date';

  @override
  String get registerInflow => 'Revenu · à attribuer';

  @override
  String get registerNoMatch => 'Aucune opération ne correspond.';

  @override
  String get registerAllReviewed => 'Tout est validé.';

  @override
  String get registerClearFilters => 'Effacer les filtres';

  @override
  String get registerClearedColumn => 'Pointage';

  @override
  String get registerUnselectAll => 'Tout désélectionner';

  @override
  String get registerCategorize => 'Catégoriser…';

  @override
  String get registerCategorizeTitle => 'Catégoriser la sélection';

  @override
  String get registerFlag => 'Marquer';

  @override
  String get registerUnflag => 'Démarquer';

  @override
  String get registerClear => 'Pointer';

  @override
  String get registerUnclear => 'Dépointer';

  @override
  String get registerDuplicate => 'Dupliquer';

  @override
  String get registerAddFlag => 'Ajouter un marqueur';

  @override
  String get registerRemoveFlag => 'Retirer le marqueur';

  @override
  String get registerDetail => 'Détail de l’opération';

  @override
  String get registerCloseDetail => 'Fermer le détail';

  @override
  String get registerOrigin => 'Origine';

  @override
  String get registerNone => 'Aucune';

  @override
  String get registerFromBank => 'Importée de la banque';

  @override
  String get registerByHand => 'Saisie à la main';

  @override
  String get registerIsUncleared => 'Non pointée';

  @override
  String get registerIsReconciled => 'Vérifiée';

  @override
  String get registerNeverReconciled => 'Solde jamais vérifié';

  @override
  String get registerReconciledToday => 'Solde vérifié aujourd’hui';

  @override
  String registerReviewLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes bancaires à valider',
      one: '$count ligne bancaire à valider',
    );
    return '$_temp0';
  }

  @override
  String registerReviewShort(int count) {
    return '$count à valider';
  }

  @override
  String registerActions(String payee) {
    return 'Actions pour $payee';
  }

  @override
  String registerClearOne(String payee) {
    return 'Pointer $payee';
  }

  @override
  String registerUnclearOne(String payee) {
    return 'Dépointer $payee';
  }

  @override
  String registerLocked(String payee) {
    return '$payee vérifiée, verrouillée';
  }

  @override
  String registerDuplicateOf(String day) {
    return 'Doublon possible de votre saisie du $day';
  }

  @override
  String registerReconcileTitle(String account) {
    return 'Vérifier le solde de $account';
  }

  @override
  String get registerQuestion =>
      'Le solde pointé affiché par votre banque est-il exactement celui-ci ?';

  @override
  String get registerQuestionHelp =>
      'Seules les opérations pointées comptent. Une fois le solde vérifié, elles sont verrouillées.';

  @override
  String get registerDiffers => 'Non, il diffère';

  @override
  String get registerSame => 'Oui, c’est le même';

  @override
  String get registerBackToList => 'Annuler et revenir aux opérations';

  @override
  String get registerBankBalance => 'Solde affiché par votre banque';

  @override
  String get registerGapPending => 'Écart : à calculer';

  @override
  String get registerNoGap => 'Aucun écart';

  @override
  String get registerGapHelp =>
      'Une opération d’ajustement de ce montant sera ajoutée pour que les deux soldes correspondent.';

  @override
  String get registerNoGapHelp =>
      'Les deux soldes correspondent déjà, revenez en arrière pour confirmer.';

  @override
  String get registerEnterHelp =>
      'Saisissez le solde tel que votre banque l’affiche aujourd’hui.';

  @override
  String get registerAdjust => 'Créer l’ajustement';

  @override
  String get registerReconciled => 'Solde vérifié';

  @override
  String get registerUndoReconcile => 'Annuler la vérification';

  @override
  String get registerFinish => 'Terminer';

  @override
  String registerGap(String amount) {
    return 'Écart : $amount';
  }

  @override
  String registerReconciledText(String balance, int locked) {
    String _temp0 = intl.Intl.pluralLogic(
      locked,
      locale: localeName,
      other: '$locked opérations verrouillées',
      one: '$locked opération verrouillée',
    );
    return 'Le solde pointé de $balance correspond à votre banque. $_temp0.';
  }

  @override
  String get registerToAssignSub => 'Un revenu à répartir dans le budget';

  @override
  String registerCategoryFor(String payee) {
    return 'Catégorie pour $payee';
  }

  @override
  String get registerReject => 'Rejeter';

  @override
  String get registerFilterUncleared => 'Non pointées';

  @override
  String get registerFilterFlagged => 'Marquées';

  @override
  String get registerMissing => 'Compte introuvable';

  @override
  String registerReconciledOn(String date) {
    return 'Solde vérifié le $date';
  }

  @override
  String get reviewImportBank => 'Importer un fichier bancaire';

  @override
  String get reviewAllDone => 'Tout est validé';

  @override
  String get reviewReady => 'Prête';

  @override
  String get reviewToFile => 'À classer';

  @override
  String get reviewDuplicate => 'Doublon';

  @override
  String get reviewDuplicateTitle => 'Doublon possible';

  @override
  String get reviewChooseCategory => 'Catégorie à choisir';

  @override
  String get reviewKeepAll => 'Tout garder';

  @override
  String get reviewApproveChecked => 'Valider la sélection';

  @override
  String get reviewRejectChecked => 'Rejeter la sélection';

  @override
  String get reviewCheckHint =>
      'Cochez des lignes pour en valider ou en rejeter plusieurs à la fois.';

  @override
  String get reviewSelected => 'Opération sélectionnée';

  @override
  String get reviewBankData => 'Données de la banque';

  @override
  String get reviewLabel => 'Libellé';

  @override
  String get reviewDate => 'Date d’opération';

  @override
  String get reviewReference => 'Référence';

  @override
  String get reviewYourEntry => 'Votre saisie';

  @override
  String get reviewMergeKeeps =>
      'La fusion conserve votre catégorie et votre note, et marque l’opération comme pointée.';

  @override
  String get reviewPrevious => 'Opérations précédentes de ce tiers';

  @override
  String get reviewFirstOne => 'Première opération avec ce tiers.';

  @override
  String get reviewSplitAmount => 'Ventiler le montant…';

  @override
  String get reviewOneBankLine => '1 opération bancaire';

  @override
  String get reviewEditSplit => 'Modifier la ventilation';

  @override
  String get reviewReasonScheduled => 'Correspond à une opération planifiée';

  @override
  String get reviewReasonChosen => 'Choisie par vous';

  @override
  String get reviewReasonMissing => 'Choisissez-en une pour pouvoir valider';

  @override
  String get reviewReasonSplitWide => 'Chaque catégorie ne compte que sa part';

  @override
  String get reviewMergedToast => 'Fusionnée avec votre saisie';

  @override
  String get reviewKeptToast => 'Les deux opérations sont conservées';

  @override
  String get reviewUnsplitToast => 'Ventilation retirée';

  @override
  String get reviewRuleSaved => ' · règle enregistrée';

  @override
  String reviewReasonDuplicate(String day) {
    return 'Correspond à l’opération que vous avez saisie le $day';
  }

  @override
  String reviewLastSync(String when) {
    return 'Dernière synchro $when';
  }

  @override
  String reviewRule(String payee) {
    return 'Toujours utiliser cette catégorie pour $payee';
  }

  @override
  String reviewRuleChooser(String payee) {
    return 'Toujours utiliser la catégorie choisie pour $payee';
  }

  @override
  String reviewReject(String payee) {
    return 'Rejeter $payee';
  }

  @override
  String reviewCategoryOf(String payee) {
    return 'Catégorie de $payee';
  }

  @override
  String reviewEditSplitOf(String payee) {
    return 'Modifier la ventilation de $payee';
  }

  @override
  String reviewParts(int count) {
    return '$count catégories';
  }

  @override
  String reviewApprovedToast(String payee) {
    return '$payee validée';
  }

  @override
  String reviewRejectedToast(String payee) {
    return '$payee rejetée';
  }

  @override
  String reviewApprovedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations validées',
      one: '$count opération validée',
    );
    return '$_temp0';
  }

  @override
  String reviewRejectedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations rejetées',
      one: '$count opération rejetée',
    );
    return '$_temp0';
  }

  @override
  String reviewFiledToast(String category) {
    return 'Classée en $category';
  }

  @override
  String get reviewSplitTitle => 'Ventiler l’opération';

  @override
  String get reviewEqualParts => 'Parts égales';

  @override
  String get reviewAllShared => 'Tout est réparti';

  @override
  String get reviewRestToShare => 'Reste à répartir';

  @override
  String get reviewOverBy => 'Dépasse le montant de';

  @override
  String get reviewComplete => 'Compléter';

  @override
  String get reviewAdjust => 'Ajuster';

  @override
  String get reviewSharedAria => 'Tout le montant est réparti';

  @override
  String get reviewApply => 'Appliquer';

  @override
  String reviewBankText(String amount) {
    return 'Côté banque et dans le compte, cela reste une seule opération de $amount. Seules vos catégories se partagent le montant.';
  }

  @override
  String reviewAfterwards(String amount) {
    return 'Disponible ensuite : $amount';
  }

  @override
  String reviewLineCategory(int line) {
    return 'Catégorie de la ligne $line';
  }

  @override
  String reviewLineAmount(int line) {
    return 'Montant de la ligne $line';
  }

  @override
  String reviewRemoveLine(int line) {
    return 'Retirer la ligne $line';
  }

  @override
  String reviewMoveRest(int line) {
    return 'Reporter l’écart sur la ligne $line';
  }

  @override
  String get reviewEmpty => 'Aucune opération en attente.';

  @override
  String reviewEmptySynced(String when) {
    return 'Aucune opération en attente. Dernière synchro $when.';
  }

  @override
  String reviewEmptySyncedWith(String when, String bank) {
    return 'Aucune opération en attente. Dernière synchro $when avec $bank.';
  }

  @override
  String reviewApproveReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Valider $count prêtes',
      one: 'Valider 1 prête',
    );
    return '$_temp0';
  }

  @override
  String get scheduledAdd => 'Nouvelle opération planifiée';

  @override
  String get scheduledPlan => 'Planifier une opération';

  @override
  String get scheduledFormTitle => 'Opération planifiée';

  @override
  String get scheduledEmpty => 'Aucune opération planifiée.';

  @override
  String get scheduledNone => 'Aucune opération planifiée';

  @override
  String get scheduledWindow => 'Solde · 30 prochains jours';

  @override
  String get scheduledWindowShort => '30 jours';

  @override
  String get scheduledWindowName => '30 prochains jours';

  @override
  String get scheduledNet => 'Solde';

  @override
  String get scheduledEnter => 'Saisir maintenant';

  @override
  String get scheduledSkip => 'Passer cette fois';

  @override
  String get scheduledSkipShort => 'Passer';

  @override
  String get scheduledClear => 'Vider la sélection';

  @override
  String get scheduledNext => 'Prochaine date';

  @override
  String get scheduledRepeat => 'Répétition';

  @override
  String get scheduledOnDue => 'À l’échéance';

  @override
  String get scheduledOnDueValue => 'Saisie automatique, non pointée';

  @override
  String get scheduledLater => 'Prochaines échéances';

  @override
  String get scheduledDetail => 'Détail de l’opération planifiée';

  @override
  String get scheduledEntered => 'Saisie';

  @override
  String get scheduledSkipped => 'Passée une fois';

  @override
  String get scheduledThisWeek => 'Cette semaine';

  @override
  String get scheduledCalendar => 'Calendrier';

  @override
  String get scheduledCurrentMonth => 'Mois en cours';

  @override
  String get scheduledPreviousMonth => 'Mois précédent avec des opérations';

  @override
  String get scheduledFold => 'Réduire';

  @override
  String get scheduledUpcoming => 'À venir';

  @override
  String get scheduledFuture =>
      'Une date à venir enregistre une opération planifiée.';

  @override
  String get scheduledRepeatHint => 'La suivante est créée automatiquement';

  @override
  String scheduledWeekOf(String day) {
    return 'Semaine du $day';
  }

  @override
  String scheduledCount(int count, String until) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations prévues d’ici le $until',
      one: '$count opération prévue d’ici le $until',
      zero: 'Aucune opération prévue d’ici le $until',
    );
    return '$_temp0';
  }

  @override
  String scheduledEnteredOn(String account, String next) {
    return 'Saisie aujourd’hui sur $account, prochaine échéance le $next';
  }

  @override
  String scheduledSkippedTo(String next) {
    return 'Échéance passée, reportée au $next';
  }

  @override
  String scheduledNextOne(String payee, String day) {
    return 'Prochaine : $payee, $day';
  }

  @override
  String scheduledGoTo(String month) {
    return 'Aller à $month, prochain mois avec des opérations';
  }

  @override
  String scheduledMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count autres',
      one: '+$count autre',
    );
    return '$_temp0';
  }

  @override
  String scheduledMoreLabel(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir $count autres opérations',
      one: 'Voir $count autre opération',
    );
    return '$_temp0 du $day';
  }

  @override
  String scheduledFoldLabel(String day) {
    return 'Réduire la journée du $day';
  }

  @override
  String scheduledDeleteText(String payee, String amount) {
    return '$payee · $amount. Elle ne sera plus créée automatiquement.';
  }

  @override
  String get scheduledTwoWeeks => 'Toutes les 2 semaines';

  @override
  String get scheduledQuarter => 'Tous les 3 mois';

  @override
  String get scheduledOnce => 'Une seule fois';

  @override
  String scheduledInDays(String date, int count) {
    return '$date · dans $count jours';
  }

  @override
  String get settingsManageCategories =>
      'Ajouter ou réorganiser des catégories';

  @override
  String get settingsBackHome => 'Retour à Plus';

  @override
  String get settingsBackFrom => 'Retour à l’écran précédent';

  @override
  String get settingsSections => 'Rubriques des réglages';

  @override
  String get settingsUntitled => 'Budget sans nom';

  @override
  String get settingsSearchShort => 'Rechercher…';

  @override
  String get settingsBudgetsHere => 'Budgets sur cet appareil';

  @override
  String get settingsBudgetOpen => 'Ouvert';

  @override
  String get settingsBudgetSettings => 'Réglages du budget';

  @override
  String settingsSwitchBudget(String name) {
    return 'Budget ouvert : $name. Changer de budget';
  }

  @override
  String get settingsOnlyHere => 'Sur cet appareil uniquement';

  @override
  String get settingsNotYet => 'Pas encore disponible';

  @override
  String settingsReviewDesc(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lignes bancaires en attente de validation',
      one: 'Ligne bancaire en attente de validation',
      zero: 'Rien à valider',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportFileDesc => 'CSV, OFX, QFX ou QIF';

  @override
  String get settingsBudgetSummary => 'Nom, devise et formats';

  @override
  String get settingsDevices => 'Appareils et synchro';

  @override
  String get settingsLanguage => 'Langue et formats';

  @override
  String settingsCategoriesSummary(int groups, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups groupes',
      one: '$groups groupe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories catégories',
      one: '$categories catégorie',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get settingsPayees => 'Tiers et règles';

  @override
  String settingsPayeesSummary(int payees, int rules) {
    String _temp0 = intl.Intl.pluralLogic(
      rules,
      locale: localeName,
      other: '$rules règles',
      one: '$rules règle',
    );
    return '$payees tiers · $_temp0';
  }

  @override
  String get settingsDisplay => 'Affichage';

  @override
  String get settingsDisplaySummary => 'Thème, taille du texte, montants';

  @override
  String get settingsSecurity => 'Sécurité';

  @override
  String get settingsSecuritySummary => 'Verrouillage et chiffrement';

  @override
  String get settingsData => 'Import et export';

  @override
  String get settingsDataSummary => 'Fichiers, sauvegardes, suppression';

  @override
  String get settingsAbout => 'À propos';

  @override
  String settingsAboutSummary(String version) {
    return 'Version $version';
  }

  @override
  String get settingsNameHint => 'Par exemple Budget perso';

  @override
  String get settingsUpkeep => 'Entretien';

  @override
  String get settingsExportBudget => 'Exporter le budget';

  @override
  String get settingsExportBudgetDesc =>
      'Opérations en CSV ou sauvegarde complète en JSON.';

  @override
  String get settingsSync => 'Synchronisation';

  @override
  String get settingsBackups => 'Sauvegardes';

  @override
  String get settingsLastBackup => 'Dernière sauvegarde';

  @override
  String get settingsBackupNow => 'Sauvegarder maintenant';

  @override
  String get settingsBackupNowDesc =>
      'Enregistre une copie complète dans un fichier, sur cet appareil.';

  @override
  String get settingsBackupCta => 'Sauvegarder';

  @override
  String get settingsBackupRunning => 'Sauvegarde…';

  @override
  String get settingsBackupDone => 'Sauvegardé';

  @override
  String get settingsBackupFailed => 'La sauvegarde n’a pas pu être écrite';

  @override
  String get settingsAutoBackup => 'Sauvegardes automatiques';

  @override
  String get settingsAutoBackupDesc =>
      'Une copie à l’ouverture de l’application, selon la fréquence choisie. Les 14 dernières sont conservées sur cet appareil.';

  @override
  String get settingsRestore => 'Restaurer une sauvegarde';

  @override
  String get settingsRestoreDesc =>
      'Remplace ce budget par une copie antérieure. Annulable ensuite.';

  @override
  String get settingsRestoreDevices =>
      'Vos autres appareils suivent à la prochaine synchro.';

  @override
  String get settingsRestorePick => 'Choisir une sauvegarde';

  @override
  String get settingsRestoreOther => 'Autre fichier…';

  @override
  String get settingsRestoreOtherDesc => 'Une sauvegarde enregistrée ailleurs';

  @override
  String get settingsRestoreNone =>
      'Aucune copie sur cet appareil pour l’instant.';

  @override
  String settingsRestoreTitle(String file) {
    return 'Restaurer $file ?';
  }

  @override
  String get settingsRestoreText =>
      'Le budget reprend exactement l’état de cette copie. Ce que vous avez fait depuis disparaît, mais « Annuler » le rétablit.';

  @override
  String get settingsRestoreBad =>
      'Ce fichier n’est pas une sauvegarde de Pécule.';

  @override
  String get settingsRestoreDamaged =>
      'Ce fichier de sauvegarde est abîmé ou incomplet.';

  @override
  String get settingsRestoreNewer =>
      'Cette sauvegarde vient d’une version plus récente de Pécule.';

  @override
  String get settingsRestoreSealed => 'Sauvegarde chiffrée';

  @override
  String get settingsRestoreSealedText =>
      'Saisissez le mot de passe choisi pour chiffrer cette sauvegarde.';

  @override
  String get settingsRestoreOpen => 'Déchiffrer';

  @override
  String get settingsWrongPassword => 'Mot de passe incorrect.';

  @override
  String get settingsRestored => 'Sauvegarde restaurée';

  @override
  String get settingsAppLanguage => 'Langue de l’application';

  @override
  String get settingsFrench => 'Français';

  @override
  String get settingsRegional => 'Formats régionaux';

  @override
  String get settingsRegionalNote =>
      'Montants et calendriers, dans toute l’application.';

  @override
  String settingsAddAria(String name) {
    return 'Ajouter : $name';
  }

  @override
  String get settingsNewGroup => 'Nouveau groupe';

  @override
  String get settingsNewCategory => 'Nouvelle catégorie';

  @override
  String get settingsGroupName => 'Nom du groupe';

  @override
  String get settingsFirstGroup =>
      'Commencez par un groupe, par exemple « Charges fixes », puis ajoutez-y vos catégories.';

  @override
  String get settingsDragTouch =>
      'Maintenez une poignée et faites glisser pour réordonner.';

  @override
  String get settingsDragPointer =>
      'Faites glisser une poignée pour réordonner. Cliquez sur un nom pour le renommer.';

  @override
  String get settingsEmptyGroup =>
      'Aucune catégorie dans ce groupe pour l’instant.';

  @override
  String settingsAddIn(String group) {
    return 'Ajouter une catégorie dans $group';
  }

  @override
  String settingsMoveAria(String category) {
    return 'Déplacer $category dans un autre groupe';
  }

  @override
  String settingsMoveTitle(String category) {
    return 'Déplacer $category';
  }

  @override
  String settingsHideAria(String category) {
    return 'Masquer $category';
  }

  @override
  String settingsDeleteAria(String name) {
    return 'Supprimer $name';
  }

  @override
  String settingsDeleteGroupAria(String group) {
    return 'Supprimer le groupe $group';
  }

  @override
  String settingsReorderAria(String name) {
    return 'Réordonner $name';
  }

  @override
  String get settingsHidden => 'Masquées';

  @override
  String settingsShowAria(String category) {
    return 'Afficher $category';
  }

  @override
  String get settingsHiddenNote =>
      'Les catégories masquées gardent leur historique et n’apparaissent plus dans le budget ni dans les listes de choix.';

  @override
  String settingsDeleteTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get settingsDeleteCategoryText =>
      'Ce qui lui est attribué revient dans « Reste à attribuer ». Ses opérations restent sur leurs comptes, sans catégorie.';

  @override
  String settingsDeleteGroupText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ses $count catégories sont supprimées avec lui. Ce qui leur est attribué revient dans « Reste à attribuer ».',
      one: 'Sa catégorie est supprimée avec lui. Ce qui lui est attribué revient dans « Reste à attribuer ».',
      zero: 'Ce groupe ne contient aucune catégorie.',
    );
    return '$_temp0';
  }

  @override
  String settingsMergeCount(int count) {
    return 'Fusionner $count tiers';
  }

  @override
  String get settingsNoMatch => 'Aucun tiers ne correspond à cette recherche.';

  @override
  String get settingsClearSearch => 'Effacer la recherche';

  @override
  String get settingsNoPayees =>
      'Aucun tiers pour l’instant : ils viennent des opérations que vous saisissez ou importez.';

  @override
  String get settingsRulesNote =>
      'Une règle reconnaît une ligne bancaire dès son arrivée : elle la classe, et lui donne le nom du tiers si vous l’avez renommé. La ligne reste à valider de votre côté.';

  @override
  String get settingsNoDefault => 'Sans catégorie par défaut';

  @override
  String get settingsNoRule => 'sans règle';

  @override
  String settingsRulesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count règles',
      one: '$count règle',
    );
    return '$_temp0';
  }

  @override
  String settingsRuleOn(String account) {
    return 'sur $account';
  }

  @override
  String get settingsNoRules =>
      'Aucune règle : rien ne reconnaît encore les lignes de ce tiers.';

  @override
  String get settingsAddRule => 'Ajouter une règle';

  @override
  String settingsEditRule(String rule) {
    return 'Modifier la règle $rule';
  }

  @override
  String get settingsNewRule => 'Nouvelle règle';

  @override
  String get settingsChangeRule => 'Modifier la règle';

  @override
  String get settingsRuleWhen => 'Quand le libellé bancaire';

  @override
  String get settingsRulePattern => 'Texte';

  @override
  String get settingsRuleExpression => 'Expression régulière';

  @override
  String get settingsPatternHint => 'Par exemple CARREFOUR';

  @override
  String get settingsExpressionHint => 'Par exemple ^CB CARREFOUR';

  @override
  String get settingsBadExpression => 'Cette expression n’est pas valide.';

  @override
  String get settingsRuleAccount => 'Sur le compte';

  @override
  String get settingsRuleMin => 'Montant d’au moins';

  @override
  String get settingsRuleMax => 'Et d’au plus';

  @override
  String get settingsOptional => 'Facultatif';

  @override
  String get settingsAmountNote =>
      'Le montant se compare sans son signe : 100 vaut pour une dépense comme pour une rentrée.';

  @override
  String get settingsBadBounds => 'Le minimum dépasse le maximum.';

  @override
  String get settingsBadAmount => 'Montant illisible.';

  @override
  String settingsRuleCatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Attrape $count lignes bancaires du budget, par exemple :',
      one: 'Attrape $count ligne bancaire du budget, par exemple :',
      zero: 'N’attrape encore aucune ligne bancaire du budget.',
    );
    return '$_temp0';
  }

  @override
  String get settingsDeleteRule => 'Supprimer la règle';

  @override
  String settingsOpsShort(int count) {
    return '$count op.';
  }

  @override
  String settingsOps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations',
      one: '$count opération',
    );
    return '$_temp0';
  }

  @override
  String get settingsAutoCategory => 'Catégorisation automatique';

  @override
  String get settingsFileUnder => 'Alors classer dans';

  @override
  String get settingsSuggest => 'Proposer ce tiers à la saisie';

  @override
  String get settingsSuggestDesc =>
      'Suggéré quand vous saisissez une nouvelle opération.';

  @override
  String get settingsMergeWith => 'Fusionner avec un autre tiers';

  @override
  String settingsMergeTitle(String name) {
    return 'Fusionner « $name » avec…';
  }

  @override
  String get settingsMergeText =>
      'Ses opérations et sa règle passent au tiers que vous choisissez.';

  @override
  String get settingsMergeManyText =>
      'Choisissez le nom à garder. Les autres disparaissent et leurs opérations sont regroupées.';

  @override
  String settingsDeletePayeeTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String settingsDeletePayeeText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ses opérations ($count) gardent leur montant et leur catégorie, mais perdent le tiers et sa règle.',
      one: 'Son opération garde son montant et sa catégorie, mais perd le tiers et sa règle.',
      zero: 'Aucune opération ne porte ce tiers : il disparaît avec ses réglages.',
    );
    return '$_temp0';
  }

  @override
  String get settingsRuleReason => 'Catégorie issue de votre règle';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get settingsThemeDesc => 'Système suit le thème de l’appareil.';

  @override
  String get settingsAccent => 'Couleur d’accent';

  @override
  String get settingsAccentDesc =>
      'Boutons, liens et sélections. Les couleurs de statut ne changent pas.';

  @override
  String get settingsTextSize => 'Taille du texte';

  @override
  String get settingsDensity => 'Densité';

  @override
  String get settingsDensityDesc =>
      'Le mode compact affiche plus de lignes sur un grand écran.';

  @override
  String get settingsHideDefault => 'Masquer les montants par défaut';

  @override
  String get settingsHideDefaultDesc =>
      'Les chiffres restent floutés tant que vous n’appuyez pas sur l’œil.';

  @override
  String get settingsBars => 'Barres de progression dans le budget';

  @override
  String get settingsBarsDesc => 'Montrent où en est chaque catégorie.';

  @override
  String get settingsStartup => 'Démarrage';

  @override
  String get settingsStartScreen => 'Écran d’accueil';

  @override
  String get settingsLocking => 'Verrouillage';

  @override
  String get settingsLock => 'Verrouiller par code';

  @override
  String get settingsLockDesc =>
      'Demande votre code avant d’afficher le moindre montant.';

  @override
  String get settingsBiometrics => 'Déverrouiller par biométrie';

  @override
  String get settingsLockBiometrics => 'Verrouiller par biométrie';

  @override
  String get settingsLockBiometricsCode =>
      'Empreinte ou visage d’abord, puis votre code en cas d’échec.';

  @override
  String get settingsLockBiometricsAlone =>
      'Empreinte ou visage, sans code à retenir. En cas d’échec, le code de votre appareil.';

  @override
  String get settingsBiometricsReason => 'Pour ouvrir votre budget.';

  @override
  String get settingsBiometricsHint => 'Empreinte ou visage';

  @override
  String get settingsBiometricsFailed =>
      'Biométrie non reconnue : rien n’a changé';

  @override
  String get settingsUseCode => 'Utiliser le code';

  @override
  String get settingsLockAfter => 'Verrouiller après';

  @override
  String get settingsLockAfterDesc => 'Le temps passé hors de l’application.';

  @override
  String get settingsHideInSwitcher =>
      'Masquer le contenu dans le sélecteur d’applications';

  @override
  String get settingsSetCode => 'Choisir un code';

  @override
  String get settingsSetCodeText =>
      'De 4 à 8 chiffres. Sans lui, plus moyen d’ouvrir l’application : gardez-le en tête.';

  @override
  String get settingsCode => 'Code';

  @override
  String get settingsCodeAgain => 'Le même code, encore';

  @override
  String get settingsCodeShort => 'Au moins 4 chiffres.';

  @override
  String get settingsCodeDiffers => 'Les deux codes diffèrent.';

  @override
  String get settingsCodeSave => 'Verrouiller avec ce code';

  @override
  String get settingsRemoveCode => 'Retirer le code';

  @override
  String get settingsRemoveCodeText => 'Saisissez votre code pour le retirer.';

  @override
  String get settingsWrongCode => 'Code incorrect.';

  @override
  String get settingsLocked => 'Pécule est verrouillé';

  @override
  String get settingsLockedText => 'Saisissez votre code pour continuer.';

  @override
  String get settingsLockedDevice =>
      'Avec votre empreinte, votre visage ou le code de votre appareil.';

  @override
  String get settingsLockedRefused =>
      'Pécule n’a pas pu vous reconnaître. Si votre appareil n’a plus de verrouillage d’écran, remettez-en un pour ouvrir votre budget.';

  @override
  String get settingsUnlock => 'Déverrouiller';

  @override
  String get settingsEncryption => 'Chiffrement';

  @override
  String get settingsEncryptionNote =>
      'Sans compte ni serveur, la sécurité tient à vos appareils.';

  @override
  String get settingsEncryptBackups => 'Chiffrer les sauvegardes';

  @override
  String get settingsEncryptBackupsDesc =>
      'Les fichiers de sauvegarde sont illisibles sans leur mot de passe. L’export des opérations en CSV, lui, n’est jamais chiffré.';

  @override
  String get settingsBackupPassword => 'Mot de passe de sauvegarde';

  @override
  String get settingsBackupPasswordDesc =>
      'Le changer ne vaut que pour les prochaines sauvegardes : les précédentes gardent le leur.';

  @override
  String get settingsBackupPasswordCta => 'Changer';

  @override
  String get settingsSetPassword => 'Choisir un mot de passe';

  @override
  String get settingsSetPasswordText =>
      'Il sera demandé pour restaurer une sauvegarde. Personne ne peut le retrouver : si vous le perdez, les fichiers chiffrés avec lui sont illisibles pour toujours. Les sauvegardes déjà enregistrées restent comme elles sont.';

  @override
  String get settingsPassword => 'Mot de passe';

  @override
  String get settingsPasswordAgain => 'Le même mot de passe, encore';

  @override
  String get settingsPasswordShort => 'Au moins 8 caractères.';

  @override
  String get settingsPasswordDiffers => 'Les deux mots de passe diffèrent.';

  @override
  String get settingsPasswordSave => 'Chiffrer avec ce mot de passe';

  @override
  String get settingsStopEncrypting => 'Ne plus chiffrer les sauvegardes ?';

  @override
  String get settingsStopEncryptingText =>
      'Les prochaines sauvegardes seront lisibles par qui ouvre le fichier. Celles déjà chiffrées demanderont toujours leur mot de passe.';

  @override
  String get settingsStopEncryptingConfirm => 'Ne plus chiffrer';

  @override
  String get settingsYnab => 'Budget YNAB';

  @override
  String get settingsYnabDesc =>
      'Comptes, catégories, attributions et historique, avec contrôle des soldes.';

  @override
  String get settingsYnabCta => 'Reprendre';

  @override
  String get settingsBankFile => 'Fichier bancaire';

  @override
  String get settingsExportCsv => 'Opérations en CSV';

  @override
  String get settingsExportCsvDesc => 'Toutes les opérations, une par ligne.';

  @override
  String get settingsExportJson => 'Sauvegarde complète en JSON';

  @override
  String get settingsExportJsonDesc =>
      'Comptes, catégories, objectifs, règles et historique.';

  @override
  String get settingsExportJsonSealed =>
      'Comptes, catégories, objectifs, règles et historique. Chiffrée avec votre mot de passe de sauvegarde.';

  @override
  String settingsExported(String file) {
    return 'Enregistré : $file';
  }

  @override
  String get settingsDanger => 'Zone sensible';

  @override
  String get settingsDeleteBudget => 'Supprimer ce budget';

  @override
  String get settingsDeleteBudgetDesc =>
      'Efface ses comptes, catégories et opérations de cet appareil.';

  @override
  String get settingsDeleteBudgetCta => 'Supprimer…';

  @override
  String get settingsDeleteBudgetText =>
      'Ses comptes, catégories et opérations sont effacés de cet appareil, avec l’historique qui permet d’annuler. Vos fichiers de sauvegarde ne sont pas touchés. L’application Enable Banking et l’accès accordé à vos banques restent sur cet appareil, pour un autre budget. Cette action est définitive.';

  @override
  String get settingsDeleteBudgetDevices =>
      'Vos autres appareils gardent le budget ; celui-ci ne se synchronise plus avec eux.';

  @override
  String get settingsDeleteBudgetField =>
      'Saisissez le nom du budget pour confirmer';

  @override
  String get settingsDeleteBudgetConfirm => 'Supprimer le budget';

  @override
  String get settingsYes => 'oui';

  @override
  String get settingsNo => 'non';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsSource => 'Code source';

  @override
  String get settingsSourceDesc => 'Signalements et contributions bienvenus.';

  @override
  String get settingsReleases => 'Nouvelles versions';

  @override
  String get settingsReleasesDesc =>
      'Chaque version publiée, avec ce qui change.';

  @override
  String get settingsOpenLink => 'Ouvrir';

  @override
  String get settingsLinkCopied => 'Rien n’a pu ouvrir ce lien : il est copié';

  @override
  String settingsEditValue(String label, String value) {
    return '$label : $value. Modifier';
  }

  @override
  String get settingsMonthStartPayday => 'Jour de paie';

  @override
  String get settingsYourPayday => 'Votre jour de paie';

  @override
  String get settingsStartDay => 'Jour de début';

  @override
  String settingsPeriodSentence(String month, String first, String last) {
    return 'Le mois de $month ira du $first au $last.';
  }

  @override
  String get settingsNothingScheduled => 'Rien de planifié';

  @override
  String settingsNextScheduled(String payee, String date) {
    return 'Prochaine : $payee le $date';
  }

  @override
  String get settingsATransaction => 'une opération';

  @override
  String settingsBackupToday(String time) {
    return 'Aujourd’hui à $time';
  }

  @override
  String settingsBackupOn(String date, String time) {
    return 'Le $date à $time';
  }

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsTextSmall => 'Petite';

  @override
  String get settingsTextNormal => 'Normale';

  @override
  String get settingsTextLarge => 'Grande';

  @override
  String get settingsDensityComfortable => 'Confortable';

  @override
  String get settingsDensityCompact => 'Compacte';

  @override
  String get settingsLockNow => 'Aussitôt';

  @override
  String settingsMinutes(int count) {
    return '$count min';
  }

  @override
  String get settingsSwitcherBlank => 'L’aperçu de Pécule y reste vide.';

  @override
  String get settingsSwitcherScreenshots =>
      'Sur cet appareil, cela empêche aussi de faire des captures d’écran dans Pécule.';

  @override
  String get settingsRuleContains => 'contient';

  @override
  String get settingsRuleStartsWith => 'commence par';

  @override
  String get settingsRuleEndsWith => 'finit par';

  @override
  String get settingsRuleEquals => 'est exactement';

  @override
  String get settingsRuleRegex => 'correspond à l’expression';

  @override
  String settingsRuleText(String kind, String pattern) {
    return 'libellé $kind « $pattern »';
  }

  @override
  String settingsAmountBetween(String min, String max) {
    return 'montant de $min à $max';
  }

  @override
  String settingsAmountFrom(String min) {
    return 'montant d’au moins $min';
  }

  @override
  String settingsAmountUpTo(String max) {
    return 'montant d’au plus $max';
  }

  @override
  String get settingsSystemLanguage => 'Langue du système';

  @override
  String get settingsEnglish => 'English';

  @override
  String get settingsLanguageSummary => 'Français · formats régionaux';

  @override
  String settingsDayOption(String day) {
    return 'Le $day';
  }

  @override
  String get settingsAccentTeal => 'Sarcelle';

  @override
  String get settingsAccentBlue => 'Bleu';

  @override
  String get settingsAccentPurple => 'Violet';

  @override
  String get settingsAccentTerracotta => 'Terracotta';

  @override
  String get settingsAccentGraphite => 'Graphite';

  @override
  String settingsRestoreFrom(String name) {
    return 'De « $name »';
  }

  @override
  String get settingsRestoreFromDeleted => 'D’un budget supprimé';

  @override
  String settingsCsvFile(String date) {
    return 'pecule-operations-$date.csv';
  }

  @override
  String settingsJsonFile(String date) {
    return 'pecule-sauvegarde-$date.json';
  }

  @override
  String get statsSimple => 'Vue simple';

  @override
  String get statsAdvanced => 'Vue avancée';

  @override
  String get statsDetail => 'Niveau de détail';

  @override
  String get statsExport => 'Exporter en CSV';

  @override
  String get statsExportView => 'Exporter cette vue en CSV';

  @override
  String get statsSections => 'Rubriques';

  @override
  String get statsSection => 'Rubrique';

  @override
  String get statsFilters => 'Filtres';

  @override
  String get statsGroups => 'Groupes';

  @override
  String get statsAllCategoriesShort => 'Toutes catégories';

  @override
  String get statsAllAccountsShort => 'Tous comptes';

  @override
  String get statsAllCategories => 'Toutes les catégories';

  @override
  String get statsQuarter => '3 derniers mois';

  @override
  String get statsYear => 'Cette année';

  @override
  String get statsGroupBy => 'Regrouper par';

  @override
  String get statsShowTable => 'Voir en tableau';

  @override
  String get statsShowChart => 'Voir le graphique';

  @override
  String get statsMore => 'Voir le détail';

  @override
  String get statsHypotheses => 'Hypothèses';

  @override
  String get statsEstimate => 'Estimation';

  @override
  String get statsOthers => 'Autres';

  @override
  String get statsTotal => 'Total';

  @override
  String statsFileSaved(String file) {
    return '$file enregistré';
  }

  @override
  String statsFile(String section, String month) {
    return 'statistiques-$section-$month.csv';
  }

  @override
  String get statsIncome => 'Revenus';

  @override
  String get statsKept => 'Mis de côté';

  @override
  String get statsWhere => 'Où part l’argent ?';

  @override
  String get statsPace => 'Rythme du mois';

  @override
  String get statsHeld => 'Budget tenu ?';

  @override
  String get statsHabits => 'Vos habitudes';

  @override
  String get statsFixedCharges => 'Charges fixes et abonnements';

  @override
  String get statsBuffer => 'Matelas';

  @override
  String get statsWorth => 'Patrimoine';

  @override
  String get statsTopPayeesNow => 'Vos cinq premiers tiers ce mois-ci';

  @override
  String statsNowSay(String spent, String income) {
    return 'Vous avez dépensé $spent sur $income de revenus.';
  }

  @override
  String statsNoComparison(String month) {
    return 'Rien à comparer en $month';
  }

  @override
  String statsKeptShare(String share) {
    return '$share de vos revenus, à ce jour';
  }

  @override
  String statsTopShare(String name, String share) {
    return '$name est votre premier poste : $share de vos dépenses.';
  }

  @override
  String statsPaceAria(String day, String now, String before, String month) {
    return 'Dépenses cumulées jour par jour : $now au $day, contre $before en $month à la même date';
  }

  @override
  String statsPaceAlone(String day, String amount) {
    return 'Au $day, vous avez dépensé $amount. Le mois dernier servira de repère dès qu’il aura des dépenses.';
  }

  @override
  String statsTodayMark(String amount) {
    return 'Aujourd’hui : $amount';
  }

  @override
  String statsAtDay(String day) {
    return 'Au $day';
  }

  @override
  String get statsThisMonthLower => 'ce mois-ci';

  @override
  String statsSpentOf(String spent, String assigned) {
    return '$spent sur $assigned';
  }

  @override
  String statsOverBy(String amount, String names) {
    return 'Dépassement de $amount ($names)';
  }

  @override
  String statsWeekSay(String weekday, String amount) {
    return 'Le $weekday est votre jour le plus dépensier : $amount en moyenne, hors charges fixes.';
  }

  @override
  String get statsNoWeek => 'Pas encore de dépenses au quotidien à comparer.';

  @override
  String statsWeekdayAria(String weekday, String amount) {
    return '$weekday : $amount en moyenne';
  }

  @override
  String get statsOnAverage => 'en moyenne';

  @override
  String statsFixedSay(String month, String year) {
    return '$month par mois, soit $year par an.';
  }

  @override
  String get statsNoFixed => 'Aucune opération récurrente planifiée.';

  @override
  String statsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '$days jour',
    );
    return '$_temp0';
  }

  @override
  String get statsNoBuffer =>
      'Pas encore assez de dépenses pour mesurer votre avance.';

  @override
  String statsSparkAria(int months, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: 'un mois',
    );
    return 'Évolution sur $_temp0, de $from à $to';
  }

  @override
  String get statsNoGoals => 'Aucun objectif d’épargne en cours.';

  @override
  String statsReachedIn(String month) {
    return 'Au rythme actuel : atteint en $month';
  }

  @override
  String get statsReached => 'Objectif atteint';

  @override
  String get statsNoRate => 'Rien de versé ces trois derniers mois';

  @override
  String statsLateBy(int months, String due) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '$months mois',
    );
    return '$_temp0 après l’échéance ($due)';
  }

  @override
  String get statsBreakdown => 'Répartition';

  @override
  String get statsChanged => 'Ce qui a changé';

  @override
  String get statsShare => 'Part';

  @override
  String get statsMonth => 'Mois';

  @override
  String get statsVersusAverage => '/ moyenne';

  @override
  String get statsSpentLower => 'dépensés';

  @override
  String statsBreakdownSay(
    String total,
    String period,
    String top,
    String share,
  ) {
    return '$total dépensés · $period. $top en tête avec $share.';
  }

  @override
  String get statsCloseFilter => 'Fermer le filtre';

  @override
  String get statsNoMatch => 'Aucune dépense ne correspond à ces filtres.';

  @override
  String statsMonthsTitle(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': 'Ce mois-ci',
      '2': 'Deux derniers mois',
      '3': 'Trois derniers mois',
      '6': 'Six derniers mois',
      'other': '$count derniers mois',
    });
    return '$_temp0';
  }

  @override
  String statsAverage(String amount) {
    return 'Moyenne $amount';
  }

  @override
  String statsChangedSay(String name) {
    return '$name est le poste qui s’écarte le plus de vos habitudes.';
  }

  @override
  String get statsNothingChanged =>
      'Rien ne s’écarte nettement de vos habitudes ce mois-ci.';

  @override
  String get statsNoHistory => 'Pas encore de mois précédent pour comparer.';

  @override
  String get statsUp => 'En hausse';

  @override
  String get statsDown => 'En baisse';

  @override
  String get statsUsual => 'D’habitude';

  @override
  String get statsGap => 'Écart';

  @override
  String get statsIncomeTitle => 'Revenus et dépenses';

  @override
  String get statsNoIncome => 'Aucun revenu ni aucune dépense sur la période.';

  @override
  String get statsNoWorth => 'Aucun compte n’a encore de solde.';

  @override
  String statsIncomeSay(String share) {
    return 'Sur la période, vous avez gardé $share de vos revenus.';
  }

  @override
  String get statsSaved => 'Épargné';

  @override
  String get statsSavingRate => 'Taux d’épargne';

  @override
  String get statsOfIncome => 'des revenus';

  @override
  String get statsPerMonth => 'Par mois';

  @override
  String get statsExpenses => 'Dépenses';

  @override
  String get statsIncomeLower => 'revenus';

  @override
  String get statsExpensesLower => 'dépenses';

  @override
  String statsSavedLower(String share) {
    return 'épargné ($share)';
  }

  @override
  String statsIncomeAria(
    String month,
    String income,
    String spent,
    String saved,
  ) {
    return '$month : revenus $income, dépenses $spent, épargné $saved';
  }

  @override
  String get statsWorthTitle => 'Actifs, dettes et patrimoine net';

  @override
  String get statsNet => 'Net';

  @override
  String statsWorthAdvancedSay(String net, String change, String month) {
    return 'Patrimoine net : $net, soit $change depuis $month.';
  }

  @override
  String statsWorthAria(String month, String assets, String debts, String net) {
    return '$month : actifs $assets, dettes $debts, patrimoine net $net';
  }

  @override
  String get statsAccountShares => 'Part de chaque compte';

  @override
  String statsAccountsSay(String assets, String debts) {
    return 'Actifs : $assets. Dettes : $debts.';
  }

  @override
  String get statsEndOfMonth => 'Fin de mois';

  @override
  String get statsRange => 'Fourchette';

  @override
  String get statsRangeLower => 'fourchette';

  @override
  String get statsExpectedLower => 'attendu';

  @override
  String get statsSpentSingular => 'dépensé';

  @override
  String statsAssigned(String amount) {
    return 'Attribué $amount';
  }

  @override
  String statsEndAria(int day, String expected, String assigned) {
    return 'Dépenses cumulées et estimation jusqu’au $day : $expected attendus, pour $assigned attribués';
  }

  @override
  String statsEstimateAt(int day) {
    return 'Au $day · estimation';
  }

  @override
  String statsBetween(String low, String high) {
    return '$low à $high';
  }

  @override
  String get statsAtRisk => 'Catégories qui risquent de dépasser';

  @override
  String get statsAlreadyOver => 'Déjà dépassée';

  @override
  String get statsWatch => 'À surveiller';

  @override
  String statsRunsOutOn(int day) {
    return 'Le $day';
  }

  @override
  String statsLeftAt(String left, String perDay) {
    return 'Reste $left, à $perDay par jour';
  }

  @override
  String get statsDailySpending => 'Dépenses variables par jour';

  @override
  String get statsDailySpendingLower => 'dépenses variables par jour';

  @override
  String statsEndNote(String fixed) {
    return 'Charges fixes déjà payées : $fixed. Fourchette : ± 20 % sur les jours restants.';
  }

  @override
  String get statsDay => 'Jour';

  @override
  String statsDecrease(String name) {
    return 'Diminuer : $name';
  }

  @override
  String statsIncrease(String name) {
    return 'Augmenter : $name';
  }

  @override
  String get statsCash => 'Trésorerie sur 90 jours';

  @override
  String statsCashSay(String account, String low, String day) {
    return 'Solde de $account, jour par jour. Point bas : $low le $day.';
  }

  @override
  String get statsUnderAlert => 'Le solde passerait sous votre seuil d’alerte';

  @override
  String get statsAboveAlert =>
      'Le solde reste au-dessus de votre seuil d’alerte';

  @override
  String get statsAlert => 'Seuil d’alerte';

  @override
  String get statsAlertLower => 'seuil d’alerte';

  @override
  String get statsLowPoint => 'Point bas';

  @override
  String get statsLowPointLower => ' · point bas';

  @override
  String get statsBalanceLower => 'solde';

  @override
  String get statsExpectedBalance => 'solde estimé';

  @override
  String get statsExpectedBalanceTitle => 'Solde estimé';

  @override
  String statsAlertAt(String amount) {
    return 'Seuil d’alerte $amount';
  }

  @override
  String statsOn(String day) {
    return 'Le $day';
  }

  @override
  String statsCashAria(String account, String low, String day) {
    return 'Solde estimé de $account sur 90 jours, point bas $low le $day';
  }

  @override
  String get statsNoCash => 'Aucun compte de liquidités à projeter.';

  @override
  String get statsMovement => 'Mouvement';

  @override
  String get statsGoalsDateSay =>
      'Date d’arrivée de chaque objectif au versement mensuel actuel.';

  @override
  String statsGoalsStatus(int late) {
    String _temp0 = intl.Intl.pluralLogic(
      late,
      locale: localeName,
      other: '$late objectifs arriveraient après leur échéance',
      one: '$late objectif arriverait après son échéance',
      zero: 'Tous vos objectifs sont dans les temps',
    );
    return '$_temp0';
  }

  @override
  String get statsGoalReached => 'Atteint';

  @override
  String get statsNever => 'Pas à ce rythme';

  @override
  String statsMonthsLate(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '$months mois',
    );
    return '$_temp0 après l’échéance';
  }

  @override
  String get statsOnTime => 'Dans les temps';

  @override
  String get statsWhatIf => 'Et si j’ajoutais, par mois et par objectif ?';

  @override
  String get statsWhatIfLower => 'versement supplémentaire';

  @override
  String get statsRateNote =>
      'Versement actuel : moyenne des trois derniers mois.';

  @override
  String get statsReachedOn => 'Atteint en';

  @override
  String get statsLeft => 'Reste';

  @override
  String get statsBufferAhead => 'Matelas dans six mois';

  @override
  String statsBufferAheadSay(String days) {
    return 'Contre $days aujourd’hui, si vous continuez à épargner au même rythme.';
  }

  @override
  String statsBufferAria(String now, String later) {
    return 'Matelas : $now aujourd’hui, $later estimés dans six mois';
  }

  @override
  String get statsNetSaving => 'Épargne nette par mois';

  @override
  String get statsNetSavingLower => 'épargne nette par mois';

  @override
  String get statsExpectedPlural => 'attendus';

  @override
  String get statsWorthAhead => 'Patrimoine à douze mois';

  @override
  String get statsSeen => 'Constaté';

  @override
  String get statsSeenLower => 'constaté';

  @override
  String statsWorthAheadAria(String expected) {
    return 'Patrimoine net constaté puis estimé sur douze mois : $expected attendus';
  }

  @override
  String get statsRepay => 'Remboursement des prêts par mois';

  @override
  String get statsRepayLower => 'remboursement des prêts';

  @override
  String get statsWorthNote =>
      'Épargne nette : moyenne des derniers mois. Fourchette : ± 30 %.';

  @override
  String get statsHeat => 'Le mois, jour par jour';

  @override
  String statsHeatSay(String day, String amount, int empty) {
    String _temp0 = intl.Intl.pluralLogic(
      empty,
      locale: localeName,
      other: '$empty jours',
      one: '$empty jour',
    );
    return 'Jour le plus chargé : le $day ($amount). $_temp0 sans dépense.';
  }

  @override
  String get statsHeatEmpty => 'Aucune dépense ce mois-ci pour l’instant.';

  @override
  String get statsByWeekday => 'Selon le jour de la semaine';

  @override
  String get statsAverageColumn => 'Moyenne';

  @override
  String get statsPayeesTitle => 'Vos premiers tiers';

  @override
  String get statsPayeesSay =>
      'Sur six mois : nombre d’opérations, total et panier moyen.';

  @override
  String get statsCount => 'Nombre';

  @override
  String get statsBasket => 'Panier moyen';

  @override
  String get statsNoPayees => 'Aucune dépense sur six mois.';

  @override
  String statsFromTo(String fromNumber, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(fromNumber, {
      '4': 'D’',
      '8': 'D’',
      '10': 'D’',
      'other': 'De ',
    });
    return '$_temp0$from à $to';
  }

  @override
  String get statsSinceJanuary => 'Depuis janvier';

  @override
  String statsDataSince(String month) {
    return 'Données depuis $month';
  }

  @override
  String statsSpentLess(String share, String day) {
    return '$share de moins qu’au $day';
  }

  @override
  String statsSpentMore(String share, String day) {
    return '$share de plus qu’au $day';
  }

  @override
  String statsIncomeSame(String month) {
    return 'Comme en $month';
  }

  @override
  String statsIncomeMore(String amount, String month) {
    return '$amount de plus qu’en $month';
  }

  @override
  String statsIncomeLess(String amount, String month) {
    return '$amount de moins qu’en $month';
  }

  @override
  String statsPaceLess(String day, String amount, String month) {
    return 'Au $day, vous avez dépensé $amount de moins qu’en $month à la même date.';
  }

  @override
  String statsPaceMore(String day, String amount, String month) {
    return 'Au $day, vous avez dépensé $amount de plus qu’en $month à la même date.';
  }

  @override
  String get statsHeldAll => 'Toutes vos catégories sont dans les clous.';

  @override
  String statsHeldSome(int held, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      held,
      locale: localeName,
      other: '$held catégories',
      one: '$held catégorie',
    );
    return '$_temp0 sur $count dans les clous.';
  }

  @override
  String statsChargeLine(String cadence, String date) {
    return '$cadence · prochaine échéance le $date';
  }

  @override
  String statsChargeLinePerMonth(String cadence, String date, String amount) {
    return '$cadence · prochaine échéance le $date · soit $amount par mois';
  }

  @override
  String statsBufferNow(String days) {
    return 'Vous avez $days de dépenses d’avance.';
  }

  @override
  String statsBufferMore(String days, int gap, String month) {
    return 'Vous avez $days de dépenses d’avance, $gap de plus qu’en $month.';
  }

  @override
  String statsBufferLess(String days, int gap, String month) {
    return 'Vous avez $days de dépenses d’avance, $gap de moins qu’en $month.';
  }

  @override
  String get statsWorthSay => 'Ce que vous possédez, moins ce que vous devez.';

  @override
  String statsWorthSayChange(String change, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: 'un mois',
    );
    return 'Ce que vous possédez, moins ce que vous devez : $change en $_temp0.';
  }

  @override
  String get statsGoalsOnTime => 'Tous vos objectifs sont dans les temps.';

  @override
  String statsGoalsLate(int late, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      late,
      locale: localeName,
      other: '$late objectifs sur $count arriveraient',
      one: '$late objectif sur $count arriverait',
    );
    return '$_temp0 après leur échéance au rythme actuel.';
  }

  @override
  String get statsTabSpendingText => 'Répartition, évolution, écarts';

  @override
  String get statsTabIncomeTitle => 'Revenus et épargne';

  @override
  String get statsTabIncomeText => 'Ce qu’il vous reste';

  @override
  String get statsTabWorthText => 'Actifs, dettes, comptes';

  @override
  String get statsTabForecasts => 'Projections';

  @override
  String get statsTabForecastsText => 'Fin de mois, trésorerie, objectifs';

  @override
  String get statsTabHabits => 'Habitudes';

  @override
  String get statsTabHabitsText => 'Jours, semaine, tiers';

  @override
  String get statsFileSpending => 'depenses';

  @override
  String get statsFileIncome => 'revenus';

  @override
  String get statsFileWorth => 'patrimoine';

  @override
  String get statsFileForecasts => 'projections';

  @override
  String get statsFileHabits => 'habitudes';

  @override
  String statsInProgress(String month) {
    return '$month · en cours';
  }

  @override
  String statsEstimated(String label) {
    return '$label · estimation';
  }

  @override
  String statsAverageSay(String amount, String month) {
    return 'En moyenne $amount par mois. $month est en cours.';
  }

  @override
  String statsChangedMore(String amount, String usual) {
    return '$amount de plus que d’habitude à cette date ($usual)';
  }

  @override
  String statsChangedLess(String amount, String usual) {
    return '$amount de moins que d’habitude à cette date ($usual)';
  }

  @override
  String statsShareOfAssets(String type) {
    return '$type · part des actifs';
  }

  @override
  String statsShareOfDebts(String type) {
    return '$type · part des dettes';
  }

  @override
  String statsEndMore(String expected, String low, String high, String amount) {
    return 'Au rythme actuel, vous finirez le mois à $expected (entre $low et $high), soit $amount de plus que ce qui est attribué.';
  }

  @override
  String statsEndLess(String expected, String low, String high, String amount) {
    return 'Au rythme actuel, vous finirez le mois à $expected (entre $low et $high), soit $amount de moins que ce qui est attribué.';
  }

  @override
  String statsCashNote(String payees, String account) {
    return 'Opérations planifiées comptées : $payees. Les dépenses variables sont toutes débitées de $account.';
  }

  @override
  String get statsCashNone => 'aucune';

  @override
  String statsGoalLine(String left, String rate) {
    return 'Reste $left, à $rate par mois';
  }

  @override
  String statsGoalLineDue(String left, String rate, String due) {
    return 'Reste $left, à $rate par mois · échéance : $due';
  }

  @override
  String statsWithExtra(String extra, String when) {
    return 'Avec $extra de plus : $when';
  }

  @override
  String statsWithExtraSooner(String extra, String when, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '$months mois',
    );
    return 'Avec $extra de plus : $when, $_temp0 plus tôt';
  }

  @override
  String get statsNotSoon => 'pas avant longtemps';

  @override
  String statsBufferNote(String pace, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return 'Rythme récent : $pace $_temp0 par mois, ajusté selon l’épargne nette.';
  }

  @override
  String statsWorthAheadSay(String expected, String low, String high) {
    return 'Dans douze mois : $expected (entre $low et $high).';
  }

  @override
  String statsWorthAheadLoans(
    String expected,
    String low,
    String high,
    String loans,
  ) {
    return 'Dans douze mois : $expected (entre $low et $high). Prêts : encore $loans à rembourser.';
  }

  @override
  String statsHeatDay(String weekday, String day) {
    return '$weekday $day';
  }

  @override
  String statsHeatRow(String weekday, int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day',
      one: '1er',
    );
    return '$weekday $_temp0';
  }

  @override
  String get statsUpcoming => 'à venir';

  @override
  String get storedChecking => 'Compte courant';

  @override
  String get storedSavings => 'Épargne';

  @override
  String get storedCash => 'Espèces';

  @override
  String get storedCreditCard => 'Carte de crédit';

  @override
  String get storedInvestment => 'Placement';

  @override
  String get storedLoan => 'Prêt';

  @override
  String get storedOpeningBalance => 'Solde de départ';

  @override
  String get storedAdjustment => 'Ajustement du solde';

  @override
  String get storedInterest => 'Intérêts';

  @override
  String get storedInsurance => 'Assurance';

  @override
  String get storedLoanOther => 'Autres frais';

  @override
  String get storedCardPayments => 'Paiements carte';

  @override
  String storedTransfer(String accounts) {
    return 'Virement : $accounts';
  }

  @override
  String get syncRunning => 'Synchro des appareils…';

  @override
  String get syncFailing => 'Synchro à vérifier';

  @override
  String get syncBehind => 'Modifications à envoyer';

  @override
  String get syncAway => 'Aucun appareil à portée';

  @override
  String get syncElsewhere => 'Autre budget ouvert ailleurs';

  @override
  String get syncThisDevice => 'Cet appareil';

  @override
  String get syncDeviceName => 'Nom de cet appareil';

  @override
  String get syncVisible => 'Visible par mes autres appareils';

  @override
  String get syncVisibleDesc =>
      'Seulement sur le réseau où vous êtes. Masqué, il se synchronise encore avec ceux qui connaissent son adresse.';

  @override
  String get syncPairedNote =>
      'Pas de serveur : vos appareils échangent leurs modifications entre eux, dès que Pécule est ouvert sur le même Wi-Fi.';

  @override
  String get syncExchanging => 'Échange en cours…';

  @override
  String syncToSend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications',
      one: '$count modification',
    );
    return '$_temp0 à lui envoyer';
  }

  @override
  String get syncAdd => 'Ajouter un appareil';

  @override
  String get syncAddDesc =>
      'Affiche un code QR à scanner depuis le nouvel appareil.';

  @override
  String syncRemoveTitle(String name) {
    return 'Retirer « $name » ?';
  }

  @override
  String get syncRemoveConfirm => 'Retirer l’appareil';

  @override
  String get syncStateAlone => 'Ce budget ne vit que sur cet appareil.';

  @override
  String get syncStateRunning => 'Échange avec les appareils à portée.';

  @override
  String get syncStateFailing =>
      'Un échange n’a pas abouti : voyez pourquoi sous le nom de l’appareil.';

  @override
  String get syncStateAway =>
      'Aucun appareil appairé sur ce Wi-Fi pour l’instant.';

  @override
  String get syncStateSilent =>
      'Aucun appareil appairé ne répond pour l’instant.';

  @override
  String get syncStateElsewhere =>
      'Un autre budget est ouvert sur l’appareil appairé. Ce budget se synchronisera dès qu’il sera ouvert des deux côtés.';

  @override
  String get syncStateBehind => 'Des modifications restent à envoyer.';

  @override
  String syncWaitingAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications attendent un appareil injoignable.',
      one: '1 modification attend un appareil injoignable.',
    );
    return '$_temp0';
  }

  @override
  String get syncSyncNow => 'Synchroniser maintenant';

  @override
  String get syncSyncNowDesc =>
      'Cherche vos appareils sur le Wi-Fi et échange les modifications.';

  @override
  String get syncSyncing => 'Synchro…';

  @override
  String get syncAuto => 'Synchro automatique';

  @override
  String get syncAutoDesc =>
      'Dès que deux appareils appairés se retrouvent sur le même Wi-Fi. Désactivée ici, vos autres appareils peuvent encore la lancer.';

  @override
  String get syncNobody =>
      'Aucun appareil n’a répondu. Ouvrez Pécule sur l’un d’eux, sur le même réseau, puis synchronisez à nouveau. Si rien ne change, le pare-feu de l’un des appareils bloque peut-être Pécule.';

  @override
  String get syncCannotListen =>
      'Vos autres appareils ne peuvent pas joindre celui-ci : aucun port réseau n’a pu être ouvert. Vérifiez que le système laisse Pécule accéder au réseau, puis relancez-le.';

  @override
  String get syncEncrypted => 'Synchro entre appareils';

  @override
  String get syncEncryptedDesc =>
      'Chaque paire d’appareils chiffre ses échanges avec sa propre clé. Elle est créée à l’appairage et transmise par une liaison déjà chiffrée, que vous vérifiez en comparant les six chiffres.';

  @override
  String get syncEncryptedTag => 'Chiffrée';

  @override
  String get syncPairText =>
      'Sur le nouvel appareil, ouvrez Pécule, choisissez « Rejoindre un appareil » et scannez ce code. S’il a déjà un budget, c’est dans Réglages, Appareils et synchro. Les deux appareils doivent être sur le même Wi-Fi.';

  @override
  String get syncHidden =>
      'Cet appareil est masqué : il n’apparaîtra pas dans la recherche Wi-Fi. Le code QR et l’adresse, eux, fonctionnent.';

  @override
  String get syncQr => 'Code QR d’appairage';

  @override
  String get syncPreparing => 'Préparation du code…';

  @override
  String get syncNoCamera => 'Sans appareil photo';

  @override
  String get syncCode => 'Code d’appairage';

  @override
  String get syncWaiting => 'En attente du nouvel appareil…';

  @override
  String syncAttempts(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Encore $left essais avant que ce code ne serve plus.',
      one: 'Encore 1 essai avant que ce code ne serve plus.',
    );
    return '$_temp0';
  }

  @override
  String syncAsks(String name) {
    return '$name demande à rejoindre ce budget';
  }

  @override
  String get syncCompare =>
      'Acceptez seulement si ce code s’affiche aussi sur le nouvel appareil';

  @override
  String syncConfirmThere(String name) {
    return 'Confirmez aussi le code sur $name…';
  }

  @override
  String get syncHeld =>
      'Par sécurité, aucune autre demande n’est prise pour l’instant. À la prochaine, le code aura changé : comparez-le de nouveau.';

  @override
  String get syncReopen => 'Attendre une nouvelle demande';

  @override
  String get syncRefuse => 'Refuser';

  @override
  String get syncAccept => 'Accepter';

  @override
  String get syncNewCode => 'Afficher un nouveau code';

  @override
  String get syncNoNetwork =>
      'Cet appareil n’est relié à aucun réseau local. Connectez-le au même Wi-Fi que le nouvel appareil, puis réessayez.';

  @override
  String syncJoined(String name) {
    return '$name a rejoint ce budget';
  }

  @override
  String get syncJoin => 'Rejoindre un appareil';

  @override
  String get syncJoinDesc =>
      'Reçoit ici le budget d’un autre appareil, à côté de ceux que vous avez déjà.';

  @override
  String get syncJoinHere => 'Rejoindre';

  @override
  String get syncJoinText =>
      'Sur l’appareil qui a déjà votre budget, ouvrez Réglages, Appareils et synchro, puis Ajouter un appareil.';

  @override
  String get syncWays => 'Moyen d’appairage';

  @override
  String get syncWayQr => 'Code QR';

  @override
  String get syncWayAddress => 'Adresse';

  @override
  String get syncCamera => 'Aperçu de l’appareil photo';

  @override
  String get syncAim => 'Visez le code QR affiché sur l’autre appareil';

  @override
  String get syncAimHint =>
      'Pécule demande l’appareil photo uniquement pour lire ce code.';

  @override
  String get syncScanned => 'Code QR reconnu';

  @override
  String get syncScanAgain => 'Scanner à nouveau';

  @override
  String get syncCameraDenied => 'Pas d’accès à l’appareil photo';

  @override
  String get syncCameraDeniedHint =>
      'Autorisez-le pour Pécule dans les réglages du système, ou passez par le Wi-Fi ou l’adresse.';

  @override
  String get syncCameraMissing => 'Appareil photo indisponible';

  @override
  String get syncCameraMissingHint =>
      'Fermez les applications qui s’en servent, ou passez par le Wi-Fi ou l’adresse.';

  @override
  String get syncFound => 'Appareils trouvés sur ce Wi-Fi';

  @override
  String get syncSearching => 'Recherche de vos appareils…';

  @override
  String get syncNothingFound =>
      'Rien ne s’affiche ? Les Wi-Fi invités ou d’hôtel bloquent souvent la recherche, un pare-feu aussi. Certains systèmes demandent l’accès au réseau local : acceptez-le, ou passez par un autre moyen.';

  @override
  String get syncAddress => 'Adresse de l’appareil';

  @override
  String syncAddressBad(String example) {
    return 'Une adresse s’écrit comme $example.';
  }

  @override
  String syncCodeBad(String example) {
    return 'Le code a huit chiffres, comme $example.';
  }

  @override
  String get syncAddressText =>
      'Les deux sont écrits sous le code QR, sur l’autre appareil. Les deux appareils doivent être sur le même réseau.';

  @override
  String get syncJoinCta => 'Rejoindre ce budget';

  @override
  String get syncConnecting => 'Connexion à l’autre appareil…';

  @override
  String get syncVerification => 'Code de vérification';

  @override
  String syncVerifyHere(String name) {
    return 'Regardez si $name affiche aussi ce code. S’il est différent, ou s’il n’y en a pas, annulez : un autre appareil a répondu à sa place.';
  }

  @override
  String get syncSameCode => 'C’est le même code';

  @override
  String syncVerify(String name) {
    return 'Vérifiez que ce code s’affiche aussi sur $name, puis acceptez la demande là-bas.';
  }

  @override
  String get syncReceiving => 'Réception du budget';

  @override
  String syncReceivingText(String name) {
    return 'Gardez Pécule ouvert ici et sur $name jusqu’à la fin.';
  }

  @override
  String get syncReceivingStart => 'L’autre appareil prépare l’envoi…';

  @override
  String syncReceivedShare(String share) {
    return '$share reçus';
  }

  @override
  String get syncStopTitle => 'Arrêter la réception ?';

  @override
  String get syncStopText =>
      'Ce qui est déjà arrivé est effacé de cet appareil. L’autre garde son budget ; retirez-y cet appareil de la liste si vous ne le rejoignez plus.';

  @override
  String get syncStopConfirm => 'Arrêter et effacer';

  @override
  String get syncErasing => 'Effacement de ce qui était arrivé…';

  @override
  String get syncDoneTitle => 'Budget reçu';

  @override
  String syncDoneText(String name) {
    return 'Cet appareil et $name restent maintenant à jour l’un de l’autre.';
  }

  @override
  String syncCutText(String name) {
    return 'Le budget de $name n’est pas encore arrivé en entier. La réception reprend dès que les deux appareils ouvrent Pécule sur le même réseau.';
  }

  @override
  String get syncPhone => 'Téléphone';

  @override
  String get syncTablet => 'Tablette';

  @override
  String get syncComputer => 'Ordinateur';

  @override
  String get syncUpToDate => 'Appareils à jour';

  @override
  String get syncSummaryAlone => 'Aucun autre appareil · sauvegardes';

  @override
  String syncSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils appairés',
      one: '$count appareil appairé',
    );
    return '$_temp0 · sauvegardes';
  }

  @override
  String get syncNear => 'Sur ce Wi-Fi';

  @override
  String get syncSilent => 'Sur ce Wi-Fi, sans réponse';

  @override
  String get syncFar => 'Hors de portée';

  @override
  String get syncOtherBudget => 'Un autre budget y est ouvert';

  @override
  String syncDeviceSynced(String when) {
    return 'synchronisé $when';
  }

  @override
  String get syncDeviceNeverSynced => 'jamais synchronisé';

  @override
  String get syncRemoveText =>
      'Il ne recevra plus vos modifications et n’enverra plus les siennes. Le budget qu’il contient déjà y reste, tant que vous ne l’effacez pas là-bas.';

  @override
  String get syncRemoveTextOthers =>
      'S’il est aussi appairé à un autre de vos appareils, retirez-le là-bas également.';

  @override
  String get syncNoDevice => 'Aucun appareil';

  @override
  String get syncInProgress => 'En cours';

  @override
  String get syncToCheck => 'À vérifier';

  @override
  String get syncWaitingState => 'En attente';

  @override
  String get syncUpToDateState => 'À jour';

  @override
  String get syncAllExchanged => 'Tout est échangé.';

  @override
  String syncLastExchange(String when) {
    return 'Dernier échange $when.';
  }

  @override
  String syncNotOfferingOne(String name) {
    return '$name est sur ce réseau, mais n’attend personne : ouvrez-y Ajouter un appareil.';
  }

  @override
  String get syncNotOfferingMany =>
      'Vos appareils sont sur ce réseau, mais aucun n’attend personne : ouvrez Ajouter un appareil sur l’un d’eux.';

  @override
  String get syncArrived => 'Tout est arrivé';

  @override
  String syncArrivedText(int accounts, int categories, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts comptes',
      one: '$accounts compte',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories catégories',
      one: '$categories catégorie',
    );
    return '$_temp0, $_temp1 et tout l’historique, reçus de $name.';
  }

  @override
  String get syncByItself => 'La synchro se fait toute seule';

  @override
  String get syncByItselfText =>
      'Dès que deux de vos appareils ouvrent Pécule sur le même Wi-Fi, ils échangent leurs modifications.';

  @override
  String get syncAnywhere => 'Saisissez où que vous soyez';

  @override
  String get syncAnywhereText =>
      'Sans réseau, tout fonctionne. Vos saisies partent à la prochaine rencontre des appareils.';

  @override
  String get syncOnlyHere => 'Sur cet appareil';

  @override
  String get syncOtherOpen => 'Autre budget ouvert';

  @override
  String get syncTampered =>
      'Des données altérées en route ont été rejetées. Recommencez, de préférence sur un réseau de confiance.';

  @override
  String get syncExchangeUnreachable =>
      'Il est sur ce réseau, mais ne répond pas. Ouvrez-y Pécule ; s’il a un pare-feu, autorisez-y le port TCP 47800.';

  @override
  String get syncExchangeInterrupted =>
      'L’échange a été coupé avant la fin. Gardez Pécule ouvert sur les deux appareils, puis synchronisez à nouveau.';

  @override
  String get syncExchangeProtocol =>
      'Il a répondu de façon inattendue. Mettez Pécule à jour sur les deux appareils, puis synchronisez à nouveau.';

  @override
  String get syncExchangeUnsupportedVersion =>
      'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis synchronisez à nouveau.';

  @override
  String get syncExchangeUnknownDevice =>
      'Il ne reconnaît peut-être plus cet appareil, ou un autre a répondu à sa place. Ouvrez Pécule sur l’autre appareil, vérifiez qu’il a toujours celui-ci dans ses Appareils appairés, puis synchronisez à nouveau. S’il ne l’a plus, ou si rien ne change, retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.';

  @override
  String get syncExchangeWrongKey =>
      'Les deux appareils n’ont peut-être plus la même clé, ou un autre a répondu à sa place. Ouvrez Pécule sur l’autre appareil, vérifiez qu’il a toujours celui-ci dans ses Appareils appairés, puis synchronisez à nouveau. S’il ne l’a plus, ou si rien ne change, retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.';

  @override
  String get syncExchangeLocalOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que lui. Mettez celle-ci à jour pour reprendre la synchro.';

  @override
  String get syncExchangePeerOutdated =>
      'Il a une version de Pécule plus ancienne. Mettez-la à jour là-bas pour reprendre la synchro.';

  @override
  String get syncExchangeClockSkew =>
      'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis synchronisez à nouveau.';

  @override
  String get syncExchangeSameDevice =>
      'Les deux appareils portent la même identité, sans doute parce que les données de l’un ont été copiées sur l’autre. Retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.';

  @override
  String get syncExchangeStoreFailed =>
      'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis synchronisez à nouveau.';

  @override
  String get syncExchangePeerFailed =>
      'Il n’a pas pu lire ou écrire son budget. Libérez-y de l’espace si besoin, relancez-y Pécule, puis synchronisez à nouveau.';

  @override
  String get syncJoinUnreachable =>
      'L’autre appareil ne répond pas. Gardez-y ouvert Ajouter un appareil et vérifiez qu’ils sont sur le même réseau. S’il a un pare-feu, autorisez-y le port TCP 47800.';

  @override
  String get syncJoinInterrupted =>
      'La connexion a été coupée avant la fin. Gardez Pécule ouvert sur les deux appareils, puis recommencez.';

  @override
  String get syncJoinProtocol =>
      'L’autre appareil a répondu de façon inattendue. Vérifiez l’adresse, et mettez Pécule à jour sur les deux appareils.';

  @override
  String get syncJoinUnsupportedVersion =>
      'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis recommencez.';

  @override
  String get syncJoinCannotListen =>
      'Aucun port réseau n’a pu être ouvert. Vérifiez que le système laisse Pécule accéder au réseau, puis relancez-le.';

  @override
  String get syncJoinWrongCode =>
      'Ce code n’est pas, ou plus, celui de l’autre appareil. Il change à chaque fois : prenez celui qui s’y affiche en ce moment.';

  @override
  String get syncJoinLocalOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que l’autre. Mettez-la à jour ici, puis recommencez.';

  @override
  String get syncJoinPeerOutdated =>
      'L’autre appareil a une version de Pécule plus ancienne. Mettez-la à jour là-bas, puis recommencez.';

  @override
  String get syncJoinClockSkew =>
      'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis recommencez.';

  @override
  String get syncJoinSameDevice =>
      'Les deux appareils portent la même identité. Vérifiez l’adresse ; si elle est bonne, effacez les données de Pécule sur celui-ci dans les réglages du système, puis recommencez.';

  @override
  String get syncJoinNotEmpty =>
      'Cet appareil contient déjà un budget, et deux budgets ne se mélangent pas. Supprimez-le d’abord dans Réglages, Import et export.';

  @override
  String get syncJoinBadInvite =>
      'Ce n’est pas un code d’appairage de Pécule. Scannez celui qu’affiche Ajouter un appareil sur l’autre appareil.';

  @override
  String get syncJoinNoOffer =>
      'L’autre appareil n’attend personne. Ouvrez-y Réglages, Appareils et synchro, puis Ajouter un appareil, et recommencez.';

  @override
  String get syncJoinBusy =>
      'L’autre appareil répond déjà à un autre. Attendez un instant, puis recommencez.';

  @override
  String get syncJoinTooManyAttempts =>
      'Trop d’essais manqués : ce code ne sert plus. Affichez-en un nouveau sur l’autre appareil, puis recommencez.';

  @override
  String get syncJoinOfferExpired =>
      'Ce code a expiré. Affichez-en un nouveau sur l’autre appareil, puis recommencez.';

  @override
  String get syncJoinRefused =>
      'La demande a été refusée sur l’autre appareil. Si les deux codes étaient bien les mêmes, recommencez et acceptez-la là-bas.';

  @override
  String get syncJoinCancelled =>
      'La demande a été annulée. Recommencez quand vous voulez.';

  @override
  String get syncJoinPeerCancelled =>
      'La fenêtre s’est fermée sur l’autre appareil. Rouvrez-y Ajouter un appareil, puis recommencez.';

  @override
  String get syncJoinStoreFailed =>
      'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis recommencez.';

  @override
  String get syncJoinPeerFailed =>
      'L’autre appareil n’a pas pu lire ou écrire son budget. Relancez-y Pécule, puis recommencez.';

  @override
  String get syncHostInterrupted =>
      'La connexion avec le nouvel appareil a été coupée. Gardez Pécule ouvert des deux côtés, puis recommencez là-bas.';

  @override
  String get syncHostProtocol =>
      'Un appareil a répondu de façon inattendue. Mettez Pécule à jour des deux côtés, puis recommencez là-bas.';

  @override
  String get syncHostUnsupportedVersion =>
      'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis recommencez là-bas.';

  @override
  String get syncHostWrongCode =>
      'Un appareil a donné un mauvais code. Vérifiez là-bas les chiffres saisis, puis recommencez.';

  @override
  String get syncHostLocalOutdated =>
      'Cet appareil a une version de Pécule plus ancienne que le nouveau. Mettez-la à jour ici, puis recommencez.';

  @override
  String get syncHostPeerOutdated =>
      'Le nouvel appareil a une version de Pécule plus ancienne. Mettez-la à jour là-bas, puis recommencez.';

  @override
  String get syncHostClockSkew =>
      'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis recommencez là-bas.';

  @override
  String get syncHostSameDevice =>
      'Les deux appareils portent la même identité. Effacez les données de Pécule sur le nouveau dans les réglages de son système, puis recommencez.';

  @override
  String get syncHostNotEmpty =>
      'Le nouvel appareil contient déjà un budget, et deux budgets ne se mélangent pas. Supprimez-le d’abord là-bas, dans Réglages, Import et export.';

  @override
  String get syncHostTooManyAttempts =>
      'Trop d’essais manqués : ce code ne sert plus. Affichez-en un nouveau.';

  @override
  String get syncHostOfferExpired =>
      'Ce code a expiré. Affichez-en un nouveau.';

  @override
  String get syncHostRefused =>
      'Demande refusée. Le code reste valable : recommencez là-bas si c’était une erreur.';

  @override
  String get syncHostCancelled =>
      'Ce code ne sert plus. Affichez-en un nouveau.';

  @override
  String get syncHostPeerCancelled =>
      'Le nouvel appareil a abandonné. Recommencez là-bas quand vous voulez.';

  @override
  String get syncHostStoreFailed =>
      'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis affichez un nouveau code.';

  @override
  String get syncHostPeerFailed =>
      'Le nouvel appareil n’a pas pu écrire le budget. Libérez-y de l’espace si besoin, relancez-y Pécule, puis recommencez.';

  @override
  String get transactionEditTitle => 'Modifier l’opération';

  @override
  String get transactionKindGroup => 'Type d’opération';

  @override
  String get transactionOut => 'Sortie';

  @override
  String get transactionIncome => 'Entrée';

  @override
  String get transactionSaveAndNew => 'Enregistrer et nouvelle';

  @override
  String get transactionDeleteTransaction => 'Supprimer l’opération';

  @override
  String get transactionNeedAmount => 'Saisissez un montant.';

  @override
  String get transactionChoosePayee => 'Choisir un tiers';

  @override
  String get transactionPayeeHint => 'Nom du tiers';

  @override
  String get transactionTransfers => 'Virements entre comptes';

  @override
  String transactionTransferTo(String account) {
    return 'Virement vers $account';
  }

  @override
  String transactionTransferFrom(String account) {
    return 'Virement depuis $account';
  }

  @override
  String get transactionPayeeGroup => 'Tiers enregistrés';

  @override
  String get transactionSearchPayee => 'Rechercher ou saisir un nouveau tiers';

  @override
  String get transactionNoPayeeMatch =>
      'Aucun tiers ne correspond. Créez-le ci-dessus.';

  @override
  String transactionCreatePayee(String name) {
    return 'Créer « $name »';
  }

  @override
  String transactionPayeeRule(String category) {
    return 'Règle : $category';
  }

  @override
  String get transactionLineCategory => 'Catégorie de cette ligne';

  @override
  String get transactionFromRule => 'Selon votre règle';

  @override
  String get transactionToAssignHint =>
      'Revenu à répartir entre vos catégories';

  @override
  String get transactionSplitOption => 'Ventiler…';

  @override
  String get transactionSplitAcross => 'Ventiler sur plusieurs catégories';

  @override
  String get transactionSplitHint =>
      'Répartir ce montant entre plusieurs catégories';

  @override
  String transactionSplitValue(int count) {
    return 'Ventilée sur $count catégories';
  }

  @override
  String get transactionSplitMark => 'Opération ventilée';

  @override
  String transactionSplitShort(int count) {
    return 'Ventilée · $count catégories';
  }

  @override
  String transactionOverspend(String amount) {
    return 'Dépassement de $amount — à couvrir depuis une autre catégorie après l’enregistrement';
  }

  @override
  String get transactionSplit => 'Ventilation';

  @override
  String get transactionRemoveLine => 'Retirer cette ligne';

  @override
  String get transactionRest => 'Reste';

  @override
  String get transactionFillRest => 'Reporter le reste sur la dernière ligne';

  @override
  String get transactionLineAmount => 'Montant de cette ligne';

  @override
  String get transactionChooseAccount => 'Choisir un compte';

  @override
  String get transactionYesterday => 'Hier';

  @override
  String get transactionPreviousDay => 'Jour précédent';

  @override
  String get transactionNextDay => 'Jour suivant';

  @override
  String get transactionNoFlag => 'Aucun marqueur';

  @override
  String get transactionFlagHint =>
      'Renommez un marqueur en modifiant son nom.';

  @override
  String get transactionChoose => 'Choisir';

  @override
  String get transactionChosen => 'Choisi';

  @override
  String get transactionNoteHint => 'Ajouter une note';

  @override
  String get transactionClearedOn => 'Figure sur le relevé de la banque';

  @override
  String get transactionClearedOff => 'Pas encore sur le relevé de la banque';

  @override
  String get transactionKeep => 'Conserver';

  @override
  String get transactionKeypadMinus => 'Soustraire';

  @override
  String get transactionNoAccountTitle => 'Ajoutez d’abord un compte';

  @override
  String get transactionNoAccountText =>
      'Une opération se range dans un compte. Créez celui où elle a eu lieu, avec son solde d’aujourd’hui.';

  @override
  String get transactionPlanned => 'Opération planifiée';

  @override
  String get transactionSaved => 'Opération enregistrée';

  @override
  String transactionPartOf(String amount) {
    return 'Part d’une opération de $amount';
  }

  @override
  String transactionLineAmountOf(String category) {
    return 'Montant pour $category';
  }

  @override
  String get transactionThisLine => 'cette ligne';

  @override
  String transactionFlagName(String color) {
    return 'Nom du marqueur $color';
  }

  @override
  String get transactionRed => 'Rouge';

  @override
  String get transactionOrange => 'Orange';

  @override
  String get transactionGreen => 'Vert';

  @override
  String get transactionBlue => 'Bleu';

  @override
  String get transactionTeal => 'Turquoise';

  @override
  String get transactionGray => 'Gris';

  @override
  String transactionDeleteText(String payee, String amount) {
    return '$payee · $amount. Son montant revient à la catégorie et au solde du compte. Vous pouvez annuler depuis l’historique.';
  }

  @override
  String transactionDeleteTransferText(String payee, String amount) {
    return '$payee · $amount. Le virement disparaît des deux comptes. Vous pouvez annuler depuis l’historique.';
  }

  @override
  String get ynabTitle => 'Reprendre depuis YNAB';

  @override
  String get ynabExit => 'Quitter la reprise';

  @override
  String get ynabSourceTitle => 'D’où reprendre votre budget ?';

  @override
  String get ynabSourceText =>
      'Pécule ne fait que lire : rien n’est modifié ni supprimé dans YNAB.';

  @override
  String get ynabSourceGroup => 'Source de la reprise';

  @override
  String get ynabFileSource => 'Fichier d’export';

  @override
  String get ynabFileSourceText =>
      'Le plus simple. Tout se passe hors ligne, sans rien connecter.';

  @override
  String get ynabApiSource => 'Accès direct, avec un jeton';

  @override
  String get ynabApiSourceText =>
      'Le plus complet : objectifs et opérations planifiées suivent aussi.';

  @override
  String get ynabPickFile => 'Choisir l’archive exportée de YNAB';

  @override
  String get ynabPickFileText =>
      'L’archive .zip telle quelle, ou ses deux fichiers : le plan et le registre.';

  @override
  String get ynabRemoveFile => 'Retirer l’archive';

  @override
  String get ynabFileTypes => 'Export YNAB';

  @override
  String get ynabPlan => 'Plan';

  @override
  String get ynabRegister => 'Registre';

  @override
  String ynabPlanFound(int months, int categories) {
    final intl.NumberFormat monthsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String monthsString = monthsNumberFormat.format(months);
    final intl.NumberFormat categoriesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String categoriesString = categoriesNumberFormat.format(categories);

    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$monthsString mois',
      one: '$monthsString mois',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categoriesString catégories',
      one: '$categoriesString catégorie',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String ynabRegisterFound(int operations, int accounts) {
    final intl.NumberFormat operationsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String operationsString = operationsNumberFormat.format(operations);
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      operations,
      locale: localeName,
      other: '$operationsString opérations',
      one: '$operationsString opération',
    );
    String _temp1 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString comptes',
      one: '$accountsString compte',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get ynabHowFile => 'Obtenir l’export';

  @override
  String get ynabNotYnab =>
      'Ce fichier n’est pas un export de YNAB : il n’a ni plan ni registre.';

  @override
  String get ynabNoRegister =>
      'Il manque le registre, le fichier des opérations. Donnez l’archive entière, ou ses deux fichiers ensemble.';

  @override
  String get ynabNoPlan =>
      'Il manque le plan, le fichier des catégories. Donnez l’archive entière, ou ses deux fichiers ensemble.';

  @override
  String get ynabBadArchive =>
      'Cette archive ne s’ouvre pas. Téléchargez-la de nouveau depuis YNAB.';

  @override
  String get ynabToken => 'Jeton d’accès personnel';

  @override
  String get ynabTokenField => 'Jeton d’accès personnel YNAB';

  @override
  String get ynabTokenHint => 'Collez le jeton ici';

  @override
  String get ynabReadPlans => 'Lire mes plans';

  @override
  String get ynabReread => 'Relire';

  @override
  String get ynabReading => 'Lecture…';

  @override
  String ynabPlansFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString plans trouvés',
      one: '$countString plan trouvé',
    );
    return 'Jeton valide · $_temp0';
  }

  @override
  String get ynabPlanToTake => 'Plan à reprendre';

  @override
  String ynabModified(String day) {
    return 'Modifié le $day';
  }

  @override
  String get ynabHowToken => 'Créer le jeton';

  @override
  String get ynabTokenNote =>
      'Le jeton sert à une seule lecture, depuis cet appareil. Il n’est ni enregistré ni envoyé à vos autres appareils. Vous pouvez le révoquer dans YNAB dès la reprise terminée.';

  @override
  String get ynabBadToken =>
      'YNAB refuse ce jeton. Vérifiez qu’il est copié en entier, ou créez-en un autre.';

  @override
  String get ynabTooMany =>
      'YNAB limite un jeton à 200 demandes par heure. Réessayez un peu plus tard.';

  @override
  String get ynabNotFound =>
      'Ce plan n’existe plus dans YNAB. Relisez vos plans.';

  @override
  String get ynabUnreachable =>
      'YNAB ne répond pas. Vérifiez la connexion de cet appareil, puis réessayez.';

  @override
  String get ynabNoPlans => 'Ce compte YNAB n’a aucun plan à reprendre.';

  @override
  String get ynabCompareTitle => 'Ce que chaque source reprend';

  @override
  String get ynabCompareTable => 'Contenu repris selon la source';

  @override
  String get ynabContent => 'Contenu';

  @override
  String get ynabTokenShort => 'Jeton';

  @override
  String get ynabCarried => 'Repris';

  @override
  String get ynabPartly => 'Repris en partie';

  @override
  String get ynabNotCarried => 'Non repris';

  @override
  String get ynabCompareAccounts => 'Comptes, soldes et opérations';

  @override
  String get ynabComparePayees => 'Tiers, notes, pointage';

  @override
  String get ynabCompareCategories =>
      'Catégories, groupes, attributions de chaque mois';

  @override
  String get ynabCompareSplits => 'Ventilations';

  @override
  String get ynabCompareSplitsNote => 'Chaque part devient une opération';

  @override
  String get ynabCompareTypes => 'Type de chaque compte';

  @override
  String get ynabCompareTypesNote =>
      'Absent du fichier : à confirmer à l’étape suivante';

  @override
  String get ynabCompareHidden => 'Catégories masquées';

  @override
  String get ynabCompareHiddenNote =>
      'Le fichier ne dit pas lesquelles le sont';

  @override
  String get ynabContentTitle => 'Voici ce qui a été lu';

  @override
  String ynabContentFromPlan(String plan) {
    return 'Tout vient du plan « $plan ». Décochez ce que vous ne voulez pas reprendre.';
  }

  @override
  String get ynabContentFromFile =>
      'Tout vient des deux fichiers de l’archive. Décochez ce que vous ne voulez pas reprendre.';

  @override
  String ynabAccountsKept(int kept, int all) {
    return '$kept sur $all repris';
  }

  @override
  String ynabTake(String name) {
    return 'Reprendre $name';
  }

  @override
  String get ynabClosed => 'Clôturé';

  @override
  String ynabTypeOf(String name) {
    return 'Type du compte $name';
  }

  @override
  String get ynabTypeNote =>
      'Le fichier ne dit pas de quel type est chaque compte : il est déduit du nom et des opérations. Corrigez-le si besoin, surtout pour les cartes et les comptes de suivi.';

  @override
  String get ynabBanks => 'Banques connectées';

  @override
  String get ynabBanksText =>
      'Vos banques restent connectées. Choisissez le compte repris de YNAB que chaque compte bancaire alimentera. Les opérations déjà dans YNAB sont reconnues, pas ajoutées deux fois.';

  @override
  String get ynabLinkLater => 'Lier plus tard';

  @override
  String ynabCategoriesHint(int groups, int categories) {
    final intl.NumberFormat groupsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String groupsString = groupsNumberFormat.format(groups);
    final intl.NumberFormat categoriesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String categoriesString = categoriesNumberFormat.format(categories);

    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groupsString groupes',
      one: '$groupsString groupe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categoriesString catégories',
      one: '$categoriesString catégorie',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get ynabCardPaymentsTo =>
      'Pas repris : la dépense à la carte est prise sur ses catégories';

  @override
  String ynabTakeHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reprendre les $count catégories masquées',
      one: 'Reprendre la catégorie masquée',
    );
    return '$_temp0';
  }

  @override
  String ynabHiddenText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Elles arrivent masquées, avec leur historique.',
      one: 'Elle arrive masquée, avec son historique.',
    );
    return '$_temp0';
  }

  @override
  String get ynabWords => 'Les mots changent, pas les données';

  @override
  String get ynabCheckTitle => 'Vérifier avant de reprendre';

  @override
  String get ynabCheckText =>
      'Les soldes calculés par Pécule sont comparés à ceux de YNAB, compte par compte.';

  @override
  String get ynabHistory => 'Historique à reprendre';

  @override
  String get ynabAllHistory => 'Tout l’historique';

  @override
  String ynabAllHistoryText(int months, String since) {
    final intl.NumberFormat monthsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String monthsString = monthsNumberFormat.format(months);

    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$monthsString mois',
      one: '$monthsString mois',
    );
    return '$_temp0, depuis $since. Statistiques complètes dès le premier jour.';
  }

  @override
  String ynabSinceYear(int year) {
    return 'Depuis le 1er janvier $year';
  }

  @override
  String get ynabSinceYearText =>
      'Un solde de départ par compte remplace ce qui précède.';

  @override
  String get ynabBalancesOnly => 'Les soldes seulement';

  @override
  String get ynabBalancesOnlyText =>
      'Un nouveau départ : comptes, catégories et attributions du mois en cours.';

  @override
  String ynabOperationsShort(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString op.',
      zero: 'Aucune op.',
    );
    return '$_temp0';
  }

  @override
  String get ynabNameNote =>
      'Le nom que porte le budget dans Pécule, sur tous vos appareils.';

  @override
  String get ynabNameMissing => 'Donnez un nom au budget.';

  @override
  String get ynabReplaceNote =>
      'La reprise remplace le budget de cet appareil, en une seule action : « Annuler » le remet tel qu’il était.';

  @override
  String get ynabBalanceCheck => 'Contrôle des soldes';

  @override
  String get ynabBalanceTable => 'Soldes dans YNAB et dans Pécule';

  @override
  String get ynabSame => 'Identiques';

  @override
  String get ynabDiffer => 'Différents';

  @override
  String get ynabNotGiven => 'Non fourni';

  @override
  String ynabMismatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count montants diffèrent de YNAB.',
      one: 'Un montant diffère de YNAB.',
    );
    return '$_temp0';
  }

  @override
  String get ynabToAssignNotGiven =>
      'L’export fichier ne donne pas le reste à attribuer de YNAB : celui de Pécule est calculé à partir des attributions et des opérations.';

  @override
  String get ynabToAssignCards =>
      'Ce qui était attribué aux paiements des cartes revient au reste à attribuer : Pécule n’a pas ces catégories.';

  @override
  String get ynabToAssignChoices =>
      'Les comptes ou catégories laissés de côté changent le reste à attribuer.';

  @override
  String get ynabTodo => 'À refaire à la main';

  @override
  String get ynabTodoGoalsText =>
      'L’export fichier ne les contient pas. Les catégories arrivent sans objectif.';

  @override
  String get ynabTodoScheduledText =>
      'Absentes du registre exporté : à recréer dans Planifiées.';

  @override
  String ynabSkippedGoals(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objectifs non repris',
      one: '$countString objectif non repris',
    );
    return '$_temp0';
  }

  @override
  String ynabSkippedScheduled(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations planifiées non reprises',
      one: '$countString opération planifiée non reprise',
    );
    return '$_temp0';
  }

  @override
  String get ynabUseToken => 'Les reprendre aussi, avec un jeton d’accès';

  @override
  String ynabAllIn(int goals, int scheduled) {
    final intl.NumberFormat goalsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String goalsString = goalsNumberFormat.format(goals);
    final intl.NumberFormat scheduledNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String scheduledString = scheduledNumberFormat.format(scheduled);

    String _temp0 = intl.Intl.pluralLogic(
      goals,
      locale: localeName,
      other: '$goalsString objectifs',
      one: '$goalsString objectif',
    );
    String _temp1 = intl.Intl.pluralLogic(
      scheduled,
      locale: localeName,
      other: '$scheduledString opérations planifiées',
      one: '$scheduledString opération planifiée',
    );
    return 'Repris aussi grâce au jeton : $_temp0 et $_temp1. Rien à refaire à la main.';
  }

  @override
  String get ynabDoneTitle => 'Budget repris';

  @override
  String get ynabDoneMatch =>
      'Les soldes concordent avec YNAB. Votre abonnement et vos données là-bas ne sont pas touchés.';

  @override
  String get ynabDoneText =>
      'Votre abonnement et vos données dans YNAB ne sont pas touchés.';

  @override
  String get ynabOpeningsOnly => 'Soldes de départ';

  @override
  String get ynabDoneExtras => 'Objectifs · planifiées';

  @override
  String get ynabOpenBudget => 'Ouvrir le budget';

  @override
  String get ynabOpenBank => 'Connecter ma banque';

  @override
  String get ynabOpenDevices => 'Ajouter mes autres appareils';

  @override
  String get ynabSource => 'Source';

  @override
  String get ynabTokenSource => 'Jeton d’accès';

  @override
  String get ynabToChoose => 'À choisir';

  @override
  String get ynabDestination => 'Destination';

  @override
  String get ynabReplacesBudget => 'Remplace ce budget';

  @override
  String ynabBalancesOn(String day) {
    return 'Soldes au $day';
  }

  @override
  String ynabOperations(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations',
      one: '$countString opération',
      zero: 'Soldes de départ seulement',
    );
    return '$_temp0';
  }

  @override
  String ynabAccountsOf(int kept, int all) {
    return '$kept sur $all';
  }

  @override
  String ynabBarText(String source, int accounts, String operations) {
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString comptes',
      one: '$accountsString compte',
    );
    return '$source · $_temp0 · $operations';
  }

  @override
  String get ynabNextSource =>
      'Pécule lit le contenu et vous montre les comptes et les catégories trouvés. Rien n’est encore créé.';

  @override
  String get ynabNextContent =>
      'Vous choisissez la profondeur d’historique, puis les soldes sont comparés à ceux de YNAB.';

  @override
  String get ynabNextCheck =>
      'Le budget est créé sur cet appareil. Vos autres appareils le recevront à leur prochaine synchro.';

  @override
  String get ynabReadContent => 'Lire le contenu';

  @override
  String get ynabTakeOver => 'Reprendre le budget';

  @override
  String get ynabTakingOver => 'Reprise en cours…';

  @override
  String get ynabTakingOverShort => 'Reprise…';

  @override
  String get ynabWriting => 'Écriture du budget sur cet appareil…';

  @override
  String get ynabReadingContent => 'Lecture du contenu…';

  @override
  String get ynabFailed =>
      'La reprise n’a pas pu être enregistrée. Rien n’a été modifié.';

  @override
  String get ynabFromImport => 'Vous venez de YNAB ?';

  @override
  String get ynabFromImportText =>
      'Reprenez tout le budget d’un coup plutôt qu’un compte à la fois.';

  @override
  String get ynabStepCheck => 'Vérification';

  @override
  String get ynabStepSourceLong => 'Choisir la source';

  @override
  String get ynabStepContentLong => 'Comptes et catégories';

  @override
  String ynabDetected(String separator, String decimal, String dates) {
    String _temp0 = intl.Intl.selectLogic(separator, {
      'tab': 'tabulations',
      'other': 'virgules',
    });
    String _temp1 = intl.Intl.selectLogic(decimal, {
      'comma': 'virgule décimale',
      'other': 'point décimal',
    });
    return 'Détecté : colonnes séparées par des $_temp0, $_temp1, dates au format $dates.';
  }

  @override
  String get ynabFileHow1 =>
      'Ouvrez YNAB dans un navigateur : l’export n’existe pas dans ses applications mobiles.';

  @override
  String get ynabFileHow2 =>
      'Cliquez sur le nom du plan, en haut à gauche, puis sur « Export Plan ».';

  @override
  String get ynabFileHow3 => 'Donnez ici l’archive téléchargée, telle quelle.';

  @override
  String get ynabApiHow1 =>
      'Dans YNAB sur le web, ouvrez « Account Settings », puis « Developer Settings ».';

  @override
  String get ynabApiHow2 =>
      'Sous « Personal Access Tokens », créez un jeton avec « New Token ». Un compte créé avec Google ou Apple doit d’abord se donner un mot de passe.';

  @override
  String get ynabApiHow3 =>
      'Copiez-le aussitôt : YNAB ne l’affiche en clair qu’une seule fois.';

  @override
  String ynabFilesFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fichiers reconnus',
      one: '$countString fichier reconnu',
    );
    return '$_temp0';
  }

  @override
  String ynabOperationCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString opérations',
      one: '$countString opération',
    );
    return '$_temp0';
  }

  @override
  String ynabOffBudget(String operations) {
    return '$operations · hors budget';
  }

  @override
  String ynabAccountWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'comptes',
      one: 'compte',
    );
    return '$_temp0';
  }

  @override
  String ynabCategoryWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'catégories',
      one: 'catégorie',
    );
    return '$_temp0';
  }

  @override
  String ynabOperationWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'opérations',
      one: 'opération',
    );
    return '$_temp0';
  }

  @override
  String ynabMonthWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mois de budget',
      one: 'mois de budget',
    );
    return '$_temp0';
  }

  @override
  String ynabAllMatch(int accounts) {
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString comptes',
      one: '$accountsString compte',
    );
    return 'Tout concorde au centime : $_temp0.';
  }

  @override
  String ynabAllMatchToAssign(int accounts) {
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString comptes',
      one: '$accountsString compte',
    );
    return 'Tout concorde au centime : $_temp0 et le reste à attribuer.';
  }

  @override
  String ynabSkippedGoalsText(String names) {
    return '$names : Pécule ne suit pas ce genre d’objectif.';
  }

  @override
  String ynabSkippedScheduledText(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ventilées',
      one: 'ventilée',
    );
    return '$names : $_temp0 ou d’un rythme que Pécule ne connaît pas.';
  }

  @override
  String ynabSourceMark(String source, String mark) {
    return '$source : $mark';
  }

  @override
  String get updateTitle => 'Nouvelle version';

  @override
  String updateOffer(String version, String size) {
    return 'La version $version est disponible ($size). Pécule se ferme pour l’installer, et votre budget reste tel quel.';
  }

  @override
  String get updateInstall => 'Installer';

  @override
  String updateDownloading(String received, String total) {
    return 'Téléchargement : $received sur $total';
  }

  @override
  String get updateConfirm =>
      'Confirmez l’installation dans la fenêtre d’Android. Pécule se ferme ensuite.';

  @override
  String get updateUnreachable =>
      'Le téléchargement n’a pas abouti. Vérifiez la connexion et l’espace libre, puis réessayez.';

  @override
  String get updateDamaged =>
      'Le fichier reçu n’est pas celui qui était attendu : il a été supprimé. Réessayez plus tard.';

  @override
  String get updateCancelled => 'L’installation a été annulée.';

  @override
  String get updateConflict =>
      'Android refuse cette mise à jour : elle n’est pas signée comme la version installée, qui reste en place.';

  @override
  String get updateRefused =>
      'Android n’a pas pu installer la mise à jour. La version actuelle reste en place.';

  @override
  String get updateNone => 'Pécule est à jour.';

  @override
  String get updateRow => 'Mise à jour';

  @override
  String updateAvailable(String version) {
    return 'La version $version est disponible.';
  }

  @override
  String get updateCheck => 'Vérifier';

  @override
  String get updateChecking => 'Recherche en cours…';

  @override
  String get updateCheckFailed =>
      'La vérification a échoué. Réessayez plus tard.';

  @override
  String get updateAuto => 'Vérifier automatiquement';

  @override
  String get updateAutoDesc =>
      'Une fois par jour, Pécule demande à GitHub quelle est la dernière version. Rien de votre budget n’est envoyé.';
}
