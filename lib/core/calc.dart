import 'money.dart';

/// The keypad keys that are not a digit.
abstract final class CalcKey {
  static const erase = 'erase';
  static const plus = '+';
  static const minus = '-';
  static const doubleZero = '00';
}

/// An amount typed on a keypad, digit by digit, possibly as a chain of
/// additions and subtractions: `12,50 + 3` keeps 12,50 in [base] and `3` in
/// [text] until it is [resolve]d.
class AmountEntry {
  const AmountEntry({this.text = '', this.base = 0, this.operator});

  /// [cents] written out, ready to be typed over.
  factory AmountEntry.of(int cents) => AmountEntry(
    text: cents == 0
        ? ''
        : formatCents(
            cents.abs(),
            bare: true,
          ).replaceAll(moneyFormat.style.thousands, ''),
  );

  /// What is being typed: digits, and the decimal separator of
  /// [moneyFormat].
  final String text;

  /// The total before [operator], in cents.
  final int base;

  /// [CalcKey.plus] or [CalcKey.minus] while a calculation is under way.
  final String? operator;

  /// What [text] reads, in cents.
  int get typed => parseCents(text) ?? 0;

  /// What the calculation comes to; never below zero, the sign of an amount
  /// being its kind.
  int get total => switch (operator) {
    CalcKey.plus => base + typed,
    CalcKey.minus => base - typed < 0 ? 0 : base - typed,
    _ => typed,
  };

  /// The entry once [key] is pressed: a digit, [CalcKey.doubleZero], the
  /// decimal separator, [CalcKey.erase], or an operator, which starts a new
  /// term from the total so far. Two decimals and seven figures at most.
  AmountEntry press(String key) {
    if (key == CalcKey.plus || key == CalcKey.minus) {
      return AmountEntry(base: total, operator: key);
    }
    return AmountEntry(text: type(text, key), base: base, operator: operator);
  }

  /// The calculation replaced by its result.
  AmountEntry resolve() => operator == null ? this : AmountEntry.of(total);

  /// What [entry] becomes once [key] is pressed, operators aside.
  static String type(String entry, String key) {
    final decimal = moneyFormat.style.decimal;
    if (key == CalcKey.erase) {
      return entry.isEmpty ? entry : entry.substring(0, entry.length - 1);
    }
    if (key == decimal) {
      return entry.contains(decimal)
          ? entry
          : '${entry.isEmpty ? '0' : entry}$decimal';
    }
    final at = entry.indexOf(decimal);
    if (at >= 0) {
      return entry.length - at - 1 + key.length > 2 ? entry : '$entry$key';
    }
    if (entry.isEmpty || entry == '0') {
      return key == CalcKey.doubleZero ? '0' : key;
    }
    return entry.length + key.length > 7 ? entry : '$entry$key';
  }
}
