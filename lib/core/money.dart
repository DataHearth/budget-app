const _thousands = '\u202F';
const _minus = '\u2212';
const _beforeCurrency = '\u00A0';

/// Formats an amount in integer cents the French way: `1 234,56 €`.
///
/// [plus] prefixes positive amounts with `+`; [bare] drops the currency.
String formatCents(int cents, {bool plus = false, bool bare = false}) {
  final abs = cents.abs();
  final units = (abs ~/ 100).toString();
  final grouped = StringBuffer();
  for (var i = 0; i < units.length; i++) {
    if (i > 0 && (units.length - i) % 3 == 0) grouped.write(_thousands);
    grouped.write(units[i]);
  }
  final fraction = (abs % 100).toString().padLeft(2, '0');
  final sign = cents < 0
      ? _minus
      : plus && cents > 0
      ? '+'
      : '';
  final currency = bare ? '' : '$_beforeCurrency€';
  return '$sign$grouped,$fraction$currency';
}

/// Reads what a user typed as an amount (`12`, `12,5`, `1 234.56`) into
/// cents. Returns null when it is not a number.
int? parseCents(String input) {
  final text = input
      .replaceAll(RegExp(r'[\s\u00A0\u202F€]'), '')
      .replaceAll(',', '.');
  if (!RegExp(r'^\d*\.?\d*$').hasMatch(text) || !text.contains(RegExp(r'\d'))) {
    return null;
  }
  return (double.parse(text) * 100).round();
}

/// An amount rounded to whole euros: `1 234 €`.
String formatEuros(int cents) {
  final euros = (cents / 100).round() * 100;
  final text = formatCents(euros);
  return text.replaceFirst(',00', '');
}

/// An amount as a spreadsheet reads it in French: `-1234,56`, without
/// grouping or currency.
String csvCents(int cents) {
  final abs = cents.abs();
  final fraction = (abs % 100).toString().padLeft(2, '0');
  return '${cents < 0 ? '-' : ''}${abs ~/ 100},$fraction';
}
