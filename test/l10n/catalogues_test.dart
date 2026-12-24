import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _read(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, Object?>;

void main() {
  final french = _read('fr');
  final english = _read('en');
  final keys = [
    for (final key in french.keys)
      if (!key.startsWith('@')) key,
  ];

  test('both languages have every text', () {
    expect(
      english.keys.where((key) => !key.startsWith('@')).toSet(),
      keys.toSet(),
    );
    for (final texts in [french, english]) {
      expect(keys.where((key) => (texts[key]! as String).trim().isEmpty), []);
    }
  });

  test('both languages say everything a text is given', () {
    final forgotten = [
      for (final key in keys)
        if (french['@$key'] case {
          'placeholders': final Map<String, Object?> given,
        })
          for (final name in given.keys)
            for (final (language, texts) in [('fr', french), ('en', english)])
              if (!RegExp('\\{$name[,}]').hasMatch(texts[key]! as String))
                '$language $key: $name',
    ];
    // Only French elides « de » before a number.
    expect(forgotten, ['en statsFromTo: fromNumber']);
  });

  test('no text is left in French', () {
    final word = RegExp('[a-z]{2}');
    expect(
      {
        for (final key in keys)
          if (french[key] == english[key] &&
              word.hasMatch(
                (french[key]! as String).replaceAll(RegExp(r'\{\w+\}'), ''),
              ))
            french[key],
      },
      {
        'Budget',
        'Budgets',
        'Code',
        'Configuration',
        'Date',
        'Destination',
        'EUR — euro (€)',
        'English',
        'France',
        'Français',
        'Graphite',
        'Luxembourg',
        'Net',
        'Note',
        'Orange',
        'Plan',
        'Point (23.60)',
        'Portugal',
        'Production',
        'Source',
        'Stats',
        'Terracotta',
        'Total',
        'Type',
        'Version',
        'Version {version}',
        'minutes',
        '{count} min',
      },
    );
  });

  test('every text is on some screen', () {
    final code = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.contains('app_localizations'))
          file.readAsStringSync(),
    ].join();
    final used = {
      for (final use in RegExp(r'\bl10n\s*\.\s*(\w+)').allMatches(code)) use[1],
    };
    expect(keys.where((key) => !used.contains(key)), []);
  });

  test('English is typeset as English', () {
    final french = RegExp('[àâçéèêëîïôùûœ«»]|[\u00A0 ][:;?!]');
    expect(
      [
        for (final key in keys)
          if (french.hasMatch(
            (english[key]! as String).replaceAll('Pécule', ''),
          ))
            '$key: ${english[key]}',
      ],
      ['settingsFrench: Français'],
    );
  });
}
