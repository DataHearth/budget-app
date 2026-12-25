import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/loans.dart';
import 'package:pecule/data/database.dart';

const _today = '2026-12-20';

AccountRow _loan({
  int? rate = 6000,
  int? insurance = 1500,
  int? other,
  String? from = '2026-11',
}) => AccountRow(
  id: 'loan',
  name: 'Moto',
  kind: 'tracking',
  type: 'Prêt',
  deleted: false,
  pinned: false,
  loanRate: rate,
  loanInsurance: insurance,
  loanOther: other,
  loanFrom: from,
);

TransactionRow _line(
  String date,
  int amount, {
  String payee = '',
  String? id,
  bool deleted = false,
}) => TransactionRow(
  id: id ?? '$date $amount',
  accountId: 'loan',
  date: date,
  payee: payee,
  memo: '',
  amount: amount,
  inflow: false,
  cleared: true,
  pending: false,
  bankLabel: '',
  deleted: deleted,
  reconciled: false,
);

final _opening = _line('2026-10-01', -1000000, payee: openingPayee);

List<(String, int)> _charges(
  AccountRow loan,
  List<TransactionRow> rows, {
  List<ScheduledRow> scheduled = const [],
}) => [
  for (final c in loanCharges(
    loan,
    rows,
    DateTime.parse(_today),
    scheduled: scheduled,
  ))
    ('${c.date} ${c.payee}', c.amount),
];

void main() {
  test('a rate is read with a comma, a point or a percent sign', () {
    expect(parseRate('5,9'), 5900);
    expect(parseRate('5.125 %'), 5125);
    expect(parseRate('0'), 0);
    for (final wrong in ['', 'abc', '-3', '120', '5,9,1']) {
      expect(parseRate(wrong), isNull, reason: wrong);
    }
  });

  test('each month paid is charged on what was owed before it', () {
    expect(
      _charges(_loan(), [
        _opening,
        _line('2026-11-05', 50000),
        _line('2026-12-05', 50000),
      ]),
      [
        // 0.5 % of 10 000,00.
        ('2026-11-05 Intérêts', -5000),
        ('2026-11-05 Assurance', -1500),
        // 0.5 % of 9 565,00: the charges of November count.
        ('2026-12-05 Intérêts', -4783),
        ('2026-12-05 Assurance', -1500),
      ],
    );
  });

  test('other charges add to the debt, a reduction takes away from it', () {
    final rows = [_opening, _line('2026-12-05', 50000)];
    expect(_charges(_loan(rate: null, insurance: null, other: 200), rows), [
      ('2026-12-05 Autres frais', -200),
    ]);
    expect(_charges(_loan(rate: null, insurance: null, other: -200), rows), [
      ('2026-12-05 Autres frais', 200),
    ]);
  });

  test('nothing is charged without a payment, nor before it falls', () {
    expect(_charges(_loan(), [_opening]), isEmpty);
    expect(_charges(_loan(), [_opening, _line('2026-12-28', 50000)]), isEmpty);
    expect(
      _charges(_loan(), [
        _opening,
        _line('2026-12-05', 50000, payee: adjustmentPayee),
      ]),
      isEmpty,
    );
    expect(
      _charges(_loan(from: null), [_opening, _line('2026-12-05', 50000)]),
      isEmpty,
    );
  });

  test('a charge already there, or deleted, is not written again', () {
    expect(
      _charges(_loan(), [
        _opening,
        _line('2026-12-05', 50000),
        _line('2026-12-06', -4200, payee: interestPayee),
        _line(
          '2026-12-05',
          -1500,
          payee: insurancePayee,
          id: 'loan|2026-12|insurance',
          deleted: true,
        ),
      ]),
      isEmpty,
    );
  });

  test('a charge the user scheduled is left to its schedule', () {
    ScheduledRow insurance({bool deleted = false, String account = 'loan'}) =>
        ScheduledRow(
          id: 's',
          accountId: account,
          date: '2026-12-28',
          payee: insurancePayee,
          memo: '',
          amount: -1500,
          inflow: false,
          every: 'month',
          day: 28,
          deleted: deleted,
        );
    final rows = [_opening, _line('2026-12-05', 50000)];
    List<String> payees(ScheduledRow s) => [
      for (final (payee, _) in _charges(_loan(), rows, scheduled: [s])) payee,
    ];
    expect(payees(insurance()), ['2026-12-05 Intérêts']);
    for (final other in [
      insurance(deleted: true),
      insurance(account: 'other'),
    ]) {
      expect(payees(other), ['2026-12-05 Intérêts', '2026-12-05 Assurance']);
    }
  });

  test('a loan paid the month it is entered owes its opening balance', () {
    expect(
      _charges(_loan(insurance: null), [
        _line('2026-12-01', -1000000, payee: openingPayee),
        _line('2026-12-05', 50000),
      ]),
      [('2026-12-05 Intérêts', -5000)],
    );
  });
}
