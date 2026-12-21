import 'dart:convert';
import 'dart:typed_data';

/// The kinds of file a bank exports. QFX is OFX under another name.
enum StatementFormat { csv, ofx, qfx, qif }

StatementFormat? formatOfFile(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return null;
  final extension = name.substring(dot + 1).toLowerCase();
  return StatementFormat.values.where((f) => f.name == extension).firstOrNull;
}

enum StatementEncoding { utf8, latin1 }

/// French banks still export ISO-8859-1; a file that is not valid UTF-8 is
/// one of those.
StatementEncoding detectEncoding(Uint8List bytes) {
  try {
    utf8.decode(bytes);
    return StatementEncoding.utf8;
  } on FormatException {
    return StatementEncoding.latin1;
  }
}

String decodeStatement(Uint8List bytes, StatementEncoding encoding) {
  final text = switch (encoding) {
    StatementEncoding.utf8 => utf8.decode(bytes, allowMalformed: true),
    StatementEncoding.latin1 => latin1.decode(bytes),
  };
  return text.startsWith('\uFEFF') ? text.substring(1) : text;
}

/// The order a file writes the parts of its dates in.
enum DateOrder { dayFirst, monthFirst, yearFirst }

/// One line of a statement. [date] and [amount] are null when the file's
/// text could not be read as one with the settings in use.
class StatementLine {
  const StatementLine({
    required this.date,
    required this.amount,
    required this.label,
    this.memo = '',
    this.dateText = '',
    this.blank = false,
    this.reference,
  });

  /// `YYYY-MM-DD`.
  final String? date;

  /// Integer cents; negative for money going out.
  final int? amount;

  /// The line as the bank wrote it.
  final String label;
  final String memo;

  /// The date as the file wrote it, to show how it was read.
  final String dateText;

  /// The file wrote neither a date nor an amount on the line: a title or a
  /// total, which no setting would read.
  final bool blank;

  /// The bank's identifier of the line, when the file or the bank gives one.
  final String? reference;

  bool get readable => date != null && amount != null;

  /// Holds a date or an amount that the settings in use could not read.
  bool get misread => !readable && !blank;
}

/// Reads a date written as three numbers in [order], whatever separates
/// them. Two-digit years are taken in the 2000s.
String? parseStatementDate(String text, DateOrder order) {
  final parts = RegExp(r'\d+').allMatches(text.trim()).map((m) => m[0]!);
  if (parts.length != 3) return null;
  final [a, b, c] = parts.map(int.parse).toList();
  var (year, month, day) = switch (order) {
    DateOrder.dayFirst => (c, b, a),
    DateOrder.monthFirst => (c, a, b),
    DateOrder.yearFirst => (a, b, c),
  };
  if (year < 100) year += 2000;
  if (year < 1900 || month < 1 || month > 12 || day < 1) return null;
  // DateTime rolls 31 April over to May instead of refusing it.
  if (DateTime(year, month, day).month != month) return null;
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// The order that reads the most of [dates], preferring the French one.
DateOrder guessDateOrder(Iterable<String> dates) {
  var best = DateOrder.dayFirst;
  var bestCount = -1;
  for (final order in DateOrder.values) {
    final count = dates
        .where((d) => parseStatementDate(d, order) != null)
        .length;
    if (count > bestCount) {
      best = order;
      bestCount = count;
    }
  }
  return best;
}

/// Reads an amount whose decimal separator is known. The other separator
/// may only group thousands: with the wrong convention, `23,60` and `23.60`
/// are refused rather than read as 2 360.
int? parseStatementAmount(String text, {required bool decimalComma}) {
  var digits = text.replaceAll(RegExp(r'[\s\u00A0\u202F€$£+]'), '');
  final negative = digits.startsWith('-') || digits.startsWith('\u2212');
  if (negative) digits = digits.substring(1);
  final (point, group) = decimalComma ? (',', '.') : ('.', ',');
  final decimal = digits.indexOf(point);
  final whole = decimal < 0 ? digits : digits.substring(0, decimal);
  if (whole.contains(group) &&
      !RegExp('^\\d{1,3}(${RegExp.escape(group)}\\d{3})+\$').hasMatch(whole)) {
    return null;
  }
  digits = digits.replaceAll(group, '').replaceAll(point, '.');
  if (!RegExp(r'^(\d+\.?\d*|\.\d+)$').hasMatch(digits)) return null;
  final cents = (double.parse(digits) * 100).round();
  return negative ? -cents : cents;
}

/// Reads an amount from a format that does not say which separator it uses:
/// the last comma or point is the decimal one when one or two digits follow.
int? _looseAmount(String text) {
  final last = text.lastIndexOf(RegExp(r'[.,]'));
  final decimalComma =
      last >= 0 && text[last] == ',' && text.length - last - 1 <= 2;
  return parseStatementAmount(text, decimalComma: decimalComma);
}

enum CsvField { date, label, amount, debit, credit, memo, ignore }

class CsvSettings {
  const CsvSettings({
    required this.separator,
    required this.header,
    required this.columns,
    required this.dateOrder,
    required this.decimalComma,
    this.invert = false,
  });

  factory CsvSettings.fromJson(Map<String, Object?> json) => CsvSettings(
    separator: json['separator'] as String,
    header: json['header'] as bool,
    columns: [
      for (final name in json['columns'] as List)
        CsvField.values.byName(name as String),
    ],
    dateOrder: DateOrder.values.byName(json['dateOrder'] as String),
    decimalComma: json['decimalComma'] as bool,
    invert: json['invert'] as bool,
  );

  final String separator;

  /// The first row names the columns and holds no transaction.
  final bool header;

  /// What each column of the file holds, in the file's order.
  final List<CsvField> columns;
  final DateOrder dateOrder;
  final bool decimalComma;

  /// For banks that write spending as positive amounts.
  final bool invert;

  bool has(CsvField field) => columns.contains(field);

  /// Debit and credit in two columns, as opposed to one signed amount.
  bool get split => !has(CsvField.amount);

  CsvSettings copyWith({
    String? separator,
    bool? header,
    List<CsvField>? columns,
    DateOrder? dateOrder,
    bool? decimalComma,
    bool? invert,
  }) => CsvSettings(
    separator: separator ?? this.separator,
    header: header ?? this.header,
    columns: columns ?? this.columns,
    dateOrder: dateOrder ?? this.dateOrder,
    decimalComma: decimalComma ?? this.decimalComma,
    invert: invert ?? this.invert,
  );

  Map<String, Object?> toJson() => {
    'separator': separator,
    'header': header,
    'columns': [for (final c in columns) c.name],
    'dateOrder': dateOrder.name,
    'decimalComma': decimalComma,
    'invert': invert,
  };
}

const csvSeparators = [';', ',', '\t'];

/// The separator that cuts the first lines of [text] into the most columns.
String detectSeparator(String text) {
  final head = const LineSplitter().convert(text).take(5).join('\n');
  var best = csvSeparators.first;
  var bestCount = 0;
  for (final separator in csvSeparators) {
    final count = separator.allMatches(head).length;
    if (count > bestCount) {
      best = separator;
      bestCount = count;
    }
  }
  return best;
}

/// Cuts [text] into rows of cells. A quoted cell may hold the separator, a
/// line break, or a quote written twice. Empty lines are dropped.
List<List<String>> splitCsv(String text, String separator) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString().trim());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.isNotEmpty)) rows.add(row);
    row = [];
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (quoted) {
      if (char != '"') {
        cell.write(char);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (char == '"') {
      quoted = true;
    } else if (char == separator) {
      endCell();
    } else if (char == '\n') {
      endRow();
    } else if (char != '\r') {
      cell.write(char);
    }
  }
  endRow();
  return rows;
}

String _plain(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[éèê]'), 'e')
    .replaceAll(RegExp('[^a-z ]'), '');

CsvField _fieldNamed(String title) {
  final name = _plain(title);
  bool any(List<String> words) => words.any(name.contains);
  if (any(['date'])) return CsvField.date;
  if (any(['debit'])) return CsvField.debit;
  if (any(['credit'])) return CsvField.credit;
  if (any(['montant', 'amount'])) return CsvField.amount;
  if (any(['libelle', 'label', 'description', 'tiers', 'payee'])) {
    return CsvField.label;
  }
  if (any(['note', 'memo', 'detail'])) return CsvField.memo;
  return CsvField.ignore;
}

/// A first reading of [rows], from the titles of the columns when the file
/// has any.
CsvSettings guessCsv(List<List<String>> rows, String separator) {
  final width = rows.fold(0, (w, r) => r.length > w ? r.length : w);
  final first = rows.isEmpty ? const <String>[] : rows.first;
  final columns = <CsvField>[];
  for (var i = 0; i < width; i++) {
    final field = i < first.length ? _fieldNamed(first[i]) : CsvField.ignore;
    // A second « date » is the value date, a second « libellé » a detail.
    columns.add(columns.contains(field) ? CsvField.ignore : field);
  }
  final header = columns.any((c) => c != CsvField.ignore);
  if (!header) {
    for (final (i, field) in const [
      CsvField.date,
      CsvField.label,
      CsvField.amount,
    ].indexed) {
      if (i < width) columns[i] = field;
    }
  }
  final body = header ? rows.skip(1) : rows;
  String? cellOf(List<String> row, CsvField field) {
    final i = columns.indexOf(field);
    return i >= 0 && i < row.length ? row[i] : null;
  }

  final amounts = [
    for (final row in body)
      for (final field in const [
        CsvField.amount,
        CsvField.debit,
        CsvField.credit,
      ])
        cellOf(row, field) ?? '',
  ];
  return CsvSettings(
    separator: separator,
    header: header,
    columns: columns,
    dateOrder: guessDateOrder([
      for (final row in body) cellOf(row, CsvField.date) ?? '',
    ]),
    // A point followed by two digits at the end is the only sign of the
    // other convention; `1.234,56` and `23,60` both stay with the comma.
    decimalComma: !amounts.any(
      (a) => RegExp(r'\.\d{1,2}$').hasMatch(a) && !a.contains(','),
    ),
  );
}

List<StatementLine> readCsv(List<List<String>> rows, CsvSettings settings) {
  String cellOf(List<String> row, CsvField field) {
    final i = settings.columns.indexOf(field);
    return i >= 0 && i < row.length ? row[i] : '';
  }

  int? amountOf(List<String> row) {
    int? read(CsvField field) => parseStatementAmount(
      cellOf(row, field),
      decimalComma: settings.decimalComma,
    );
    if (!settings.split) return read(CsvField.amount);
    final debit = read(CsvField.debit);
    final credit = read(CsvField.credit);
    if (debit != null && debit != 0) return -debit.abs();
    if (credit != null) return credit.abs();
    return debit;
  }

  return [
    for (final row in settings.header ? rows.skip(1) : rows)
      () {
        final amount = amountOf(row);
        final date = cellOf(row, CsvField.date);
        return StatementLine(
          date: parseStatementDate(date, settings.dateOrder),
          amount: amount == null || !settings.invert ? amount : -amount,
          label: cellOf(row, CsvField.label),
          memo: cellOf(row, CsvField.memo),
          dateText: date,
          blank:
              date.isEmpty &&
              [
                CsvField.amount,
                CsvField.debit,
                CsvField.credit,
              ].every((f) => cellOf(row, f).isEmpty),
        );
      }(),
  ];
}

String _unescape(String text) => text
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&apos;', "'")
    .replaceAll('&quot;', '"')
    .trim();

/// Reads the transactions of an OFX or QFX file, in either of its two
/// spellings: SGML, where a value ends with the line, and XML.
List<StatementLine> readOfx(String text) {
  String? tag(String block, String name) {
    final found = RegExp(
      '<$name>([^<\\r\\n]*)',
      caseSensitive: false,
    ).firstMatch(block);
    return found == null ? null : _unescape(found[1]!);
  }

  final blocks = text.split(RegExp('<STMTTRN>', caseSensitive: false)).skip(1);
  return [
    for (final block in blocks)
      () {
        final posted = tag(block, 'DTPOSTED') ?? '';
        final name = tag(block, 'NAME') ?? '';
        final memo = tag(block, 'MEMO') ?? '';
        final amount = tag(block, 'TRNAMT') ?? '';
        final fitid = tag(block, 'FITID')?.trim() ?? '';
        return StatementLine(
          date: posted.length < 8
              ? null
              : parseStatementDate(
                  '${posted.substring(0, 4)}-${posted.substring(4, 6)}-'
                  '${posted.substring(6, 8)}',
                  DateOrder.yearFirst,
                ),
          amount: _looseAmount(amount),
          label: name.isEmpty ? memo : name,
          memo: name.isEmpty ? '' : memo,
          dateText: posted,
          blank: posted.isEmpty && amount.isEmpty,
          reference: fitid.isEmpty ? null : fitid,
        );
      }(),
  ];
}

class _QifRecord {
  String date = '';
  String amount = '';
  String payee = '';
  String memo = '';

  bool get isEmpty => date.isEmpty && amount.isEmpty && payee.isEmpty;
}

List<_QifRecord> _qifRecords(String text) {
  final records = <_QifRecord>[];
  var record = _QifRecord();
  for (final raw in const LineSplitter().convert(text)) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('!')) continue;
    final value = line.substring(1).trim();
    switch (line[0]) {
      case 'D':
        record.date = value;
      case 'T' || 'U':
        record.amount = value;
      case 'P':
        record.payee = value;
      case 'M':
        record.memo = value;
      case '^':
        if (!record.isEmpty) records.add(record);
        record = _QifRecord();
    }
  }
  if (!record.isEmpty) records.add(record);
  return records;
}

/// The dates of a QIF file as written, to guess their order from.
List<String> qifDates(String text) => [
  for (final r in _qifRecords(text)) r.date,
];

List<StatementLine> readQif(String text, DateOrder order) => [
  for (final r in _qifRecords(text))
    StatementLine(
      date: parseStatementDate(r.date, order),
      amount: _looseAmount(r.amount),
      label: r.payee.isEmpty ? r.memo : r.payee,
      memo: r.payee.isEmpty ? '' : r.memo,
      dateText: r.date,
      blank: r.date.isEmpty && r.amount.isEmpty,
    ),
];

const _labelPrefixes = [
  'PAIEMENT PAR CARTE',
  'PAIEMENT CB',
  'ACHAT CB',
  'CARTE',
  'CB',
  'PRLV SEPA',
  'PRELEVEMENT SEPA',
  'PRELEVEMENT',
  'PRLV',
  'VIR INST',
  'VIR SEPA',
  'VIREMENT SEPA',
  'VIREMENT',
  'VIR',
];

/// A bank line without the bank's prefix and the date of the card payment.
String _labelCore(String label) {
  var text = label.trim().replaceAll(RegExp(r'\s+'), ' ');
  final upper = text.toUpperCase();
  for (final prefix in _labelPrefixes) {
    if (upper.startsWith('$prefix ')) {
      text = text.substring(prefix.length + 1);
      break;
    }
  }
  return text.replaceAll(RegExp(r'\s+\d{2}/\d{2}(/\d{2,4})?$'), '');
}

/// The text a rule looks for in the next lines of the same payee: [label]
/// without what changes from one payment to the next.
String ruleTextOf(String label) => _labelCore(label).toUpperCase();

/// A name to show for a bank line: without the bank's prefix and the date
/// of the card payment, and no longer in capitals.
String payeeOf(String label) {
  final text = _labelCore(label);
  if (text != text.toUpperCase()) return text;
  final words = text.split(' ');
  // A lone short word in capitals is an acronym: EDF, SNCF, MAIF.
  if (words.length == 1 && text.length <= 4) return text;
  return [
    for (final (i, word) in words.indexed)
      if (i > 0 && _smallWords.contains(word.toLowerCase()))
        word.toLowerCase()
      else if (word.isEmpty)
        word
      else
        '${word[0]}${word.substring(1).toLowerCase()}',
  ].join(' ');
}

const _smallWords = {'de', 'du', 'des', 'la', 'le', 'les', 'et', 'au', 'aux'};
