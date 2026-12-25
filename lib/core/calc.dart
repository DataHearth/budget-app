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

/// Cents typed as on a till: every digit pushes the amount one place to the
/// left, `1250` reading 12,50. Nine figures at most.
int typeCents(int cents, String key) {
  if (key == CalcKey.erase) return cents ~/ 10;
  var typed = cents;
  for (final digit in key.split('')) {
    typed = typed * 10 + int.parse(digit);
  }
  return typed > 999999999 ? cents : typed;
}

/// One line of an [AmountTape].
typedef TapeLine = ({bool minus, int cents});

/// An amount to change, typed from its cents. Digits write a new one over
/// [start]; plus and minus put a line of their own under what is there.
class AmountTape {
  const AmountTape(this.start, [this.lines = const []]);

  /// What the amount is as long as nothing is typed.
  final int start;

  /// Empty until something is typed.
  final List<TapeLine> lines;

  bool get touched => lines.isNotEmpty;

  int get total => touched
      ? lines.fold(0, (sum, l) => l.minus ? sum - l.cents : sum + l.cents)
      : start;

  /// [CalcKey.plus] or [CalcKey.minus] while a line is added to others.
  String? get operator => lines.length < 2
      ? null
      : lines.last.minus
      ? CalcKey.minus
      : CalcKey.plus;

  TapeLine get _first => (minus: start < 0, cents: start.abs());

  /// The tape once [key] is pressed: digits, [CalcKey.erase], or an
  /// operator, which replaces the one of a line still empty. Erasing an
  /// empty line drops it, down to [start].
  AmountTape press(String key) {
    if (key == CalcKey.plus || key == CalcKey.minus) {
      final empty = lines.length > 1 && lines.last.cents == 0;
      return AmountTape(start, [
        if (!touched) _first,
        ...empty ? lines.take(lines.length - 1) : lines,
        (minus: key == CalcKey.minus, cents: 0),
      ]);
    }
    if (key == CalcKey.erase) {
      final last = lines.lastOrNull ?? _first;
      final kept = lines.take(touched ? lines.length - 1 : 0);
      return AmountTape(start, [
        ...kept,
        if (last.cents != 0)
          (minus: last.minus, cents: typeCents(last.cents, key)),
      ]);
    }
    if (!touched) {
      return AmountTape(start, [(minus: false, cents: typeCents(0, key))]);
    }
    return AmountTape(start, [
      ...lines.take(lines.length - 1),
      (minus: lines.last.minus, cents: typeCents(lines.last.cents, key)),
    ]);
  }

  /// [cents] on a line of its own.
  AmountTape add(int cents) => AmountTape(start, [
    if (!touched) _first,
    for (final (i, line) in lines.indexed)
      if (i == 0 || line.cents != 0) line,
    (minus: cents < 0, cents: cents.abs()),
  ]);
}
