import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/core/calc.dart';

void main() {
  group('a tape', () {
    AmountTape press(String keys, {int start = 38000}) =>
        keys.split(' ').fold(AmountTape(start), (tape, key) => tape.press(key));

    test('takes digits from the cents, over what was there', () {
      expect(const AmountTape(38000).total, 38000);
      expect(press('1').total, 1);
      expect(press('1 2 5 0').total, 1250);
      expect(press('5 00').total, 500);
      expect(press('0').total, 0);
      expect(press('0').touched, isTrue);
      expect(press('9 9 9 9 9 9 9 9 9 9').total, 999999999);
    });

    test('adds and takes away on lines of their own', () {
      final sum = press('+ 2 0 00');
      expect(sum.lines, [
        (minus: false, cents: 38000),
        (minus: false, cents: 2000),
      ]);
      expect(sum.total, 40000);
      expect(press('1 0 00 - 2 5 0 + 1 00').total, 850);
      expect(press('- 1 00', start: -500).total, -600);
      expect(const AmountTape(1000).add(250).add(-50).total, 1200);
    });

    test('an operator pressed by mistake is replaced, or erased', () {
      final minus = press('+ -');
      expect(minus.operator, CalcKey.minus);
      expect(minus.lines, hasLength(2));
      expect(press('+ erase').lines, hasLength(1));
      expect(press('+ erase').total, 38000);
    });

    test('erase drops the last digit, and stops at zero', () {
      expect(press('1 2 5 0 erase').total, 125);
      expect(press('erase').total, 3800);
      expect(press('1 erase erase erase').total, 0);
      expect(press('1 + 2 erase erase erase').total, 0);
    });
  });
}
