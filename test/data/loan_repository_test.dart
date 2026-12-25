import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/loans.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';

void main() {
  late AppDatabase db;
  late BudgetRepository repo;
  late String bank;
  late String loan;
  final today = DateTime(2026, 12, 20);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = BudgetRepository(db, await Journal.open(db));
    bank = await repo.createAccount('Courant', kind: 'cash');
    loan = await repo.createAccount(
      'Moto',
      kind: 'tracking',
      type: 'Prêt',
      balance: -1000000,
      today: DateTime(2026, 11, 1),
      loan: (rate: 6000, insurance: 1500, other: null),
    );
  });

  tearDown(() => db.close());

  Future<String> pay(String date) => repo.saveTransaction(
    TransactionInput(
      accountId: bank,
      date: date,
      amount: -50000,
      transferAccountId: loan,
    ),
  );

  Future<AccountRow> account() =>
      (db.select(db.accounts)..where((a) => a.id.equals(loan))).getSingle();

  Future<Map<String, int>> charges() async => {
    for (final t in await db.select(db.transactions).get())
      if (!t.deleted &&
          t.accountId == loan &&
          const {
            interestPayee,
            insurancePayee,
            loanOtherPayee,
          }.contains(t.payee))
        '${t.date} ${t.payee}': t.amount,
  };

  test('a payment is charged once', () async {
    await pay('2026-12-05');
    expect(await repo.enterLoanCharges(today), 2);
    expect(await charges(), {
      '2026-12-05 Intérêts': -5000,
      '2026-12-05 Assurance': -1500,
    });
    expect(await repo.enterLoanCharges(today), 0);
  });

  test('a charge deleted or undone does not come back', () async {
    await pay('2026-12-05');
    await repo.enterLoanCharges(today);
    await repo.undo();
    expect(await charges(), isEmpty);
    expect(await repo.enterLoanCharges(today), 0);
    expect(await charges(), isEmpty);
  });

  test('new terms leave the months before on the old ones', () async {
    await pay('2026-11-05');
    await repo.setLoanTerms(await account(), (
      rate: 12000,
      insurance: null,
      other: 300,
    ), today: today);
    await pay('2026-12-05');
    await repo.enterLoanCharges(today);
    expect(await charges(), {
      '2026-11-05 Intérêts': -5000,
      '2026-11-05 Assurance': -1500,
      // 1 % of 9 565,00.
      '2026-12-05 Intérêts': -9565,
      '2026-12-05 Autres frais': -300,
    });
  });

  test('a loan without terms is charged nothing', () async {
    await repo.setLoanTerms(await account(), (
      rate: null,
      insurance: null,
      other: null,
    ), today: today);
    expect((await account()).loanFrom, isNull);
    await pay('2026-12-05');
    expect(await repo.enterLoanCharges(today), 0);
  });
}
