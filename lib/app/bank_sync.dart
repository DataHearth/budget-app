import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/month.dart';
import '../data/budget_repository.dart';
import '../data/database.dart';
import '../data/device_database.dart';
import '../import/bank_api.dart';
import '../import/bank_sync.dart';
import '../import/classify.dart';
import '../import/enable_banking.dart';
import '../import/statement.dart';
import 'providers.dart';

/// The aggregator's client for the application set on this device.
/// Overridden in tests, which stand in for the network.
final bankApiProvider = Provider<BankApi Function(BankAppSettings app)>(
  (ref) =>
      (app) => EnableBankingApi(
        EnableBankingApp(
          id: app.id.trim(),
          key: app.key!,
          redirectUrl: app.redirectUrl.trim(),
        ),
        httpSend,
        now: ref.read(clockProvider),
      ),
);

Future<bool> _openLink(Uri uri) async {
  try {
    // Out of the app: a bank's page needs the browser the user is signed in
    // with, or the bank's own application.
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// Opens an address in the browser; false when nothing on the device can, and
/// the user has to. Overridden in tests.
final linkOpenerProvider = Provider<Future<bool> Function(Uri uri)>(
  (ref) => _openLink,
);

/// The application set on this device, the same whatever the budget.
final bankAppProvider = StreamProvider<BankAppSettings>(
  (ref) => ref.watch(deviceDatabaseProvider).watchBankApp(),
);

/// The consents of the budgets deleted that still hold, and that the budget
/// open does not use already.
final bankConsentsProvider = StreamProvider<List<BankConsent>>((ref) {
  final used = ref
      .watch(
        budgetDataProvider.select(
          (data) => [
            for (final c in data.value?.bankConnections ?? const [])
              if (!c.deleted) c.sessionId,
          ].join(' '),
        ),
      )
      .split(' ');
  final clock = ref.watch(clockProvider);
  return ref
      .watch(deviceDatabaseProvider)
      .watchBankConsents()
      .map(
        (all) => [
          for (final c in all)
            if (c.validUntil.isAfter(clock()) && !used.contains(c.sessionId)) c,
        ],
      );
});

final bankDeviceProvider = StreamProvider<BankDeviceState>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield* repo.watchBankDevice();
});

/// Talks to the aggregator for the screens and the shell, and brings what
/// it answers into the budget through the repository.
class BankSync {
  BankSync(this._ref);

  final Ref _ref;
  final _running = <String, Future<BankLogEntry?>>{};

  Future<BudgetRepository> get _repo => _ref.read(repositoryProvider.future);

  DeviceDatabase get _device => _ref.read(deviceDatabaseProvider);

  DateTime get _now => _ref.read(clockProvider)();

  /// Null until the application is set on this device.
  Future<BankApi?> api() async {
    final app = await _device.bankApp();
    if (!app.complete) return null;
    return _ref.read(bankApiProvider)(app);
  }

  /// Asks the aggregator about the application, and keeps the environment
  /// it runs in. Throws a [BankApiException] when it cannot.
  Future<BankApplication> check() async {
    final api = await this.api();
    if (api == null) throw const BankApiException(BankProblem.refused);
    final application = await api.application();
    await _device.saveBankApp(
      (await _device.bankApp()).copyWith(
        environment: application.environment,
        checkedAt: _now,
      ),
    );
    return application;
  }

  /// Brings [lines] into [accountId] as bank lines waiting for a review.
  /// Returns how many were added.
  Future<int> _bring(String? accountId, List<StatementLine> lines) async {
    final repo = await _repo;
    final data = await repo.load();
    final account = data.accounts
        .where((a) => a.id == accountId && !a.deleted)
        .firstOrNull;
    if (account == null || lines.isEmpty) return 0;
    final rows = classifyLines(
      lines,
      account.id,
      [...data.transactions, for (final d in data.duplicates) d.bank],
      payees: data.payees,
      rules: data.payeeRules,
      rejectedStay: true,
    );
    final (added, _) = await repo.importStatement(account, rows, pending: true);
    return added;
  }

  /// Syncs [connection] now: the new booked transactions of its accounts
  /// land in « À valider ». Null when no application is set. A sync of the
  /// same connection under way is joined rather than run twice.
  Future<BankLogEntry?> sync(BankConnectionRow connection) {
    // The callback must not return what it removes: whenComplete waits for
    // a returned future, and this one is the very future being completed.
    return _running[connection.id] ??= _sync(connection).whenComplete(() {
      _running.remove(connection.id);
    });
  }

  Future<BankLogEntry?> _sync(BankConnectionRow connection) async {
    final api = await this.api();
    if (api == null) return null;
    final repo = await _repo;
    final now = _now;
    final last = (await repo.bankLog())
        .where((e) => e.connection == connection.id)
        .firstOrNull;
    if (bankStatus(connection, now: now, last: last) == BankStatus.expired) {
      // Said once in the log, not at every try.
      if (last != null && (last.expired || last.closed)) return last;
      final entry = BankLogEntry(
        at: now,
        bank: connection.bank,
        connection: connection.id,
        expired: true,
      );
      await repo.recordBankSync(connection.id, entry, succeeded: false);
      return entry;
    }
    final times = await repo.bankTimes(connection.id);
    final data = await repo.load();
    final accounts = {
      for (final a in data.accounts)
        if (!a.deleted) a.id,
    };
    var added = 0;
    final read = <String, LinkRead>{};
    BankProblem? problem;
    try {
      for (final link in data.bankLinks) {
        if (link.deleted ||
            !link.enabled ||
            link.connectionId != connection.id ||
            link.uid == null ||
            !accounts.contains(link.accountId)) {
          continue;
        }
        final since = link.since ?? dayKey(now);
        final lines = await api.transactions(
          link.uid!,
          from: bankSyncFrom(
            since: since,
            accountId: link.accountId,
            last: times.links[link.id],
          ),
        );
        added += await _bring(link.accountId, lines);
        read[link.id] = (since: since, account: link.accountId!);
      }
    } on BankApiException catch (e) {
      problem = e.problem;
    }
    final entry = BankLogEntry(
      at: now,
      bank: connection.bank,
      connection: connection.id,
      added: added,
      problem: problem,
    );
    await repo.recordBankSync(
      connection.id,
      entry,
      succeeded: problem == null,
      read: read,
    );
    return entry;
  }

  /// Syncs every connection whose frequency calls for it. Returns how many
  /// were synced.
  Future<int> ifDue() async {
    if (!(await _device.bankApp()).complete) return 0;
    final repo = await _repo;
    final now = _now;
    var count = 0;
    for (final connection in (await repo.load()).bankConnections) {
      if (connection.deleted || connection.sessionId == null) continue;
      final times = await repo.bankTimes(connection.id);
      if (!bankSyncDue(
        frequency: frequencyOf(connection.frequency),
        lastSuccess: times.success,
        lastAttempt: times.attempt,
        now: now,
      )) {
        continue;
      }
      await sync(connection);
      count++;
    }
    return count;
  }

  /// Links the accounts of [plans] to the budget and brings their
  /// transactions in, as the first sync of the connection. A new account
  /// opens at what the bank holds less the transactions brought in; the
  /// balance is asked for here when the plan does not have it yet, and so are
  /// the transactions of an account [history] does not hold, by uid. Renews
  /// [connectionId] when given. Returns the connection's id and its log
  /// entry.
  Future<(String, BankLogEntry)> connect({
    required BankInfo bank,
    required BankSession session,
    required List<BankLinkPlan> plans,
    String? connectionId,
    Map<String, List<StatementLine>> history = const {},
  }) async {
    final api = await this.api();
    if (api == null) throw const BankApiException(BankProblem.refused);
    final repo = await _repo;
    final now = _now;
    final fetched = <String, List<StatementLine>>{};
    final openings = <String, int>{};
    for (final plan in plans) {
      if (plan.target is SkipAccount) continue;
      final lines = switch (history[plan.account.uid]) {
        final known? => [
          for (final l in known)
            if (l.date == null || l.date!.compareTo(plan.since) >= 0) l,
        ],
        null => await api.transactions(plan.account.uid, from: plan.since),
      };
      fetched[plan.account.hash] = lines;
      if (plan.target is! NewAccount) continue;
      final balance = plan.balance ?? await api.balance(plan.account.uid);
      if (balance != null) {
        openings[plan.account.hash] =
            balance -
            lines.fold(0, (sum, l) => sum + (l.readable ? l.amount! : 0));
      }
    }
    final id = await repo.connectBank(
      bank: bank,
      session: session,
      plans: plans,
      today: now,
      connectionId: connectionId,
      openings: openings,
    );
    await _device.forgetBankConsent(session.id);
    var added = 0;
    final read = <String, LinkRead>{};
    for (final link in (await repo.load()).bankLinks) {
      final account = link.accountId;
      if (link.deleted || link.connectionId != id || account == null) continue;
      added += await _bring(account, fetched[link.hash] ?? const []);
      if (link.since case final since?) {
        read[link.id] = (since: since, account: account);
      }
    }
    final entry = BankLogEntry(
      at: now,
      bank: bank.name,
      connection: id,
      added: added,
    );
    await repo.recordBankSync(id, entry, succeeded: true, read: read);
    return (id, entry);
  }

  /// The session of [consent], for the budget open to take up. Null when the
  /// bank no longer honours it: it is then forgotten.
  Future<BankSession?> resume(BankConsent consent) async {
    final api = await this.api();
    if (api == null) throw const BankApiException(BankProblem.refused);
    final session = await api.session(consent.sessionId);
    if (session == null) await _device.forgetBankConsent(consent.sessionId);
    return session;
  }

  /// Ends [consent] at the bank, then forgets it. Throws a
  /// [BankApiException], and keeps it, when the aggregator does not confirm.
  Future<void> withdraw(BankConsent consent) async {
    final api = await this.api();
    if (api == null) throw const BankApiException(BankProblem.refused);
    try {
      await api.closeSession(consent.sessionId);
    } on BankApiException catch (e) {
      // It ended already.
      if (e.problem != BankProblem.rejected) rethrow;
    }
    await _device.forgetBankConsent(consent.sessionId);
  }

  /// Ends the consent at the bank, then forgets [connection]. Returns
  /// whether the aggregator confirmed the end; the connection is forgotten
  /// either way.
  Future<bool> disconnect(BankConnectionRow connection) async {
    var closed = false;
    final api = await this.api();
    if (api != null && connection.sessionId != null) {
      try {
        await api.closeSession(connection.sessionId!);
        closed = true;
      } on BankApiException {
        closed = false;
      }
    }
    final repo = await _repo;
    await repo.disconnectBank(connection);
    if (closed) {
      await repo.recordBankSync(
        connection.id,
        BankLogEntry(
          at: _now,
          bank: connection.bank,
          connection: connection.id,
          closed: true,
        ),
        succeeded: false,
      );
    }
    return closed;
  }
}

final bankSyncProvider = Provider<BankSync>(BankSync.new);
