import 'package:drift/drift.dart'
    show StringExpressionOperators, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/statement.dart';

import '../bank_fake.dart';

StatementLine _line(String date, int amount, String label) =>
    StatementLine(date: date, amount: amount, label: label);

void main() {
  group('rules', () {
    test('an automatic sync is due once its interval has passed', () {
      final now = DateTime(2026, 12, 20, 12);
      bool due(BankFrequency f, {DateTime? success, DateTime? attempt}) =>
          bankSyncDue(
            frequency: f,
            lastSuccess: success,
            lastAttempt: attempt,
            now: now,
          );
      expect(due(BankFrequency.every6h), isTrue);
      expect(due(BankFrequency.manual), isFalse);
      final fiveHours = now.subtract(const Duration(hours: 5));
      final sevenHours = now.subtract(const Duration(hours: 7));
      expect(due(BankFrequency.every6h, success: fiveHours), isFalse);
      expect(due(BankFrequency.every6h, success: sevenHours), isTrue);
      expect(due(BankFrequency.daily, success: sevenHours), isFalse);
      // A failure waits an hour before the next try.
      expect(
        due(
          BankFrequency.every6h,
          success: sevenHours,
          attempt: now.subtract(const Duration(minutes: 20)),
        ),
        isFalse,
      );
      expect(
        due(
          BankFrequency.every6h,
          success: sevenHours,
          attempt: now.subtract(const Duration(minutes: 61)),
        ),
        isTrue,
      );
    });

    test('an interval under an hour is not held back by the last success', () {
      final now = DateTime(2026, 12, 20, 12);
      bool due(Duration ago) => bankSyncDue(
        frequency: const BankFrequency.every(30, BankUnit.minutes),
        lastSuccess: now.subtract(ago),
        lastAttempt: now.subtract(ago),
        now: now,
      );
      expect(due(const Duration(minutes: 25)), isFalse);
      expect(due(const Duration(minutes: 29, seconds: 59)), isTrue);
    });

    test('a frequency is kept by name, and an unknown one is every 6 h', () {
      for (final (name, frequency) in const [
        ('manual', BankFrequency.manual),
        ('every6h', BankFrequency.every6h),
        ('daily', BankFrequency.daily),
        ('every30m', BankFrequency.every(30, BankUnit.minutes)),
        ('every2h', BankFrequency.every(2, BankUnit.hours)),
        ('every1w', BankFrequency.every(1, BankUnit.weeks)),
      ]) {
        expect(frequency.name, name);
        expect(frequencyOf(name), frequency);
      }
      for (final name in [
        null,
        '',
        'hourly',
        'every0h',
        'every5m',
        'every99w',
      ]) {
        expect(frequencyOf(name), BankFrequency.every6h);
      }
    });

    test('a sync asks again for the week before the last one', () {
      final last = (
        success: DateTime(2026, 12, 20),
        since: '2026-12-01',
        account: 'a',
      );
      String from(String since, {String into = 'a', LinkSync? last}) =>
          bankSyncFrom(since: since, accountId: into, last: last);
      expect(from('2026-12-01'), '2026-12-01');
      expect(from('2026-12-01', last: last), '2026-12-13');
      expect(from('2026-12-15', last: last), '2026-12-15');
      // A start moved earlier is read again from there.
      expect(from('2026-11-15', last: last), '2026-11-15');
      // So is an account the lines read before did not go to.
      expect(from('2026-12-01', into: 'b', last: last), '2026-12-01');
      // Earlier versions did not record the account.
      expect(
        from(
          '2026-12-01',
          into: 'b',
          last: (success: last.success, since: last.since, account: null),
        ),
        '2026-12-13',
      );
    });

    test('a link starts where the account stops, after its opening', () {
      TransactionRow on(String date, {String payee = '', bool gone = false}) =>
          TransactionRow(
            id: '$date$payee',
            accountId: 'a',
            date: date,
            payee: payee,
            memo: '',
            amount: 100,
            inflow: false,
            cleared: true,
            pending: false,
            bankLabel: '',
            deleted: gone,
            reconciled: false,
          );
      String start(List<TransactionRow> rows) =>
          linkStart('a', rows, DateTime(2026, 12, 20));
      expect(start(const []), '2026-12-01');
      expect(start([on('2026-12-18')]), '2026-12-01');
      expect(start([on('2026-10-04'), on('2026-09-01')]), '2026-10-04');
      expect(
        start([on('2026-10-04'), on('2026-11-02', gone: true)]),
        '2026-10-04',
      );
      expect(start([on('2027-01-04')]), '2026-12-01');
      expect(start([on('2026-12-10', payee: openingPayee)]), '2026-12-10');
      expect(
        start([on('2026-01-01', payee: openingPayee), on('2026-12-02')]),
        '2026-12-01',
      );
    });

    test('an account is recognised by its name, else by its balance', () {
      const among = [
        (id: 'a', name: 'Joint', balance: 1200),
        (id: 'b', name: 'Livret', balance: 500),
        (id: 'c', name: 'Vieux livret', balance: 500),
        (id: 'd', name: 'Vide', balance: 0),
      ];
      String? likely(String name, [int? balance]) =>
          likelyAccount(among, names: [name], balance: balance);
      expect(likely('livret ', 1200), 'b');
      expect(likely('M OU MME', 1200), 'a');
      expect(likely('M OU MME', 500), isNull);
      expect(likely('M OU MME', 0), isNull);
      expect(likely('M OU MME'), isNull);
    });

    test('an IBAN is kept masked', () {
      expect(maskIban('FR76 1234 5000 0198 7654 3214 417'), 'FR76 •••• 4417');
      expect(maskIban('short'), isNull);
      expect(maskIban(null), isNull);
    });

    test('a bank account becomes an account of the right kind', () {
      expect(accountTypeOfBank('CACC'), ('Compte courant', 'cash'));
      expect(accountTypeOfBank('SVGS'), ('Épargne', 'cash'));
      expect(accountTypeOfBank('CARD'), ('Carte de crédit', 'credit'));
      expect(accountTypeOfBank('LOAN'), ('Prêt', 'tracking'));
      expect(accountTypeOfBank('OTHR'), ('Compte courant', 'cash'));
    });

    test('a connection asks to be renewed two weeks before its end', () {
      BankConnectionRow until(String date) => BankConnectionRow(
        id: 'c',
        bank: 'B',
        validUntil: date,
        frequency: 'every6h',
        deleted: false,
      );
      final now = DateTime.utc(2026, 12, 20);
      expect(
        bankStatus(until('2027-03-12T00:00:00Z'), now: now),
        BankStatus.connected,
      );
      expect(consentDaysLeft(until('2027-03-12T00:00:00Z'), now), 82);
      expect(
        bankStatus(until('2027-01-02T00:00:00Z'), now: now),
        BankStatus.renewSoon,
      );
      expect(
        bankStatus(until('2026-12-19T00:00:00Z'), now: now),
        BankStatus.expired,
      );
      expect(
        bankStatus(
          until('2027-03-12T00:00:00Z'),
          now: now,
          last: BankLogEntry(
            at: now,
            bank: 'B',
            problem: BankProblem.unreachable,
          ),
        ),
        BankStatus.failing,
      );
    });
  });

  group('repository', () {
    late AppDatabase db;
    late BudgetRepository repo;
    late String courant;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase(NativeDatabase.memory());
      repo = BudgetRepository(db, await Journal.open(db));
      courant = await repo.createAccount('Compte courant', kind: 'cash');
    });
    tearDown(() => db.close());

    Future<String> connect({String? renew, List<BankLinkPlan>? plans}) =>
        repo.connectBank(
          bank: const BankInfo(name: 'Banque Populaire', country: 'FR'),
          session: BankSession(
            id: renew == null ? 's1' : 's2',
            validUntil: DateTime.utc(2027, 6, 18),
            accounts: testAccounts,
          ),
          plans:
              plans ??
              [
                BankLinkPlan(
                  account: testAccounts[0],
                  target: IntoAccount(courant),
                  since: '2026-12-01',
                ),
                BankLinkPlan(
                  account: testAccounts[1],
                  target: const NewAccount(),
                  since: '2026-12-01',
                ),
              ],
          today: DateTime(2026, 12, 20),
          connectionId: renew,
          openings: const {'hash-livret': 450000},
        );

    test('connecting links accounts and creates the new ones', () async {
      final id = await connect();
      final data = await repo.load();
      final connection = data.bankConnections.single;
      expect(connection.id, id);
      expect(
        (connection.bank, connection.country, connection.sessionId),
        ('Banque Populaire', 'FR', 's1'),
      );
      expect(connection.validUntil, '2027-06-18T00:00:00.000Z');
      expect(connection.consentDays, 180);
      expect(connection.frequency, 'every6h');

      final livret = data.accounts.singleWhere((a) => a.name == 'Livret Bleu');
      expect((livret.kind, livret.type), ('cash', 'Épargne'));
      final opening = data.transactions.singleWhere(
        (t) => t.accountId == livret.id,
      );
      expect(
        (opening.date, opening.amount, opening.payee, opening.inflow),
        ('2026-11-30', 450000, openingPayee, true),
      );

      final links = {for (final l in data.bankLinks) l.hash: l};
      expect(links['hash-courant']!.id, '$id|hash-courant');
      expect(links['hash-courant']!.accountId, courant);
      expect(links['hash-courant']!.iban, 'FR76 •••• 4417');
      expect(links['hash-courant']!.uid, 'uid-courant');
      expect(links['hash-livret']!.accountId, livret.id);
      expect(links.values.every((l) => l.enabled && !l.deleted), isTrue);

      expect(await repo.undoable(), 'Connexion de Banque Populaire');
      await repo.undo();
      final undone = await repo.load();
      expect(undone.bankConnections.single.deleted, isTrue);
      expect(undone.bankLinks.every((l) => l.deleted), isTrue);
      expect(undone.accounts.where((a) => !a.deleted).length, 1);
    });

    test('renewing keeps the links, with the new session', () async {
      final id = await connect();
      final livret = (await repo.load()).accounts.singleWhere(
        (a) => a.name == 'Livret Bleu',
      );
      await connect(
        renew: id,
        plans: [
          BankLinkPlan(
            account: testAccounts[0],
            target: IntoAccount(courant),
            since: '2026-12-01',
          ),
          BankLinkPlan(
            account: testAccounts[1],
            target: const SkipAccount(),
            since: '2026-12-01',
          ),
        ],
      );
      final data = await repo.load();
      expect(data.bankConnections.single.sessionId, 's2');
      expect(await repo.undoable(), 'Renouvellement de Banque Populaire');
      final links = {for (final l in data.bankLinks) l.hash: l};
      expect(links['hash-courant']!.deleted, isFalse);
      // Left out at the renewal: no longer synced, its account stays.
      expect(links['hash-livret']!.deleted, isTrue);
      expect(data.accounts.any((a) => a.id == livret.id && !a.deleted), isTrue);
    });

    test('frequency, links and the connection change one by one', () async {
      await connect();
      var data = await repo.load();
      final link = data.bankLinks.first;
      await repo.setBankFrequency(
        data.bankConnections.single,
        BankFrequency.daily,
      );
      await repo.setBankLinkEnabled(link, false);
      await repo.setBankLinkSince(link, '2026-11-15');
      data = await repo.load();
      expect(data.bankConnections.single.frequency, 'daily');
      final changed = data.bankLinks.singleWhere((l) => l.id == link.id);
      expect((changed.enabled, changed.since), (false, '2026-11-15'));
      expect(await repo.undoable(), 'Début de la synchro de ${link.name}');

      await repo.disconnectBank(data.bankConnections.single);
      data = await repo.load();
      expect(data.bankConnections.single.deleted, isTrue);
      expect(data.bankLinks.every((l) => l.deleted), isTrue);
      expect(data.accounts.where((a) => !a.deleted).length, 2);
      await repo.undo();
      expect((await repo.load()).bankConnections.single.deleted, isFalse);
    });

    test('the application and the log stay on this device', () async {
      expect((await repo.bankApp()).complete, isFalse);
      await repo.saveBankApp(testBankApp);
      expect((await repo.bankApp()).complete, isTrue);
      expect((await repo.bankApp()).keyName, 'pecule.pem');

      final id = await connect();
      for (var i = 0; i < BudgetRepository.bankLogLength + 5; i++) {
        await repo.recordBankSync(
          id,
          BankLogEntry(
            at: DateTime(2026, 12, 20, 0, i),
            bank: 'Banque Populaire',
            added: i,
          ),
          succeeded: true,
        );
      }
      await repo.recordBankSync(
        id,
        BankLogEntry(
          at: DateTime(2026, 12, 20, 2),
          bank: 'Banque Populaire',
          problem: BankProblem.unreachable,
        ),
        succeeded: false,
      );
      final device = await repo.watchBankDevice().first;
      expect(device.log.length, BudgetRepository.bankLogLength);
      expect(device.log.first.problem, BankProblem.unreachable);
      expect(device.log[1].added, BudgetRepository.bankLogLength + 4);
      expect(device.times[id]!.success, DateTime(2026, 12, 20, 0, 34));
      expect(device.times[id]!.attempt, DateTime(2026, 12, 20, 2));
      expect(device.app.id, testBankApp.id);

      // Neither the backup nor the journal hold the key.
      final snapshot = '${await repo.snapshot()}';
      expect(snapshot, contains('Banque Populaire'));
      expect(snapshot, isNot(contains('PRIVATE KEY')));
      final ops = await db.select(db.ops).get();
      expect(ops.any((o) => o.value.contains('PRIVATE KEY')), isFalse);

      await repo.eraseBudget();
      expect((await repo.bankApp()).complete, isFalse);
      expect((await repo.watchBankDevice().first).log, isEmpty);
    });
  });

  group('sync', () {
    late AppDatabase db;
    late ProviderContainer container;
    late BudgetRepository repo;
    late FakeBankApi api;
    late String courant;
    var now = DateTime(2026, 12, 20, 12);

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = AppDatabase(NativeDatabase.memory());
      api = FakeBankApi();
      now = DateTime(2026, 12, 20, 12);
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
          bankApiProvider.overrideWithValue((_) => api),
        ],
      );
      repo = await container.read(repositoryProvider.future);
      courant = await repo.createAccount('Compte courant', kind: 'cash');
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    BankSync sync() => container.read(bankSyncProvider);

    Future<BankConnectionRow> connect() async {
      await sync().connect(
        bank: api.bankList.first,
        session: await api.openSession('code-ok'),
        plans: [
          BankLinkPlan(
            account: testAccounts[0],
            target: IntoAccount(courant),
            since: '2026-12-01',
          ),
          BankLinkPlan(
            account: testAccounts[1],
            target: const NewAccount(),
            since: '2026-12-01',
            balance: 450000,
          ),
        ],
      );
      return (await repo.load()).bankConnections.single;
    }

    test('nothing is asked before the application is set', () async {
      expect(await sync().api(), isNull);
      expect(await sync().ifDue(), 0);
      await repo.saveBankApp(testBankApp.copyWith(pem: 'not a key'));
      expect(await sync().api(), isNull);
      await repo.saveBankApp(testBankApp);
      expect(await sync().api(), same(api));
    });

    test('connecting brings the lines in, waiting for a review', () async {
      await repo.saveBankApp(testBankApp);
      api.lines = {
        'uid-courant': [
          _line('2026-12-14', -2360, 'CB CARREFOUR CITY 14/12'),
          _line('2026-11-20', -999, 'TOO OLD'),
        ],
        'uid-livret': [_line('2026-12-06', 20000, 'VIR DEPUIS COURANT')],
      };
      final connection = await connect();
      final data = await repo.load();
      final pending = data.transactions.where((t) => t.pending).toList();
      pending.sort((a, b) => a.date!.compareTo(b.date!));
      expect(
        [for (final t in pending) (t.date, t.amount, t.bankLabel)],
        [
          ('2026-12-06', 20000, 'VIR DEPUIS COURANT'),
          ('2026-12-14', -2360, 'CB CARREFOUR CITY 14/12'),
        ],
      );
      // The new account holds what the bank says, with the lines brought in.
      final livret = data.accounts.singleWhere((a) => a.name == 'Livret Bleu');
      expect(accountBalances(data)[livret.id], 450000);

      final device = await repo.watchBankDevice().first;
      expect(device.log.single.added, 2);
      expect(device.times[connection.id]!.success, now);
    });

    test('a sync adds only what is new, and asks from a week back', () async {
      await repo.saveBankApp(testBankApp);
      api.lines = {
        'uid-courant': [_line('2026-12-14', -2360, 'CB CARREFOUR 14/12')],
      };
      final connection = await connect();
      now = DateTime(2026, 12, 21, 12);
      api.lines['uid-courant']!.add(_line('2026-12-21', -480, 'BOULANGERIE'));
      final entry = await sync().sync(connection);
      expect(entry!.added, 1);
      expect(api.transactionsFrom['uid-courant'], '2026-12-13');
      final pending = (await repo.load()).transactions.where((t) => t.pending);
      expect(pending.length, 2);

      // A link turned off is not asked for.
      final link = (await repo.load()).bankLinks.firstWhere(
        (l) => l.hash == 'hash-livret',
      );
      await repo.setBankLinkEnabled(link, false);
      api.calls.clear();
      await sync().sync(connection);
      expect(api.calls, ['transactions uid-courant']);
    });

    test('a hand-entered transaction is confirmed, not repeated', () async {
      await repo.saveBankApp(testBankApp);
      await repo.saveTransaction(
        const TransactionInput(
          accountId: '',
          date: '2026-12-13',
          amount: -480,
          payee: 'Boulangerie',
        ).copyWithAccount(courant),
      );
      api.lines = {
        'uid-courant': [_line('2026-12-14', -480, 'CB BOULANGERIE 13/12')],
      };
      await connect();
      final data = await repo.load();
      final mine = data.transactions.singleWhere(
        (t) => t.accountId == courant && t.amount == -480,
      );
      expect((mine.cleared, mine.bankLabel), (true, 'CB BOULANGERIE 13/12'));
      expect((await repo.watchBankDevice().first).log.single.added, 0);

      // The next sync reads the line again, and still knows it.
      now = DateTime(2026, 12, 21, 12);
      final connection = (await repo.load()).bankConnections.single;
      expect((await sync().sync(connection))!.added, 0);
      expect(
        (await repo.load()).transactions.where((t) => t.amount == -480).length,
        1,
      );
    });

    test('a line rejected from the review does not come back', () async {
      await repo.saveBankApp(testBankApp);
      api.lines = {
        'uid-courant': [_line('2026-12-19', -2360, 'CB CARREFOUR 19/12')],
      };
      final connection = await connect();
      final line = (await repo.load()).transactions.singleWhere(
        (t) => t.pending,
      );
      await repo.reject([line]);
      now = DateTime(2026, 12, 21, 12);
      expect((await sync().sync(connection))!.added, 0);
      expect(
        (await repo.load()).transactions.where((t) => t.pending && !t.deleted),
        isEmpty,
      );
    });

    test('a link reads again what its new start or a pause left out', () async {
      await repo.saveBankApp(testBankApp);
      final connection = await connect();
      now = DateTime(2026, 12, 21, 12);
      await sync().sync(connection);
      expect(api.transactionsFrom['uid-courant'], '2026-12-13');

      var links = (await repo.load()).bankLinks;
      final courantLink = links.firstWhere((l) => l.hash == 'hash-courant');
      final livretLink = links.firstWhere((l) => l.hash == 'hash-livret');
      await repo.setBankLinkSince(courantLink, '2026-11-01');
      await repo.setBankLinkEnabled(livretLink, false);
      now = DateTime(2027, 1, 10, 12);
      await sync().sync(connection);
      expect(api.transactionsFrom['uid-courant'], '2026-11-01');

      links = (await repo.load()).bankLinks;
      await repo.setBankLinkEnabled(
        links.firstWhere((l) => l.hash == 'hash-livret'),
        true,
      );
      now = DateTime(2027, 1, 11, 12);
      await sync().sync(connection);
      // Read last on 21 December: from a week before that.
      expect(api.transactionsFrom['uid-livret'], '2026-12-14');
      expect(api.transactionsFrom['uid-courant'], '2027-01-03');
    });

    test('an account linked elsewhere is read again in full', () async {
      await repo.saveBankApp(testBankApp);
      api.lines = {
        'uid-courant': [
          _line('2026-12-02', -4210, 'PRLV EDF'),
          _line('2026-12-14', -2360, 'CB CARREFOUR 14/12'),
        ],
      };
      final connection = await connect();
      final imported = await repo.createAccount('Joint', kind: 'cash');
      await repo.saveTransaction(
        const TransactionInput(
          accountId: '',
          date: '2026-12-03',
          amount: -4210,
          payee: 'EDF',
        ).copyWithAccount(imported),
      );
      // As a version that did not record the account left it.
      final times = await (db.select(
        db.meta,
      )..where((m) => m.key.like('bank.times|%'))).getSingle();
      await db
          .update(db.meta)
          .replace(
            MetaData(
              key: times.key,
              value: times.value.replaceAll(RegExp(',"account":"[^"]*"'), ''),
            ),
          );
      expect(
        (await repo.bankTimes(connection.id)).links.values.first.account,
        isNull,
      );

      var data = await repo.load();
      final link = data.bankLinks.firstWhere((l) => l.hash == 'hash-courant');
      await repo.linkBankAccount(
        link,
        imported,
        since: linkStart(imported, data.transactions, now),
        replaced: data.accounts.firstWhere((a) => a.id == courant),
      );
      now = DateTime(2026, 12, 21, 12);
      expect((await sync().sync(connection))!.added, 1);
      expect(api.transactionsFrom['uid-courant'], '2026-12-01');
      data = await repo.load();
      expect(
        [
          for (final t in data.transactions)
            if (t.accountId == imported) (t.amount, t.payee, t.pending),
        ],
        unorderedEquals([
          (-4210, 'EDF', false),
          (-2360, 'CB CARREFOUR 14/12', true),
        ]),
      );
      expect(data.accounts.firstWhere((a) => a.id == courant).deleted, isTrue);

      // The import, then the link along with the account it replaced.
      await repo.undo();
      expect(await repo.undoable(), 'Liaison de Compte courant');
      await repo.undo();
      data = await repo.load();
      expect(
        data.bankLinks.firstWhere((l) => l.id == link.id).accountId,
        courant,
      );
      expect(data.accounts.firstWhere((a) => a.id == courant).deleted, isFalse);
      expect(data.transactions.where((t) => t.accountId == courant).length, 2);
    });

    test('a bank account feeds one account, or none until linked', () async {
      await repo.saveBankApp(testBankApp);
      final connection = await connect();
      BankLinkRow of(BudgetData data, String hash) =>
          data.bankLinks.firstWhere((l) => l.hash == hash);
      var data = await repo.load();
      await repo.linkBankAccount(of(data, 'hash-livret'), courant);
      data = await repo.load();
      expect(of(data, 'hash-livret').accountId, courant);
      expect(of(data, 'hash-courant').accountId, isNull);

      api.calls.clear();
      await sync().sync(connection);
      expect(api.calls, ['transactions uid-livret']);

      // A renewal leaves it aside, and it can still be linked after.
      final target = proposedTarget(
        testAccounts[0],
        accounts: [
          for (final a in data.accounts)
            if (a.id != courant) a,
        ],
        links: data.bankLinks,
        connectionId: connection.id,
      );
      expect(target, const SkipAccount());
      await sync().connect(
        bank: api.bankList.first,
        session: await api.openSession('code-ok'),
        plans: [
          BankLinkPlan(
            account: testAccounts[0],
            target: const SkipAccount(),
            since: '2026-12-01',
          ),
        ],
        connectionId: connection.id,
      );
      data = await repo.load();
      expect(of(data, 'hash-courant').deleted, isFalse);
      expect(of(data, 'hash-livret').deleted, isTrue);
    });

    test('a new account asks for its balance when the plan has none', () async {
      await repo.saveBankApp(testBankApp);
      api.balances = {'uid-livret': 300000};
      api.lines = {
        'uid-livret': [_line('2026-12-06', 20000, 'VIR DEPUIS COURANT')],
      };
      await sync().connect(
        bank: api.bankList.first,
        session: await api.openSession('code-ok'),
        plans: [
          BankLinkPlan(
            account: testAccounts[1],
            target: const NewAccount(),
            since: '2026-12-01',
          ),
        ],
      );
      final data = await repo.load();
      final livret = data.accounts.singleWhere((a) => a.name == 'Livret Bleu');
      expect(accountBalances(data)[livret.id], 300000);
    });

    test('an expired consent is logged once, not at every try', () async {
      await repo.saveBankApp(testBankApp);
      await connect();
      now = DateTime(2027, 7, 1);
      expect(await sync().ifDue(), 1);
      now = now.add(const Duration(hours: 2));
      expect(await sync().ifDue(), 1);
      final log = (await repo.watchBankDevice().first).log;
      expect(log.where((e) => e.expired).length, 1);
    });

    test('two connections to one bank keep their own status', () async {
      await repo.saveBankApp(testBankApp);
      final first = await connect();
      final second = await repo.connectBank(
        bank: api.bankList.first,
        session: await api.openSession('code-ok'),
        plans: const [],
        today: now,
      );
      now = now.add(const Duration(hours: 7));
      api.fail = BankProblem.unreachable;
      await sync().sync(first);
      final device = await repo.watchBankDevice().first;
      final rows = {
        for (final b in (await repo.load()).bankConnections) b.id: b,
      };
      expect(
        bankStatus(first, now: now, last: device.lastOf(first.id)),
        BankStatus.failing,
      );
      expect(
        bankStatus(rows[second]!, now: now, last: device.lastOf(second)),
        BankStatus.connected,
      );
    });

    test('a failure is logged, and the next try waits', () async {
      await repo.saveBankApp(testBankApp);
      final connection = await connect();
      now = now.add(const Duration(hours: 7));
      api.fail = BankProblem.unreachable;
      expect(await sync().ifDue(), 1);
      var device = await repo.watchBankDevice().first;
      expect(device.log.first.problem, BankProblem.unreachable);
      expect(
        bankStatus(connection, now: now, last: device.lastOf(connection.id)),
        BankStatus.failing,
      );
      now = now.add(const Duration(minutes: 30));
      expect(await sync().ifDue(), 0);
      now = now.add(const Duration(minutes: 31));
      api.fail = null;
      expect(await sync().ifDue(), 1);
      device = await repo.watchBankDevice().first;
      expect(device.log.first.failed, isFalse);
      await repo.setBankFrequency(connection, BankFrequency.manual);
      now = now.add(const Duration(days: 3));
      expect(await sync().ifDue(), 0);
    });

    test('an expired consent pauses the sync', () async {
      await repo.saveBankApp(testBankApp);
      final connection = await connect();
      now = DateTime(2027, 7, 1);
      api.calls.clear();
      final entry = await sync().sync(connection);
      expect(entry!.expired, isTrue);
      expect(api.calls, isEmpty);
    });

    test('disconnecting ends the consent at the bank', () async {
      await repo.saveBankApp(testBankApp);
      final connection = await connect();
      expect(await sync().disconnect(connection), isTrue);
      expect(api.calls.last, 'close session-1');
      expect((await repo.load()).bankConnections.single.deleted, isTrue);

      // Brought back by an undo, it waits for a renewal: the bank closed it.
      await repo.undo();
      final back = (await repo.load()).bankConnections.single;
      final device = await repo.watchBankDevice().first;
      expect(device.log.first.closed, isTrue);
      expect(
        bankStatus(back, now: now, last: device.lastOf(back.id)),
        BankStatus.expired,
      );
      api.calls.clear();
      await sync().sync(back);
      expect(api.calls, isEmpty);

      api.fail = BankProblem.unreachable;
      expect(await sync().disconnect(back), isFalse);
      expect((await repo.load()).bankConnections.single.deleted, isTrue);
    });

    test('a test of the application keeps its environment', () async {
      await repo.saveBankApp(testBankApp);
      final application = await sync().check();
      expect(application.environment, BankEnvironment.sandbox);
      final saved = await repo.bankApp();
      expect(saved.environment, BankEnvironment.sandbox);
      expect(saved.checkedAt, now);
    });
  });
}

extension on TransactionInput {
  TransactionInput copyWithAccount(String accountId) => TransactionInput(
    accountId: accountId,
    date: date,
    amount: amount,
    payee: payee,
  );
}
