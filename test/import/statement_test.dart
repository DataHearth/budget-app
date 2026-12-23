import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/settings/settings_screen.dart';
import 'package:pecule/ui/stats/stats_export.dart';

const _bank = '''
Date;Libellé;Débit;Crédit;Référence
15/12/2026;CB MONOPRIX TOULOUSE 15/12;18,45;;2026121500001
09/12/2026;"VIR SEPA CPAM; HAUTE GARONNE";;21,50;2026120900002
;TOTAL DES OPERATIONS;;;
28/11/2026;VIR SEPA ACME SAS;;2 950,00;2026112800003
''';

TransactionRow _row(
  String id,
  String date,
  int amount, {
  String bankLabel = '',
  bool pending = false,
  bool deleted = false,
  String account = 'a',
}) => TransactionRow(
  id: id,
  accountId: account,
  date: date,
  payee: '',
  memo: '',
  amount: amount,
  inflow: false,
  cleared: false,
  pending: pending,
  bankLabel: bankLabel,
  deleted: deleted,
  reconciled: false,
);

void main() {
  test('the transactions the app exports are read back in any language', () {
    addTearDown(() => l10n = lookupAppLocalizations(const Locale('fr')));
    final data = BudgetData(
      groups: const [],
      categories: const [],
      assignments: const [],
      accounts: const [
        AccountRow(
          id: 'a',
          name: 'Courant',
          kind: 'cash',
          deleted: false,
          pinned: false,
        ),
      ],
      transactions: [
        _row(
          '1',
          '2026-12-15',
          -1845,
        ).copyWith(payee: 'Monoprix', memo: 'Pain'),
        _row('2', '2026-12-02', 150000).copyWith(payee: 'ACME; SAS'),
      ],
    );
    for (final locale in AppLocalizations.supportedLocales) {
      l10n = lookupAppLocalizations(locale);
      final text = csvDocument([transactionsTable(data)]);
      final rows = splitCsv(
        decodeStatement(utf8.encode(text), StatementEncoding.utf8),
        detectSeparator(text),
      );
      final lines = readCsv(rows, guessCsv(rows, detectSeparator(text)));
      expect(
        [for (final l in lines) (l.date, l.amount, l.label, l.memo)],
        [
          ('2026-12-15', -1845, 'Monoprix', 'Pain'),
          ('2026-12-02', 150000, 'ACME; SAS', ''),
        ],
        reason: '$locale',
      );
    }
  });

  test('a French bank export is read from its column titles', () {
    final separator = detectSeparator(_bank);
    final rows = splitCsv(_bank, separator);
    final settings = guessCsv(rows, separator);
    expect(separator, ';');
    expect(settings.header, isTrue);
    expect(settings.columns, [
      CsvField.date,
      CsvField.label,
      CsvField.debit,
      CsvField.credit,
      CsvField.ignore,
    ]);
    expect(settings.dateOrder, DateOrder.dayFirst);
    expect(settings.decimalComma, isTrue);

    final lines = readCsv(rows, settings);
    expect(
      [for (final l in lines) (l.date, l.amount, l.label)],
      [
        ('2026-12-15', -1845, 'CB MONOPRIX TOULOUSE 15/12'),
        ('2026-12-09', 2150, 'VIR SEPA CPAM; HAUTE GARONNE'),
        (null, null, 'TOTAL DES OPERATIONS'),
        ('2026-11-28', 295000, 'VIR SEPA ACME SAS'),
      ],
    );
    expect(lines[2].readable, isFalse);
  });

  test('a single signed column, with points and American dates', () {
    const text = 'Date,Description,Amount\n12/15/2026,COFFEE,-4.50\n';
    final rows = splitCsv(text, detectSeparator(text));
    final settings = guessCsv(rows, ',');
    expect(settings.split, isFalse);
    expect(settings.dateOrder, DateOrder.monthFirst);
    expect(settings.decimalComma, isFalse);
    final line = readCsv(rows, settings).single;
    expect((line.date, line.amount), ('2026-12-15', -450));
    expect(readCsv(rows, settings.copyWith(invert: true)).single.amount, 450);
    expect(
      readCsv(
        rows,
        settings.copyWith(dateOrder: DateOrder.dayFirst),
      ).single.date,
      isNull,
    );
  });

  test('settings survive being saved as a preset', () {
    final settings = guessCsv(splitCsv(_bank, ';'), ';');
    final back = CsvSettings.fromJson(
      jsonDecode(jsonEncode(settings.toJson())) as Map<String, Object?>,
    );
    expect(back.toJson(), settings.toJson());
  });

  test('dates that do not exist are refused', () {
    expect(parseStatementDate('31/04/2026', DateOrder.dayFirst), isNull);
    expect(parseStatementDate('5.1.26', DateOrder.dayFirst), '2026-01-05');
    expect(parseStatementDate('2026-12-15', DateOrder.yearFirst), '2026-12-15');
  });

  test('a file that is not UTF-8 is read as ISO-8859-1', () {
    final bytes = Uint8List.fromList(latin1.encode('Libellé'));
    expect(detectEncoding(bytes), StatementEncoding.latin1);
    expect(decodeStatement(bytes, StatementEncoding.latin1), 'Libellé');
    final withMark = Uint8List.fromList(utf8.encode('\uFEFFDate'));
    expect(detectEncoding(withMark), StatementEncoding.utf8);
    expect(decodeStatement(withMark, StatementEncoding.utf8), 'Date');
  });

  test('OFX is read in SGML and in XML', () {
    const sgml = '''
OFXHEADER:100
<OFX><BANKTRANLIST>
<STMTTRN>
<TRNTYPE>DEBIT
<DTPOSTED>20261215120000[+1:CET]
<TRNAMT>-18.45
<FITID>1
<NAME>CB MONOPRIX
<MEMO>TOULOUSE &amp; CIE
</STMTTRN>
<STMTTRN><DTPOSTED>20261209<TRNAMT>21,50<MEMO>VIR SEPA CPAM</STMTTRN>
</BANKTRANLIST></OFX>
''';
    final lines = readOfx(sgml);
    expect(
      [for (final l in lines) (l.date, l.amount, l.label, l.memo)],
      [
        ('2026-12-15', -1845, 'CB MONOPRIX', 'TOULOUSE & CIE'),
        ('2026-12-09', 2150, 'VIR SEPA CPAM', ''),
      ],
    );
    const xml =
        '<STMTTRN><DTPOSTED>20261215</DTPOSTED><TRNAMT>-18.45</TRNAMT>'
        '<NAME>CB MONOPRIX</NAME></STMTTRN>';
    expect(readOfx(xml).single.amount, -1845);
    expect(readOfx(xml).single.label, 'CB MONOPRIX');
  });

  test('OFX keeps the bank\'s FITID as the line\'s reference', () {
    const ofx =
        '<STMTTRN><DTPOSTED>20261215<TRNAMT>-18.45<FITID> 2026121500042 '
        '<NAME>CB MONOPRIX</STMTTRN>'
        '<STMTTRN><DTPOSTED>20261215<TRNAMT>-1<NAME>FRAIS</STMTTRN>';
    expect(
      [for (final l in readOfx(ofx)) l.reference],
      ['2026121500042', null],
    );
  });

  test('a rule reads the label without its card prefix or date', () {
    expect(
      ruleTextOf('CB Carrefour City Toulouse 14/12'),
      'CARREFOUR CITY TOULOUSE',
    );
    expect(ruleTextOf('PRLV SEPA FREE MOBILE'), 'FREE MOBILE');
  });

  test('QIF dates need an order', () {
    const qif = '''
!Type:Bank
D12/15'26
T-1,234.56
PCOFFEE ROASTERS
MBeans
^
D12/09'26
T21.50
PCPAM
^
''';
    expect(guessDateOrder(qifDates(qif)), DateOrder.monthFirst);
    final lines = readQif(qif, DateOrder.monthFirst);
    expect(
      [for (final l in lines) (l.date, l.amount, l.label, l.memo)],
      [
        ('2026-12-15', -123456, 'COFFEE ROASTERS', 'Beans'),
        ('2026-12-09', 2150, 'CPAM', ''),
      ],
    );
    expect(readQif(qif, DateOrder.dayFirst).first.readable, isFalse);
  });

  test('the other separator may only group thousands', () {
    int? comma(String text) => parseStatementAmount(text, decimalComma: true);
    int? point(String text) => parseStatementAmount(text, decimalComma: false);
    expect(comma('1.234,56'), 123456);
    expect(comma('12.345.678'), 1234567800);
    expect(comma('-23,60'), -2360);
    expect(comma('23.60'), isNull);
    expect(comma('1.23,4'), isNull);
    expect(point('1,234.56'), 123456);
    expect(point('-23.60'), -2360);
    expect(point('23,60'), isNull);
    expect(point('12,34,567'), isNull);
  });

  test('a line without a date or an amount is blank, not misread', () {
    final rows = splitCsv(_bank, ';');
    final settings = guessCsv(rows, ';');
    final lines = readCsv(rows, settings);
    expect([for (final l in lines) l.misread], [false, false, false, false]);
    expect(lines[2].blank, isTrue);
    expect(lines.first.dateText, '15/12/2026');

    final point = readCsv(rows, settings.copyWith(decimalComma: false));
    expect([for (final l in point) l.misread], [true, true, false, true]);
    final american = readCsv(
      rows,
      settings.copyWith(dateOrder: DateOrder.monthFirst),
    );
    expect([for (final l in american) l.misread], [true, false, false, true]);

    expect(readQif('D\nT\nPTITLE\n^\n', DateOrder.dayFirst).single.blank, true);
    expect(readOfx('<STMTTRN><NAME>X</STMTTRN>').single.blank, isTrue);
    expect(
      readOfx('<STMTTRN><DTPOSTED>2026<TRNAMT>1</STMTTRN>').single.misread,
      isTrue,
    );
  });

  test('a line keeps its bank label as its payee', () {
    ImportRow row(String label) => ImportRow(
      StatementLine(date: '2026-12-15', amount: -1230, label: label),
      LineStatus.fresh,
    );
    expect(
      row('CB MONOPRIX TOULOUSE 15/12').payee,
      'CB MONOPRIX TOULOUSE 15/12',
    );
    expect(
      row('  VIR SEPA CPAM HAUTE GARONNE ').payee,
      'VIR SEPA CPAM HAUTE GARONNE',
    );
  });

  group('classifying lines', () {
    StatementLine line(String date, int amount, String label) =>
        StatementLine(date: date, amount: amount, label: label);

    test('imported, hand-entered and new lines are told apart', () {
      final rows = classifyLines(
        [
          line('2026-12-14', -2360, 'CB CARREFOUR'),
          line('2026-12-13', -480, 'CB BOULANGERIE'),
          line('2026-12-10', -4000, 'RETRAIT DAB'),
          const StatementLine(date: null, amount: null, label: 'TOTAL'),
        ],
        'a',
        [
          _row('imported', '2026-12-14', -2360, bankLabel: 'CB CARREFOUR'),
          _row('typed', '2026-12-11', -480),
          _row('elsewhere', '2026-12-10', -4000, account: 'b'),
          _row('gone', '2026-12-10', -4000, deleted: true),
        ],
      );
      expect(
        [for (final r in rows) r.status],
        [
          LineStatus.duplicate,
          LineStatus.match,
          LineStatus.fresh,
          LineStatus.unreadable,
        ],
      );
      expect(rows[1].entered?.id, 'typed');
    });

    test('a transaction answers for one line only', () {
      final rows = classifyLines(
        [
          line('2026-12-13', -480, 'CB BOULANGERIE'),
          line('2026-12-13', -480, 'CB BOULANGERIE'),
        ],
        'a',
        [_row('typed', '2026-12-13', -480)],
      );
      expect(
        [for (final r in rows) r.status],
        [LineStatus.match, LineStatus.fresh],
      );
    });

    test('a hand-entered transaction too far away is not a match', () {
      final rows = classifyLines(
        [line('2026-12-13', -480, 'CB BOULANGERIE')],
        'a',
        [_row('typed', '2026-12-01', -480)],
      );
      expect(rows.single.status, LineStatus.fresh);
    });

    test('a line read again after it confirmed a transaction is known', () {
      final rows = classifyLines(
        [
          line('2026-12-14', -480, 'CB BOULANGERIE 13/12'),
          line('2026-12-15', -480, 'CB BOULANGERIE 13/12'),
        ],
        'a',
        [_row('typed', '2026-12-13', -480, bankLabel: 'CB BOULANGERIE 13/12')],
      );
      // The second one is another payment with the same label.
      expect(
        [for (final r in rows) r.status],
        [LineStatus.duplicate, LineStatus.fresh],
      );
    });

    test('a rejected bank line stays out only when asked', () {
      final gone = [
        _row(
          'rejected',
          '2026-12-14',
          -2360,
          bankLabel: 'CB CARREFOUR',
          deleted: true,
        ),
      ];
      final lines = [line('2026-12-14', -2360, 'CB CARREFOUR')];
      expect(classifyLines(lines, 'a', gone).single.status, LineStatus.fresh);
      expect(
        classifyLines(lines, 'a', gone, rejectedStay: true).single.status,
        LineStatus.duplicate,
      );
    });
  });
}
