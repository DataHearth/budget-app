// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @commonSelected.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} sélectionnée} other{{count} sélectionnées}}'**
  String commonSelected(int count);

  /// No description provided for @commonSelect.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner {name}'**
  String commonSelect(String name);

  /// No description provided for @commonKeep.
  ///
  /// In fr, this message translates to:
  /// **'Garder'**
  String get commonKeep;

  /// No description provided for @commonNotYet.
  ///
  /// In fr, this message translates to:
  /// **'Cet écran n’est pas encore disponible.'**
  String get commonNotYet;

  /// No description provided for @commonUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler : {label}'**
  String commonUndo(String label);

  /// No description provided for @commonLabelValue.
  ///
  /// In fr, this message translates to:
  /// **'{label} : {value}'**
  String commonLabelValue(String label, String value);

  /// No description provided for @commonOverspentBy.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement de {amount}'**
  String commonOverspentBy(String amount);

  /// No description provided for @commonAndOthers.
  ///
  /// In fr, this message translates to:
  /// **'{names} et {count, plural, one{{count} autre} other{{count} autres}}'**
  String commonAndOthers(String names, int count);

  /// No description provided for @commonEveryDay.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour'**
  String get commonEveryDay;

  /// No description provided for @commonEveryWeek.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get commonEveryWeek;

  /// No description provided for @commonEveryMonth.
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois'**
  String get commonEveryMonth;

  /// No description provided for @commonEveryYear.
  ///
  /// In fr, this message translates to:
  /// **'Chaque année'**
  String get commonEveryYear;

  /// No description provided for @commonFileBytes.
  ///
  /// In fr, this message translates to:
  /// **'{count} octets'**
  String commonFileBytes(int count);

  /// No description provided for @commonFileKilobytes.
  ///
  /// In fr, this message translates to:
  /// **'{count} Ko'**
  String commonFileKilobytes(int count);

  /// No description provided for @commonFileMegabytes.
  ///
  /// In fr, this message translates to:
  /// **'{count} Mo'**
  String commonFileMegabytes(String count);

  /// No description provided for @commonWaiting.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération en attente} =1{1 opération en attente} other{{count} opérations en attente}}'**
  String commonWaiting(int count);

  /// No description provided for @commonUncategorized.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{1 opération} other{{count} opérations}} sans catégorie'**
  String commonUncategorized(int count);

  /// No description provided for @commonDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get commonDone;

  /// No description provided for @commonCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get commonDelete;

  /// No description provided for @commonName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get commonName;

  /// No description provided for @commonCategoryName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la catégorie'**
  String get commonCategoryName;

  /// No description provided for @commonAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get commonAvailable;

  /// No description provided for @commonSpent.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé'**
  String get commonSpent;

  /// No description provided for @commonAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get commonAdd;

  /// No description provided for @commonNote.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get commonNote;

  /// No description provided for @commonBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get commonBudget;

  /// No description provided for @commonThisMonth.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois-ci'**
  String get commonThisMonth;

  /// No description provided for @commonPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Période'**
  String get commonPeriod;

  /// No description provided for @commonDate.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get commonDate;

  /// No description provided for @commonPayee.
  ///
  /// In fr, this message translates to:
  /// **'Tiers'**
  String get commonPayee;

  /// No description provided for @commonAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get commonAccount;

  /// No description provided for @commonAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get commonAmount;

  /// No description provided for @commonToReview.
  ///
  /// In fr, this message translates to:
  /// **'À valider'**
  String get commonToReview;

  /// No description provided for @commonEraseDigit.
  ///
  /// In fr, this message translates to:
  /// **'Effacer le dernier chiffre'**
  String get commonEraseDigit;

  /// No description provided for @commonLeftToAssign.
  ///
  /// In fr, this message translates to:
  /// **'Reste à attribuer'**
  String get commonLeftToAssign;

  /// No description provided for @commonChooseCategory.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une catégorie'**
  String get commonChooseCategory;

  /// No description provided for @commonPreviousMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get commonPreviousMonth;

  /// No description provided for @commonNextMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get commonNextMonth;

  /// No description provided for @commonCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get commonCategory;

  /// No description provided for @commonGoal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif'**
  String get commonGoal;

  /// No description provided for @commonSeeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get commonSeeAll;

  /// No description provided for @commonNoSpending.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense ce mois-ci.'**
  String get commonNoSpending;

  /// No description provided for @commonBackToBudget.
  ///
  /// In fr, this message translates to:
  /// **'Retour au budget'**
  String get commonBackToBudget;

  /// No description provided for @commonEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get commonEdit;

  /// No description provided for @commonDue.
  ///
  /// In fr, this message translates to:
  /// **'Échéance'**
  String get commonDue;

  /// No description provided for @commonImportFile.
  ///
  /// In fr, this message translates to:
  /// **'Importer un fichier'**
  String get commonImportFile;

  /// No description provided for @commonBackToAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Retour aux comptes'**
  String get commonBackToAccounts;

  /// No description provided for @commonClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get commonClose;

  /// No description provided for @commonBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get commonBack;

  /// No description provided for @commonContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get commonContinue;

  /// No description provided for @commonImport.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get commonImport;

  /// No description provided for @commonAddAccount.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un compte'**
  String get commonAddAccount;

  /// No description provided for @commonBankLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé bancaire'**
  String get commonBankLabel;

  /// No description provided for @commonStatus.
  ///
  /// In fr, this message translates to:
  /// **'État'**
  String get commonStatus;

  /// No description provided for @commonOutflows.
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get commonOutflows;

  /// No description provided for @commonInflows.
  ///
  /// In fr, this message translates to:
  /// **'Entrées'**
  String get commonInflows;

  /// No description provided for @commonFile.
  ///
  /// In fr, this message translates to:
  /// **'Fichier'**
  String get commonFile;

  /// No description provided for @commonType.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get commonType;

  /// No description provided for @commonOpenReview.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir « À valider »'**
  String get commonOpenReview;

  /// No description provided for @commonScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Planifiées'**
  String get commonScheduled;

  /// No description provided for @commonScheduledTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Opérations planifiées'**
  String get commonScheduledTransactions;

  /// No description provided for @commonSelectAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout sélectionner'**
  String get commonSelectAll;

  /// No description provided for @commonLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get commonLater;

  /// No description provided for @commonDeleteTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette opération ?'**
  String get commonDeleteTransaction;

  /// No description provided for @commonNoPayee.
  ///
  /// In fr, this message translates to:
  /// **'Sans tiers'**
  String get commonNoPayee;

  /// No description provided for @commonTransfer.
  ///
  /// In fr, this message translates to:
  /// **'Virement'**
  String get commonTransfer;

  /// No description provided for @commonToAssign.
  ///
  /// In fr, this message translates to:
  /// **'À attribuer'**
  String get commonToAssign;

  /// No description provided for @commonNoCategory.
  ///
  /// In fr, this message translates to:
  /// **'Sans catégorie'**
  String get commonNoCategory;

  /// No description provided for @commonAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get commonAccounts;

  /// No description provided for @commonAllAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes'**
  String get commonAllAccounts;

  /// No description provided for @commonStatistics.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get commonStatistics;

  /// No description provided for @commonBank.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get commonBank;

  /// No description provided for @commonBankSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchro bancaire'**
  String get commonBankSync;

  /// No description provided for @commonSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get commonSettings;

  /// No description provided for @commonMore.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get commonMore;

  /// No description provided for @commonNewBudget.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau budget'**
  String get commonNewBudget;

  /// No description provided for @commonExportFailed.
  ///
  /// In fr, this message translates to:
  /// **'L’export n’a pas pu être enregistré'**
  String get commonExportFailed;

  /// No description provided for @commonCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get commonCategories;

  /// No description provided for @commonToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get commonToday;

  /// No description provided for @commonGoals.
  ///
  /// In fr, this message translates to:
  /// **'Objectifs'**
  String get commonGoals;

  /// No description provided for @commonGroup.
  ///
  /// In fr, this message translates to:
  /// **'Groupe'**
  String get commonGroup;

  /// No description provided for @commonAssets.
  ///
  /// In fr, this message translates to:
  /// **'Actifs'**
  String get commonAssets;

  /// No description provided for @commonDebts.
  ///
  /// In fr, this message translates to:
  /// **'Dettes'**
  String get commonDebts;

  /// No description provided for @commonNetWorth.
  ///
  /// In fr, this message translates to:
  /// **'Patrimoine net'**
  String get commonNetWorth;

  /// No description provided for @commonBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde'**
  String get commonBalance;

  /// No description provided for @commonTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Opérations'**
  String get commonTransactions;

  /// No description provided for @commonBudgetName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du budget'**
  String get commonBudgetName;

  /// No description provided for @commonCurrency.
  ///
  /// In fr, this message translates to:
  /// **'Devise'**
  String get commonCurrency;

  /// No description provided for @commonNumberFormat.
  ///
  /// In fr, this message translates to:
  /// **'Format des nombres'**
  String get commonNumberFormat;

  /// No description provided for @commonWeekStart.
  ///
  /// In fr, this message translates to:
  /// **'Premier jour de la semaine'**
  String get commonWeekStart;

  /// No description provided for @commonMonthStart.
  ///
  /// In fr, this message translates to:
  /// **'Début du mois budgétaire'**
  String get commonMonthStart;

  /// No description provided for @commonExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get commonExport;

  /// No description provided for @commonNever.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get commonNever;

  /// No description provided for @commonFrequency.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence'**
  String get commonFrequency;

  /// No description provided for @commonRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get commonRestore;

  /// No description provided for @commonShow.
  ///
  /// In fr, this message translates to:
  /// **'Afficher'**
  String get commonShow;

  /// No description provided for @commonSearchPayee.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un tiers'**
  String get commonSearchPayee;

  /// No description provided for @commonRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get commonRemove;

  /// No description provided for @commonBankFileText.
  ///
  /// In fr, this message translates to:
  /// **'CSV, OFX, QFX ou QIF téléchargé depuis votre banque.'**
  String get commonBankFileText;

  /// No description provided for @commonYnabBudget.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre un budget YNAB'**
  String get commonYnabBudget;

  /// No description provided for @commonTracking.
  ///
  /// In fr, this message translates to:
  /// **'Suivi'**
  String get commonTracking;

  /// No description provided for @commonSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser'**
  String get commonSync;

  /// No description provided for @commonConnectBank.
  ///
  /// In fr, this message translates to:
  /// **'Connecter une banque'**
  String get commonConnectBank;

  /// No description provided for @commonRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get commonRetry;

  /// No description provided for @commonManualAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte manuel'**
  String get commonManualAccount;

  /// No description provided for @commonCurrentBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde courant'**
  String get commonCurrentBalance;

  /// No description provided for @commonUncleared.
  ///
  /// In fr, this message translates to:
  /// **'Non pointé'**
  String get commonUncleared;

  /// No description provided for @commonReconcile.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier le solde'**
  String get commonReconcile;

  /// No description provided for @commonReconcileShort.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get commonReconcileShort;

  /// No description provided for @commonNoTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération pour l’instant.'**
  String get commonNoTransactions;

  /// No description provided for @commonNotAnAmount.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas un montant.'**
  String get commonNotAnAmount;

  /// No description provided for @commonNewTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération'**
  String get commonNewTransaction;

  /// No description provided for @commonFlag.
  ///
  /// In fr, this message translates to:
  /// **'Marqueur'**
  String get commonFlag;

  /// No description provided for @commonOutflow.
  ///
  /// In fr, this message translates to:
  /// **'Sortie'**
  String get commonOutflow;

  /// No description provided for @commonInflow.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get commonInflow;

  /// No description provided for @commonCleared.
  ///
  /// In fr, this message translates to:
  /// **'Pointée'**
  String get commonCleared;

  /// No description provided for @commonMerge.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner'**
  String get commonMerge;

  /// No description provided for @commonKeepBoth.
  ///
  /// In fr, this message translates to:
  /// **'Garder les deux'**
  String get commonKeepBoth;

  /// No description provided for @commonCategorize.
  ///
  /// In fr, this message translates to:
  /// **'Catégoriser'**
  String get commonCategorize;

  /// No description provided for @commonApprove.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get commonApprove;

  /// No description provided for @commonAddLine.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une ligne'**
  String get commonAddLine;

  /// No description provided for @commonPairedDevices.
  ///
  /// In fr, this message translates to:
  /// **'Appareils appairés'**
  String get commonPairedDevices;

  /// 1 to 12
  ///
  /// In fr, this message translates to:
  /// **'{month, select, 1{janvier} 2{février} 3{mars} 4{avril} 5{mai} 6{juin} 7{juillet} 8{août} 9{septembre} 10{octobre} 11{novembre} other{décembre}}'**
  String dateMonth(String month);

  /// 1 to 12
  ///
  /// In fr, this message translates to:
  /// **'{month, select, 1{janv.} 2{févr.} 3{mars} 4{avr.} 5{mai} 6{juin} 7{juil.} 8{août} 9{sept.} 10{oct.} 11{nov.} other{déc.}}'**
  String dateShortMonth(String month);

  /// 1, Monday, to 7
  ///
  /// In fr, this message translates to:
  /// **'{weekday, select, 1{lundi} 2{mardi} 3{mercredi} 4{jeudi} 5{vendredi} 6{samedi} other{dimanche}}'**
  String dateWeekday(String weekday);

  /// 1, Monday, to 7
  ///
  /// In fr, this message translates to:
  /// **'{weekday, select, 1{lun.} 2{mar.} 3{mer.} 4{jeu.} 5{ven.} 6{sam.} other{dim.}}'**
  String dateShortWeekday(String weekday);

  /// No description provided for @dateMonthYear.
  ///
  /// In fr, this message translates to:
  /// **'{month} {year}'**
  String dateMonthYear(String month, int year);

  /// In a list: 15 déc.
  ///
  /// In fr, this message translates to:
  /// **'{day} {month}'**
  String dateShort(int day, String month);

  /// In a sentence: 1er janv., 15 décembre
  ///
  /// In fr, this message translates to:
  /// **'{day, plural, =1{1er} other{{day}}} {month}'**
  String dateDayMonth(int day, String month);

  /// The date is a day and its month
  ///
  /// In fr, this message translates to:
  /// **'{date} {year}'**
  String dateWithYear(String date, int year);

  /// 1 to 31
  ///
  /// In fr, this message translates to:
  /// **'{day, select, 1{1er} other{{day}}}'**
  String dateDayOfMonth(String day);

  /// No description provided for @datePeriod.
  ///
  /// In fr, this message translates to:
  /// **'{first} – {last}'**
  String datePeriod(String first, String last);

  /// The day of the month from dateDayOfMonth; follows “by”, or stands on a button
  ///
  /// In fr, this message translates to:
  /// **'le {day}'**
  String dateTheDay(String day);

  /// The day of the month from dateDayOfMonth
  ///
  /// In fr, this message translates to:
  /// **'le {day}'**
  String dateOnTheDay(String day);

  /// No description provided for @dateOnWeekday.
  ///
  /// In fr, this message translates to:
  /// **'le {weekday}'**
  String dateOnWeekday(String weekday);

  /// No description provided for @dateOnDate.
  ///
  /// In fr, this message translates to:
  /// **'le {date}'**
  String dateOnDate(String date);

  /// No description provided for @dateTime.
  ///
  /// In fr, this message translates to:
  /// **'{hour} h {minute}'**
  String dateTime(String hour, String minute);

  /// No description provided for @dateTodayAt.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui, {time}'**
  String dateTodayAt(String time);

  /// No description provided for @dateYesterdayAt.
  ///
  /// In fr, this message translates to:
  /// **'Hier, {time}'**
  String dateYesterdayAt(String time);

  /// No description provided for @dateJustNow.
  ///
  /// In fr, this message translates to:
  /// **'à l’instant'**
  String get dateJustNow;

  /// No description provided for @dateMinutesAgo.
  ///
  /// In fr, this message translates to:
  /// **'il y a {count} min'**
  String dateMinutesAgo(int count);

  /// No description provided for @dateHoursAgo.
  ///
  /// In fr, this message translates to:
  /// **'il y a {count} h'**
  String dateHoursAgo(int count);

  /// No description provided for @dateYesterday.
  ///
  /// In fr, this message translates to:
  /// **'hier'**
  String get dateYesterday;

  /// No description provided for @dateDaysAgo.
  ///
  /// In fr, this message translates to:
  /// **'il y a {count} jours'**
  String dateDaysAgo(int count);

  /// No description provided for @numberPercent.
  ///
  /// In fr, this message translates to:
  /// **'{value} %'**
  String numberPercent(String value);

  /// Of percentages and file sizes; amounts follow the budget
  ///
  /// In fr, this message translates to:
  /// **','**
  String get numberDecimalSeparator;

  /// No description provided for @numberThousands.
  ///
  /// In fr, this message translates to:
  /// **'{count}'**
  String numberThousands(int count);

  /// No description provided for @currencyEur.
  ///
  /// In fr, this message translates to:
  /// **'EUR — euro (€)'**
  String get currencyEur;

  /// No description provided for @currencyChf.
  ///
  /// In fr, this message translates to:
  /// **'CHF — franc suisse'**
  String get currencyChf;

  /// No description provided for @currencyGbp.
  ///
  /// In fr, this message translates to:
  /// **'GBP — livre sterling (£)'**
  String get currencyGbp;

  /// No description provided for @currencyUsd.
  ///
  /// In fr, this message translates to:
  /// **'USD — dollar américain (\$)'**
  String get currencyUsd;

  /// No description provided for @accountsImportSub.
  ///
  /// In fr, this message translates to:
  /// **'CSV, OFX, QFX ou QIF de votre banque'**
  String get accountsImportSub;

  /// No description provided for @accountsManual.
  ///
  /// In fr, this message translates to:
  /// **'Manuel'**
  String get accountsManual;

  /// No description provided for @accountsNoBank.
  ///
  /// In fr, this message translates to:
  /// **'Sans banque liée'**
  String get accountsNoBank;

  /// No description provided for @accountsClosedFold.
  ///
  /// In fr, this message translates to:
  /// **'Comptes clôturés'**
  String get accountsClosedFold;

  /// No description provided for @accountsReopen.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrir'**
  String get accountsReopen;

  /// No description provided for @accountsHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer'**
  String get accountsHide;

  /// No description provided for @accountsSelected.
  ///
  /// In fr, this message translates to:
  /// **'Compte sélectionné'**
  String get accountsSelected;

  /// No description provided for @accountsSynced.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisé'**
  String get accountsSynced;

  /// No description provided for @accountsCleared.
  ///
  /// In fr, this message translates to:
  /// **'Solde pointé'**
  String get accountsCleared;

  /// No description provided for @accountsLastSync.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro'**
  String get accountsLastSync;

  /// No description provided for @accountsLastReconcile.
  ///
  /// In fr, this message translates to:
  /// **'Dernière vérification'**
  String get accountsLastReconcile;

  /// No description provided for @accountsInBudget.
  ///
  /// In fr, this message translates to:
  /// **'Compté dans le budget'**
  String get accountsInBudget;

  /// No description provided for @accountsCounted.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get accountsCounted;

  /// No description provided for @accountsTrackedOnly.
  ///
  /// In fr, this message translates to:
  /// **'Non, suivi seulement'**
  String get accountsTrackedOnly;

  /// No description provided for @accountsOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les opérations'**
  String get accountsOpen;

  /// No description provided for @accountsRecent.
  ///
  /// In fr, this message translates to:
  /// **'Dernières opérations'**
  String get accountsRecent;

  /// No description provided for @accountsAddOne.
  ///
  /// In fr, this message translates to:
  /// **'En ajouter une'**
  String get accountsAddOne;

  /// No description provided for @accountsManage.
  ///
  /// In fr, this message translates to:
  /// **'Gérer le compte'**
  String get accountsManage;

  /// No description provided for @accountsRename.
  ///
  /// In fr, this message translates to:
  /// **'Renommer le compte'**
  String get accountsRename;

  /// No description provided for @accountsClose.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer le compte'**
  String get accountsClose;

  /// No description provided for @accountsCloseText.
  ///
  /// In fr, this message translates to:
  /// **'Il quitte les listes et garde son historique. Vous pourrez le rouvrir.'**
  String get accountsCloseText;

  /// No description provided for @accountsCloseBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Ramenez son solde à zéro pour le clôturer.'**
  String get accountsCloseBlocked;

  /// No description provided for @accountsLinkBank.
  ///
  /// In fr, this message translates to:
  /// **'Lier à un compte bancaire'**
  String get accountsLinkBank;

  /// No description provided for @accountsLinkBankText.
  ///
  /// In fr, this message translates to:
  /// **'Ses opérations arriveront de la banque, dans « À valider ».'**
  String get accountsLinkBankText;

  /// No description provided for @accountsConnectBankText.
  ///
  /// In fr, this message translates to:
  /// **'Connectez une banque, puis choisissez ce compte à l’étape « Associer les comptes ».'**
  String get accountsConnectBankText;

  /// No description provided for @accountsReopenAccount.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrir le compte'**
  String get accountsReopenAccount;

  /// No description provided for @accountsDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le compte'**
  String get accountsDelete;

  /// No description provided for @accountsCashHint.
  ///
  /// In fr, this message translates to:
  /// **'Compté dans le budget : son solde s’ajoute au « Reste à attribuer ».'**
  String get accountsCashHint;

  /// No description provided for @accountsCreditHint.
  ///
  /// In fr, this message translates to:
  /// **'Les dépenses par carte sont mises de côté automatiquement dans une catégorie de paiement dédiée.'**
  String get accountsCreditHint;

  /// No description provided for @accountsTrackingHint.
  ///
  /// In fr, this message translates to:
  /// **'Suivi seulement : visible dans votre patrimoine net, jamais dans le budget.'**
  String get accountsTrackingHint;

  /// No description provided for @accountsReviewSub.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à valider} one{{count} ligne bancaire en attente} other{{count} lignes bancaires en attente}}'**
  String accountsReviewSub(int count);

  /// No description provided for @accountsSyncedAgo.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisé {when}'**
  String accountsSyncedAgo(String when);

  /// No description provided for @accountsManualLine.
  ///
  /// In fr, this message translates to:
  /// **'{type} · Manuel'**
  String accountsManualLine(String type);

  /// No description provided for @accountsPin.
  ///
  /// In fr, this message translates to:
  /// **'Épingler {name}'**
  String accountsPin(String name);

  /// No description provided for @accountsUnpin.
  ///
  /// In fr, this message translates to:
  /// **'Désépingler {name}'**
  String accountsUnpin(String name);

  /// No description provided for @accountsClosedLine.
  ///
  /// In fr, this message translates to:
  /// **'{type} · Clôturé en {month}'**
  String accountsClosedLine(String type, String month);

  /// No description provided for @accountsHiddenClosed.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} compte clôturé masqué} other{{count} comptes clôturés masqués}}'**
  String accountsHiddenClosed(int count);

  /// No description provided for @accountsCashFamily.
  ///
  /// In fr, this message translates to:
  /// **'Liquidités'**
  String get accountsCashFamily;

  /// No description provided for @accountsCreditFamily.
  ///
  /// In fr, this message translates to:
  /// **'Crédit'**
  String get accountsCreditFamily;

  /// No description provided for @accountsDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {name} ?'**
  String accountsDeleteTitle(String name);

  /// No description provided for @accountsDeleteText.
  ///
  /// In fr, this message translates to:
  /// **'Ses opérations sont supprimées avec lui : son solde sort du budget et les dépenses qu’il portait ne comptent plus dans leurs catégories.'**
  String get accountsDeleteText;

  /// No description provided for @accountsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte pour l’instant'**
  String get accountsEmptyTitle;

  /// No description provided for @accountsEmptyText.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez ceux que vous utilisez, avec leur solde d’aujourd’hui. L’argent des comptes courants, d’épargne et d’espèces devient votre « Reste à attribuer ».'**
  String get accountsEmptyText;

  /// No description provided for @accountsNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Compte joint'**
  String get accountsNameHint;

  /// No description provided for @accountsNameMissing.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom au compte.'**
  String get accountsNameMissing;

  /// No description provided for @accountsBalanceToday.
  ///
  /// In fr, this message translates to:
  /// **'Solde aujourd’hui'**
  String get accountsBalanceToday;

  /// No description provided for @accountsLoanTerms.
  ///
  /// In fr, this message translates to:
  /// **'Intérêts et frais du prêt'**
  String get accountsLoanTerms;

  /// No description provided for @accountsLoanTermsText.
  ///
  /// In fr, this message translates to:
  /// **'Taux, assurance et autres frais, déduits à chaque mensualité.'**
  String get accountsLoanTermsText;

  /// No description provided for @accountsLoanRate.
  ///
  /// In fr, this message translates to:
  /// **'Taux d’intérêt annuel (%)'**
  String get accountsLoanRate;

  /// No description provided for @accountsLoanInsurance.
  ///
  /// In fr, this message translates to:
  /// **'Assurance par mois'**
  String get accountsLoanInsurance;

  /// No description provided for @accountsLoanOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre, par mois'**
  String get accountsLoanOther;

  /// No description provided for @accountsLoanHint.
  ///
  /// In fr, this message translates to:
  /// **'Déduits de chaque mensualité, dès ce mois-ci. « Autre » s’ajoute à la dette ; mettez un moins pour une réduction.'**
  String get accountsLoanHint;

  /// No description provided for @accountsLoanRateInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Un taux entre 0 et 99,999.'**
  String get accountsLoanRateInvalid;

  /// No description provided for @accountsCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer le compte'**
  String get accountsCreate;

  /// Heads a column
  ///
  /// In fr, this message translates to:
  /// **'Synchro'**
  String get accountsColumnSync;

  /// Heads a narrow column
  ///
  /// In fr, this message translates to:
  /// **'Vérifié'**
  String get accountsColumnReconciled;

  /// No description provided for @bankSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Accès en lecture seule, via Enable Banking'**
  String get bankSubtitle;

  /// No description provided for @bankAddBank.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une banque'**
  String get bankAddBank;

  /// No description provided for @bankRatherImport.
  ///
  /// In fr, this message translates to:
  /// **'Plutôt importer un fichier'**
  String get bankRatherImport;

  /// No description provided for @bankConnections.
  ///
  /// In fr, this message translates to:
  /// **'Connexions'**
  String get bankConnections;

  /// No description provided for @bankConfiguration.
  ///
  /// In fr, this message translates to:
  /// **'Configuration'**
  String get bankConfiguration;

  /// No description provided for @bankLog.
  ///
  /// In fr, this message translates to:
  /// **'Journal de synchro'**
  String get bankLog;

  /// No description provided for @bankLogEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune synchro pour l’instant.'**
  String get bankLogEmpty;

  /// No description provided for @bankAdded.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien de nouveau} one{{count} nouvelle opération} other{{count} nouvelles opérations}}'**
  String bankAdded(int count);

  /// No description provided for @bankExpiredEntry.
  ///
  /// In fr, this message translates to:
  /// **'Consentement expiré : synchro en pause'**
  String get bankExpiredEntry;

  /// No description provided for @bankClosedEntry.
  ///
  /// In fr, this message translates to:
  /// **'Déconnectée : accès retiré à la banque'**
  String get bankClosedEntry;

  /// No description provided for @bankAppTitle.
  ///
  /// In fr, this message translates to:
  /// **'Application Enable Banking'**
  String get bankAppTitle;

  /// No description provided for @bankQuerying.
  ///
  /// In fr, this message translates to:
  /// **'Interrogation de la banque…'**
  String get bankQuerying;

  /// No description provided for @bankSyncing.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation…'**
  String get bankSyncing;

  /// No description provided for @bankKeyMissing.
  ///
  /// In fr, this message translates to:
  /// **'Clé absente'**
  String get bankKeyMissing;

  /// No description provided for @bankKeyMissingHere.
  ///
  /// In fr, this message translates to:
  /// **'Clé absente sur cet appareil'**
  String get bankKeyMissingHere;

  /// No description provided for @bankKeyMissingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Il manque la clé de votre banque'**
  String get bankKeyMissingTitle;

  /// No description provided for @bankKeyMissingText.
  ///
  /// In fr, this message translates to:
  /// **'Votre budget est relié à {banks} depuis un autre appareil, mais la clé Enable Banking (.pem) ne quitte jamais l’appareil où elle a été saisie. Ajoutez-la ici pour que cet appareil interroge aussi la banque. Sinon, il recevra les opérations des autres appareils, à chaque synchro.'**
  String bankKeyMissingText(String banks);

  /// No description provided for @bankKeyMissingNote.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil n’a pas la clé Enable Banking : il ne peut pas interroger la banque, et reçoit seulement les opérations de vos autres appareils.'**
  String get bankKeyMissingNote;

  /// No description provided for @bankKeyAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter la clé'**
  String get bankKeyAdd;

  /// No description provided for @bankConsent.
  ///
  /// In fr, this message translates to:
  /// **'Consentement'**
  String get bankConsent;

  /// No description provided for @bankValidUntil.
  ///
  /// In fr, this message translates to:
  /// **'Valable jusqu’au {day}'**
  String bankValidUntil(String day);

  /// No description provided for @bankEndedOn.
  ///
  /// In fr, this message translates to:
  /// **'Terminé le {day}'**
  String bankEndedOn(String day);

  /// No description provided for @bankRenew.
  ///
  /// In fr, this message translates to:
  /// **'Renouveler'**
  String get bankRenew;

  /// No description provided for @bankDaysLeft.
  ///
  /// In fr, this message translates to:
  /// **' {left, plural, =0{jours restants} =1{jour restant} other{jours restants}} sur {total}. Un rappel arrive {notice} jours avant la fin.'**
  String bankDaysLeft(int left, int total, int notice);

  /// No description provided for @bankExpiredText.
  ///
  /// In fr, this message translates to:
  /// **'La synchro est en pause. Renouvelez le consentement pour la reprendre.'**
  String get bankExpiredText;

  /// No description provided for @bankWhatIfExpires.
  ///
  /// In fr, this message translates to:
  /// **'Que se passe-t-il à l’expiration ?'**
  String get bankWhatIfExpires;

  /// No description provided for @bankExpiryText.
  ///
  /// In fr, this message translates to:
  /// **'La synchro se met en pause. Rien n’est supprimé : comptes, opérations et catégories restent tels quels. Pour reprendre, reconnectez-vous chez votre banque ; les jours manqués sont récupérés à la synchro suivante. En attendant, vous pouvez saisir vos opérations à la main ou importer un fichier.'**
  String get bankExpiryText;

  /// No description provided for @bankLinked.
  ///
  /// In fr, this message translates to:
  /// **'Comptes liés'**
  String get bankLinked;

  /// No description provided for @bankNoLinks.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte lié.'**
  String get bankNoLinks;

  /// No description provided for @bankUnlinked.
  ///
  /// In fr, this message translates to:
  /// **'Non lié'**
  String get bankUnlinked;

  /// No description provided for @bankChangeAccount.
  ///
  /// In fr, this message translates to:
  /// **'Changer de compte'**
  String get bankChangeAccount;

  /// No description provided for @bankPickAccount.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un compte'**
  String get bankPickAccount;

  /// No description provided for @bankNoAccount.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte'**
  String get bankNoAccount;

  /// No description provided for @bankNoBankAccount.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte bancaire'**
  String get bankNoBankAccount;

  /// No description provided for @bankAlreadyLinked.
  ///
  /// In fr, this message translates to:
  /// **'Déjà lié à {name}'**
  String bankAlreadyLinked(String name);

  /// No description provided for @bankOfAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte bancaire de {name}'**
  String bankOfAccount(String name);

  /// No description provided for @bankReplacedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Garder « {name} » ?'**
  String bankReplacedTitle(String name);

  /// No description provided for @bankReplacedText.
  ///
  /// In fr, this message translates to:
  /// **'La banque alimentera désormais « {target} ». Si « {old} » est le même compte, supprimez-le avec ses opérations : sinon elles compteraient deux fois. Si c’est un autre compte, gardez-le ; il ne sera plus synchronisé.'**
  String bankReplacedText(String old, String target);

  /// No description provided for @bankSince.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le {day}'**
  String bankSince(String day);

  /// No description provided for @bankImportOf.
  ///
  /// In fr, this message translates to:
  /// **'Importer les opérations de {name}'**
  String bankImportOf(String name);

  /// No description provided for @bankSinceOf.
  ///
  /// In fr, this message translates to:
  /// **'Début de la synchro de {name} : {day}. Changer'**
  String bankSinceOf(String name, String day);

  /// No description provided for @bankFrequencyText.
  ///
  /// In fr, this message translates to:
  /// **'Les nouvelles lignes arrivent dans « À valider », jamais directement dans le budget.'**
  String get bankFrequencyText;

  /// No description provided for @bankFrequencyGroup.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence de synchro'**
  String get bankFrequencyGroup;

  /// No description provided for @bankDisconnect.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter cette banque'**
  String get bankDisconnect;

  /// No description provided for @bankDisconnectTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter {bank} ?'**
  String bankDisconnectTitle(String bank);

  /// No description provided for @bankDisconnectText.
  ///
  /// In fr, this message translates to:
  /// **'Pécule cesse de lire vos comptes chez {bank} et y retire son accès. Vos comptes, opérations et catégories restent tels quels.'**
  String bankDisconnectText(String bank);

  /// No description provided for @bankDisconnectConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter'**
  String get bankDisconnectConfirm;

  /// No description provided for @bankKept.
  ///
  /// In fr, this message translates to:
  /// **'Accès conservés'**
  String get bankKept;

  /// No description provided for @bankKeptText.
  ///
  /// In fr, this message translates to:
  /// **'Accordé pour un budget supprimé depuis. Valable jusqu’au {day}.'**
  String bankKeptText(String day);

  /// No description provided for @bankKeptResume.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser ici'**
  String get bankKeptResume;

  /// No description provided for @bankKeptReading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture des comptes partagés…'**
  String get bankKeptReading;

  /// No description provided for @bankKeptLapsed.
  ///
  /// In fr, this message translates to:
  /// **'{bank} ne reconnaît plus l’accès accordé : autorisez-le de nouveau.'**
  String bankKeptLapsed(String bank);

  /// No description provided for @bankKeptWithdraw.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’accès'**
  String get bankKeptWithdraw;

  /// No description provided for @bankKeptWithdrawTitle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’accès à {bank} ?'**
  String bankKeptWithdrawTitle(String bank);

  /// No description provided for @bankKeptWithdrawText.
  ///
  /// In fr, this message translates to:
  /// **'Pécule ne pourra plus lire vos comptes chez {bank} sans une nouvelle autorisation.'**
  String bankKeptWithdrawText(String bank);

  /// No description provided for @bankNoConnection.
  ///
  /// In fr, this message translates to:
  /// **'Aucune banque connectée'**
  String get bankNoConnection;

  /// No description provided for @bankNoConnectionText.
  ///
  /// In fr, this message translates to:
  /// **'Connectez une banque : ses opérations arrivent d’elles-mêmes dans « À valider », jamais directement dans le budget.'**
  String get bankNoConnectionText;

  /// No description provided for @bankNotConfigured.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fournisseur configuré'**
  String get bankNotConfigured;

  /// No description provided for @bankNotConfiguredText.
  ///
  /// In fr, this message translates to:
  /// **'Pour joindre une banque, Pécule passe par votre propre application Enable Banking. Renseignez d’abord son identifiant et sa clé privée.'**
  String get bankNotConfiguredText;

  /// No description provided for @bankConfigure.
  ///
  /// In fr, this message translates to:
  /// **'Configurer Enable Banking'**
  String get bankConfigure;

  /// No description provided for @bankAppIntro.
  ///
  /// In fr, this message translates to:
  /// **'Pécule joint votre banque par l’intermédiaire de votre propre application Enable Banking. Créez-la dans votre compte Enable Banking, puis indiquez ici son identifiant et sa clé privée. La clé reste sur cet appareil : elle n’est ni synchronisée, ni sauvegardée, et n’est envoyée à personne. Seules les signatures faites avec elle partent vers Enable Banking.'**
  String get bankAppIntro;

  /// No description provided for @bankAppId.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant de l’application'**
  String get bankAppId;

  /// No description provided for @bankNotSet.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get bankNotSet;

  /// No description provided for @bankFill.
  ///
  /// In fr, this message translates to:
  /// **'Renseigner'**
  String get bankFill;

  /// No description provided for @bankKey.
  ///
  /// In fr, this message translates to:
  /// **'Clé privée (.pem)'**
  String get bankKey;

  /// No description provided for @bankKeyLoaded.
  ///
  /// In fr, this message translates to:
  /// **'Chargée'**
  String get bankKeyLoaded;

  /// No description provided for @bankNoKey.
  ///
  /// In fr, this message translates to:
  /// **'Aucune clé chargée'**
  String get bankNoKey;

  /// No description provided for @bankReplace.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get bankReplace;

  /// No description provided for @bankLoad.
  ///
  /// In fr, this message translates to:
  /// **'Charger'**
  String get bankLoad;

  /// No description provided for @bankKeyTypes.
  ///
  /// In fr, this message translates to:
  /// **'Clé privée PEM'**
  String get bankKeyTypes;

  /// No description provided for @bankBadKey.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas une clé privée RSA au format PEM, non chiffrée.'**
  String get bankBadKey;

  /// No description provided for @bankRedirect.
  ///
  /// In fr, this message translates to:
  /// **'URL de redirection'**
  String get bankRedirect;

  /// No description provided for @bankRedirectText.
  ///
  /// In fr, this message translates to:
  /// **'À déclarer telle quelle parmi les URL de redirection de votre application Enable Banking. Celle proposée, une page de Pécule hébergée par GitHub, ramène à cet appareil : Pécule reçoit la réponse de la banque sans rien vous demander. Avec une autre, vous copiez l’adresse de retour vous-même.'**
  String get bankRedirectText;

  /// No description provided for @bankBadRedirect.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse complète, en https://, ou en http://localhost avec un port.'**
  String get bankBadRedirect;

  /// No description provided for @bankCopy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get bankCopy;

  /// No description provided for @bankCopied.
  ///
  /// In fr, this message translates to:
  /// **'Copié'**
  String get bankCopied;

  /// No description provided for @bankEnvironment.
  ///
  /// In fr, this message translates to:
  /// **'Environnement'**
  String get bankEnvironment;

  /// No description provided for @bankEnvironmentText.
  ///
  /// In fr, this message translates to:
  /// **'Le bac à sable utilise des banques de test et des comptes fictifs. La production joint les vraies banques. Il est fixé à la création de l’application chez Enable Banking : le test de connexion le lit.'**
  String get bankEnvironmentText;

  /// No description provided for @bankSandbox.
  ///
  /// In fr, this message translates to:
  /// **'Bac à sable'**
  String get bankSandbox;

  /// No description provided for @bankProduction.
  ///
  /// In fr, this message translates to:
  /// **'Production'**
  String get bankProduction;

  /// No description provided for @bankEnvironmentUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore lu'**
  String get bankEnvironmentUnknown;

  /// No description provided for @bankTest.
  ///
  /// In fr, this message translates to:
  /// **'Tester la connexion'**
  String get bankTest;

  /// No description provided for @bankTesting.
  ///
  /// In fr, this message translates to:
  /// **'Test en cours…'**
  String get bankTesting;

  /// No description provided for @bankAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Application acceptée par Enable Banking'**
  String get bankAccepted;

  /// No description provided for @bankTestRefused.
  ///
  /// In fr, this message translates to:
  /// **'Enable Banking refuse l’identifiant ou la clé.'**
  String get bankTestRefused;

  /// No description provided for @bankTestInactive.
  ///
  /// In fr, this message translates to:
  /// **'L’application n’est pas active chez Enable Banking.'**
  String get bankTestInactive;

  /// No description provided for @bankTestRedirect.
  ///
  /// In fr, this message translates to:
  /// **'Cette URL de redirection n’est pas déclarée dans l’application.'**
  String get bankTestRedirect;

  /// No description provided for @bankTestUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Enable Banking n’a pas répondu. Vérifiez la connexion à Internet.'**
  String get bankTestUnreachable;

  /// No description provided for @bankTestTooMany.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes envoyées à Enable Banking : réessayez plus tard.'**
  String get bankTestTooMany;

  /// No description provided for @bankIncomplete.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez l’identifiant et la clé d’abord.'**
  String get bankIncomplete;

  /// No description provided for @bankStepLine.
  ///
  /// In fr, this message translates to:
  /// **'Étape {step} sur {steps}'**
  String bankStepLine(int step, int steps);

  /// No description provided for @bankPickTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir votre banque'**
  String get bankPickTitle;

  /// No description provided for @bankConsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Autoriser la lecture'**
  String get bankConsentTitle;

  /// No description provided for @bankWaitingTitle.
  ///
  /// In fr, this message translates to:
  /// **'En attente de votre banque'**
  String get bankWaitingTitle;

  /// No description provided for @bankMapTitle.
  ///
  /// In fr, this message translates to:
  /// **'Associer les comptes'**
  String get bankMapTitle;

  /// No description provided for @bankDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'C’est prêt'**
  String get bankDoneTitle;

  /// No description provided for @bankCountry.
  ///
  /// In fr, this message translates to:
  /// **'Pays'**
  String get bankCountry;

  /// No description provided for @bankCountryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Pays de la banque'**
  String get bankCountryLabel;

  /// No description provided for @bankSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une banque'**
  String get bankSearch;

  /// No description provided for @bankNoBanks.
  ///
  /// In fr, this message translates to:
  /// **'Aucune banque ne correspond. Vérifiez l’orthographe, ou importez un fichier.'**
  String get bankNoBanks;

  /// No description provided for @bankLoadingBanks.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des banques…'**
  String get bankLoadingBanks;

  /// No description provided for @bankBanksFailed.
  ///
  /// In fr, this message translates to:
  /// **'La liste des banques n’a pas pu être lue.'**
  String get bankBanksFailed;

  /// No description provided for @bankContinueTo.
  ///
  /// In fr, this message translates to:
  /// **'Continuer vers {bank}'**
  String bankContinueTo(String bank);

  /// The name of the bank follows
  ///
  /// In fr, this message translates to:
  /// **'Vous allez autoriser Pécule à lire vos comptes chez '**
  String get bankConsentIntro;

  /// No description provided for @bankWaitingHead.
  ///
  /// In fr, this message translates to:
  /// **'Terminez dans votre navigateur…'**
  String get bankWaitingHead;

  /// No description provided for @bankReturnText.
  ///
  /// In fr, this message translates to:
  /// **'Votre banque vous renvoie ensuite vers votre URL de redirection. Copiez l’adresse complète de cette page et collez-la ici.'**
  String get bankReturnText;

  /// No description provided for @bankReturnAlone.
  ///
  /// In fr, this message translates to:
  /// **'Pécule continue tout seul dès que votre banque a répondu. Si votre navigateur affiche une erreur à la fin, copiez l’adresse complète de la page et collez-la ici.'**
  String get bankReturnAlone;

  /// No description provided for @bankPageGranted.
  ///
  /// In fr, this message translates to:
  /// **'Votre banque a donné son accord'**
  String get bankPageGranted;

  /// No description provided for @bankPageDenied.
  ///
  /// In fr, this message translates to:
  /// **'L’accès n’a pas été accordé'**
  String get bankPageDenied;

  /// No description provided for @bankPageBack.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez fermer cette page et revenir dans Pécule.'**
  String get bankPageBack;

  /// No description provided for @bankReturnField.
  ///
  /// In fr, this message translates to:
  /// **'Adresse de retour'**
  String get bankReturnField;

  /// No description provided for @bankCopyLink.
  ///
  /// In fr, this message translates to:
  /// **'Copier le lien'**
  String get bankCopyLink;

  /// No description provided for @bankReturnInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse ne contient pas de code d’autorisation.'**
  String get bankReturnInvalid;

  /// No description provided for @bankReturnForeign.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse ne vient pas de cette demande : recommencez depuis Pécule.'**
  String get bankReturnForeign;

  /// No description provided for @bankDenied.
  ///
  /// In fr, this message translates to:
  /// **'La banque n’a pas donné l’accès : {reason}'**
  String bankDenied(String reason);

  /// No description provided for @bankFinished.
  ///
  /// In fr, this message translates to:
  /// **'J’ai terminé chez ma banque'**
  String get bankFinished;

  /// No description provided for @bankShared.
  ///
  /// In fr, this message translates to:
  /// **'{bank} a partagé {count, plural, =1{1 compte} other{{count} comptes}}. Choisissez où va chacun.'**
  String bankShared(String bank, int count);

  /// No description provided for @bankSharedNone.
  ///
  /// In fr, this message translates to:
  /// **'La banque n’a partagé aucun compte.'**
  String get bankSharedNone;

  /// No description provided for @bankDestination.
  ///
  /// In fr, this message translates to:
  /// **'Destination de {name}'**
  String bankDestination(String name);

  /// No description provided for @bankExisting.
  ///
  /// In fr, this message translates to:
  /// **'Compte existant : {name}'**
  String bankExisting(String name);

  /// No description provided for @bankNewAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un nouveau compte'**
  String get bankNewAccount;

  /// No description provided for @bankSkip.
  ///
  /// In fr, this message translates to:
  /// **'Ne pas importer ce compte'**
  String get bankSkip;

  /// No description provided for @bankDuplicatesNote.
  ///
  /// In fr, this message translates to:
  /// **'Les doublons sont détectés. Une ligne bancaire de même montant qu’une opération déjà saisie, à quelques jours près, lui est associée : elle n’est pas ajoutée une seconde fois.'**
  String get bankDuplicatesNote;

  /// No description provided for @bankConnectAccounts.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun compte à connecter} one{Connecter {count} compte} other{Connecter {count} comptes}}'**
  String bankConnectAccounts(int count);

  /// No description provided for @bankConnecting.
  ///
  /// In fr, this message translates to:
  /// **'Connexion en cours…'**
  String get bankConnecting;

  /// No description provided for @bankConnected.
  ///
  /// In fr, this message translates to:
  /// **'{bank} est connectée'**
  String bankConnected(String bank);

  /// No description provided for @bankRenewed.
  ///
  /// In fr, this message translates to:
  /// **'{bank} est reconnectée'**
  String bankRenewed(String bank);

  /// No description provided for @bankWaitingLines.
  ///
  /// In fr, this message translates to:
  /// **'Lignes en attente dans « À valider »'**
  String get bankWaitingLines;

  /// No description provided for @bankNextAuto.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine synchro automatique'**
  String get bankNextAuto;

  /// No description provided for @bankConnectChoiceText.
  ///
  /// In fr, this message translates to:
  /// **'Soldes et opérations arrivent tout seuls, via Enable Banking.'**
  String get bankConnectChoiceText;

  /// No description provided for @bankManualChoiceText.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez les opérations vous-même ou importez des fichiers CSV, OFX, QFX et QIF.'**
  String get bankManualChoiceText;

  /// No description provided for @bankRefused.
  ///
  /// In fr, this message translates to:
  /// **'La banque refuse l’accès : renouvelez le consentement'**
  String get bankRefused;

  /// No description provided for @bankTooMany.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes : la banque limite les synchros, nouvel essai plus tard'**
  String get bankTooMany;

  /// No description provided for @bankRejected.
  ///
  /// In fr, this message translates to:
  /// **'La demande a été refusée'**
  String get bankRejected;

  /// No description provided for @bankUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'La banque n’a pas répondu, nouvel essai plus tard'**
  String get bankUnreachable;

  /// No description provided for @bankAppNotSet.
  ///
  /// In fr, this message translates to:
  /// **'Non configurée'**
  String get bankAppNotSet;

  /// No description provided for @bankAppNoKey.
  ///
  /// In fr, this message translates to:
  /// **'Clé privée à charger'**
  String get bankAppNoKey;

  /// No description provided for @bankAppNoId.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant à renseigner'**
  String get bankAppNoId;

  /// No description provided for @bankAppNotTested.
  ///
  /// In fr, this message translates to:
  /// **'Non testée'**
  String get bankAppNotTested;

  /// No description provided for @bankAppReady.
  ///
  /// In fr, this message translates to:
  /// **'{environment} · clé chargée'**
  String bankAppReady(String environment);

  /// No description provided for @bankAccounts.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{{count} comptes} one{{count} compte} other{{count} comptes}}'**
  String bankAccounts(int count);

  /// No description provided for @bankSyncedShort.
  ///
  /// In fr, this message translates to:
  /// **'synchro {when}'**
  String bankSyncedShort(String when);

  /// No description provided for @bankNeverSyncedShort.
  ///
  /// In fr, this message translates to:
  /// **'jamais synchronisée'**
  String get bankNeverSyncedShort;

  /// No description provided for @bankSynced.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisée {when}'**
  String bankSynced(String when);

  /// No description provided for @bankNeverSynced.
  ///
  /// In fr, this message translates to:
  /// **'Jamais synchronisée'**
  String get bankNeverSynced;

  /// No description provided for @bankAccountNeverSynced.
  ///
  /// In fr, this message translates to:
  /// **'Jamais synchronisé'**
  String get bankAccountNeverSynced;

  /// No description provided for @bankStatusConnected.
  ///
  /// In fr, this message translates to:
  /// **'Connectée'**
  String get bankStatusConnected;

  /// No description provided for @bankStatusRenew.
  ///
  /// In fr, this message translates to:
  /// **'À renouveler'**
  String get bankStatusRenew;

  /// No description provided for @bankStatusFailing.
  ///
  /// In fr, this message translates to:
  /// **'En erreur'**
  String get bankStatusFailing;

  /// No description provided for @bankStatusExpired.
  ///
  /// In fr, this message translates to:
  /// **'Expirée'**
  String get bankStatusExpired;

  /// No description provided for @bankManual.
  ///
  /// In fr, this message translates to:
  /// **'Manuelle'**
  String get bankManual;

  /// No description provided for @bankEveryMinutes.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les {count} min'**
  String bankEveryMinutes(int count);

  /// No description provided for @bankEveryHours.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Toutes les heures} other{Toutes les {count} h}}'**
  String bankEveryHours(int count);

  /// No description provided for @bankEveryDays.
  ///
  /// In fr, this message translates to:
  /// **'Tous les {count} jours'**
  String bankEveryDays(int count);

  /// No description provided for @bankEveryWeeks.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les {count} semaines'**
  String bankEveryWeeks(int count);

  /// No description provided for @bankUnitMinutes.
  ///
  /// In fr, this message translates to:
  /// **'minutes'**
  String get bankUnitMinutes;

  /// No description provided for @bankUnitHours.
  ///
  /// In fr, this message translates to:
  /// **'heures'**
  String get bankUnitHours;

  /// No description provided for @bankUnitDays.
  ///
  /// In fr, this message translates to:
  /// **'jours'**
  String get bankUnitDays;

  /// No description provided for @bankUnitWeeks.
  ///
  /// In fr, this message translates to:
  /// **'semaines'**
  String get bankUnitWeeks;

  /// No description provided for @bankFrequencyHours.
  ///
  /// In fr, this message translates to:
  /// **'{count} h'**
  String bankFrequencyHours(int count);

  /// No description provided for @bankFrequencyDay.
  ///
  /// In fr, this message translates to:
  /// **'1 jour'**
  String get bankFrequencyDay;

  /// No description provided for @bankFrequencyCustom.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get bankFrequencyCustom;

  /// No description provided for @bankFrequencyOpen.
  ///
  /// In fr, this message translates to:
  /// **'Tant que Pécule est ouvert, sinon dès sa prochaine ouverture.'**
  String get bankFrequencyOpen;

  /// No description provided for @bankFrequencyCount.
  ///
  /// In fr, this message translates to:
  /// **'Intervalle'**
  String get bankFrequencyCount;

  /// No description provided for @bankFrequencyUnit.
  ///
  /// In fr, this message translates to:
  /// **'Unité'**
  String get bankFrequencyUnit;

  /// No description provided for @bankFrequencyInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez entre 15 minutes et un an.'**
  String get bankFrequencyInvalid;

  /// No description provided for @bankFrequencyLimit.
  ///
  /// In fr, this message translates to:
  /// **'Beaucoup de banques n’autorisent que 4 synchros automatiques par jour. Au-delà, elles les refusent un moment, et Pécule réessaie plus tard.'**
  String get bankFrequencyLimit;

  /// No description provided for @bankFrance.
  ///
  /// In fr, this message translates to:
  /// **'France'**
  String get bankFrance;

  /// No description provided for @bankBelgium.
  ///
  /// In fr, this message translates to:
  /// **'Belgique'**
  String get bankBelgium;

  /// No description provided for @bankGermany.
  ///
  /// In fr, this message translates to:
  /// **'Allemagne'**
  String get bankGermany;

  /// No description provided for @bankSpain.
  ///
  /// In fr, this message translates to:
  /// **'Espagne'**
  String get bankSpain;

  /// No description provided for @bankItaly.
  ///
  /// In fr, this message translates to:
  /// **'Italie'**
  String get bankItaly;

  /// No description provided for @bankLuxembourg.
  ///
  /// In fr, this message translates to:
  /// **'Luxembourg'**
  String get bankLuxembourg;

  /// No description provided for @bankNetherlands.
  ///
  /// In fr, this message translates to:
  /// **'Pays-Bas'**
  String get bankNetherlands;

  /// No description provided for @bankPortugal.
  ///
  /// In fr, this message translates to:
  /// **'Portugal'**
  String get bankPortugal;

  /// No description provided for @bankFactSite.
  ///
  /// In fr, this message translates to:
  /// **'Vous vous connectez sur le site de votre banque'**
  String get bankFactSite;

  /// No description provided for @bankFactSiteText.
  ///
  /// In fr, this message translates to:
  /// **'Pécule vous envoie chez {bank} et attend. Vous validez là-bas, avec vos codes habituels.'**
  String bankFactSiteText(String bank);

  /// No description provided for @bankFactPassword.
  ///
  /// In fr, this message translates to:
  /// **'Votre mot de passe reste chez votre banque'**
  String get bankFactPassword;

  /// No description provided for @bankFactPasswordText.
  ///
  /// In fr, this message translates to:
  /// **'Pécule ne le voit jamais et ne le conserve pas.'**
  String get bankFactPasswordText;

  /// No description provided for @bankFactReadOnly.
  ///
  /// In fr, this message translates to:
  /// **'Lecture seule'**
  String get bankFactReadOnly;

  /// No description provided for @bankFactReadOnlyText.
  ///
  /// In fr, this message translates to:
  /// **'Soldes et opérations uniquement. Aucun paiement ni virement ne peut partir d’ici.'**
  String get bankFactReadOnlyText;

  /// No description provided for @bankFactDays.
  ///
  /// In fr, this message translates to:
  /// **'Jusqu’à {days} jours, puis à renouveler'**
  String bankFactDays(int days);

  /// No description provided for @bankFactDaysText.
  ///
  /// In fr, this message translates to:
  /// **'Votre banque fixe la durée exacte. Vous pouvez retirer votre consentement à tout moment.'**
  String get bankFactDaysText;

  /// No description provided for @bankWaitingOpened.
  ///
  /// In fr, this message translates to:
  /// **'{bank} s’est ouverte dans votre navigateur. Connectez-vous et autorisez l’accès en lecture.'**
  String bankWaitingOpened(String bank);

  /// No description provided for @bankWaitingLink.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez ce lien dans votre navigateur, connectez-vous chez {bank} et autorisez l’accès en lecture.'**
  String bankWaitingLink(String bank);

  /// No description provided for @bankFlowRefused.
  ///
  /// In fr, this message translates to:
  /// **'Enable Banking refuse la demande. Vérifiez l’application dans Configuration.'**
  String get bankFlowRefused;

  /// No description provided for @bankFlowTooMany.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes : réessayez dans un moment.'**
  String get bankFlowTooMany;

  /// No description provided for @bankFlowRejected.
  ///
  /// In fr, this message translates to:
  /// **'La demande a été refusée. Le code a peut-être déjà servi : recommencez l’autorisation.'**
  String get bankFlowRejected;

  /// No description provided for @bankMapRejected.
  ///
  /// In fr, this message translates to:
  /// **'La banque n’a pas donné les opérations demandées. Choisissez une date de début plus récente, puis réessayez.'**
  String get bankMapRejected;

  /// No description provided for @bankHistoryLoading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture de l’historique…'**
  String get bankHistoryLoading;

  /// No description provided for @bankHistorySince.
  ///
  /// In fr, this message translates to:
  /// **'Opérations disponibles depuis le {day}'**
  String bankHistorySince(String day);

  /// No description provided for @bankHistoryNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération disponible'**
  String get bankHistoryNone;

  /// No description provided for @bankCard.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get bankCard;

  /// A type of bank account
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get bankOther;

  /// No description provided for @bankInMinutes.
  ///
  /// In fr, this message translates to:
  /// **'dans {count} minutes'**
  String bankInMinutes(int count);

  /// No description provided for @bankInHours.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{dans {count} heure} other{dans {count} heures}}'**
  String bankInHours(int count);

  /// No description provided for @bankInDays.
  ///
  /// In fr, this message translates to:
  /// **'dans {count} jours'**
  String bankInDays(int count);

  /// No description provided for @bankInWeeks.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{dans {count} semaine} other{dans {count} semaines}}'**
  String bankInWeeks(int count);

  /// No description provided for @bankRenewConsent.
  ///
  /// In fr, this message translates to:
  /// **'Consentement à renouveler'**
  String get bankRenewConsent;

  /// No description provided for @budgetAutoAssign.
  ///
  /// In fr, this message translates to:
  /// **'Attribution automatique'**
  String get budgetAutoAssign;

  /// No description provided for @budgetAutoTool.
  ///
  /// In fr, this message translates to:
  /// **'Attribution auto'**
  String get budgetAutoTool;

  /// No description provided for @budgetAutoOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options d’attribution automatique'**
  String get budgetAutoOptions;

  /// No description provided for @budgetMovesTool.
  ///
  /// In fr, this message translates to:
  /// **'Derniers déplacements'**
  String get budgetMovesTool;

  /// No description provided for @budgetNoChange.
  ///
  /// In fr, this message translates to:
  /// **'Aucun changement'**
  String get budgetNoChange;

  /// No description provided for @budgetPreview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get budgetPreview;

  /// No description provided for @budgetNothingWouldChange.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne changerait'**
  String get budgetNothingWouldChange;

  /// No description provided for @budgetToAssignAfter.
  ///
  /// In fr, this message translates to:
  /// **'Reste à attribuer ensuite'**
  String get budgetToAssignAfter;

  /// No description provided for @budgetPickOption.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une option'**
  String get budgetPickOption;

  /// No description provided for @budgetNothingToApply.
  ///
  /// In fr, this message translates to:
  /// **'Rien à appliquer'**
  String get budgetNothingToApply;

  /// No description provided for @budgetChanged.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} catégorie modifiée} other{{count} catégories modifiées}}'**
  String budgetChanged(int count);

  /// No description provided for @budgetOthers.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{et {count} autre} other{et {count} autres}}'**
  String budgetOthers(int count);

  /// No description provided for @budgetApplyTo.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Appliquer à {count} catégorie} other{Appliquer à {count} catégories}}'**
  String budgetApplyTo(int count);

  /// No description provided for @budgetFrom.
  ///
  /// In fr, this message translates to:
  /// **'De :'**
  String get budgetFrom;

  /// No description provided for @budgetTo.
  ///
  /// In fr, this message translates to:
  /// **'Vers :'**
  String get budgetTo;

  /// No description provided for @budgetNoMoves.
  ///
  /// In fr, this message translates to:
  /// **'Aucun déplacement ce mois-ci.'**
  String get budgetNoMoves;

  /// No description provided for @budgetUndoTool.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get budgetUndoTool;

  /// No description provided for @budgetUndoMove.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le déplacement de {amount} vers {to}'**
  String budgetUndoMove(String amount, String to);

  /// No description provided for @budgetCopyTo.
  ///
  /// In fr, this message translates to:
  /// **'Copier ce budget vers {month}'**
  String budgetCopyTo(String month);

  /// No description provided for @budgetCopyBatch.
  ///
  /// In fr, this message translates to:
  /// **'Copie du budget vers {month}'**
  String budgetCopyBatch(String month);

  /// No description provided for @budgetMonthNote.
  ///
  /// In fr, this message translates to:
  /// **'Note de {month}'**
  String budgetMonthNote(String month);

  /// No description provided for @budgetMonthNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Prime ce mois-ci, révision de la voiture, départ dans deux semaines…'**
  String get budgetMonthNoteHint;

  /// No description provided for @budgetOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options de la catégorie'**
  String get budgetOptions;

  /// No description provided for @budgetRename.
  ///
  /// In fr, this message translates to:
  /// **'Renommer'**
  String get budgetRename;

  /// No description provided for @budgetRenameSub.
  ///
  /// In fr, this message translates to:
  /// **'Changer le nom de cette catégorie'**
  String get budgetRenameSub;

  /// No description provided for @budgetMoveGroup.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer vers un autre groupe'**
  String get budgetMoveGroup;

  /// No description provided for @budgetInGroup.
  ///
  /// In fr, this message translates to:
  /// **'Actuellement dans {group}'**
  String budgetInGroup(String group);

  /// No description provided for @budgetPickGroup.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer vers un groupe'**
  String get budgetPickGroup;

  /// No description provided for @budgetHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer la catégorie'**
  String get budgetHide;

  /// No description provided for @budgetHideSub.
  ///
  /// In fr, this message translates to:
  /// **'Conserve l’historique, la retire du budget'**
  String get budgetHideSub;

  /// No description provided for @budgetRemove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la catégorie'**
  String get budgetRemove;

  /// No description provided for @budgetRemoveSub.
  ///
  /// In fr, this message translates to:
  /// **'Son argent retourne dans « Reste à attribuer »'**
  String get budgetRemoveSub;

  /// No description provided for @budgetRenameTitle.
  ///
  /// In fr, this message translates to:
  /// **'Renommer la catégorie'**
  String get budgetRenameTitle;

  /// No description provided for @budgetRemoveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} » ?'**
  String budgetRemoveTitle(String name);

  /// No description provided for @budgetDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails'**
  String get budgetDetails;

  /// No description provided for @budgetDetail.
  ///
  /// In fr, this message translates to:
  /// **'Détail du disponible'**
  String get budgetDetail;

  /// No description provided for @budgetNoGoalHint.
  ///
  /// In fr, this message translates to:
  /// **'Un objectif indique combien attribuer chaque mois.'**
  String get budgetNoGoalHint;

  /// No description provided for @budgetHistory.
  ///
  /// In fr, this message translates to:
  /// **'6 derniers mois'**
  String get budgetHistory;

  /// No description provided for @budgetAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Attribué'**
  String get budgetAssigned;

  /// No description provided for @budgetHistoryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Attribué et dépensé par mois, de {first} à {last}. {note}'**
  String budgetHistoryLabel(String first, String last, String note);

  /// No description provided for @budgetMonthActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité du mois'**
  String get budgetMonthActivity;

  /// No description provided for @budgetNoActivity.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense dans cette catégorie ce mois-ci.'**
  String get budgetNoActivity;

  /// No description provided for @budgetPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente de validation · {account}'**
  String budgetPending(String account);

  /// No description provided for @budgetNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'À quoi sert cet argent, rappels…'**
  String get budgetNoteHint;

  /// No description provided for @budgetThreeMonths.
  ///
  /// In fr, this message translates to:
  /// **'3 mois'**
  String get budgetThreeMonths;

  /// No description provided for @budgetTwelveMonths.
  ///
  /// In fr, this message translates to:
  /// **'12 mois'**
  String get budgetTwelveMonths;

  /// No description provided for @budgetAddTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une opération'**
  String get budgetAddTransaction;

  /// No description provided for @budgetNoTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération dans cette catégorie sur cette période.'**
  String get budgetNoTransactions;

  /// No description provided for @budgetPrevious.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie précédente : {name}'**
  String budgetPrevious(String name);

  /// No description provided for @budgetNext.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie suivante : {name}'**
  String budgetNext(String name);

  /// No description provided for @budgetRepeat.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer une fois atteint'**
  String get budgetRepeat;

  /// No description provided for @budgetRepeatSub.
  ///
  /// In fr, this message translates to:
  /// **'Pour une dépense qui revient chaque année'**
  String get budgetRepeatSub;

  /// No description provided for @budgetSnooze.
  ///
  /// In fr, this message translates to:
  /// **'Mettre en pause ce mois-ci'**
  String get budgetSnooze;

  /// No description provided for @budgetSnoozeSub.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus rien demander avant {month}'**
  String budgetSnoozeSub(String month);

  /// No description provided for @budgetSnoozed.
  ///
  /// In fr, this message translates to:
  /// **'En pause : rien n’est demandé ce mois-ci.'**
  String get budgetSnoozed;

  /// No description provided for @budgetNothingOver.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie n’est dépassée ce mois-ci.'**
  String get budgetNothingOver;

  /// No description provided for @budgetFillGoal.
  ///
  /// In fr, this message translates to:
  /// **'Compléter l’objectif'**
  String get budgetFillGoal;

  /// No description provided for @budgetLikeLastMonth.
  ///
  /// In fr, this message translates to:
  /// **'Comme le mois dernier'**
  String get budgetLikeLastMonth;

  /// No description provided for @budgetAverageSpent.
  ///
  /// In fr, this message translates to:
  /// **'Dépense moyenne'**
  String get budgetAverageSpent;

  /// No description provided for @budgetTypeOperator.
  ///
  /// In fr, this message translates to:
  /// **' · tapez + − * / dans le champ pour changer d’opération'**
  String get budgetTypeOperator;

  /// No description provided for @budgetOpAddHint.
  ///
  /// In fr, this message translates to:
  /// **'Montant à ajouter'**
  String get budgetOpAddHint;

  /// No description provided for @budgetOpTake.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get budgetOpTake;

  /// No description provided for @budgetOpTakeHint.
  ///
  /// In fr, this message translates to:
  /// **'Montant à reprendre'**
  String get budgetOpTakeHint;

  /// No description provided for @budgetOpTimes.
  ///
  /// In fr, this message translates to:
  /// **'Multiplier'**
  String get budgetOpTimes;

  /// No description provided for @budgetOpTimesHint.
  ///
  /// In fr, this message translates to:
  /// **'Multiplier l’attribué par'**
  String get budgetOpTimesHint;

  /// No description provided for @budgetOpDivide.
  ///
  /// In fr, this message translates to:
  /// **'Diviser'**
  String get budgetOpDivide;

  /// No description provided for @budgetOpDivideHint.
  ///
  /// In fr, this message translates to:
  /// **'Diviser l’attribué par'**
  String get budgetOpDivideHint;

  /// No description provided for @budgetAssignedCalc.
  ///
  /// In fr, this message translates to:
  /// **'Attribué :'**
  String get budgetAssignedCalc;

  /// No description provided for @budgetAssignTo.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer à {name}'**
  String budgetAssignTo(String name);

  /// No description provided for @budgetAvailableIn.
  ///
  /// In fr, this message translates to:
  /// **'Disponible · {name}'**
  String budgetAvailableIn(String name);

  /// No description provided for @budgetEnterAmount.
  ///
  /// In fr, this message translates to:
  /// **'Saisir un montant'**
  String get budgetEnterAmount;

  /// No description provided for @budgetAssign.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer'**
  String get budgetAssign;

  /// No description provided for @budgetCurrentMonthSuffix.
  ///
  /// In fr, this message translates to:
  /// **' · mois en cours'**
  String get budgetCurrentMonthSuffix;

  /// No description provided for @budgetReadError.
  ///
  /// In fr, this message translates to:
  /// **'Le budget n’a pas pu être lu : {error}'**
  String budgetReadError(String error);

  /// No description provided for @budgetPickMonth.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un mois'**
  String get budgetPickMonth;

  /// No description provided for @budgetReviewOps.
  ///
  /// In fr, this message translates to:
  /// **'Opérations à valider'**
  String get budgetReviewOps;

  /// No description provided for @budgetNoCategories.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie pour l’instant. Créez-les dans les réglages.'**
  String get budgetNoCategories;

  /// No description provided for @budgetNoMatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie ne correspond à ce filtre.'**
  String get budgetNoMatch;

  /// No description provided for @budgetAddCategory.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une catégorie'**
  String get budgetAddCategory;

  /// No description provided for @budgetFix.
  ///
  /// In fr, this message translates to:
  /// **'Corriger'**
  String get budgetFix;

  /// Categories or transactions, in a filter
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get budgetFilterAll;

  /// No description provided for @budgetFilterUnder.
  ///
  /// In fr, this message translates to:
  /// **'À compléter'**
  String get budgetFilterUnder;

  /// No description provided for @budgetFilterOver.
  ///
  /// In fr, this message translates to:
  /// **'Dépassées'**
  String get budgetFilterOver;

  /// No description provided for @budgetFilterBalance.
  ///
  /// In fr, this message translates to:
  /// **'Avec solde'**
  String get budgetFilterBalance;

  /// No description provided for @budgetFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer les catégories'**
  String get budgetFilter;

  /// No description provided for @budgetAssignMoneyTo.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer de l’argent à {name}'**
  String budgetAssignMoneyTo(String name);

  /// No description provided for @budgetNothingToUndo.
  ///
  /// In fr, this message translates to:
  /// **'Rien à annuler'**
  String get budgetNothingToUndo;

  /// No description provided for @budgetUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler : {label}'**
  String budgetUndo(String label);

  /// No description provided for @budgetActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité'**
  String get budgetActivity;

  /// No description provided for @budgetSelectHint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez une catégorie pour voir son détail.'**
  String get budgetSelectHint;

  /// No description provided for @budgetCarryFrom.
  ///
  /// In fr, this message translates to:
  /// **'Report de {month}'**
  String budgetCarryFrom(String month);

  /// No description provided for @budgetMonthIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenus du mois'**
  String get budgetMonthIncome;

  /// No description provided for @budgetAvailableInCategories.
  ///
  /// In fr, this message translates to:
  /// **'Disponible dans les catégories'**
  String get budgetAvailableInCategories;

  /// No description provided for @budgetCloseDetail.
  ///
  /// In fr, this message translates to:
  /// **'Fermer le détail de la catégorie'**
  String get budgetCloseDetail;

  /// No description provided for @budgetAssignedThisMonth.
  ///
  /// In fr, this message translates to:
  /// **'Attribué ce mois-ci'**
  String get budgetAssignedThisMonth;

  /// No description provided for @budgetCover.
  ///
  /// In fr, this message translates to:
  /// **'Couvrir'**
  String get budgetCover;

  /// No description provided for @budgetMove.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer'**
  String get budgetMove;

  /// No description provided for @budgetMissing.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie introuvable'**
  String get budgetMissing;

  /// No description provided for @budgetSummary.
  ///
  /// In fr, this message translates to:
  /// **'Résumé de la catégorie'**
  String get budgetSummary;

  /// No description provided for @budgetCategoryOps.
  ///
  /// In fr, this message translates to:
  /// **'Opérations de la catégorie'**
  String get budgetCategoryOps;

  /// No description provided for @budgetGoalMonthlyHint.
  ///
  /// In fr, this message translates to:
  /// **'Un montant fixe tous les mois'**
  String get budgetGoalMonthlyHint;

  /// No description provided for @budgetGoalMonthlyAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant par mois'**
  String get budgetGoalMonthlyAmount;

  /// No description provided for @budgetGoalYearly.
  ///
  /// In fr, this message translates to:
  /// **'Échéance régulière'**
  String get budgetGoalYearly;

  /// No description provided for @budgetComesBack.
  ///
  /// In fr, this message translates to:
  /// **'Revient'**
  String get budgetComesBack;

  /// No description provided for @budgetEveryMonths.
  ///
  /// In fr, this message translates to:
  /// **'tous les {count} mois'**
  String budgetEveryMonths(int count);

  /// No description provided for @budgetEveryYears.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{chaque année} other{tous les {count} ans}}'**
  String budgetEveryYears(int count);

  /// No description provided for @budgetRefill.
  ///
  /// In fr, this message translates to:
  /// **'Compter ce qui reste'**
  String get budgetRefill;

  /// No description provided for @budgetRefillSub.
  ///
  /// In fr, this message translates to:
  /// **'Demander seulement ce qui manque pour revenir au montant'**
  String get budgetRefillSub;

  /// No description provided for @budgetGoalTextRefill.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à {amount} chaque mois'**
  String budgetGoalTextRefill(String amount);

  /// No description provided for @budgetGoalYearlyHint.
  ///
  /// In fr, this message translates to:
  /// **'Une facture qui revient à date fixe'**
  String get budgetGoalYearlyHint;

  /// No description provided for @budgetGoalYearlyAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant à chaque échéance'**
  String get budgetGoalYearlyAmount;

  /// No description provided for @budgetGoalTarget.
  ///
  /// In fr, this message translates to:
  /// **'Montant à une date'**
  String get budgetGoalTarget;

  /// No description provided for @budgetGoalTargetHint.
  ///
  /// In fr, this message translates to:
  /// **'Épargner pour une échéance'**
  String get budgetGoalTargetHint;

  /// No description provided for @budgetGoalTargetAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant à atteindre'**
  String get budgetGoalTargetAmount;

  /// No description provided for @budgetGoalReserve.
  ///
  /// In fr, this message translates to:
  /// **'Réserve à garder'**
  String get budgetGoalReserve;

  /// No description provided for @budgetGoalReserveHint.
  ///
  /// In fr, this message translates to:
  /// **'Remonter jusqu’à un niveau'**
  String get budgetGoalReserveHint;

  /// No description provided for @budgetAddGoal.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un objectif'**
  String get budgetAddGoal;

  /// No description provided for @budgetDeleteGoal.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l’objectif'**
  String get budgetDeleteGoal;

  /// No description provided for @budgetDeleteGoalTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cet objectif ?'**
  String get budgetDeleteGoalTitle;

  /// No description provided for @budgetDeleteGoalText.
  ///
  /// In fr, this message translates to:
  /// **'L’argent déjà attribué à {name} y reste. La catégorie ne demandera plus rien chaque mois.'**
  String budgetDeleteGoalText(String name);

  /// No description provided for @budgetGoalHint.
  ///
  /// In fr, this message translates to:
  /// **'Le budget vous indiquera quoi attribuer chaque mois.'**
  String get budgetGoalHint;

  /// No description provided for @budgetGoalBehind.
  ///
  /// In fr, this message translates to:
  /// **'Attribuez {amount} ce mois-ci pour tenir le rythme.'**
  String budgetGoalBehind(String amount);

  /// No description provided for @budgetGoalMet.
  ///
  /// In fr, this message translates to:
  /// **'Objectif tenu. Rien de plus à attribuer ce mois-ci.'**
  String get budgetGoalMet;

  /// No description provided for @budgetGoalOf.
  ///
  /// In fr, this message translates to:
  /// **'Objectif · {name}'**
  String budgetGoalOf(String name);

  /// No description provided for @budgetGoalType.
  ///
  /// In fr, this message translates to:
  /// **'Type d’objectif'**
  String get budgetGoalType;

  /// Follows “by”, or stands on a button
  ///
  /// In fr, this message translates to:
  /// **'la fin du mois'**
  String get budgetEndOfMonth;

  /// No description provided for @budgetOtherDay.
  ///
  /// In fr, this message translates to:
  /// **'Autre jour'**
  String get budgetOtherDay;

  /// No description provided for @budgetDayOfMonthLabel.
  ///
  /// In fr, this message translates to:
  /// **'Jour du mois'**
  String get budgetDayOfMonthLabel;

  /// No description provided for @budgetNextDue.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine échéance'**
  String get budgetNextDue;

  /// No description provided for @budgetReachBy.
  ///
  /// In fr, this message translates to:
  /// **'À atteindre pour'**
  String get budgetReachBy;

  /// No description provided for @budgetDueEarlier.
  ///
  /// In fr, this message translates to:
  /// **'Échéance plus tôt'**
  String get budgetDueEarlier;

  /// No description provided for @budgetDueLater.
  ///
  /// In fr, this message translates to:
  /// **'Échéance plus tard'**
  String get budgetDueLater;

  /// No description provided for @budgetGoalAmountNeeded.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant pour définir l’objectif'**
  String get budgetGoalAmountNeeded;

  /// No description provided for @budgetMoveFrom.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer depuis'**
  String get budgetMoveFrom;

  /// No description provided for @budgetMoveTo.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer vers'**
  String get budgetMoveTo;

  /// No description provided for @budgetNotAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Argent pas encore attribué'**
  String get budgetNotAssigned;

  /// No description provided for @budgetOnlyMovable.
  ///
  /// In fr, this message translates to:
  /// **'Il n’y a que {amount} à déplacer.'**
  String budgetOnlyMovable(String amount);

  /// The whole amount
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get budgetAll;

  /// No description provided for @budgetMoveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer de l’argent'**
  String get budgetMoveTitle;

  /// No description provided for @budgetMoveFromField.
  ///
  /// In fr, this message translates to:
  /// **'De'**
  String get budgetMoveFromField;

  /// No description provided for @budgetMoveToField.
  ///
  /// In fr, this message translates to:
  /// **'Vers'**
  String get budgetMoveToField;

  /// No description provided for @budgetSwap.
  ///
  /// In fr, this message translates to:
  /// **'Inverser le sens'**
  String get budgetSwap;

  /// No description provided for @budgetMoveAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant à déplacer'**
  String get budgetMoveAmount;

  /// No description provided for @budgetPickDestination.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la destination'**
  String get budgetPickDestination;

  /// No description provided for @budgetMoveAction.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer {amount}'**
  String budgetMoveAction(String amount);

  /// No description provided for @budgetChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir…'**
  String get budgetChoose;

  /// No description provided for @budgetCoverTitle.
  ///
  /// In fr, this message translates to:
  /// **'Couvrir un dépassement'**
  String get budgetCoverTitle;

  /// No description provided for @budgetOverspentBy.
  ///
  /// In fr, this message translates to:
  /// **'{name} : dépassement de {amount}'**
  String budgetOverspentBy(String name, String amount);

  /// No description provided for @budgetNothingLeft.
  ///
  /// In fr, this message translates to:
  /// **'Il ne reste d’argent nulle part ce mois-ci.'**
  String get budgetNothingLeft;

  /// No description provided for @budgetTakeFrom.
  ///
  /// In fr, this message translates to:
  /// **'Prenez ce montant là où il reste de l’argent.'**
  String get budgetTakeFrom;

  /// No description provided for @budgetCoversAll.
  ///
  /// In fr, this message translates to:
  /// **'Couvre tout, il restera {rest}'**
  String budgetCoversAll(String rest);

  /// No description provided for @budgetCoversPart.
  ///
  /// In fr, this message translates to:
  /// **'Couvre {amount} seulement'**
  String budgetCoversPart(String amount);

  /// No description provided for @budgetAlreadyTaken.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Déjà retirée du reste à attribuer} other{Déjà retirées du reste à attribuer}}'**
  String budgetAlreadyTaken(int count);

  /// No description provided for @budgetStatusOver.
  ///
  /// In fr, this message translates to:
  /// **'Dépassée'**
  String get budgetStatusOver;

  /// No description provided for @budgetStatusOnTrack.
  ///
  /// In fr, this message translates to:
  /// **'En bonne voie'**
  String get budgetStatusOnTrack;

  /// No description provided for @budgetStatusEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Vide'**
  String get budgetStatusEmpty;

  /// No description provided for @budgetStatusFunded.
  ///
  /// In fr, this message translates to:
  /// **'Financée'**
  String get budgetStatusFunded;

  /// No description provided for @budgetStatusPaused.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get budgetStatusPaused;

  /// No description provided for @budgetStatusCard.
  ///
  /// In fr, this message translates to:
  /// **'Paiement'**
  String get budgetStatusCard;

  /// No description provided for @budgetNoGoal.
  ///
  /// In fr, this message translates to:
  /// **'Sans objectif'**
  String get budgetNoGoal;

  /// No description provided for @budgetGoalTextMonthly.
  ///
  /// In fr, this message translates to:
  /// **'{amount} chaque mois'**
  String budgetGoalTextMonthly(String amount);

  /// No description provided for @budgetGoalTextEvery.
  ///
  /// In fr, this message translates to:
  /// **'{amount} {every}'**
  String budgetGoalTextEvery(String amount, String every);

  /// No description provided for @budgetGoalTextEveryDue.
  ///
  /// In fr, this message translates to:
  /// **'{amount} {every} · prochaine échéance {due}'**
  String budgetGoalTextEveryDue(String amount, String every, String due);

  /// No description provided for @budgetGoalTextTarget.
  ///
  /// In fr, this message translates to:
  /// **'{amount} pour {due}'**
  String budgetGoalTextTarget(String amount, String due);

  /// No description provided for @budgetGoalTextReserve.
  ///
  /// In fr, this message translates to:
  /// **'Garder {amount} de réserve'**
  String budgetGoalTextReserve(String amount);

  /// No description provided for @budgetHintUnder.
  ///
  /// In fr, this message translates to:
  /// **'Encore {amount}'**
  String budgetHintUnder(String amount);

  /// No description provided for @budgetHintUnderDue.
  ///
  /// In fr, this message translates to:
  /// **'Encore {amount} d’ici {due}'**
  String budgetHintUnderDue(String amount, String due);

  /// No description provided for @budgetHintOnTrack.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % de {goal}'**
  String budgetHintOnTrack(int percent, String goal);

  /// No description provided for @budgetHintOnTrackDue.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % de {goal} · {due}'**
  String budgetHintOnTrackDue(int percent, String goal, String due);

  /// No description provided for @budgetHintCard.
  ///
  /// In fr, this message translates to:
  /// **'Réservé au prochain prélèvement de la carte'**
  String get budgetHintCard;

  /// No description provided for @budgetHintSpent.
  ///
  /// In fr, this message translates to:
  /// **'Tout dépensé'**
  String get budgetHintSpent;

  /// No description provided for @budgetHintEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Rien d’attribué'**
  String get budgetHintEmpty;

  /// No description provided for @budgetHintPaused.
  ///
  /// In fr, this message translates to:
  /// **'En pause ce mois-ci'**
  String get budgetHintPaused;

  /// No description provided for @budgetHintSpentOf.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé {spent} sur {total}'**
  String budgetHintSpentOf(String spent, String total);

  /// No description provided for @budgetOverassigned.
  ///
  /// In fr, this message translates to:
  /// **'Trop attribué'**
  String get budgetOverassigned;

  /// No description provided for @budgetAllAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Tout est attribué'**
  String get budgetAllAssigned;

  /// No description provided for @budgetTakeBackFrom.
  ///
  /// In fr, this message translates to:
  /// **'Reprenez {amount} dans une catégorie'**
  String budgetTakeBackFrom(String amount);

  /// Above an amount, when more money went out than there was
  ///
  /// In fr, this message translates to:
  /// **'Il manque'**
  String get budgetShort;

  /// No description provided for @budgetShortToReview.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{1 opération à valider n’a} other{{count} opérations à valider n’ont}} pas encore de catégorie'**
  String budgetShortToReview(int count);

  /// No description provided for @budgetShortOverspent.
  ///
  /// In fr, this message translates to:
  /// **'Plus d’argent est sorti qu’il n’en est entré'**
  String get budgetShortOverspent;

  /// No description provided for @budgetShortCheck.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get budgetShortCheck;

  /// No description provided for @budgetNothingToShare.
  ///
  /// In fr, this message translates to:
  /// **'Plus rien à répartir ce mois-ci'**
  String get budgetNothingToShare;

  /// No description provided for @budgetGoalsFunded.
  ///
  /// In fr, this message translates to:
  /// **'Tous les objectifs du mois sont financés'**
  String get budgetGoalsFunded;

  /// No description provided for @budgetTakenLater.
  ///
  /// In fr, this message translates to:
  /// **'{amount} déjà attribués aux mois suivants'**
  String budgetTakenLater(String amount);

  /// No description provided for @budgetGoalsPaused.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} objectif en pause, rien d’autre à compléter} other{{count} objectifs en pause, rien d’autre à compléter}}'**
  String budgetGoalsPaused(int count);

  /// No description provided for @budgetUnderfunded.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} catégorie} other{{count} catégories}} à compléter : {amount}'**
  String budgetUnderfunded(int count, String amount);

  /// No description provided for @budgetUncategorizedShort.
  ///
  /// In fr, this message translates to:
  /// **'{count} sans catégorie'**
  String budgetUncategorizedShort(int count);

  /// No description provided for @budgetFillMonth.
  ///
  /// In fr, this message translates to:
  /// **'Compléter ce mois'**
  String get budgetFillMonth;

  /// No description provided for @budgetReachGoal.
  ///
  /// In fr, this message translates to:
  /// **'Atteindre l’objectif'**
  String get budgetReachGoal;

  /// No description provided for @budgetAutoGoals.
  ///
  /// In fr, this message translates to:
  /// **'Compléter les objectifs'**
  String get budgetAutoGoals;

  /// No description provided for @budgetAutoGoalsText.
  ///
  /// In fr, this message translates to:
  /// **'Donner à chaque objectif ce qui lui manque'**
  String get budgetAutoGoalsText;

  /// No description provided for @budgetAutoLastMonthText.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre les montants attribués en {month}'**
  String budgetAutoLastMonthText(String month);

  /// No description provided for @budgetAutoSpent.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé le mois dernier'**
  String get budgetAutoSpent;

  /// No description provided for @budgetAutoSpentText.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer ce qui a été dépensé en {month}'**
  String budgetAutoSpentText(String month);

  /// No description provided for @budgetAutoAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne attribuée'**
  String get budgetAutoAverage;

  /// No description provided for @budgetAutoAverageText.
  ///
  /// In fr, this message translates to:
  /// **'Votre moyenne sur les {count} derniers mois'**
  String budgetAutoAverageText(int count);

  /// No description provided for @budgetAutoAverageSpentText.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous dépensez vraiment, sur {count} mois'**
  String budgetAutoAverageSpentText(int count);

  /// No description provided for @budgetAutoReset.
  ///
  /// In fr, this message translates to:
  /// **'Remettre les montants à zéro'**
  String get budgetAutoReset;

  /// No description provided for @budgetAutoResetText.
  ///
  /// In fr, this message translates to:
  /// **'Tous les montants attribués repassent à zéro'**
  String get budgetAutoResetText;

  /// No description provided for @budgetAutoEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Vider le disponible'**
  String get budgetAutoEmpty;

  /// No description provided for @budgetAutoEmptyText.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l’argent non dépensé vers le reste à attribuer'**
  String get budgetAutoEmptyText;

  /// No description provided for @budgetAutoBatch.
  ///
  /// In fr, this message translates to:
  /// **'Attribution automatique : {option}'**
  String budgetAutoBatch(String option);

  /// No description provided for @budgetRemoveAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Les {amount} disponibles retournent dans « Reste à attribuer ».'**
  String budgetRemoveAvailable(String amount);

  /// No description provided for @budgetRemoveOverspent.
  ///
  /// In fr, this message translates to:
  /// **'Le dépassement de {amount} sera retiré de « Reste à attribuer ».'**
  String budgetRemoveOverspent(String amount);

  /// No description provided for @budgetRemoveTransactions.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Son opération de ce mois devra changer de catégorie.} other{Ses {count} opérations de ce mois devront changer de catégorie.}}'**
  String budgetRemoveTransactions(int count);

  /// No description provided for @budgetRemoveGoal.
  ///
  /// In fr, this message translates to:
  /// **'L’objectif et la note sont supprimés.'**
  String get budgetRemoveGoal;

  /// No description provided for @budgetHistoryAverage.
  ///
  /// In fr, this message translates to:
  /// **'En moyenne, {spent} dépensés et {assigned} attribués par mois.'**
  String budgetHistoryAverage(String spent, String assigned);

  /// No description provided for @budgetHistoryNoSpending.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense en six mois — {assigned} mis de côté par mois en moyenne.'**
  String budgetHistoryNoSpending(String assigned);

  /// No description provided for @budgetAssignAmount.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer {amount}'**
  String budgetAssignAmount(String amount);

  /// No description provided for @budgetTakeAmount.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre {amount}'**
  String budgetTakeAmount(String amount);

  /// No description provided for @budgetToChoose.
  ///
  /// In fr, this message translates to:
  /// **'à choisir'**
  String get budgetToChoose;

  /// Under commonLeftToAssign when no category of the month has a goal
  ///
  /// In fr, this message translates to:
  /// **'À répartir entre vos catégories'**
  String get budgetToShareOut;

  /// No description provided for @budgetsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budgets'**
  String get budgetsTitle;

  /// No description provided for @budgetsOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert sur cet appareil'**
  String get budgetsOpen;

  /// No description provided for @budgetsCreateText.
  ///
  /// In fr, this message translates to:
  /// **'Partir de zéro ou importer un fichier'**
  String get budgetsCreateText;

  /// No description provided for @budgetsJoinText.
  ///
  /// In fr, this message translates to:
  /// **'Recevoir son budget ici, à côté des autres'**
  String get budgetsJoinText;

  /// No description provided for @budgetsChange.
  ///
  /// In fr, this message translates to:
  /// **'Changer de budget'**
  String get budgetsChange;

  /// No description provided for @budgetsCard.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir, créer, renommer ou supprimer'**
  String get budgetsCard;

  /// No description provided for @budgetsManage.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les budgets'**
  String get budgetsManage;

  /// No description provided for @budgetsManageOne.
  ///
  /// In fr, this message translates to:
  /// **'Gérer {name}'**
  String budgetsManageOne(String name);

  /// No description provided for @budgetsRenameFailed.
  ///
  /// In fr, this message translates to:
  /// **'Ce budget ne s’ouvre pas : son nom n’a pas changé.'**
  String get budgetsRenameFailed;

  /// No description provided for @budgetsBroken.
  ///
  /// In fr, this message translates to:
  /// **'« {name} » ne s’ouvre pas'**
  String budgetsBroken(String name);

  /// No description provided for @budgetsBrokenText.
  ///
  /// In fr, this message translates to:
  /// **'Son fichier est absent ou illisible sur cet appareil. S’il a des copies automatiques, elles sont toujours là : créez un budget, puis restaurez-en une depuis les réglages.'**
  String get budgetsBrokenText;

  /// No description provided for @budgetsDeviceBroken.
  ///
  /// In fr, this message translates to:
  /// **'Les réglages de cet appareil sont illisibles'**
  String get budgetsDeviceBroken;

  /// No description provided for @budgetsDeviceBrokenText.
  ///
  /// In fr, this message translates to:
  /// **'Vos budgets ne sont pas touchés. Relancez d’abord l’application. Si rien ne change, repartez de réglages neufs : vos budgets seront retrouvés, mais le thème, le code de verrouillage et le chiffrement des sauvegardes seront à choisir de nouveau.'**
  String get budgetsDeviceBrokenText;

  /// No description provided for @budgetsDeviceReset.
  ///
  /// In fr, this message translates to:
  /// **'Repartir de réglages neufs'**
  String get budgetsDeviceReset;

  /// No description provided for @budgetsOpenedToday.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert aujourd’hui'**
  String get budgetsOpenedToday;

  /// No description provided for @budgetsOpenedYesterday.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert hier'**
  String get budgetsOpenedYesterday;

  /// No description provided for @budgetsOpenedOn.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert le {date}'**
  String budgetsOpenedOn(String date);

  /// No description provided for @flowSummary.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif'**
  String get flowSummary;

  /// Heads what the following step does
  ///
  /// In fr, this message translates to:
  /// **'Ensuite'**
  String get flowNext;

  /// No description provided for @flowSelect.
  ///
  /// In fr, this message translates to:
  /// **'{label} : {value}. Changer'**
  String flowSelect(String label, String value);

  /// No description provided for @importSteps.
  ///
  /// In fr, this message translates to:
  /// **'Étapes'**
  String get importSteps;

  /// No description provided for @importSeePreview.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’aperçu'**
  String get importSeePreview;

  /// No description provided for @importBusyShort.
  ///
  /// In fr, this message translates to:
  /// **'Import…'**
  String get importBusyShort;

  /// No description provided for @importBusy.
  ///
  /// In fr, this message translates to:
  /// **'Import en cours…'**
  String get importBusy;

  /// No description provided for @importStepLine.
  ///
  /// In fr, this message translates to:
  /// **'Étape {step} sur {steps} · {name}'**
  String importStepLine(int step, int steps, String name);

  /// No description provided for @importDropTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déposez un fichier bancaire ici'**
  String get importDropTitle;

  /// No description provided for @importPickTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un fichier bancaire'**
  String get importPickTitle;

  /// No description provided for @importDropText.
  ///
  /// In fr, this message translates to:
  /// **'CSV, OFX, QFX ou QIF, exporté depuis le site de votre banque.'**
  String get importDropText;

  /// No description provided for @importStatementFiles.
  ///
  /// In fr, this message translates to:
  /// **'Relevés bancaires'**
  String get importStatementFiles;

  /// No description provided for @importBrowse.
  ///
  /// In fr, this message translates to:
  /// **'Parcourir'**
  String get importBrowse;

  /// No description provided for @importBrowseDesktop.
  ///
  /// In fr, this message translates to:
  /// **'Parcourir…'**
  String get importBrowseDesktop;

  /// No description provided for @importRemoveFile.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le fichier'**
  String get importRemoveFile;

  /// No description provided for @importUnreadableFile.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier ne peut pas être lu.'**
  String get importUnreadableFile;

  /// No description provided for @importNotStatement.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas un relevé bancaire : déposez un fichier CSV, OFX, QFX ou QIF.'**
  String get importNotStatement;

  /// No description provided for @importNoLines.
  ///
  /// In fr, this message translates to:
  /// **'Aucune ligne trouvée dans ce fichier. Vérifiez le type de fichier choisi.'**
  String get importNoLines;

  /// No description provided for @importFileType.
  ///
  /// In fr, this message translates to:
  /// **'Type de fichier'**
  String get importFileType;

  /// No description provided for @importStructuredHelp.
  ///
  /// In fr, this message translates to:
  /// **'Fichiers structurés : rien à associer.'**
  String get importStructuredHelp;

  /// No description provided for @importQifHelp.
  ///
  /// In fr, this message translates to:
  /// **'Les dates peuvent demander un format.'**
  String get importQifHelp;

  /// No description provided for @importCsvHelp.
  ///
  /// In fr, this message translates to:
  /// **'Vous associez les colonnes une fois, puis vous enregistrez le modèle.'**
  String get importCsvHelp;

  /// No description provided for @importImportInto.
  ///
  /// In fr, this message translates to:
  /// **'Importer dans'**
  String get importImportInto;

  /// No description provided for @importSynced.
  ///
  /// In fr, this message translates to:
  /// **'{bank} · déjà synchronisé'**
  String importSynced(String bank);

  /// No description provided for @importManual.
  ///
  /// In fr, this message translates to:
  /// **'Saisie manuelle'**
  String get importManual;

  /// No description provided for @importNoAccount.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte où importer'**
  String get importNoAccount;

  /// No description provided for @importNoAccountText.
  ///
  /// In fr, this message translates to:
  /// **'Un fichier bancaire s’importe dans un compte du budget. Ajoutez-en un, puis revenez ici.'**
  String get importNoAccountText;

  /// No description provided for @importDetected.
  ///
  /// In fr, this message translates to:
  /// **'Détecté dans le fichier'**
  String get importDetected;

  /// No description provided for @importReadingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Lecture du fichier'**
  String get importReadingTitle;

  /// No description provided for @importSeparatorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Séparateur des colonnes'**
  String get importSeparatorTitle;

  /// No description provided for @importSeparator.
  ///
  /// In fr, this message translates to:
  /// **'Séparateur : {name}'**
  String importSeparator(String name);

  /// No description provided for @importEncodingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Encodage du fichier'**
  String get importEncodingTitle;

  /// No description provided for @importEncoding.
  ///
  /// In fr, this message translates to:
  /// **'Encodage : {name}'**
  String importEncoding(String name);

  /// No description provided for @importHeaderRow.
  ///
  /// In fr, this message translates to:
  /// **'La première ligne contient les titres'**
  String get importHeaderRow;

  /// No description provided for @importAmounts.
  ///
  /// In fr, this message translates to:
  /// **'Montants'**
  String get importAmounts;

  /// No description provided for @importSplitPhone.
  ///
  /// In fr, this message translates to:
  /// **'Deux colonnes'**
  String get importSplitPhone;

  /// No description provided for @importSplitWide.
  ///
  /// In fr, this message translates to:
  /// **'Débit et crédit séparés'**
  String get importSplitWide;

  /// No description provided for @importSingle.
  ///
  /// In fr, this message translates to:
  /// **'Une colonne'**
  String get importSingle;

  /// No description provided for @importFileColumns.
  ///
  /// In fr, this message translates to:
  /// **'Colonnes du fichier'**
  String get importFileColumns;

  /// No description provided for @importColumnContent.
  ///
  /// In fr, this message translates to:
  /// **'Contenu de la colonne'**
  String get importColumnContent;

  /// No description provided for @importColumn.
  ///
  /// In fr, this message translates to:
  /// **'Colonne {name}'**
  String importColumn(String name);

  /// No description provided for @importEmptyCell.
  ///
  /// In fr, this message translates to:
  /// **'(vide)'**
  String get importEmptyCell;

  /// No description provided for @importNeedDate.
  ///
  /// In fr, this message translates to:
  /// **'la date'**
  String get importNeedDate;

  /// No description provided for @importNeedLabel.
  ///
  /// In fr, this message translates to:
  /// **'le libellé'**
  String get importNeedLabel;

  /// No description provided for @importNeedSplit.
  ///
  /// In fr, this message translates to:
  /// **'le débit et le crédit'**
  String get importNeedSplit;

  /// No description provided for @importNeedAmount.
  ///
  /// In fr, this message translates to:
  /// **'le montant'**
  String get importNeedAmount;

  /// No description provided for @importMissing.
  ///
  /// In fr, this message translates to:
  /// **'Il manque {columns}. Associez ces colonnes pour continuer.'**
  String importMissing(String columns);

  /// No description provided for @importDateFormat.
  ///
  /// In fr, this message translates to:
  /// **'Format des dates'**
  String get importDateFormat;

  /// No description provided for @importDateFormatOf.
  ///
  /// In fr, this message translates to:
  /// **'Format des dates du fichier'**
  String get importDateFormatOf;

  /// No description provided for @importDateExample.
  ///
  /// In fr, this message translates to:
  /// **'Exemple lu : {written} → {read}'**
  String importDateExample(String written, String read);

  /// No description provided for @importDatesUnread.
  ///
  /// In fr, this message translates to:
  /// **'Certaines dates ne se lisent pas avec ce format.'**
  String get importDatesUnread;

  /// No description provided for @importDecimal.
  ///
  /// In fr, this message translates to:
  /// **'Séparateur décimal'**
  String get importDecimal;

  /// No description provided for @importDecimalComma.
  ///
  /// In fr, this message translates to:
  /// **'Virgule (23,60)'**
  String get importDecimalComma;

  /// No description provided for @importDecimalPoint.
  ///
  /// In fr, this message translates to:
  /// **'Point (23.60)'**
  String get importDecimalPoint;

  /// No description provided for @importInvert.
  ///
  /// In fr, this message translates to:
  /// **'Inverser le signe des montants'**
  String get importInvert;

  /// No description provided for @importInvertHint.
  ///
  /// In fr, this message translates to:
  /// **'Si la banque note les dépenses en positif.'**
  String get importInvertHint;

  /// No description provided for @importSavePreset.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer comme modèle pour {name}'**
  String importSavePreset(String name);

  /// No description provided for @importSample.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Aperçu de la première ligne} other{Aperçu des {count} premières lignes}}'**
  String importSample(int count);

  /// No description provided for @importLive.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu en direct'**
  String get importLive;

  /// No description provided for @importLiveText.
  ///
  /// In fr, this message translates to:
  /// **'{lines, plural, one{{lines} ligne} other{{lines} lignes}} · mis à jour à chaque réglage'**
  String importLiveText(int lines);

  /// No description provided for @importNumber.
  ///
  /// In fr, this message translates to:
  /// **'N°'**
  String get importNumber;

  /// No description provided for @importMisread.
  ///
  /// In fr, this message translates to:
  /// **'Des lignes sont illisibles avec ces réglages. Revenez à l’étape précédente pour corriger le format des dates ou le séparateur décimal.'**
  String get importMisread;

  /// No description provided for @importImportFailed.
  ///
  /// In fr, this message translates to:
  /// **'L’import n’a pas pu être enregistré. Rien n’a été modifié.'**
  String get importImportFailed;

  /// No description provided for @importDateUnread.
  ///
  /// In fr, this message translates to:
  /// **'Date illisible'**
  String get importDateUnread;

  /// No description provided for @importAmountUnread.
  ///
  /// In fr, this message translates to:
  /// **'Montant illisible'**
  String get importAmountUnread;

  /// No description provided for @importAfterImport.
  ///
  /// In fr, this message translates to:
  /// **'Après l’import'**
  String get importAfterImport;

  /// No description provided for @importToReview.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer dans « À valider »'**
  String get importToReview;

  /// No description provided for @importToReviewText.
  ///
  /// In fr, this message translates to:
  /// **'Vous vérifiez chaque opération avant qu’elle compte dans le budget.'**
  String get importToReviewText;

  /// No description provided for @importDirect.
  ///
  /// In fr, this message translates to:
  /// **'Valider directement'**
  String get importDirect;

  /// No description provided for @importDirectText.
  ///
  /// In fr, this message translates to:
  /// **'Les opérations entrent tout de suite dans le budget, avec les catégories de vos règles.'**
  String get importDirectText;

  /// No description provided for @importSummaryLines.
  ///
  /// In fr, this message translates to:
  /// **'Lignes'**
  String get importSummaryLines;

  /// No description provided for @importSummaryDirect.
  ///
  /// In fr, this message translates to:
  /// **'Validation directe'**
  String get importSummaryDirect;

  /// No description provided for @importNextCsv.
  ///
  /// In fr, this message translates to:
  /// **'Vous associez les colonnes du fichier aux champs d’une opération.'**
  String get importNextCsv;

  /// No description provided for @importNextQif.
  ///
  /// In fr, this message translates to:
  /// **'Vous vérifiez le format des dates, puis l’aperçu.'**
  String get importNextQif;

  /// No description provided for @importNextStructured.
  ///
  /// In fr, this message translates to:
  /// **'Ce format est structuré : vous passez directement à l’aperçu.'**
  String get importNextStructured;

  /// No description provided for @importNextMap.
  ///
  /// In fr, this message translates to:
  /// **'Vous vérifiez les lignes lues, les doublons et les lignes illisibles avant d’importer.'**
  String get importNextMap;

  /// No description provided for @importNextPreview.
  ///
  /// In fr, this message translates to:
  /// **'Les doublons sont ignorés. Les opérations déjà saisies à la main sont fusionnées plutôt que dupliquées.'**
  String get importNextPreview;

  /// No description provided for @importSeeBudget.
  ///
  /// In fr, this message translates to:
  /// **'Voir le budget'**
  String get importSeeBudget;

  /// No description provided for @importSeeAccount.
  ///
  /// In fr, this message translates to:
  /// **'Voir le compte'**
  String get importSeeAccount;

  /// No description provided for @importSeeAccountWide.
  ///
  /// In fr, this message translates to:
  /// **'Voir les opérations du compte'**
  String get importSeeAccountWide;

  /// No description provided for @importAnother.
  ///
  /// In fr, this message translates to:
  /// **'Autre fichier'**
  String get importAnother;

  /// No description provided for @importAction.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à importer} one{Importer {count} opération} other{Importer {count} opérations}}'**
  String importAction(int count);

  /// No description provided for @importDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération ajoutée} one{{count} opération ajoutée} other{{count} opérations ajoutées}}'**
  String importDoneTitle(int count);

  /// No description provided for @importStepFile.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le fichier'**
  String get importStepFile;

  /// No description provided for @importStepColumns.
  ///
  /// In fr, this message translates to:
  /// **'Colonnes'**
  String get importStepColumns;

  /// No description provided for @importStepColumnsLong.
  ///
  /// In fr, this message translates to:
  /// **'Associer les colonnes'**
  String get importStepColumnsLong;

  /// No description provided for @importStepDates.
  ///
  /// In fr, this message translates to:
  /// **'Régler le format des dates'**
  String get importStepDates;

  /// No description provided for @importStepPreview.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier avant d’importer'**
  String get importStepPreview;

  /// No description provided for @importSemicolon.
  ///
  /// In fr, this message translates to:
  /// **'point-virgule'**
  String get importSemicolon;

  /// No description provided for @importComma.
  ///
  /// In fr, this message translates to:
  /// **'virgule'**
  String get importComma;

  /// No description provided for @importTab.
  ///
  /// In fr, this message translates to:
  /// **'tabulation'**
  String get importTab;

  /// No description provided for @importFieldLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé / tiers'**
  String get importFieldLabel;

  /// No description provided for @importFieldDebit.
  ///
  /// In fr, this message translates to:
  /// **'Débit (sortie)'**
  String get importFieldDebit;

  /// No description provided for @importFieldCredit.
  ///
  /// In fr, this message translates to:
  /// **'Crédit (entrée)'**
  String get importFieldCredit;

  /// No description provided for @importFieldIgnore.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer'**
  String get importFieldIgnore;

  /// No description provided for @importDayFirst.
  ///
  /// In fr, this message translates to:
  /// **'JJ/MM/AAAA'**
  String get importDayFirst;

  /// No description provided for @importMonthFirst.
  ///
  /// In fr, this message translates to:
  /// **'MM/JJ/AAAA'**
  String get importMonthFirst;

  /// No description provided for @importYearFirst.
  ///
  /// In fr, this message translates to:
  /// **'AAAA-MM-JJ'**
  String get importYearFirst;

  /// No description provided for @importLineCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} ligne} other{{count} lignes}}'**
  String importLineCount(int count);

  /// No description provided for @importStatusFresh.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle'**
  String get importStatusFresh;

  /// No description provided for @importStatusMatch.
  ///
  /// In fr, this message translates to:
  /// **'Correspond à une saisie'**
  String get importStatusMatch;

  /// No description provided for @importStatusUnreadable.
  ///
  /// In fr, this message translates to:
  /// **'Illisible'**
  String get importStatusUnreadable;

  /// Follows the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{nouvelle} other{nouvelles}}'**
  String importCountFresh(int count);

  /// Follows the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{correspond à une saisie} other{correspondent à une saisie}}'**
  String importCountMatch(int count);

  /// Follows the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{doublon ignoré} other{doublons ignorés}}'**
  String importCountDuplicate(int count);

  /// Follows the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{ligne illisible} other{lignes illisibles}}'**
  String importCountUnreadable(int count);

  /// No description provided for @importDateRange.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {to}'**
  String importDateRange(String from, String to);

  /// No description provided for @importLinesRead.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} ligne lue} other{{count} lignes lues}} dans le fichier.'**
  String importLinesRead(int count);

  /// No description provided for @importLinesReadSome.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} ligne lue} other{{count} lignes lues}} dans le fichier, les {shown} premières affichées.'**
  String importLinesReadSome(int count, int shown);

  /// No description provided for @importDoneWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Dans {account}, en attente dans « À valider ».'**
  String importDoneWaiting(String account);

  /// No description provided for @importDoneApproved.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Dans {account}, déjà validée.} other{Dans {account}, déjà validées.}}'**
  String importDoneApproved(int count, String account);

  /// No description provided for @importDoneMerged.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} fusionnée} other{{count} fusionnées}} avec votre saisie.'**
  String importDoneMerged(int count);

  /// No description provided for @importDoneSkipped.
  ///
  /// In fr, this message translates to:
  /// **'{duplicates, plural, one{{duplicates} doublon ignoré} other{{duplicates} doublons ignorés}}, {unreadable, plural, one{{unreadable} ligne illisible} other{{unreadable} lignes illisibles}}.'**
  String importDoneSkipped(int duplicates, int unreadable);

  /// No description provided for @importDonePreset.
  ///
  /// In fr, this message translates to:
  /// **'Modèle de colonnes enregistré.'**
  String get importDonePreset;

  /// Names, in the history, an action that undid another
  ///
  /// In fr, this message translates to:
  /// **'Annulation : {label}'**
  String journalUndone(String label);

  /// Stands for the payee when there is none
  ///
  /// In fr, this message translates to:
  /// **'l’opération'**
  String get journalTheTransaction;

  /// Stands for the payee when there is none
  ///
  /// In fr, this message translates to:
  /// **'l’opération planifiée'**
  String get journalTheScheduled;

  /// An action of the history, also shown after “Undo: ”, like all of these
  ///
  /// In fr, this message translates to:
  /// **'Attribution à {name}'**
  String journalAssign(String name);

  /// No description provided for @journalNote.
  ///
  /// In fr, this message translates to:
  /// **'Note de {name}'**
  String journalNote(String name);

  /// No description provided for @journalMove.
  ///
  /// In fr, this message translates to:
  /// **'Déplacement vers {name}'**
  String journalMove(String name);

  /// Completes journalMove
  ///
  /// In fr, this message translates to:
  /// **'le reste à attribuer'**
  String get journalToAssign;

  /// No description provided for @journalCreate.
  ///
  /// In fr, this message translates to:
  /// **'Création de {name}'**
  String journalCreate(String name);

  /// No description provided for @journalNewAccount.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte {name}'**
  String journalNewAccount(String name);

  /// No description provided for @journalDelete.
  ///
  /// In fr, this message translates to:
  /// **'Suppression de {name}'**
  String journalDelete(String name);

  /// No description provided for @journalDeleteMany.
  ///
  /// In fr, this message translates to:
  /// **'Suppression de {count} opérations'**
  String journalDeleteMany(int count);

  /// No description provided for @journalRename.
  ///
  /// In fr, this message translates to:
  /// **'Renommage de {name}'**
  String journalRename(String name);

  /// No description provided for @journalLoanTerms.
  ///
  /// In fr, this message translates to:
  /// **'Intérêts et frais de {name}'**
  String journalLoanTerms(String name);

  /// No description provided for @journalLoanCharges.
  ///
  /// In fr, this message translates to:
  /// **'Intérêts et frais de prêt'**
  String get journalLoanCharges;

  /// No description provided for @journalDeleteGoal.
  ///
  /// In fr, this message translates to:
  /// **'Suppression de l’objectif de {name}'**
  String journalDeleteGoal(String name);

  /// No description provided for @journalGoal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif de {name}'**
  String journalGoal(String name);

  /// No description provided for @journalCreateBudget.
  ///
  /// In fr, this message translates to:
  /// **'Création du budget'**
  String get journalCreateBudget;

  /// No description provided for @journalTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Opération {payee}'**
  String journalTransaction(String payee);

  /// No description provided for @journalEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modification de {name}'**
  String journalEdit(String name);

  /// No description provided for @journalScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Opération planifiée {payee}'**
  String journalScheduled(String payee);

  /// No description provided for @journalEditScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Modification de {name} (planifiée)'**
  String journalEditScheduled(String name);

  /// No description provided for @journalEnter.
  ///
  /// In fr, this message translates to:
  /// **'Saisie de {name}'**
  String journalEnter(String name);

  /// No description provided for @journalEnterMany.
  ///
  /// In fr, this message translates to:
  /// **'Saisie de {count} opérations planifiées'**
  String journalEnterMany(int count);

  /// No description provided for @journalSkip.
  ///
  /// In fr, this message translates to:
  /// **'Échéance passée de {name}'**
  String journalSkip(String name);

  /// No description provided for @journalSkipMany.
  ///
  /// In fr, this message translates to:
  /// **'{count} échéances passées'**
  String journalSkipMany(int count);

  /// Marked as cleared, or no longer
  ///
  /// In fr, this message translates to:
  /// **'Pointage de {name}'**
  String journalClear(String name);

  /// No description provided for @journalClearMany.
  ///
  /// In fr, this message translates to:
  /// **'Pointage de {count} opérations'**
  String journalClearMany(int count);

  /// No description provided for @journalUnflag.
  ///
  /// In fr, this message translates to:
  /// **'Marqueur retiré de {name}'**
  String journalUnflag(String name);

  /// No description provided for @journalUnflagMany.
  ///
  /// In fr, this message translates to:
  /// **'Marqueur retiré de {count} opérations'**
  String journalUnflagMany(int count);

  /// No description provided for @journalFlag.
  ///
  /// In fr, this message translates to:
  /// **'Marqueur sur {name}'**
  String journalFlag(String name);

  /// No description provided for @journalFlagMany.
  ///
  /// In fr, this message translates to:
  /// **'Marqueur sur {count} opérations'**
  String journalFlagMany(int count);

  /// No description provided for @journalCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de {name}'**
  String journalCategory(String name);

  /// No description provided for @journalCategoryMany.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de {count} opérations'**
  String journalCategoryMany(int count);

  /// No description provided for @journalDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Duplication de {name}'**
  String journalDuplicate(String name);

  /// No description provided for @journalReconcile.
  ///
  /// In fr, this message translates to:
  /// **'Vérification du solde de {name}'**
  String journalReconcile(String name);

  /// No description provided for @journalUndoneReconcile.
  ///
  /// In fr, this message translates to:
  /// **'Annulation : vérification du solde'**
  String get journalUndoneReconcile;

  /// No description provided for @journalPin.
  ///
  /// In fr, this message translates to:
  /// **'Épinglage de {name}'**
  String journalPin(String name);

  /// No description provided for @journalUnpin.
  ///
  /// In fr, this message translates to:
  /// **'Fin de l’épinglage de {name}'**
  String journalUnpin(String name);

  /// No description provided for @journalClose.
  ///
  /// In fr, this message translates to:
  /// **'Clôture de {name}'**
  String journalClose(String name);

  /// No description provided for @journalReopen.
  ///
  /// In fr, this message translates to:
  /// **'Réouverture de {name}'**
  String journalReopen(String name);

  /// No description provided for @journalApprove.
  ///
  /// In fr, this message translates to:
  /// **'Validation de {name}'**
  String journalApprove(String name);

  /// No description provided for @journalApproveMany.
  ///
  /// In fr, this message translates to:
  /// **'Validation de {count} opérations'**
  String journalApproveMany(int count);

  /// No description provided for @journalSplit.
  ///
  /// In fr, this message translates to:
  /// **'Ventilation de {name}'**
  String journalSplit(String name);

  /// No description provided for @journalReject.
  ///
  /// In fr, this message translates to:
  /// **'Rejet de {name}'**
  String journalReject(String name);

  /// No description provided for @journalRejectMany.
  ///
  /// In fr, this message translates to:
  /// **'Rejet de {count} opérations'**
  String journalRejectMany(int count);

  /// No description provided for @journalMerge.
  ///
  /// In fr, this message translates to:
  /// **'Fusion de {name}'**
  String journalMerge(String name);

  /// No description provided for @journalImport.
  ///
  /// In fr, this message translates to:
  /// **'Import dans {account} ({what})'**
  String journalImport(String account, String what);

  /// No description provided for @journalImportAdded.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 opération ajoutée} other{{count} opérations ajoutées}}'**
  String journalImportAdded(int count);

  /// No description provided for @journalImportMerged.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 opération fusionnée} other{{count} opérations fusionnées}}'**
  String journalImportMerged(int count);

  /// Follows journalImportAdded
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 fusionnée} other{{count} fusionnées}}'**
  String journalImportAlsoMerged(int count);

  /// No description provided for @journalFlagName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du marqueur'**
  String get journalFlagName;

  /// No description provided for @journalHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquage de {name}'**
  String journalHide(String name);

  /// No description provided for @journalShow.
  ///
  /// In fr, this message translates to:
  /// **'Affichage de {name}'**
  String journalShow(String name);

  /// No description provided for @journalMoveCategory.
  ///
  /// In fr, this message translates to:
  /// **'Déplacement de {name} vers {group}'**
  String journalMoveCategory(String name, String group);

  /// No description provided for @journalCategoryOrder.
  ///
  /// In fr, this message translates to:
  /// **'Ordre des catégories'**
  String get journalCategoryOrder;

  /// No description provided for @journalGroupOrder.
  ///
  /// In fr, this message translates to:
  /// **'Ordre des groupes'**
  String get journalGroupOrder;

  /// No description provided for @journalRule.
  ///
  /// In fr, this message translates to:
  /// **'Règle de {name}'**
  String journalRule(String name);

  /// No description provided for @journalDeleteRule.
  ///
  /// In fr, this message translates to:
  /// **'Suppression d’une règle de {name}'**
  String journalDeleteRule(String name);

  /// No description provided for @journalSuggest.
  ///
  /// In fr, this message translates to:
  /// **'Suggestion de {name}'**
  String journalSuggest(String name);

  /// No description provided for @journalUnsuggest.
  ///
  /// In fr, this message translates to:
  /// **'Fin de la suggestion de {name}'**
  String journalUnsuggest(String name);

  /// No description provided for @journalMergePayee.
  ///
  /// In fr, this message translates to:
  /// **'Fusion de {name} avec {into}'**
  String journalMergePayee(String name, String into);

  /// No description provided for @journalMergePayees.
  ///
  /// In fr, this message translates to:
  /// **'Fusion de {count} tiers'**
  String journalMergePayees(int count);

  /// No description provided for @journalRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restauration d’une sauvegarde'**
  String get journalRestore;

  /// No description provided for @journalYnab.
  ///
  /// In fr, this message translates to:
  /// **'Reprise depuis YNAB'**
  String get journalYnab;

  /// No description provided for @journalConnect.
  ///
  /// In fr, this message translates to:
  /// **'Connexion de {name}'**
  String journalConnect(String name);

  /// No description provided for @journalRenew.
  ///
  /// In fr, this message translates to:
  /// **'Renouvellement de {name}'**
  String journalRenew(String name);

  /// No description provided for @journalSyncFrequency.
  ///
  /// In fr, this message translates to:
  /// **'Fréquence de synchro de {name}'**
  String journalSyncFrequency(String name);

  /// No description provided for @journalResumeSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchro de {name} reprise'**
  String journalResumeSync(String name);

  /// No description provided for @journalPauseSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchro de {name} suspendue'**
  String journalPauseSync(String name);

  /// No description provided for @journalSyncStart.
  ///
  /// In fr, this message translates to:
  /// **'Début de la synchro de {name}'**
  String journalSyncStart(String name);

  /// No description provided for @journalDisconnect.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion de {name}'**
  String journalDisconnect(String name);

  /// No description provided for @journalLink.
  ///
  /// In fr, this message translates to:
  /// **'Liaison de {name}'**
  String journalLink(String name);

  /// No description provided for @journalUnlink.
  ///
  /// In fr, this message translates to:
  /// **'Fin de la liaison de {name}'**
  String journalUnlink(String name);

  /// No description provided for @navStatsShort.
  ///
  /// In fr, this message translates to:
  /// **'Stats'**
  String get navStatsShort;

  /// No description provided for @navShowAmounts.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les montants'**
  String get navShowAmounts;

  /// No description provided for @navHideAmounts.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les montants'**
  String get navHideAmounts;

  /// No description provided for @onboardingStepOf.
  ///
  /// In fr, this message translates to:
  /// **'{step} sur {count}'**
  String onboardingStepOf(int step, int count);

  /// No description provided for @onboardingIntro.
  ///
  /// In fr, this message translates to:
  /// **'Votre budget vit sur vos appareils. Pas de compte à créer, pas de serveur : ils se synchronisent entre eux, en Wi-Fi.'**
  String get onboardingIntro;

  /// No description provided for @onboardingWays.
  ///
  /// In fr, this message translates to:
  /// **'Comment commencer'**
  String get onboardingWays;

  /// No description provided for @onboardingCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer un budget sur cet appareil'**
  String get onboardingCreate;

  /// No description provided for @onboardingCreateText.
  ///
  /// In fr, this message translates to:
  /// **'Votre premier appareil. Vous partez de zéro.'**
  String get onboardingCreateText;

  /// No description provided for @onboardingCreateAnotherText.
  ///
  /// In fr, this message translates to:
  /// **'Vous partez de zéro.'**
  String get onboardingCreateAnotherText;

  /// No description provided for @onboardingJoin.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre un appareil qui a déjà le budget'**
  String get onboardingJoin;

  /// No description provided for @onboardingPrivate.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne quitte vos appareils : la synchro passe par votre réseau local et reste chiffrée de bout en bout.'**
  String get onboardingPrivate;

  /// No description provided for @onboardingBudgetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre budget'**
  String get onboardingBudgetTitle;

  /// No description provided for @onboardingBudgetText.
  ///
  /// In fr, this message translates to:
  /// **'Tout se modifie plus tard dans les réglages.'**
  String get onboardingBudgetText;

  /// No description provided for @onboardingNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Budget perso'**
  String get onboardingNameHint;

  /// No description provided for @onboardingCurrencyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Devise du budget'**
  String get onboardingCurrencyLabel;

  /// No description provided for @onboardingSample.
  ///
  /// In fr, this message translates to:
  /// **'Les montants s’afficheront ainsi : '**
  String get onboardingSample;

  /// No description provided for @onboardingMonthStartHint.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre jour de paie si vous raisonnez d’une paie à l’autre.'**
  String get onboardingMonthStartHint;

  /// No description provided for @onboardingYnab.
  ///
  /// In fr, this message translates to:
  /// **'Importer depuis YNAB'**
  String get onboardingYnab;

  /// No description provided for @onboardingYnabText.
  ///
  /// In fr, this message translates to:
  /// **'Avec un jeton d’accès ou son fichier d’export.'**
  String get onboardingYnabText;

  /// No description provided for @onboardingFileText.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde Pécule, export YNAB ou relevé de votre banque.'**
  String get onboardingFileText;

  /// No description provided for @onboardingFileTypes.
  ///
  /// In fr, this message translates to:
  /// **'Budgets et relevés'**
  String get onboardingFileTypes;

  /// No description provided for @onboardingFileUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Pécule ne reconnaît pas ce fichier. Donnez une sauvegarde Pécule, un export YNAB, ou un relevé bancaire CSV, OFX, QFX ou QIF.'**
  String get onboardingFileUnknown;

  /// No description provided for @onboardingGroupsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vos groupes de départ'**
  String get onboardingGroupsTitle;

  /// No description provided for @onboardingGroupsText.
  ///
  /// In fr, this message translates to:
  /// **'Vos catégories s’y rangeront. Tout se renomme à votre goût.'**
  String get onboardingGroupsText;

  /// No description provided for @onboardingRemoveGroup.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {group}'**
  String onboardingRemoveGroup(String group);

  /// No description provided for @onboardingRestoreGroups.
  ///
  /// In fr, this message translates to:
  /// **'Tout remettre'**
  String get onboardingRestoreGroups;

  /// No description provided for @onboardingBackupHolds.
  ///
  /// In fr, this message translates to:
  /// **'{accounts, plural, one{{accounts} compte} other{{accounts} comptes}}, {categories, plural, one{{categories} catégorie} other{{categories} catégories}}'**
  String onboardingBackupHolds(int accounts, int categories);

  /// No description provided for @onboardingBankTitle.
  ///
  /// In fr, this message translates to:
  /// **'Récupérer vos opérations'**
  String get onboardingBankTitle;

  /// No description provided for @onboardingBankText.
  ///
  /// In fr, this message translates to:
  /// **'Vous validez chaque ligne bancaire avant qu’elle n’entre dans le budget.'**
  String get onboardingBankText;

  /// No description provided for @onboardingConnectText.
  ///
  /// In fr, this message translates to:
  /// **'Automatique et en lecture seule, via Enable Banking.'**
  String get onboardingConnectText;

  /// No description provided for @onboardingManual.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard, je saisis à la main'**
  String get onboardingManual;

  /// No description provided for @onboardingManualText.
  ///
  /// In fr, this message translates to:
  /// **'Vous pourrez connecter une banque à tout moment depuis les réglages.'**
  String get onboardingManualText;

  /// No description provided for @onboardingDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre budget est prêt'**
  String get onboardingDoneTitle;

  /// No description provided for @onboardingDoneText.
  ///
  /// In fr, this message translates to:
  /// **'Trois choses à faire ensuite, dans cet ordre.'**
  String get onboardingDoneText;

  /// No description provided for @onboardingOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir mon budget'**
  String get onboardingOpen;

  /// No description provided for @onboardingMethod.
  ///
  /// In fr, this message translates to:
  /// **'Le fonctionnement de Pécule'**
  String get onboardingMethod;

  /// No description provided for @onboardingMethodTitle.
  ///
  /// In fr, this message translates to:
  /// **'Un plan pour l’argent que vous avez, pas pour celui que vous espérez.'**
  String get onboardingMethodTitle;

  /// No description provided for @onboardingFree.
  ///
  /// In fr, this message translates to:
  /// **'Logiciel libre. Vos données restent sur vos appareils.'**
  String get onboardingFree;

  /// Name a group is created with
  ///
  /// In fr, this message translates to:
  /// **'Charges fixes'**
  String get onboardingGroupFixed;

  /// Name a group is created with
  ///
  /// In fr, this message translates to:
  /// **'Quotidien'**
  String get onboardingGroupEveryday;

  /// Name a group is created with
  ///
  /// In fr, this message translates to:
  /// **'Objectifs d’épargne'**
  String get onboardingGroupSavings;

  /// Name a group is created with
  ///
  /// In fr, this message translates to:
  /// **'Loisirs'**
  String get onboardingGroupLeisure;

  /// No description provided for @onboardingJoinCamera.
  ///
  /// In fr, this message translates to:
  /// **'Scannez son code QR, ou retrouvez-le sur le Wi-Fi.'**
  String get onboardingJoinCamera;

  /// No description provided for @onboardingJoinAddress.
  ///
  /// In fr, this message translates to:
  /// **'Retrouvez-le sur le Wi-Fi, ou donnez son adresse.'**
  String get onboardingJoinAddress;

  /// No description provided for @onboardingAddAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter vos comptes'**
  String get onboardingAddAccounts;

  /// No description provided for @onboardingAddAccountsText.
  ///
  /// In fr, this message translates to:
  /// **'Dans Comptes, avec leur solde d’aujourd’hui : il devient votre « Reste à attribuer ».'**
  String get onboardingAddAccountsText;

  /// No description provided for @onboardingCreateCategories.
  ///
  /// In fr, this message translates to:
  /// **'Créer vos catégories'**
  String get onboardingCreateCategories;

  /// No description provided for @onboardingCreateCategoriesText.
  ///
  /// In fr, this message translates to:
  /// **'Dans Réglages, sous chacun de vos groupes.'**
  String get onboardingCreateCategoriesText;

  /// No description provided for @onboardingAssign.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer votre argent'**
  String get onboardingAssign;

  /// No description provided for @onboardingAssignLaterText.
  ///
  /// In fr, this message translates to:
  /// **'Dans Budget, répartissez ce qui reste à attribuer entre vos catégories.'**
  String get onboardingAssignLaterText;

  /// No description provided for @onboardingAssignText.
  ///
  /// In fr, this message translates to:
  /// **'Répartissez les {amount} qui restent à attribuer entre vos catégories.'**
  String onboardingAssignText(String amount);

  /// No description provided for @onboardingReview.
  ///
  /// In fr, this message translates to:
  /// **'Valider les lignes bancaires'**
  String get onboardingReview;

  /// No description provided for @onboardingReviewText.
  ///
  /// In fr, this message translates to:
  /// **'Validez ce que votre banque a envoyé et corrigez la catégorie quand la suggestion tombe à côté.'**
  String get onboardingReviewText;

  /// No description provided for @onboardingGoals.
  ///
  /// In fr, this message translates to:
  /// **'Fixer des objectifs'**
  String get onboardingGoals;

  /// No description provided for @onboardingGoalsText.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez à chaque catégorie combien il lui faut, et pour quand.'**
  String get onboardingGoalsText;

  /// No description provided for @onboardingMethodAssign.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer chaque euro disponible'**
  String get onboardingMethodAssign;

  /// No description provided for @onboardingMethodAssignText.
  ///
  /// In fr, this message translates to:
  /// **'Seul l’argent déjà présent sur vos comptes reçoit une catégorie. Rien ne repose sur un revenu qui n’est pas encore arrivé.'**
  String get onboardingMethodAssignText;

  /// No description provided for @onboardingMethodAhead.
  ///
  /// In fr, this message translates to:
  /// **'Financer les vraies dépenses à l’avance'**
  String get onboardingMethodAhead;

  /// No description provided for @onboardingMethodAheadText.
  ///
  /// In fr, this message translates to:
  /// **'Factures annuelles et réparations reçoivent un peu chaque mois : elles cessent d’être des surprises.'**
  String get onboardingMethodAheadText;

  /// No description provided for @onboardingMethodAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster quand la vie s’en mêle'**
  String get onboardingMethodAdjust;

  /// No description provided for @onboardingMethodAdjustText.
  ///
  /// In fr, this message translates to:
  /// **'Une catégorie dépassée ? Déplacez de l’argent depuis une autre. Le plan plie, il ne casse pas.'**
  String get onboardingMethodAdjustText;

  /// No description provided for @onboardingMethodBuffer.
  ///
  /// In fr, this message translates to:
  /// **'Constituer un matelas'**
  String get onboardingMethodBuffer;

  /// No description provided for @onboardingMethodBufferText.
  ///
  /// In fr, this message translates to:
  /// **'Visez de dépenser ce mois-ci ce que vous avez gagné le mois dernier, et regardez vos jours d’avance augmenter.'**
  String get onboardingMethodBufferText;

  /// No description provided for @registerAllSub.
  ///
  /// In fr, this message translates to:
  /// **'Liquidités et crédit'**
  String get registerAllSub;

  /// No description provided for @registerAllMeta.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes du budget'**
  String get registerAllMeta;

  /// A balance; for a transaction, commonCleared
  ///
  /// In fr, this message translates to:
  /// **'Pointé'**
  String get registerCleared;

  /// No description provided for @registerSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une opération'**
  String get registerSearch;

  /// No description provided for @registerSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Tiers, note ou catégorie'**
  String get registerSearchHint;

  /// No description provided for @registerFilters.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer les opérations'**
  String get registerFilters;

  /// No description provided for @registerRunning.
  ///
  /// In fr, this message translates to:
  /// **'Solde cumulé'**
  String get registerRunning;

  /// No description provided for @registerNoDate.
  ///
  /// In fr, this message translates to:
  /// **'Sans date'**
  String get registerNoDate;

  /// No description provided for @registerInflow.
  ///
  /// In fr, this message translates to:
  /// **'Revenu · à attribuer'**
  String get registerInflow;

  /// No description provided for @registerNoMatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération ne correspond.'**
  String get registerNoMatch;

  /// No description provided for @registerAllReviewed.
  ///
  /// In fr, this message translates to:
  /// **'Tout est validé.'**
  String get registerAllReviewed;

  /// No description provided for @registerClearFilters.
  ///
  /// In fr, this message translates to:
  /// **'Effacer les filtres'**
  String get registerClearFilters;

  /// No description provided for @registerClearedColumn.
  ///
  /// In fr, this message translates to:
  /// **'Pointage'**
  String get registerClearedColumn;

  /// No description provided for @registerUnselectAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout désélectionner'**
  String get registerUnselectAll;

  /// No description provided for @registerCategorize.
  ///
  /// In fr, this message translates to:
  /// **'Catégoriser…'**
  String get registerCategorize;

  /// No description provided for @registerCategorizeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Catégoriser la sélection'**
  String get registerCategorizeTitle;

  /// Verb
  ///
  /// In fr, this message translates to:
  /// **'Marquer'**
  String get registerFlag;

  /// No description provided for @registerUnflag.
  ///
  /// In fr, this message translates to:
  /// **'Démarquer'**
  String get registerUnflag;

  /// No description provided for @registerClear.
  ///
  /// In fr, this message translates to:
  /// **'Pointer'**
  String get registerClear;

  /// No description provided for @registerUnclear.
  ///
  /// In fr, this message translates to:
  /// **'Dépointer'**
  String get registerUnclear;

  /// No description provided for @registerDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Dupliquer'**
  String get registerDuplicate;

  /// No description provided for @registerAddFlag.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un marqueur'**
  String get registerAddFlag;

  /// No description provided for @registerRemoveFlag.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le marqueur'**
  String get registerRemoveFlag;

  /// No description provided for @registerDetail.
  ///
  /// In fr, this message translates to:
  /// **'Détail de l’opération'**
  String get registerDetail;

  /// No description provided for @registerCloseDetail.
  ///
  /// In fr, this message translates to:
  /// **'Fermer le détail'**
  String get registerCloseDetail;

  /// No description provided for @registerOrigin.
  ///
  /// In fr, this message translates to:
  /// **'Origine'**
  String get registerOrigin;

  /// No description provided for @registerNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get registerNone;

  /// No description provided for @registerFromBank.
  ///
  /// In fr, this message translates to:
  /// **'Importée de la banque'**
  String get registerFromBank;

  /// No description provided for @registerByHand.
  ///
  /// In fr, this message translates to:
  /// **'Saisie à la main'**
  String get registerByHand;

  /// No description provided for @registerIsUncleared.
  ///
  /// In fr, this message translates to:
  /// **'Non pointée'**
  String get registerIsUncleared;

  /// No description provided for @registerIsReconciled.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiée'**
  String get registerIsReconciled;

  /// No description provided for @registerNeverReconciled.
  ///
  /// In fr, this message translates to:
  /// **'Solde jamais vérifié'**
  String get registerNeverReconciled;

  /// No description provided for @registerReconciledToday.
  ///
  /// In fr, this message translates to:
  /// **'Solde vérifié aujourd’hui'**
  String get registerReconciledToday;

  /// No description provided for @registerReviewLines.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} ligne bancaire à valider} other{{count} lignes bancaires à valider}}'**
  String registerReviewLines(int count);

  /// No description provided for @registerReviewShort.
  ///
  /// In fr, this message translates to:
  /// **'{count} à valider'**
  String registerReviewShort(int count);

  /// No description provided for @registerActions.
  ///
  /// In fr, this message translates to:
  /// **'Actions pour {payee}'**
  String registerActions(String payee);

  /// No description provided for @registerClearOne.
  ///
  /// In fr, this message translates to:
  /// **'Pointer {payee}'**
  String registerClearOne(String payee);

  /// No description provided for @registerUnclearOne.
  ///
  /// In fr, this message translates to:
  /// **'Dépointer {payee}'**
  String registerUnclearOne(String payee);

  /// No description provided for @registerLocked.
  ///
  /// In fr, this message translates to:
  /// **'{payee} vérifiée, verrouillée'**
  String registerLocked(String payee);

  /// No description provided for @registerDuplicateOf.
  ///
  /// In fr, this message translates to:
  /// **'Doublon possible de votre saisie du {day}'**
  String registerDuplicateOf(String day);

  /// No description provided for @registerReconcileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier le solde de {account}'**
  String registerReconcileTitle(String account);

  /// No description provided for @registerQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Le solde pointé affiché par votre banque est-il exactement celui-ci ?'**
  String get registerQuestion;

  /// No description provided for @registerQuestionHelp.
  ///
  /// In fr, this message translates to:
  /// **'Seules les opérations pointées comptent. Une fois le solde vérifié, elles sont verrouillées.'**
  String get registerQuestionHelp;

  /// No description provided for @registerDiffers.
  ///
  /// In fr, this message translates to:
  /// **'Non, il diffère'**
  String get registerDiffers;

  /// No description provided for @registerSame.
  ///
  /// In fr, this message translates to:
  /// **'Oui, c’est le même'**
  String get registerSame;

  /// No description provided for @registerBackToList.
  ///
  /// In fr, this message translates to:
  /// **'Annuler et revenir aux opérations'**
  String get registerBackToList;

  /// No description provided for @registerBankBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde affiché par votre banque'**
  String get registerBankBalance;

  /// No description provided for @registerGapPending.
  ///
  /// In fr, this message translates to:
  /// **'Écart : à calculer'**
  String get registerGapPending;

  /// No description provided for @registerNoGap.
  ///
  /// In fr, this message translates to:
  /// **'Aucun écart'**
  String get registerNoGap;

  /// No description provided for @registerGapHelp.
  ///
  /// In fr, this message translates to:
  /// **'Une opération d’ajustement de ce montant sera ajoutée pour que les deux soldes correspondent.'**
  String get registerGapHelp;

  /// No description provided for @registerNoGapHelp.
  ///
  /// In fr, this message translates to:
  /// **'Les deux soldes correspondent déjà, revenez en arrière pour confirmer.'**
  String get registerNoGapHelp;

  /// No description provided for @registerEnterHelp.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le solde tel que votre banque l’affiche aujourd’hui.'**
  String get registerEnterHelp;

  /// No description provided for @registerAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Créer l’ajustement'**
  String get registerAdjust;

  /// No description provided for @registerReconciled.
  ///
  /// In fr, this message translates to:
  /// **'Solde vérifié'**
  String get registerReconciled;

  /// No description provided for @registerUndoReconcile.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la vérification'**
  String get registerUndoReconcile;

  /// No description provided for @registerFinish.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get registerFinish;

  /// No description provided for @registerGap.
  ///
  /// In fr, this message translates to:
  /// **'Écart : {amount}'**
  String registerGap(String amount);

  /// No description provided for @registerReconciledText.
  ///
  /// In fr, this message translates to:
  /// **'Le solde pointé de {balance} correspond à votre banque. {locked, plural, one{{locked} opération verrouillée} other{{locked} opérations verrouillées}}.'**
  String registerReconciledText(String balance, int locked);

  /// No description provided for @registerToAssignSub.
  ///
  /// In fr, this message translates to:
  /// **'Un revenu à répartir dans le budget'**
  String get registerToAssignSub;

  /// No description provided for @registerCategoryFor.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie pour {payee}'**
  String registerCategoryFor(String payee);

  /// No description provided for @registerReject.
  ///
  /// In fr, this message translates to:
  /// **'Rejeter'**
  String get registerReject;

  /// Transactions, in a filter
  ///
  /// In fr, this message translates to:
  /// **'Non pointées'**
  String get registerFilterUncleared;

  /// No description provided for @registerFilterFlagged.
  ///
  /// In fr, this message translates to:
  /// **'Marquées'**
  String get registerFilterFlagged;

  /// No description provided for @registerMissing.
  ///
  /// In fr, this message translates to:
  /// **'Compte introuvable'**
  String get registerMissing;

  /// No description provided for @registerReconciledOn.
  ///
  /// In fr, this message translates to:
  /// **'Solde vérifié le {date}'**
  String registerReconciledOn(String date);

  /// No description provided for @reviewImportBank.
  ///
  /// In fr, this message translates to:
  /// **'Importer un fichier bancaire'**
  String get reviewImportBank;

  /// No description provided for @reviewAllDone.
  ///
  /// In fr, this message translates to:
  /// **'Tout est validé'**
  String get reviewAllDone;

  /// No description provided for @reviewReady.
  ///
  /// In fr, this message translates to:
  /// **'Prête'**
  String get reviewReady;

  /// No description provided for @reviewToFile.
  ///
  /// In fr, this message translates to:
  /// **'À classer'**
  String get reviewToFile;

  /// No description provided for @reviewDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Doublon'**
  String get reviewDuplicate;

  /// No description provided for @reviewDuplicateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Doublon possible'**
  String get reviewDuplicateTitle;

  /// No description provided for @reviewChooseCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie à choisir'**
  String get reviewChooseCategory;

  /// No description provided for @reviewKeepAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout garder'**
  String get reviewKeepAll;

  /// No description provided for @reviewApproveChecked.
  ///
  /// In fr, this message translates to:
  /// **'Valider la sélection'**
  String get reviewApproveChecked;

  /// No description provided for @reviewRejectChecked.
  ///
  /// In fr, this message translates to:
  /// **'Rejeter la sélection'**
  String get reviewRejectChecked;

  /// No description provided for @reviewCheckHint.
  ///
  /// In fr, this message translates to:
  /// **'Cochez des lignes pour en valider ou en rejeter plusieurs à la fois.'**
  String get reviewCheckHint;

  /// No description provided for @reviewSelected.
  ///
  /// In fr, this message translates to:
  /// **'Opération sélectionnée'**
  String get reviewSelected;

  /// No description provided for @reviewBankData.
  ///
  /// In fr, this message translates to:
  /// **'Données de la banque'**
  String get reviewBankData;

  /// No description provided for @reviewLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé'**
  String get reviewLabel;

  /// No description provided for @reviewDate.
  ///
  /// In fr, this message translates to:
  /// **'Date d’opération'**
  String get reviewDate;

  /// No description provided for @reviewReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence'**
  String get reviewReference;

  /// No description provided for @reviewYourEntry.
  ///
  /// In fr, this message translates to:
  /// **'Votre saisie'**
  String get reviewYourEntry;

  /// No description provided for @reviewMergeKeeps.
  ///
  /// In fr, this message translates to:
  /// **'La fusion conserve votre catégorie et votre note, et marque l’opération comme pointée.'**
  String get reviewMergeKeeps;

  /// No description provided for @reviewPrevious.
  ///
  /// In fr, this message translates to:
  /// **'Opérations précédentes de ce tiers'**
  String get reviewPrevious;

  /// No description provided for @reviewFirstOne.
  ///
  /// In fr, this message translates to:
  /// **'Première opération avec ce tiers.'**
  String get reviewFirstOne;

  /// No description provided for @reviewSplitAmount.
  ///
  /// In fr, this message translates to:
  /// **'Ventiler le montant…'**
  String get reviewSplitAmount;

  /// No description provided for @reviewOneBankLine.
  ///
  /// In fr, this message translates to:
  /// **'1 opération bancaire'**
  String get reviewOneBankLine;

  /// No description provided for @reviewEditSplit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la ventilation'**
  String get reviewEditSplit;

  /// No description provided for @reviewReasonScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Correspond à une opération planifiée'**
  String get reviewReasonScheduled;

  /// No description provided for @reviewReasonChosen.
  ///
  /// In fr, this message translates to:
  /// **'Choisie par vous'**
  String get reviewReasonChosen;

  /// No description provided for @reviewReasonMissing.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez-en une pour pouvoir valider'**
  String get reviewReasonMissing;

  /// No description provided for @reviewReasonSplitWide.
  ///
  /// In fr, this message translates to:
  /// **'Chaque catégorie ne compte que sa part'**
  String get reviewReasonSplitWide;

  /// No description provided for @reviewMergedToast.
  ///
  /// In fr, this message translates to:
  /// **'Fusionnée avec votre saisie'**
  String get reviewMergedToast;

  /// No description provided for @reviewKeptToast.
  ///
  /// In fr, this message translates to:
  /// **'Les deux opérations sont conservées'**
  String get reviewKeptToast;

  /// No description provided for @reviewUnsplitToast.
  ///
  /// In fr, this message translates to:
  /// **'Ventilation retirée'**
  String get reviewUnsplitToast;

  /// No description provided for @reviewRuleSaved.
  ///
  /// In fr, this message translates to:
  /// **' · règle enregistrée'**
  String get reviewRuleSaved;

  /// No description provided for @reviewReasonDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Correspond à l’opération que vous avez saisie le {day}'**
  String reviewReasonDuplicate(String day);

  /// No description provided for @reviewLastSync.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro {when}'**
  String reviewLastSync(String when);

  /// No description provided for @reviewRule.
  ///
  /// In fr, this message translates to:
  /// **'Toujours utiliser cette catégorie pour {payee}'**
  String reviewRule(String payee);

  /// No description provided for @reviewRuleChooser.
  ///
  /// In fr, this message translates to:
  /// **'Toujours utiliser la catégorie choisie pour {payee}'**
  String reviewRuleChooser(String payee);

  /// No description provided for @reviewReject.
  ///
  /// In fr, this message translates to:
  /// **'Rejeter {payee}'**
  String reviewReject(String payee);

  /// No description provided for @reviewCategoryOf.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de {payee}'**
  String reviewCategoryOf(String payee);

  /// No description provided for @reviewEditSplitOf.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la ventilation de {payee}'**
  String reviewEditSplitOf(String payee);

  /// No description provided for @reviewParts.
  ///
  /// In fr, this message translates to:
  /// **'{count} catégories'**
  String reviewParts(int count);

  /// No description provided for @reviewApprovedToast.
  ///
  /// In fr, this message translates to:
  /// **'{payee} validée'**
  String reviewApprovedToast(String payee);

  /// No description provided for @reviewRejectedToast.
  ///
  /// In fr, this message translates to:
  /// **'{payee} rejetée'**
  String reviewRejectedToast(String payee);

  /// No description provided for @reviewApprovedMany.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération validée} other{{count} opérations validées}}'**
  String reviewApprovedMany(int count);

  /// No description provided for @reviewRejectedMany.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération rejetée} other{{count} opérations rejetées}}'**
  String reviewRejectedMany(int count);

  /// No description provided for @reviewFiledToast.
  ///
  /// In fr, this message translates to:
  /// **'Classée en {category}'**
  String reviewFiledToast(String category);

  /// No description provided for @reviewSplitTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ventiler l’opération'**
  String get reviewSplitTitle;

  /// No description provided for @reviewEqualParts.
  ///
  /// In fr, this message translates to:
  /// **'Parts égales'**
  String get reviewEqualParts;

  /// No description provided for @reviewAllShared.
  ///
  /// In fr, this message translates to:
  /// **'Tout est réparti'**
  String get reviewAllShared;

  /// No description provided for @reviewRestToShare.
  ///
  /// In fr, this message translates to:
  /// **'Reste à répartir'**
  String get reviewRestToShare;

  /// No description provided for @reviewOverBy.
  ///
  /// In fr, this message translates to:
  /// **'Dépasse le montant de'**
  String get reviewOverBy;

  /// No description provided for @reviewComplete.
  ///
  /// In fr, this message translates to:
  /// **'Compléter'**
  String get reviewComplete;

  /// No description provided for @reviewAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster'**
  String get reviewAdjust;

  /// No description provided for @reviewSharedAria.
  ///
  /// In fr, this message translates to:
  /// **'Tout le montant est réparti'**
  String get reviewSharedAria;

  /// No description provided for @reviewApply.
  ///
  /// In fr, this message translates to:
  /// **'Appliquer'**
  String get reviewApply;

  /// No description provided for @reviewBankText.
  ///
  /// In fr, this message translates to:
  /// **'Côté banque et dans le compte, cela reste une seule opération de {amount}. Seules vos catégories se partagent le montant.'**
  String reviewBankText(String amount);

  /// No description provided for @reviewAfterwards.
  ///
  /// In fr, this message translates to:
  /// **'Disponible ensuite : {amount}'**
  String reviewAfterwards(String amount);

  /// No description provided for @reviewLineCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de la ligne {line}'**
  String reviewLineCategory(int line);

  /// No description provided for @reviewLineAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant de la ligne {line}'**
  String reviewLineAmount(int line);

  /// No description provided for @reviewRemoveLine.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la ligne {line}'**
  String reviewRemoveLine(int line);

  /// No description provided for @reviewMoveRest.
  ///
  /// In fr, this message translates to:
  /// **'Reporter l’écart sur la ligne {line}'**
  String reviewMoveRest(int line);

  /// No description provided for @reviewEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération en attente.'**
  String get reviewEmpty;

  /// No description provided for @reviewEmptySynced.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération en attente. Dernière synchro {when}.'**
  String reviewEmptySynced(String when);

  /// No description provided for @reviewEmptySyncedWith.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération en attente. Dernière synchro {when} avec {bank}.'**
  String reviewEmptySyncedWith(String when, String bank);

  /// No description provided for @reviewApproveReady.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Valider 1 prête} other{Valider {count} prêtes}}'**
  String reviewApproveReady(int count);

  /// No description provided for @scheduledAdd.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération planifiée'**
  String get scheduledAdd;

  /// No description provided for @scheduledPlan.
  ///
  /// In fr, this message translates to:
  /// **'Planifier une opération'**
  String get scheduledPlan;

  /// No description provided for @scheduledFormTitle.
  ///
  /// In fr, this message translates to:
  /// **'Opération planifiée'**
  String get scheduledFormTitle;

  /// No description provided for @scheduledEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération planifiée.'**
  String get scheduledEmpty;

  /// No description provided for @scheduledNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération planifiée'**
  String get scheduledNone;

  /// No description provided for @scheduledWindow.
  ///
  /// In fr, this message translates to:
  /// **'Solde · 30 prochains jours'**
  String get scheduledWindow;

  /// No description provided for @scheduledWindowShort.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get scheduledWindowShort;

  /// No description provided for @scheduledWindowName.
  ///
  /// In fr, this message translates to:
  /// **'30 prochains jours'**
  String get scheduledWindowName;

  /// No description provided for @scheduledNet.
  ///
  /// In fr, this message translates to:
  /// **'Solde'**
  String get scheduledNet;

  /// No description provided for @scheduledEnter.
  ///
  /// In fr, this message translates to:
  /// **'Saisir maintenant'**
  String get scheduledEnter;

  /// No description provided for @scheduledSkip.
  ///
  /// In fr, this message translates to:
  /// **'Passer cette fois'**
  String get scheduledSkip;

  /// No description provided for @scheduledSkipShort.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get scheduledSkipShort;

  /// No description provided for @scheduledClear.
  ///
  /// In fr, this message translates to:
  /// **'Vider la sélection'**
  String get scheduledClear;

  /// No description provided for @scheduledNext.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine date'**
  String get scheduledNext;

  /// No description provided for @scheduledRepeat.
  ///
  /// In fr, this message translates to:
  /// **'Répétition'**
  String get scheduledRepeat;

  /// No description provided for @scheduledOnDue.
  ///
  /// In fr, this message translates to:
  /// **'À l’échéance'**
  String get scheduledOnDue;

  /// No description provided for @scheduledOnDueValue.
  ///
  /// In fr, this message translates to:
  /// **'Saisie automatique, non pointée'**
  String get scheduledOnDueValue;

  /// No description provided for @scheduledLater.
  ///
  /// In fr, this message translates to:
  /// **'Prochaines échéances'**
  String get scheduledLater;

  /// No description provided for @scheduledDetail.
  ///
  /// In fr, this message translates to:
  /// **'Détail de l’opération planifiée'**
  String get scheduledDetail;

  /// No description provided for @scheduledEntered.
  ///
  /// In fr, this message translates to:
  /// **'Saisie'**
  String get scheduledEntered;

  /// No description provided for @scheduledSkipped.
  ///
  /// In fr, this message translates to:
  /// **'Passée une fois'**
  String get scheduledSkipped;

  /// No description provided for @scheduledThisWeek.
  ///
  /// In fr, this message translates to:
  /// **'Cette semaine'**
  String get scheduledThisWeek;

  /// No description provided for @scheduledCalendar.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier'**
  String get scheduledCalendar;

  /// No description provided for @scheduledCurrentMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois en cours'**
  String get scheduledCurrentMonth;

  /// No description provided for @scheduledPreviousMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent avec des opérations'**
  String get scheduledPreviousMonth;

  /// No description provided for @scheduledFold.
  ///
  /// In fr, this message translates to:
  /// **'Réduire'**
  String get scheduledFold;

  /// No description provided for @scheduledUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get scheduledUpcoming;

  /// No description provided for @scheduledFuture.
  ///
  /// In fr, this message translates to:
  /// **'Une date à venir enregistre une opération planifiée.'**
  String get scheduledFuture;

  /// No description provided for @scheduledRepeatHint.
  ///
  /// In fr, this message translates to:
  /// **'La suivante est créée automatiquement'**
  String get scheduledRepeatHint;

  /// No description provided for @scheduledWeekOf.
  ///
  /// In fr, this message translates to:
  /// **'Semaine du {day}'**
  String scheduledWeekOf(String day);

  /// No description provided for @scheduledCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération prévue d’ici le {until}} one{{count} opération prévue d’ici le {until}} other{{count} opérations prévues d’ici le {until}}}'**
  String scheduledCount(int count, String until);

  /// No description provided for @scheduledEnteredOn.
  ///
  /// In fr, this message translates to:
  /// **'Saisie aujourd’hui sur {account}, prochaine échéance le {next}'**
  String scheduledEnteredOn(String account, String next);

  /// No description provided for @scheduledSkippedTo.
  ///
  /// In fr, this message translates to:
  /// **'Échéance passée, reportée au {next}'**
  String scheduledSkippedTo(String next);

  /// No description provided for @scheduledNextOne.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine : {payee}, {day}'**
  String scheduledNextOne(String payee, String day);

  /// No description provided for @scheduledGoTo.
  ///
  /// In fr, this message translates to:
  /// **'Aller à {month}, prochain mois avec des opérations'**
  String scheduledGoTo(String month);

  /// No description provided for @scheduledMore.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{+{count} autre} other{+{count} autres}}'**
  String scheduledMore(int count);

  /// No description provided for @scheduledMoreLabel.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Voir {count} autre opération} other{Voir {count} autres opérations}} du {day}'**
  String scheduledMoreLabel(int count, String day);

  /// No description provided for @scheduledFoldLabel.
  ///
  /// In fr, this message translates to:
  /// **'Réduire la journée du {day}'**
  String scheduledFoldLabel(String day);

  /// No description provided for @scheduledDeleteText.
  ///
  /// In fr, this message translates to:
  /// **'{payee} · {amount}. Elle ne sera plus créée automatiquement.'**
  String scheduledDeleteText(String payee, String amount);

  /// No description provided for @scheduledTwoWeeks.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les 2 semaines'**
  String get scheduledTwoWeeks;

  /// No description provided for @scheduledQuarter.
  ///
  /// In fr, this message translates to:
  /// **'Tous les 3 mois'**
  String get scheduledQuarter;

  /// No description provided for @scheduledOnce.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois'**
  String get scheduledOnce;

  /// No description provided for @scheduledInDays.
  ///
  /// In fr, this message translates to:
  /// **'{date} · dans {count} jours'**
  String scheduledInDays(String date, int count);

  /// No description provided for @settingsManageCategories.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ou réorganiser des catégories'**
  String get settingsManageCategories;

  /// No description provided for @settingsBackHome.
  ///
  /// In fr, this message translates to:
  /// **'Retour à Plus'**
  String get settingsBackHome;

  /// No description provided for @settingsBackFrom.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l’écran précédent'**
  String get settingsBackFrom;

  /// No description provided for @settingsSections.
  ///
  /// In fr, this message translates to:
  /// **'Rubriques des réglages'**
  String get settingsSections;

  /// No description provided for @settingsUntitled.
  ///
  /// In fr, this message translates to:
  /// **'Budget sans nom'**
  String get settingsUntitled;

  /// No description provided for @settingsSearchShort.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher…'**
  String get settingsSearchShort;

  /// No description provided for @settingsBudgetsHere.
  ///
  /// In fr, this message translates to:
  /// **'Budgets sur cet appareil'**
  String get settingsBudgetsHere;

  /// No description provided for @settingsBudgetOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvert'**
  String get settingsBudgetOpen;

  /// No description provided for @settingsBudgetSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages du budget'**
  String get settingsBudgetSettings;

  /// No description provided for @settingsSwitchBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget ouvert : {name}. Changer de budget'**
  String settingsSwitchBudget(String name);

  /// No description provided for @settingsOnlyHere.
  ///
  /// In fr, this message translates to:
  /// **'Sur cet appareil uniquement'**
  String get settingsOnlyHere;

  /// No description provided for @settingsNotYet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore disponible'**
  String get settingsNotYet;

  /// No description provided for @settingsReviewDesc.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à valider} one{Ligne bancaire en attente de validation} other{Lignes bancaires en attente de validation}}'**
  String settingsReviewDesc(int count);

  /// No description provided for @settingsImportFileDesc.
  ///
  /// In fr, this message translates to:
  /// **'CSV, OFX, QFX ou QIF'**
  String get settingsImportFileDesc;

  /// No description provided for @settingsBudgetSummary.
  ///
  /// In fr, this message translates to:
  /// **'Nom, devise et formats'**
  String get settingsBudgetSummary;

  /// No description provided for @settingsDevices.
  ///
  /// In fr, this message translates to:
  /// **'Appareils et synchro'**
  String get settingsDevices;

  /// No description provided for @settingsLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue et formats'**
  String get settingsLanguage;

  /// No description provided for @settingsCategoriesSummary.
  ///
  /// In fr, this message translates to:
  /// **'{groups, plural, one{{groups} groupe} other{{groups} groupes}} · {categories, plural, one{{categories} catégorie} other{{categories} catégories}}'**
  String settingsCategoriesSummary(int groups, int categories);

  /// No description provided for @settingsPayees.
  ///
  /// In fr, this message translates to:
  /// **'Tiers et règles'**
  String get settingsPayees;

  /// No description provided for @settingsPayeesSummary.
  ///
  /// In fr, this message translates to:
  /// **'{payees} tiers · {rules, plural, one{{rules} règle} other{{rules} règles}}'**
  String settingsPayeesSummary(int payees, int rules);

  /// No description provided for @settingsDisplay.
  ///
  /// In fr, this message translates to:
  /// **'Affichage'**
  String get settingsDisplay;

  /// No description provided for @settingsDisplaySummary.
  ///
  /// In fr, this message translates to:
  /// **'Thème, taille du texte, montants'**
  String get settingsDisplaySummary;

  /// No description provided for @settingsSecurity.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité'**
  String get settingsSecurity;

  /// No description provided for @settingsSecuritySummary.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage et chiffrement'**
  String get settingsSecuritySummary;

  /// No description provided for @settingsData.
  ///
  /// In fr, this message translates to:
  /// **'Import et export'**
  String get settingsData;

  /// No description provided for @settingsDataSummary.
  ///
  /// In fr, this message translates to:
  /// **'Fichiers, sauvegardes, suppression'**
  String get settingsDataSummary;

  /// No description provided for @settingsAbout.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSummary.
  ///
  /// In fr, this message translates to:
  /// **'Version {version}'**
  String settingsAboutSummary(String version);

  /// No description provided for @settingsNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple Budget perso'**
  String get settingsNameHint;

  /// No description provided for @settingsUpkeep.
  ///
  /// In fr, this message translates to:
  /// **'Entretien'**
  String get settingsUpkeep;

  /// No description provided for @settingsExportBudget.
  ///
  /// In fr, this message translates to:
  /// **'Exporter le budget'**
  String get settingsExportBudget;

  /// No description provided for @settingsExportBudgetDesc.
  ///
  /// In fr, this message translates to:
  /// **'Opérations en CSV ou sauvegarde complète en JSON.'**
  String get settingsExportBudgetDesc;

  /// No description provided for @settingsSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation'**
  String get settingsSync;

  /// No description provided for @settingsBackups.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegardes'**
  String get settingsBackups;

  /// No description provided for @settingsLastBackup.
  ///
  /// In fr, this message translates to:
  /// **'Dernière sauvegarde'**
  String get settingsLastBackup;

  /// No description provided for @settingsBackupNow.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder maintenant'**
  String get settingsBackupNow;

  /// No description provided for @settingsBackupNowDesc.
  ///
  /// In fr, this message translates to:
  /// **'Enregistre une copie complète dans un fichier, sur cet appareil.'**
  String get settingsBackupNowDesc;

  /// No description provided for @settingsBackupCta.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder'**
  String get settingsBackupCta;

  /// No description provided for @settingsBackupRunning.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde…'**
  String get settingsBackupRunning;

  /// No description provided for @settingsBackupDone.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegardé'**
  String get settingsBackupDone;

  /// No description provided for @settingsBackupFailed.
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde n’a pas pu être écrite'**
  String get settingsBackupFailed;

  /// No description provided for @settingsAutoBackup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegardes automatiques'**
  String get settingsAutoBackup;

  /// No description provided for @settingsAutoBackupDesc.
  ///
  /// In fr, this message translates to:
  /// **'Une copie à l’ouverture de l’application, selon la fréquence choisie. Les 14 dernières sont conservées sur cet appareil.'**
  String get settingsAutoBackupDesc;

  /// No description provided for @settingsRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer une sauvegarde'**
  String get settingsRestore;

  /// No description provided for @settingsRestoreDesc.
  ///
  /// In fr, this message translates to:
  /// **'Remplace ce budget par une copie antérieure. Annulable ensuite.'**
  String get settingsRestoreDesc;

  /// No description provided for @settingsRestoreDevices.
  ///
  /// In fr, this message translates to:
  /// **'Vos autres appareils suivent à la prochaine synchro.'**
  String get settingsRestoreDevices;

  /// No description provided for @settingsRestorePick.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une sauvegarde'**
  String get settingsRestorePick;

  /// No description provided for @settingsRestoreOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre fichier…'**
  String get settingsRestoreOther;

  /// No description provided for @settingsRestoreOtherDesc.
  ///
  /// In fr, this message translates to:
  /// **'Une sauvegarde enregistrée ailleurs'**
  String get settingsRestoreOtherDesc;

  /// No description provided for @settingsRestoreNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune copie sur cet appareil pour l’instant.'**
  String get settingsRestoreNone;

  /// No description provided for @settingsRestoreTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer {file} ?'**
  String settingsRestoreTitle(String file);

  /// No description provided for @settingsRestoreText.
  ///
  /// In fr, this message translates to:
  /// **'Le budget reprend exactement l’état de cette copie. Ce que vous avez fait depuis disparaît, mais « Annuler » le rétablit.'**
  String get settingsRestoreText;

  /// No description provided for @settingsRestoreBad.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas une sauvegarde de Pécule.'**
  String get settingsRestoreBad;

  /// No description provided for @settingsRestoreDamaged.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier de sauvegarde est abîmé ou incomplet.'**
  String get settingsRestoreDamaged;

  /// No description provided for @settingsRestoreNewer.
  ///
  /// In fr, this message translates to:
  /// **'Cette sauvegarde vient d’une version plus récente de Pécule.'**
  String get settingsRestoreNewer;

  /// No description provided for @settingsRestoreSealed.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde chiffrée'**
  String get settingsRestoreSealed;

  /// No description provided for @settingsRestoreSealedText.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le mot de passe choisi pour chiffrer cette sauvegarde.'**
  String get settingsRestoreSealedText;

  /// No description provided for @settingsRestoreOpen.
  ///
  /// In fr, this message translates to:
  /// **'Déchiffrer'**
  String get settingsRestoreOpen;

  /// No description provided for @settingsWrongPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe incorrect.'**
  String get settingsWrongPassword;

  /// No description provided for @settingsRestored.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde restaurée'**
  String get settingsRestored;

  /// No description provided for @settingsAppLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue de l’application'**
  String get settingsAppLanguage;

  /// Named in itself, whatever the language
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get settingsFrench;

  /// No description provided for @settingsRegional.
  ///
  /// In fr, this message translates to:
  /// **'Formats régionaux'**
  String get settingsRegional;

  /// No description provided for @settingsRegionalNote.
  ///
  /// In fr, this message translates to:
  /// **'Montants et calendriers, dans toute l’application.'**
  String get settingsRegionalNote;

  /// No description provided for @settingsAddAria.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter : {name}'**
  String settingsAddAria(String name);

  /// No description provided for @settingsNewGroup.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau groupe'**
  String get settingsNewGroup;

  /// No description provided for @settingsNewCategory.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get settingsNewCategory;

  /// No description provided for @settingsGroupName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du groupe'**
  String get settingsGroupName;

  /// No description provided for @settingsFirstGroup.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par un groupe, par exemple « Charges fixes », puis ajoutez-y vos catégories.'**
  String get settingsFirstGroup;

  /// No description provided for @settingsDragTouch.
  ///
  /// In fr, this message translates to:
  /// **'Maintenez une poignée et faites glisser pour réordonner.'**
  String get settingsDragTouch;

  /// No description provided for @settingsDragPointer.
  ///
  /// In fr, this message translates to:
  /// **'Faites glisser une poignée pour réordonner. Cliquez sur un nom pour le renommer.'**
  String get settingsDragPointer;

  /// No description provided for @settingsEmptyGroup.
  ///
  /// In fr, this message translates to:
  /// **'Aucune catégorie dans ce groupe pour l’instant.'**
  String get settingsEmptyGroup;

  /// No description provided for @settingsAddIn.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une catégorie dans {group}'**
  String settingsAddIn(String group);

  /// No description provided for @settingsMoveAria.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer {category} dans un autre groupe'**
  String settingsMoveAria(String category);

  /// No description provided for @settingsMoveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer {category}'**
  String settingsMoveTitle(String category);

  /// No description provided for @settingsHideAria.
  ///
  /// In fr, this message translates to:
  /// **'Masquer {category}'**
  String settingsHideAria(String category);

  /// No description provided for @settingsDeleteAria.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {name}'**
  String settingsDeleteAria(String name);

  /// No description provided for @settingsDeleteGroupAria.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le groupe {group}'**
  String settingsDeleteGroupAria(String group);

  /// No description provided for @settingsReorderAria.
  ///
  /// In fr, this message translates to:
  /// **'Réordonner {name}'**
  String settingsReorderAria(String name);

  /// No description provided for @settingsHidden.
  ///
  /// In fr, this message translates to:
  /// **'Masquées'**
  String get settingsHidden;

  /// No description provided for @settingsShowAria.
  ///
  /// In fr, this message translates to:
  /// **'Afficher {category}'**
  String settingsShowAria(String category);

  /// No description provided for @settingsHiddenNote.
  ///
  /// In fr, this message translates to:
  /// **'Les catégories masquées gardent leur historique et n’apparaissent plus dans le budget ni dans les listes de choix.'**
  String get settingsHiddenNote;

  /// No description provided for @settingsDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {name} ?'**
  String settingsDeleteTitle(String name);

  /// No description provided for @settingsDeleteCategoryText.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui lui est attribué revient dans « Reste à attribuer ». Ses opérations restent sur leurs comptes, sans catégorie.'**
  String get settingsDeleteCategoryText;

  /// No description provided for @settingsDeleteGroupText.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Ce groupe ne contient aucune catégorie.} one{Sa catégorie est supprimée avec lui. Ce qui lui est attribué revient dans « Reste à attribuer ».} other{Ses {count} catégories sont supprimées avec lui. Ce qui leur est attribué revient dans « Reste à attribuer ».}}'**
  String settingsDeleteGroupText(int count);

  /// No description provided for @settingsMergeCount.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner {count} tiers'**
  String settingsMergeCount(int count);

  /// No description provided for @settingsNoMatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucun tiers ne correspond à cette recherche.'**
  String get settingsNoMatch;

  /// No description provided for @settingsClearSearch.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get settingsClearSearch;

  /// No description provided for @settingsNoPayees.
  ///
  /// In fr, this message translates to:
  /// **'Aucun tiers pour l’instant : ils viennent des opérations que vous saisissez ou importez.'**
  String get settingsNoPayees;

  /// No description provided for @settingsRulesNote.
  ///
  /// In fr, this message translates to:
  /// **'Une règle reconnaît une ligne bancaire dès son arrivée : elle la classe, et lui donne le nom du tiers si vous l’avez renommé. La ligne reste à valider de votre côté.'**
  String get settingsRulesNote;

  /// No description provided for @settingsNoDefault.
  ///
  /// In fr, this message translates to:
  /// **'Sans catégorie par défaut'**
  String get settingsNoDefault;

  /// No description provided for @settingsNoRule.
  ///
  /// In fr, this message translates to:
  /// **'sans règle'**
  String get settingsNoRule;

  /// No description provided for @settingsRulesCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} règle} other{{count} règles}}'**
  String settingsRulesCount(int count);

  /// No description provided for @settingsRuleOn.
  ///
  /// In fr, this message translates to:
  /// **'sur {account}'**
  String settingsRuleOn(String account);

  /// No description provided for @settingsNoRules.
  ///
  /// In fr, this message translates to:
  /// **'Aucune règle : rien ne reconnaît encore les lignes de ce tiers.'**
  String get settingsNoRules;

  /// No description provided for @settingsAddRule.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une règle'**
  String get settingsAddRule;

  /// No description provided for @settingsEditRule.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la règle {rule}'**
  String settingsEditRule(String rule);

  /// No description provided for @settingsNewRule.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle règle'**
  String get settingsNewRule;

  /// No description provided for @settingsChangeRule.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la règle'**
  String get settingsChangeRule;

  /// No description provided for @settingsRuleWhen.
  ///
  /// In fr, this message translates to:
  /// **'Quand le libellé bancaire'**
  String get settingsRuleWhen;

  /// No description provided for @settingsRulePattern.
  ///
  /// In fr, this message translates to:
  /// **'Texte'**
  String get settingsRulePattern;

  /// No description provided for @settingsRuleExpression.
  ///
  /// In fr, this message translates to:
  /// **'Expression régulière'**
  String get settingsRuleExpression;

  /// No description provided for @settingsPatternHint.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple CARREFOUR'**
  String get settingsPatternHint;

  /// No description provided for @settingsExpressionHint.
  ///
  /// In fr, this message translates to:
  /// **'Par exemple ^CB CARREFOUR'**
  String get settingsExpressionHint;

  /// No description provided for @settingsBadExpression.
  ///
  /// In fr, this message translates to:
  /// **'Cette expression n’est pas valide.'**
  String get settingsBadExpression;

  /// No description provided for @settingsRuleAccount.
  ///
  /// In fr, this message translates to:
  /// **'Sur le compte'**
  String get settingsRuleAccount;

  /// No description provided for @settingsRuleMin.
  ///
  /// In fr, this message translates to:
  /// **'Montant d’au moins'**
  String get settingsRuleMin;

  /// No description provided for @settingsRuleMax.
  ///
  /// In fr, this message translates to:
  /// **'Et d’au plus'**
  String get settingsRuleMax;

  /// No description provided for @settingsOptional.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif'**
  String get settingsOptional;

  /// No description provided for @settingsAmountNote.
  ///
  /// In fr, this message translates to:
  /// **'Le montant se compare sans son signe : 100 vaut pour une dépense comme pour une rentrée.'**
  String get settingsAmountNote;

  /// No description provided for @settingsBadBounds.
  ///
  /// In fr, this message translates to:
  /// **'Le minimum dépasse le maximum.'**
  String get settingsBadBounds;

  /// No description provided for @settingsBadAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant illisible.'**
  String get settingsBadAmount;

  /// No description provided for @settingsRuleCatches.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{N’attrape encore aucune ligne bancaire du budget.} one{Attrape {count} ligne bancaire du budget, par exemple :} other{Attrape {count} lignes bancaires du budget, par exemple :}}'**
  String settingsRuleCatches(int count);

  /// No description provided for @settingsDeleteRule.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la règle'**
  String get settingsDeleteRule;

  /// No description provided for @settingsOpsShort.
  ///
  /// In fr, this message translates to:
  /// **'{count} op.'**
  String settingsOpsShort(int count);

  /// No description provided for @settingsOps.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération} other{{count} opérations}}'**
  String settingsOps(int count);

  /// No description provided for @settingsAutoCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorisation automatique'**
  String get settingsAutoCategory;

  /// No description provided for @settingsFileUnder.
  ///
  /// In fr, this message translates to:
  /// **'Alors classer dans'**
  String get settingsFileUnder;

  /// No description provided for @settingsSuggest.
  ///
  /// In fr, this message translates to:
  /// **'Proposer ce tiers à la saisie'**
  String get settingsSuggest;

  /// No description provided for @settingsSuggestDesc.
  ///
  /// In fr, this message translates to:
  /// **'Suggéré quand vous saisissez une nouvelle opération.'**
  String get settingsSuggestDesc;

  /// No description provided for @settingsMergeWith.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner avec un autre tiers'**
  String get settingsMergeWith;

  /// No description provided for @settingsMergeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fusionner « {name} » avec…'**
  String settingsMergeTitle(String name);

  /// No description provided for @settingsMergeText.
  ///
  /// In fr, this message translates to:
  /// **'Ses opérations et sa règle passent au tiers que vous choisissez.'**
  String get settingsMergeText;

  /// No description provided for @settingsMergeManyText.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le nom à garder. Les autres disparaissent et leurs opérations sont regroupées.'**
  String get settingsMergeManyText;

  /// No description provided for @settingsDeletePayeeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} » ?'**
  String settingsDeletePayeeTitle(String name);

  /// No description provided for @settingsDeletePayeeText.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération ne porte ce tiers : il disparaît avec ses réglages.} one{Son opération garde son montant et sa catégorie, mais perd le tiers et sa règle.} other{Ses opérations ({count}) gardent leur montant et leur catégorie, mais perdent le tiers et sa règle.}}'**
  String settingsDeletePayeeText(int count);

  /// No description provided for @settingsRuleReason.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie issue de votre règle'**
  String get settingsRuleReason;

  /// No description provided for @settingsAppearance.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get settingsTheme;

  /// No description provided for @settingsThemeDesc.
  ///
  /// In fr, this message translates to:
  /// **'Système suit le thème de l’appareil.'**
  String get settingsThemeDesc;

  /// No description provided for @settingsAccent.
  ///
  /// In fr, this message translates to:
  /// **'Couleur d’accent'**
  String get settingsAccent;

  /// No description provided for @settingsAccentDesc.
  ///
  /// In fr, this message translates to:
  /// **'Boutons, liens et sélections. Les couleurs de statut ne changent pas.'**
  String get settingsAccentDesc;

  /// No description provided for @settingsTextSize.
  ///
  /// In fr, this message translates to:
  /// **'Taille du texte'**
  String get settingsTextSize;

  /// No description provided for @settingsDensity.
  ///
  /// In fr, this message translates to:
  /// **'Densité'**
  String get settingsDensity;

  /// No description provided for @settingsDensityDesc.
  ///
  /// In fr, this message translates to:
  /// **'Le mode compact affiche plus de lignes sur un grand écran.'**
  String get settingsDensityDesc;

  /// No description provided for @settingsHideDefault.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les montants par défaut'**
  String get settingsHideDefault;

  /// No description provided for @settingsHideDefaultDesc.
  ///
  /// In fr, this message translates to:
  /// **'Les chiffres restent floutés tant que vous n’appuyez pas sur l’œil.'**
  String get settingsHideDefaultDesc;

  /// No description provided for @settingsBars.
  ///
  /// In fr, this message translates to:
  /// **'Barres de progression dans le budget'**
  String get settingsBars;

  /// No description provided for @settingsBarsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Montrent où en est chaque catégorie.'**
  String get settingsBarsDesc;

  /// No description provided for @settingsStartup.
  ///
  /// In fr, this message translates to:
  /// **'Démarrage'**
  String get settingsStartup;

  /// No description provided for @settingsStartScreen.
  ///
  /// In fr, this message translates to:
  /// **'Écran d’accueil'**
  String get settingsStartScreen;

  /// No description provided for @settingsLocking.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage'**
  String get settingsLocking;

  /// No description provided for @settingsLock.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller par code'**
  String get settingsLock;

  /// No description provided for @settingsLockDesc.
  ///
  /// In fr, this message translates to:
  /// **'Demande votre code avant d’afficher le moindre montant.'**
  String get settingsLockDesc;

  /// No description provided for @settingsBiometrics.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller par biométrie'**
  String get settingsBiometrics;

  /// No description provided for @settingsLockBiometrics.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller par biométrie'**
  String get settingsLockBiometrics;

  /// No description provided for @settingsLockBiometricsCode.
  ///
  /// In fr, this message translates to:
  /// **'Empreinte ou visage d’abord, puis votre code en cas d’échec.'**
  String get settingsLockBiometricsCode;

  /// No description provided for @settingsLockBiometricsAlone.
  ///
  /// In fr, this message translates to:
  /// **'Empreinte ou visage, sans code à retenir. En cas d’échec, le code de votre appareil.'**
  String get settingsLockBiometricsAlone;

  /// No description provided for @settingsBiometricsReason.
  ///
  /// In fr, this message translates to:
  /// **'Pour ouvrir votre budget.'**
  String get settingsBiometricsReason;

  /// No description provided for @settingsBiometricsHint.
  ///
  /// In fr, this message translates to:
  /// **'Empreinte ou visage'**
  String get settingsBiometricsHint;

  /// No description provided for @settingsBiometricsFailed.
  ///
  /// In fr, this message translates to:
  /// **'Biométrie non reconnue : rien n’a changé'**
  String get settingsBiometricsFailed;

  /// No description provided for @settingsUseCode.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser le code'**
  String get settingsUseCode;

  /// No description provided for @settingsLockAfter.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller après'**
  String get settingsLockAfter;

  /// No description provided for @settingsLockAfterDesc.
  ///
  /// In fr, this message translates to:
  /// **'Le temps passé hors de l’application.'**
  String get settingsLockAfterDesc;

  /// No description provided for @settingsHideInSwitcher.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le contenu dans le sélecteur d’applications'**
  String get settingsHideInSwitcher;

  /// No description provided for @settingsSetCode.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un code'**
  String get settingsSetCode;

  /// No description provided for @settingsSetCodeText.
  ///
  /// In fr, this message translates to:
  /// **'De 4 à 8 chiffres. Sans lui, plus moyen d’ouvrir l’application : gardez-le en tête.'**
  String get settingsSetCodeText;

  /// No description provided for @settingsCode.
  ///
  /// In fr, this message translates to:
  /// **'Code'**
  String get settingsCode;

  /// No description provided for @settingsCodeAgain.
  ///
  /// In fr, this message translates to:
  /// **'Le même code, encore'**
  String get settingsCodeAgain;

  /// No description provided for @settingsCodeShort.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 4 chiffres.'**
  String get settingsCodeShort;

  /// No description provided for @settingsCodeDiffers.
  ///
  /// In fr, this message translates to:
  /// **'Les deux codes diffèrent.'**
  String get settingsCodeDiffers;

  /// No description provided for @settingsCodeSave.
  ///
  /// In fr, this message translates to:
  /// **'Verrouiller avec ce code'**
  String get settingsCodeSave;

  /// No description provided for @settingsRemoveCode.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le code'**
  String get settingsRemoveCode;

  /// No description provided for @settingsRemoveCodeText.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre code pour le retirer.'**
  String get settingsRemoveCodeText;

  /// No description provided for @settingsWrongCode.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect.'**
  String get settingsWrongCode;

  /// No description provided for @settingsLocked.
  ///
  /// In fr, this message translates to:
  /// **'Pécule est verrouillé'**
  String get settingsLocked;

  /// No description provided for @settingsLockedText.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre code pour continuer.'**
  String get settingsLockedText;

  /// No description provided for @settingsLockedDevice.
  ///
  /// In fr, this message translates to:
  /// **'Avec votre empreinte, votre visage ou le code de votre appareil.'**
  String get settingsLockedDevice;

  /// No description provided for @settingsLockedRefused.
  ///
  /// In fr, this message translates to:
  /// **'Pécule n’a pas pu vous reconnaître. Si votre appareil n’a plus de verrouillage d’écran, remettez-en un pour ouvrir votre budget.'**
  String get settingsLockedRefused;

  /// No description provided for @settingsUnlock.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouiller'**
  String get settingsUnlock;

  /// No description provided for @settingsEncryption.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrement'**
  String get settingsEncryption;

  /// No description provided for @settingsEncryptionNote.
  ///
  /// In fr, this message translates to:
  /// **'Sans compte ni serveur, la sécurité tient à vos appareils.'**
  String get settingsEncryptionNote;

  /// No description provided for @settingsEncryptBackups.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrer les sauvegardes'**
  String get settingsEncryptBackups;

  /// No description provided for @settingsEncryptBackupsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Les fichiers de sauvegarde sont illisibles sans leur mot de passe. L’export des opérations en CSV, lui, n’est jamais chiffré.'**
  String get settingsEncryptBackupsDesc;

  /// No description provided for @settingsBackupPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe de sauvegarde'**
  String get settingsBackupPassword;

  /// No description provided for @settingsBackupPasswordDesc.
  ///
  /// In fr, this message translates to:
  /// **'Le changer ne vaut que pour les prochaines sauvegardes : les précédentes gardent le leur.'**
  String get settingsBackupPasswordDesc;

  /// No description provided for @settingsBackupPasswordCta.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get settingsBackupPasswordCta;

  /// No description provided for @settingsSetPassword.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un mot de passe'**
  String get settingsSetPassword;

  /// No description provided for @settingsSetPasswordText.
  ///
  /// In fr, this message translates to:
  /// **'Il sera demandé pour restaurer une sauvegarde. Personne ne peut le retrouver : si vous le perdez, les fichiers chiffrés avec lui sont illisibles pour toujours. Les sauvegardes déjà enregistrées restent comme elles sont.'**
  String get settingsSetPasswordText;

  /// No description provided for @settingsPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get settingsPassword;

  /// No description provided for @settingsPasswordAgain.
  ///
  /// In fr, this message translates to:
  /// **'Le même mot de passe, encore'**
  String get settingsPasswordAgain;

  /// No description provided for @settingsPasswordShort.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères.'**
  String get settingsPasswordShort;

  /// No description provided for @settingsPasswordDiffers.
  ///
  /// In fr, this message translates to:
  /// **'Les deux mots de passe diffèrent.'**
  String get settingsPasswordDiffers;

  /// No description provided for @settingsPasswordSave.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrer avec ce mot de passe'**
  String get settingsPasswordSave;

  /// No description provided for @settingsStopEncrypting.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus chiffrer les sauvegardes ?'**
  String get settingsStopEncrypting;

  /// No description provided for @settingsStopEncryptingText.
  ///
  /// In fr, this message translates to:
  /// **'Les prochaines sauvegardes seront lisibles par qui ouvre le fichier. Celles déjà chiffrées demanderont toujours leur mot de passe.'**
  String get settingsStopEncryptingText;

  /// No description provided for @settingsStopEncryptingConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus chiffrer'**
  String get settingsStopEncryptingConfirm;

  /// No description provided for @settingsYnab.
  ///
  /// In fr, this message translates to:
  /// **'Budget YNAB'**
  String get settingsYnab;

  /// No description provided for @settingsYnabDesc.
  ///
  /// In fr, this message translates to:
  /// **'Comptes, catégories, attributions et historique, avec contrôle des soldes.'**
  String get settingsYnabDesc;

  /// No description provided for @settingsYnabCta.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get settingsYnabCta;

  /// No description provided for @settingsBankFile.
  ///
  /// In fr, this message translates to:
  /// **'Fichier bancaire'**
  String get settingsBankFile;

  /// No description provided for @settingsExportCsv.
  ///
  /// In fr, this message translates to:
  /// **'Opérations en CSV'**
  String get settingsExportCsv;

  /// No description provided for @settingsExportCsvDesc.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les opérations, une par ligne.'**
  String get settingsExportCsvDesc;

  /// No description provided for @settingsExportJson.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde complète en JSON'**
  String get settingsExportJson;

  /// No description provided for @settingsExportJsonDesc.
  ///
  /// In fr, this message translates to:
  /// **'Comptes, catégories, objectifs, règles et historique.'**
  String get settingsExportJsonDesc;

  /// No description provided for @settingsExportJsonSealed.
  ///
  /// In fr, this message translates to:
  /// **'Comptes, catégories, objectifs, règles et historique. Chiffrée avec votre mot de passe de sauvegarde.'**
  String get settingsExportJsonSealed;

  /// No description provided for @settingsExported.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré : {file}'**
  String settingsExported(String file);

  /// No description provided for @settingsDanger.
  ///
  /// In fr, this message translates to:
  /// **'Zone sensible'**
  String get settingsDanger;

  /// No description provided for @settingsDeleteBudget.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce budget'**
  String get settingsDeleteBudget;

  /// No description provided for @settingsDeleteBudgetDesc.
  ///
  /// In fr, this message translates to:
  /// **'Efface ses comptes, catégories et opérations de cet appareil.'**
  String get settingsDeleteBudgetDesc;

  /// No description provided for @settingsDeleteBudgetCta.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer…'**
  String get settingsDeleteBudgetCta;

  /// No description provided for @settingsDeleteBudgetText.
  ///
  /// In fr, this message translates to:
  /// **'Ses comptes, catégories et opérations sont effacés de cet appareil, avec l’historique qui permet d’annuler. Vos fichiers de sauvegarde ne sont pas touchés. L’application Enable Banking et l’accès accordé à vos banques restent sur cet appareil, pour un autre budget. Cette action est définitive.'**
  String get settingsDeleteBudgetText;

  /// No description provided for @settingsDeleteBudgetDevices.
  ///
  /// In fr, this message translates to:
  /// **'Vos autres appareils gardent le budget ; celui-ci ne se synchronise plus avec eux.'**
  String get settingsDeleteBudgetDevices;

  /// No description provided for @settingsDeleteBudgetField.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom du budget pour confirmer'**
  String get settingsDeleteBudgetField;

  /// No description provided for @settingsDeleteBudgetConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le budget'**
  String get settingsDeleteBudgetConfirm;

  /// No description provided for @settingsYes.
  ///
  /// In fr, this message translates to:
  /// **'oui'**
  String get settingsYes;

  /// No description provided for @settingsNo.
  ///
  /// In fr, this message translates to:
  /// **'non'**
  String get settingsNo;

  /// No description provided for @settingsVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsSource.
  ///
  /// In fr, this message translates to:
  /// **'Code source'**
  String get settingsSource;

  /// No description provided for @settingsSourceDesc.
  ///
  /// In fr, this message translates to:
  /// **'Signalements et contributions bienvenus.'**
  String get settingsSourceDesc;

  /// No description provided for @settingsReleases.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelles versions'**
  String get settingsReleases;

  /// No description provided for @settingsReleasesDesc.
  ///
  /// In fr, this message translates to:
  /// **'Chaque version publiée, avec ce qui change.'**
  String get settingsReleasesDesc;

  /// Opens a link
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get settingsOpenLink;

  /// No description provided for @settingsLinkCopied.
  ///
  /// In fr, this message translates to:
  /// **'Rien n’a pu ouvrir ce lien : il est copié'**
  String get settingsLinkCopied;

  /// No description provided for @settingsEditValue.
  ///
  /// In fr, this message translates to:
  /// **'{label} : {value}. Modifier'**
  String settingsEditValue(String label, String value);

  /// No description provided for @settingsMonthStartPayday.
  ///
  /// In fr, this message translates to:
  /// **'Jour de paie'**
  String get settingsMonthStartPayday;

  /// No description provided for @settingsYourPayday.
  ///
  /// In fr, this message translates to:
  /// **'Votre jour de paie'**
  String get settingsYourPayday;

  /// No description provided for @settingsStartDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour de début'**
  String get settingsStartDay;

  /// No description provided for @settingsPeriodSentence.
  ///
  /// In fr, this message translates to:
  /// **'Le mois de {month} ira du {first} au {last}.'**
  String settingsPeriodSentence(String month, String first, String last);

  /// No description provided for @settingsNothingScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Rien de planifié'**
  String get settingsNothingScheduled;

  /// No description provided for @settingsNextScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine : {payee} le {date}'**
  String settingsNextScheduled(String payee, String date);

  /// Stands for the payee when there is none
  ///
  /// In fr, this message translates to:
  /// **'une opération'**
  String get settingsATransaction;

  /// No description provided for @settingsBackupToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui à {time}'**
  String settingsBackupToday(String time);

  /// No description provided for @settingsBackupOn.
  ///
  /// In fr, this message translates to:
  /// **'Le {date} à {time}'**
  String settingsBackupOn(String date, String time);

  /// No description provided for @settingsThemeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get settingsThemeDark;

  /// No description provided for @settingsTextSmall.
  ///
  /// In fr, this message translates to:
  /// **'Petite'**
  String get settingsTextSmall;

  /// No description provided for @settingsTextNormal.
  ///
  /// In fr, this message translates to:
  /// **'Normale'**
  String get settingsTextNormal;

  /// No description provided for @settingsTextLarge.
  ///
  /// In fr, this message translates to:
  /// **'Grande'**
  String get settingsTextLarge;

  /// No description provided for @settingsDensityComfortable.
  ///
  /// In fr, this message translates to:
  /// **'Confortable'**
  String get settingsDensityComfortable;

  /// No description provided for @settingsDensityCompact.
  ///
  /// In fr, this message translates to:
  /// **'Compacte'**
  String get settingsDensityCompact;

  /// No description provided for @settingsLockNow.
  ///
  /// In fr, this message translates to:
  /// **'Aussitôt'**
  String get settingsLockNow;

  /// No description provided for @settingsMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{count} min'**
  String settingsMinutes(int count);

  /// No description provided for @settingsSwitcherBlank.
  ///
  /// In fr, this message translates to:
  /// **'L’aperçu de Pécule y reste vide.'**
  String get settingsSwitcherBlank;

  /// No description provided for @settingsSwitcherScreenshots.
  ///
  /// In fr, this message translates to:
  /// **'Sur cet appareil, cela empêche aussi de faire des captures d’écran dans Pécule.'**
  String get settingsSwitcherScreenshots;

  /// In settingsRuleText, or in a list
  ///
  /// In fr, this message translates to:
  /// **'contient'**
  String get settingsRuleContains;

  /// No description provided for @settingsRuleStartsWith.
  ///
  /// In fr, this message translates to:
  /// **'commence par'**
  String get settingsRuleStartsWith;

  /// No description provided for @settingsRuleEndsWith.
  ///
  /// In fr, this message translates to:
  /// **'finit par'**
  String get settingsRuleEndsWith;

  /// No description provided for @settingsRuleEquals.
  ///
  /// In fr, this message translates to:
  /// **'est exactement'**
  String get settingsRuleEquals;

  /// No description provided for @settingsRuleRegex.
  ///
  /// In fr, this message translates to:
  /// **'correspond à l’expression'**
  String get settingsRuleRegex;

  /// No description provided for @settingsRuleText.
  ///
  /// In fr, this message translates to:
  /// **'libellé {kind} « {pattern} »'**
  String settingsRuleText(String kind, String pattern);

  /// No description provided for @settingsAmountBetween.
  ///
  /// In fr, this message translates to:
  /// **'montant de {min} à {max}'**
  String settingsAmountBetween(String min, String max);

  /// No description provided for @settingsAmountFrom.
  ///
  /// In fr, this message translates to:
  /// **'montant d’au moins {min}'**
  String settingsAmountFrom(String min);

  /// No description provided for @settingsAmountUpTo.
  ///
  /// In fr, this message translates to:
  /// **'montant d’au plus {max}'**
  String settingsAmountUpTo(String max);

  /// No description provided for @settingsSystemLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue du système'**
  String get settingsSystemLanguage;

  /// Named in itself, whatever the language
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get settingsEnglish;

  /// No description provided for @settingsLanguageSummary.
  ///
  /// In fr, this message translates to:
  /// **'Français · formats régionaux'**
  String get settingsLanguageSummary;

  /// The day of the month from dateDayOfMonth
  ///
  /// In fr, this message translates to:
  /// **'Le {day}'**
  String settingsDayOption(String day);

  /// No description provided for @settingsAccentTeal.
  ///
  /// In fr, this message translates to:
  /// **'Sarcelle'**
  String get settingsAccentTeal;

  /// No description provided for @settingsAccentBlue.
  ///
  /// In fr, this message translates to:
  /// **'Bleu'**
  String get settingsAccentBlue;

  /// No description provided for @settingsAccentPurple.
  ///
  /// In fr, this message translates to:
  /// **'Violet'**
  String get settingsAccentPurple;

  /// No description provided for @settingsAccentTerracotta.
  ///
  /// In fr, this message translates to:
  /// **'Terracotta'**
  String get settingsAccentTerracotta;

  /// No description provided for @settingsAccentGraphite.
  ///
  /// In fr, this message translates to:
  /// **'Graphite'**
  String get settingsAccentGraphite;

  /// No description provided for @settingsRestoreFrom.
  ///
  /// In fr, this message translates to:
  /// **'De « {name} »'**
  String settingsRestoreFrom(String name);

  /// No description provided for @settingsRestoreFromDeleted.
  ///
  /// In fr, this message translates to:
  /// **'D’un budget supprimé'**
  String get settingsRestoreFromDeleted;

  /// No description provided for @settingsCsvFile.
  ///
  /// In fr, this message translates to:
  /// **'pecule-operations-{date}.csv'**
  String settingsCsvFile(String date);

  /// No description provided for @settingsJsonFile.
  ///
  /// In fr, this message translates to:
  /// **'pecule-sauvegarde-{date}.json'**
  String settingsJsonFile(String date);

  /// No description provided for @statsSimple.
  ///
  /// In fr, this message translates to:
  /// **'Vue simple'**
  String get statsSimple;

  /// No description provided for @statsAdvanced.
  ///
  /// In fr, this message translates to:
  /// **'Vue avancée'**
  String get statsAdvanced;

  /// No description provided for @statsDetail.
  ///
  /// In fr, this message translates to:
  /// **'Niveau de détail'**
  String get statsDetail;

  /// No description provided for @statsExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en CSV'**
  String get statsExport;

  /// No description provided for @statsExportView.
  ///
  /// In fr, this message translates to:
  /// **'Exporter cette vue en CSV'**
  String get statsExportView;

  /// No description provided for @statsSections.
  ///
  /// In fr, this message translates to:
  /// **'Rubriques'**
  String get statsSections;

  /// No description provided for @statsSection.
  ///
  /// In fr, this message translates to:
  /// **'Rubrique'**
  String get statsSection;

  /// No description provided for @statsFilters.
  ///
  /// In fr, this message translates to:
  /// **'Filtres'**
  String get statsFilters;

  /// No description provided for @statsGroups.
  ///
  /// In fr, this message translates to:
  /// **'Groupes'**
  String get statsGroups;

  /// No description provided for @statsAllCategoriesShort.
  ///
  /// In fr, this message translates to:
  /// **'Toutes catégories'**
  String get statsAllCategoriesShort;

  /// No description provided for @statsAllAccountsShort.
  ///
  /// In fr, this message translates to:
  /// **'Tous comptes'**
  String get statsAllAccountsShort;

  /// No description provided for @statsAllCategories.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les catégories'**
  String get statsAllCategories;

  /// No description provided for @statsQuarter.
  ///
  /// In fr, this message translates to:
  /// **'3 derniers mois'**
  String get statsQuarter;

  /// No description provided for @statsYear.
  ///
  /// In fr, this message translates to:
  /// **'Cette année'**
  String get statsYear;

  /// No description provided for @statsGroupBy.
  ///
  /// In fr, this message translates to:
  /// **'Regrouper par'**
  String get statsGroupBy;

  /// No description provided for @statsShowTable.
  ///
  /// In fr, this message translates to:
  /// **'Voir en tableau'**
  String get statsShowTable;

  /// No description provided for @statsShowChart.
  ///
  /// In fr, this message translates to:
  /// **'Voir le graphique'**
  String get statsShowChart;

  /// No description provided for @statsMore.
  ///
  /// In fr, this message translates to:
  /// **'Voir le détail'**
  String get statsMore;

  /// No description provided for @statsHypotheses.
  ///
  /// In fr, this message translates to:
  /// **'Hypothèses'**
  String get statsHypotheses;

  /// No description provided for @statsEstimate.
  ///
  /// In fr, this message translates to:
  /// **'Estimation'**
  String get statsEstimate;

  /// No description provided for @statsOthers.
  ///
  /// In fr, this message translates to:
  /// **'Autres'**
  String get statsOthers;

  /// No description provided for @statsTotal.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get statsTotal;

  /// No description provided for @statsFileSaved.
  ///
  /// In fr, this message translates to:
  /// **'{file} enregistré'**
  String statsFileSaved(String file);

  /// A file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'statistiques-{section}-{month}.csv'**
  String statsFile(String section, String month);

  /// No description provided for @statsIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get statsIncome;

  /// No description provided for @statsKept.
  ///
  /// In fr, this message translates to:
  /// **'Mis de côté'**
  String get statsKept;

  /// No description provided for @statsWhere.
  ///
  /// In fr, this message translates to:
  /// **'Où part l’argent ?'**
  String get statsWhere;

  /// No description provided for @statsPace.
  ///
  /// In fr, this message translates to:
  /// **'Rythme du mois'**
  String get statsPace;

  /// No description provided for @statsHeld.
  ///
  /// In fr, this message translates to:
  /// **'Budget tenu ?'**
  String get statsHeld;

  /// No description provided for @statsHabits.
  ///
  /// In fr, this message translates to:
  /// **'Vos habitudes'**
  String get statsHabits;

  /// No description provided for @statsFixedCharges.
  ///
  /// In fr, this message translates to:
  /// **'Charges fixes et abonnements'**
  String get statsFixedCharges;

  /// No description provided for @statsBuffer.
  ///
  /// In fr, this message translates to:
  /// **'Matelas'**
  String get statsBuffer;

  /// No description provided for @statsWorth.
  ///
  /// In fr, this message translates to:
  /// **'Patrimoine'**
  String get statsWorth;

  /// No description provided for @statsTopPayeesNow.
  ///
  /// In fr, this message translates to:
  /// **'Vos cinq premiers tiers ce mois-ci'**
  String get statsTopPayeesNow;

  /// No description provided for @statsNowSay.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez dépensé {spent} sur {income} de revenus.'**
  String statsNowSay(String spent, String income);

  /// No description provided for @statsNoComparison.
  ///
  /// In fr, this message translates to:
  /// **'Rien à comparer en {month}'**
  String statsNoComparison(String month);

  /// No description provided for @statsKeptShare.
  ///
  /// In fr, this message translates to:
  /// **'{share} de vos revenus, à ce jour'**
  String statsKeptShare(String share);

  /// No description provided for @statsTopShare.
  ///
  /// In fr, this message translates to:
  /// **'{name} est votre premier poste : {share} de vos dépenses.'**
  String statsTopShare(String name, String share);

  /// No description provided for @statsPaceAria.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses cumulées jour par jour : {now} au {day}, contre {before} en {month} à la même date'**
  String statsPaceAria(String day, String now, String before, String month);

  /// No description provided for @statsPaceAlone.
  ///
  /// In fr, this message translates to:
  /// **'Au {day}, vous avez dépensé {amount}. Le mois dernier servira de repère dès qu’il aura des dépenses.'**
  String statsPaceAlone(String day, String amount);

  /// No description provided for @statsTodayMark.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui : {amount}'**
  String statsTodayMark(String amount);

  /// No description provided for @statsAtDay.
  ///
  /// In fr, this message translates to:
  /// **'Au {day}'**
  String statsAtDay(String day);

  /// No description provided for @statsThisMonthLower.
  ///
  /// In fr, this message translates to:
  /// **'ce mois-ci'**
  String get statsThisMonthLower;

  /// No description provided for @statsSpentOf.
  ///
  /// In fr, this message translates to:
  /// **'{spent} sur {assigned}'**
  String statsSpentOf(String spent, String assigned);

  /// No description provided for @statsOverBy.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement de {amount} ({names})'**
  String statsOverBy(String amount, String names);

  /// No description provided for @statsWeekSay.
  ///
  /// In fr, this message translates to:
  /// **'Le {weekday} est votre jour le plus dépensier : {amount} en moyenne, hors charges fixes.'**
  String statsWeekSay(String weekday, String amount);

  /// No description provided for @statsNoWeek.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de dépenses au quotidien à comparer.'**
  String get statsNoWeek;

  /// No description provided for @statsWeekdayAria.
  ///
  /// In fr, this message translates to:
  /// **'{weekday} : {amount} en moyenne'**
  String statsWeekdayAria(String weekday, String amount);

  /// No description provided for @statsOnAverage.
  ///
  /// In fr, this message translates to:
  /// **'en moyenne'**
  String get statsOnAverage;

  /// No description provided for @statsFixedSay.
  ///
  /// In fr, this message translates to:
  /// **'{month} par mois, soit {year} par an.'**
  String statsFixedSay(String month, String year);

  /// No description provided for @statsNoFixed.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération récurrente planifiée.'**
  String get statsNoFixed;

  /// No description provided for @statsDays.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, one{{days} jour} other{{days} jours}}'**
  String statsDays(int days);

  /// No description provided for @statsNoBuffer.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore assez de dépenses pour mesurer votre avance.'**
  String get statsNoBuffer;

  /// No description provided for @statsSparkAria.
  ///
  /// In fr, this message translates to:
  /// **'Évolution sur {months, plural, =1{un mois} other{{months} mois}}, de {from} à {to}'**
  String statsSparkAria(int months, String from, String to);

  /// No description provided for @statsNoGoals.
  ///
  /// In fr, this message translates to:
  /// **'Aucun objectif d’épargne en cours.'**
  String get statsNoGoals;

  /// No description provided for @statsReachedIn.
  ///
  /// In fr, this message translates to:
  /// **'Au rythme actuel : atteint en {month}'**
  String statsReachedIn(String month);

  /// No description provided for @statsReached.
  ///
  /// In fr, this message translates to:
  /// **'Objectif atteint'**
  String get statsReached;

  /// No description provided for @statsNoRate.
  ///
  /// In fr, this message translates to:
  /// **'Rien de versé ces trois derniers mois'**
  String get statsNoRate;

  /// No description provided for @statsLateBy.
  ///
  /// In fr, this message translates to:
  /// **'{months, plural, one{{months} mois} other{{months} mois}} après l’échéance ({due})'**
  String statsLateBy(int months, String due);

  /// No description provided for @statsBreakdown.
  ///
  /// In fr, this message translates to:
  /// **'Répartition'**
  String get statsBreakdown;

  /// No description provided for @statsChanged.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui a changé'**
  String get statsChanged;

  /// No description provided for @statsShare.
  ///
  /// In fr, this message translates to:
  /// **'Part'**
  String get statsShare;

  /// No description provided for @statsMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get statsMonth;

  /// No description provided for @statsVersusAverage.
  ///
  /// In fr, this message translates to:
  /// **'/ moyenne'**
  String get statsVersusAverage;

  /// No description provided for @statsSpentLower.
  ///
  /// In fr, this message translates to:
  /// **'dépensés'**
  String get statsSpentLower;

  /// No description provided for @statsBreakdownSay.
  ///
  /// In fr, this message translates to:
  /// **'{total} dépensés · {period}. {top} en tête avec {share}.'**
  String statsBreakdownSay(
    String total,
    String period,
    String top,
    String share,
  );

  /// No description provided for @statsCloseFilter.
  ///
  /// In fr, this message translates to:
  /// **'Fermer le filtre'**
  String get statsCloseFilter;

  /// No description provided for @statsNoMatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense ne correspond à ces filtres.'**
  String get statsNoMatch;

  /// No description provided for @statsMonthsTitle.
  ///
  /// In fr, this message translates to:
  /// **'{count, select, 1{Ce mois-ci} 2{Deux derniers mois} 3{Trois derniers mois} 6{Six derniers mois} other{{count} derniers mois}}'**
  String statsMonthsTitle(String count);

  /// No description provided for @statsAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne {amount}'**
  String statsAverage(String amount);

  /// No description provided for @statsChangedSay.
  ///
  /// In fr, this message translates to:
  /// **'{name} est le poste qui s’écarte le plus de vos habitudes.'**
  String statsChangedSay(String name);

  /// No description provided for @statsNothingChanged.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne s’écarte nettement de vos habitudes ce mois-ci.'**
  String get statsNothingChanged;

  /// No description provided for @statsNoHistory.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de mois précédent pour comparer.'**
  String get statsNoHistory;

  /// No description provided for @statsUp.
  ///
  /// In fr, this message translates to:
  /// **'En hausse'**
  String get statsUp;

  /// No description provided for @statsDown.
  ///
  /// In fr, this message translates to:
  /// **'En baisse'**
  String get statsDown;

  /// No description provided for @statsUsual.
  ///
  /// In fr, this message translates to:
  /// **'D’habitude'**
  String get statsUsual;

  /// No description provided for @statsGap.
  ///
  /// In fr, this message translates to:
  /// **'Écart'**
  String get statsGap;

  /// No description provided for @statsIncomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Revenus et dépenses'**
  String get statsIncomeTitle;

  /// No description provided for @statsNoIncome.
  ///
  /// In fr, this message translates to:
  /// **'Aucun revenu ni aucune dépense sur la période.'**
  String get statsNoIncome;

  /// No description provided for @statsNoWorth.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte n’a encore de solde.'**
  String get statsNoWorth;

  /// No description provided for @statsIncomeSay.
  ///
  /// In fr, this message translates to:
  /// **'Sur la période, vous avez gardé {share} de vos revenus.'**
  String statsIncomeSay(String share);

  /// No description provided for @statsSaved.
  ///
  /// In fr, this message translates to:
  /// **'Épargné'**
  String get statsSaved;

  /// No description provided for @statsSavingRate.
  ///
  /// In fr, this message translates to:
  /// **'Taux d’épargne'**
  String get statsSavingRate;

  /// No description provided for @statsOfIncome.
  ///
  /// In fr, this message translates to:
  /// **'des revenus'**
  String get statsOfIncome;

  /// No description provided for @statsPerMonth.
  ///
  /// In fr, this message translates to:
  /// **'Par mois'**
  String get statsPerMonth;

  /// No description provided for @statsExpenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get statsExpenses;

  /// No description provided for @statsIncomeLower.
  ///
  /// In fr, this message translates to:
  /// **'revenus'**
  String get statsIncomeLower;

  /// No description provided for @statsExpensesLower.
  ///
  /// In fr, this message translates to:
  /// **'dépenses'**
  String get statsExpensesLower;

  /// No description provided for @statsSavedLower.
  ///
  /// In fr, this message translates to:
  /// **'épargné ({share})'**
  String statsSavedLower(String share);

  /// No description provided for @statsIncomeAria.
  ///
  /// In fr, this message translates to:
  /// **'{month} : revenus {income}, dépenses {spent}, épargné {saved}'**
  String statsIncomeAria(
    String month,
    String income,
    String spent,
    String saved,
  );

  /// No description provided for @statsWorthTitle.
  ///
  /// In fr, this message translates to:
  /// **'Actifs, dettes et patrimoine net'**
  String get statsWorthTitle;

  /// No description provided for @statsNet.
  ///
  /// In fr, this message translates to:
  /// **'Net'**
  String get statsNet;

  /// No description provided for @statsWorthAdvancedSay.
  ///
  /// In fr, this message translates to:
  /// **'Patrimoine net : {net}, soit {change} depuis {month}.'**
  String statsWorthAdvancedSay(String net, String change, String month);

  /// No description provided for @statsWorthAria.
  ///
  /// In fr, this message translates to:
  /// **'{month} : actifs {assets}, dettes {debts}, patrimoine net {net}'**
  String statsWorthAria(String month, String assets, String debts, String net);

  /// No description provided for @statsAccountShares.
  ///
  /// In fr, this message translates to:
  /// **'Part de chaque compte'**
  String get statsAccountShares;

  /// No description provided for @statsAccountsSay.
  ///
  /// In fr, this message translates to:
  /// **'Actifs : {assets}. Dettes : {debts}.'**
  String statsAccountsSay(String assets, String debts);

  /// No description provided for @statsEndOfMonth.
  ///
  /// In fr, this message translates to:
  /// **'Fin de mois'**
  String get statsEndOfMonth;

  /// No description provided for @statsRange.
  ///
  /// In fr, this message translates to:
  /// **'Fourchette'**
  String get statsRange;

  /// No description provided for @statsRangeLower.
  ///
  /// In fr, this message translates to:
  /// **'fourchette'**
  String get statsRangeLower;

  /// No description provided for @statsExpectedLower.
  ///
  /// In fr, this message translates to:
  /// **'attendu'**
  String get statsExpectedLower;

  /// No description provided for @statsSpentSingular.
  ///
  /// In fr, this message translates to:
  /// **'dépensé'**
  String get statsSpentSingular;

  /// No description provided for @statsAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Attribué {amount}'**
  String statsAssigned(String amount);

  /// No description provided for @statsEndAria.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses cumulées et estimation jusqu’au {day} : {expected} attendus, pour {assigned} attribués'**
  String statsEndAria(int day, String expected, String assigned);

  /// No description provided for @statsEstimateAt.
  ///
  /// In fr, this message translates to:
  /// **'Au {day} · estimation'**
  String statsEstimateAt(int day);

  /// No description provided for @statsBetween.
  ///
  /// In fr, this message translates to:
  /// **'{low} à {high}'**
  String statsBetween(String low, String high);

  /// No description provided for @statsAtRisk.
  ///
  /// In fr, this message translates to:
  /// **'Catégories qui risquent de dépasser'**
  String get statsAtRisk;

  /// No description provided for @statsAlreadyOver.
  ///
  /// In fr, this message translates to:
  /// **'Déjà dépassée'**
  String get statsAlreadyOver;

  /// No description provided for @statsWatch.
  ///
  /// In fr, this message translates to:
  /// **'À surveiller'**
  String get statsWatch;

  /// No description provided for @statsRunsOutOn.
  ///
  /// In fr, this message translates to:
  /// **'Le {day}'**
  String statsRunsOutOn(int day);

  /// No description provided for @statsLeftAt.
  ///
  /// In fr, this message translates to:
  /// **'Reste {left}, à {perDay} par jour'**
  String statsLeftAt(String left, String perDay);

  /// No description provided for @statsDailySpending.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses variables par jour'**
  String get statsDailySpending;

  /// No description provided for @statsDailySpendingLower.
  ///
  /// In fr, this message translates to:
  /// **'dépenses variables par jour'**
  String get statsDailySpendingLower;

  /// No description provided for @statsEndNote.
  ///
  /// In fr, this message translates to:
  /// **'Charges fixes déjà payées : {fixed}. Fourchette : ± 20 % sur les jours restants.'**
  String statsEndNote(String fixed);

  /// No description provided for @statsDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get statsDay;

  /// No description provided for @statsDecrease.
  ///
  /// In fr, this message translates to:
  /// **'Diminuer : {name}'**
  String statsDecrease(String name);

  /// No description provided for @statsIncrease.
  ///
  /// In fr, this message translates to:
  /// **'Augmenter : {name}'**
  String statsIncrease(String name);

  /// No description provided for @statsCash.
  ///
  /// In fr, this message translates to:
  /// **'Trésorerie sur 90 jours'**
  String get statsCash;

  /// No description provided for @statsCashSay.
  ///
  /// In fr, this message translates to:
  /// **'Solde de {account}, jour par jour. Point bas : {low} le {day}.'**
  String statsCashSay(String account, String low, String day);

  /// No description provided for @statsUnderAlert.
  ///
  /// In fr, this message translates to:
  /// **'Le solde passerait sous votre seuil d’alerte'**
  String get statsUnderAlert;

  /// No description provided for @statsAboveAlert.
  ///
  /// In fr, this message translates to:
  /// **'Le solde reste au-dessus de votre seuil d’alerte'**
  String get statsAboveAlert;

  /// No description provided for @statsAlert.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d’alerte'**
  String get statsAlert;

  /// No description provided for @statsAlertLower.
  ///
  /// In fr, this message translates to:
  /// **'seuil d’alerte'**
  String get statsAlertLower;

  /// No description provided for @statsLowPoint.
  ///
  /// In fr, this message translates to:
  /// **'Point bas'**
  String get statsLowPoint;

  /// No description provided for @statsLowPointLower.
  ///
  /// In fr, this message translates to:
  /// **' · point bas'**
  String get statsLowPointLower;

  /// No description provided for @statsBalanceLower.
  ///
  /// In fr, this message translates to:
  /// **'solde'**
  String get statsBalanceLower;

  /// No description provided for @statsExpectedBalance.
  ///
  /// In fr, this message translates to:
  /// **'solde estimé'**
  String get statsExpectedBalance;

  /// No description provided for @statsExpectedBalanceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Solde estimé'**
  String get statsExpectedBalanceTitle;

  /// No description provided for @statsAlertAt.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d’alerte {amount}'**
  String statsAlertAt(String amount);

  /// No description provided for @statsOn.
  ///
  /// In fr, this message translates to:
  /// **'Le {day}'**
  String statsOn(String day);

  /// No description provided for @statsCashAria.
  ///
  /// In fr, this message translates to:
  /// **'Solde estimé de {account} sur 90 jours, point bas {low} le {day}'**
  String statsCashAria(String account, String low, String day);

  /// No description provided for @statsNoCash.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte de liquidités à projeter.'**
  String get statsNoCash;

  /// No description provided for @statsMovement.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement'**
  String get statsMovement;

  /// No description provided for @statsGoalsDateSay.
  ///
  /// In fr, this message translates to:
  /// **'Date d’arrivée de chaque objectif au versement mensuel actuel.'**
  String get statsGoalsDateSay;

  /// No description provided for @statsGoalsStatus.
  ///
  /// In fr, this message translates to:
  /// **'{late, plural, =0{Tous vos objectifs sont dans les temps} one{{late} objectif arriverait après son échéance} other{{late} objectifs arriveraient après leur échéance}}'**
  String statsGoalsStatus(int late);

  /// No description provided for @statsGoalReached.
  ///
  /// In fr, this message translates to:
  /// **'Atteint'**
  String get statsGoalReached;

  /// No description provided for @statsNever.
  ///
  /// In fr, this message translates to:
  /// **'Pas à ce rythme'**
  String get statsNever;

  /// No description provided for @statsMonthsLate.
  ///
  /// In fr, this message translates to:
  /// **'{months, plural, one{{months} mois} other{{months} mois}} après l’échéance'**
  String statsMonthsLate(int months);

  /// No description provided for @statsOnTime.
  ///
  /// In fr, this message translates to:
  /// **'Dans les temps'**
  String get statsOnTime;

  /// No description provided for @statsWhatIf.
  ///
  /// In fr, this message translates to:
  /// **'Et si j’ajoutais, par mois et par objectif ?'**
  String get statsWhatIf;

  /// No description provided for @statsWhatIfLower.
  ///
  /// In fr, this message translates to:
  /// **'versement supplémentaire'**
  String get statsWhatIfLower;

  /// No description provided for @statsRateNote.
  ///
  /// In fr, this message translates to:
  /// **'Versement actuel : moyenne des trois derniers mois.'**
  String get statsRateNote;

  /// No description provided for @statsReachedOn.
  ///
  /// In fr, this message translates to:
  /// **'Atteint en'**
  String get statsReachedOn;

  /// No description provided for @statsLeft.
  ///
  /// In fr, this message translates to:
  /// **'Reste'**
  String get statsLeft;

  /// No description provided for @statsBufferAhead.
  ///
  /// In fr, this message translates to:
  /// **'Matelas dans six mois'**
  String get statsBufferAhead;

  /// No description provided for @statsBufferAheadSay.
  ///
  /// In fr, this message translates to:
  /// **'Contre {days} aujourd’hui, si vous continuez à épargner au même rythme.'**
  String statsBufferAheadSay(String days);

  /// No description provided for @statsBufferAria.
  ///
  /// In fr, this message translates to:
  /// **'Matelas : {now} aujourd’hui, {later} estimés dans six mois'**
  String statsBufferAria(String now, String later);

  /// No description provided for @statsNetSaving.
  ///
  /// In fr, this message translates to:
  /// **'Épargne nette par mois'**
  String get statsNetSaving;

  /// No description provided for @statsNetSavingLower.
  ///
  /// In fr, this message translates to:
  /// **'épargne nette par mois'**
  String get statsNetSavingLower;

  /// No description provided for @statsExpectedPlural.
  ///
  /// In fr, this message translates to:
  /// **'attendus'**
  String get statsExpectedPlural;

  /// No description provided for @statsWorthAhead.
  ///
  /// In fr, this message translates to:
  /// **'Patrimoine à douze mois'**
  String get statsWorthAhead;

  /// No description provided for @statsSeen.
  ///
  /// In fr, this message translates to:
  /// **'Constaté'**
  String get statsSeen;

  /// No description provided for @statsSeenLower.
  ///
  /// In fr, this message translates to:
  /// **'constaté'**
  String get statsSeenLower;

  /// No description provided for @statsWorthAheadAria.
  ///
  /// In fr, this message translates to:
  /// **'Patrimoine net constaté puis estimé sur douze mois : {expected} attendus'**
  String statsWorthAheadAria(String expected);

  /// No description provided for @statsRepay.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement des prêts par mois'**
  String get statsRepay;

  /// No description provided for @statsRepayLower.
  ///
  /// In fr, this message translates to:
  /// **'remboursement des prêts'**
  String get statsRepayLower;

  /// No description provided for @statsWorthNote.
  ///
  /// In fr, this message translates to:
  /// **'Épargne nette : moyenne des derniers mois. Fourchette : ± 30 %.'**
  String get statsWorthNote;

  /// No description provided for @statsHeat.
  ///
  /// In fr, this message translates to:
  /// **'Le mois, jour par jour'**
  String get statsHeat;

  /// No description provided for @statsHeatSay.
  ///
  /// In fr, this message translates to:
  /// **'Jour le plus chargé : le {day} ({amount}). {empty, plural, one{{empty} jour} other{{empty} jours}} sans dépense.'**
  String statsHeatSay(String day, String amount, int empty);

  /// No description provided for @statsHeatEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense ce mois-ci pour l’instant.'**
  String get statsHeatEmpty;

  /// No description provided for @statsByWeekday.
  ///
  /// In fr, this message translates to:
  /// **'Selon le jour de la semaine'**
  String get statsByWeekday;

  /// No description provided for @statsAverageColumn.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne'**
  String get statsAverageColumn;

  /// No description provided for @statsPayeesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vos premiers tiers'**
  String get statsPayeesTitle;

  /// No description provided for @statsPayeesSay.
  ///
  /// In fr, this message translates to:
  /// **'Sur six mois : nombre d’opérations, total et panier moyen.'**
  String get statsPayeesSay;

  /// No description provided for @statsCount.
  ///
  /// In fr, this message translates to:
  /// **'Nombre'**
  String get statsCount;

  /// No description provided for @statsBasket.
  ///
  /// In fr, this message translates to:
  /// **'Panier moyen'**
  String get statsBasket;

  /// No description provided for @statsNoPayees.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense sur six mois.'**
  String get statsNoPayees;

  /// Two months; fromNumber is the first one’s, 1 to 12, for the languages that elide before it
  ///
  /// In fr, this message translates to:
  /// **'{fromNumber, select, 4{D’} 8{D’} 10{D’} other{De }}{from} à {to}'**
  String statsFromTo(String fromNumber, String from, String to);

  /// No description provided for @statsSinceJanuary.
  ///
  /// In fr, this message translates to:
  /// **'Depuis janvier'**
  String get statsSinceJanuary;

  /// No description provided for @statsDataSince.
  ///
  /// In fr, this message translates to:
  /// **'Données depuis {month}'**
  String statsDataSince(String month);

  /// No description provided for @statsSpentLess.
  ///
  /// In fr, this message translates to:
  /// **'{share} de moins qu’au {day}'**
  String statsSpentLess(String share, String day);

  /// No description provided for @statsSpentMore.
  ///
  /// In fr, this message translates to:
  /// **'{share} de plus qu’au {day}'**
  String statsSpentMore(String share, String day);

  /// No description provided for @statsIncomeSame.
  ///
  /// In fr, this message translates to:
  /// **'Comme en {month}'**
  String statsIncomeSame(String month);

  /// No description provided for @statsIncomeMore.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de plus qu’en {month}'**
  String statsIncomeMore(String amount, String month);

  /// No description provided for @statsIncomeLess.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de moins qu’en {month}'**
  String statsIncomeLess(String amount, String month);

  /// No description provided for @statsPaceLess.
  ///
  /// In fr, this message translates to:
  /// **'Au {day}, vous avez dépensé {amount} de moins qu’en {month} à la même date.'**
  String statsPaceLess(String day, String amount, String month);

  /// No description provided for @statsPaceMore.
  ///
  /// In fr, this message translates to:
  /// **'Au {day}, vous avez dépensé {amount} de plus qu’en {month} à la même date.'**
  String statsPaceMore(String day, String amount, String month);

  /// No description provided for @statsHeldAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos catégories sont dans les clous.'**
  String get statsHeldAll;

  /// No description provided for @statsHeldSome.
  ///
  /// In fr, this message translates to:
  /// **'{held, plural, one{{held} catégorie} other{{held} catégories}} sur {count} dans les clous.'**
  String statsHeldSome(int held, int count);

  /// No description provided for @statsChargeLine.
  ///
  /// In fr, this message translates to:
  /// **'{cadence} · prochaine échéance le {date}'**
  String statsChargeLine(String cadence, String date);

  /// No description provided for @statsChargeLinePerMonth.
  ///
  /// In fr, this message translates to:
  /// **'{cadence} · prochaine échéance le {date} · soit {amount} par mois'**
  String statsChargeLinePerMonth(String cadence, String date, String amount);

  /// No description provided for @statsBufferNow.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez {days} de dépenses d’avance.'**
  String statsBufferNow(String days);

  /// No description provided for @statsBufferMore.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez {days} de dépenses d’avance, {gap} de plus qu’en {month}.'**
  String statsBufferMore(String days, int gap, String month);

  /// No description provided for @statsBufferLess.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez {days} de dépenses d’avance, {gap} de moins qu’en {month}.'**
  String statsBufferLess(String days, int gap, String month);

  /// No description provided for @statsWorthSay.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous possédez, moins ce que vous devez.'**
  String get statsWorthSay;

  /// No description provided for @statsWorthSayChange.
  ///
  /// In fr, this message translates to:
  /// **'Ce que vous possédez, moins ce que vous devez : {change} en {months, plural, =1{un mois} other{{months} mois}}.'**
  String statsWorthSayChange(String change, int months);

  /// No description provided for @statsGoalsOnTime.
  ///
  /// In fr, this message translates to:
  /// **'Tous vos objectifs sont dans les temps.'**
  String get statsGoalsOnTime;

  /// No description provided for @statsGoalsLate.
  ///
  /// In fr, this message translates to:
  /// **'{late, plural, one{{late} objectif sur {count} arriverait} other{{late} objectifs sur {count} arriveraient}} après leur échéance au rythme actuel.'**
  String statsGoalsLate(int late, int count);

  /// No description provided for @statsTabSpendingText.
  ///
  /// In fr, this message translates to:
  /// **'Répartition, évolution, écarts'**
  String get statsTabSpendingText;

  /// No description provided for @statsTabIncomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Revenus et épargne'**
  String get statsTabIncomeTitle;

  /// No description provided for @statsTabIncomeText.
  ///
  /// In fr, this message translates to:
  /// **'Ce qu’il vous reste'**
  String get statsTabIncomeText;

  /// No description provided for @statsTabWorthText.
  ///
  /// In fr, this message translates to:
  /// **'Actifs, dettes, comptes'**
  String get statsTabWorthText;

  /// No description provided for @statsTabForecasts.
  ///
  /// In fr, this message translates to:
  /// **'Projections'**
  String get statsTabForecasts;

  /// No description provided for @statsTabForecastsText.
  ///
  /// In fr, this message translates to:
  /// **'Fin de mois, trésorerie, objectifs'**
  String get statsTabForecastsText;

  /// No description provided for @statsTabHabits.
  ///
  /// In fr, this message translates to:
  /// **'Habitudes'**
  String get statsTabHabits;

  /// No description provided for @statsTabHabitsText.
  ///
  /// In fr, this message translates to:
  /// **'Jours, semaine, tiers'**
  String get statsTabHabitsText;

  /// In a file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'depenses'**
  String get statsFileSpending;

  /// In a file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'revenus'**
  String get statsFileIncome;

  /// In a file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'patrimoine'**
  String get statsFileWorth;

  /// In a file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'projections'**
  String get statsFileForecasts;

  /// In a file name: no space nor accent
  ///
  /// In fr, this message translates to:
  /// **'habitudes'**
  String get statsFileHabits;

  /// No description provided for @statsInProgress.
  ///
  /// In fr, this message translates to:
  /// **'{month} · en cours'**
  String statsInProgress(String month);

  /// No description provided for @statsEstimated.
  ///
  /// In fr, this message translates to:
  /// **'{label} · estimation'**
  String statsEstimated(String label);

  /// No description provided for @statsAverageSay.
  ///
  /// In fr, this message translates to:
  /// **'En moyenne {amount} par mois. {month} est en cours.'**
  String statsAverageSay(String amount, String month);

  /// No description provided for @statsChangedMore.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de plus que d’habitude à cette date ({usual})'**
  String statsChangedMore(String amount, String usual);

  /// No description provided for @statsChangedLess.
  ///
  /// In fr, this message translates to:
  /// **'{amount} de moins que d’habitude à cette date ({usual})'**
  String statsChangedLess(String amount, String usual);

  /// No description provided for @statsShareOfAssets.
  ///
  /// In fr, this message translates to:
  /// **'{type} · part des actifs'**
  String statsShareOfAssets(String type);

  /// No description provided for @statsShareOfDebts.
  ///
  /// In fr, this message translates to:
  /// **'{type} · part des dettes'**
  String statsShareOfDebts(String type);

  /// No description provided for @statsEndMore.
  ///
  /// In fr, this message translates to:
  /// **'Au rythme actuel, vous finirez le mois à {expected} (entre {low} et {high}), soit {amount} de plus que ce qui est attribué.'**
  String statsEndMore(String expected, String low, String high, String amount);

  /// No description provided for @statsEndLess.
  ///
  /// In fr, this message translates to:
  /// **'Au rythme actuel, vous finirez le mois à {expected} (entre {low} et {high}), soit {amount} de moins que ce qui est attribué.'**
  String statsEndLess(String expected, String low, String high, String amount);

  /// No description provided for @statsCashNote.
  ///
  /// In fr, this message translates to:
  /// **'Opérations planifiées comptées : {payees}. Les dépenses variables sont toutes débitées de {account}.'**
  String statsCashNote(String payees, String account);

  /// No description provided for @statsCashNone.
  ///
  /// In fr, this message translates to:
  /// **'aucune'**
  String get statsCashNone;

  /// No description provided for @statsGoalLine.
  ///
  /// In fr, this message translates to:
  /// **'Reste {left}, à {rate} par mois'**
  String statsGoalLine(String left, String rate);

  /// No description provided for @statsGoalLineDue.
  ///
  /// In fr, this message translates to:
  /// **'Reste {left}, à {rate} par mois · échéance : {due}'**
  String statsGoalLineDue(String left, String rate, String due);

  /// No description provided for @statsWithExtra.
  ///
  /// In fr, this message translates to:
  /// **'Avec {extra} de plus : {when}'**
  String statsWithExtra(String extra, String when);

  /// No description provided for @statsWithExtraSooner.
  ///
  /// In fr, this message translates to:
  /// **'Avec {extra} de plus : {when}, {months, plural, one{{months} mois} other{{months} mois}} plus tôt'**
  String statsWithExtraSooner(String extra, String when, int months);

  /// No description provided for @statsNotSoon.
  ///
  /// In fr, this message translates to:
  /// **'pas avant longtemps'**
  String get statsNotSoon;

  /// The pace is the signed figure, the days its size
  ///
  /// In fr, this message translates to:
  /// **'Rythme récent : {pace} {days, plural, one{jour} other{jours}} par mois, ajusté selon l’épargne nette.'**
  String statsBufferNote(String pace, num days);

  /// No description provided for @statsWorthAheadSay.
  ///
  /// In fr, this message translates to:
  /// **'Dans douze mois : {expected} (entre {low} et {high}).'**
  String statsWorthAheadSay(String expected, String low, String high);

  /// No description provided for @statsWorthAheadLoans.
  ///
  /// In fr, this message translates to:
  /// **'Dans douze mois : {expected} (entre {low} et {high}). Prêts : encore {loans} à rembourser.'**
  String statsWorthAheadLoans(
    String expected,
    String low,
    String high,
    String loans,
  );

  /// The day of the month from dateDayOfMonth
  ///
  /// In fr, this message translates to:
  /// **'{weekday} {day}'**
  String statsHeatDay(String weekday, String day);

  /// No description provided for @statsHeatRow.
  ///
  /// In fr, this message translates to:
  /// **'{weekday} {day, plural, =1{1er} other{{day}}}'**
  String statsHeatRow(String weekday, int day);

  /// No description provided for @statsUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'à venir'**
  String get statsUpcoming;

  /// No description provided for @storedChecking.
  ///
  /// In fr, this message translates to:
  /// **'Compte courant'**
  String get storedChecking;

  /// No description provided for @storedSavings.
  ///
  /// In fr, this message translates to:
  /// **'Épargne'**
  String get storedSavings;

  /// No description provided for @storedCash.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get storedCash;

  /// No description provided for @storedCreditCard.
  ///
  /// In fr, this message translates to:
  /// **'Carte de crédit'**
  String get storedCreditCard;

  /// No description provided for @storedInvestment.
  ///
  /// In fr, this message translates to:
  /// **'Placement'**
  String get storedInvestment;

  /// No description provided for @storedLoan.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get storedLoan;

  /// No description provided for @storedOpeningBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde de départ'**
  String get storedOpeningBalance;

  /// No description provided for @storedAdjustment.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement du solde'**
  String get storedAdjustment;

  /// No description provided for @storedInterest.
  ///
  /// In fr, this message translates to:
  /// **'Intérêts'**
  String get storedInterest;

  /// No description provided for @storedInsurance.
  ///
  /// In fr, this message translates to:
  /// **'Assurance'**
  String get storedInsurance;

  /// No description provided for @storedLoanOther.
  ///
  /// In fr, this message translates to:
  /// **'Autres frais'**
  String get storedLoanOther;

  /// No description provided for @storedCardPayments.
  ///
  /// In fr, this message translates to:
  /// **'Paiements carte'**
  String get storedCardPayments;

  /// No description provided for @storedTransfer.
  ///
  /// In fr, this message translates to:
  /// **'Virement : {accounts}'**
  String storedTransfer(String accounts);

  /// No description provided for @syncRunning.
  ///
  /// In fr, this message translates to:
  /// **'Synchro des appareils…'**
  String get syncRunning;

  /// No description provided for @syncFailing.
  ///
  /// In fr, this message translates to:
  /// **'Synchro à vérifier'**
  String get syncFailing;

  /// No description provided for @syncBehind.
  ///
  /// In fr, this message translates to:
  /// **'Modifications à envoyer'**
  String get syncBehind;

  /// No description provided for @syncAway.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil à portée'**
  String get syncAway;

  /// No description provided for @syncElsewhere.
  ///
  /// In fr, this message translates to:
  /// **'Autre budget ouvert ailleurs'**
  String get syncElsewhere;

  /// No description provided for @syncThisDevice.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil'**
  String get syncThisDevice;

  /// No description provided for @syncDeviceName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de cet appareil'**
  String get syncDeviceName;

  /// No description provided for @syncVisible.
  ///
  /// In fr, this message translates to:
  /// **'Visible par mes autres appareils'**
  String get syncVisible;

  /// No description provided for @syncVisibleDesc.
  ///
  /// In fr, this message translates to:
  /// **'Seulement sur le réseau où vous êtes. Masqué, il se synchronise encore avec ceux qui connaissent son adresse.'**
  String get syncVisibleDesc;

  /// No description provided for @syncPairedNote.
  ///
  /// In fr, this message translates to:
  /// **'Pas de serveur : vos appareils échangent leurs modifications entre eux, dès que Pécule est ouvert sur le même Wi-Fi.'**
  String get syncPairedNote;

  /// No description provided for @syncExchanging.
  ///
  /// In fr, this message translates to:
  /// **'Échange en cours…'**
  String get syncExchanging;

  /// No description provided for @syncToSend.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} modification} other{{count} modifications}} à lui envoyer'**
  String syncToSend(int count);

  /// No description provided for @syncAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un appareil'**
  String get syncAdd;

  /// No description provided for @syncAddDesc.
  ///
  /// In fr, this message translates to:
  /// **'Affiche un code QR à scanner depuis le nouvel appareil.'**
  String get syncAddDesc;

  /// No description provided for @syncRemoveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer « {name} » ?'**
  String syncRemoveTitle(String name);

  /// No description provided for @syncRemoveConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’appareil'**
  String get syncRemoveConfirm;

  /// No description provided for @syncStateAlone.
  ///
  /// In fr, this message translates to:
  /// **'Ce budget ne vit que sur cet appareil.'**
  String get syncStateAlone;

  /// No description provided for @syncStateRunning.
  ///
  /// In fr, this message translates to:
  /// **'Échange avec les appareils à portée.'**
  String get syncStateRunning;

  /// No description provided for @syncStateFailing.
  ///
  /// In fr, this message translates to:
  /// **'Un échange n’a pas abouti : voyez pourquoi sous le nom de l’appareil.'**
  String get syncStateFailing;

  /// No description provided for @syncStateAway.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil appairé sur ce Wi-Fi pour l’instant.'**
  String get syncStateAway;

  /// No description provided for @syncStateSilent.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil appairé ne répond pour l’instant.'**
  String get syncStateSilent;

  /// No description provided for @syncStateElsewhere.
  ///
  /// In fr, this message translates to:
  /// **'Un autre budget est ouvert sur l’appareil appairé. Ce budget se synchronisera dès qu’il sera ouvert des deux côtés.'**
  String get syncStateElsewhere;

  /// No description provided for @syncStateBehind.
  ///
  /// In fr, this message translates to:
  /// **'Des modifications restent à envoyer.'**
  String get syncStateBehind;

  /// No description provided for @syncWaitingAway.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 modification attend un appareil injoignable.} other{{count} modifications attendent un appareil injoignable.}}'**
  String syncWaitingAway(int count);

  /// No description provided for @syncSyncNow.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser maintenant'**
  String get syncSyncNow;

  /// No description provided for @syncSyncNowDesc.
  ///
  /// In fr, this message translates to:
  /// **'Cherche vos appareils sur le Wi-Fi et échange les modifications.'**
  String get syncSyncNowDesc;

  /// No description provided for @syncSyncing.
  ///
  /// In fr, this message translates to:
  /// **'Synchro…'**
  String get syncSyncing;

  /// No description provided for @syncAuto.
  ///
  /// In fr, this message translates to:
  /// **'Synchro automatique'**
  String get syncAuto;

  /// No description provided for @syncAutoDesc.
  ///
  /// In fr, this message translates to:
  /// **'Dès que deux appareils appairés se retrouvent sur le même Wi-Fi. Désactivée ici, vos autres appareils peuvent encore la lancer.'**
  String get syncAutoDesc;

  /// No description provided for @syncNobody.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil n’a répondu. Ouvrez Pécule sur l’un d’eux, sur le même réseau, puis synchronisez à nouveau. Si rien ne change, le pare-feu de l’un des appareils bloque peut-être Pécule.'**
  String get syncNobody;

  /// No description provided for @syncCannotListen.
  ///
  /// In fr, this message translates to:
  /// **'Vos autres appareils ne peuvent pas joindre celui-ci : aucun port réseau n’a pu être ouvert. Vérifiez que le système laisse Pécule accéder au réseau, puis relancez-le.'**
  String get syncCannotListen;

  /// No description provided for @syncEncrypted.
  ///
  /// In fr, this message translates to:
  /// **'Synchro entre appareils'**
  String get syncEncrypted;

  /// No description provided for @syncEncryptedDesc.
  ///
  /// In fr, this message translates to:
  /// **'Chaque paire d’appareils chiffre ses échanges avec sa propre clé. Elle est créée à l’appairage et transmise par une liaison déjà chiffrée, que vous vérifiez en comparant les six chiffres.'**
  String get syncEncryptedDesc;

  /// No description provided for @syncEncryptedTag.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrée'**
  String get syncEncryptedTag;

  /// No description provided for @syncPairText.
  ///
  /// In fr, this message translates to:
  /// **'Sur le nouvel appareil, ouvrez Pécule, choisissez « Rejoindre un appareil » et scannez ce code. S’il a déjà un budget, c’est dans Réglages, Appareils et synchro. Les deux appareils doivent être sur le même Wi-Fi.'**
  String get syncPairText;

  /// No description provided for @syncHidden.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil est masqué : il n’apparaîtra pas dans la recherche Wi-Fi. Le code QR et l’adresse, eux, fonctionnent.'**
  String get syncHidden;

  /// No description provided for @syncQr.
  ///
  /// In fr, this message translates to:
  /// **'Code QR d’appairage'**
  String get syncQr;

  /// No description provided for @syncPreparing.
  ///
  /// In fr, this message translates to:
  /// **'Préparation du code…'**
  String get syncPreparing;

  /// No description provided for @syncNoCamera.
  ///
  /// In fr, this message translates to:
  /// **'Sans appareil photo'**
  String get syncNoCamera;

  /// No description provided for @syncCode.
  ///
  /// In fr, this message translates to:
  /// **'Code d’appairage'**
  String get syncCode;

  /// No description provided for @syncWaiting.
  ///
  /// In fr, this message translates to:
  /// **'En attente du nouvel appareil…'**
  String get syncWaiting;

  /// No description provided for @syncAttempts.
  ///
  /// In fr, this message translates to:
  /// **'{left, plural, =1{Encore 1 essai avant que ce code ne serve plus.} other{Encore {left} essais avant que ce code ne serve plus.}}'**
  String syncAttempts(int left);

  /// No description provided for @syncAsks.
  ///
  /// In fr, this message translates to:
  /// **'{name} demande à rejoindre ce budget'**
  String syncAsks(String name);

  /// No description provided for @syncCompare.
  ///
  /// In fr, this message translates to:
  /// **'Acceptez seulement si ce code s’affiche aussi sur le nouvel appareil'**
  String get syncCompare;

  /// No description provided for @syncConfirmThere.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez aussi le code sur {name}…'**
  String syncConfirmThere(String name);

  /// No description provided for @syncHeld.
  ///
  /// In fr, this message translates to:
  /// **'Par sécurité, aucune autre demande n’est prise pour l’instant. À la prochaine, le code aura changé : comparez-le de nouveau.'**
  String get syncHeld;

  /// No description provided for @syncReopen.
  ///
  /// In fr, this message translates to:
  /// **'Attendre une nouvelle demande'**
  String get syncReopen;

  /// No description provided for @syncRefuse.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get syncRefuse;

  /// No description provided for @syncAccept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get syncAccept;

  /// No description provided for @syncNewCode.
  ///
  /// In fr, this message translates to:
  /// **'Afficher un nouveau code'**
  String get syncNewCode;

  /// No description provided for @syncNoNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil n’est relié à aucun réseau local. Connectez-le au même Wi-Fi que le nouvel appareil, puis réessayez.'**
  String get syncNoNetwork;

  /// No description provided for @syncJoined.
  ///
  /// In fr, this message translates to:
  /// **'{name} a rejoint ce budget'**
  String syncJoined(String name);

  /// No description provided for @syncJoin.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre un appareil'**
  String get syncJoin;

  /// No description provided for @syncJoinDesc.
  ///
  /// In fr, this message translates to:
  /// **'Reçoit ici le budget d’un autre appareil, à côté de ceux que vous avez déjà.'**
  String get syncJoinDesc;

  /// No description provided for @syncJoinHere.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre'**
  String get syncJoinHere;

  /// No description provided for @syncJoinText.
  ///
  /// In fr, this message translates to:
  /// **'Sur l’appareil qui a déjà votre budget, ouvrez Réglages, Appareils et synchro, puis Ajouter un appareil.'**
  String get syncJoinText;

  /// No description provided for @syncWays.
  ///
  /// In fr, this message translates to:
  /// **'Moyen d’appairage'**
  String get syncWays;

  /// No description provided for @syncWayQr.
  ///
  /// In fr, this message translates to:
  /// **'Code QR'**
  String get syncWayQr;

  /// No description provided for @syncWayAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get syncWayAddress;

  /// No description provided for @syncCamera.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu de l’appareil photo'**
  String get syncCamera;

  /// No description provided for @syncAim.
  ///
  /// In fr, this message translates to:
  /// **'Visez le code QR affiché sur l’autre appareil'**
  String get syncAim;

  /// No description provided for @syncAimHint.
  ///
  /// In fr, this message translates to:
  /// **'Pécule demande l’appareil photo uniquement pour lire ce code.'**
  String get syncAimHint;

  /// No description provided for @syncScanned.
  ///
  /// In fr, this message translates to:
  /// **'Code QR reconnu'**
  String get syncScanned;

  /// No description provided for @syncScanAgain.
  ///
  /// In fr, this message translates to:
  /// **'Scanner à nouveau'**
  String get syncScanAgain;

  /// No description provided for @syncCameraDenied.
  ///
  /// In fr, this message translates to:
  /// **'Pas d’accès à l’appareil photo'**
  String get syncCameraDenied;

  /// No description provided for @syncCameraDeniedHint.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez-le pour Pécule dans les réglages du système, ou passez par le Wi-Fi ou l’adresse.'**
  String get syncCameraDeniedHint;

  /// No description provided for @syncCameraMissing.
  ///
  /// In fr, this message translates to:
  /// **'Appareil photo indisponible'**
  String get syncCameraMissing;

  /// No description provided for @syncCameraMissingHint.
  ///
  /// In fr, this message translates to:
  /// **'Fermez les applications qui s’en servent, ou passez par le Wi-Fi ou l’adresse.'**
  String get syncCameraMissingHint;

  /// No description provided for @syncFound.
  ///
  /// In fr, this message translates to:
  /// **'Appareils trouvés sur ce Wi-Fi'**
  String get syncFound;

  /// No description provided for @syncSearching.
  ///
  /// In fr, this message translates to:
  /// **'Recherche de vos appareils…'**
  String get syncSearching;

  /// No description provided for @syncNothingFound.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne s’affiche ? Les Wi-Fi invités ou d’hôtel bloquent souvent la recherche, un pare-feu aussi. Certains systèmes demandent l’accès au réseau local : acceptez-le, ou passez par un autre moyen.'**
  String get syncNothingFound;

  /// No description provided for @syncAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse de l’appareil'**
  String get syncAddress;

  /// No description provided for @syncAddressBad.
  ///
  /// In fr, this message translates to:
  /// **'Une adresse s’écrit comme {example}.'**
  String syncAddressBad(String example);

  /// No description provided for @syncCodeBad.
  ///
  /// In fr, this message translates to:
  /// **'Le code a huit chiffres, comme {example}.'**
  String syncCodeBad(String example);

  /// No description provided for @syncAddressText.
  ///
  /// In fr, this message translates to:
  /// **'Les deux sont écrits sous le code QR, sur l’autre appareil. Les deux appareils doivent être sur le même réseau.'**
  String get syncAddressText;

  /// No description provided for @syncJoinCta.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre ce budget'**
  String get syncJoinCta;

  /// No description provided for @syncConnecting.
  ///
  /// In fr, this message translates to:
  /// **'Connexion à l’autre appareil…'**
  String get syncConnecting;

  /// No description provided for @syncVerification.
  ///
  /// In fr, this message translates to:
  /// **'Code de vérification'**
  String get syncVerification;

  /// No description provided for @syncVerifyHere.
  ///
  /// In fr, this message translates to:
  /// **'Regardez si {name} affiche aussi ce code. S’il est différent, ou s’il n’y en a pas, annulez : un autre appareil a répondu à sa place.'**
  String syncVerifyHere(String name);

  /// No description provided for @syncSameCode.
  ///
  /// In fr, this message translates to:
  /// **'C’est le même code'**
  String get syncSameCode;

  /// No description provided for @syncVerify.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez que ce code s’affiche aussi sur {name}, puis acceptez la demande là-bas.'**
  String syncVerify(String name);

  /// No description provided for @syncReceiving.
  ///
  /// In fr, this message translates to:
  /// **'Réception du budget'**
  String get syncReceiving;

  /// No description provided for @syncReceivingText.
  ///
  /// In fr, this message translates to:
  /// **'Gardez Pécule ouvert ici et sur {name} jusqu’à la fin.'**
  String syncReceivingText(String name);

  /// No description provided for @syncReceivingStart.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil prépare l’envoi…'**
  String get syncReceivingStart;

  /// No description provided for @syncReceivedShare.
  ///
  /// In fr, this message translates to:
  /// **'{share} reçus'**
  String syncReceivedShare(String share);

  /// No description provided for @syncStopTitle.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter la réception ?'**
  String get syncStopTitle;

  /// No description provided for @syncStopText.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est déjà arrivé est effacé de cet appareil. L’autre garde son budget ; retirez-y cet appareil de la liste si vous ne le rejoignez plus.'**
  String get syncStopText;

  /// No description provided for @syncStopConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter et effacer'**
  String get syncStopConfirm;

  /// No description provided for @syncErasing.
  ///
  /// In fr, this message translates to:
  /// **'Effacement de ce qui était arrivé…'**
  String get syncErasing;

  /// No description provided for @syncDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budget reçu'**
  String get syncDoneTitle;

  /// No description provided for @syncDoneText.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil et {name} restent maintenant à jour l’un de l’autre.'**
  String syncDoneText(String name);

  /// No description provided for @syncCutText.
  ///
  /// In fr, this message translates to:
  /// **'Le budget de {name} n’est pas encore arrivé en entier. La réception reprend dès que les deux appareils ouvrent Pécule sur le même réseau.'**
  String syncCutText(String name);

  /// No description provided for @syncPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get syncPhone;

  /// No description provided for @syncTablet.
  ///
  /// In fr, this message translates to:
  /// **'Tablette'**
  String get syncTablet;

  /// No description provided for @syncComputer.
  ///
  /// In fr, this message translates to:
  /// **'Ordinateur'**
  String get syncComputer;

  /// No description provided for @syncUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'Appareils à jour'**
  String get syncUpToDate;

  /// No description provided for @syncSummaryAlone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre appareil · sauvegardes'**
  String get syncSummaryAlone;

  /// No description provided for @syncSummary.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} appareil appairé} other{{count} appareils appairés}} · sauvegardes'**
  String syncSummary(int count);

  /// No description provided for @syncNear.
  ///
  /// In fr, this message translates to:
  /// **'Sur ce Wi-Fi'**
  String get syncNear;

  /// No description provided for @syncSilent.
  ///
  /// In fr, this message translates to:
  /// **'Sur ce Wi-Fi, sans réponse'**
  String get syncSilent;

  /// No description provided for @syncFar.
  ///
  /// In fr, this message translates to:
  /// **'Hors de portée'**
  String get syncFar;

  /// No description provided for @syncOtherBudget.
  ///
  /// In fr, this message translates to:
  /// **'Un autre budget y est ouvert'**
  String get syncOtherBudget;

  /// No description provided for @syncDeviceSynced.
  ///
  /// In fr, this message translates to:
  /// **'synchronisé {when}'**
  String syncDeviceSynced(String when);

  /// No description provided for @syncDeviceNeverSynced.
  ///
  /// In fr, this message translates to:
  /// **'jamais synchronisé'**
  String get syncDeviceNeverSynced;

  /// No description provided for @syncRemoveText.
  ///
  /// In fr, this message translates to:
  /// **'Il ne recevra plus vos modifications et n’enverra plus les siennes. Le budget qu’il contient déjà y reste, tant que vous ne l’effacez pas là-bas.'**
  String get syncRemoveText;

  /// No description provided for @syncRemoveTextOthers.
  ///
  /// In fr, this message translates to:
  /// **'S’il est aussi appairé à un autre de vos appareils, retirez-le là-bas également.'**
  String get syncRemoveTextOthers;

  /// No description provided for @syncNoDevice.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appareil'**
  String get syncNoDevice;

  /// No description provided for @syncInProgress.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get syncInProgress;

  /// No description provided for @syncToCheck.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier'**
  String get syncToCheck;

  /// No description provided for @syncWaitingState.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get syncWaitingState;

  /// No description provided for @syncUpToDateState.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get syncUpToDateState;

  /// No description provided for @syncAllExchanged.
  ///
  /// In fr, this message translates to:
  /// **'Tout est échangé.'**
  String get syncAllExchanged;

  /// No description provided for @syncLastExchange.
  ///
  /// In fr, this message translates to:
  /// **'Dernier échange {when}.'**
  String syncLastExchange(String when);

  /// No description provided for @syncNotOfferingOne.
  ///
  /// In fr, this message translates to:
  /// **'{name} est sur ce réseau, mais n’attend personne : ouvrez-y Ajouter un appareil.'**
  String syncNotOfferingOne(String name);

  /// No description provided for @syncNotOfferingMany.
  ///
  /// In fr, this message translates to:
  /// **'Vos appareils sont sur ce réseau, mais aucun n’attend personne : ouvrez Ajouter un appareil sur l’un d’eux.'**
  String get syncNotOfferingMany;

  /// No description provided for @syncArrived.
  ///
  /// In fr, this message translates to:
  /// **'Tout est arrivé'**
  String get syncArrived;

  /// No description provided for @syncArrivedText.
  ///
  /// In fr, this message translates to:
  /// **'{accounts, plural, one{{accounts} compte} other{{accounts} comptes}}, {categories, plural, one{{categories} catégorie} other{{categories} catégories}} et tout l’historique, reçus de {name}.'**
  String syncArrivedText(int accounts, int categories, String name);

  /// No description provided for @syncByItself.
  ///
  /// In fr, this message translates to:
  /// **'La synchro se fait toute seule'**
  String get syncByItself;

  /// No description provided for @syncByItselfText.
  ///
  /// In fr, this message translates to:
  /// **'Dès que deux de vos appareils ouvrent Pécule sur le même Wi-Fi, ils échangent leurs modifications.'**
  String get syncByItselfText;

  /// No description provided for @syncAnywhere.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez où que vous soyez'**
  String get syncAnywhere;

  /// No description provided for @syncAnywhereText.
  ///
  /// In fr, this message translates to:
  /// **'Sans réseau, tout fonctionne. Vos saisies partent à la prochaine rencontre des appareils.'**
  String get syncAnywhereText;

  /// Short: the sidebar cuts what is longer than “Modifications à envoyer”
  ///
  /// In fr, this message translates to:
  /// **'Sur cet appareil'**
  String get syncOnlyHere;

  /// No description provided for @syncOtherOpen.
  ///
  /// In fr, this message translates to:
  /// **'Autre budget ouvert'**
  String get syncOtherOpen;

  /// No description provided for @syncTampered.
  ///
  /// In fr, this message translates to:
  /// **'Des données altérées en route ont été rejetées. Recommencez, de préférence sur un réseau de confiance.'**
  String get syncTampered;

  /// No description provided for @syncExchangeUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Il est sur ce réseau, mais ne répond pas. Ouvrez-y Pécule ; s’il a un pare-feu, autorisez-y le port TCP 47800.'**
  String get syncExchangeUnreachable;

  /// No description provided for @syncExchangeInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'L’échange a été coupé avant la fin. Gardez Pécule ouvert sur les deux appareils, puis synchronisez à nouveau.'**
  String get syncExchangeInterrupted;

  /// No description provided for @syncExchangeProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Il a répondu de façon inattendue. Mettez Pécule à jour sur les deux appareils, puis synchronisez à nouveau.'**
  String get syncExchangeProtocol;

  /// No description provided for @syncExchangeUnsupportedVersion.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis synchronisez à nouveau.'**
  String get syncExchangeUnsupportedVersion;

  /// No description provided for @syncExchangeUnknownDevice.
  ///
  /// In fr, this message translates to:
  /// **'Il ne reconnaît peut-être plus cet appareil, ou un autre a répondu à sa place. Ouvrez Pécule sur l’autre appareil, vérifiez qu’il a toujours celui-ci dans ses Appareils appairés, puis synchronisez à nouveau. S’il ne l’a plus, ou si rien ne change, retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.'**
  String get syncExchangeUnknownDevice;

  /// No description provided for @syncExchangeWrongKey.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils n’ont peut-être plus la même clé, ou un autre a répondu à sa place. Ouvrez Pécule sur l’autre appareil, vérifiez qu’il a toujours celui-ci dans ses Appareils appairés, puis synchronisez à nouveau. S’il ne l’a plus, ou si rien ne change, retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.'**
  String get syncExchangeWrongKey;

  /// No description provided for @syncExchangeLocalOutdated.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil a une version de Pécule plus ancienne que lui. Mettez celle-ci à jour pour reprendre la synchro.'**
  String get syncExchangeLocalOutdated;

  /// No description provided for @syncExchangePeerOutdated.
  ///
  /// In fr, this message translates to:
  /// **'Il a une version de Pécule plus ancienne. Mettez-la à jour là-bas pour reprendre la synchro.'**
  String get syncExchangePeerOutdated;

  /// No description provided for @syncExchangeClockSkew.
  ///
  /// In fr, this message translates to:
  /// **'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis synchronisez à nouveau.'**
  String get syncExchangeClockSkew;

  /// No description provided for @syncExchangeSameDevice.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils portent la même identité, sans doute parce que les données de l’un ont été copiées sur l’autre. Retirez-le ici, supprimez le budget sur l’appareil le moins à jour, puis, depuis celui-là, rejoignez l’autre.'**
  String get syncExchangeSameDevice;

  /// No description provided for @syncExchangeStoreFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis synchronisez à nouveau.'**
  String get syncExchangeStoreFailed;

  /// No description provided for @syncExchangePeerFailed.
  ///
  /// In fr, this message translates to:
  /// **'Il n’a pas pu lire ou écrire son budget. Libérez-y de l’espace si besoin, relancez-y Pécule, puis synchronisez à nouveau.'**
  String get syncExchangePeerFailed;

  /// No description provided for @syncJoinUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil ne répond pas. Gardez-y ouvert Ajouter un appareil et vérifiez qu’ils sont sur le même réseau. S’il a un pare-feu, autorisez-y le port TCP 47800.'**
  String get syncJoinUnreachable;

  /// No description provided for @syncJoinInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'La connexion a été coupée avant la fin. Gardez Pécule ouvert sur les deux appareils, puis recommencez.'**
  String get syncJoinInterrupted;

  /// No description provided for @syncJoinProtocol.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil a répondu de façon inattendue. Vérifiez l’adresse, et mettez Pécule à jour sur les deux appareils.'**
  String get syncJoinProtocol;

  /// No description provided for @syncJoinUnsupportedVersion.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis recommencez.'**
  String get syncJoinUnsupportedVersion;

  /// No description provided for @syncJoinCannotListen.
  ///
  /// In fr, this message translates to:
  /// **'Aucun port réseau n’a pu être ouvert. Vérifiez que le système laisse Pécule accéder au réseau, puis relancez-le.'**
  String get syncJoinCannotListen;

  /// No description provided for @syncJoinWrongCode.
  ///
  /// In fr, this message translates to:
  /// **'Ce code n’est pas, ou plus, celui de l’autre appareil. Il change à chaque fois : prenez celui qui s’y affiche en ce moment.'**
  String get syncJoinWrongCode;

  /// No description provided for @syncJoinLocalOutdated.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil a une version de Pécule plus ancienne que l’autre. Mettez-la à jour ici, puis recommencez.'**
  String get syncJoinLocalOutdated;

  /// No description provided for @syncJoinPeerOutdated.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil a une version de Pécule plus ancienne. Mettez-la à jour là-bas, puis recommencez.'**
  String get syncJoinPeerOutdated;

  /// No description provided for @syncJoinClockSkew.
  ///
  /// In fr, this message translates to:
  /// **'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis recommencez.'**
  String get syncJoinClockSkew;

  /// No description provided for @syncJoinSameDevice.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils portent la même identité. Vérifiez l’adresse ; si elle est bonne, effacez les données de Pécule sur celui-ci dans les réglages du système, puis recommencez.'**
  String get syncJoinSameDevice;

  /// No description provided for @syncJoinNotEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil contient déjà un budget, et deux budgets ne se mélangent pas. Supprimez-le d’abord dans Réglages, Import et export.'**
  String get syncJoinNotEmpty;

  /// No description provided for @syncJoinBadInvite.
  ///
  /// In fr, this message translates to:
  /// **'Ce n’est pas un code d’appairage de Pécule. Scannez celui qu’affiche Ajouter un appareil sur l’autre appareil.'**
  String get syncJoinBadInvite;

  /// No description provided for @syncJoinNoOffer.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil n’attend personne. Ouvrez-y Réglages, Appareils et synchro, puis Ajouter un appareil, et recommencez.'**
  String get syncJoinNoOffer;

  /// No description provided for @syncJoinBusy.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil répond déjà à un autre. Attendez un instant, puis recommencez.'**
  String get syncJoinBusy;

  /// No description provided for @syncJoinTooManyAttempts.
  ///
  /// In fr, this message translates to:
  /// **'Trop d’essais manqués : ce code ne sert plus. Affichez-en un nouveau sur l’autre appareil, puis recommencez.'**
  String get syncJoinTooManyAttempts;

  /// No description provided for @syncJoinOfferExpired.
  ///
  /// In fr, this message translates to:
  /// **'Ce code a expiré. Affichez-en un nouveau sur l’autre appareil, puis recommencez.'**
  String get syncJoinOfferExpired;

  /// No description provided for @syncJoinRefused.
  ///
  /// In fr, this message translates to:
  /// **'La demande a été refusée sur l’autre appareil. Si les deux codes étaient bien les mêmes, recommencez et acceptez-la là-bas.'**
  String get syncJoinRefused;

  /// No description provided for @syncJoinCancelled.
  ///
  /// In fr, this message translates to:
  /// **'La demande a été annulée. Recommencez quand vous voulez.'**
  String get syncJoinCancelled;

  /// No description provided for @syncJoinPeerCancelled.
  ///
  /// In fr, this message translates to:
  /// **'La fenêtre s’est fermée sur l’autre appareil. Rouvrez-y Ajouter un appareil, puis recommencez.'**
  String get syncJoinPeerCancelled;

  /// No description provided for @syncJoinStoreFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis recommencez.'**
  String get syncJoinStoreFailed;

  /// No description provided for @syncJoinPeerFailed.
  ///
  /// In fr, this message translates to:
  /// **'L’autre appareil n’a pas pu lire ou écrire son budget. Relancez-y Pécule, puis recommencez.'**
  String get syncJoinPeerFailed;

  /// No description provided for @syncHostInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'La connexion avec le nouvel appareil a été coupée. Gardez Pécule ouvert des deux côtés, puis recommencez là-bas.'**
  String get syncHostInterrupted;

  /// No description provided for @syncHostProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Un appareil a répondu de façon inattendue. Mettez Pécule à jour des deux côtés, puis recommencez là-bas.'**
  String get syncHostProtocol;

  /// No description provided for @syncHostUnsupportedVersion.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils ont des versions de Pécule trop différentes. Mettez-les à jour tous les deux, puis recommencez là-bas.'**
  String get syncHostUnsupportedVersion;

  /// No description provided for @syncHostWrongCode.
  ///
  /// In fr, this message translates to:
  /// **'Un appareil a donné un mauvais code. Vérifiez là-bas les chiffres saisis, puis recommencez.'**
  String get syncHostWrongCode;

  /// No description provided for @syncHostLocalOutdated.
  ///
  /// In fr, this message translates to:
  /// **'Cet appareil a une version de Pécule plus ancienne que le nouveau. Mettez-la à jour ici, puis recommencez.'**
  String get syncHostLocalOutdated;

  /// No description provided for @syncHostPeerOutdated.
  ///
  /// In fr, this message translates to:
  /// **'Le nouvel appareil a une version de Pécule plus ancienne. Mettez-la à jour là-bas, puis recommencez.'**
  String get syncHostPeerOutdated;

  /// No description provided for @syncHostClockSkew.
  ///
  /// In fr, this message translates to:
  /// **'Les horloges des deux appareils ont plus d’un jour d’écart. Réglez la date et l’heure de celui qui se trompe, puis recommencez là-bas.'**
  String get syncHostClockSkew;

  /// No description provided for @syncHostSameDevice.
  ///
  /// In fr, this message translates to:
  /// **'Les deux appareils portent la même identité. Effacez les données de Pécule sur le nouveau dans les réglages de son système, puis recommencez.'**
  String get syncHostSameDevice;

  /// No description provided for @syncHostNotEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Le nouvel appareil contient déjà un budget, et deux budgets ne se mélangent pas. Supprimez-le d’abord là-bas, dans Réglages, Import et export.'**
  String get syncHostNotEmpty;

  /// No description provided for @syncHostTooManyAttempts.
  ///
  /// In fr, this message translates to:
  /// **'Trop d’essais manqués : ce code ne sert plus. Affichez-en un nouveau.'**
  String get syncHostTooManyAttempts;

  /// No description provided for @syncHostOfferExpired.
  ///
  /// In fr, this message translates to:
  /// **'Ce code a expiré. Affichez-en un nouveau.'**
  String get syncHostOfferExpired;

  /// No description provided for @syncHostRefused.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée. Le code reste valable : recommencez là-bas si c’était une erreur.'**
  String get syncHostRefused;

  /// No description provided for @syncHostCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Ce code ne sert plus. Affichez-en un nouveau.'**
  String get syncHostCancelled;

  /// No description provided for @syncHostPeerCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Le nouvel appareil a abandonné. Recommencez là-bas quand vous voulez.'**
  String get syncHostPeerCancelled;

  /// No description provided for @syncHostStoreFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le budget de cet appareil n’a pas pu être lu ou écrit. Libérez de l’espace si besoin, relancez Pécule, puis affichez un nouveau code.'**
  String get syncHostStoreFailed;

  /// No description provided for @syncHostPeerFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le nouvel appareil n’a pas pu écrire le budget. Libérez-y de l’espace si besoin, relancez-y Pécule, puis recommencez.'**
  String get syncHostPeerFailed;

  /// No description provided for @transactionEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’opération'**
  String get transactionEditTitle;

  /// No description provided for @transactionKindGroup.
  ///
  /// In fr, this message translates to:
  /// **'Type d’opération'**
  String get transactionKindGroup;

  /// No description provided for @transactionOut.
  ///
  /// In fr, this message translates to:
  /// **'Sortie'**
  String get transactionOut;

  /// No description provided for @transactionIncome.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get transactionIncome;

  /// No description provided for @transactionSaveAndNew.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer et nouvelle'**
  String get transactionSaveAndNew;

  /// No description provided for @transactionDeleteTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l’opération'**
  String get transactionDeleteTransaction;

  /// No description provided for @transactionNeedAmount.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant.'**
  String get transactionNeedAmount;

  /// No description provided for @transactionChoosePayee.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un tiers'**
  String get transactionChoosePayee;

  /// No description provided for @transactionPayeeHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom du tiers'**
  String get transactionPayeeHint;

  /// No description provided for @transactionTransfers.
  ///
  /// In fr, this message translates to:
  /// **'Virements entre comptes'**
  String get transactionTransfers;

  /// No description provided for @transactionTransferTo.
  ///
  /// In fr, this message translates to:
  /// **'Virement vers {account}'**
  String transactionTransferTo(String account);

  /// No description provided for @transactionTransferFrom.
  ///
  /// In fr, this message translates to:
  /// **'Virement depuis {account}'**
  String transactionTransferFrom(String account);

  /// No description provided for @transactionPayeeGroup.
  ///
  /// In fr, this message translates to:
  /// **'Tiers enregistrés'**
  String get transactionPayeeGroup;

  /// No description provided for @transactionSearchPayee.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher ou saisir un nouveau tiers'**
  String get transactionSearchPayee;

  /// No description provided for @transactionNoPayeeMatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucun tiers ne correspond. Créez-le ci-dessus.'**
  String get transactionNoPayeeMatch;

  /// No description provided for @transactionCreatePayee.
  ///
  /// In fr, this message translates to:
  /// **'Créer « {name} »'**
  String transactionCreatePayee(String name);

  /// No description provided for @transactionPayeeRule.
  ///
  /// In fr, this message translates to:
  /// **'Règle : {category}'**
  String transactionPayeeRule(String category);

  /// No description provided for @transactionLineCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de cette ligne'**
  String get transactionLineCategory;

  /// No description provided for @transactionFromRule.
  ///
  /// In fr, this message translates to:
  /// **'Selon votre règle'**
  String get transactionFromRule;

  /// No description provided for @transactionToAssignHint.
  ///
  /// In fr, this message translates to:
  /// **'Revenu à répartir entre vos catégories'**
  String get transactionToAssignHint;

  /// No description provided for @transactionSplitOption.
  ///
  /// In fr, this message translates to:
  /// **'Ventiler…'**
  String get transactionSplitOption;

  /// No description provided for @transactionSplitAcross.
  ///
  /// In fr, this message translates to:
  /// **'Ventiler sur plusieurs catégories'**
  String get transactionSplitAcross;

  /// No description provided for @transactionSplitHint.
  ///
  /// In fr, this message translates to:
  /// **'Répartir ce montant entre plusieurs catégories'**
  String get transactionSplitHint;

  /// No description provided for @transactionSplitValue.
  ///
  /// In fr, this message translates to:
  /// **'Ventilée sur {count} catégories'**
  String transactionSplitValue(int count);

  /// No description provided for @transactionSplitMark.
  ///
  /// In fr, this message translates to:
  /// **'Opération ventilée'**
  String get transactionSplitMark;

  /// No description provided for @transactionSplitShort.
  ///
  /// In fr, this message translates to:
  /// **'Ventilée · {count} catégories'**
  String transactionSplitShort(int count);

  /// No description provided for @transactionOverspend.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement de {amount} — à couvrir depuis une autre catégorie après l’enregistrement'**
  String transactionOverspend(String amount);

  /// No description provided for @transactionSplit.
  ///
  /// In fr, this message translates to:
  /// **'Ventilation'**
  String get transactionSplit;

  /// No description provided for @transactionRemoveLine.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette ligne'**
  String get transactionRemoveLine;

  /// No description provided for @transactionRest.
  ///
  /// In fr, this message translates to:
  /// **'Reste'**
  String get transactionRest;

  /// No description provided for @transactionFillRest.
  ///
  /// In fr, this message translates to:
  /// **'Reporter le reste sur la dernière ligne'**
  String get transactionFillRest;

  /// No description provided for @transactionLineAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant de cette ligne'**
  String get transactionLineAmount;

  /// No description provided for @transactionChooseAccount.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un compte'**
  String get transactionChooseAccount;

  /// No description provided for @transactionYesterday.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get transactionYesterday;

  /// No description provided for @transactionPreviousDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour précédent'**
  String get transactionPreviousDay;

  /// No description provided for @transactionNextDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour suivant'**
  String get transactionNextDay;

  /// No description provided for @transactionNoFlag.
  ///
  /// In fr, this message translates to:
  /// **'Aucun marqueur'**
  String get transactionNoFlag;

  /// No description provided for @transactionFlagHint.
  ///
  /// In fr, this message translates to:
  /// **'Renommez un marqueur en modifiant son nom.'**
  String get transactionFlagHint;

  /// No description provided for @transactionChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get transactionChoose;

  /// No description provided for @transactionChosen.
  ///
  /// In fr, this message translates to:
  /// **'Choisi'**
  String get transactionChosen;

  /// No description provided for @transactionNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une note'**
  String get transactionNoteHint;

  /// No description provided for @transactionClearedOn.
  ///
  /// In fr, this message translates to:
  /// **'Figure sur le relevé de la banque'**
  String get transactionClearedOn;

  /// No description provided for @transactionClearedOff.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore sur le relevé de la banque'**
  String get transactionClearedOff;

  /// No description provided for @transactionKeep.
  ///
  /// In fr, this message translates to:
  /// **'Conserver'**
  String get transactionKeep;

  /// No description provided for @transactionKeypadMinus.
  ///
  /// In fr, this message translates to:
  /// **'Soustraire'**
  String get transactionKeypadMinus;

  /// No description provided for @transactionNoAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez d’abord un compte'**
  String get transactionNoAccountTitle;

  /// No description provided for @transactionNoAccountText.
  ///
  /// In fr, this message translates to:
  /// **'Une opération se range dans un compte. Créez celui où elle a eu lieu, avec son solde d’aujourd’hui.'**
  String get transactionNoAccountText;

  /// Confirms what was just saved
  ///
  /// In fr, this message translates to:
  /// **'Opération planifiée'**
  String get transactionPlanned;

  /// No description provided for @transactionSaved.
  ///
  /// In fr, this message translates to:
  /// **'Opération enregistrée'**
  String get transactionSaved;

  /// No description provided for @transactionPartOf.
  ///
  /// In fr, this message translates to:
  /// **'Part d’une opération de {amount}'**
  String transactionPartOf(String amount);

  /// No description provided for @transactionLineAmountOf.
  ///
  /// In fr, this message translates to:
  /// **'Montant pour {category}'**
  String transactionLineAmountOf(String category);

  /// In transactionLineAmountOf, a line without a category
  ///
  /// In fr, this message translates to:
  /// **'cette ligne'**
  String get transactionThisLine;

  /// No description provided for @transactionFlagName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du marqueur {color}'**
  String transactionFlagName(String color);

  /// No description provided for @transactionRed.
  ///
  /// In fr, this message translates to:
  /// **'Rouge'**
  String get transactionRed;

  /// No description provided for @transactionOrange.
  ///
  /// In fr, this message translates to:
  /// **'Orange'**
  String get transactionOrange;

  /// No description provided for @transactionGreen.
  ///
  /// In fr, this message translates to:
  /// **'Vert'**
  String get transactionGreen;

  /// No description provided for @transactionBlue.
  ///
  /// In fr, this message translates to:
  /// **'Bleu'**
  String get transactionBlue;

  /// No description provided for @transactionTeal.
  ///
  /// In fr, this message translates to:
  /// **'Turquoise'**
  String get transactionTeal;

  /// No description provided for @transactionGray.
  ///
  /// In fr, this message translates to:
  /// **'Gris'**
  String get transactionGray;

  /// No description provided for @transactionDeleteText.
  ///
  /// In fr, this message translates to:
  /// **'{payee} · {amount}. Son montant revient à la catégorie et au solde du compte. Vous pouvez annuler depuis l’historique.'**
  String transactionDeleteText(String payee, String amount);

  /// No description provided for @transactionDeleteTransferText.
  ///
  /// In fr, this message translates to:
  /// **'{payee} · {amount}. Le virement disparaît des deux comptes. Vous pouvez annuler depuis l’historique.'**
  String transactionDeleteTransferText(String payee, String amount);

  /// No description provided for @ynabTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre depuis YNAB'**
  String get ynabTitle;

  /// No description provided for @ynabExit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter la reprise'**
  String get ynabExit;

  /// No description provided for @ynabSourceTitle.
  ///
  /// In fr, this message translates to:
  /// **'D’où reprendre votre budget ?'**
  String get ynabSourceTitle;

  /// No description provided for @ynabSourceText.
  ///
  /// In fr, this message translates to:
  /// **'Pécule ne fait que lire : rien n’est modifié ni supprimé dans YNAB.'**
  String get ynabSourceText;

  /// No description provided for @ynabSourceGroup.
  ///
  /// In fr, this message translates to:
  /// **'Source de la reprise'**
  String get ynabSourceGroup;

  /// No description provided for @ynabFileSource.
  ///
  /// In fr, this message translates to:
  /// **'Fichier d’export'**
  String get ynabFileSource;

  /// No description provided for @ynabFileSourceText.
  ///
  /// In fr, this message translates to:
  /// **'Le plus simple. Tout se passe hors ligne, sans rien connecter.'**
  String get ynabFileSourceText;

  /// No description provided for @ynabApiSource.
  ///
  /// In fr, this message translates to:
  /// **'Accès direct, avec un jeton'**
  String get ynabApiSource;

  /// No description provided for @ynabApiSourceText.
  ///
  /// In fr, this message translates to:
  /// **'Le plus complet : objectifs et opérations planifiées suivent aussi.'**
  String get ynabApiSourceText;

  /// No description provided for @ynabPickFile.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l’archive exportée de YNAB'**
  String get ynabPickFile;

  /// No description provided for @ynabPickFileText.
  ///
  /// In fr, this message translates to:
  /// **'L’archive .zip telle quelle, ou ses deux fichiers : le plan et le registre.'**
  String get ynabPickFileText;

  /// No description provided for @ynabRemoveFile.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’archive'**
  String get ynabRemoveFile;

  /// No description provided for @ynabFileTypes.
  ///
  /// In fr, this message translates to:
  /// **'Export YNAB'**
  String get ynabFileTypes;

  /// No description provided for @ynabPlan.
  ///
  /// In fr, this message translates to:
  /// **'Plan'**
  String get ynabPlan;

  /// No description provided for @ynabRegister.
  ///
  /// In fr, this message translates to:
  /// **'Registre'**
  String get ynabRegister;

  /// No description provided for @ynabPlanFound.
  ///
  /// In fr, this message translates to:
  /// **'{months, plural, one{{months} mois} other{{months} mois}} · {categories, plural, one{{categories} catégorie} other{{categories} catégories}}'**
  String ynabPlanFound(int months, int categories);

  /// No description provided for @ynabRegisterFound.
  ///
  /// In fr, this message translates to:
  /// **'{operations, plural, one{{operations} opération} other{{operations} opérations}} · {accounts, plural, one{{accounts} compte} other{{accounts} comptes}}'**
  String ynabRegisterFound(int operations, int accounts);

  /// No description provided for @ynabHowFile.
  ///
  /// In fr, this message translates to:
  /// **'Obtenir l’export'**
  String get ynabHowFile;

  /// No description provided for @ynabNotYnab.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas un export de YNAB : il n’a ni plan ni registre.'**
  String get ynabNotYnab;

  /// No description provided for @ynabNoRegister.
  ///
  /// In fr, this message translates to:
  /// **'Il manque le registre, le fichier des opérations. Donnez l’archive entière, ou ses deux fichiers ensemble.'**
  String get ynabNoRegister;

  /// No description provided for @ynabNoPlan.
  ///
  /// In fr, this message translates to:
  /// **'Il manque le plan, le fichier des catégories. Donnez l’archive entière, ou ses deux fichiers ensemble.'**
  String get ynabNoPlan;

  /// No description provided for @ynabBadArchive.
  ///
  /// In fr, this message translates to:
  /// **'Cette archive ne s’ouvre pas. Téléchargez-la de nouveau depuis YNAB.'**
  String get ynabBadArchive;

  /// No description provided for @ynabToken.
  ///
  /// In fr, this message translates to:
  /// **'Jeton d’accès personnel'**
  String get ynabToken;

  /// No description provided for @ynabTokenField.
  ///
  /// In fr, this message translates to:
  /// **'Jeton d’accès personnel YNAB'**
  String get ynabTokenField;

  /// No description provided for @ynabTokenHint.
  ///
  /// In fr, this message translates to:
  /// **'Collez le jeton ici'**
  String get ynabTokenHint;

  /// No description provided for @ynabReadPlans.
  ///
  /// In fr, this message translates to:
  /// **'Lire mes plans'**
  String get ynabReadPlans;

  /// No description provided for @ynabReread.
  ///
  /// In fr, this message translates to:
  /// **'Relire'**
  String get ynabReread;

  /// No description provided for @ynabReading.
  ///
  /// In fr, this message translates to:
  /// **'Lecture…'**
  String get ynabReading;

  /// No description provided for @ynabPlansFound.
  ///
  /// In fr, this message translates to:
  /// **'Jeton valide · {count, plural, one{{count} plan trouvé} other{{count} plans trouvés}}'**
  String ynabPlansFound(int count);

  /// No description provided for @ynabPlanToTake.
  ///
  /// In fr, this message translates to:
  /// **'Plan à reprendre'**
  String get ynabPlanToTake;

  /// No description provided for @ynabModified.
  ///
  /// In fr, this message translates to:
  /// **'Modifié le {day}'**
  String ynabModified(String day);

  /// No description provided for @ynabHowToken.
  ///
  /// In fr, this message translates to:
  /// **'Créer le jeton'**
  String get ynabHowToken;

  /// No description provided for @ynabTokenNote.
  ///
  /// In fr, this message translates to:
  /// **'Le jeton sert à une seule lecture, depuis cet appareil. Il n’est ni enregistré ni envoyé à vos autres appareils. Vous pouvez le révoquer dans YNAB dès la reprise terminée.'**
  String get ynabTokenNote;

  /// No description provided for @ynabBadToken.
  ///
  /// In fr, this message translates to:
  /// **'YNAB refuse ce jeton. Vérifiez qu’il est copié en entier, ou créez-en un autre.'**
  String get ynabBadToken;

  /// No description provided for @ynabTooMany.
  ///
  /// In fr, this message translates to:
  /// **'YNAB limite un jeton à 200 demandes par heure. Réessayez un peu plus tard.'**
  String get ynabTooMany;

  /// No description provided for @ynabNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Ce plan n’existe plus dans YNAB. Relisez vos plans.'**
  String get ynabNotFound;

  /// No description provided for @ynabUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'YNAB ne répond pas. Vérifiez la connexion de cet appareil, puis réessayez.'**
  String get ynabUnreachable;

  /// No description provided for @ynabNoPlans.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte YNAB n’a aucun plan à reprendre.'**
  String get ynabNoPlans;

  /// No description provided for @ynabCompareTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce que chaque source reprend'**
  String get ynabCompareTitle;

  /// No description provided for @ynabCompareTable.
  ///
  /// In fr, this message translates to:
  /// **'Contenu repris selon la source'**
  String get ynabCompareTable;

  /// No description provided for @ynabContent.
  ///
  /// In fr, this message translates to:
  /// **'Contenu'**
  String get ynabContent;

  /// No description provided for @ynabTokenShort.
  ///
  /// In fr, this message translates to:
  /// **'Jeton'**
  String get ynabTokenShort;

  /// No description provided for @ynabCarried.
  ///
  /// In fr, this message translates to:
  /// **'Repris'**
  String get ynabCarried;

  /// No description provided for @ynabPartly.
  ///
  /// In fr, this message translates to:
  /// **'Repris en partie'**
  String get ynabPartly;

  /// No description provided for @ynabNotCarried.
  ///
  /// In fr, this message translates to:
  /// **'Non repris'**
  String get ynabNotCarried;

  /// No description provided for @ynabCompareAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes, soldes et opérations'**
  String get ynabCompareAccounts;

  /// No description provided for @ynabComparePayees.
  ///
  /// In fr, this message translates to:
  /// **'Tiers, notes, pointage'**
  String get ynabComparePayees;

  /// No description provided for @ynabCompareCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories, groupes, attributions de chaque mois'**
  String get ynabCompareCategories;

  /// No description provided for @ynabCompareSplits.
  ///
  /// In fr, this message translates to:
  /// **'Ventilations'**
  String get ynabCompareSplits;

  /// No description provided for @ynabCompareSplitsNote.
  ///
  /// In fr, this message translates to:
  /// **'Chaque part devient une opération'**
  String get ynabCompareSplitsNote;

  /// No description provided for @ynabCompareTypes.
  ///
  /// In fr, this message translates to:
  /// **'Type de chaque compte'**
  String get ynabCompareTypes;

  /// No description provided for @ynabCompareTypesNote.
  ///
  /// In fr, this message translates to:
  /// **'Absent du fichier : à confirmer à l’étape suivante'**
  String get ynabCompareTypesNote;

  /// No description provided for @ynabCompareHidden.
  ///
  /// In fr, this message translates to:
  /// **'Catégories masquées'**
  String get ynabCompareHidden;

  /// No description provided for @ynabCompareHiddenNote.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier ne dit pas lesquelles le sont'**
  String get ynabCompareHiddenNote;

  /// No description provided for @ynabContentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Voici ce qui a été lu'**
  String get ynabContentTitle;

  /// No description provided for @ynabContentFromPlan.
  ///
  /// In fr, this message translates to:
  /// **'Tout vient du plan « {plan} ». Décochez ce que vous ne voulez pas reprendre.'**
  String ynabContentFromPlan(String plan);

  /// No description provided for @ynabContentFromFile.
  ///
  /// In fr, this message translates to:
  /// **'Tout vient des deux fichiers de l’archive. Décochez ce que vous ne voulez pas reprendre.'**
  String get ynabContentFromFile;

  /// No description provided for @ynabAccountsKept.
  ///
  /// In fr, this message translates to:
  /// **'{kept} sur {all} repris'**
  String ynabAccountsKept(int kept, int all);

  /// No description provided for @ynabTake.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre {name}'**
  String ynabTake(String name);

  /// No description provided for @ynabClosed.
  ///
  /// In fr, this message translates to:
  /// **'Clôturé'**
  String get ynabClosed;

  /// No description provided for @ynabTypeOf.
  ///
  /// In fr, this message translates to:
  /// **'Type du compte {name}'**
  String ynabTypeOf(String name);

  /// No description provided for @ynabTypeNote.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier ne dit pas de quel type est chaque compte : il est déduit du nom et des opérations. Corrigez-le si besoin, surtout pour les cartes et les comptes de suivi.'**
  String get ynabTypeNote;

  /// No description provided for @ynabBanks.
  ///
  /// In fr, this message translates to:
  /// **'Banques connectées'**
  String get ynabBanks;

  /// No description provided for @ynabBanksText.
  ///
  /// In fr, this message translates to:
  /// **'Vos banques restent connectées. Choisissez le compte repris de YNAB que chaque compte bancaire alimentera. Les opérations déjà dans YNAB sont reconnues, pas ajoutées deux fois.'**
  String get ynabBanksText;

  /// No description provided for @ynabLinkLater.
  ///
  /// In fr, this message translates to:
  /// **'Lier plus tard'**
  String get ynabLinkLater;

  /// No description provided for @ynabCategoriesHint.
  ///
  /// In fr, this message translates to:
  /// **'{groups, plural, one{{groups} groupe} other{{groups} groupes}} · {categories, plural, one{{categories} catégorie} other{{categories} catégories}}'**
  String ynabCategoriesHint(int groups, int categories);

  /// No description provided for @ynabCardPaymentsTo.
  ///
  /// In fr, this message translates to:
  /// **'Pas repris : la dépense à la carte est prise sur ses catégories'**
  String get ynabCardPaymentsTo;

  /// No description provided for @ynabTakeHidden.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Reprendre la catégorie masquée} other{Reprendre les {count} catégories masquées}}'**
  String ynabTakeHidden(int count);

  /// No description provided for @ynabHiddenText.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Elle arrive masquée, avec son historique.} other{Elles arrivent masquées, avec leur historique.}}'**
  String ynabHiddenText(int count);

  /// No description provided for @ynabWords.
  ///
  /// In fr, this message translates to:
  /// **'Les mots changent, pas les données'**
  String get ynabWords;

  /// No description provided for @ynabCheckTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier avant de reprendre'**
  String get ynabCheckTitle;

  /// No description provided for @ynabCheckText.
  ///
  /// In fr, this message translates to:
  /// **'Les soldes calculés par Pécule sont comparés à ceux de YNAB, compte par compte.'**
  String get ynabCheckText;

  /// No description provided for @ynabHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique à reprendre'**
  String get ynabHistory;

  /// No description provided for @ynabAllHistory.
  ///
  /// In fr, this message translates to:
  /// **'Tout l’historique'**
  String get ynabAllHistory;

  /// No description provided for @ynabAllHistoryText.
  ///
  /// In fr, this message translates to:
  /// **'{months, plural, one{{months} mois} other{{months} mois}}, depuis {since}. Statistiques complètes dès le premier jour.'**
  String ynabAllHistoryText(int months, String since);

  /// No description provided for @ynabSinceYear.
  ///
  /// In fr, this message translates to:
  /// **'Depuis le 1er janvier {year}'**
  String ynabSinceYear(int year);

  /// No description provided for @ynabSinceYearText.
  ///
  /// In fr, this message translates to:
  /// **'Un solde de départ par compte remplace ce qui précède.'**
  String get ynabSinceYearText;

  /// No description provided for @ynabBalancesOnly.
  ///
  /// In fr, this message translates to:
  /// **'Les soldes seulement'**
  String get ynabBalancesOnly;

  /// No description provided for @ynabBalancesOnlyText.
  ///
  /// In fr, this message translates to:
  /// **'Un nouveau départ : comptes, catégories et attributions du mois en cours.'**
  String get ynabBalancesOnlyText;

  /// No description provided for @ynabOperationsShort.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune op.} other{{count} op.}}'**
  String ynabOperationsShort(int count);

  /// No description provided for @ynabNameNote.
  ///
  /// In fr, this message translates to:
  /// **'Le nom que porte le budget dans Pécule, sur tous vos appareils.'**
  String get ynabNameNote;

  /// No description provided for @ynabNameMissing.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom au budget.'**
  String get ynabNameMissing;

  /// No description provided for @ynabReplaceNote.
  ///
  /// In fr, this message translates to:
  /// **'La reprise remplace le budget de cet appareil, en une seule action : « Annuler » le remet tel qu’il était.'**
  String get ynabReplaceNote;

  /// No description provided for @ynabBalanceCheck.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle des soldes'**
  String get ynabBalanceCheck;

  /// No description provided for @ynabBalanceTable.
  ///
  /// In fr, this message translates to:
  /// **'Soldes dans YNAB et dans Pécule'**
  String get ynabBalanceTable;

  /// No description provided for @ynabSame.
  ///
  /// In fr, this message translates to:
  /// **'Identiques'**
  String get ynabSame;

  /// No description provided for @ynabDiffer.
  ///
  /// In fr, this message translates to:
  /// **'Différents'**
  String get ynabDiffer;

  /// No description provided for @ynabNotGiven.
  ///
  /// In fr, this message translates to:
  /// **'Non fourni'**
  String get ynabNotGiven;

  /// No description provided for @ynabMismatch.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Un montant diffère de YNAB.} other{{count} montants diffèrent de YNAB.}}'**
  String ynabMismatch(int count);

  /// No description provided for @ynabToAssignNotGiven.
  ///
  /// In fr, this message translates to:
  /// **'L’export fichier ne donne pas le reste à attribuer de YNAB : celui de Pécule est calculé à partir des attributions et des opérations.'**
  String get ynabToAssignNotGiven;

  /// No description provided for @ynabToAssignCards.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui était attribué aux paiements des cartes revient au reste à attribuer : Pécule n’a pas ces catégories.'**
  String get ynabToAssignCards;

  /// No description provided for @ynabToAssignChoices.
  ///
  /// In fr, this message translates to:
  /// **'Les comptes ou catégories laissés de côté changent le reste à attribuer.'**
  String get ynabToAssignChoices;

  /// No description provided for @ynabTodo.
  ///
  /// In fr, this message translates to:
  /// **'À refaire à la main'**
  String get ynabTodo;

  /// No description provided for @ynabTodoGoalsText.
  ///
  /// In fr, this message translates to:
  /// **'L’export fichier ne les contient pas. Les catégories arrivent sans objectif.'**
  String get ynabTodoGoalsText;

  /// No description provided for @ynabTodoScheduledText.
  ///
  /// In fr, this message translates to:
  /// **'Absentes du registre exporté : à recréer dans Planifiées.'**
  String get ynabTodoScheduledText;

  /// No description provided for @ynabSkippedGoals.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} objectif non repris} other{{count} objectifs non repris}}'**
  String ynabSkippedGoals(int count);

  /// No description provided for @ynabSkippedScheduled.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération planifiée non reprise} other{{count} opérations planifiées non reprises}}'**
  String ynabSkippedScheduled(int count);

  /// No description provided for @ynabUseToken.
  ///
  /// In fr, this message translates to:
  /// **'Les reprendre aussi, avec un jeton d’accès'**
  String get ynabUseToken;

  /// No description provided for @ynabAllIn.
  ///
  /// In fr, this message translates to:
  /// **'Repris aussi grâce au jeton : {goals, plural, one{{goals} objectif} other{{goals} objectifs}} et {scheduled, plural, one{{scheduled} opération planifiée} other{{scheduled} opérations planifiées}}. Rien à refaire à la main.'**
  String ynabAllIn(int goals, int scheduled);

  /// No description provided for @ynabDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budget repris'**
  String get ynabDoneTitle;

  /// No description provided for @ynabDoneMatch.
  ///
  /// In fr, this message translates to:
  /// **'Les soldes concordent avec YNAB. Votre abonnement et vos données là-bas ne sont pas touchés.'**
  String get ynabDoneMatch;

  /// No description provided for @ynabDoneText.
  ///
  /// In fr, this message translates to:
  /// **'Votre abonnement et vos données dans YNAB ne sont pas touchés.'**
  String get ynabDoneText;

  /// No description provided for @ynabOpeningsOnly.
  ///
  /// In fr, this message translates to:
  /// **'Soldes de départ'**
  String get ynabOpeningsOnly;

  /// No description provided for @ynabDoneExtras.
  ///
  /// In fr, this message translates to:
  /// **'Objectifs · planifiées'**
  String get ynabDoneExtras;

  /// No description provided for @ynabOpenBudget.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le budget'**
  String get ynabOpenBudget;

  /// No description provided for @ynabOpenBank.
  ///
  /// In fr, this message translates to:
  /// **'Connecter ma banque'**
  String get ynabOpenBank;

  /// No description provided for @ynabOpenDevices.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter mes autres appareils'**
  String get ynabOpenDevices;

  /// No description provided for @ynabSource.
  ///
  /// In fr, this message translates to:
  /// **'Source'**
  String get ynabSource;

  /// No description provided for @ynabTokenSource.
  ///
  /// In fr, this message translates to:
  /// **'Jeton d’accès'**
  String get ynabTokenSource;

  /// No description provided for @ynabToChoose.
  ///
  /// In fr, this message translates to:
  /// **'À choisir'**
  String get ynabToChoose;

  /// No description provided for @ynabDestination.
  ///
  /// In fr, this message translates to:
  /// **'Destination'**
  String get ynabDestination;

  /// No description provided for @ynabReplacesBudget.
  ///
  /// In fr, this message translates to:
  /// **'Remplace ce budget'**
  String get ynabReplacesBudget;

  /// No description provided for @ynabBalancesOn.
  ///
  /// In fr, this message translates to:
  /// **'Soldes au {day}'**
  String ynabBalancesOn(String day);

  /// No description provided for @ynabOperations.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Soldes de départ seulement} one{{count} opération} other{{count} opérations}}'**
  String ynabOperations(int count);

  /// No description provided for @ynabAccountsOf.
  ///
  /// In fr, this message translates to:
  /// **'{kept} sur {all}'**
  String ynabAccountsOf(int kept, int all);

  /// No description provided for @ynabBarText.
  ///
  /// In fr, this message translates to:
  /// **'{source} · {accounts, plural, one{{accounts} compte} other{{accounts} comptes}} · {operations}'**
  String ynabBarText(String source, int accounts, String operations);

  /// No description provided for @ynabNextSource.
  ///
  /// In fr, this message translates to:
  /// **'Pécule lit le contenu et vous montre les comptes et les catégories trouvés. Rien n’est encore créé.'**
  String get ynabNextSource;

  /// No description provided for @ynabNextContent.
  ///
  /// In fr, this message translates to:
  /// **'Vous choisissez la profondeur d’historique, puis les soldes sont comparés à ceux de YNAB.'**
  String get ynabNextContent;

  /// No description provided for @ynabNextCheck.
  ///
  /// In fr, this message translates to:
  /// **'Le budget est créé sur cet appareil. Vos autres appareils le recevront à leur prochaine synchro.'**
  String get ynabNextCheck;

  /// No description provided for @ynabReadContent.
  ///
  /// In fr, this message translates to:
  /// **'Lire le contenu'**
  String get ynabReadContent;

  /// No description provided for @ynabTakeOver.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre le budget'**
  String get ynabTakeOver;

  /// No description provided for @ynabTakingOver.
  ///
  /// In fr, this message translates to:
  /// **'Reprise en cours…'**
  String get ynabTakingOver;

  /// No description provided for @ynabTakingOverShort.
  ///
  /// In fr, this message translates to:
  /// **'Reprise…'**
  String get ynabTakingOverShort;

  /// No description provided for @ynabWriting.
  ///
  /// In fr, this message translates to:
  /// **'Écriture du budget sur cet appareil…'**
  String get ynabWriting;

  /// No description provided for @ynabReadingContent.
  ///
  /// In fr, this message translates to:
  /// **'Lecture du contenu…'**
  String get ynabReadingContent;

  /// No description provided for @ynabFailed.
  ///
  /// In fr, this message translates to:
  /// **'La reprise n’a pas pu être enregistrée. Rien n’a été modifié.'**
  String get ynabFailed;

  /// No description provided for @ynabFromImport.
  ///
  /// In fr, this message translates to:
  /// **'Vous venez de YNAB ?'**
  String get ynabFromImport;

  /// No description provided for @ynabFromImportText.
  ///
  /// In fr, this message translates to:
  /// **'Reprenez tout le budget d’un coup plutôt qu’un compte à la fois.'**
  String get ynabFromImportText;

  /// No description provided for @ynabStepCheck.
  ///
  /// In fr, this message translates to:
  /// **'Vérification'**
  String get ynabStepCheck;

  /// No description provided for @ynabStepSourceLong.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la source'**
  String get ynabStepSourceLong;

  /// No description provided for @ynabStepContentLong.
  ///
  /// In fr, this message translates to:
  /// **'Comptes et catégories'**
  String get ynabStepContentLong;

  /// No description provided for @ynabDetected.
  ///
  /// In fr, this message translates to:
  /// **'Détecté : colonnes séparées par des {separator, select, tab{tabulations} other{virgules}}, {decimal, select, comma{virgule décimale} other{point décimal}}, dates au format {dates}.'**
  String ynabDetected(String separator, String decimal, String dates);

  /// No description provided for @ynabFileHow1.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez YNAB dans un navigateur : l’export n’existe pas dans ses applications mobiles.'**
  String get ynabFileHow1;

  /// No description provided for @ynabFileHow2.
  ///
  /// In fr, this message translates to:
  /// **'Cliquez sur le nom du plan, en haut à gauche, puis sur « Export Plan ».'**
  String get ynabFileHow2;

  /// No description provided for @ynabFileHow3.
  ///
  /// In fr, this message translates to:
  /// **'Donnez ici l’archive téléchargée, telle quelle.'**
  String get ynabFileHow3;

  /// No description provided for @ynabApiHow1.
  ///
  /// In fr, this message translates to:
  /// **'Dans YNAB sur le web, ouvrez « Account Settings », puis « Developer Settings ».'**
  String get ynabApiHow1;

  /// No description provided for @ynabApiHow2.
  ///
  /// In fr, this message translates to:
  /// **'Sous « Personal Access Tokens », créez un jeton avec « New Token ». Un compte créé avec Google ou Apple doit d’abord se donner un mot de passe.'**
  String get ynabApiHow2;

  /// No description provided for @ynabApiHow3.
  ///
  /// In fr, this message translates to:
  /// **'Copiez-le aussitôt : YNAB ne l’affiche en clair qu’une seule fois.'**
  String get ynabApiHow3;

  /// No description provided for @ynabFilesFound.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} fichier reconnu} other{{count} fichiers reconnus}}'**
  String ynabFilesFound(int count);

  /// No description provided for @ynabOperationCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération} other{{count} opérations}}'**
  String ynabOperationCount(int count);

  /// No description provided for @ynabOffBudget.
  ///
  /// In fr, this message translates to:
  /// **'{operations} · hors budget'**
  String ynabOffBudget(String operations);

  /// Under the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{compte} other{comptes}}'**
  String ynabAccountWord(int count);

  /// Under the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{catégorie} other{catégories}}'**
  String ynabCategoryWord(int count);

  /// Under the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{opération} other{opérations}}'**
  String ynabOperationWord(int count);

  /// Under the count
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{mois de budget} other{mois de budget}}'**
  String ynabMonthWord(int count);

  /// No description provided for @ynabAllMatch.
  ///
  /// In fr, this message translates to:
  /// **'Tout concorde au centime : {accounts, plural, one{{accounts} compte} other{{accounts} comptes}}.'**
  String ynabAllMatch(int accounts);

  /// No description provided for @ynabAllMatchToAssign.
  ///
  /// In fr, this message translates to:
  /// **'Tout concorde au centime : {accounts, plural, one{{accounts} compte} other{{accounts} comptes}} et le reste à attribuer.'**
  String ynabAllMatchToAssign(int accounts);

  /// No description provided for @ynabSkippedGoalsText.
  ///
  /// In fr, this message translates to:
  /// **'{names} : Pécule ne suit pas ce genre d’objectif.'**
  String ynabSkippedGoalsText(String names);

  /// No description provided for @ynabSkippedScheduledText.
  ///
  /// In fr, this message translates to:
  /// **'{names} : {count, plural, one{ventilée} other{ventilées}} ou d’un rythme que Pécule ne connaît pas.'**
  String ynabSkippedScheduledText(String names, int count);

  /// No description provided for @ynabSourceMark.
  ///
  /// In fr, this message translates to:
  /// **'{source} : {mark}'**
  String ynabSourceMark(String source, String mark);

  /// No description provided for @updateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle version'**
  String get updateTitle;

  /// No description provided for @updateOffer.
  ///
  /// In fr, this message translates to:
  /// **'La version {version} est disponible ({size}). Pécule se ferme pour l’installer, et votre budget reste tel quel.'**
  String updateOffer(String version, String size);

  /// No description provided for @updateInstall.
  ///
  /// In fr, this message translates to:
  /// **'Installer'**
  String get updateInstall;

  /// No description provided for @updateDownloading.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement : {received} sur {total}'**
  String updateDownloading(String received, String total);

  /// No description provided for @updateConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez l’installation dans la fenêtre d’Android. Pécule se ferme ensuite.'**
  String get updateConfirm;

  /// No description provided for @updateUnreachable.
  ///
  /// In fr, this message translates to:
  /// **'Le téléchargement n’a pas abouti. Vérifiez la connexion et l’espace libre, puis réessayez.'**
  String get updateUnreachable;

  /// No description provided for @updateDamaged.
  ///
  /// In fr, this message translates to:
  /// **'Le fichier reçu n’est pas celui qui était attendu : il a été supprimé. Réessayez plus tard.'**
  String get updateDamaged;

  /// No description provided for @updateCancelled.
  ///
  /// In fr, this message translates to:
  /// **'L’installation a été annulée.'**
  String get updateCancelled;

  /// No description provided for @updateConflict.
  ///
  /// In fr, this message translates to:
  /// **'Android refuse cette mise à jour : elle n’est pas signée comme la version installée, qui reste en place.'**
  String get updateConflict;

  /// No description provided for @updateRefused.
  ///
  /// In fr, this message translates to:
  /// **'Android n’a pas pu installer la mise à jour. La version actuelle reste en place.'**
  String get updateRefused;

  /// No description provided for @updateNone.
  ///
  /// In fr, this message translates to:
  /// **'Pécule est à jour.'**
  String get updateNone;

  /// No description provided for @updateRow.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour'**
  String get updateRow;

  /// No description provided for @updateAvailable.
  ///
  /// In fr, this message translates to:
  /// **'La version {version} est disponible.'**
  String updateAvailable(String version);

  /// No description provided for @updateCheck.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In fr, this message translates to:
  /// **'Recherche en cours…'**
  String get updateChecking;

  /// No description provided for @updateCheckFailed.
  ///
  /// In fr, this message translates to:
  /// **'La vérification a échoué. Réessayez plus tard.'**
  String get updateCheckFailed;

  /// No description provided for @updateAuto.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier automatiquement'**
  String get updateAuto;

  /// No description provided for @updateAutoDesc.
  ///
  /// In fr, this message translates to:
  /// **'Une fois par jour, Pécule demande à GitHub quelle est la dernière version. Rien de votre budget n’est envoyé.'**
  String get updateAutoDesc;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
