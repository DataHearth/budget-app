import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/import/zip.dart';

const _dir = 'test/import/fixtures/ynab';

Uint8List _read(String name) => File('$_dir/$name').readAsBytesSync();

void main() {
  test('deflated entries are inflated, folders left out', () {
    final entries = readZip(_read('accents.zip'));
    expect(entries.single.name, 'Dépenses/Relevé.txt');
    expect(utf8.decode(entries.single.bytes), 'Café crème\n' * 40);
  });

  test('stored entries come out as they are', () {
    final bytes = _read('YNAB Export - Household as of 2026-12-20 0915.zip');
    expect(isZip(bytes), isTrue);
    final entries = readZip(bytes);
    expect(entries.map((e) => e.name), [
      'YNAB Export - Household as of 2026-12-20 0915 - Plan.csv',
      'YNAB Export - Household as of 2026-12-20 0915 - Register.csv',
    ]);
    expect(
      utf8.decode(entries.first.bytes),
      startsWith('"Month","Category Group/Category"'),
    );
  });

  test('what is not an archive, or is cut short, is refused', () {
    final text = Uint8List.fromList(utf8.encode('"Account","Flag"\n'));
    expect(isZip(text), isFalse);
    expect(() => readZip(text), throwsFormatException);
    final zip = _read('accents.zip');
    expect(
      () => readZip(Uint8List.sublistView(zip, 0, zip.length - 30)),
      throwsFormatException,
    );
  });

  test('a damaged directory or damaged data is refused', () {
    final zip = _read('accents.zip');
    final data = ByteData.sublistView(zip);
    var end = zip.length - 22;
    while (data.getUint32(end, Endian.little) != 0x06054B50) {
      end--;
    }
    final directory = data.getUint32(end + 16, Endian.little);

    final longName = Uint8List.fromList(zip);
    ByteData.sublistView(longName)
        .setUint16(directory + 28, 0xFFFF, Endian.little);
    expect(() => readZip(longName), throwsFormatException);

    final garbled = Uint8List.fromList(zip);
    final local = data.getUint32(directory + 42, Endian.little);
    final start =
        local +
        30 +
        data.getUint16(local + 26, Endian.little) +
        data.getUint16(local + 28, Endian.little);
    garbled.fillRange(start, start + 8, 0xFF);
    expect(() => readZip(garbled), throwsFormatException);
  });
}
