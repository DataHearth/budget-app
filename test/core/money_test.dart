import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/core/money.dart';

void main() {
  test('groups thousands and keeps two decimals', () {
    expect(formatCents(295000), '2\u202F950,00\u00A0€');
    expect(formatCents(123456789), '1\u202F234\u202F567,89\u00A0€');
    expect(formatCents(5), '0,05\u00A0€');
    expect(formatCents(0), '0,00\u00A0€');
  });

  test('uses a true minus sign for negative amounts', () {
    expect(formatCents(-22760), '\u2212227,60\u00A0€');
  });

  test('plus only marks strictly positive amounts', () {
    expect(formatCents(18400, plus: true), '+184,00\u00A0€');
    expect(formatCents(0, plus: true), '0,00\u00A0€');
  });

  test('bare drops the currency', () {
    expect(formatCents(72000, bare: true), '720,00');
  });

  test('an entry field starts without the narrow space', () {
    expect(entryCents(295000), '2950,00');
    expect(entryCents(-123456789), '\u22121234567,89');
    expect(parseSignedCents(entryCents(-123456789)), -123456789);
  });

  test('parses typed amounts into cents', () {
    expect(parseCents('12'), 1200);
    expect(parseCents('12,5'), 1250);
    expect(parseCents('1 234.56'), 123456);
    expect(parseCents('0,29'), 29);
    expect(parseCents(',5'), 50);
    expect(parseCents(''), isNull);
    expect(parseCents('12,5,1'), isNull);
    expect(parseCents('abc'), isNull);
  });

  test('a typed amount may be below zero', () {
    expect(parseSignedCents('-12,5'), -1250);
    expect(parseSignedCents('\u22121 234,56'), -123456);
    expect(parseSignedCents(' 7 '), 700);
    expect(parseSignedCents('-'), isNull);
  });

  test('whole euros round to the nearest euro', () {
    expect(formatEuros(143872), '1\u202F439\u00A0€');
    expect(formatEuros(-6449), '\u221264\u00A0€');
    expect(formatEuros(50), '1\u00A0€');
    expect(formatEuros(0), '0\u00A0€');
  });

  test('spreadsheet amounts carry a comma and a plain minus', () {
    expect(csvCents(123456), '1234,56');
    expect(csvCents(-5), '-0,05');
    expect(csvCents(0), '0,00');
  });

  group('in another format', () {
    tearDown(() => moneyFormat = defaultMoneyFormat);

    test('amounts follow the currency and the number style', () {
      moneyFormat = (currency: Currency.chf, style: NumberStyle.german);
      expect(formatCents(-123456), '\u22121.234,56\u00A0CHF');
      moneyFormat = (currency: Currency.usd, style: NumberStyle.english);
      expect(
        formatCents(123456789, plus: true),
        r'+1,234,567.89'
        '\u00A0\$',
      );
      expect(formatEuros(143872), '1,439\u00A0\$');
      moneyFormat = (currency: Currency.gbp, style: NumberStyle.french);
      expect(formatCents(5), '0,05\u00A0£');
    });

    test('typed amounts are read whatever the grouping', () {
      expect(parseCents('1.234,56'), 123456);
      expect(parseCents('1,234.56'), 123456);
      expect(parseCents('12,50 CHF'), 1250);
      expect(parseCents(r'$12.5'), 1250);
    });

    test('a lone separator is the grouping only in the style using it', () {
      expect(parseCents('1.234'), 123);
      expect(parseCents('1,234'), 123);
      moneyFormat = (currency: Currency.eur, style: NumberStyle.german);
      expect(parseCents('1.234'), 123400);
      expect(parseCents('12.345.678'), 1234567800);
      expect(parseCents('12.5'), 1250);
      expect(parseCents('1,234'), 123);
      moneyFormat = (currency: Currency.usd, style: NumberStyle.english);
      expect(parseCents('1,234'), 123400);
      expect(parseCents('12,50'), 1250);
      expect(parseCents('1.234'), 123);
    });
  });
}
