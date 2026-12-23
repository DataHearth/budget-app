import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';

/// A device's database, its journal and its repository.
typedef _Device = ({AppDatabase db, Journal journal, BudgetRepository repo});

Future<_Device> _device() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final journal = await Journal.open(db);
  return (db: db, journal: journal, repo: BudgetRepository(db, journal));
}

/// Creates an account the way versions before cleared opening balances did:
/// its opening balance left uncleared.
Future<String> _oldAccount(
  Journal journal,
  String id,
  int balance, {
  String date = '2026-11-02',
}) async {
  await journal.commit('Nouveau compte $id', [
    Change('accounts', id, 'deleted', false),
    Change('accounts', id, 'name', id),
    Change('accounts', id, 'kind', 'cash'),
    Change('transactions', '$id-opening', 'deleted', false),
    Change('transactions', '$id-opening', 'account_id', id),
    Change('transactions', '$id-opening', 'date', date),
    Change('transactions', '$id-opening', 'amount', balance),
    Change('transactions', '$id-opening', 'payee', openingPayee),
    Change('transactions', '$id-opening', 'inflow', true),
  ]);
  return '$id-opening';
}

Future<TransactionRow> _row(AppDatabase db, String id) =>
    (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

Future<AccountRow> _account(AppDatabase db, String id) =>
    (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingle();

void main() {
  test('an opening balance left uncleared is cleared, once', () async {
    final (:db, :journal, :repo) = await _device();
    final opening = await _oldAccount(journal, 'courant', 150025);
    await repo.saveTransaction(
      const TransactionInput(
        accountId: 'courant',
        date: '2026-12-01',
        amount: -4250,
        payee: 'Boulangerie',
        cleared: true,
      ),
    );
    expect((await _row(db, opening)).cleared, isFalse);

    await repo.clearOpenings();
    expect((await _row(db, opening)).cleared, isTrue);
    final cleared = [
      for (final t in (await repo.load()).transactions)
        if (t.cleared && !t.deleted) t.amount,
    ];
    expect(cleared.fold(0, (a, b) => a + b), 150025 - 4250);

    // The user unclears it again: that holds, at every start after.
    await repo.setCleared(await _row(db, opening), false);
    final ops = (await db.select(db.ops).get()).length;
    await repo.clearOpenings();
    expect((await _row(db, opening)).cleared, isFalse);
    expect(await db.select(db.ops).get(), hasLength(ops));
  });

  test('the repair is not an action that undo offers', () async {
    final (:db, :journal, :repo) = await _device();
    final opening = await _oldAccount(journal, 'courant', 150025);
    await repo.clearOpenings();

    expect(await repo.undoable(), 'Nouveau compte courant');
    await repo.undo();
    final row = await _row(db, opening);
    expect((row.deleted, row.cleared), (true, true));
    expect(await repo.undoable(), isNull);
  });

  test('an account reconciled since has its opening balance locked', () async {
    final (:db, :journal, :repo) = await _device();
    final reconciled = await _oldAccount(journal, 'courant', 150025);
    final open = await _oldAccount(journal, 'livret', 80000);
    // Opened after its last reconciliation, as a takeover may date it.
    final later = await _oldAccount(
      journal,
      'joint',
      20000,
      date: '2026-12-21',
    );
    for (final account in ['courant', 'joint']) {
      await repo.reconcile(
        await _account(db, account),
        today: DateTime(2026, 12, 20),
      );
    }

    await repo.clearOpenings();
    final states = [
      for (final id in [reconciled, open, later])
        await _row(db, id).then((t) => (t.cleared, t.reconciled)),
    ];
    expect(states, [(true, true), (true, false), (true, false)]);
  });

  test('a device without a budget waits for one', () async {
    final first = await _device();
    final second = await _device();
    await second.repo.clearOpenings();

    final opening = await _oldAccount(first.journal, 'courant', 150025);
    await second.journal.merge(await first.db.select(first.db.ops).get());
    expect((await _row(second.db, opening)).cleared, isFalse);
    await second.repo.clearOpenings();
    expect((await _row(second.db, opening)).cleared, isTrue);
  });

  test('two devices that repair the same budget agree', () async {
    final first = await _device();
    final second = await _device();
    final reconciled = await _oldAccount(first.journal, 'courant', 150025);
    final open = await _oldAccount(first.journal, 'livret', 80000);
    await first.repo.reconcile(
      await _account(first.db, 'courant'),
      today: DateTime(2026, 12, 20),
    );
    await second.journal.merge(await first.db.select(first.db.ops).get());

    await first.repo.clearOpenings();
    await second.repo.clearOpenings();
    final fromFirst = await first.db.select(first.db.ops).get();
    final fromSecond = await second.db.select(second.db.ops).get();
    await first.journal.merge(fromSecond);
    await second.journal.merge(fromFirst);

    for (final id in [reconciled, open]) {
      final a = await _row(first.db, id);
      final b = await _row(second.db, id);
      expect((a.cleared, a.reconciled), (b.cleared, b.reconciled));
      expect(a.cleared, isTrue);
    }
    expect((await _row(first.db, reconciled)).reconciled, isTrue);
  });

  test('an opening a paired device repaired is not repaired again', () async {
    final first = await _device();
    final second = await _device();
    final opening = await _oldAccount(first.journal, 'courant', 150025);
    await second.journal.merge(await first.db.select(first.db.ops).get());

    // The first device repairs, then its user unclears the opening; the
    // second hears of both before it runs the repair itself.
    await first.repo.clearOpenings();
    await first.repo.setCleared(await _row(first.db, opening), false);
    await second.journal.merge(await first.db.select(first.db.ops).get());
    await second.repo.clearOpenings();
    await first.journal.merge(await second.db.select(second.db.ops).get());

    expect((await _row(first.db, opening)).cleared, isFalse);
    expect((await _row(second.db, opening)).cleared, isFalse);
  });

  test(
    'an adjustment made for a missing opening is left to the user',
    () async {
      final (:db, :journal, :repo) = await _device();
      final opening = await _oldAccount(journal, 'courant', 150025);
      // The bank showed the opening balance; the cleared balance, without it,
      // showed nothing: the gap went into an adjustment.
      final done = await repo.reconcile(
        await _account(db, 'courant'),
        adjustment: 150025,
        today: DateTime(2026, 12, 20),
      );

      await repo.clearOpenings();
      final adjustment = await _row(db, done.adjustment!);
      expect((adjustment.deleted, adjustment.reconciled), (false, true));
      final row = await _row(db, opening);
      expect((row.cleared, row.reconciled), (true, true));
    },
  );

  test(
    'a backup from before the repair is restored with its openings cleared',
    () async {
      final (:db, :journal, :repo) = await _device();
      final opening = await _oldAccount(journal, 'courant', 150025);
      final reconciled = await _oldAccount(journal, 'livret', 30000);
      await repo.reconcile(
        await _account(db, 'livret'),
        today: DateTime(2026, 12, 20),
      );
      final old = {...await repo.snapshot(), 'version': 1};
      expect(
        [
          for (final t in (old['tables']! as Map)['transactions'] as List)
            if (t['payee'] == openingPayee) t['cleared'],
        ],
        [false, false],
      );

      await repo.clearOpenings();
      await repo.restore(old);
      var row = await _row(db, opening);
      expect((row.cleared, row.reconciled), (true, false));
      row = await _row(db, reconciled);
      expect((row.cleared, row.reconciled), (true, true));

      await repo.restore(old..['version'] = backupVersion);
      expect((await _row(db, opening)).cleared, isFalse);
    },
  );

  test(
    'a device given its budget by a backup keeps an opening uncleared',
    () async {
      final first = await _device();
      final opening = await _oldAccount(first.journal, 'courant', 150025);
      await first.repo.clearOpenings();
      await first.journal.commit('Dépointage', [
        Change('transactions', opening, 'cleared', false),
      ]);
      final backup = await first.repo.snapshot();

      final fresh = await _device();
      await fresh.repo.clearOpenings();
      await fresh.repo.restore(backup);
      await fresh.repo.clearOpenings();
      expect((await _row(fresh.db, opening)).cleared, isFalse);
    },
  );
}
