import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/ui/stats/stats_export.dart';

void main() {
  test('tables follow one another, a blank line between two', () {
    final csv = csvDocument([
      (
        title: 'Répartition',
        header: ['Catégorie', 'Montant'],
        rows: [
          ['Loyer', '720,00'],
          ['Courses', '-12,50'],
        ],
      ),
      (title: 'Habitudes', header: ['Jour'], rows: []),
    ]);
    expect(
      csv,
      '\uFEFFRépartition\r\n'
      'Catégorie;Montant\r\n'
      'Loyer;720,00\r\n'
      'Courses;-12,50\r\n'
      '\r\n'
      'Habitudes\r\n'
      'Jour\r\n',
    );
  });

  test('a field holding a separator, a quote or a line break is quoted', () {
    final csv = csvDocument([
      (
        title: 'T',
        header: ['a'],
        rows: [
          ['Dupont; fils', 'dit "le grand"', 'deux\nlignes', 'simple'],
        ],
      ),
    ]);
    expect(
      csv.split('\r\n')[2],
      '"Dupont; fils";"dit ""le grand""";"deux\nlignes";simple',
    );
  });

  test('the file is written in UTF-8 with its byte order mark', () async {
    final dir = await Directory.systemTemp.createTemp('pecule-csv');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/stats.csv';
    await writeTextFile(path, 'old content that is longer');
    await writeTextFile(path, '\uFEFFÉpargne;1\r\n');

    final bytes = await File(path).readAsBytes();
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(utf8.decode(bytes.sublist(3)), 'Épargne;1\r\n');
  });

  group('saving', () {
    late Directory dir;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('pecule-save');
    });
    tearDown(() => dir.delete(recursive: true));

    Future<Directory> unused() => throw StateError('no folder here');

    test('a desktop writes where its dialog says', () async {
      final asked = <String>[];
      final saved = await saveText(
        'stats.csv',
        'a;b\r\n',
        dialog: true,
        askPath: (name) async {
          asked.add(name);
          return '${dir.path}/chosen.csv';
        },
        folder: unused,
      );
      expect(asked, ['stats.csv']);
      expect(saved, 'chosen.csv');
      expect(File('${dir.path}/chosen.csv').readAsStringSync(), 'a;b\r\n');
    });

    test('a cancelled dialog writes nothing', () async {
      final saved = await saveText(
        'stats.csv',
        'a',
        dialog: true,
        askPath: (_) async => null,
        folder: unused,
      );
      expect(saved, isNull);
      expect(dir.listSync(), isEmpty);
    });

    test('a phone writes to its folder, made if missing', () async {
      final folder = Directory('${dir.path}/Download');
      final saved = await saveText(
        'stats.csv',
        'a',
        dialog: false,
        askPath: (_) => throw StateError('no dialog here'),
        folder: () async => folder,
      );
      expect(saved, 'stats.csv');
      expect(File('${folder.path}/stats.csv').readAsStringSync(), 'a');
    });
  });
}
