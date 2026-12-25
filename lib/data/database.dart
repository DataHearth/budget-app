import 'dart:async';

import 'package:drift/drift.dart';

part 'database.g.dart';

/// The journal: append-only and the source of truth. Every other synced table
/// is a projection rebuilt from it, one row per (entity, row) and one column
/// per field.
@TableIndex(name: 'ops_by_field', columns: {#entity, #row, #field, #id})
class Ops extends Table {
  /// Packed [Hlc] of the operation.
  TextColumn get id => text()();
  TextColumn get batch => text()();
  TextColumn get entity => text()();
  TextColumn get row => text()();
  TextColumn get field => text()();

  /// JSON-encoded new value.
  TextColumn get value => text()();

  /// JSON-encoded value the field held on this device before the operation,
  /// which is what undoing it restores.
  TextColumn get prev => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One user action, made of one or more operations. Kept on this device only:
/// undo history is not shared with paired devices.
@DataClassName('BatchRow')
class Batches extends Table {
  TextColumn get id => text()();
  TextColumn get label => text()();

  /// Set on a batch that reverts another one.
  TextColumn get undoes => text().nullable()();
  BoolColumn get undone => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// Projection tables. The journal writes them one field at a time, starting
// from a row that only has its id, so every other column needs a default or
// must be nullable.

@DataClassName('GroupRow')
class CategoryGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withDefault(const Constant(''))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().nullable()();
  TextColumn get name => text().withDefault(const Constant(''))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// `monthly`, `yearly`, `target` or `balance`; null without a goal.
  TextColumn get goalKind => text().nullable()();
  IntColumn get goalAmount => integer().nullable()();

  /// Day of the month a monthly goal is due; null means the end of the month.
  IntColumn get goalDay => integer().nullable()();

  /// `YYYY-MM` a target must be reached by, or a yearly goal falls due.
  TextColumn get goalMonth => text().nullable()();

  /// Months between two due dates of a yearly goal; null means a year.
  IntColumn get goalEvery => integer().nullable()();

  /// A monthly or yearly goal that counts what the category still holds and
  /// only asks for what brings it back to its amount.
  BoolColumn get goalRefill => boolean().withDefault(const Constant(false))();

  /// A target that starts again, a year later, once its month has passed.
  BoolColumn get goalRepeat => boolean().withDefault(const Constant(false))();

  /// `YYYY-MM` the goal asks nothing in.
  TextColumn get goalSnoozed => text().nullable()();

  TextColumn get note => text().nullable()();

  /// The credit account this category keeps the money of its bill for:
  /// spending on the card moves here from the category it is filed under.
  TextColumn get accountId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What the user wrote about one month of the budget.
@DataClassName('MonthNoteRow')
class MonthNotes extends Table {
  /// `YYYY-MM`.
  TextColumn get id => text()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AssignmentRow')
class Assignments extends Table {
  /// Always `categoryId|month`. A random id would let two devices create two
  /// rows for the same category and month, and both amounts would count.
  TextColumn get id => text()();
  TextColumn get categoryId => text().nullable()();

  /// `YYYY-MM`.
  TextColumn get month => text().nullable()();
  IntColumn get amount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withDefault(const Constant(''))();

  /// `cash`, `credit` or `tracking`. Tracking accounts stay out of the budget.
  TextColumn get kind => text().withDefault(const Constant('cash'))();

  /// What the user called it when creating it (`Épargne`, `Prêt`…); [kind]
  /// is derived from it. Null on accounts created before it was recorded.
  TextColumn get type => text().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// Listed first in its family.
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();

  /// `YYYY-MM-DD` the account was closed on; null while it is open. A closed
  /// account keeps its history but is folded away from the lists.
  TextColumn get closedOn => text().nullable()();

  /// `YYYY-MM-DD` of the last reconciliation with the bank's statement.
  TextColumn get reconciledOn => text().nullable()();

  /// What a loan is charged each month, see `LoanTerms`; null when nothing.
  IntColumn get loanRate => integer().nullable()();
  IntColumn get loanInsurance => integer().nullable()();
  IntColumn get loanOther => integer().nullable()();

  /// `YYYY-MM` of the first month the app writes these charges in itself.
  TextColumn get loanFrom => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TransactionRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().nullable()();

  /// `YYYY-MM-DD`.
  TextColumn get date => text().nullable()();
  TextColumn get payee => text().withDefault(const Constant(''))();
  TextColumn get memo => text().withDefault(const Constant(''))();

  /// Integer cents; negative for money going out.
  IntColumn get amount => integer().withDefault(const Constant(0))();
  TextColumn get categoryId => text().nullable()();

  /// Income that feeds « à attribuer » instead of a category.
  BoolColumn get inflow => boolean().withDefault(const Constant(false))();

  /// Seen on the bank's statement.
  BoolColumn get cleared => boolean().withDefault(const Constant(false))();

  /// The other half of a transfer: the transaction of the other account,
  /// which carries the opposite amount.
  TextColumn get transferId => text().nullable()();

  /// Came from the bank and still waits for the user to approve it. It
  /// already counts in the account and in the budget.
  BoolColumn get pending => boolean().withDefault(const Constant(false))();

  /// The line as the bank wrote it; empty on a transaction entered by hand.
  TextColumn get bankLabel => text().withDefault(const Constant(''))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// Cleared and checked against the bank's balance: locked, it can no longer
  /// be uncleared.
  BoolColumn get reconciled => boolean().withDefault(const Constant(false))();

  /// The colour of the marker the user put on it (`red`, `blue`); null
  /// without one.
  TextColumn get flag => text().nullable()();

  /// The shares of a transaction split between several categories, as
  /// written by `encodeSplit`; [categoryId] is then null. The whole list is
  /// one field, so that two devices never merge into shares that no longer
  /// add up to [amount].
  TextColumn get split => text().nullable()();

  /// The bank's own identifier of the line it sent: an OFX `FITID` or an
  /// Enable Banking `entry_reference`. Null on a transaction entered by
  /// hand, or from a file that writes none.
  TextColumn get bankReference => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A transaction to come: once, or again and again. When its [date] arrives
/// it is entered as a transaction and moves on to its next occurrence.
@DataClassName('ScheduledRow')
class ScheduledTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().nullable()();

  /// `YYYY-MM-DD` of the next occurrence.
  TextColumn get date => text().nullable()();
  TextColumn get payee => text().withDefault(const Constant(''))();
  TextColumn get memo => text().withDefault(const Constant(''))();

  /// Integer cents; negative for money leaving [accountId].
  IntColumn get amount => integer().withDefault(const Constant(0))();
  TextColumn get categoryId => text().nullable()();
  BoolColumn get inflow => boolean().withDefault(const Constant(false))();

  /// The account money goes to when this is a transfer.
  TextColumn get transferAccountId => text().nullable()();

  /// A [Repeat] name; null for a transaction that happens once.
  TextColumn get every => text().nullable()();

  /// The day of the month the user chose. Monthly occurrences fall back to
  /// the last day of shorter months, and come back to this one after.
  IntColumn get day => integer().nullable()();

  /// Given to each occurrence, as [Transactions.split].
  TextColumn get split => text().nullable()();

  /// Given to each occurrence, as [Transactions.flag].
  TextColumn get flag => text().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The settings of the budget that every device shares, one row per
/// setting: its [id] is the setting's key.
@DataClassName('SettingRow')
class BudgetSettings extends Table {
  TextColumn get id => text()();
  TextColumn get value => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What the user set for a payee. Payees themselves are the names written on
/// transactions: a row exists only once one of these fields was changed.
@DataClassName('PayeeRow')
class Payees extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withDefault(const Constant(''))();

  /// Proposed when this payee is chosen in the transaction form, and given
  /// to the bank lines its rule catches.
  TextColumn get categoryId => text().nullable()();

  /// The single rule of schema 12 and earlier, which became a
  /// [PayeeRules] row: read only to move it there.
  TextColumn get labelContains => text().nullable()();

  /// Offered among the suggestions of the transaction form.
  BoolColumn get suggest => boolean().withDefault(const Constant(true))();

  /// Named after a bank label and never renamed: its rule files the lines it
  /// catches, and each keeps its own label as its payee.
  BoolColumn get fromLabel => boolean().withDefault(const Constant(false))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One way a payee recognises a bank line: its label, and when they are set,
/// its account and the size of its amount. A line one of them catches gets
/// the payee's category, and its name when the user named it.
@DataClassName('PayeeRuleRow')
class PayeeRules extends Table {
  TextColumn get id => text()();
  TextColumn get payeeId => text().withDefault(const Constant(''))();

  /// How [pattern] reads the label: contains, startsWith, endsWith, equals
  /// or regex.
  TextColumn get kind => text().withDefault(const Constant('contains'))();
  TextColumn get pattern => text().withDefault(const Constant(''))();
  TextColumn get accountId => text().nullable()();

  /// Bounds, in cents, of the amount's size whatever its sign.
  IntColumn get amountMin => integer().nullable()();
  IntColumn get amountMax => integer().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The read-only access to a bank, granted to the aggregator for a while.
@DataClassName('BankConnectionRow')
class BankConnections extends Table {
  TextColumn get id => text()();

  /// The bank as the aggregator names it.
  TextColumn get bank => text().withDefault(const Constant(''))();

  /// Two-letter ISO 3166 code.
  TextColumn get country => text().nullable()();
  TextColumn get sessionId => text().nullable()();

  /// UTC ISO 8601 date-time the consent ends at.
  TextColumn get validUntil => text().nullable()();

  /// How many days the consent was granted for.
  IntColumn get consentDays => integer().nullable()();

  /// A [BankFrequency] name.
  TextColumn get frequency => text().withDefault(const Constant('every6h'))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One account of a bank connection and the account of the budget its
/// transactions go to.
@DataClassName('BankLinkRow')
class BankLinks extends Table {
  /// Always `connectionId|hash`: renewing the consent finds the same row.
  TextColumn get id => text()();
  TextColumn get connectionId => text().nullable()();

  /// Null while the user has not said where its transactions go: it is then
  /// left out of every sync.
  TextColumn get accountId => text().nullable()();

  /// The aggregator's identification hash, the same in every session.
  TextColumn get hash => text().nullable()();

  /// The aggregator's id of the account in the current session.
  TextColumn get uid => text().nullable()();

  /// The account as the bank names it.
  TextColumn get name => text().withDefault(const Constant(''))();

  /// Masked: only the country code and the last four characters are kept.
  TextColumn get iban => text().nullable()();

  /// `YYYY-MM-DD` of the oldest transaction to bring in.
  TextColumn get since => text().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Knows whether statements are running.
class _Statements extends QueryInterceptor {
  var _running = 0;
  Completer<void>? _over;

  Future<T> _run<T>(Future<T> statement) {
    if (_running++ == 0) _over = Completer();
    return statement.whenComplete(() {
      if (--_running == 0) _over!.complete();
    });
  }

  /// Returns when no statement runs, and none follows from the last one.
  Future<void> idle() async {
    do {
      await _over?.future;
      await Future<void>.delayed(Duration.zero);
    } while (_running > 0);
  }

  // A transaction that waits for its turn is under way too.
  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      _run(super.ensureOpen(executor, user));

  @override
  Future<void> commitTransaction(TransactionExecutor inner) =>
      _run(super.commitTransaction(inner));

  @override
  Future<void> rollbackTransaction(TransactionExecutor inner) =>
      _run(super.rollbackTransaction(inner));

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => _run(super.runBatched(executor, statements));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _run(super.runCustom(executor, statement, args));

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _run(super.runInsert(executor, statement, args));

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _run(super.runDelete(executor, statement, args));

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _run(super.runUpdate(executor, statement, args));

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => _run(super.runSelect(executor, statement, args));
}

@DriftDatabase(
  tables: [
    Ops,
    Batches,
    Meta,
    CategoryGroups,
    Categories,
    Assignments,
    Accounts,
    Transactions,
    ScheduledTransactions,
    BudgetSettings,
    Payees,
    PayeeRules,
    BankConnections,
    BankLinks,
    MonthNotes,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : this._(e, _Statements());

  AppDatabase._(QueryExecutor e, this._statements)
    : super(
        e is DatabaseConnection
            ? e.interceptWith(_statements)
            : e.interceptWith(_statements),
      );

  final _Statements _statements;

  /// Closes once what is under way, such as a run of several writes, came to
  /// its end.
  Future<void> closeWhenIdle() async {
    await _statements.idle();
    await close();
  }

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(accounts, accounts.type);
      if (from < 3) {
        await m.addColumn(transactions, transactions.cleared);
        await m.addColumn(transactions, transactions.transferId);
      }
      if (from < 4) {
        await m.addColumn(transactions, transactions.pending);
        await m.addColumn(transactions, transactions.bankLabel);
      }
      if (from < 5) await m.createTable(scheduledTransactions);
      if (from < 6) {
        await m.createTable(budgetSettings);
        await m.createTable(payees);
      }
      if (from < 7) {
        await m.createTable(bankConnections);
        await m.createTable(bankLinks);
      }
      if (from < 8) {
        await m.addColumn(categories, categories.goalRepeat);
        await m.addColumn(categories, categories.goalSnoozed);
        await m.addColumn(categories, categories.note);
        await m.addColumn(categories, categories.accountId);
        await m.createTable(monthNotes);
      }
      if (from < 9) {
        await m.addColumn(accounts, accounts.pinned);
        await m.addColumn(accounts, accounts.closedOn);
        await m.addColumn(accounts, accounts.reconciledOn);
        await m.addColumn(transactions, transactions.reconciled);
        await m.addColumn(transactions, transactions.flag);
      }
      if (from < 10) {
        await m.addColumn(transactions, transactions.split);
        // Before version 5 the table did not exist: its step above created
        // it whole, this column included.
        if (from >= 5) {
          await m.addColumn(scheduledTransactions, scheduledTransactions.split);
          await m.addColumn(scheduledTransactions, scheduledTransactions.flag);
        }
      }
      if (from < 11) {
        await m.addColumn(transactions, transactions.bankReference);
      }
      // Before version 6 the table did not exist: its step above created it
      // whole, this column included.
      if (from >= 6 && from < 12) await m.addColumn(payees, payees.fromLabel);
      if (from < 13) await m.createTable(payeeRules);
      if (from < 14) {
        await m.addColumn(accounts, accounts.loanRate);
        await m.addColumn(accounts, accounts.loanInsurance);
        await m.addColumn(accounts, accounts.loanOther);
        await m.addColumn(accounts, accounts.loanFrom);
      }
      if (from < 15) {
        await m.addColumn(categories, categories.goalEvery);
        await m.addColumn(categories, categories.goalRefill);
      }
    },
  );
}
