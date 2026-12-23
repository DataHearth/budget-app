import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/account_types.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/payees.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/budget/split.dart';
import 'package:pecule/core/month.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/budget_sync_store.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/device_database.dart';
import 'package:pecule/data/hlc.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/rules.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/l10n/app_localizations_en.dart';
import 'package:pecule/l10n/app_localizations_fr.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/sync/sync_store.dart';

class _Device {
  _Device(
    this.name,
    this.db,
    this.preferences,
    this.journal,
    this.repo,
    this.store,
  );

  final String name;
  final AppDatabase db;
  final DeviceDatabase preferences;
  final Journal journal;
  final BudgetRepository repo;
  final BudgetSyncStore store;

  Future<List<Op>> ops() => db.select(db.ops).get();

  Future<TransactionRow> transaction(String id) =>
      (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  Future<List<TransactionRow>> live() =>
      (db.select(db.transactions)..where((t) => t.deleted.equals(false))).get();

  Future<AccountRow> account() => db.select(db.accounts).getSingle();

  /// Every synced table, whatever the order its rows came in.
  Future<Object?> tables() async => {
    for (final MapEntry(:key, :value)
        in ((await repo.snapshot())['tables']! as Map).entries)
      key: {for (final row in value as List) (row as Map)['id']: row},
  };
}

/// The wall clock of every device, a millisecond later at each look.
var _now = 0;

Future<_Device> _device(String name, {AppDatabase? on}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = on ?? AppDatabase(NativeDatabase.memory());
  if (on == null) addTearDown(db.close);
  final preferences = DeviceDatabase(NativeDatabase.memory());
  addTearDown(preferences.close);
  final journal = await Journal.open(db, now: () => ++_now);
  final repo = BudgetRepository(db, journal);
  return _Device(
    name,
    db,
    preferences,
    journal,
    repo,
    BudgetSyncStore(
      db,
      journal,
      repo,
      preferences,
      budget: 'pecule',
      name: name,
      kind: DeviceKind.phone,
    ),
  );
}

/// Sends [to] what it lacks of [from], as an exchange does. Stops after
/// [chunks] of them when given: the transfer was interrupted.
Future<void> _send(
  _Device from,
  _Device to, {
  int limit = 1000,
  int? chunks,
}) async {
  var known = await to.store.vector();
  for (var i = 0; ; i++) {
    if (i == chunks) return;
    final ops = await from.store.opsAfter(known, limit: limit);
    if (ops.isEmpty) break;
    await to.store.merge(ops);
    known = {...known, for (final op in ops) Hlc.parse(op.id).node: op.id};
  }
  await to.store.afterMerge();
}

Future<void> _exchange(_Device a, _Device b) async {
  await _send(a, b);
  await _send(b, a);
}

Future<void> _expectSame(List<_Device> devices) async {
  final expected = await devices.first.tables();
  final vector = await devices.first.store.vector();
  for (final d in devices.skip(1)) {
    expect(await d.tables(), expected, reason: d.name);
    expect(await d.store.vector(), vector, reason: d.name);
  }
}

Future<TransactionRow> _spend(
  _Device d, {
  int amount = -1000,
  String payee = 'Marché',
}) async {
  final id = await d.repo.saveTransaction(
    TransactionInput(
      accountId: (await d.account()).id,
      date: '2026-12-10',
      amount: amount,
      payee: payee,
    ),
  );
  return d.transaction(id);
}

Future<void> _import(
  _Device d,
  List<StatementLine> lines, {
  bool rejectedStay = false,
}) async {
  final account = await d.account();
  await d.repo.importStatement(
    account,
    classifyLines(
      lines,
      account.id,
      await d.db.select(d.db.transactions).get(),
      rejectedStay: rejectedStay,
    ),
    pending: true,
  );
}

StatementLine _line(String label, {int amount = -500, String? reference}) =>
    StatementLine(
      date: '2026-12-14',
      amount: amount,
      label: label,
      reference: reference,
    );

PairedDevice _paired(String id, {int key = 1, DateTime? lastSync}) =>
    PairedDevice(
      info: DeviceInfo(id: id, name: 'Tablette', kind: DeviceKind.tablet),
      key: List.filled(32, key),
      addresses: const ['192.168.1.20:47800'],
      lastSync: lastSync,
      known: const {'n': '0000000003e8-0000-n'},
    );

void main() {
  late _Device a;
  late _Device b;

  setUp(() async {
    _now = DateTime(2026, 12, 20).millisecondsSinceEpoch;
    a = await _device('a');
    b = await _device('b');
  });

  /// One account on both devices, which are up to date.
  Future<void> shareAccount() async {
    await a.repo.createAccount('Courant', kind: 'cash');
    await _exchange(a, b);
  }

  group('journal', () {
    test('sends what the other lacks, in order and in pages', () async {
      await shareAccount();
      expect(await a.store.countAfter(await b.store.vector()), 0);
      await _spend(a);
      await _spend(b);
      final before = await b.store.vector();
      final missing = await a.store.countAfter(before);
      expect(missing, greaterThan(5));
      // One action of the user, whatever it takes in operations.
      expect(await a.store.changesAfter(before), 1);
      expect(await b.store.changesAfter(before), 0);

      final all = await a.store.opsAfter(before, limit: 1000);
      expect(all, hasLength(missing));
      expect(all.map((o) => o.id), [...all.map((o) => o.id)]..sort());
      expect(all.map((o) => o.prev).nonNulls, isEmpty);
      expect(
        (await a.store.opsAfter(before, limit: 3)).map((o) => o.id),
        all.take(3).map((o) => o.id),
      );
      expect(await a.store.countAfter(const {}), (await a.ops()).length);
      // A device that knows more than this one lacks nothing.
      expect(await b.store.countAfter(await b.store.vector()), 0);
    });

    test('a merge is applied whole or not at all', () async {
      await shareAccount();
      await _spend(a);
      final ops = await a.store.opsAfter(await b.store.vector(), limit: 99);
      final held = await b.ops();
      for (final broken in [
        ops.last.copyWith(entity: 'nowhere'),
        ops.last.copyWith(field: 'nope'),
        ops.last.copyWith(id: 'nonsense'),
        ops.last.copyWith(field: 'amount', value: '"beaucoup"'),
        ops.last.copyWith(value: '{"a":1}'),
      ]) {
        await expectLater(
          b.store.merge([...ops.take(ops.length - 1), broken]),
          throwsA(anything),
        );
        expect(await b.ops(), held);
        expect(await b.live(), isEmpty);
      }
      await b.store.merge(ops);
      expect(await b.live(), hasLength(1));
    });

    test('a merge that brings something is announced once', () async {
      await shareAccount();
      await _spend(a);
      final ops = await a.store.opsAfter(await b.store.vector(), limit: 99);
      final counts = <int>[];
      final listening = b.db
          .select(b.db.transactions)
          .watch()
          .listen((rows) => counts.add(rows.length));
      await pumpEventQueue();
      await b.journal.merge(ops);
      await pumpEventQueue();
      await b.journal.merge(ops);
      await pumpEventQueue();
      expect(counts, [0, 1]);
      await listening.cancel();
    });

    test('rows appear in the order they were created', () async {
      for (var i = 0; i < 5; i++) {
        await a.repo.createAccount('Compte $i', kind: 'cash');
      }
      await _exchange(a, b);
      expect((await b.db.select(b.db.accounts).get()).map((r) => r.name), [
        for (var i = 0; i < 5; i++) 'Compte $i',
      ]);
    });

    test('two journals on one database never write out of order', () async {
      final other = await _device('a again', on: a.db);
      await a.repo.createAccount('Courant', kind: 'cash');
      await _exchange(a, b);
      _now -= 60000;
      await other.repo.createGroup('Quotidien', position: 0);
      await a.repo.createGroup('Loisirs', position: 1);
      await _exchange(a, b);
      await _expectSame([a, b]);
    });
  });

  group('erasing the budget', () {
    test('gives a new identity, to a journal already open too', () async {
      await shareAccount();
      final other = await _device('a again', on: a.db);
      final old = await a.journal.node();
      await a.store.saveDevice(_paired('x'));
      await a.preferences.setPreference('device_name', 'Mon téléphone');

      await a.repo.eraseBudget();
      final node = await a.journal.node();
      expect(node, isNot(old));
      expect(await a.store.devices(), isEmpty);
      expect((await a.store.self()).id, node);
      expect((await a.store.self()).name, 'Mon téléphone');

      await a.repo.createGroup('Quotidien', position: 0);
      await other.repo.createGroup('Loisirs', position: 1);
      expect({for (final o in await a.ops()) Hlc.parse(o.id).node}, {node});
    });

    test('refuses the rest of an exchange under way', () async {
      await shareAccount();
      await _spend(b);
      final ops = await b.store.opsAfter(await a.store.vector(), limit: 99);
      await a.store.merge(ops.take(3).toList());
      await a.repo.eraseBudget();
      await expectLater(a.store.merge(ops.skip(3).toList()), throwsStateError);
      expect(await a.store.isEmpty(), isTrue);
    });
  });

  group('paired devices', () {
    test('are kept, changed and forgotten, and announced', () async {
      final seen = <String>[];
      final listening = a.store.watchDevices().listen(
        (all) => seen.add([for (final d in all) d.info.name].join()),
      );
      await pumpEventQueue();
      final at = DateTime(2026, 12, 20, 14, 32);
      await a.store.saveDevice(_paired('x'));
      await a.store.saveDevice(
        _paired('x').copyWith(lastSync: at, addresses: const ['10.0.0.2:1']),
      );
      final held = (await a.store.devices()).single;
      expect((held.info.id, held.info.kind), ('x', DeviceKind.tablet));
      expect(held.key, List.filled(32, 1));
      expect(held.lastSync, at);
      expect(held.addresses, ['10.0.0.2:1']);
      expect(held.known, _paired('x').known);
      await pumpEventQueue();

      await a.store.removeDevice('x');
      await pumpEventQueue();
      expect(await a.store.devices(), isEmpty);
      expect(seen.first, isEmpty);
      expect(seen, contains('Tablette'));
      expect(seen.last, isEmpty);
      await listening.cancel();
    });

    test('an exchange ending late does not bring one back', () async {
      await a.store.saveDevice(_paired('x'));
      final late = (await a.store.devices()).single;
      await a.store.removeDevice('x');
      await a.store.saveDevice(late);
      expect(await a.store.devices(), isEmpty);

      await a.store.saveDevice(_paired('x', key: 2));
      await a.store.saveDevice(late);
      expect((await a.store.devices()).single.key.first, 2);

      await a.repo.eraseBudget();
      await a.store.saveDevice(_paired('x', key: 2));
      expect(await a.store.devices(), isEmpty);
    });

    test('a device is what its user named it, once they did', () async {
      final self = await a.store.self();
      expect((self.name, self.kind), ('a', DeviceKind.phone));
      await a.preferences.setPreference('device_name', '  ');
      expect((await a.store.self()).name, 'a');
      await a.preferences.setPreference('device_name', 'Salon');
      expect((await a.store.self()).name, 'Salon');
    });
  });

  test('merged in any order, whole or twice, the journal gives the same '
      'budget', () async {
    final random = Random(7);
    await shareAccount();
    final c = await _device('c');
    await _exchange(a, c);
    for (final d in [a, b, c, a, b]) {
      final t = await _spend(d, amount: -random.nextInt(9000) - 1);
      await d.repo.deleteTransaction(t);
      await d.repo.undo();
      await _send(a, d, limit: 5, chunks: 1);
    }
    await _exchange(a, b);
    await _exchange(a, c);
    final ops = await a.ops();
    for (var i = 0; i < 5; i++) {
      final fresh = await _device('fresh $i');
      final shuffled = [...ops, ...ops.take(20)]..shuffle(random);
      while (shuffled.isNotEmpty) {
        final n = min(shuffled.length, 1 + random.nextInt(25));
        await fresh.journal.merge(shuffled.sublist(0, n));
        shuffled.removeRange(0, n);
      }
      expect(await fresh.tables(), await a.tables());
    }
  });

  for (final seed in [1, 2, 3, 4]) {
    test(
      'three devices end up alike, transfers cut short (seed $seed)',
      () async {
        final random = Random(seed);
        final c = await _device('c');
        final devices = [a, b, c];
        _Device any() => devices[random.nextInt(3)];
        const month = Month(2026, 12);
        final today = DateTime(2026, 12, 20);

        await a.repo.createAccount('Courant', kind: 'cash', balance: 100000);
        final group = await a.repo.createGroup('Quotidien', position: 0);
        await a.repo.createCategory('Courses', groupId: group, position: 0);
        await _send(a, b, limit: 4, chunks: 2);
        await _send(b, c, limit: 3, chunks: 1);
        await _exchange(a, b);
        await _exchange(b, c);
        final account = (await a.account()).id;

        Future<void> act(_Device d) async {
          final data = await d.repo.load();
          final live = data.transactions.where((t) => !t.deleted).toList();
          final categories = data.categories.where((c) => !c.deleted).toList();
          final one = live.isEmpty ? null : live[random.nextInt(live.length)];
          final category = categories.isEmpty
              ? null
              : categories[random.nextInt(categories.length)];
          switch (random.nextInt(12)) {
            case 0 || 1:
              await d.repo.saveTransaction(
                TransactionInput(
                  accountId: account,
                  date: '2026-12-${10 + random.nextInt(9)}',
                  amount: -random.nextInt(5000),
                  payee: 'P${random.nextInt(3)}',
                  categoryId: category?.id,
                ),
              );
            case 2 when one != null:
              await d.repo.deleteTransaction(one);
            case 3 when one != null:
              await d.repo.categorize(one, category: category);
            case 4 when category != null:
              await d.repo.assign(category, month, random.nextInt(9000));
            case 5:
              await _import(d, [
                for (var i = 0; i < 3; i++)
                  _line('CB ${random.nextInt(4)}', reference: 'R'),
              ]);
            case 6:
              await d.repo.saveScheduled(
                TransactionInput(
                  accountId: account,
                  date: '2026-12-${10 + random.nextInt(20)}',
                  amount: -700,
                  payee: 'Loyer',
                ),
                every: Repeat.week,
                today: today,
              );
            case 7:
              await d.repo.enterDue(
                DateTime(2026, 12, 20 + random.nextInt(20)),
              );
            case 8 || 9:
              await d.repo.undo();
            case 10:
              await d.repo.setPayeeCategory(
                payeeList(data)
                        .where((p) => p.name == 'P${random.nextInt(3)}')
                        .firstOrNull ??
                    const PayeeEntry('P0'),
                category?.id,
              );
            case 11 when category != null:
              await d.repo.setGoal(category, kind: 'monthly', amount: 5000);
          }
        }

        for (var i = 0; i < 120; i++) {
          if (random.nextInt(4) > 0) {
            await act(any());
            continue;
          }
          final from = any();
          final to = any();
          if (from == to) continue;
          await _send(
            from,
            to,
            limit: 1 + random.nextInt(9),
            chunks: random.nextBool() ? random.nextInt(4) : null,
          );
        }
        await _exchange(a, b);
        await _exchange(b, c);
        await _exchange(a, c);
        await _exchange(a, b);
        await _expectSame(devices);

        // The projection is what the journal says: the latest of each field,
        // what a row started with coming before any change.
        String rank(Op o) => '${o.batch.startsWith('initial:') ? 0 : 1}${o.id}';
        final ops = await a.ops()
          ..sort((x, y) => rank(x).compareTo(rank(y)));
        final latest = {
          for (final o in ops) (o.entity, o.row, o.field): jsonDecode(o.value),
        };
        final tables = await a.tables() as Map;
        for (final MapEntry(key: (entity, row, field), :value)
            in latest.entries) {
          expect(((tables[entity] as Map)[row] as Map)[field], value);
        }
      },
    );
  }

  group('undo after a merge', () {
    late TransactionRow spent;

    setUp(() async {
      await shareAccount();
      spent = await _spend(a);
      await _exchange(a, b);
    });

    Future<void> change(_Device d, int amount) async {
      await d.repo.saveTransaction(
        TransactionInput(
          accountId: spent.accountId!,
          date: spent.date!,
          amount: amount,
          payee: spent.payee,
        ),
        existing: await d.transaction(spent.id),
      );
    }

    test('only offers this device\'s own actions', () async {
      expect(await b.repo.undoable(), isNull);
      expect(await b.repo.undo(), isFalse);
      expect(await a.repo.undoable(), 'Opération Marché');
      await b.repo.setFlag([await b.transaction(spent.id)], 'red');
      await _exchange(a, b);

      expect(await a.repo.undo(), isTrue);
      await _exchange(a, b);
      final row = await b.transaction(spent.id);
      expect((row.deleted, row.flag), (true, 'red'));
      await _expectSame([a, b]);
    });

    test('keeps what another device wrote since', () async {
      await change(a, -2000);
      await _exchange(a, b);
      await change(b, -3000);
      await _exchange(a, b);
      expect(await a.repo.undo(), isTrue);
      expect((await a.transaction(spent.id)).amount, -3000);
      // The action counts as undone all the same: the one before is next.
      expect(await a.repo.undoable(), 'Opération Marché');
    });

    test(
      'keeps what another device had written before, unknown then',
      () async {
        await change(b, -3000);
        await change(a, -2000);
        await _exchange(a, b);
        expect((await b.transaction(spent.id)).amount, -2000);
        await a.repo.undo();
        expect((await a.transaction(spent.id)).amount, -3000);
      },
    );

    test('takes back what both devices did alike', () async {
      await change(a, -2000);
      await change(b, -2000);
      await _exchange(a, b);
      await a.repo.undo();
      expect((await a.transaction(spent.id)).amount, -1000);
    });

    test('goes back through several actions', () async {
      await change(a, -2000);
      await change(a, -3000);
      await _spend(b);
      await _exchange(a, b);
      await a.repo.undo();
      expect((await a.transaction(spent.id)).amount, -2000);
      await a.repo.undo();
      expect((await a.transaction(spent.id)).amount, -1000);
    });
  });

  group('done on two devices before they sync', () {
    setUp(shareAccount);

    test('a bank line is brought in once', () async {
      final lines = [
        _line('CB CAFE', reference: 'R1'),
        // Twice the same payment, which the bank numbers alike.
        _line('CB BUS', reference: '0'),
        _line('CB BUS', reference: '0'),
        _line('CB SANS REFERENCE'),
      ];
      await _import(a, lines);
      await _import(b, lines);
      await _exchange(a, b);
      expect(await a.live(), hasLength(4));
      await _expectSame([a, b]);

      await _import(a, lines);
      expect(await a.live(), hasLength(4));
    });

    test('different lines the bank gives one reference both stay', () async {
      await _import(a, [_line('CB CAFE', reference: '0')]);
      await _import(b, [
        _line('CB BUS', reference: '0'),
        _line('CB CAFE', reference: '0', amount: -900),
      ]);
      await _exchange(a, b);
      expect(await a.live(), hasLength(3));
    });

    test('a line brought in again after being deleted starts over', () async {
      final group = await a.repo.createGroup('Quotidien', position: 0);
      final food = await a.repo.createCategory(
        'Courses',
        groupId: group,
        position: 0,
      );
      final line = _line('CB CAFE', reference: 'R1');
      await _import(a, [line]);
      final first = (await a.live()).single;
      await a.repo.categorize(
        first,
        category: (await a.db.select(a.db.categories).get()).singleWhere(
          (c) => c.id == food,
        ),
      );
      await a.repo.setFlag([first], 'red');
      await a.repo.approve([first]);
      await a.repo.deleteTransaction(first);
      await _exchange(a, b);
      // The bank sync leaves a rejected line out; a file brings it back.
      await _import(a, [line], rejectedStay: true);
      expect(await a.live(), isEmpty);

      await _import(a, [line]);
      await _import(b, [line]);
      final again = (await a.live()).single;
      expect(again, first);
      await _exchange(a, b);
      expect(await b.live(), [first]);

      await a.repo.undo();
      expect(await a.live(), isEmpty);
    });

    test('a line whose transaction was changed keeps its place', () async {
      await _import(a, [_line('CB CAFE', reference: 'R1')]);
      final first = (await a.live()).single;
      await a.repo.saveTransaction(
        TransactionInput(
          accountId: first.accountId!,
          date: first.date!,
          amount: -777,
          payee: 'Café',
        ),
        existing: first,
      );
      await _import(a, [_line('CB CAFE', reference: 'R1')]);
      expect((await a.live()).map((t) => t.amount), [-777, -500]);
    });

    test('a payee and its rule are made once', () async {
      const payee = PayeeEntry('Lidl');
      const draft = (
        kind: RuleKind.contains,
        pattern: 'LIDL',
        accountId: null,
        amountMin: null,
        amountMax: null,
      );
      for (final d in [a, b]) {
        await d.repo.savePayeeRule(payee, draft);
      }
      await _exchange(a, b);
      final data = await a.repo.load();
      expect(data.payees, hasLength(1));
      expect(data.payeeRules, hasLength(1));

      // Gone, then made again: nothing of the old one shows.
      final entry = payeeList(data).single;
      await a.repo.setPayeeSuggested(entry, false);
      await a.repo.deletePayee(payeeList(await a.repo.load()).single);
      expect(payeeList(await a.repo.load()), isEmpty);
      await a.repo.savePayeeRule(payee, draft);
      final again = payeeList(await a.repo.load()).single;
      expect((again.suggest, again.categoryId), (true, null));
      expect(again.rules, hasLength(1));
    });

    test('a name left by a renamed payee can be used again', () async {
      const draft = (
        kind: RuleKind.contains,
        pattern: 'LIDL',
        accountId: null,
        amountMin: null,
        amountMax: null,
      );
      await a.repo.savePayeeRule(const PayeeEntry('Lidl'), draft);
      await a.repo.renamePayee(
        payeeList(await a.repo.load()).single,
        'Supermarché',
      );
      await a.repo.savePayeeRule(const PayeeEntry('Lidl'), draft);
      final all = payeeList(await a.repo.load());
      expect(all.map((p) => p.name), ['Lidl', 'Supermarché']);
      expect(all.map((p) => p.rules.length), [1, 1]);
    });

    test('a transaction made a transfer gets one other half', () async {
      final spent = await _spend(a);
      final savings = await a.repo.createAccount('Livret', kind: 'cash');
      await _exchange(a, b);
      for (final d in [a, b]) {
        await d.repo.saveTransaction(
          TransactionInput(
            accountId: spent.accountId!,
            date: spent.date!,
            amount: spent.amount,
            payee: spent.payee,
            transferAccountId: savings,
          ),
          existing: await d.transaction(spent.id),
        );
      }
      await _exchange(a, b);
      expect((await a.live()).map((t) => t.amount), [-1000, 1000]);
      await _expectSame([a, b]);
    });

    test(
      'an occurrence is entered once, and the cards get one category',
      () async {
        await a.repo.saveScheduled(
          TransactionInput(
            accountId: (await a.account()).id,
            date: '2026-12-25',
            amount: -700,
            payee: 'Loyer',
          ),
          every: Repeat.month,
          today: DateTime(2026, 12, 20),
        );
        await a.journal.commit('Carte', const [
          Change('accounts', 'visa', 'deleted', false),
          Change('accounts', 'visa', 'name', 'Visa'),
          Change('accounts', 'visa', 'kind', 'credit'),
        ]);
        await _exchange(a, b);
        for (final d in [a, b]) {
          expect(await d.repo.enterDue(DateTime(2026, 12, 26)), 1);
          expect(await d.repo.ensureCardCategories(), 1);
        }
        await _exchange(a, b);
        expect(await a.live(), hasLength(1));
        expect(await a.db.select(a.db.categories).get(), hasLength(1));
        expect(await a.db.select(a.db.categoryGroups).get(), hasLength(1));
        // Undone on the device whose entry the other one repeated.
        await a.repo.undo();
        await a.repo.undo();
        expect(await a.live(), isEmpty);
      },
    );

    test('two languages write the same names', () async {
      addTearDown(() => l10n = AppLocalizationsFr());
      await a.journal.commit('Carte', const [
        Change('accounts', 'visa', 'deleted', false),
        Change('accounts', 'visa', 'name', 'Visa'),
        Change('accounts', 'visa', 'kind', 'credit'),
      ]);
      await _exchange(a, b);
      for (final (device, language) in [
        (a, AppLocalizationsFr()),
        (b, AppLocalizationsEn()),
      ]) {
        l10n = language;
        expect(await device.repo.ensureCardCategories(), 1);
        await device.repo.createAccount(
          'Livret ${language.localeName}',
          kind: 'cash',
          type: savingsType,
          balance: 10000,
          today: DateTime(2026, 12, 1),
        );
      }
      await _exchange(a, b);
      await _expectSame([a, b]);
      final group = await b.db.select(b.db.categoryGroups).getSingle();
      expect((group.id, group.name), (cardGroupId, cardGroupName));
      expect(await b.db.select(b.db.categories).get(), hasLength(1));
      expect({for (final t in await b.live()) t.payee}, {openingPayee});
      expect(
        {
          for (final account in await b.db.select(b.db.accounts).get())
            if (account.name.startsWith('Livret')) account.type,
        },
        {savingsType},
      );
    });
  });

  group('one budget out of actions taken apart', () {
    late String current, savings, food, fun;

    setUp(() async {
      current = await a.repo.createAccount(
        'Courant',
        kind: 'cash',
        balance: 100000,
        today: DateTime(2026, 12, 1),
      );
      savings = await a.repo.createAccount('Livret', kind: 'cash');
      final group = await a.repo.createGroup('Quotidien', position: 0);
      food = await a.repo.createCategory(
        'Courses',
        groupId: group,
        position: 0,
      );
      fun = await a.repo.createCategory('Loisirs', groupId: group, position: 1);
      await _exchange(a, b);
    });

    Future<TransactionRow> save(
      _Device d, {
      int amount = -10000,
      String date = '2026-12-10',
      String payee = 'Marché',
      String memo = '',
      String? to,
      String? category,
      List<SplitShare>? split,
      TransactionRow? existing,
    }) async => d.transaction(
      await d.repo.saveTransaction(
        TransactionInput(
          accountId: current,
          date: date,
          amount: amount,
          payee: payee,
          memo: memo,
          transferAccountId: to,
          categoryId: category,
          split: split,
        ),
        existing: existing,
      ),
    );

    Future<void> read(_Device d, List<StatementLine> lines) async {
      final data = await d.repo.load();
      final account = data.accounts.singleWhere((x) => x.id == current);
      await d.repo.importStatement(
        account,
        classifyLines(lines, current, [
          ...data.transactions,
          for (final x in data.duplicates) x.bank,
        ], rejectedStay: true),
        pending: true,
      );
    }

    /// What each account holds, the same on both devices, once they agree and
    /// have nothing left to tell each other.
    Future<Map<String, int>> agree() async {
      await _exchange(a, b);
      await _exchange(a, b);
      await _expectSame([a, b]);
      final (one, two) = (await a.repo.load(), await b.repo.load());
      final balances = accountBalances(one);
      expect(accountBalances(two), balances);
      // The categories and « à attribuer » hold what the accounts do.
      final budget = computeBudget(one, const Month(2027, 1));
      expect(
        budget.toAssign + budget.available,
        balances.values.fold(0, (sum, x) => sum + x),
      );
      return balances;
    }

    test('a line read late leaves alone what was made of it', () async {
      final lines = [
        _line('CB CAFE', amount: -450),
        _line('CB DOUBLE', amount: -999),
      ];
      await read(a, lines);
      final all = await a.live();
      final coffee = all.singleWhere((t) => t.bankLabel == 'CB CAFE');
      final twice = all.singleWhere((t) => t.bankLabel == 'CB DOUBLE');
      await save(
        a,
        amount: -450,
        date: coffee.date!,
        payee: 'Café du coin',
        memo: 'avec Sam',
        category: food,
        existing: coffee,
      );
      await a.repo.approve([coffee]);
      await a.repo.reject([twice]);

      await read(b, lines);
      expect((await agree())[current], 99550);
      final row = await b.transaction(coffee.id);
      expect(
        (row.payee, row.memo, row.pending, row.categoryId, row.deleted),
        ('Café du coin', 'avec Sam', false, food, false),
      );
      expect((await b.transaction(twice.id)).deleted, isTrue);
      // The bank says the same again on the next read.
      await read(b, lines);
      expect((await agree())[current], 99550);
    });

    test('a line the user brings back from a file is back', () async {
      final line = _line('CB CAFE', amount: -450);
      await read(a, [line]);
      await a.repo.reject([
        (await a.live()).singleWhere((t) => t.bankLabel == 'CB CAFE'),
      ]);
      await _exchange(a, b);
      final account = (await b.db.select(b.db.accounts).get()).singleWhere(
        (x) => x.id == current,
      );
      await b.repo.importStatement(
        account,
        classifyLines([line], current, await b.live()),
        pending: false,
      );
      expect((await agree())[current], 99550);
    });

    test('an occurrence entered late does too', () async {
      for (final (payee, amount) in [('Elec', -5000), ('Gym', -700)]) {
        await a.repo.saveScheduled(
          TransactionInput(
            accountId: current,
            date: '2026-12-19',
            amount: amount,
            payee: payee,
          ),
          every: Repeat.month,
          today: DateTime(2026, 12, 18),
        );
      }
      await _exchange(a, b);
      final today = DateTime(2026, 12, 20);
      await a.repo.enterDue(today);
      final power = (await a.live()).singleWhere((t) => t.payee == 'Elec');
      await save(
        a,
        amount: -6321,
        date: power.date!,
        payee: 'Elec',
        memo: 'relevé',
        existing: power,
      );
      await a.repo.deleteTransactions([
        (await a.live()).singleWhere((t) => t.payee == 'Gym'),
      ]);
      expect(await b.repo.enterDue(today), 2);
      expect((await agree())[current], 100000 - 6321);
      final row = await b.transaction(power.id);
      expect((row.amount, row.memo), (-6321, 'relevé'));

      // Undoing it there still takes both back.
      expect(await b.repo.undo(), isTrue);
      expect((await agree())[current], 100000);
      // Entered again since this device knows it was taken back.
      expect(await b.repo.enterDue(today), 2);
      expect((await b.live()).where((t) => t.payee == 'Gym'), hasLength(1));
    });

    test('a line confirms on one what it adds on the other', () async {
      await save(a, amount: -450, date: '2026-12-13', payee: 'Café');
      // Twice the same payment, one of them entered by hand.
      final lines = [
        _line('CB CAFE', amount: -450),
        _line('CB CAFE', amount: -450),
      ];
      await read(a, lines);
      await read(b, lines);
      expect((await agree())[current], 99100);
      for (final d in [a, b]) {
        await read(d, lines);
      }
      expect((await agree())[current], 99100);
      // A third one is another payment.
      for (final d in [b, a]) {
        await read(d, [...lines, lines.first]);
      }
      expect((await agree())[current], 98650);
    });

    group('a transfer', () {
      late TransactionRow opened;

      setUp(() async {
        opened = await save(a, to: savings);
        await _exchange(a, b);
        opened = await a.transaction(opened.id);
      });

      test('changed while its form was open keeps both halves alike', () async {
        await save(
          b,
          amount: -20000,
          date: '2026-12-11',
          to: savings,
          existing: await b.transaction(opened.id),
        );
        await _exchange(a, b);
        await save(a, memo: 'note', to: savings, existing: opened);
        expect(await agree(), {current: 80000, savings: 20000});
        final own = await a.transaction(opened.id);
        final other = await a.transaction(own.transferId!);
        expect((own.memo, own.date), ('note', '2026-12-11'));
        expect((other.memo, other.date), ('note', '2026-12-11'));
      });

      test('rejected goes away whole', () async {
        await b.repo.reject([await b.transaction(opened.id)]);
        expect(await b.live(), hasLength(1), reason: 'the opening balance');
        expect(await agree(), {current: 100000});
      });

      test('taken apart while its form was open stays so', () async {
        await save(b, category: food, existing: await b.transaction(opened.id));
        await _exchange(a, b);
        await save(a, memo: 'note', to: savings, existing: opened);
        expect((await agree())[savings], isNull);
        expect((await a.transaction(opened.id)).categoryId, food);
      });

      test('deleted while its form was open comes back whole', () async {
        await b.repo.deleteTransactions([await b.transaction(opened.id)]);
        await _exchange(a, b);
        await save(a, memo: 'note', to: savings, existing: opened);
        expect(await agree(), {current: 90000, savings: 10000});
      });

      test('made while the form was open follows it', () async {
        final spent = await save(a);
        await _exchange(a, b);
        await save(b, to: savings, existing: await b.transaction(spent.id));
        await _exchange(a, b);
        await save(a, amount: -3000, existing: spent);
        expect(await agree(), {current: 87000, savings: 13000});
      });

      test('with an account that is gone stays as it is', () async {
        final account = (await b.db.select(b.db.accounts).get()).singleWhere(
          (x) => x.id == savings,
        );
        await b.repo.deleteAccount(account);
        await a.repo.setFlag([opened], 'red');
        await _exchange(a, b);
        await _exchange(a, b);
        await _expectSame([a, b]);
        expect((await a.transaction(opened.id)).deleted, isFalse);
      });
    });

    group('an expense made a transfer on one device', () {
      late TransactionRow spent;
      late TransactionRow mirrored;

      setUp(() async {
        spent = await save(a);
        await _exchange(a, b);
        mirrored = await b.transaction(spent.id);
      });

      test('and deleted on the other after that is gone', () async {
        await save(b, to: savings, existing: mirrored);
        await a.repo.deleteTransactions([spent]);
        final balances = await agree();
        expect(balances, {current: 100000});
        // Taking the deletion back brings both halves.
        expect(await a.repo.undo(), isTrue);
        expect(await agree(), {current: 90000, savings: 10000});
      });

      test('and deleted on the other before that is a transfer', () async {
        await a.repo.deleteTransactions([spent]);
        await save(b, to: savings, existing: mirrored);
        expect(await agree(), {current: 90000, savings: 10000});
      });

      test('and whose creation is undone is gone', () async {
        await save(b, to: savings, existing: mirrored);
        await _exchange(a, b);
        await a.repo.undo();
        expect(await agree(), {current: 100000});
      });

      for (final amountFirst in [true, false]) {
        test('and whose amount changes on the other '
            '${amountFirst ? 'before' : 'after'} that has it', () async {
          Future<void> change() => save(a, amount: -25000, existing: spent);
          if (amountFirst) await change();
          await save(b, to: savings, existing: mirrored);
          if (!amountFirst) await change();
          expect(await agree(), {current: 75000, savings: 25000});
        });
      }

      test('and filed on the other counts once', () async {
        for (final split in [null, true]) {
          final row = await save(a, payee: 'Autre');
          await _exchange(a, b);
          await save(b, to: savings, existing: await b.transaction(row.id));
          if (split == null) {
            await a.repo.categorize(
              row,
              category: (await a.db.select(a.db.categories).get()).first,
            );
          } else {
            await a.repo.splitTransaction(row, [
              (categoryId: food, amount: -4000),
              (categoryId: fun, amount: -6000),
            ]);
          }
          await agree();
        }
      });
    });

    test('an amount and its shares changed apart still add up', () async {
      final shared = await save(
        a,
        split: [
          (categoryId: food, amount: -5000),
          (categoryId: fun, amount: -5000),
        ],
      );
      await _exchange(a, b);
      await save(a, amount: -12000, existing: shared);
      await b.repo.splitTransaction(await b.transaction(shared.id), [
        (categoryId: food, amount: -2000),
        (categoryId: fun, amount: -8000),
      ]);
      expect((await agree())[current], 88000);
      final row = await a.transaction(shared.id);
      expect(row.amount, -12000);
      expect(row.splitShares.map((s) => s.amount), [-2000, -10000]);
    });

    test('an amount changed while its shares were being typed', () async {
      final opened = await save(
        a,
        split: [
          (categoryId: food, amount: -5000),
          (categoryId: fun, amount: -5000),
        ],
      );
      await _exchange(a, b);
      await save(b, amount: -12000, existing: await b.transaction(opened.id));
      await _exchange(a, b);
      await save(
        a,
        split: [
          (categoryId: food, amount: -1000),
          (categoryId: fun, amount: -9000),
        ],
        existing: opened,
      );
      final row = await a.transaction(opened.id);
      expect(row.splitShares.fold(0, (sum, s) => sum + s.amount), row.amount);
      await agree();
    });
  });

  group('a budget received in part', () {
    test('is left alone until the rest arrives', () async {
      await a.repo.createAccount('Courant', kind: 'cash', balance: 5000);
      final account = await a.account();
      await a.journal.commit('Carte', const [
        Change('accounts', 'visa', 'deleted', false),
        Change('accounts', 'visa', 'name', 'Visa'),
        Change('accounts', 'visa', 'kind', 'credit'),
      ]);
      await a.repo.saveScheduled(
        TransactionInput(
          accountId: account.id,
          date: '2026-11-05',
          amount: -700,
          payee: 'Loyer',
        ),
        every: Repeat.month,
        today: DateTime(2026, 11, 1),
      );
      final sent = (await a.ops()).length;
      await a.repo.enterDue(DateTime(2026, 11, 6));
      final entered = (await a.live()).singleWhere((t) => t.payee == 'Loyer');
      await a.repo.deleteTransaction(entered);
      final opening = (await a.live()).single;
      await a.repo.setCleared(opening, false);

      await _send(a, b, limit: sent, chunks: 1);
      expect(await b.repo.halfMerged(), isTrue);
      expect(await b.repo.enterDue(DateTime(2026, 11, 6)), 0);
      expect(await b.repo.ensureCardCategories(), 0);
      await b.repo.clearOpenings();
      await b.repo.moveRules();
      expect(await b.ops(), hasLength(sent));

      await _send(a, b);
      expect(await b.repo.halfMerged(), isFalse);
      await b.repo.clearOpenings();
      expect(await b.repo.enterDue(DateTime(2026, 11, 6)), 0);
      await _expectSame([a, b]);
      expect((await b.live()).single.cleared, isFalse);
    });

    test('is whole once a later sync finds nothing missing', () async {
      await shareAccount();
      await b.store.saveDevice(_paired('x'));
      await _spend(a);
      await _send(a, b, chunks: 1);
      expect(await b.repo.halfMerged(), isTrue);

      final device = (await b.store.devices()).single;
      await b.store.saveDevice(device.copyWith(addresses: const ['h:1']));
      expect(await b.repo.halfMerged(), isTrue);
      final at = DateTime(2026, 12, 20);
      await _spend(a);
      await b.store.saveDevice(
        device.copyWith(lastSync: at, known: await a.store.vector()),
      );
      expect(await b.repo.halfMerged(), isTrue);

      await b.store.saveDevice(
        device.copyWith(
          lastSync: at.add(const Duration(minutes: 1)),
          known: await b.store.vector(),
        ),
      );
      expect(await b.repo.halfMerged(), isFalse);
    });

    test('is all there will be once nobody is left to send it', () async {
      await shareAccount();
      await b.store.saveDevice(_paired('x'));
      await b.store.saveDevice(_paired('y', key: 2));
      await _spend(a);
      await _send(a, b, chunks: 1);
      await b.store.removeDevice('x');
      expect(await b.repo.halfMerged(), isTrue);
      await b.store.removeDevice('y');
      expect(await b.repo.halfMerged(), isFalse);
    });
  });

  group('operations of an older schema arriving late', () {
    test('an opening nobody ever cleared is, once', () async {
      await shareAccount();
      await a.repo.clearOpenings();
      await b.repo.clearOpenings();
      await a.journal.commit('Nouveau compte', [
        const Change('transactions', 'o', 'deleted', false),
        Change('transactions', 'o', 'account_id', (await a.account()).id),
        const Change('transactions', 'o', 'date', '2026-11-02'),
        const Change('transactions', 'o', 'amount', 100),
        const Change('transactions', 'o', 'payee', openingPayee),
      ]);
      await _exchange(a, b);
      expect((await a.transaction('o')).cleared, isTrue);
      expect((await b.transaction('o')).cleared, isTrue);
      await _expectSame([a, b]);

      await a.repo.setCleared(await a.transaction('o'), false);
      await _exchange(a, b);
      await b.repo.clearOpenings();
      expect((await b.transaction('o')).cleared, isFalse);
    });

    test('a device that joins leaves an opening uncleared as it is', () async {
      await a.repo.createAccount('Courant', kind: 'cash', balance: 5000);
      await a.repo.clearOpenings();
      await a.repo.setCleared((await a.live()).single, false);
      await _exchange(a, b);
      await b.repo.clearOpenings();
      expect((await b.live()).single.cleared, isFalse);
    });

    test('the single rule of a payee moves', () async {
      await a.journal.commit('Règle', const [
        Change('payees', 'p', 'deleted', false),
        Change('payees', 'p', 'name', 'Lidl'),
        Change('payees', 'p', 'label_contains', 'LIDL'),
      ]);
      await _exchange(a, b);
      final data = await b.repo.load();
      expect(data.payeeRules.single.pattern, 'LIDL');
      expect(data.payees.single.labelContains, isNull);
      await _expectSame([a, b]);
    });
  });
}
