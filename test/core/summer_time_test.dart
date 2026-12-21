import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/ui/labels.dart';

/// Moves this test process into Paris time, whatever the machine runs in:
/// the bugs below only show where clocks change, and CI runs in UTC. Each
/// test file runs in its own process, so no other file sees the change.
void _pinParisTime() {
  final libc = DynamicLibrary.process();
  final setenv = libc
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Int32),
        int Function(Pointer<Utf8>, Pointer<Utf8>, int)
      >('setenv');
  final tzset = libc.lookupFunction<Void Function(), void Function()>('tzset');
  // A POSIX rule rather than a zone name: it needs no tz database.
  using((arena) {
    setenv(
      'TZ'.toNativeUtf8(allocator: arena),
      'CET-1CEST,M3.5.0,M10.5.0/3'.toNativeUtf8(allocator: arena),
      1,
    );
  });
  tzset();
}

TransactionRow _row(
  String id,
  String date,
  int amount, {
  bool pending = false,
  String bankLabel = '',
}) => TransactionRow(
  id: id,
  accountId: 'a',
  date: date,
  payee: '',
  memo: '',
  amount: amount,
  inflow: false,
  cleared: false,
  pending: pending,
  bankLabel: bankLabel,
  deleted: false,
  reconciled: false,
);

void main() {
  setUpAll(_pinParisTime);

  test('the zone is pinned', () {
    // 29 March 2026 is 23 hours long in Paris.
    expect(DateTime(2026, 3, 30).difference(DateTime(2026, 3, 29)).inHours, 23);
  });

  // Five calendar days, but 119 hours across the change of 29 March:
  // counted in hours, they would fall within the window of four days.
  const before = '2026-03-26';
  const after = '2026-03-31';

  test('an import does not match a transaction five days away', () {
    final rows = classifyLines(
      [const StatementLine(date: after, amount: -480, label: 'CB BOULANGERIE')],
      'a',
      [_row('typed', before, -480)],
    );
    expect(rows.single.status, LineStatus.fresh);
  });

  test('an import does not take a line five days away for a repeat', () {
    final rows = classifyLines(
      [const StatementLine(date: after, amount: -480, label: 'CB BOULANGERIE')],
      'a',
      [_row('read', before, -480, bankLabel: 'CB BOULANGERIE')],
    );
    expect(rows.single.status, LineStatus.fresh);
  });

  test('a bank line five days away does not repeat an entry', () {
    final (kept, duplicates) = splitDuplicates([
      _row('typed', before, -480),
      _row('bank', after, -480, pending: true, bankLabel: 'CB BOULANGERIE'),
    ]);
    expect(duplicates, isEmpty);
    expect(kept, hasLength(2));
  });

  test('yesterday is yesterday across the change', () {
    final at = DateTime(2026, 3, 29, 10);
    final now = DateTime(2026, 3, 30, 12);
    expect(BankLabels.logAt(at, now), 'Hier 10:00');
    expect(BankLabels.ago(DateTime(2026, 3, 28, 10), now), 'il y a 2 jours');
  });
}
