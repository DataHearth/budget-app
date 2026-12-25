import 'money.dart';

/// The keypad keys that are not a digit.
abstract final class CalcKey {
  static const erase = 'erase';
  static const plus = '+';
  static const minus = '-';
  static const doubleZero = '00';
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
  /// empty line drops it, but for the first.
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
      return AmountTape(start, [
        ...lines.take(touched ? lines.length - 1 : 0),
        if (last.cents != 0 || lines.length < 2)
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

/// What [input] comes to, in cents: an amount, or a calculation such as
/// `380 + 20` or `45*2`. One that starts with an operator goes on from [from],
/// except that a minus over an amount below zero is its sign. Nothing at all
/// is zero; null when it cannot be read.
int? calculate(String input, int from) {
  final text = input
      .replaceAll(RegExp(r'\s'), '')
      .replaceAll('−', '-')
      .replaceAll(RegExp('[×x]'), '*')
      .replaceAll(RegExp('[÷:]'), '/');
  if (text.isEmpty) return 0;
  final tokens = RegExp(r'[+\-*/]|[^+\-*/]+')
      .allMatches(text)
      .map((m) => m[0]!)
      .toList();
  var sum = 0.0;
  double term;
  var at = 0;
  if ('+-*/'.contains(tokens.first)) {
    term = tokens.first == '-' && from < 0 ? 0 : from.toDouble();
  } else {
    final first = parseCents(tokens.first);
    if (first == null) return null;
    term = first.toDouble();
    at = 1;
  }
  for (; at < tokens.length; at += 2) {
    final typed = at + 1 < tokens.length ? parseCents(tokens[at + 1]) : null;
    if (typed == null) return null;
    switch (tokens[at]) {
      case '+' || '-':
        sum += term;
        term = (tokens[at] == '-' ? -typed : typed).toDouble();
      case '*':
        term = term * typed / 100;
      default:
        if (typed == 0) return null;
        term = term * 100 / typed;
    }
  }
  final total = (sum + term).round();
  return total.abs() > 999999999 ? null : total;
}
