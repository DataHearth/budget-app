import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/core/calc.dart';

AmountEntry _press(String keys, [AmountEntry from = const AmountEntry()]) {
  var entry = from;
  for (final key in keys.split(' ')) {
    entry = entry.press(key);
  }
  return entry;
}

void main() {
  test('digits make an amount with two decimals at most', () {
    expect(_press('1 2 , 3 4').total, 1234);
    expect(_press('1 2 , 3 4 5').text, '12,34');
    expect(_press(', 5').text, '0,5');
    expect(_press(', 5').total, 50);
    expect(_press('4 00').total, 40000);
    expect(_press('00').text, '0');
    expect(_press('0 7').text, '7');
    expect(_press('1 , ,').text, '1,');
  });

  test('seven figures at most before the decimal separator', () {
    expect(_press('1 2 3 4 5 6 7 8').text, '1234567');
    expect(_press('1 2 3 4 5 6 00').text, '123456');
  });

  test('erase takes back the last character', () {
    expect(_press('1 2 , 5 erase').text, '12,');
    expect(_press('erase').text, '');
  });

  test('plus and minus chain a calculation until it is resolved', () {
    final sum = _press('1 2 , 5 0 + 3');
    expect(sum.base, 1250);
    expect(sum.operator, CalcKey.plus);
    expect(sum.text, '3');
    expect(sum.total, 1550);

    final chained = _press('- 5', sum);
    expect(chained.base, 1550);
    expect(chained.total, 1050);

    final resolved = chained.resolve();
    expect(resolved.operator, isNull);
    expect(resolved.text, '10,50');
    expect(resolved.total, 1050);
  });

  test('a subtraction never goes below zero', () {
    expect(_press('5 - 8').total, 0);
  });

  test('an amount written out can be typed over', () {
    final entry = AmountEntry.of(123456);
    expect(entry.text, '1234,56');
    expect(_press('erase erase 9', entry).total, 123490);
    expect(AmountEntry.of(0).text, '');
    expect(AmountEntry.of(-500).total, 500);
  });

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

    test('erase drops the last digit, then goes back to the start', () {
      expect(press('1 2 5 0 erase').total, 125);
      expect(press('erase').total, 3800);
      final back = press('1 erase erase');
      expect(back.touched, isFalse);
      expect(back.total, 38000);
    });
  });
}
