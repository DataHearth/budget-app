// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String commonSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String commonSelect(String name) {
    return 'Select $name';
  }

  @override
  String get commonKeep => 'Keep';

  @override
  String get commonNotYet => 'This screen is not available yet.';

  @override
  String commonUndo(String label) {
    return 'Undo: $label';
  }

  @override
  String commonLabelValue(String label, String value) {
    return '$label: $value';
  }

  @override
  String commonOverspentBy(String amount) {
    return 'Overspent by $amount';
  }

  @override
  String commonAndOthers(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count others',
      one: '$count other',
    );
    return '$names and $_temp0';
  }

  @override
  String get commonEveryDay => 'Every day';

  @override
  String get commonEveryWeek => 'Every week';

  @override
  String get commonEveryMonth => 'Every month';

  @override
  String get commonEveryYear => 'Every year';

  @override
  String commonFileBytes(int count) {
    return '$count bytes';
  }

  @override
  String commonFileKilobytes(int count) {
    return '$count KB';
  }

  @override
  String commonFileMegabytes(String count) {
    return '$count MB';
  }

  @override
  String commonWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions waiting',
      one: '1 transaction waiting',
      zero: 'No transactions waiting',
    );
    return '$_temp0';
  }

  @override
  String commonUncategorized(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0 without a category';
  }

  @override
  String get commonDone => 'Done';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonName => 'Name';

  @override
  String get commonCategoryName => 'Category name';

  @override
  String get commonAvailable => 'Available';

  @override
  String get commonSpent => 'Spent';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonNote => 'Note';

  @override
  String get commonBudget => 'Budget';

  @override
  String get commonThisMonth => 'This month';

  @override
  String get commonPeriod => 'Period';

  @override
  String get commonDate => 'Date';

  @override
  String get commonPayee => 'Payee';

  @override
  String get commonAccount => 'Account';

  @override
  String get commonAmount => 'Amount';

  @override
  String get commonToReview => 'To review';

  @override
  String get commonEraseDigit => 'Delete the last digit';

  @override
  String get commonLeftToAssign => 'Left to assign';

  @override
  String get commonChooseCategory => 'Choose a category';

  @override
  String get commonPreviousMonth => 'Previous month';

  @override
  String get commonNextMonth => 'Next month';

  @override
  String get commonCategory => 'Category';

  @override
  String get commonGoal => 'Goal';

  @override
  String get commonSeeAll => 'See all';

  @override
  String get commonNoSpending => 'No spending this month.';

  @override
  String get commonBackToBudget => 'Back to budget';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDue => 'Due';

  @override
  String get commonImportFile => 'Import a file';

  @override
  String get commonBackToAccounts => 'Back to accounts';

  @override
  String get commonClose => 'Close';

  @override
  String get commonBack => 'Back';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonImport => 'Import';

  @override
  String get commonAddAccount => 'Add an account';

  @override
  String get commonBankLabel => 'Bank description';

  @override
  String get commonStatus => 'Status';

  @override
  String get commonOutflows => 'Outflow';

  @override
  String get commonInflows => 'Inflow';

  @override
  String get commonFile => 'File';

  @override
  String get commonType => 'Type';

  @override
  String get commonOpenReview => 'Open “To review”';

  @override
  String get commonScheduled => 'Scheduled';

  @override
  String get commonScheduledTransactions => 'Scheduled transactions';

  @override
  String get commonSelectAll => 'Select all';

  @override
  String get commonLater => 'Later';

  @override
  String get commonDeleteTransaction => 'Delete this transaction?';

  @override
  String get commonNoPayee => 'No payee';

  @override
  String get commonTransfer => 'Transfer';

  @override
  String get commonToAssign => 'To assign';

  @override
  String get commonNoCategory => 'No category';

  @override
  String get commonAccounts => 'Accounts';

  @override
  String get commonAllAccounts => 'All accounts';

  @override
  String get commonStatistics => 'Statistics';

  @override
  String get commonBank => 'Bank';

  @override
  String get commonBankSync => 'Bank sync';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonMore => 'More';

  @override
  String get commonNewBudget => 'New budget';

  @override
  String get commonExportFailed => 'The export could not be saved';

  @override
  String get commonCategories => 'Categories';

  @override
  String get commonToday => 'Today';

  @override
  String get commonGoals => 'Goals';

  @override
  String get commonGroup => 'Group';

  @override
  String get commonAssets => 'Assets';

  @override
  String get commonDebts => 'Debts';

  @override
  String get commonNetWorth => 'Net worth';

  @override
  String get commonBalance => 'Balance';

  @override
  String get commonTransactions => 'Transactions';

  @override
  String get commonBudgetName => 'Budget name';

  @override
  String get commonCurrency => 'Currency';

  @override
  String get commonNumberFormat => 'Number format';

  @override
  String get commonWeekStart => 'First day of the week';

  @override
  String get commonMonthStart => 'Start of the budget month';

  @override
  String get commonExport => 'Export';

  @override
  String get commonNever => 'Never';

  @override
  String get commonFrequency => 'Frequency';

  @override
  String get commonRestore => 'Restore';

  @override
  String get commonShow => 'Show';

  @override
  String get commonSearchPayee => 'Search for a payee';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonBankFileText =>
      'CSV, OFX, QFX or QIF downloaded from your bank.';

  @override
  String get commonYnabBudget => 'Import a YNAB budget';

  @override
  String get commonTracking => 'Tracking';

  @override
  String get commonSync => 'Sync';

  @override
  String get commonConnectBank => 'Connect a bank';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonManualAccount => 'Manual account';

  @override
  String get commonCurrentBalance => 'Current balance';

  @override
  String get commonUncleared => 'Uncleared';

  @override
  String get commonReconcile => 'Reconcile';

  @override
  String get commonReconcileShort => 'Reconcile';

  @override
  String get commonNoTransactions => 'No transactions yet.';

  @override
  String get commonNotAnAmount => 'This is not an amount.';

  @override
  String get commonNewTransaction => 'New transaction';

  @override
  String get commonFlag => 'Flag';

  @override
  String get commonOutflow => 'Outflow';

  @override
  String get commonInflow => 'Inflow';

  @override
  String get commonCleared => 'Cleared';

  @override
  String get commonMerge => 'Merge';

  @override
  String get commonKeepBoth => 'Keep both';

  @override
  String get commonCategorize => 'Categorize';

  @override
  String get commonApprove => 'Approve';

  @override
  String get commonAddLine => 'Add a line';

  @override
  String get commonPairedDevices => 'Paired devices';

  @override
  String dateMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'January',
      '2': 'February',
      '3': 'March',
      '4': 'April',
      '5': 'May',
      '6': 'June',
      '7': 'July',
      '8': 'August',
      '9': 'September',
      '10': 'October',
      '11': 'November',
      'other': 'December',
    });
    return '$_temp0';
  }

  @override
  String dateShortMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'Jan',
      '2': 'Feb',
      '3': 'Mar',
      '4': 'Apr',
      '5': 'May',
      '6': 'Jun',
      '7': 'Jul',
      '8': 'Aug',
      '9': 'Sep',
      '10': 'Oct',
      '11': 'Nov',
      'other': 'Dec',
    });
    return '$_temp0';
  }

  @override
  String dateWeekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      '1': 'Monday',
      '2': 'Tuesday',
      '3': 'Wednesday',
      '4': 'Thursday',
      '5': 'Friday',
      '6': 'Saturday',
      'other': 'Sunday',
    });
    return '$_temp0';
  }

  @override
  String dateShortWeekday(String weekday) {
    String _temp0 = intl.Intl.selectLogic(weekday, {
      '1': 'Mon',
      '2': 'Tue',
      '3': 'Wed',
      '4': 'Thu',
      '5': 'Fri',
      '6': 'Sat',
      'other': 'Sun',
    });
    return '$_temp0';
  }

  @override
  String dateMonthYear(String month, int year) {
    return '$month $year';
  }

  @override
  String dateShort(int day, String month) {
    return '$month $day';
  }

  @override
  String dateDayMonth(int day, String month) {
    return '$month $day';
  }

  @override
  String dateWithYear(String date, int year) {
    return '$date, $year';
  }

  @override
  String dateDayOfMonth(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      '1': '1st',
      '2': '2nd',
      '3': '3rd',
      '21': '21st',
      '22': '22nd',
      '23': '23rd',
      '31': '31st',
      'other': '${day}th',
    });
    return '$_temp0';
  }

  @override
  String datePeriod(String first, String last) {
    return '$first – $last';
  }

  @override
  String dateTheDay(String day) {
    return 'the $day';
  }

  @override
  String dateOnTheDay(String day) {
    return 'on the $day';
  }

  @override
  String dateOnWeekday(String weekday) {
    return 'on $weekday';
  }

  @override
  String dateOnDate(String date) {
    return 'on $date';
  }

  @override
  String dateTime(String hour, String minute) {
    return '$hour:$minute';
  }

  @override
  String dateTodayAt(String time) {
    return 'Today, $time';
  }

  @override
  String dateYesterdayAt(String time) {
    return 'Yesterday, $time';
  }

  @override
  String get dateJustNow => 'just now';

  @override
  String dateMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String dateHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String get dateYesterday => 'yesterday';

  @override
  String dateDaysAgo(int count) {
    return '$count days ago';
  }

  @override
  String numberPercent(String value) {
    return '$value%';
  }

  @override
  String get numberDecimalSeparator => '.';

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
  String get currencyChf => 'CHF — Swiss franc';

  @override
  String get currencyGbp => 'GBP — pound sterling (£)';

  @override
  String get currencyUsd => 'USD — US dollar (\$)';

  @override
  String get accountsImportSub => 'CSV, OFX, QFX or QIF from your bank';

  @override
  String get accountsManual => 'Manual';

  @override
  String get accountsNoBank => 'No linked bank';

  @override
  String get accountsClosedFold => 'Closed accounts';

  @override
  String get accountsReopen => 'Reopen';

  @override
  String get accountsHide => 'Hide';

  @override
  String get accountsSelected => 'Selected account';

  @override
  String get accountsSynced => 'Synced';

  @override
  String get accountsCleared => 'Cleared balance';

  @override
  String get accountsLastSync => 'Last sync';

  @override
  String get accountsLastReconcile => 'Last reconciled';

  @override
  String get accountsInBudget => 'Counts in the budget';

  @override
  String get accountsCounted => 'Yes';

  @override
  String get accountsTrackedOnly => 'No, tracking only';

  @override
  String get accountsOpen => 'Open the transactions';

  @override
  String get accountsRecent => 'Latest transactions';

  @override
  String get accountsAddOne => 'Add one';

  @override
  String get accountsManage => 'Manage the account';

  @override
  String get accountsRename => 'Rename the account';

  @override
  String get accountsClose => 'Close the account';

  @override
  String get accountsCloseText =>
      'It leaves the lists and keeps its history. You can reopen it.';

  @override
  String get accountsCloseBlocked => 'Bring its balance to zero to close it.';

  @override
  String get accountsLinkBank => 'Link to a bank account';

  @override
  String get accountsLinkBankText =>
      'Its transactions will come from the bank, in “To review”.';

  @override
  String get accountsConnectBankText =>
      'Connect a bank, then choose this account at the “Match the accounts” step.';

  @override
  String get accountsReopenAccount => 'Reopen the account';

  @override
  String get accountsDelete => 'Delete the account';

  @override
  String get accountsCashHint =>
      'Counts in the budget: its balance adds to “Left to assign”.';

  @override
  String get accountsCreditHint =>
      'Card spending is set aside automatically in a dedicated payment category.';

  @override
  String get accountsTrackingHint =>
      'Tracking only: shown in your net worth, never in the budget.';

  @override
  String accountsReviewSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bank lines waiting',
      one: '$count bank line waiting',
      zero: 'Nothing to review',
    );
    return '$_temp0';
  }

  @override
  String accountsSyncedAgo(String when) {
    return 'Synced $when';
  }

  @override
  String accountsManualLine(String type) {
    return '$type · Manual';
  }

  @override
  String accountsPin(String name) {
    return 'Pin $name';
  }

  @override
  String accountsUnpin(String name) {
    return 'Unpin $name';
  }

  @override
  String accountsClosedLine(String type, String month) {
    return '$type · Closed in $month';
  }

  @override
  String accountsHiddenClosed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count closed accounts hidden',
      one: '$count closed account hidden',
    );
    return '$_temp0';
  }

  @override
  String get accountsCashFamily => 'Cash';

  @override
  String get accountsCreditFamily => 'Credit';

  @override
  String accountsDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get accountsDeleteText =>
      'Its transactions are deleted with it: its balance leaves the budget and the spending it carried no longer counts in its categories.';

  @override
  String get accountsEmptyTitle => 'No accounts yet';

  @override
  String get accountsEmptyText =>
      'Add the ones you use, with their balance today. The money in checking, savings and cash accounts becomes your “Left to assign”.';

  @override
  String get accountsNameHint => 'Joint account';

  @override
  String get accountsNameMissing => 'Give the account a name.';

  @override
  String get accountsBalanceToday => 'Balance today';

  @override
  String get accountsLoanTerms => 'Interest and charges of the loan';

  @override
  String get accountsLoanTermsText =>
      'Rate, insurance and other charges, taken out of each payment.';

  @override
  String get accountsLoanRate => 'Yearly interest rate (%)';

  @override
  String get accountsLoanInsurance => 'Insurance per month';

  @override
  String get accountsLoanOther => 'Other, per month';

  @override
  String get accountsLoanHint =>
      'Taken out of each payment, from this month on. “Other” adds to the debt; put a minus for a reduction.';

  @override
  String get accountsLoanRateInvalid => 'A rate between 0 and 99.999.';

  @override
  String get accountsCreate => 'Create account';

  @override
  String get accountsColumnSync => 'Sync';

  @override
  String get accountsColumnReconciled => 'Reconciled';

  @override
  String get bankSubtitle => 'Read-only access, through Enable Banking';

  @override
  String get bankAddBank => 'Add a bank';

  @override
  String get bankRatherImport => 'Import a file instead';

  @override
  String get bankConnections => 'Connections';

  @override
  String get bankConfiguration => 'Configuration';

  @override
  String get bankLog => 'Sync log';

  @override
  String get bankLogEmpty => 'No syncs yet.';

  @override
  String bankAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString new transactions',
      one: '$countString new transaction',
      zero: 'Nothing new',
    );
    return '$_temp0';
  }

  @override
  String get bankExpiredEntry => 'Consent expired: sync paused';

  @override
  String get bankClosedEntry => 'Disconnected: access withdrawn at the bank';

  @override
  String get bankAppTitle => 'Enable Banking application';

  @override
  String get bankQuerying => 'Asking the bank…';

  @override
  String get bankSyncing => 'Syncing…';

  @override
  String get bankKeyMissing => 'No key';

  @override
  String get bankKeyMissingHere => 'No key on this device';

  @override
  String get bankKeyMissingTitle => 'The key of your bank is missing';

  @override
  String bankKeyMissingText(String banks) {
    return 'Your budget is linked to $banks from another device, but the Enable Banking key (.pem) never leaves the device it was entered on. Add it here for this device to ask the bank too. Otherwise, it receives the transactions of the other devices, at each sync.';
  }

  @override
  String get bankKeyMissingNote =>
      'This device does not have the Enable Banking key: it cannot ask the bank, and only receives the transactions of your other devices.';

  @override
  String get bankKeyAdd => 'Add the key';

  @override
  String get bankConsent => 'Consent';

  @override
  String bankValidUntil(String day) {
    return 'Valid until $day';
  }

  @override
  String bankEndedOn(String day) {
    return 'Ended on $day';
  }

  @override
  String get bankRenew => 'Renew';

  @override
  String bankDaysLeft(int left, int total, int notice) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'days left',
      one: 'day left',
    );
    return ' $_temp0 of $total. A reminder comes $notice days before the end.';
  }

  @override
  String get bankExpiredText =>
      'Sync is paused. Renew the consent to resume it.';

  @override
  String get bankWhatIfExpires => 'What happens when it expires?';

  @override
  String get bankExpiryText =>
      'Sync pauses. Nothing is deleted: accounts, transactions and categories stay as they are. To resume, sign in to your bank again; the days missed are picked up at the next sync. Meanwhile, you can enter your transactions by hand or import a file.';

  @override
  String get bankLinked => 'Linked accounts';

  @override
  String get bankNoLinks => 'No linked accounts.';

  @override
  String get bankUnlinked => 'Not linked';

  @override
  String get bankChangeAccount => 'Change account';

  @override
  String get bankPickAccount => 'Choose an account';

  @override
  String get bankNoAccount => 'No account';

  @override
  String get bankNoBankAccount => 'No bank account';

  @override
  String bankAlreadyLinked(String name) {
    return 'Already linked to $name';
  }

  @override
  String bankOfAccount(String name) {
    return 'Bank account of $name';
  }

  @override
  String bankReplacedTitle(String name) {
    return 'Keep “$name”?';
  }

  @override
  String bankReplacedText(String old, String target) {
    return 'The bank will now feed “$target”. If “$old” is the same account, delete it with its transactions, or they would count twice. If it is another account, keep it; it will no longer be synced.';
  }

  @override
  String bankSince(String day) {
    return 'Since $day';
  }

  @override
  String bankImportOf(String name) {
    return 'Import the transactions of $name';
  }

  @override
  String bankSinceOf(String name, String day) {
    return 'Sync of $name starts on $day. Change';
  }

  @override
  String get bankFrequencyText =>
      'New lines arrive in “To review”, never straight into the budget.';

  @override
  String get bankFrequencyGroup => 'Sync frequency';

  @override
  String get bankDisconnect => 'Disconnect this bank';

  @override
  String bankDisconnectTitle(String bank) {
    return 'Disconnect $bank?';
  }

  @override
  String bankDisconnectText(String bank) {
    return 'Pécule stops reading your accounts at $bank and withdraws its access there. Your accounts, transactions and categories stay as they are.';
  }

  @override
  String get bankDisconnectConfirm => 'Disconnect';

  @override
  String get bankKept => 'Access kept';

  @override
  String bankKeptText(String day) {
    return 'Granted for a budget deleted since. Valid until $day.';
  }

  @override
  String get bankKeptResume => 'Use here';

  @override
  String get bankKeptReading => 'Reading the shared accounts…';

  @override
  String bankKeptLapsed(String bank) {
    return '$bank no longer honours the access it granted: authorise it again.';
  }

  @override
  String get bankKeptWithdraw => 'Withdraw access';

  @override
  String bankKeptWithdrawTitle(String bank) {
    return 'Withdraw access to $bank?';
  }

  @override
  String bankKeptWithdrawText(String bank) {
    return 'Pécule will no longer be able to read your accounts at $bank without a new authorisation.';
  }

  @override
  String get bankNoConnection => 'No bank connected';

  @override
  String get bankNoConnectionText =>
      'Connect a bank: its transactions arrive on their own in “To review”, never straight into the budget.';

  @override
  String get bankNotConfigured => 'No provider set up';

  @override
  String get bankNotConfiguredText =>
      'To reach a bank, Pécule goes through your own Enable Banking application. First fill in its ID and its private key.';

  @override
  String get bankConfigure => 'Set up Enable Banking';

  @override
  String get bankAppIntro =>
      'Pécule reaches your bank through your own Enable Banking application. Create it in your Enable Banking account, then enter its ID and private key here. The key stays on this device: it is neither synced nor backed up, and is sent to no one. Only the signatures made with it go to Enable Banking.';

  @override
  String get bankAppId => 'Application ID';

  @override
  String get bankNotSet => 'Not set';

  @override
  String get bankFill => 'Fill in';

  @override
  String get bankKey => 'Private key (.pem)';

  @override
  String get bankKeyLoaded => 'Loaded';

  @override
  String get bankNoKey => 'No key loaded';

  @override
  String get bankReplace => 'Replace';

  @override
  String get bankLoad => 'Load';

  @override
  String get bankKeyTypes => 'PEM private key';

  @override
  String get bankBadKey =>
      'This file is not an unencrypted RSA private key in PEM format.';

  @override
  String get bankRedirect => 'Redirect URL';

  @override
  String get bankRedirectText =>
      'To declare as it is among the redirect URLs of your Enable Banking application. The suggested one, a page of Pécule hosted by GitHub, leads back to this device: Pécule gets the answer of the bank without asking you anything. With another one, you copy the return address yourself.';

  @override
  String get bankBadRedirect =>
      'Enter a full address, starting with https://, or with http://localhost and a port.';

  @override
  String get bankCopy => 'Copy';

  @override
  String get bankCopied => 'Copied';

  @override
  String get bankEnvironment => 'Environment';

  @override
  String get bankEnvironmentText =>
      'The sandbox uses test banks and made-up accounts. Production reaches real banks. It is set when the application is created at Enable Banking: the connection test reads it.';

  @override
  String get bankSandbox => 'Sandbox';

  @override
  String get bankProduction => 'Production';

  @override
  String get bankEnvironmentUnknown => 'Not read yet';

  @override
  String get bankTest => 'Test the connection';

  @override
  String get bankTesting => 'Testing…';

  @override
  String get bankAccepted => 'Application accepted by Enable Banking';

  @override
  String get bankTestRefused => 'Enable Banking refuses the ID or the key.';

  @override
  String get bankTestInactive =>
      'The application is not active at Enable Banking.';

  @override
  String get bankTestRedirect =>
      'This redirect URL is not declared in the application.';

  @override
  String get bankTestUnreachable =>
      'Enable Banking did not respond. Check your internet connection.';

  @override
  String get bankTestTooMany =>
      'Too many requests sent to Enable Banking: try again later.';

  @override
  String get bankIncomplete => 'Fill in the ID and the key first.';

  @override
  String bankStepLine(int step, int steps) {
    return 'Step $step of $steps';
  }

  @override
  String get bankPickTitle => 'Choose your bank';

  @override
  String get bankConsentTitle => 'Allow reading';

  @override
  String get bankWaitingTitle => 'Waiting for your bank';

  @override
  String get bankMapTitle => 'Match the accounts';

  @override
  String get bankDoneTitle => 'All set';

  @override
  String get bankCountry => 'Country';

  @override
  String get bankCountryLabel => 'Country of the bank';

  @override
  String get bankSearch => 'Search for a bank';

  @override
  String get bankNoBanks =>
      'No bank matches. Check the spelling, or import a file.';

  @override
  String get bankLoadingBanks => 'Loading the banks…';

  @override
  String get bankBanksFailed => 'The list of banks could not be read.';

  @override
  String bankContinueTo(String bank) {
    return 'Continue to $bank';
  }

  @override
  String get bankConsentIntro =>
      'You are about to let Pécule read your accounts at ';

  @override
  String get bankWaitingHead => 'Finish in your browser…';

  @override
  String get bankReturnText =>
      'Your bank then sends you back to your redirect URL. Copy the full address of that page and paste it here.';

  @override
  String get bankReturnAlone =>
      'Pécule continues by itself as soon as your bank has answered. If your browser shows an error at the end, copy the full address of the page and paste it here.';

  @override
  String get bankPageGranted => 'Your bank has agreed';

  @override
  String get bankPageDenied => 'Access was not granted';

  @override
  String get bankPageBack => 'You can close this page and go back to Pécule.';

  @override
  String get bankReturnField => 'Return address';

  @override
  String get bankCopyLink => 'Copy the link';

  @override
  String get bankReturnInvalid =>
      'This address does not contain an authorization code.';

  @override
  String get bankReturnForeign =>
      'This address does not come from this request: start again from Pécule.';

  @override
  String bankDenied(String reason) {
    return 'The bank did not grant access: $reason';
  }

  @override
  String get bankFinished => 'I am done at my bank';

  @override
  String bankShared(String bank, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$bank shared $_temp0. Choose where each one goes.';
  }

  @override
  String get bankSharedNone => 'The bank did not share any account.';

  @override
  String bankDestination(String name) {
    return 'Destination of $name';
  }

  @override
  String bankExisting(String name) {
    return 'Existing account: $name';
  }

  @override
  String get bankNewAccount => 'Create a new account';

  @override
  String get bankSkip => 'Do not import this account';

  @override
  String get bankDuplicatesNote =>
      'Duplicates are detected. A bank line with the same amount as a transaction you already entered, within a few days, is matched to it: it is not added a second time.';

  @override
  String bankConnectAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connect $count accounts',
      one: 'Connect $count account',
      zero: 'No accounts to connect',
    );
    return '$_temp0';
  }

  @override
  String get bankConnecting => 'Connecting…';

  @override
  String bankConnected(String bank) {
    return '$bank is connected';
  }

  @override
  String bankRenewed(String bank) {
    return '$bank is connected again';
  }

  @override
  String get bankWaitingLines => 'Lines waiting in “To review”';

  @override
  String get bankNextAuto => 'Next automatic sync';

  @override
  String get bankConnectChoiceText =>
      'Balances and transactions arrive on their own, through Enable Banking.';

  @override
  String get bankManualChoiceText =>
      'Enter the transactions yourself or import CSV, OFX, QFX and QIF files.';

  @override
  String get bankRefused => 'The bank refuses access: renew the consent';

  @override
  String get bankTooMany =>
      'Too many requests: the bank limits syncs, trying again later';

  @override
  String get bankRejected => 'The request was refused';

  @override
  String get bankUnreachable => 'The bank did not respond, trying again later';

  @override
  String get bankAppNotSet => 'Not set up';

  @override
  String get bankAppNoKey => 'Private key to load';

  @override
  String get bankAppNoId => 'ID to fill in';

  @override
  String get bankAppNotTested => 'Not tested';

  @override
  String bankAppReady(String environment) {
    return '$environment · key loaded';
  }

  @override
  String bankAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '$count account',
    );
    return '$_temp0';
  }

  @override
  String bankSyncedShort(String when) {
    return 'synced $when';
  }

  @override
  String get bankNeverSyncedShort => 'never synced';

  @override
  String bankSynced(String when) {
    return 'Synced $when';
  }

  @override
  String get bankNeverSynced => 'Never synced';

  @override
  String get bankAccountNeverSynced => 'Never synced';

  @override
  String get bankStatusConnected => 'Connected';

  @override
  String get bankStatusRenew => 'Renew soon';

  @override
  String get bankStatusFailing => 'Failing';

  @override
  String get bankStatusExpired => 'Expired';

  @override
  String get bankManual => 'Manual';

  @override
  String bankEveryMinutes(int count) {
    return 'Every $count min';
  }

  @override
  String bankEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count h',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String bankEveryDays(int count) {
    return 'Every $count days';
  }

  @override
  String bankEveryWeeks(int count) {
    return 'Every $count weeks';
  }

  @override
  String get bankUnitMinutes => 'minutes';

  @override
  String get bankUnitHours => 'hours';

  @override
  String get bankUnitDays => 'days';

  @override
  String get bankUnitWeeks => 'weeks';

  @override
  String bankFrequencyHours(int count) {
    return '$count h';
  }

  @override
  String get bankFrequencyDay => '1 day';

  @override
  String get bankFrequencyCustom => 'Custom';

  @override
  String get bankFrequencyOpen =>
      'While Pécule is open, otherwise the next time it opens.';

  @override
  String get bankFrequencyCount => 'Interval';

  @override
  String get bankFrequencyUnit => 'Unit';

  @override
  String get bankFrequencyInvalid => 'Choose between 15 minutes and a year.';

  @override
  String get bankFrequencyLimit =>
      'Many banks only allow 4 automatic syncs a day. Past that, they refuse them for a while, and Pécule tries again later.';

  @override
  String get bankFrance => 'France';

  @override
  String get bankBelgium => 'Belgium';

  @override
  String get bankGermany => 'Germany';

  @override
  String get bankSpain => 'Spain';

  @override
  String get bankItaly => 'Italy';

  @override
  String get bankLuxembourg => 'Luxembourg';

  @override
  String get bankNetherlands => 'Netherlands';

  @override
  String get bankPortugal => 'Portugal';

  @override
  String get bankFactSite => 'You sign in on your bank’s website';

  @override
  String bankFactSiteText(String bank) {
    return 'Pécule sends you to $bank and waits. You approve there, with your usual codes.';
  }

  @override
  String get bankFactPassword => 'Your password stays with your bank';

  @override
  String get bankFactPasswordText =>
      'Pécule never sees it and does not keep it.';

  @override
  String get bankFactReadOnly => 'Read-only';

  @override
  String get bankFactReadOnlyText =>
      'Balances and transactions only. No payment or transfer can be made from here.';

  @override
  String bankFactDays(int days) {
    return 'Up to $days days, then to be renewed';
  }

  @override
  String get bankFactDaysText =>
      'Your bank sets the exact length. You can withdraw your consent at any time.';

  @override
  String bankWaitingOpened(String bank) {
    return '$bank opened in your browser. Sign in and allow read access.';
  }

  @override
  String bankWaitingLink(String bank) {
    return 'Open this link in your browser, sign in to $bank and allow read access.';
  }

  @override
  String get bankFlowRefused =>
      'Enable Banking refuses the request. Check the application in Configuration.';

  @override
  String get bankFlowTooMany => 'Too many requests: try again in a moment.';

  @override
  String get bankFlowRejected =>
      'The request was refused. The code may have been used already: start the authorization again.';

  @override
  String get bankMapRejected =>
      'The bank did not give the transactions asked for. Choose a later start date, then try again.';

  @override
  String get bankHistoryLoading => 'Reading the history…';

  @override
  String bankHistorySince(String day) {
    return 'Transactions available since $day';
  }

  @override
  String get bankHistoryNone => 'No transactions available';

  @override
  String get bankCard => 'Card';

  @override
  String get bankOther => 'Other';

  @override
  String bankInMinutes(int count) {
    return 'in $count minutes';
  }

  @override
  String bankInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count hours',
      one: 'in $count hour',
    );
    return '$_temp0';
  }

  @override
  String bankInDays(int count) {
    return 'in $count days';
  }

  @override
  String bankInWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count weeks',
      one: 'in $count week',
    );
    return '$_temp0';
  }

  @override
  String get bankRenewConsent => 'Consent to renew';

  @override
  String get budgetAutoAssign => 'Auto-assign';

  @override
  String get budgetAutoTool => 'Auto-assign';

  @override
  String get budgetAutoOptions => 'Auto-assign options';

  @override
  String get budgetMovesTool => 'Recent moves';

  @override
  String get budgetNoChange => 'No change';

  @override
  String get budgetPreview => 'Preview';

  @override
  String get budgetNothingWouldChange => 'Nothing would change';

  @override
  String get budgetToAssignAfter => 'Left to assign after';

  @override
  String get budgetPickOption => 'Choose an option';

  @override
  String get budgetNothingToApply => 'Nothing to apply';

  @override
  String budgetChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories changed',
      one: '$count category changed',
    );
    return '$_temp0';
  }

  @override
  String budgetOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count others',
      one: 'and $count other',
    );
    return '$_temp0';
  }

  @override
  String budgetApplyTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply to $count categories',
      one: 'Apply to $count category',
    );
    return '$_temp0';
  }

  @override
  String get budgetFrom => 'From:';

  @override
  String get budgetTo => 'To:';

  @override
  String get budgetNoMoves => 'No moves this month.';

  @override
  String get budgetUndoTool => 'Undo';

  @override
  String budgetUndoMove(String amount, String to) {
    return 'Undo the move of $amount to $to';
  }

  @override
  String budgetCopyTo(String month) {
    return 'Copy this budget to $month';
  }

  @override
  String budgetCopyBatch(String month) {
    return 'Copy the budget to $month';
  }

  @override
  String budgetMonthNote(String month) {
    return 'Note for $month';
  }

  @override
  String get budgetMonthNoteHint =>
      'Bonus this month, car service, leaving in two weeks…';

  @override
  String get budgetOptions => 'Category options';

  @override
  String get budgetRename => 'Rename';

  @override
  String get budgetRenameSub => 'Change the name of this category';

  @override
  String get budgetMoveGroup => 'Move to another group';

  @override
  String budgetInGroup(String group) {
    return 'Currently in $group';
  }

  @override
  String get budgetPickGroup => 'Move to a group';

  @override
  String get budgetHide => 'Hide category';

  @override
  String get budgetHideSub => 'Keeps its history, takes it out of the budget';

  @override
  String get budgetRemove => 'Delete category';

  @override
  String get budgetRemoveSub => 'Its money goes back to “Left to assign”';

  @override
  String get budgetRenameTitle => 'Rename category';

  @override
  String budgetRemoveTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get budgetDetails => 'Details';

  @override
  String get budgetDetail => 'Where the available amount comes from';

  @override
  String get budgetNoGoalHint =>
      'A goal tells you how much to assign each month.';

  @override
  String get budgetHistory => 'Last 6 months';

  @override
  String get budgetAssigned => 'Assigned';

  @override
  String budgetHistoryLabel(String first, String last, String note) {
    return 'Assigned and spent per month, from $first to $last. $note';
  }

  @override
  String get budgetMonthActivity => 'This month’s activity';

  @override
  String get budgetNoActivity => 'No spending in this category this month.';

  @override
  String budgetPending(String account) {
    return 'Waiting for review · $account';
  }

  @override
  String get budgetNoteHint => 'What this money is for, reminders…';

  @override
  String get budgetThreeMonths => '3 months';

  @override
  String get budgetTwelveMonths => '12 months';

  @override
  String get budgetAddTransaction => 'Add a transaction';

  @override
  String get budgetNoTransactions =>
      'No transactions in this category over this period.';

  @override
  String budgetPrevious(String name) {
    return 'Previous category: $name';
  }

  @override
  String budgetNext(String name) {
    return 'Next category: $name';
  }

  @override
  String get budgetRepeat => 'Start over once reached';

  @override
  String get budgetRepeatSub => 'For an expense that comes back every year';

  @override
  String get budgetSnooze => 'Pause this month';

  @override
  String budgetSnoozeSub(String month) {
    return 'Ask for nothing until $month';
  }

  @override
  String get budgetSnoozed => 'Paused: nothing is asked for this month.';

  @override
  String get budgetNothingOver => 'No category is overspent this month.';

  @override
  String get budgetFillGoal => 'Fill the goal';

  @override
  String get budgetLikeLastMonth => 'Same as last month';

  @override
  String get budgetAverageSpent => 'Average spending';

  @override
  String get budgetTypeOperator =>
      ' · type + − * / in the field to change operation';

  @override
  String get budgetOpAddHint => 'Amount to add';

  @override
  String get budgetOpTake => 'Take back';

  @override
  String get budgetOpTakeHint => 'Amount to take back';

  @override
  String get budgetOpTimes => 'Multiply';

  @override
  String get budgetOpTimesHint => 'Multiply the assigned amount by';

  @override
  String get budgetOpDivide => 'Divide';

  @override
  String get budgetOpDivideHint => 'Divide the assigned amount by';

  @override
  String get budgetAssignedCalc => 'Assigned:';

  @override
  String budgetAssignTo(String name) {
    return 'Assign to $name';
  }

  @override
  String budgetAvailableIn(String name) {
    return 'Available · $name';
  }

  @override
  String get budgetEnterAmount => 'Enter an amount';

  @override
  String get budgetAssign => 'Assign';

  @override
  String get budgetCurrentMonthSuffix => ' · current month';

  @override
  String budgetReadError(String error) {
    return 'The budget could not be read: $error';
  }

  @override
  String get budgetPickMonth => 'Choose a month';

  @override
  String get budgetReviewOps => 'Transactions to review';

  @override
  String get budgetNoCategories =>
      'No categories yet. Create them in the settings.';

  @override
  String get budgetNoMatch => 'No category matches this filter.';

  @override
  String get budgetAddCategory => 'Add a category';

  @override
  String get budgetFix => 'Fix';

  @override
  String get budgetFilterAll => 'All';

  @override
  String get budgetFilterUnder => 'Underfunded';

  @override
  String get budgetFilterOver => 'Overspent';

  @override
  String get budgetFilterBalance => 'With money';

  @override
  String get budgetFilter => 'Filter categories';

  @override
  String budgetAssignMoneyTo(String name) {
    return 'Assign money to $name';
  }

  @override
  String get budgetNothingToUndo => 'Nothing to undo';

  @override
  String budgetUndo(String label) {
    return 'Undo: $label';
  }

  @override
  String get budgetActivity => 'Activity';

  @override
  String get budgetSelectHint => 'Select a category to see its details.';

  @override
  String budgetCarryFrom(String month) {
    return 'Carried over from $month';
  }

  @override
  String get budgetMonthIncome => 'Income this month';

  @override
  String get budgetAvailableInCategories => 'Available in categories';

  @override
  String get budgetCloseDetail => 'Close the category details';

  @override
  String get budgetAssignedThisMonth => 'Assigned this month';

  @override
  String get budgetCover => 'Cover';

  @override
  String get budgetMove => 'Move';

  @override
  String get budgetMissing => 'Category not found';

  @override
  String get budgetSummary => 'Category summary';

  @override
  String get budgetCategoryOps => 'Transactions of the category';

  @override
  String get budgetGoalMonthlyHint => 'A fixed amount each month';

  @override
  String get budgetGoalMonthlyAmount => 'Amount per month';

  @override
  String get budgetGoalYearly => 'Recurring bill';

  @override
  String get budgetComesBack => 'Comes back';

  @override
  String budgetEveryMonths(int count) {
    return 'every $count months';
  }

  @override
  String budgetEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count years',
      one: 'every year',
    );
    return '$_temp0';
  }

  @override
  String get budgetRefill => 'Count what is left';

  @override
  String get budgetRefillSub =>
      'Only ask for what is missing to get back to the amount';

  @override
  String budgetGoalTextRefill(String amount) {
    return 'Back up to $amount every month';
  }

  @override
  String get budgetGoalYearlyHint => 'A bill that comes back on a set date';

  @override
  String get budgetGoalYearlyAmount => 'Amount each time';

  @override
  String get budgetGoalTarget => 'Amount by a date';

  @override
  String get budgetGoalTargetHint => 'Save for a deadline';

  @override
  String get budgetGoalTargetAmount => 'Amount to reach';

  @override
  String get budgetGoalReserve => 'Reserve to keep';

  @override
  String get budgetGoalReserveHint => 'Refill up to a level';

  @override
  String get budgetAddGoal => 'Add a goal';

  @override
  String get budgetDeleteGoal => 'Delete goal';

  @override
  String get budgetDeleteGoalTitle => 'Delete this goal?';

  @override
  String budgetDeleteGoalText(String name) {
    return 'The money already assigned to $name stays there. The category will no longer ask for anything each month.';
  }

  @override
  String get budgetGoalHint =>
      'The budget will tell you what to assign each month.';

  @override
  String budgetGoalBehind(String amount) {
    return 'Assign $amount this month to stay on pace.';
  }

  @override
  String get budgetGoalMet => 'Goal met. Nothing more to assign this month.';

  @override
  String budgetGoalOf(String name) {
    return 'Goal · $name';
  }

  @override
  String get budgetGoalType => 'Goal type';

  @override
  String get budgetEndOfMonth => 'the end of the month';

  @override
  String get budgetOtherDay => 'Another day';

  @override
  String get budgetDayOfMonthLabel => 'Day of the month';

  @override
  String get budgetNextDue => 'Next due';

  @override
  String get budgetReachBy => 'Reach by';

  @override
  String get budgetDueEarlier => 'Due earlier';

  @override
  String get budgetDueLater => 'Due later';

  @override
  String get budgetGoalAmountNeeded => 'Enter an amount to set the goal';

  @override
  String get budgetMoveFrom => 'Move from';

  @override
  String get budgetMoveTo => 'Move to';

  @override
  String get budgetNotAssigned => 'Money not assigned yet';

  @override
  String budgetOnlyMovable(String amount) {
    return 'There is only $amount to move.';
  }

  @override
  String get budgetAll => 'All';

  @override
  String get budgetMoveTitle => 'Move money';

  @override
  String get budgetMoveFromField => 'From';

  @override
  String get budgetMoveToField => 'To';

  @override
  String get budgetSwap => 'Swap directions';

  @override
  String get budgetMoveAmount => 'Amount to move';

  @override
  String get budgetPickDestination => 'Choose the destination';

  @override
  String budgetMoveAction(String amount) {
    return 'Move $amount';
  }

  @override
  String get budgetChoose => 'Choose…';

  @override
  String get budgetCoverTitle => 'Cover overspending';

  @override
  String budgetOverspentBy(String name, String amount) {
    return '$name: overspent by $amount';
  }

  @override
  String get budgetNothingLeft => 'There is no money left anywhere this month.';

  @override
  String get budgetTakeFrom =>
      'Take this amount from where there is money left.';

  @override
  String budgetCoversAll(String rest) {
    return 'Covers it all, $rest will be left';
  }

  @override
  String budgetCoversPart(String amount) {
    return 'Covers only $amount';
  }

  @override
  String budgetAlreadyTaken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Already taken out of the money left to assign',
      one: 'Already taken out of the money left to assign',
    );
    return '$_temp0';
  }

  @override
  String get budgetStatusOver => 'Overspent';

  @override
  String get budgetStatusOnTrack => 'On track';

  @override
  String get budgetStatusEmpty => 'Empty';

  @override
  String get budgetStatusFunded => 'Funded';

  @override
  String get budgetStatusPaused => 'Paused';

  @override
  String get budgetStatusCard => 'Payment';

  @override
  String get budgetNoGoal => 'No goal';

  @override
  String budgetGoalTextMonthly(String amount) {
    return '$amount every month';
  }

  @override
  String budgetGoalTextEvery(String amount, String every) {
    return '$amount $every';
  }

  @override
  String budgetGoalTextEveryDue(String amount, String every, String due) {
    return '$amount $every · next due $due';
  }

  @override
  String budgetGoalTextTarget(String amount, String due) {
    return '$amount by $due';
  }

  @override
  String budgetGoalTextReserve(String amount) {
    return 'Keep $amount in reserve';
  }

  @override
  String budgetHintUnder(String amount) {
    return '$amount to go';
  }

  @override
  String budgetHintUnderDue(String amount, String due) {
    return '$amount to go by $due';
  }

  @override
  String budgetHintOnTrack(int percent, String goal) {
    return '$percent% of $goal';
  }

  @override
  String budgetHintOnTrackDue(int percent, String goal, String due) {
    return '$percent% of $goal · by $due';
  }

  @override
  String get budgetHintCard => 'Set aside for the next card payment';

  @override
  String get budgetHintSpent => 'All spent';

  @override
  String get budgetHintEmpty => 'Nothing assigned';

  @override
  String get budgetHintPaused => 'Paused this month';

  @override
  String budgetHintSpentOf(String spent, String total) {
    return 'Spent $spent of $total';
  }

  @override
  String get budgetOverassigned => 'Overassigned';

  @override
  String get budgetAllAssigned => 'All assigned';

  @override
  String budgetTakeBackFrom(String amount) {
    return 'Take $amount back from a category';
  }

  @override
  String get budgetShort => 'Short by';

  @override
  String budgetShortToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions to review have',
      one: '1 transaction to review has',
    );
    return '$_temp0 no category yet';
  }

  @override
  String get budgetShortOverspent => 'More money went out than came in';

  @override
  String get budgetShortCheck => 'Review';

  @override
  String get budgetNothingToShare => 'Nothing left to share out this month';

  @override
  String get budgetGoalsFunded => 'All of this month’s goals are funded';

  @override
  String budgetTakenLater(String amount) {
    return '$amount already assigned to later months';
  }

  @override
  String budgetGoalsPaused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count goals paused, nothing else to fund',
      one: '$count goal paused, nothing else to fund',
    );
    return '$_temp0';
  }

  @override
  String budgetUnderfunded(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '$count category',
    );
    return '$_temp0 underfunded: $amount';
  }

  @override
  String budgetUncategorizedShort(int count) {
    return '$count uncategorized';
  }

  @override
  String get budgetFillMonth => 'Fill this month';

  @override
  String get budgetReachGoal => 'Reach the goal';

  @override
  String get budgetAutoGoals => 'Fill the goals';

  @override
  String get budgetAutoGoalsText => 'Give each goal what it is missing';

  @override
  String budgetAutoLastMonthText(String month) {
    return 'Use the amounts assigned in $month';
  }

  @override
  String get budgetAutoSpent => 'Spent last month';

  @override
  String budgetAutoSpentText(String month) {
    return 'Assign what was spent in $month';
  }

  @override
  String get budgetAutoAverage => 'Average assigned';

  @override
  String budgetAutoAverageText(int count) {
    return 'Your average over the last $count months';
  }

  @override
  String budgetAutoAverageSpentText(int count) {
    return 'What you really spend, over $count months';
  }

  @override
  String get budgetAutoReset => 'Reset the amounts to zero';

  @override
  String get budgetAutoResetText => 'All assigned amounts go back to zero';

  @override
  String get budgetAutoEmpty => 'Empty the available amounts';

  @override
  String get budgetAutoEmptyText =>
      'Send unspent money back to the amount left to assign';

  @override
  String budgetAutoBatch(String option) {
    return 'Auto-assign: $option';
  }

  @override
  String budgetRemoveAvailable(String amount) {
    return 'The $amount available goes back to “Left to assign”.';
  }

  @override
  String budgetRemoveOverspent(String amount) {
    return 'The overspending of $amount will be taken out of “Left to assign”.';
  }

  @override
  String budgetRemoveTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Its $count transactions of this month will need another category.',
      one: 'Its transaction of this month will need another category.',
    );
    return '$_temp0';
  }

  @override
  String get budgetRemoveGoal => 'The goal and the note are deleted.';

  @override
  String budgetHistoryAverage(String spent, String assigned) {
    return 'On average, $spent spent and $assigned assigned per month.';
  }

  @override
  String budgetHistoryNoSpending(String assigned) {
    return 'No spending in six months — $assigned set aside per month on average.';
  }

  @override
  String budgetAssignAmount(String amount) {
    return 'Assign $amount';
  }

  @override
  String budgetTakeAmount(String amount) {
    return 'Take back $amount';
  }

  @override
  String get budgetToChoose => 'to choose';

  @override
  String get budgetToShareOut => 'To share out between your categories';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get budgetsOpen => 'Open on this device';

  @override
  String get budgetsCreateText => 'Start from scratch or import a file';

  @override
  String get budgetsJoinText => 'Receive its budget here, next to the others';

  @override
  String get budgetsChange => 'Switch budget';

  @override
  String get budgetsCard => 'Open, create, rename or delete';

  @override
  String get budgetsManage => 'Manage budgets';

  @override
  String budgetsManageOne(String name) {
    return 'Manage $name';
  }

  @override
  String get budgetsRenameFailed =>
      'This budget does not open: its name has not changed.';

  @override
  String budgetsBroken(String name) {
    return '“$name” does not open';
  }

  @override
  String get budgetsBrokenText =>
      'Its file is missing or unreadable on this device. If it has automatic copies, they are still there: create a budget, then restore one of them from the settings.';

  @override
  String get budgetsDeviceBroken =>
      'The settings of this device cannot be read';

  @override
  String get budgetsDeviceBrokenText =>
      'Your budgets are not affected. Restart the app first. If nothing changes, start over with new settings: your budgets will be found again, but the theme, the lock code and the backup encryption will have to be set again.';

  @override
  String get budgetsDeviceReset => 'Start over with new settings';

  @override
  String get budgetsOpenedToday => 'Opened today';

  @override
  String get budgetsOpenedYesterday => 'Opened yesterday';

  @override
  String budgetsOpenedOn(String date) {
    return 'Opened on $date';
  }

  @override
  String get flowSummary => 'Summary';

  @override
  String get flowNext => 'Next';

  @override
  String flowSelect(String label, String value) {
    return '$label: $value. Change';
  }

  @override
  String get importSteps => 'Steps';

  @override
  String get importSeePreview => 'See the preview';

  @override
  String get importBusyShort => 'Importing…';

  @override
  String get importBusy => 'Import in progress…';

  @override
  String importStepLine(int step, int steps, String name) {
    return 'Step $step of $steps · $name';
  }

  @override
  String get importDropTitle => 'Drop a bank file here';

  @override
  String get importPickTitle => 'Choose a bank file';

  @override
  String get importDropText =>
      'CSV, OFX, QFX or QIF, exported from your bank’s website.';

  @override
  String get importStatementFiles => 'Bank statements';

  @override
  String get importBrowse => 'Browse';

  @override
  String get importBrowseDesktop => 'Browse…';

  @override
  String get importRemoveFile => 'Remove the file';

  @override
  String get importUnreadableFile => 'This file cannot be read.';

  @override
  String get importNotStatement =>
      'This is not a bank statement: drop a CSV, OFX, QFX or QIF file.';

  @override
  String get importNoLines =>
      'No lines found in this file. Check the file type you chose.';

  @override
  String get importFileType => 'File type';

  @override
  String get importStructuredHelp => 'Structured files: nothing to match.';

  @override
  String get importQifHelp => 'Dates may need a format.';

  @override
  String get importCsvHelp =>
      'You match the columns once, then save them as a preset.';

  @override
  String get importImportInto => 'Import into';

  @override
  String importSynced(String bank) {
    return '$bank · already synced';
  }

  @override
  String get importManual => 'Manual entry';

  @override
  String get importNoAccount => 'No account to import into';

  @override
  String get importNoAccountText =>
      'A bank file is imported into an account of the budget. Add one, then come back here.';

  @override
  String get importDetected => 'Detected in the file';

  @override
  String get importReadingTitle => 'How the file is read';

  @override
  String get importSeparatorTitle => 'Column separator';

  @override
  String importSeparator(String name) {
    return 'Separator: $name';
  }

  @override
  String get importEncodingTitle => 'File encoding';

  @override
  String importEncoding(String name) {
    return 'Encoding: $name';
  }

  @override
  String get importHeaderRow => 'The first row holds the titles';

  @override
  String get importAmounts => 'Amounts';

  @override
  String get importSplitPhone => 'Two columns';

  @override
  String get importSplitWide => 'Separate debit and credit';

  @override
  String get importSingle => 'One column';

  @override
  String get importFileColumns => 'Columns of the file';

  @override
  String get importColumnContent => 'What the column holds';

  @override
  String importColumn(String name) {
    return 'Column $name';
  }

  @override
  String get importEmptyCell => '(empty)';

  @override
  String get importNeedDate => 'the date';

  @override
  String get importNeedLabel => 'the description';

  @override
  String get importNeedSplit => 'the debit and the credit';

  @override
  String get importNeedAmount => 'the amount';

  @override
  String importMissing(String columns) {
    return 'Missing: $columns. Match these columns to continue.';
  }

  @override
  String get importDateFormat => 'Date format';

  @override
  String get importDateFormatOf => 'Date format of the file';

  @override
  String importDateExample(String written, String read) {
    return 'Example: $written → $read';
  }

  @override
  String get importDatesUnread => 'Some dates cannot be read with this format.';

  @override
  String get importDecimal => 'Decimal separator';

  @override
  String get importDecimalComma => 'Comma (23,60)';

  @override
  String get importDecimalPoint => 'Point (23.60)';

  @override
  String get importInvert => 'Reverse the sign of the amounts';

  @override
  String get importInvertHint =>
      'If the bank writes expenses as positive amounts.';

  @override
  String importSavePreset(String name) {
    return 'Save as the preset for $name';
  }

  @override
  String importSample(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Preview of the first $count lines',
      one: 'Preview of the first line',
    );
    return '$_temp0';
  }

  @override
  String get importLive => 'Live preview';

  @override
  String importLiveText(int lines) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines lines',
      one: '$lines line',
    );
    return '$_temp0 · updated with every setting';
  }

  @override
  String get importNumber => 'No.';

  @override
  String get importMisread =>
      'Some lines cannot be read with these settings. Go back to the previous step to correct the date format or the decimal separator.';

  @override
  String get importImportFailed =>
      'The import could not be saved. Nothing was changed.';

  @override
  String get importDateUnread => 'Unreadable date';

  @override
  String get importAmountUnread => 'Unreadable amount';

  @override
  String get importAfterImport => 'After the import';

  @override
  String get importToReview => 'Send to “To review”';

  @override
  String get importToReviewText =>
      'You check each transaction before it counts in the budget.';

  @override
  String get importDirect => 'Approve right away';

  @override
  String get importDirectText =>
      'Transactions go straight into the budget, with the categories your rules give them.';

  @override
  String get importSummaryLines => 'Lines';

  @override
  String get importSummaryDirect => 'Approved right away';

  @override
  String get importNextCsv =>
      'You match the columns of the file with the fields of a transaction.';

  @override
  String get importNextQif => 'You check the date format, then the preview.';

  @override
  String get importNextStructured =>
      'This format is structured: you go straight to the preview.';

  @override
  String get importNextMap =>
      'You check the lines read, the duplicates and the unreadable lines before importing.';

  @override
  String get importNextPreview =>
      'Duplicates are skipped. Transactions you already entered by hand are merged rather than repeated.';

  @override
  String get importSeeBudget => 'See the budget';

  @override
  String get importSeeAccount => 'See the account';

  @override
  String get importSeeAccountWide => 'See the account’s transactions';

  @override
  String get importAnother => 'Another file';

  @override
  String importAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count transactions',
      one: 'Import $count transaction',
      zero: 'Nothing to import',
    );
    return '$_temp0';
  }

  @override
  String importDoneTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions added',
      one: '$count transaction added',
      zero: 'No transactions added',
    );
    return '$_temp0';
  }

  @override
  String get importStepFile => 'Choose the file';

  @override
  String get importStepColumns => 'Columns';

  @override
  String get importStepColumnsLong => 'Match the columns';

  @override
  String get importStepDates => 'Set the date format';

  @override
  String get importStepPreview => 'Check before importing';

  @override
  String get importSemicolon => 'semicolon';

  @override
  String get importComma => 'comma';

  @override
  String get importTab => 'tab';

  @override
  String get importFieldLabel => 'Description / payee';

  @override
  String get importFieldDebit => 'Debit (outflow)';

  @override
  String get importFieldCredit => 'Credit (inflow)';

  @override
  String get importFieldIgnore => 'Ignore';

  @override
  String get importDayFirst => 'DD/MM/YYYY';

  @override
  String get importMonthFirst => 'MM/DD/YYYY';

  @override
  String get importYearFirst => 'YYYY-MM-DD';

  @override
  String importLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '$count line',
    );
    return '$_temp0';
  }

  @override
  String get importStatusFresh => 'New';

  @override
  String get importStatusMatch => 'Matches an entry';

  @override
  String get importStatusUnreadable => 'Unreadable';

  @override
  String importCountFresh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'new',
      one: 'new',
    );
    return '$_temp0';
  }

  @override
  String importCountMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'match an entry',
      one: 'matches an entry',
    );
    return '$_temp0';
  }

  @override
  String importCountDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'duplicates skipped',
      one: 'duplicate skipped',
    );
    return '$_temp0';
  }

  @override
  String importCountUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'unreadable lines',
      one: 'unreadable line',
    );
    return '$_temp0';
  }

  @override
  String importDateRange(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String importLinesRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '$count line',
    );
    return '$_temp0 read from the file.';
  }

  @override
  String importLinesReadSome(int count, int shown) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '$count line',
    );
    return '$_temp0 read from the file, the first $shown shown.';
  }

  @override
  String importDoneWaiting(String account) {
    return 'In $account, waiting in “To review”.';
  }

  @override
  String importDoneApproved(int count, String account) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $account, already approved.',
      one: 'In $account, already approved.',
    );
    return '$_temp0';
  }

  @override
  String importDoneMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count merged',
      one: '$count merged',
    );
    return '$_temp0 with what you entered.';
  }

  @override
  String importDoneSkipped(int duplicates, int unreadable) {
    String _temp0 = intl.Intl.pluralLogic(
      duplicates,
      locale: localeName,
      other: '$duplicates duplicates skipped',
      one: '$duplicates duplicate skipped',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unreadable,
      locale: localeName,
      other: '$unreadable unreadable lines',
      one: '$unreadable unreadable line',
    );
    return '$_temp0, $_temp1.';
  }

  @override
  String get importDonePreset => 'Column preset saved.';

  @override
  String journalUndone(String label) {
    return 'Undid: $label';
  }

  @override
  String get journalTheTransaction => 'the transaction';

  @override
  String get journalTheScheduled => 'the scheduled transaction';

  @override
  String journalAssign(String name) {
    return 'Assign to $name';
  }

  @override
  String journalNote(String name) {
    return 'Note of $name';
  }

  @override
  String journalMove(String name) {
    return 'Move to $name';
  }

  @override
  String get journalToAssign => 'the amount left to assign';

  @override
  String journalCreate(String name) {
    return 'Create $name';
  }

  @override
  String journalNewAccount(String name) {
    return 'New account $name';
  }

  @override
  String journalDelete(String name) {
    return 'Delete $name';
  }

  @override
  String journalDeleteMany(int count) {
    return 'Delete $count transactions';
  }

  @override
  String journalRename(String name) {
    return 'Rename $name';
  }

  @override
  String journalLoanTerms(String name) {
    return 'Interest and charges of $name';
  }

  @override
  String get journalLoanCharges => 'Loan interest and charges';

  @override
  String journalDeleteGoal(String name) {
    return 'Delete the goal of $name';
  }

  @override
  String journalGoal(String name) {
    return 'Goal of $name';
  }

  @override
  String get journalCreateBudget => 'Create the budget';

  @override
  String journalTransaction(String payee) {
    return 'Transaction $payee';
  }

  @override
  String journalEdit(String name) {
    return 'Edit $name';
  }

  @override
  String journalScheduled(String payee) {
    return 'Scheduled transaction $payee';
  }

  @override
  String journalEditScheduled(String name) {
    return 'Edit $name (scheduled)';
  }

  @override
  String journalEnter(String name) {
    return 'Enter $name';
  }

  @override
  String journalEnterMany(int count) {
    return 'Enter $count scheduled transactions';
  }

  @override
  String journalSkip(String name) {
    return 'Skip $name';
  }

  @override
  String journalSkipMany(int count) {
    return 'Skip $count scheduled transactions';
  }

  @override
  String journalClear(String name) {
    return 'Clearing of $name';
  }

  @override
  String journalClearMany(int count) {
    return 'Clearing of $count transactions';
  }

  @override
  String journalUnflag(String name) {
    return 'Unflag $name';
  }

  @override
  String journalUnflagMany(int count) {
    return 'Unflag $count transactions';
  }

  @override
  String journalFlag(String name) {
    return 'Flag $name';
  }

  @override
  String journalFlagMany(int count) {
    return 'Flag $count transactions';
  }

  @override
  String journalCategory(String name) {
    return 'Category of $name';
  }

  @override
  String journalCategoryMany(int count) {
    return 'Category of $count transactions';
  }

  @override
  String journalDuplicate(String name) {
    return 'Duplicate $name';
  }

  @override
  String journalReconcile(String name) {
    return 'Reconcile $name';
  }

  @override
  String get journalUndoneReconcile => 'Undid: reconciliation';

  @override
  String journalPin(String name) {
    return 'Pin $name';
  }

  @override
  String journalUnpin(String name) {
    return 'Unpin $name';
  }

  @override
  String journalClose(String name) {
    return 'Close $name';
  }

  @override
  String journalReopen(String name) {
    return 'Reopen $name';
  }

  @override
  String journalApprove(String name) {
    return 'Approve $name';
  }

  @override
  String journalApproveMany(int count) {
    return 'Approve $count transactions';
  }

  @override
  String journalSplit(String name) {
    return 'Split $name';
  }

  @override
  String journalReject(String name) {
    return 'Reject $name';
  }

  @override
  String journalRejectMany(int count) {
    return 'Reject $count transactions';
  }

  @override
  String journalMerge(String name) {
    return 'Merge $name';
  }

  @override
  String journalImport(String account, String what) {
    return 'Import into $account ($what)';
  }

  @override
  String journalImportAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions added',
      one: '1 transaction added',
    );
    return '$_temp0';
  }

  @override
  String journalImportMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions merged',
      one: '1 transaction merged',
    );
    return '$_temp0';
  }

  @override
  String journalImportAlsoMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count merged',
      one: '1 merged',
    );
    return '$_temp0';
  }

  @override
  String get journalFlagName => 'Flag name';

  @override
  String journalHide(String name) {
    return 'Hide $name';
  }

  @override
  String journalShow(String name) {
    return 'Show $name';
  }

  @override
  String journalMoveCategory(String name, String group) {
    return 'Move $name to $group';
  }

  @override
  String get journalCategoryOrder => 'Category order';

  @override
  String get journalGroupOrder => 'Group order';

  @override
  String journalRule(String name) {
    return 'Rule of $name';
  }

  @override
  String journalDeleteRule(String name) {
    return 'Delete a rule of $name';
  }

  @override
  String journalSuggest(String name) {
    return 'Suggest $name';
  }

  @override
  String journalUnsuggest(String name) {
    return 'Stop suggesting $name';
  }

  @override
  String journalMergePayee(String name, String into) {
    return 'Merge $name into $into';
  }

  @override
  String journalMergePayees(int count) {
    return 'Merge $count payees';
  }

  @override
  String get journalRestore => 'Restore a backup';

  @override
  String get journalYnab => 'Import from YNAB';

  @override
  String journalConnect(String name) {
    return 'Connect $name';
  }

  @override
  String journalRenew(String name) {
    return 'Renew $name';
  }

  @override
  String journalSyncFrequency(String name) {
    return 'Sync frequency of $name';
  }

  @override
  String journalResumeSync(String name) {
    return 'Resume syncing $name';
  }

  @override
  String journalPauseSync(String name) {
    return 'Pause syncing $name';
  }

  @override
  String journalSyncStart(String name) {
    return 'Sync start of $name';
  }

  @override
  String journalDisconnect(String name) {
    return 'Disconnect $name';
  }

  @override
  String journalLink(String name) {
    return 'Link $name';
  }

  @override
  String journalUnlink(String name) {
    return 'Unlink $name';
  }

  @override
  String get navStatsShort => 'Stats';

  @override
  String get navShowAmounts => 'Show amounts';

  @override
  String get navHideAmounts => 'Hide amounts';

  @override
  String onboardingStepOf(int step, int count) {
    return '$step of $count';
  }

  @override
  String get onboardingIntro =>
      'Your budget lives on your devices. No account to create, no server: they sync with each other, over Wi-Fi.';

  @override
  String get onboardingWays => 'How to start';

  @override
  String get onboardingCreate => 'Create a budget on this device';

  @override
  String get onboardingCreateText =>
      'Your first device. You start from scratch.';

  @override
  String get onboardingCreateAnotherText => 'You start from scratch.';

  @override
  String get onboardingJoin => 'Join a device that already has the budget';

  @override
  String get onboardingPrivate =>
      'Nothing leaves your devices: syncing goes through your local network and is encrypted end to end.';

  @override
  String get onboardingBudgetTitle => 'Your budget';

  @override
  String get onboardingBudgetText =>
      'You can change everything later in the settings.';

  @override
  String get onboardingNameHint => 'Personal budget';

  @override
  String get onboardingCurrencyLabel => 'Budget currency';

  @override
  String get onboardingSample => 'Amounts will look like this: ';

  @override
  String get onboardingMonthStartHint =>
      'Choose your payday if you think from one paycheck to the next.';

  @override
  String get onboardingYnab => 'Import from YNAB';

  @override
  String get onboardingYnabText => 'With an access token or its export file.';

  @override
  String get onboardingFileText =>
      'A Pécule backup, a YNAB export or a statement from your bank.';

  @override
  String get onboardingFileTypes => 'Budgets and statements';

  @override
  String get onboardingFileUnknown =>
      'Pécule does not recognize this file. Give a Pécule backup, a YNAB export, or a CSV, OFX, QFX or QIF bank statement.';

  @override
  String get onboardingGroupsTitle => 'Your first groups';

  @override
  String get onboardingGroupsText =>
      'Your categories will go in them. Rename them as you like.';

  @override
  String onboardingRemoveGroup(String group) {
    return 'Remove $group';
  }

  @override
  String get onboardingRestoreGroups => 'Put them all back';

  @override
  String onboardingBackupHolds(int accounts, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts accounts',
      one: '$accounts account',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categories',
      one: '$categories category',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get onboardingBankTitle => 'Get your transactions';

  @override
  String get onboardingBankText =>
      'You review each bank line before it goes into the budget.';

  @override
  String get onboardingConnectText =>
      'Automatic and read-only, through Enable Banking.';

  @override
  String get onboardingManual => 'Later, I will enter them by hand';

  @override
  String get onboardingManualText =>
      'You can connect a bank at any time from the settings.';

  @override
  String get onboardingDoneTitle => 'Your budget is ready';

  @override
  String get onboardingDoneText => 'Three things to do next, in this order.';

  @override
  String get onboardingOpen => 'Open my budget';

  @override
  String get onboardingMethod => 'How Pécule works';

  @override
  String get onboardingMethodTitle =>
      'A plan for the money you have, not the money you hope for.';

  @override
  String get onboardingFree =>
      'Free software. Your data stays on your devices.';

  @override
  String get onboardingGroupFixed => 'Fixed costs';

  @override
  String get onboardingGroupEveryday => 'Everyday';

  @override
  String get onboardingGroupSavings => 'Savings goals';

  @override
  String get onboardingGroupLeisure => 'Leisure';

  @override
  String get onboardingJoinCamera =>
      'Scan its QR code, or find it on the Wi-Fi.';

  @override
  String get onboardingJoinAddress =>
      'Find it on the Wi-Fi, or enter its address.';

  @override
  String get onboardingAddAccounts => 'Add your accounts';

  @override
  String get onboardingAddAccountsText =>
      'In Accounts, with their balance today: it becomes your “Left to assign”.';

  @override
  String get onboardingCreateCategories => 'Create your categories';

  @override
  String get onboardingCreateCategoriesText =>
      'In Settings, under each of your groups.';

  @override
  String get onboardingAssign => 'Assign your money';

  @override
  String get onboardingAssignLaterText =>
      'In Budget, share out what is left to assign between your categories.';

  @override
  String onboardingAssignText(String amount) {
    return 'Share out the $amount left to assign between your categories.';
  }

  @override
  String get onboardingReview => 'Review the bank lines';

  @override
  String get onboardingReviewText =>
      'Approve what your bank sent and correct the category when the suggestion is off.';

  @override
  String get onboardingGoals => 'Set goals';

  @override
  String get onboardingGoalsText =>
      'Tell each category how much it needs, and by when.';

  @override
  String get onboardingMethodAssign => 'Assign every euro you have';

  @override
  String get onboardingMethodAssignText =>
      'Only money already in your accounts gets a category. Nothing rests on income that has not arrived yet.';

  @override
  String get onboardingMethodAhead => 'Fund true expenses ahead of time';

  @override
  String get onboardingMethodAheadText =>
      'Yearly bills and repairs get a little every month: they stop being surprises.';

  @override
  String get onboardingMethodAdjust => 'Adjust when life gets in the way';

  @override
  String get onboardingMethodAdjustText =>
      'Overspent a category? Move money from another one. The plan bends, it does not break.';

  @override
  String get onboardingMethodBuffer => 'Build a buffer';

  @override
  String get onboardingMethodBufferText =>
      'Aim to spend this month what you earned last month, and watch your days ahead grow.';

  @override
  String get registerAllSub => 'Cash and credit';

  @override
  String get registerAllMeta => 'All accounts of the budget';

  @override
  String get registerCleared => 'Cleared';

  @override
  String get registerSearch => 'Search for a transaction';

  @override
  String get registerSearchHint => 'Payee, note or category';

  @override
  String get registerFilters => 'Filter transactions';

  @override
  String get registerRunning => 'Running balance';

  @override
  String get registerNoDate => 'No date';

  @override
  String get registerInflow => 'Income · to assign';

  @override
  String get registerNoMatch => 'No transaction matches.';

  @override
  String get registerAllReviewed => 'Everything is reviewed.';

  @override
  String get registerClearFilters => 'Clear filters';

  @override
  String get registerClearedColumn => 'Cleared';

  @override
  String get registerUnselectAll => 'Deselect all';

  @override
  String get registerCategorize => 'Categorize…';

  @override
  String get registerCategorizeTitle => 'Categorize the selection';

  @override
  String get registerFlag => 'Flag';

  @override
  String get registerUnflag => 'Unflag';

  @override
  String get registerClear => 'Mark cleared';

  @override
  String get registerUnclear => 'Mark uncleared';

  @override
  String get registerDuplicate => 'Duplicate';

  @override
  String get registerAddFlag => 'Add a flag';

  @override
  String get registerRemoveFlag => 'Remove the flag';

  @override
  String get registerDetail => 'Transaction details';

  @override
  String get registerCloseDetail => 'Close the details';

  @override
  String get registerOrigin => 'Origin';

  @override
  String get registerNone => 'None';

  @override
  String get registerFromBank => 'Imported from the bank';

  @override
  String get registerByHand => 'Entered by hand';

  @override
  String get registerIsUncleared => 'Uncleared';

  @override
  String get registerIsReconciled => 'Reconciled';

  @override
  String get registerNeverReconciled => 'Never reconciled';

  @override
  String get registerReconciledToday => 'Reconciled today';

  @override
  String registerReviewLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bank lines to review',
      one: '$count bank line to review',
    );
    return '$_temp0';
  }

  @override
  String registerReviewShort(int count) {
    return '$count to review';
  }

  @override
  String registerActions(String payee) {
    return 'Actions for $payee';
  }

  @override
  String registerClearOne(String payee) {
    return 'Mark $payee as cleared';
  }

  @override
  String registerUnclearOne(String payee) {
    return 'Mark $payee as uncleared';
  }

  @override
  String registerLocked(String payee) {
    return '$payee reconciled, locked';
  }

  @override
  String registerDuplicateOf(String day) {
    return 'Possible duplicate of what you entered on $day';
  }

  @override
  String registerReconcileTitle(String account) {
    return 'Reconcile $account';
  }

  @override
  String get registerQuestion =>
      'Is the cleared balance your bank shows exactly this one?';

  @override
  String get registerQuestionHelp =>
      'Only cleared transactions count. Once reconciled, they are locked.';

  @override
  String get registerDiffers => 'No, it differs';

  @override
  String get registerSame => 'Yes, it is the same';

  @override
  String get registerBackToList => 'Cancel and go back';

  @override
  String get registerBankBalance => 'Balance shown by your bank';

  @override
  String get registerGapPending => 'Difference: to work out';

  @override
  String get registerNoGap => 'No difference';

  @override
  String get registerGapHelp =>
      'An adjustment transaction of this amount will be added so that the two balances match.';

  @override
  String get registerNoGapHelp =>
      'The two balances already match, go back to confirm.';

  @override
  String get registerEnterHelp =>
      'Enter the balance as your bank shows it today.';

  @override
  String get registerAdjust => 'Create the adjustment';

  @override
  String get registerReconciled => 'Account reconciled';

  @override
  String get registerUndoReconcile => 'Undo the reconciliation';

  @override
  String get registerFinish => 'Finish';

  @override
  String registerGap(String amount) {
    return 'Difference: $amount';
  }

  @override
  String registerReconciledText(String balance, int locked) {
    String _temp0 = intl.Intl.pluralLogic(
      locked,
      locale: localeName,
      other: '$locked transactions locked',
      one: '$locked transaction locked',
    );
    return 'The cleared balance of $balance matches your bank. $_temp0.';
  }

  @override
  String get registerToAssignSub => 'Income to share out in the budget';

  @override
  String registerCategoryFor(String payee) {
    return 'Category for $payee';
  }

  @override
  String get registerReject => 'Reject';

  @override
  String get registerFilterUncleared => 'Uncleared';

  @override
  String get registerFilterFlagged => 'Flagged';

  @override
  String get registerMissing => 'Account not found';

  @override
  String registerReconciledOn(String date) {
    return 'Reconciled on $date';
  }

  @override
  String get reviewImportBank => 'Import a bank file';

  @override
  String get reviewAllDone => 'Everything is reviewed';

  @override
  String get reviewReady => 'Ready';

  @override
  String get reviewToFile => 'No category';

  @override
  String get reviewDuplicate => 'Duplicate';

  @override
  String get reviewDuplicateTitle => 'Possible duplicate';

  @override
  String get reviewChooseCategory => 'Category to choose';

  @override
  String get reviewKeepAll => 'Keep both';

  @override
  String get reviewApproveChecked => 'Approve the selection';

  @override
  String get reviewRejectChecked => 'Reject the selection';

  @override
  String get reviewCheckHint =>
      'Check lines to approve or reject several at once.';

  @override
  String get reviewSelected => 'Selected transaction';

  @override
  String get reviewBankData => 'Data from the bank';

  @override
  String get reviewLabel => 'Description';

  @override
  String get reviewDate => 'Transaction date';

  @override
  String get reviewReference => 'Reference';

  @override
  String get reviewYourEntry => 'What you entered';

  @override
  String get reviewMergeKeeps =>
      'Merging keeps your category and your note, and marks the transaction as cleared.';

  @override
  String get reviewPrevious => 'Earlier transactions with this payee';

  @override
  String get reviewFirstOne => 'First transaction with this payee.';

  @override
  String get reviewSplitAmount => 'Split the amount…';

  @override
  String get reviewOneBankLine => '1 bank transaction';

  @override
  String get reviewEditSplit => 'Edit the split';

  @override
  String get reviewReasonScheduled => 'Matches a scheduled transaction';

  @override
  String get reviewReasonChosen => 'Chosen by you';

  @override
  String get reviewReasonMissing => 'Choose one to be able to approve';

  @override
  String get reviewReasonSplitWide => 'Each category only counts its share';

  @override
  String get reviewMergedToast => 'Merged with what you entered';

  @override
  String get reviewKeptToast => 'Both transactions are kept';

  @override
  String get reviewUnsplitToast => 'Split removed';

  @override
  String get reviewRuleSaved => ' · rule saved';

  @override
  String reviewReasonDuplicate(String day) {
    return 'Matches the transaction you entered on $day';
  }

  @override
  String reviewLastSync(String when) {
    return 'Last sync $when';
  }

  @override
  String reviewRule(String payee) {
    return 'Always use this category for $payee';
  }

  @override
  String reviewRuleChooser(String payee) {
    return 'Always use the chosen category for $payee';
  }

  @override
  String reviewReject(String payee) {
    return 'Reject $payee';
  }

  @override
  String reviewCategoryOf(String payee) {
    return 'Category of $payee';
  }

  @override
  String reviewEditSplitOf(String payee) {
    return 'Edit the split of $payee';
  }

  @override
  String reviewParts(int count) {
    return '$count categories';
  }

  @override
  String reviewApprovedToast(String payee) {
    return '$payee approved';
  }

  @override
  String reviewRejectedToast(String payee) {
    return '$payee rejected';
  }

  @override
  String reviewApprovedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions approved',
      one: '$count transaction approved',
    );
    return '$_temp0';
  }

  @override
  String reviewRejectedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions rejected',
      one: '$count transaction rejected',
    );
    return '$_temp0';
  }

  @override
  String reviewFiledToast(String category) {
    return 'Filed under $category';
  }

  @override
  String get reviewSplitTitle => 'Split the transaction';

  @override
  String get reviewEqualParts => 'Equal parts';

  @override
  String get reviewAllShared => 'Everything is shared out';

  @override
  String get reviewRestToShare => 'Left to share out';

  @override
  String get reviewOverBy => 'Over the amount by';

  @override
  String get reviewComplete => 'Fill';

  @override
  String get reviewAdjust => 'Adjust';

  @override
  String get reviewSharedAria => 'The whole amount is shared out';

  @override
  String get reviewApply => 'Apply';

  @override
  String reviewBankText(String amount) {
    return 'At the bank and in the account, it stays a single transaction of $amount. Only your categories share the amount.';
  }

  @override
  String reviewAfterwards(String amount) {
    return 'Available after: $amount';
  }

  @override
  String reviewLineCategory(int line) {
    return 'Category of line $line';
  }

  @override
  String reviewLineAmount(int line) {
    return 'Amount of line $line';
  }

  @override
  String reviewRemoveLine(int line) {
    return 'Remove line $line';
  }

  @override
  String reviewMoveRest(int line) {
    return 'Put the difference on line $line';
  }

  @override
  String get reviewEmpty => 'No transactions waiting.';

  @override
  String reviewEmptySynced(String when) {
    return 'No transactions waiting. Last sync $when.';
  }

  @override
  String reviewEmptySyncedWith(String when, String bank) {
    return 'No transactions waiting. Last sync $when with $bank.';
  }

  @override
  String reviewApproveReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Approve $count ready',
      one: 'Approve 1 ready',
    );
    return '$_temp0';
  }

  @override
  String get scheduledAdd => 'New scheduled transaction';

  @override
  String get scheduledPlan => 'Schedule a transaction';

  @override
  String get scheduledFormTitle => 'Scheduled transaction';

  @override
  String get scheduledEmpty => 'No scheduled transactions.';

  @override
  String get scheduledNone => 'No scheduled transactions';

  @override
  String get scheduledWindow => 'Net · next 30 days';

  @override
  String get scheduledWindowShort => '30 days';

  @override
  String get scheduledWindowName => 'Next 30 days';

  @override
  String get scheduledNet => 'Net';

  @override
  String get scheduledEnter => 'Enter now';

  @override
  String get scheduledSkip => 'Skip this time';

  @override
  String get scheduledSkipShort => 'Skip';

  @override
  String get scheduledClear => 'Clear selection';

  @override
  String get scheduledNext => 'Next date';

  @override
  String get scheduledRepeat => 'Repeats';

  @override
  String get scheduledOnDue => 'On the due date';

  @override
  String get scheduledOnDueValue => 'Entered automatically, uncleared';

  @override
  String get scheduledLater => 'Next due dates';

  @override
  String get scheduledDetail => 'Details of the scheduled transaction';

  @override
  String get scheduledEntered => 'Entered';

  @override
  String get scheduledSkipped => 'Skipped once';

  @override
  String get scheduledThisWeek => 'This week';

  @override
  String get scheduledCalendar => 'Calendar';

  @override
  String get scheduledCurrentMonth => 'Current month';

  @override
  String get scheduledPreviousMonth => 'Previous month with transactions';

  @override
  String get scheduledFold => 'Collapse';

  @override
  String get scheduledUpcoming => 'Upcoming';

  @override
  String get scheduledFuture =>
      'A date in the future saves a scheduled transaction.';

  @override
  String get scheduledRepeatHint => 'The next one is created automatically';

  @override
  String scheduledWeekOf(String day) {
    return 'Week of $day';
  }

  @override
  String scheduledCount(int count, String until) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions scheduled by $until',
      one: '$count transaction scheduled by $until',
      zero: 'Nothing scheduled by $until',
    );
    return '$_temp0';
  }

  @override
  String scheduledEnteredOn(String account, String next) {
    return 'Entered today in $account, next due $next';
  }

  @override
  String scheduledSkippedTo(String next) {
    return 'Skipped, now due $next';
  }

  @override
  String scheduledNextOne(String payee, String day) {
    return 'Next: $payee, $day';
  }

  @override
  String scheduledGoTo(String month) {
    return 'Go to $month, the next month with transactions';
  }

  @override
  String scheduledMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
      one: '+$count more',
    );
    return '$_temp0';
  }

  @override
  String scheduledMoreLabel(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See $count more transactions',
      one: 'See $count more transaction',
    );
    return '$_temp0 on $day';
  }

  @override
  String scheduledFoldLabel(String day) {
    return 'Collapse $day';
  }

  @override
  String scheduledDeleteText(String payee, String amount) {
    return '$payee · $amount. It will no longer be created automatically.';
  }

  @override
  String get scheduledTwoWeeks => 'Every 2 weeks';

  @override
  String get scheduledQuarter => 'Every 3 months';

  @override
  String get scheduledOnce => 'Once';

  @override
  String scheduledInDays(String date, int count) {
    return '$date · in $count days';
  }

  @override
  String get settingsManageCategories => 'Add or organize categories';

  @override
  String get settingsBackHome => 'Back to More';

  @override
  String get settingsBackFrom => 'Back to the previous screen';

  @override
  String get settingsSections => 'Settings sections';

  @override
  String get settingsUntitled => 'Untitled budget';

  @override
  String get settingsSearchShort => 'Search…';

  @override
  String get settingsBudgetsHere => 'Budgets on this device';

  @override
  String get settingsBudgetOpen => 'Open';

  @override
  String get settingsBudgetSettings => 'Budget settings';

  @override
  String settingsSwitchBudget(String name) {
    return 'Open budget: $name. Switch budget';
  }

  @override
  String get settingsOnlyHere => 'On this device only';

  @override
  String get settingsNotYet => 'Not available yet';

  @override
  String settingsReviewDesc(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bank lines waiting for review',
      one: 'Bank line waiting for review',
      zero: 'Nothing to review',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportFileDesc => 'CSV, OFX, QFX or QIF';

  @override
  String get settingsBudgetSummary => 'Name, currency and formats';

  @override
  String get settingsDevices => 'Devices and sync';

  @override
  String get settingsLanguage => 'Language and formats';

  @override
  String settingsCategoriesSummary(int groups, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups groups',
      one: '$groups group',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categories',
      one: '$categories category',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get settingsPayees => 'Payees and rules';

  @override
  String settingsPayeesSummary(int payees, int rules) {
    String _temp0 = intl.Intl.pluralLogic(
      payees,
      locale: localeName,
      other: '$payees payees',
      one: '$payees payee',
    );
    String _temp1 = intl.Intl.pluralLogic(
      rules,
      locale: localeName,
      other: '$rules rules',
      one: '$rules rule',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get settingsDisplay => 'Display';

  @override
  String get settingsDisplaySummary => 'Theme, text size, amounts';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsSecuritySummary => 'Lock and encryption';

  @override
  String get settingsData => 'Import and export';

  @override
  String get settingsDataSummary => 'Files, backups, deletion';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsAboutSummary(String version) {
    return 'Version $version';
  }

  @override
  String get settingsNameHint => 'For example, Personal budget';

  @override
  String get settingsUpkeep => 'Maintenance';

  @override
  String get settingsExportBudget => 'Export the budget';

  @override
  String get settingsExportBudgetDesc =>
      'Transactions as CSV, or a full backup as JSON.';

  @override
  String get settingsSync => 'Sync';

  @override
  String get settingsBackups => 'Backups';

  @override
  String get settingsLastBackup => 'Last backup';

  @override
  String get settingsBackupNow => 'Back up now';

  @override
  String get settingsBackupNowDesc =>
      'Saves a full copy to a file on this device.';

  @override
  String get settingsBackupCta => 'Back up';

  @override
  String get settingsBackupRunning => 'Backing up…';

  @override
  String get settingsBackupDone => 'Backed up';

  @override
  String get settingsBackupFailed => 'The backup could not be written';

  @override
  String get settingsAutoBackup => 'Automatic backups';

  @override
  String get settingsAutoBackupDesc =>
      'A copy when the app opens, as often as you choose. The last 14 are kept on this device.';

  @override
  String get settingsRestore => 'Restore a backup';

  @override
  String get settingsRestoreDesc =>
      'Replaces this budget with an earlier copy. You can undo it.';

  @override
  String get settingsRestoreDevices =>
      'Your other devices follow at the next sync.';

  @override
  String get settingsRestorePick => 'Choose a backup';

  @override
  String get settingsRestoreOther => 'Other file…';

  @override
  String get settingsRestoreOtherDesc => 'A backup saved elsewhere';

  @override
  String get settingsRestoreNone => 'No copies on this device yet.';

  @override
  String settingsRestoreTitle(String file) {
    return 'Restore $file?';
  }

  @override
  String get settingsRestoreText =>
      'The budget goes back to exactly what this copy holds. What you did since then disappears, but “Undo” brings it back.';

  @override
  String get settingsRestoreBad => 'This file is not a Pécule backup.';

  @override
  String get settingsRestoreDamaged =>
      'This backup file is damaged or incomplete.';

  @override
  String get settingsRestoreNewer =>
      'This backup comes from a newer version of Pécule.';

  @override
  String get settingsRestoreSealed => 'Encrypted backup';

  @override
  String get settingsRestoreSealedText =>
      'Enter the password chosen to encrypt this backup.';

  @override
  String get settingsRestoreOpen => 'Decrypt';

  @override
  String get settingsWrongPassword => 'Wrong password.';

  @override
  String get settingsRestored => 'Backup restored';

  @override
  String get settingsAppLanguage => 'App language';

  @override
  String get settingsFrench => 'Français';

  @override
  String get settingsRegional => 'Regional formats';

  @override
  String get settingsRegionalNote =>
      'Amounts and calendars, throughout the app.';

  @override
  String settingsAddAria(String name) {
    return 'Add: $name';
  }

  @override
  String get settingsNewGroup => 'New group';

  @override
  String get settingsNewCategory => 'New category';

  @override
  String get settingsGroupName => 'Group name';

  @override
  String get settingsFirstGroup =>
      'Start with a group, for example “Fixed costs”, then add your categories to it.';

  @override
  String get settingsDragTouch => 'Hold a handle and drag to reorder.';

  @override
  String get settingsDragPointer =>
      'Drag a handle to reorder. Click a name to rename it.';

  @override
  String get settingsEmptyGroup => 'No categories in this group yet.';

  @override
  String settingsAddIn(String group) {
    return 'Add a category to $group';
  }

  @override
  String settingsMoveAria(String category) {
    return 'Move $category to another group';
  }

  @override
  String settingsMoveTitle(String category) {
    return 'Move $category';
  }

  @override
  String settingsHideAria(String category) {
    return 'Hide $category';
  }

  @override
  String settingsDeleteAria(String name) {
    return 'Delete $name';
  }

  @override
  String settingsDeleteGroupAria(String group) {
    return 'Delete the group $group';
  }

  @override
  String settingsReorderAria(String name) {
    return 'Reorder $name';
  }

  @override
  String get settingsHidden => 'Hidden';

  @override
  String settingsShowAria(String category) {
    return 'Show $category';
  }

  @override
  String get settingsHiddenNote =>
      'Hidden categories keep their history and no longer appear in the budget or in the lists to choose from.';

  @override
  String settingsDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get settingsDeleteCategoryText =>
      'What is assigned to it goes back to “Left to assign”. Its transactions stay in their accounts, without a category.';

  @override
  String settingsDeleteGroupText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Its $count categories are deleted with it. What is assigned to them goes back to “Left to assign”.',
      one: 'Its category is deleted with it. What is assigned to it goes back to “Left to assign”.',
      zero: 'This group holds no categories.',
    );
    return '$_temp0';
  }

  @override
  String settingsMergeCount(int count) {
    return 'Merge $count payees';
  }

  @override
  String get settingsNoMatch => 'No payee matches this search.';

  @override
  String get settingsClearSearch => 'Clear the search';

  @override
  String get settingsNoPayees =>
      'No payees yet: they come from the transactions you enter or import.';

  @override
  String get settingsRulesNote =>
      'A rule recognizes a bank line as it comes in: it files it, and gives it the payee’s name if you renamed it. You still have to review the line.';

  @override
  String get settingsNoDefault => 'No default category';

  @override
  String get settingsNoRule => 'no rule';

  @override
  String settingsRulesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rules',
      one: '$count rule',
    );
    return '$_temp0';
  }

  @override
  String settingsRuleOn(String account) {
    return 'in $account';
  }

  @override
  String get settingsNoRules =>
      'No rules: nothing recognizes this payee’s bank lines yet.';

  @override
  String get settingsAddRule => 'Add a rule';

  @override
  String settingsEditRule(String rule) {
    return 'Edit the rule $rule';
  }

  @override
  String get settingsNewRule => 'New rule';

  @override
  String get settingsChangeRule => 'Edit rule';

  @override
  String get settingsRuleWhen => 'When the bank description';

  @override
  String get settingsRulePattern => 'Text';

  @override
  String get settingsRuleExpression => 'Regular expression';

  @override
  String get settingsPatternHint => 'For example, CARREFOUR';

  @override
  String get settingsExpressionHint => 'For example, ^CB CARREFOUR';

  @override
  String get settingsBadExpression => 'This expression is not valid.';

  @override
  String get settingsRuleAccount => 'In the account';

  @override
  String get settingsRuleMin => 'Amount of at least';

  @override
  String get settingsRuleMax => 'And at most';

  @override
  String get settingsOptional => 'Optional';

  @override
  String get settingsAmountNote =>
      'The amount is compared without its sign: 100 matches an expense as well as income.';

  @override
  String get settingsBadBounds => 'The minimum is above the maximum.';

  @override
  String get settingsBadAmount => 'Unreadable amount.';

  @override
  String settingsRuleCatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Catches $count bank lines of the budget, for example:',
      one: 'Catches $count bank line of the budget, for example:',
      zero: 'Does not catch any bank line of the budget yet.',
    );
    return '$_temp0';
  }

  @override
  String get settingsDeleteRule => 'Delete rule';

  @override
  String settingsOpsShort(int count) {
    return '$count txn.';
  }

  @override
  String settingsOps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '$count transaction',
    );
    return '$_temp0';
  }

  @override
  String get settingsAutoCategory => 'Automatic categorization';

  @override
  String get settingsFileUnder => 'Then file under';

  @override
  String get settingsSuggest => 'Suggest this payee as you type';

  @override
  String get settingsSuggestDesc => 'Offered when you enter a new transaction.';

  @override
  String get settingsMergeWith => 'Merge with another payee';

  @override
  String settingsMergeTitle(String name) {
    return 'Merge “$name” with…';
  }

  @override
  String get settingsMergeText =>
      'Its transactions and its rule go to the payee you choose.';

  @override
  String get settingsMergeManyText =>
      'Choose the name to keep. The others disappear and their transactions are gathered.';

  @override
  String settingsDeletePayeeTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String settingsDeletePayeeText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Its transactions ($count) keep their amount and their category, but lose the payee and its rule.',
      one: 'Its transaction keeps its amount and its category, but loses the payee and its rule.',
      zero: 'No transaction has this payee: it disappears along with its settings.',
    );
    return '$_temp0';
  }

  @override
  String get settingsRuleReason => 'Category set by your rule';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeDesc => 'System follows the theme of the device.';

  @override
  String get settingsAccent => 'Accent color';

  @override
  String get settingsAccentDesc =>
      'Buttons, links and selections. Status colors do not change.';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get settingsDensity => 'Density';

  @override
  String get settingsDensityDesc =>
      'Compact shows more rows on a large screen.';

  @override
  String get settingsHideDefault => 'Hide amounts by default';

  @override
  String get settingsHideDefaultDesc =>
      'Figures stay blurred until you press the eye.';

  @override
  String get settingsBars => 'Progress bars in the budget';

  @override
  String get settingsBarsDesc => 'Show where each category stands.';

  @override
  String get settingsStartup => 'Startup';

  @override
  String get settingsStartScreen => 'Start screen';

  @override
  String get settingsLocking => 'Lock';

  @override
  String get settingsLock => 'Lock with a code';

  @override
  String get settingsLockDesc =>
      'Asks for your code before showing any amount.';

  @override
  String get settingsBiometrics => 'Unlock with biometrics';

  @override
  String get settingsLockBiometrics => 'Lock with biometrics';

  @override
  String get settingsLockBiometricsCode =>
      'Fingerprint or face first, then your code if that fails.';

  @override
  String get settingsLockBiometricsAlone =>
      'Fingerprint or face, with no code to remember. If that fails, the passcode of your device.';

  @override
  String get settingsBiometricsReason => 'To open your budget.';

  @override
  String get settingsBiometricsHint => 'Fingerprint or face';

  @override
  String get settingsBiometricsFailed =>
      'Biometrics not recognized: nothing has changed';

  @override
  String get settingsUseCode => 'Use the code';

  @override
  String get settingsLockAfter => 'Lock after';

  @override
  String get settingsLockAfterDesc => 'Time spent away from the app.';

  @override
  String get settingsHideInSwitcher => 'Hide the content in the app switcher';

  @override
  String get settingsSetCode => 'Choose a code';

  @override
  String get settingsSetCodeText =>
      '4 to 8 digits. Without it, there is no way to open the app: keep it in mind.';

  @override
  String get settingsCode => 'Code';

  @override
  String get settingsCodeAgain => 'The same code again';

  @override
  String get settingsCodeShort => 'At least 4 digits.';

  @override
  String get settingsCodeDiffers => 'The two codes differ.';

  @override
  String get settingsCodeSave => 'Lock with this code';

  @override
  String get settingsRemoveCode => 'Remove the code';

  @override
  String get settingsRemoveCodeText => 'Enter your code to remove it.';

  @override
  String get settingsWrongCode => 'Wrong code.';

  @override
  String get settingsLocked => 'Pécule is locked';

  @override
  String get settingsLockedText => 'Enter your code to continue.';

  @override
  String get settingsLockedDevice =>
      'With your fingerprint, your face or the passcode of your device.';

  @override
  String get settingsLockedRefused =>
      'Pécule could not recognize you. If your device has no screen lock any more, set one again to open your budget.';

  @override
  String get settingsUnlock => 'Unlock';

  @override
  String get settingsEncryption => 'Encryption';

  @override
  String get settingsEncryptionNote =>
      'With no account and no server, security rests on your devices.';

  @override
  String get settingsEncryptBackups => 'Encrypt backups';

  @override
  String get settingsEncryptBackupsDesc =>
      'Backup files cannot be read without their password. The CSV export of transactions is never encrypted.';

  @override
  String get settingsBackupPassword => 'Backup password';

  @override
  String get settingsBackupPasswordDesc =>
      'Changing it only applies to the next backups: earlier ones keep theirs.';

  @override
  String get settingsBackupPasswordCta => 'Change';

  @override
  String get settingsSetPassword => 'Choose a password';

  @override
  String get settingsSetPasswordText =>
      'You will need it to restore a backup. Nobody can recover it: if you lose it, the files encrypted with it can never be read again. Backups already saved stay as they are.';

  @override
  String get settingsPassword => 'Password';

  @override
  String get settingsPasswordAgain => 'The same password again';

  @override
  String get settingsPasswordShort => 'At least 8 characters.';

  @override
  String get settingsPasswordDiffers => 'The two passwords differ.';

  @override
  String get settingsPasswordSave => 'Encrypt with this password';

  @override
  String get settingsStopEncrypting => 'Stop encrypting backups?';

  @override
  String get settingsStopEncryptingText =>
      'Anyone who opens the file will be able to read the next backups. Those already encrypted will still ask for their password.';

  @override
  String get settingsStopEncryptingConfirm => 'Stop encrypting';

  @override
  String get settingsYnab => 'YNAB budget';

  @override
  String get settingsYnabDesc =>
      'Accounts, categories, assignments and history, with a check of the balances.';

  @override
  String get settingsYnabCta => 'Import';

  @override
  String get settingsBankFile => 'Bank file';

  @override
  String get settingsExportCsv => 'Transactions as CSV';

  @override
  String get settingsExportCsvDesc => 'Every transaction, one per line.';

  @override
  String get settingsExportJson => 'Full backup as JSON';

  @override
  String get settingsExportJsonDesc =>
      'Accounts, categories, goals, rules and history.';

  @override
  String get settingsExportJsonSealed =>
      'Accounts, categories, goals, rules and history. Encrypted with your backup password. |';

  @override
  String settingsExported(String file) {
    return 'Saved: $file';
  }

  @override
  String get settingsDanger => 'Danger zone';

  @override
  String get settingsDeleteBudget => 'Delete this budget';

  @override
  String get settingsDeleteBudgetDesc =>
      'Erases its accounts, categories and transactions from this device.';

  @override
  String get settingsDeleteBudgetCta => 'Delete…';

  @override
  String get settingsDeleteBudgetText =>
      'Its accounts, categories and transactions are erased from this device, along with the history that lets you undo. Your backup files are not touched. The Enable Banking application and the access granted to your banks stay on this device, for another budget. This cannot be undone.';

  @override
  String get settingsDeleteBudgetDevices =>
      'Your other devices keep the budget; this one no longer syncs with them.';

  @override
  String get settingsDeleteBudgetField =>
      'Enter the name of the budget to confirm';

  @override
  String get settingsDeleteBudgetConfirm => 'Delete the budget';

  @override
  String get settingsYes => 'yes';

  @override
  String get settingsNo => 'no';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsSource => 'Source code';

  @override
  String get settingsSourceDesc => 'Reports and contributions are welcome.';

  @override
  String get settingsReleases => 'New versions';

  @override
  String get settingsReleasesDesc =>
      'Every version published, with what changes.';

  @override
  String get settingsOpenLink => 'Open';

  @override
  String get settingsLinkCopied => 'Nothing could open this link: it is copied';

  @override
  String settingsEditValue(String label, String value) {
    return '$label: $value. Edit';
  }

  @override
  String get settingsMonthStartPayday => 'Payday';

  @override
  String get settingsYourPayday => 'Your payday';

  @override
  String get settingsStartDay => 'First day';

  @override
  String settingsPeriodSentence(String month, String first, String last) {
    return '$month will run from $first to $last.';
  }

  @override
  String get settingsNothingScheduled => 'Nothing scheduled';

  @override
  String settingsNextScheduled(String payee, String date) {
    return 'Next: $payee on $date';
  }

  @override
  String get settingsATransaction => 'a transaction';

  @override
  String settingsBackupToday(String time) {
    return 'Today at $time';
  }

  @override
  String settingsBackupOn(String date, String time) {
    return '$date at $time';
  }

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsTextSmall => 'Small';

  @override
  String get settingsTextNormal => 'Normal';

  @override
  String get settingsTextLarge => 'Large';

  @override
  String get settingsDensityComfortable => 'Comfortable';

  @override
  String get settingsDensityCompact => 'Compact';

  @override
  String get settingsLockNow => 'Right away';

  @override
  String settingsMinutes(int count) {
    return '$count min';
  }

  @override
  String get settingsSwitcherBlank => 'Pécule’s preview stays blank there.';

  @override
  String get settingsSwitcherScreenshots =>
      'On this device, it also prevents screenshots in Pécule.';

  @override
  String get settingsRuleContains => 'contains';

  @override
  String get settingsRuleStartsWith => 'starts with';

  @override
  String get settingsRuleEndsWith => 'ends with';

  @override
  String get settingsRuleEquals => 'is exactly';

  @override
  String get settingsRuleRegex => 'matches the expression';

  @override
  String settingsRuleText(String kind, String pattern) {
    return 'description $kind “$pattern”';
  }

  @override
  String settingsAmountBetween(String min, String max) {
    return 'amount from $min to $max';
  }

  @override
  String settingsAmountFrom(String min) {
    return 'amount of at least $min';
  }

  @override
  String settingsAmountUpTo(String max) {
    return 'amount of at most $max';
  }

  @override
  String get settingsSystemLanguage => 'System language';

  @override
  String get settingsEnglish => 'English';

  @override
  String get settingsLanguageSummary => 'English · regional formats';

  @override
  String settingsDayOption(String day) {
    return 'The $day';
  }

  @override
  String get settingsAccentTeal => 'Teal';

  @override
  String get settingsAccentBlue => 'Blue';

  @override
  String get settingsAccentPurple => 'Purple';

  @override
  String get settingsAccentTerracotta => 'Terracotta';

  @override
  String get settingsAccentGraphite => 'Graphite';

  @override
  String settingsRestoreFrom(String name) {
    return 'From “$name”';
  }

  @override
  String get settingsRestoreFromDeleted => 'From a deleted budget';

  @override
  String settingsCsvFile(String date) {
    return 'pecule-transactions-$date.csv';
  }

  @override
  String settingsJsonFile(String date) {
    return 'pecule-backup-$date.json';
  }

  @override
  String get statsSimple => 'Simple';

  @override
  String get statsAdvanced => 'Advanced';

  @override
  String get statsDetail => 'Level of detail';

  @override
  String get statsExport => 'Export as CSV';

  @override
  String get statsExportView => 'Export this view as CSV';

  @override
  String get statsSections => 'Sections';

  @override
  String get statsSection => 'Section';

  @override
  String get statsFilters => 'Filters';

  @override
  String get statsGroups => 'Groups';

  @override
  String get statsAllCategoriesShort => 'All categories';

  @override
  String get statsAllAccountsShort => 'All accounts';

  @override
  String get statsAllCategories => 'All categories';

  @override
  String get statsQuarter => 'Last 3 months';

  @override
  String get statsYear => 'This year';

  @override
  String get statsGroupBy => 'Group by';

  @override
  String get statsShowTable => 'View as table';

  @override
  String get statsShowChart => 'View chart';

  @override
  String get statsMore => 'See details';

  @override
  String get statsHypotheses => 'Assumptions';

  @override
  String get statsEstimate => 'Estimate';

  @override
  String get statsOthers => 'Other';

  @override
  String get statsTotal => 'Total';

  @override
  String statsFileSaved(String file) {
    return '$file saved';
  }

  @override
  String statsFile(String section, String month) {
    return 'statistics-$section-$month.csv';
  }

  @override
  String get statsIncome => 'Income';

  @override
  String get statsKept => 'Set aside';

  @override
  String get statsWhere => 'Where does the money go?';

  @override
  String get statsPace => 'Pace of the month';

  @override
  String get statsHeld => 'On budget?';

  @override
  String get statsHabits => 'Your habits';

  @override
  String get statsFixedCharges => 'Fixed costs and subscriptions';

  @override
  String get statsBuffer => 'Buffer';

  @override
  String get statsWorth => 'Net worth';

  @override
  String get statsTopPayeesNow => 'Your top five payees this month';

  @override
  String statsNowSay(String spent, String income) {
    return 'You have spent $spent of $income in income.';
  }

  @override
  String statsNoComparison(String month) {
    return 'Nothing to compare in $month';
  }

  @override
  String statsKeptShare(String share) {
    return '$share of your income so far';
  }

  @override
  String statsTopShare(String name, String share) {
    return '$name is your biggest expense: $share of your spending.';
  }

  @override
  String statsPaceAria(String day, String now, String before, String month) {
    return 'Spending added up day by day: $now by the $day, against $before in $month on the same date';
  }

  @override
  String statsPaceAlone(String day, String amount) {
    return 'By the $day, you have spent $amount. Last month will serve as a reference once it has some spending.';
  }

  @override
  String statsTodayMark(String amount) {
    return 'Today: $amount';
  }

  @override
  String statsAtDay(String day) {
    return 'On the $day';
  }

  @override
  String get statsThisMonthLower => 'this month';

  @override
  String statsSpentOf(String spent, String assigned) {
    return '$spent of $assigned';
  }

  @override
  String statsOverBy(String amount, String names) {
    return 'Overspent by $amount ($names)';
  }

  @override
  String statsWeekSay(String weekday, String amount) {
    return '$weekday is the day you spend the most: $amount on average, fixed costs aside.';
  }

  @override
  String get statsNoWeek => 'No everyday spending to compare yet.';

  @override
  String statsWeekdayAria(String weekday, String amount) {
    return '$weekday: $amount on average';
  }

  @override
  String get statsOnAverage => 'on average';

  @override
  String statsFixedSay(String month, String year) {
    return '$month a month, or $year a year.';
  }

  @override
  String get statsNoFixed => 'No recurring transactions scheduled.';

  @override
  String statsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return '$_temp0';
  }

  @override
  String get statsNoBuffer =>
      'Not enough spending yet to measure how far ahead you are.';

  @override
  String statsSparkAria(int months, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: 'one month',
    );
    return 'Change over $_temp0, from $from to $to';
  }

  @override
  String get statsNoGoals => 'No savings goals in progress.';

  @override
  String statsReachedIn(String month) {
    return 'At the current pace: reached in $month';
  }

  @override
  String get statsReached => 'Goal reached';

  @override
  String get statsNoRate => 'Nothing put in over the last three months';

  @override
  String statsLateBy(int months, String due) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '$months month',
    );
    return '$_temp0 after the due date ($due)';
  }

  @override
  String get statsBreakdown => 'Breakdown';

  @override
  String get statsChanged => 'What changed';

  @override
  String get statsShare => 'Share';

  @override
  String get statsMonth => 'Month';

  @override
  String get statsVersusAverage => '/ average';

  @override
  String get statsSpentLower => 'spent';

  @override
  String statsBreakdownSay(
    String total,
    String period,
    String top,
    String share,
  ) {
    return '$total spent · $period. $top comes first with $share.';
  }

  @override
  String get statsCloseFilter => 'Close the filter';

  @override
  String get statsNoMatch => 'No spending matches these filters.';

  @override
  String statsMonthsTitle(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': 'This month',
      '2': 'Last two months',
      '3': 'Last three months',
      '6': 'Last six months',
      'other': 'Last $count months',
    });
    return '$_temp0';
  }

  @override
  String statsAverage(String amount) {
    return 'Average $amount';
  }

  @override
  String statsChangedSay(String name) {
    return '$name is the furthest from your usual spending.';
  }

  @override
  String get statsNothingChanged =>
      'Nothing is far from your usual spending this month.';

  @override
  String get statsNoHistory => 'No earlier month to compare with yet.';

  @override
  String get statsUp => 'Up';

  @override
  String get statsDown => 'Down';

  @override
  String get statsUsual => 'Usually';

  @override
  String get statsGap => 'Difference';

  @override
  String get statsIncomeTitle => 'Income and spending';

  @override
  String get statsNoIncome => 'No income or spending over the period.';

  @override
  String get statsNoWorth => 'No account has a balance yet.';

  @override
  String statsIncomeSay(String share) {
    return 'Over the period, you kept $share of your income.';
  }

  @override
  String get statsSaved => 'Saved';

  @override
  String get statsSavingRate => 'Savings rate';

  @override
  String get statsOfIncome => 'of income';

  @override
  String get statsPerMonth => 'Per month';

  @override
  String get statsExpenses => 'Spending';

  @override
  String get statsIncomeLower => 'income';

  @override
  String get statsExpensesLower => 'spending';

  @override
  String statsSavedLower(String share) {
    return 'saved ($share)';
  }

  @override
  String statsIncomeAria(
    String month,
    String income,
    String spent,
    String saved,
  ) {
    return '$month: income $income, spending $spent, saved $saved';
  }

  @override
  String get statsWorthTitle => 'Assets, debts and net worth';

  @override
  String get statsNet => 'Net';

  @override
  String statsWorthAdvancedSay(String net, String change, String month) {
    return 'Net worth: $net, $change since $month.';
  }

  @override
  String statsWorthAria(String month, String assets, String debts, String net) {
    return '$month: assets $assets, debts $debts, net worth $net';
  }

  @override
  String get statsAccountShares => 'Share of each account';

  @override
  String statsAccountsSay(String assets, String debts) {
    return 'Assets: $assets. Debts: $debts.';
  }

  @override
  String get statsEndOfMonth => 'End of month';

  @override
  String get statsRange => 'Range';

  @override
  String get statsRangeLower => 'range';

  @override
  String get statsExpectedLower => 'expected';

  @override
  String get statsSpentSingular => 'spent';

  @override
  String statsAssigned(String amount) {
    return 'Assigned $amount';
  }

  @override
  String statsEndAria(int day, String expected, String assigned) {
    return 'Spending added up and estimated until the $day: $expected expected, for $assigned assigned';
  }

  @override
  String statsEstimateAt(int day) {
    return 'Day $day · estimate';
  }

  @override
  String statsBetween(String low, String high) {
    return '$low to $high';
  }

  @override
  String get statsAtRisk => 'Categories that may go over';

  @override
  String get statsAlreadyOver => 'Already overspent';

  @override
  String get statsWatch => 'Keep an eye on';

  @override
  String statsRunsOutOn(int day) {
    return 'Day $day';
  }

  @override
  String statsLeftAt(String left, String perDay) {
    return '$left left, at $perDay a day';
  }

  @override
  String get statsDailySpending => 'Variable spending per day';

  @override
  String get statsDailySpendingLower => 'variable spending per day';

  @override
  String statsEndNote(String fixed) {
    return 'Fixed costs already paid: $fixed. Range: ±20% on the days left.';
  }

  @override
  String get statsDay => 'Day';

  @override
  String statsDecrease(String name) {
    return 'Decrease: $name';
  }

  @override
  String statsIncrease(String name) {
    return 'Increase: $name';
  }

  @override
  String get statsCash => 'Cash flow over 90 days';

  @override
  String statsCashSay(String account, String low, String day) {
    return 'Balance of $account, day by day. Low point: $low on $day.';
  }

  @override
  String get statsUnderAlert =>
      'The balance would fall below your alert threshold';

  @override
  String get statsAboveAlert => 'The balance stays above your alert threshold';

  @override
  String get statsAlert => 'Alert threshold';

  @override
  String get statsAlertLower => 'alert threshold';

  @override
  String get statsLowPoint => 'Low point';

  @override
  String get statsLowPointLower => ' · low point';

  @override
  String get statsBalanceLower => 'balance';

  @override
  String get statsExpectedBalance => 'estimated balance';

  @override
  String get statsExpectedBalanceTitle => 'Estimated balance';

  @override
  String statsAlertAt(String amount) {
    return 'Alert threshold $amount';
  }

  @override
  String statsOn(String day) {
    return 'On $day';
  }

  @override
  String statsCashAria(String account, String low, String day) {
    return 'Estimated balance of $account over 90 days, low point $low on $day';
  }

  @override
  String get statsNoCash => 'No cash account to project.';

  @override
  String get statsMovement => 'Movement';

  @override
  String get statsGoalsDateSay =>
      'When each goal is reached at the current monthly pace.';

  @override
  String statsGoalsStatus(int late) {
    String _temp0 = intl.Intl.pluralLogic(
      late,
      locale: localeName,
      other: '$late goals would come in after their due date',
      one: '$late goal would come in after its due date',
      zero: 'All your goals are on time',
    );
    return '$_temp0';
  }

  @override
  String get statsGoalReached => 'Reached';

  @override
  String get statsNever => 'Not at this pace';

  @override
  String statsMonthsLate(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '$months month',
    );
    return '$_temp0 after the due date';
  }

  @override
  String get statsOnTime => 'On time';

  @override
  String get statsWhatIf => 'What if I added, per month and per goal?';

  @override
  String get statsWhatIfLower => 'extra payment';

  @override
  String get statsRateNote =>
      'Current payment: average of the last three months.';

  @override
  String get statsReachedOn => 'Reached in';

  @override
  String get statsLeft => 'Left';

  @override
  String get statsBufferAhead => 'Buffer in six months';

  @override
  String statsBufferAheadSay(String days) {
    return 'Against $days today, if you keep saving at the same pace.';
  }

  @override
  String statsBufferAria(String now, String later) {
    return 'Buffer: $now today, $later estimated in six months';
  }

  @override
  String get statsNetSaving => 'Net savings per month';

  @override
  String get statsNetSavingLower => 'net savings per month';

  @override
  String get statsExpectedPlural => 'expected';

  @override
  String get statsWorthAhead => 'Net worth in twelve months';

  @override
  String get statsSeen => 'Actual';

  @override
  String get statsSeenLower => 'actual';

  @override
  String statsWorthAheadAria(String expected) {
    return 'Net worth, actual then estimated over twelve months: $expected expected';
  }

  @override
  String get statsRepay => 'Loan repayment per month';

  @override
  String get statsRepayLower => 'loan repayment';

  @override
  String get statsWorthNote =>
      'Net savings: average of the last months. Range: ±30%.';

  @override
  String get statsHeat => 'The month, day by day';

  @override
  String statsHeatSay(String day, String amount, int empty) {
    String _temp0 = intl.Intl.pluralLogic(
      empty,
      locale: localeName,
      other: '$empty days',
      one: '$empty day',
    );
    return 'Biggest day: the $day ($amount). $_temp0 without spending.';
  }

  @override
  String get statsHeatEmpty => 'No spending this month yet.';

  @override
  String get statsByWeekday => 'By day of the week';

  @override
  String get statsAverageColumn => 'Average';

  @override
  String get statsPayeesTitle => 'Your top payees';

  @override
  String get statsPayeesSay =>
      'Over six months: number of transactions, total and average amount.';

  @override
  String get statsCount => 'Count';

  @override
  String get statsBasket => 'Average amount';

  @override
  String get statsNoPayees => 'No spending over six months.';

  @override
  String statsFromTo(String fromNumber, String from, String to) {
    return '$from to $to';
  }

  @override
  String get statsSinceJanuary => 'Since January';

  @override
  String statsDataSince(String month) {
    return 'Data since $month';
  }

  @override
  String statsSpentLess(String share, String day) {
    return '$share less than on $day';
  }

  @override
  String statsSpentMore(String share, String day) {
    return '$share more than on $day';
  }

  @override
  String statsIncomeSame(String month) {
    return 'Same as in $month';
  }

  @override
  String statsIncomeMore(String amount, String month) {
    return '$amount more than in $month';
  }

  @override
  String statsIncomeLess(String amount, String month) {
    return '$amount less than in $month';
  }

  @override
  String statsPaceLess(String day, String amount, String month) {
    return 'By the $day, you have spent $amount less than in $month on the same date.';
  }

  @override
  String statsPaceMore(String day, String amount, String month) {
    return 'By the $day, you have spent $amount more than in $month on the same date.';
  }

  @override
  String get statsHeldAll => 'All your categories are on budget.';

  @override
  String statsHeldSome(int held, int count) {
    return '$held of $count categories on budget.';
  }

  @override
  String statsChargeLine(String cadence, String date) {
    return '$cadence · next due $date';
  }

  @override
  String statsChargeLinePerMonth(String cadence, String date, String amount) {
    return '$cadence · next due $date · $amount a month';
  }

  @override
  String statsBufferNow(String days) {
    return 'You have $days of spending saved up.';
  }

  @override
  String statsBufferMore(String days, int gap, String month) {
    return 'You have $days of spending saved up, $gap more than in $month.';
  }

  @override
  String statsBufferLess(String days, int gap, String month) {
    return 'You have $days of spending saved up, $gap less than in $month.';
  }

  @override
  String get statsWorthSay => 'What you own, minus what you owe.';

  @override
  String statsWorthSayChange(String change, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: 'one month',
    );
    return 'What you own, minus what you owe: $change in $_temp0.';
  }

  @override
  String get statsGoalsOnTime => 'All your goals are on time.';

  @override
  String statsGoalsLate(int late, int count) {
    return '$late of $count goals would come in after their due date at the current pace.';
  }

  @override
  String get statsTabSpendingText => 'Breakdown, trend, differences';

  @override
  String get statsTabIncomeTitle => 'Income and savings';

  @override
  String get statsTabIncomeText => 'What you have left';

  @override
  String get statsTabWorthText => 'Assets, debts, accounts';

  @override
  String get statsTabForecasts => 'Forecasts';

  @override
  String get statsTabForecastsText => 'End of month, cash flow, goals';

  @override
  String get statsTabHabits => 'Habits';

  @override
  String get statsTabHabitsText => 'Days, week, payees';

  @override
  String get statsFileSpending => 'spending';

  @override
  String get statsFileIncome => 'income';

  @override
  String get statsFileWorth => 'net-worth';

  @override
  String get statsFileForecasts => 'forecasts';

  @override
  String get statsFileHabits => 'habits';

  @override
  String statsInProgress(String month) {
    return '$month · in progress';
  }

  @override
  String statsEstimated(String label) {
    return '$label · estimate';
  }

  @override
  String statsAverageSay(String amount, String month) {
    return '$amount a month on average. $month is in progress.';
  }

  @override
  String statsChangedMore(String amount, String usual) {
    return '$amount more than usual by this date ($usual)';
  }

  @override
  String statsChangedLess(String amount, String usual) {
    return '$amount less than usual by this date ($usual)';
  }

  @override
  String statsShareOfAssets(String type) {
    return '$type · share of assets';
  }

  @override
  String statsShareOfDebts(String type) {
    return '$type · share of debts';
  }

  @override
  String statsEndMore(String expected, String low, String high, String amount) {
    return 'At the current pace, you will end the month at $expected (between $low and $high), $amount more than what is assigned.';
  }

  @override
  String statsEndLess(String expected, String low, String high, String amount) {
    return 'At the current pace, you will end the month at $expected (between $low and $high), $amount less than what is assigned.';
  }

  @override
  String statsCashNote(String payees, String account) {
    return 'Scheduled transactions counted: $payees. Variable spending all comes out of $account.';
  }

  @override
  String get statsCashNone => 'none';

  @override
  String statsGoalLine(String left, String rate) {
    return '$left left, at $rate a month';
  }

  @override
  String statsGoalLineDue(String left, String rate, String due) {
    return '$left left, at $rate a month · due $due';
  }

  @override
  String statsWithExtra(String extra, String when) {
    return 'With $extra more: $when';
  }

  @override
  String statsWithExtraSooner(String extra, String when, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '$months month',
    );
    return 'With $extra more: $when, $_temp0 sooner';
  }

  @override
  String get statsNotSoon => 'not for a long time';

  @override
  String statsBufferNote(String pace, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return 'Recent pace: $pace $_temp0 a month, adjusted for net savings.';
  }

  @override
  String statsWorthAheadSay(String expected, String low, String high) {
    return 'In twelve months: $expected (between $low and $high).';
  }

  @override
  String statsWorthAheadLoans(
    String expected,
    String low,
    String high,
    String loans,
  ) {
    return 'In twelve months: $expected (between $low and $high). Loans: $loans still to repay.';
  }

  @override
  String statsHeatDay(String weekday, String day) {
    return '$weekday the $day';
  }

  @override
  String statsHeatRow(String weekday, int day) {
    return '$weekday $day';
  }

  @override
  String get statsUpcoming => 'upcoming';

  @override
  String get storedChecking => 'Checking';

  @override
  String get storedSavings => 'Savings';

  @override
  String get storedCash => 'Cash';

  @override
  String get storedCreditCard => 'Credit card';

  @override
  String get storedInvestment => 'Investment';

  @override
  String get storedLoan => 'Loan';

  @override
  String get storedOpeningBalance => 'Opening balance';

  @override
  String get storedAdjustment => 'Reconciliation adjustment';

  @override
  String get storedInterest => 'Interest';

  @override
  String get storedInsurance => 'Insurance';

  @override
  String get storedLoanOther => 'Other charges';

  @override
  String get storedCardPayments => 'Card payments';

  @override
  String storedTransfer(String accounts) {
    return 'Transfer: $accounts';
  }

  @override
  String get syncRunning => 'Syncing devices…';

  @override
  String get syncFailing => 'Sync needs a look';

  @override
  String get syncBehind => 'Changes to send';

  @override
  String get syncAway => 'No devices in range';

  @override
  String get syncElsewhere => 'Another budget open elsewhere';

  @override
  String get syncThisDevice => 'This device';

  @override
  String get syncDeviceName => 'Name of this device';

  @override
  String get syncVisible => 'Visible to my other devices';

  @override
  String get syncVisibleDesc =>
      'Only on the network you are on. When hidden, it still syncs with those that know its address.';

  @override
  String get syncPairedNote =>
      'No server: your devices exchange their changes with each other, as soon as Pécule is open on the same Wi-Fi.';

  @override
  String get syncExchanging => 'Exchanging…';

  @override
  String syncToSend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '$count change',
    );
    return '$_temp0 to send to it';
  }

  @override
  String get syncAdd => 'Add a device';

  @override
  String get syncAddDesc => 'Shows a QR code to scan from the new device.';

  @override
  String syncRemoveTitle(String name) {
    return 'Remove “$name”?';
  }

  @override
  String get syncRemoveConfirm => 'Remove the device';

  @override
  String get syncStateAlone => 'This budget lives on this device only.';

  @override
  String get syncStateRunning => 'Exchanging with the devices in range.';

  @override
  String get syncStateFailing =>
      'An exchange did not go through: see why under the device’s name.';

  @override
  String get syncStateAway => 'No paired device on this Wi-Fi right now.';

  @override
  String get syncStateSilent => 'No paired device is responding right now.';

  @override
  String get syncStateElsewhere =>
      'Another budget is open on the paired device. This budget will sync as soon as it is open on both sides.';

  @override
  String get syncStateBehind => 'Some changes are still to be sent.';

  @override
  String syncWaitingAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes are waiting for a device that cannot be reached.',
      one: '1 change is waiting for a device that cannot be reached.',
    );
    return '$_temp0';
  }

  @override
  String get syncSyncNow => 'Sync now';

  @override
  String get syncSyncNowDesc =>
      'Looks for your devices on the Wi-Fi and exchanges the changes.';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncAuto => 'Automatic sync';

  @override
  String get syncAutoDesc =>
      'As soon as two paired devices meet on the same Wi-Fi. When off here, your other devices can still start it.';

  @override
  String get syncNobody =>
      'No device responded. Open Pécule on one of them, on the same network, then sync again. If nothing changes, the firewall of one of the devices may be blocking Pécule.';

  @override
  String get syncCannotListen =>
      'Your other devices cannot reach this one: no network port could be opened. Check that the system lets Pécule access the network, then restart it.';

  @override
  String get syncEncrypted => 'Sync between devices';

  @override
  String get syncEncryptedDesc =>
      'Each pair of devices encrypts its exchanges with a key of its own. It is created when pairing and sent over a link that is already encrypted, which you check by comparing the six digits.';

  @override
  String get syncEncryptedTag => 'Encrypted';

  @override
  String get syncPairText =>
      'On the new device, open Pécule, choose “Join a device” and scan this code. If it already has a budget, this is in Settings, Devices and sync. Both devices must be on the same Wi-Fi.';

  @override
  String get syncHidden =>
      'This device is hidden: it will not appear in the Wi-Fi search. The QR code and the address still work.';

  @override
  String get syncQr => 'Pairing QR code';

  @override
  String get syncPreparing => 'Preparing the code…';

  @override
  String get syncNoCamera => 'Without a camera';

  @override
  String get syncCode => 'Pairing code';

  @override
  String get syncWaiting => 'Waiting for the new device…';

  @override
  String syncAttempts(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left more tries before this code stops working.',
      one: '1 more try before this code stops working.',
    );
    return '$_temp0';
  }

  @override
  String syncAsks(String name) {
    return '$name is asking to join this budget';
  }

  @override
  String get syncCompare =>
      'Accept only if this code also shows on the new device';

  @override
  String syncConfirmThere(String name) {
    return 'Also confirm the code on $name…';
  }

  @override
  String get syncHeld =>
      'For safety, no other request is taken for now. At the next one, the code will have changed: compare it again.';

  @override
  String get syncReopen => 'Wait for a new request';

  @override
  String get syncRefuse => 'Decline';

  @override
  String get syncAccept => 'Accept';

  @override
  String get syncNewCode => 'Show a new code';

  @override
  String get syncNoNetwork =>
      'This device is not on any local network. Connect it to the same Wi-Fi as the new device, then try again.';

  @override
  String syncJoined(String name) {
    return '$name joined this budget';
  }

  @override
  String get syncJoin => 'Join a device';

  @override
  String get syncJoinDesc =>
      'Receives the budget of another device here, next to those you already have.';

  @override
  String get syncJoinHere => 'Join';

  @override
  String get syncJoinText =>
      'On the device that already has your budget, open Settings, Devices and sync, then Add a device.';

  @override
  String get syncWays => 'Way to pair';

  @override
  String get syncWayQr => 'QR code';

  @override
  String get syncWayAddress => 'Address';

  @override
  String get syncCamera => 'Camera preview';

  @override
  String get syncAim => 'Point at the QR code shown on the other device';

  @override
  String get syncAimHint =>
      'Pécule asks for the camera only to read this code.';

  @override
  String get syncScanned => 'QR code recognized';

  @override
  String get syncScanAgain => 'Scan again';

  @override
  String get syncCameraDenied => 'No access to the camera';

  @override
  String get syncCameraDeniedHint =>
      'Allow it for Pécule in the system settings, or use Wi-Fi or the address.';

  @override
  String get syncCameraMissing => 'Camera unavailable';

  @override
  String get syncCameraMissingHint =>
      'Close the apps that are using it, or use Wi-Fi or the address.';

  @override
  String get syncFound => 'Devices found on this Wi-Fi';

  @override
  String get syncSearching => 'Looking for your devices…';

  @override
  String get syncNothingFound =>
      'Nothing shows up? Guest and hotel Wi-Fi often block the search, and so does a firewall. Some systems ask for access to the local network: accept it, or use another way.';

  @override
  String get syncAddress => 'Device address';

  @override
  String syncAddressBad(String example) {
    return 'An address looks like $example.';
  }

  @override
  String syncCodeBad(String example) {
    return 'The code has eight digits, like $example.';
  }

  @override
  String get syncAddressText =>
      'Both are written under the QR code, on the other device. The two devices must be on the same network.';

  @override
  String get syncJoinCta => 'Join this budget';

  @override
  String get syncConnecting => 'Connecting to the other device…';

  @override
  String get syncVerification => 'Verification code';

  @override
  String syncVerifyHere(String name) {
    return 'See whether $name shows this code too. If it is different, or if there is none, cancel: another device answered in its place.';
  }

  @override
  String get syncSameCode => 'It is the same code';

  @override
  String syncVerify(String name) {
    return 'Check that this code also shows on $name, then accept the request there.';
  }

  @override
  String get syncReceiving => 'Receiving the budget';

  @override
  String syncReceivingText(String name) {
    return 'Keep Pécule open here and on $name until the end.';
  }

  @override
  String get syncReceivingStart => 'The other device is getting ready to send…';

  @override
  String syncReceivedShare(String share) {
    return '$share received';
  }

  @override
  String get syncStopTitle => 'Stop receiving?';

  @override
  String get syncStopText =>
      'What has already arrived is erased from this device. The other one keeps its budget; remove this device from its list if you will not join it again.';

  @override
  String get syncStopConfirm => 'Stop and erase';

  @override
  String get syncErasing => 'Erasing what had arrived…';

  @override
  String get syncDoneTitle => 'Budget received';

  @override
  String syncDoneText(String name) {
    return 'This device and $name now keep each other up to date.';
  }

  @override
  String syncCutText(String name) {
    return 'The budget from $name has not fully arrived yet. It resumes as soon as both devices open Pécule on the same network.';
  }

  @override
  String get syncPhone => 'Phone';

  @override
  String get syncTablet => 'Tablet';

  @override
  String get syncComputer => 'Computer';

  @override
  String get syncUpToDate => 'Devices up to date';

  @override
  String get syncSummaryAlone => 'No other device · backups';

  @override
  String syncSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paired devices',
      one: '$count paired device',
    );
    return '$_temp0 · backups';
  }

  @override
  String get syncNear => 'On this Wi-Fi';

  @override
  String get syncSilent => 'On this Wi-Fi, no response';

  @override
  String get syncFar => 'Out of range';

  @override
  String get syncOtherBudget => 'Another budget is open there';

  @override
  String syncDeviceSynced(String when) {
    return 'synced $when';
  }

  @override
  String get syncDeviceNeverSynced => 'never synced';

  @override
  String get syncRemoveText =>
      'It will no longer get your changes nor send its own. The budget it already holds stays there until you erase it on that device.';

  @override
  String get syncRemoveTextOthers =>
      'If it is also paired with another of your devices, remove it there too.';

  @override
  String get syncNoDevice => 'No devices';

  @override
  String get syncInProgress => 'In progress';

  @override
  String get syncToCheck => 'Needs a look';

  @override
  String get syncWaitingState => 'Waiting';

  @override
  String get syncUpToDateState => 'Up to date';

  @override
  String get syncAllExchanged => 'Everything is exchanged.';

  @override
  String syncLastExchange(String when) {
    return 'Last exchange $when.';
  }

  @override
  String syncNotOfferingOne(String name) {
    return '$name is on this network but is not expecting anyone: open Add a device there.';
  }

  @override
  String get syncNotOfferingMany =>
      'Your devices are on this network but none is expecting anyone: open Add a device on one of them.';

  @override
  String get syncArrived => 'Everything has arrived';

  @override
  String syncArrivedText(int accounts, int categories, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accounts accounts',
      one: '$accounts account',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categories',
      one: '$categories category',
    );
    return '$_temp0, $_temp1 and the whole history, received from $name.';
  }

  @override
  String get syncByItself => 'Syncing takes care of itself';

  @override
  String get syncByItselfText =>
      'As soon as two of your devices open Pécule on the same Wi-Fi, they exchange their changes.';

  @override
  String get syncAnywhere => 'Enter transactions wherever you are';

  @override
  String get syncAnywhereText =>
      'Everything works without a network. What you enter goes out the next time the devices meet.';

  @override
  String get syncOnlyHere => 'On this device';

  @override
  String get syncOtherOpen => 'Another budget open';

  @override
  String get syncTampered =>
      'Data altered on the way was rejected. Start again, preferably on a network you trust.';

  @override
  String get syncExchangeUnreachable =>
      'It is on this network but does not respond. Open Pécule on it; if it has a firewall, allow TCP port 47800 there.';

  @override
  String get syncExchangeInterrupted =>
      'The exchange was cut off before the end. Keep Pécule open on both devices, then sync again.';

  @override
  String get syncExchangeProtocol =>
      'It gave an unexpected response. Update Pécule on both devices, then sync again.';

  @override
  String get syncExchangeUnsupportedVersion =>
      'The two devices have versions of Pécule that are too far apart. Update both, then sync again.';

  @override
  String get syncExchangeUnknownDevice =>
      'It may no longer recognize this device, or another one answered in its place. Open Pécule on the other device, check that it still has this one in its Paired devices, then sync again. If it no longer does, or if nothing changes, remove it here, delete the budget on the device that is least up to date, then, from that one, join the other.';

  @override
  String get syncExchangeWrongKey =>
      'The two devices may no longer have the same key, or another one answered in its place. Open Pécule on the other device, check that it still has this one in its Paired devices, then sync again. If it no longer does, or if nothing changes, remove it here, delete the budget on the device that is least up to date, then, from that one, join the other.';

  @override
  String get syncExchangeLocalOutdated =>
      'This device has an older version of Pécule than the other one. Update it here to resume syncing.';

  @override
  String get syncExchangePeerOutdated =>
      'It has an older version of Pécule. Update it there to resume syncing.';

  @override
  String get syncExchangeClockSkew =>
      'The clocks of the two devices are more than a day apart. Set the date and time of the one that is wrong, then sync again.';

  @override
  String get syncExchangeSameDevice =>
      'Both devices have the same identity, probably because the data of one was copied to the other. Remove it here, delete the budget on the device that is least up to date, then, from that one, join the other.';

  @override
  String get syncExchangeStoreFailed =>
      'The budget on this device could not be read or written. Free up some space if needed, restart Pécule, then sync again.';

  @override
  String get syncExchangePeerFailed =>
      'It could not read or write its budget. Free up some space on it if needed, restart Pécule there, then sync again.';

  @override
  String get syncJoinUnreachable =>
      'The other device does not respond. Keep Add a device open on it and check that both are on the same network. If it has a firewall, allow TCP port 47800 there.';

  @override
  String get syncJoinInterrupted =>
      'The connection was cut off before the end. Keep Pécule open on both devices, then start again.';

  @override
  String get syncJoinProtocol =>
      'The other device gave an unexpected response. Check the address, and update Pécule on both devices.';

  @override
  String get syncJoinUnsupportedVersion =>
      'The two devices have versions of Pécule that are too far apart. Update both, then start again.';

  @override
  String get syncJoinCannotListen =>
      'No network port could be opened. Check that the system lets Pécule access the network, then restart it.';

  @override
  String get syncJoinWrongCode =>
      'This code is not, or no longer, the one of the other device. It changes every time: use the one shown there right now.';

  @override
  String get syncJoinLocalOutdated =>
      'This device has an older version of Pécule than the other one. Update it here, then start again.';

  @override
  String get syncJoinPeerOutdated =>
      'The other device has an older version of Pécule. Update it there, then start again.';

  @override
  String get syncJoinClockSkew =>
      'The clocks of the two devices are more than a day apart. Set the date and time of the one that is wrong, then start again.';

  @override
  String get syncJoinSameDevice =>
      'Both devices have the same identity. Check the address; if it is right, clear Pécule’s data on this one in the system settings, then start again.';

  @override
  String get syncJoinNotEmpty =>
      'This device already holds a budget, and two budgets do not mix. Delete it first in Settings, Import and export.';

  @override
  String get syncJoinBadInvite =>
      'This is not a Pécule pairing code. Scan the one shown by Add a device on the other device.';

  @override
  String get syncJoinNoOffer =>
      'The other device is not expecting anyone. On it, open Settings, Devices and sync, then Add a device, and start again.';

  @override
  String get syncJoinBusy =>
      'The other device is already answering another one. Wait a moment, then start again.';

  @override
  String get syncJoinTooManyAttempts =>
      'Too many failed tries: this code no longer works. Show a new one on the other device, then start again.';

  @override
  String get syncJoinOfferExpired =>
      'This code has expired. Show a new one on the other device, then start again.';

  @override
  String get syncJoinRefused =>
      'The request was declined on the other device. If the two codes were the same, start again and accept it there.';

  @override
  String get syncJoinCancelled =>
      'The request was canceled. Start again whenever you like.';

  @override
  String get syncJoinPeerCancelled =>
      'The window was closed on the other device. Open Add a device again there, then start again.';

  @override
  String get syncJoinStoreFailed =>
      'The budget on this device could not be read or written. Free up some space if needed, restart Pécule, then start again.';

  @override
  String get syncJoinPeerFailed =>
      'The other device could not read or write its budget. Restart Pécule there, then start again.';

  @override
  String get syncHostInterrupted =>
      'The connection with the new device was cut off. Keep Pécule open on both sides, then start again there.';

  @override
  String get syncHostProtocol =>
      'A device gave an unexpected response. Update Pécule on both sides, then start again there.';

  @override
  String get syncHostUnsupportedVersion =>
      'The two devices have versions of Pécule that are too far apart. Update both, then start again there.';

  @override
  String get syncHostWrongCode =>
      'A device gave a wrong code. Check the digits entered there, then start again.';

  @override
  String get syncHostLocalOutdated =>
      'This device has an older version of Pécule than the new one. Update it here, then start again.';

  @override
  String get syncHostPeerOutdated =>
      'The new device has an older version of Pécule. Update it there, then start again.';

  @override
  String get syncHostClockSkew =>
      'The clocks of the two devices are more than a day apart. Set the date and time of the one that is wrong, then start again there.';

  @override
  String get syncHostSameDevice =>
      'Both devices have the same identity. Clear Pécule’s data on the new one in its system settings, then start again.';

  @override
  String get syncHostNotEmpty =>
      'The new device already holds a budget, and two budgets do not mix. Delete it there first, in Settings, Import and export.';

  @override
  String get syncHostTooManyAttempts =>
      'Too many failed tries: this code no longer works. Show a new one.';

  @override
  String get syncHostOfferExpired => 'This code has expired. Show a new one.';

  @override
  String get syncHostRefused =>
      'Request declined. The code is still valid: start again there if that was a mistake.';

  @override
  String get syncHostCancelled => 'This code no longer works. Show a new one.';

  @override
  String get syncHostPeerCancelled =>
      'The new device gave up. Start again there whenever you like.';

  @override
  String get syncHostStoreFailed =>
      'The budget on this device could not be read or written. Free up some space if needed, restart Pécule, then show a new code.';

  @override
  String get syncHostPeerFailed =>
      'The new device could not write the budget. Free up some space on it if needed, restart Pécule there, then start again.';

  @override
  String get transactionEditTitle => 'Edit transaction';

  @override
  String get transactionKindGroup => 'Transaction type';

  @override
  String get transactionOut => 'Expense';

  @override
  String get transactionIncome => 'Income';

  @override
  String get transactionSaveAndNew => 'Save and add another';

  @override
  String get transactionDeleteTransaction => 'Delete transaction';

  @override
  String get transactionNeedAmount => 'Enter an amount.';

  @override
  String get transactionChoosePayee => 'Choose a payee';

  @override
  String get transactionPayeeHint => 'Payee name';

  @override
  String get transactionTransfers => 'Transfers between accounts';

  @override
  String transactionTransferTo(String account) {
    return 'Transfer to $account';
  }

  @override
  String transactionTransferFrom(String account) {
    return 'Transfer from $account';
  }

  @override
  String get transactionPayeeGroup => 'Saved payees';

  @override
  String get transactionSearchPayee => 'Search or enter a new payee';

  @override
  String get transactionNoPayeeMatch => 'No payee matches. Create it above.';

  @override
  String transactionCreatePayee(String name) {
    return 'Create “$name”';
  }

  @override
  String transactionPayeeRule(String category) {
    return 'Rule: $category';
  }

  @override
  String get transactionLineCategory => 'Category of this line';

  @override
  String get transactionFromRule => 'Set by your rule';

  @override
  String get transactionToAssignHint =>
      'Income to share out between your categories';

  @override
  String get transactionSplitOption => 'Split…';

  @override
  String get transactionSplitAcross => 'Split across several categories';

  @override
  String get transactionSplitHint =>
      'Share this amount out between several categories';

  @override
  String transactionSplitValue(int count) {
    return 'Split across $count categories';
  }

  @override
  String get transactionSplitMark => 'Split transaction';

  @override
  String transactionSplitShort(int count) {
    return 'Split · $count categories';
  }

  @override
  String transactionOverspend(String amount) {
    return 'Overspent by $amount — to cover from another category once saved';
  }

  @override
  String get transactionSplit => 'Split';

  @override
  String get transactionRemoveLine => 'Remove this line';

  @override
  String get transactionRest => 'Left';

  @override
  String get transactionFillRest => 'Put what is left on the last line';

  @override
  String get transactionLineAmount => 'Amount of this line';

  @override
  String get transactionChooseAccount => 'Choose an account';

  @override
  String get transactionYesterday => 'Yesterday';

  @override
  String get transactionPreviousDay => 'Previous day';

  @override
  String get transactionNextDay => 'Next day';

  @override
  String get transactionNoFlag => 'No flag';

  @override
  String get transactionFlagHint => 'Rename a flag by editing its name.';

  @override
  String get transactionChoose => 'Choose';

  @override
  String get transactionChosen => 'Chosen';

  @override
  String get transactionNoteHint => 'Add a note';

  @override
  String get transactionClearedOn => 'On the bank statement';

  @override
  String get transactionClearedOff => 'Not on the bank statement yet';

  @override
  String get transactionKeep => 'Keep it';

  @override
  String get transactionKeypadMinus => 'Subtract';

  @override
  String get transactionNoAccountTitle => 'Add an account first';

  @override
  String get transactionNoAccountText =>
      'A transaction belongs to an account. Create the one it took place in, with its balance today.';

  @override
  String get transactionPlanned => 'Transaction scheduled';

  @override
  String get transactionSaved => 'Transaction saved';

  @override
  String transactionPartOf(String amount) {
    return 'Part of a transaction of $amount';
  }

  @override
  String transactionLineAmountOf(String category) {
    return 'Amount for $category';
  }

  @override
  String get transactionThisLine => 'this line';

  @override
  String transactionFlagName(String color) {
    return 'Name of the $color flag';
  }

  @override
  String get transactionRed => 'Red';

  @override
  String get transactionOrange => 'Orange';

  @override
  String get transactionGreen => 'Green';

  @override
  String get transactionBlue => 'Blue';

  @override
  String get transactionTeal => 'Teal';

  @override
  String get transactionGray => 'Gray';

  @override
  String transactionDeleteText(String payee, String amount) {
    return '$payee · $amount. Its amount goes back to the category and to the account balance. You can undo this from the history.';
  }

  @override
  String transactionDeleteTransferText(String payee, String amount) {
    return '$payee · $amount. The transfer disappears from both accounts. You can undo this from the history.';
  }

  @override
  String get ynabTitle => 'Import from YNAB';

  @override
  String get ynabExit => 'Leave the import';

  @override
  String get ynabSourceTitle => 'Where should your budget come from?';

  @override
  String get ynabSourceText =>
      'Pécule only reads: nothing is changed or deleted in YNAB.';

  @override
  String get ynabSourceGroup => 'Source of the import';

  @override
  String get ynabFileSource => 'Export file';

  @override
  String get ynabFileSourceText =>
      'The simplest. Everything happens offline, with nothing to connect.';

  @override
  String get ynabApiSource => 'Direct access, with a token';

  @override
  String get ynabApiSourceText =>
      'The most complete: goals and scheduled transactions come along too.';

  @override
  String get ynabPickFile => 'Choose the archive exported from YNAB';

  @override
  String get ynabPickFileText =>
      'The .zip archive as is, or its two files: the plan and the register.';

  @override
  String get ynabRemoveFile => 'Remove the archive';

  @override
  String get ynabFileTypes => 'YNAB export';

  @override
  String get ynabPlan => 'Plan';

  @override
  String get ynabRegister => 'Register';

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
      other: '$monthsString months',
      one: '$monthsString month',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categoriesString categories',
      one: '$categoriesString category',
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
      other: '$operationsString transactions',
      one: '$operationsString transaction',
    );
    String _temp1 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString accounts',
      one: '$accountsString account',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get ynabHowFile => 'Get the export';

  @override
  String get ynabNotYnab =>
      'This file is not a YNAB export: it has neither a plan nor a register.';

  @override
  String get ynabNoRegister =>
      'The register, the file of transactions, is missing. Give the whole archive, or its two files together.';

  @override
  String get ynabNoPlan =>
      'The plan, the file of categories, is missing. Give the whole archive, or its two files together.';

  @override
  String get ynabBadArchive =>
      'This archive does not open. Download it from YNAB again.';

  @override
  String get ynabToken => 'Personal access token';

  @override
  String get ynabTokenField => 'YNAB personal access token';

  @override
  String get ynabTokenHint => 'Paste the token here';

  @override
  String get ynabReadPlans => 'Read my plans';

  @override
  String get ynabReread => 'Read again';

  @override
  String get ynabReading => 'Reading…';

  @override
  String ynabPlansFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString plans found',
      one: '$countString plan found',
    );
    return 'Valid token · $_temp0';
  }

  @override
  String get ynabPlanToTake => 'Plan to import';

  @override
  String ynabModified(String day) {
    return 'Changed on $day';
  }

  @override
  String get ynabHowToken => 'Create the token';

  @override
  String get ynabTokenNote =>
      'The token is used for a single read, from this device. It is neither saved nor sent to your other devices. You can revoke it in YNAB as soon as the import is over.';

  @override
  String get ynabBadToken =>
      'YNAB refuses this token. Check that it is copied in full, or create another one.';

  @override
  String get ynabTooMany =>
      'YNAB limits a token to 200 requests per hour. Try again a little later.';

  @override
  String get ynabNotFound =>
      'This plan no longer exists in YNAB. Read your plans again.';

  @override
  String get ynabUnreachable =>
      'YNAB is not responding. Check this device’s connection, then try again.';

  @override
  String get ynabNoPlans => 'This YNAB account has no plan to import.';

  @override
  String get ynabCompareTitle => 'What each source brings';

  @override
  String get ynabCompareTable => 'Content imported by each source';

  @override
  String get ynabContent => 'Content';

  @override
  String get ynabTokenShort => 'Token';

  @override
  String get ynabCarried => 'Imported';

  @override
  String get ynabPartly => 'Partly imported';

  @override
  String get ynabNotCarried => 'Not imported';

  @override
  String get ynabCompareAccounts => 'Accounts, balances and transactions';

  @override
  String get ynabComparePayees => 'Payees, notes, cleared marks';

  @override
  String get ynabCompareCategories =>
      'Categories, groups, assignments of each month';

  @override
  String get ynabCompareSplits => 'Splits';

  @override
  String get ynabCompareSplitsNote => 'Each part becomes a transaction';

  @override
  String get ynabCompareTypes => 'Type of each account';

  @override
  String get ynabCompareTypesNote =>
      'Not in the file: to confirm in the next step';

  @override
  String get ynabCompareHidden => 'Hidden categories';

  @override
  String get ynabCompareHiddenNote => 'The file does not say which ones are';

  @override
  String get ynabContentTitle => 'Here is what was read';

  @override
  String ynabContentFromPlan(String plan) {
    return 'Everything comes from the plan “$plan”. Uncheck what you do not want to import.';
  }

  @override
  String get ynabContentFromFile =>
      'Everything comes from the two files of the archive. Uncheck what you do not want to import.';

  @override
  String ynabAccountsKept(int kept, int all) {
    return '$kept of $all imported';
  }

  @override
  String ynabTake(String name) {
    return 'Import $name';
  }

  @override
  String get ynabClosed => 'Closed';

  @override
  String ynabTypeOf(String name) {
    return 'Type of the account $name';
  }

  @override
  String get ynabTypeNote =>
      'The file does not say what type each account is: it is worked out from its name and transactions. Correct it if needed, especially for cards and tracking accounts.';

  @override
  String get ynabBanks => 'Connected banks';

  @override
  String get ynabBanksText =>
      'Your banks stay connected. Choose the account taken over from YNAB that each bank account will feed. Transactions already in YNAB are recognised, not added twice.';

  @override
  String get ynabLinkLater => 'Link later';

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
      other: '$groupsString groups',
      one: '$groupsString group',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categoriesString categories',
      one: '$categoriesString category',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get ynabCardPaymentsTo =>
      'Not imported: card spending comes out of its own categories';

  @override
  String ynabTakeHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import the $count hidden categories',
      one: 'Import the hidden category',
    );
    return '$_temp0';
  }

  @override
  String ynabHiddenText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They arrive hidden, with their history.',
      one: 'It arrives hidden, with its history.',
    );
    return '$_temp0';
  }

  @override
  String get ynabWords => 'The words change, not the data';

  @override
  String get ynabCheckTitle => 'Check before importing';

  @override
  String get ynabCheckText =>
      'The balances Pécule works out are compared with YNAB’s, account by account.';

  @override
  String get ynabHistory => 'History to import';

  @override
  String get ynabAllHistory => 'The whole history';

  @override
  String ynabAllHistoryText(int months, String since) {
    final intl.NumberFormat monthsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String monthsString = monthsNumberFormat.format(months);

    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$monthsString months',
      one: '$monthsString month',
    );
    return '$_temp0, since $since. Full statistics from day one.';
  }

  @override
  String ynabSinceYear(int year) {
    return 'Since January 1, $year';
  }

  @override
  String get ynabSinceYearText =>
      'One opening balance per account replaces what comes before.';

  @override
  String get ynabBalancesOnly => 'Balances only';

  @override
  String get ynabBalancesOnlyText =>
      'A fresh start: accounts, categories and the assignments of the current month.';

  @override
  String ynabOperationsShort(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString txns.',
      zero: 'No txns.',
    );
    return '$_temp0';
  }

  @override
  String get ynabNameNote =>
      'The name of the budget in Pécule, on all your devices.';

  @override
  String get ynabNameMissing => 'Give the budget a name.';

  @override
  String get ynabReplaceNote =>
      'The import replaces the budget on this device, in a single action: “Undo” puts it back as it was.';

  @override
  String get ynabBalanceCheck => 'Balance check';

  @override
  String get ynabBalanceTable => 'Balances in YNAB and in Pécule';

  @override
  String get ynabSame => 'Identical';

  @override
  String get ynabDiffer => 'Different';

  @override
  String get ynabNotGiven => 'Not provided';

  @override
  String ynabMismatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amounts differ from YNAB.',
      one: 'One amount differs from YNAB.',
    );
    return '$_temp0';
  }

  @override
  String get ynabToAssignNotGiven =>
      'The export file does not give YNAB’s amount left to assign: Pécule’s is worked out from the assignments and the transactions.';

  @override
  String get ynabToAssignCards =>
      'What was assigned to card payments goes back to the amount left to assign: Pécule does not have those categories.';

  @override
  String get ynabToAssignChoices =>
      'The accounts or categories left aside change the amount left to assign.';

  @override
  String get ynabTodo => 'To redo by hand';

  @override
  String get ynabTodoGoalsText =>
      'The export file does not hold them. Categories arrive without a goal.';

  @override
  String get ynabTodoScheduledText =>
      'Not in the exported register: create them again in Scheduled.';

  @override
  String ynabSkippedGoals(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString goals not imported',
      one: '$countString goal not imported',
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
      other: '$countString scheduled transactions not imported',
      one: '$countString scheduled transaction not imported',
    );
    return '$_temp0';
  }

  @override
  String get ynabUseToken => 'Import them too, with an access token';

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
      other: '$goalsString goals',
      one: '$goalsString goal',
    );
    String _temp1 = intl.Intl.pluralLogic(
      scheduled,
      locale: localeName,
      other: '$scheduledString scheduled transactions',
      one: '$scheduledString scheduled transaction',
    );
    return 'Also imported thanks to the token: $_temp0 and $_temp1. Nothing to redo by hand.';
  }

  @override
  String get ynabDoneTitle => 'Budget imported';

  @override
  String get ynabDoneMatch =>
      'The balances match YNAB. Your subscription and your data there are not touched.';

  @override
  String get ynabDoneText =>
      'Your subscription and your data in YNAB are not touched.';

  @override
  String get ynabOpeningsOnly => 'Opening balances';

  @override
  String get ynabDoneExtras => 'Goals · scheduled';

  @override
  String get ynabOpenBudget => 'Open the budget';

  @override
  String get ynabOpenBank => 'Connect my bank';

  @override
  String get ynabOpenDevices => 'Add my other devices';

  @override
  String get ynabSource => 'Source';

  @override
  String get ynabTokenSource => 'Access token';

  @override
  String get ynabToChoose => 'To choose';

  @override
  String get ynabDestination => 'Destination';

  @override
  String get ynabReplacesBudget => 'Replaces this budget';

  @override
  String ynabBalancesOn(String day) {
    return 'Balances as of $day';
  }

  @override
  String ynabOperations(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString transactions',
      one: '$countString transaction',
      zero: 'Opening balances only',
    );
    return '$_temp0';
  }

  @override
  String ynabAccountsOf(int kept, int all) {
    return '$kept of $all';
  }

  @override
  String ynabBarText(String source, int accounts, String operations) {
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString accounts',
      one: '$accountsString account',
    );
    return '$source · $_temp0 · $operations';
  }

  @override
  String get ynabNextSource =>
      'Pécule reads the content and shows you the accounts and categories it found. Nothing is created yet.';

  @override
  String get ynabNextContent =>
      'You choose how far back the history goes, then the balances are compared with YNAB’s.';

  @override
  String get ynabNextCheck =>
      'The budget is created on this device. Your other devices get it at their next sync.';

  @override
  String get ynabReadContent => 'Read the content';

  @override
  String get ynabTakeOver => 'Import the budget';

  @override
  String get ynabTakingOver => 'Import in progress…';

  @override
  String get ynabTakingOverShort => 'Importing…';

  @override
  String get ynabWriting => 'Writing the budget to this device…';

  @override
  String get ynabReadingContent => 'Reading the content…';

  @override
  String get ynabFailed =>
      'The import could not be saved. Nothing was changed.';

  @override
  String get ynabFromImport => 'Coming from YNAB?';

  @override
  String get ynabFromImportText =>
      'Import the whole budget at once rather than one account at a time.';

  @override
  String get ynabStepCheck => 'Check';

  @override
  String get ynabStepSourceLong => 'Choose the source';

  @override
  String get ynabStepContentLong => 'Accounts and categories';

  @override
  String ynabDetected(String separator, String decimal, String dates) {
    String _temp0 = intl.Intl.selectLogic(separator, {
      'tab': 'tabs',
      'other': 'commas',
    });
    String _temp1 = intl.Intl.selectLogic(decimal, {
      'comma': 'decimal comma',
      'other': 'decimal point',
    });
    return 'Detected: columns separated by $_temp0, $_temp1, dates as $dates.';
  }

  @override
  String get ynabFileHow1 =>
      'Open YNAB in a browser: its mobile apps have no export.';

  @override
  String get ynabFileHow2 =>
      'Click the name of the plan, at the top left, then “Export Plan”.';

  @override
  String get ynabFileHow3 => 'Give the downloaded archive here, as is.';

  @override
  String get ynabApiHow1 =>
      'In YNAB on the web, open “Account Settings”, then “Developer Settings”.';

  @override
  String get ynabApiHow2 =>
      'Under “Personal Access Tokens”, create a token with “New Token”. An account created with Google or Apple has to set a password first.';

  @override
  String get ynabApiHow3 =>
      'Copy it right away: YNAB shows it in full only once.';

  @override
  String ynabFilesFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files recognized',
      one: '$countString file recognized',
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
      other: '$countString transactions',
      one: '$countString transaction',
    );
    return '$_temp0';
  }

  @override
  String ynabOffBudget(String operations) {
    return '$operations · off budget';
  }

  @override
  String ynabAccountWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'accounts',
      one: 'account',
    );
    return '$_temp0';
  }

  @override
  String ynabCategoryWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'categories',
      one: 'category',
    );
    return '$_temp0';
  }

  @override
  String ynabOperationWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'transactions',
      one: 'transaction',
    );
    return '$_temp0';
  }

  @override
  String ynabMonthWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'months of budget',
      one: 'month of budget',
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
      other: '$accountsString accounts',
      one: '$accountsString account',
    );
    return 'Everything matches to the cent: $_temp0.';
  }

  @override
  String ynabAllMatchToAssign(int accounts) {
    final intl.NumberFormat accountsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String accountsString = accountsNumberFormat.format(accounts);

    String _temp0 = intl.Intl.pluralLogic(
      accounts,
      locale: localeName,
      other: '$accountsString accounts',
      one: '$accountsString account',
    );
    return 'Everything matches to the cent: $_temp0 and the amount left to assign.';
  }

  @override
  String ynabSkippedGoalsText(String names) {
    return '$names: Pécule does not track this kind of goal.';
  }

  @override
  String ynabSkippedScheduledText(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'split',
      one: 'split',
    );
    return '$names: $_temp0, or on a schedule Pécule does not know.';
  }

  @override
  String ynabSourceMark(String source, String mark) {
    return '$source: $mark';
  }

  @override
  String get updateTitle => 'New version';

  @override
  String updateOffer(String version, String size) {
    return 'Version $version is available ($size). Pécule closes to install it, and your budget stays as it is.';
  }

  @override
  String get updateInstall => 'Install';

  @override
  String updateDownloading(String received, String total) {
    return 'Downloading: $received of $total';
  }

  @override
  String get updateConfirm =>
      'Confirm the installation in the Android window. Pécule then closes.';

  @override
  String get updateUnreachable =>
      'The download did not finish. Check the connection and the free space, then try again.';

  @override
  String get updateDamaged =>
      'The file received is not the one expected, and was deleted. Try again later.';

  @override
  String get updateCancelled => 'The installation was cancelled.';

  @override
  String get updateConflict =>
      'Android refuses this update: it is not signed like the installed version, which stays in place.';

  @override
  String get updateRefused =>
      'Android could not install the update. The current version stays in place.';

  @override
  String get updateNone => 'Pécule is up to date.';

  @override
  String get updateRow => 'Update';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available.';
  }

  @override
  String get updateCheck => 'Check';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateCheckFailed => 'The check failed. Try again later.';

  @override
  String get updateAuto => 'Check automatically';

  @override
  String get updateAutoDesc =>
      'Once a day, Pécule asks GitHub which version is the latest. Nothing of your budget is sent.';
}
