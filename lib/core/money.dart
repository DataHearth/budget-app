const _minus = '\u2212';
const _beforeCurrency = '\u00A0';

/// The currencies a budget can be kept in. Amounts are written after the
/// figures, as French does for all of them.
enum Currency {
  eur('€'),
  chf('CHF'),
  gbp('£'),
  usd(r'$');

  const Currency(this.symbol);

  final String symbol;
}

/// How figures are grouped and where the decimals start.
enum NumberStyle {
  /// `1 234,56`.
  french('\u202F', ','),

  /// `1.234,56`.
  german('.', ','),

  /// `1,234.56`.
  english(',', '.');

  const NumberStyle(this.thousands, this.decimal);

  final String thousands;
  final String decimal;
}

typedef MoneyFormat = ({Currency currency, NumberStyle style});

const defaultMoneyFormat = (currency: Currency.eur, style: NumberStyle.french);

/// The format of every amount the app writes. Set from the budget's
/// settings when they load or change.
MoneyFormat moneyFormat = defaultMoneyFormat;

/// Formats an amount in integer cents in [format], [moneyFormat] by
/// default: `1 234,56 €`.
///
/// [plus] prefixes positive amounts with `+`; [bare] drops the currency.
String formatCents(
  int cents, {
  bool plus = false,
  bool bare = false,
  MoneyFormat? format,
}) => _format(
  cents,
  plus: plus,
  bare: bare,
  decimals: true,
  format: format ?? moneyFormat,
);

String _format(
  int cents, {
  required bool plus,
  required bool bare,
  required bool decimals,
  required MoneyFormat format,
}) {
  final style = format.style;
  final abs = cents.abs();
  final units = (abs ~/ 100).toString();
  final grouped = StringBuffer();
  for (var i = 0; i < units.length; i++) {
    if (i > 0 && (units.length - i) % 3 == 0) grouped.write(style.thousands);
    grouped.write(units[i]);
  }
  final fraction = decimals
      ? '${style.decimal}${(abs % 100).toString().padLeft(2, '0')}'
      : '';
  final sign = cents < 0
      ? _minus
      : plus && cents > 0
      ? '+'
      : '';
  final currency = bare ? '' : '$_beforeCurrency${format.currency.symbol}';
  return '$sign$grouped$fraction$currency';
}

/// An amount as an entry field starts with: `1234,56`, without the narrow
/// space between thousands, which the monospace font of amounts would draw
/// a digit wide and which nobody types.
String entryCents(int cents) =>
    formatCents(cents, bare: true).replaceAll(NumberStyle.french.thousands, '');

/// Reads what a user typed as an amount (`12`, `12,5`, `1 234.56`,
/// `1.234,56`) into cents. With both a comma and a point, the last one
/// starts the decimals. A lone separator starts them too, unless it is the
/// grouping of [moneyFormat] followed by groups of three digits: `1.234`
/// reads 1234 in the German style. Returns null when it is not a number.
int? parseCents(String input) {
  var text = input.replaceAll(RegExp(r'[\s\u00A0\u202F€£$]|CHF'), '');
  final comma = text.lastIndexOf(',');
  final point = text.lastIndexOf('.');
  if (comma >= 0 && point >= 0) {
    final grouping = comma > point ? '.' : ',';
    text = text.replaceAll(grouping, '');
  } else {
    final grouping = RegExp.escape(moneyFormat.style.thousands);
    if (RegExp('^\\d{1,3}($grouping\\d{3})+\$').hasMatch(text)) {
      text = text.replaceAll(moneyFormat.style.thousands, '');
    }
  }
  text = text.replaceAll(',', '.');
  if (!RegExp(r'^\d*\.?\d*$').hasMatch(text) || !text.contains(RegExp(r'\d'))) {
    return null;
  }
  return (double.parse(text) * 100).round();
}

/// Like [parseCents], with a leading minus for an amount below zero.
int? parseSignedCents(String input) {
  final text = input.trim().replaceAll(_minus, '-');
  final negative = text.startsWith('-');
  final cents = parseCents(negative ? text.substring(1) : text);
  if (cents == null) return null;
  return negative ? -cents : cents;
}

/// An amount rounded to whole units: `1 234 €`.
String formatEuros(int cents) {
  final euros = (cents / 100).round() * 100;
  return _format(
    euros,
    plus: false,
    bare: false,
    decimals: false,
    format: moneyFormat,
  );
}

/// An amount as a spreadsheet reads it in French: `-1234,56`, without
/// grouping or currency.
String csvCents(int cents) {
  final abs = cents.abs();
  final fraction = (abs % 100).toString().padLeft(2, '0');
  return '${cents < 0 ? '-' : ''}${abs ~/ 100},$fraction';
}
