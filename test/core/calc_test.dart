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
}
