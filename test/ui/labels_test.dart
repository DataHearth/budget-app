import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/sync/problem.dart';
import 'package:pecule/ui/labels.dart';

/// The string literals of [source], comments left out, with `${…}` and `$name`
/// interpolations removed, each with the line it starts on. The literals
/// inside a `${…}` are listed on their own.
Iterable<(int, String, bool)> _literals(String source) => [
  for (final (at, text, raw) in _literalsFrom(source, 0))
    ('\n'.allMatches(source.substring(0, at)).length + 1, text, raw),
];

/// The literals of [source] as [_literals] lists them, each with the offset
/// it starts at, counted from [base].
Iterable<(int, String, bool)> _literalsFrom(String source, int base) sync* {
  final quote = RegExp(
    r"""r?('''|"""
    r'"""'
    r"""|'|")""",
  );
  var i = 0;
  while (i < source.length) {
    if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      i = end < 0 ? source.length : end;
      continue;
    }
    if (source.startsWith('/*', i)) {
      final end = source.indexOf('*/', i);
      i = end < 0 ? source.length : end + 2;
      continue;
    }
    final match = quote.matchAsPrefix(source, i);
    final glued = i > 0 && RegExp(r'\w').hasMatch(source[i - 1]);
    if (match == null || (glued && source[i] != 'r')) {
      i++;
      continue;
    }
    final raw = source[i] == 'r';
    final end = match[1]!;
    final text = StringBuffer();
    final nested = <(int, String, bool)>[];
    var j = match.end;
    while (j < source.length && !source.startsWith(end, j)) {
      if (!raw && source[j] == r'\') {
        text.write(source.substring(j, j + 2));
        j += 2;
      } else if (!raw && source.startsWith(r'${', j)) {
        var depth = 1;
        final start = j + 2;
        j = start;
        while (j < source.length && depth > 0) {
          if (source[j] == '{') depth++;
          if (source[j] == '}') depth--;
          j++;
        }
        nested.addAll(
          _literalsFrom(source.substring(start, j - 1), base + start),
        );
      } else if (!raw && source[j] == r'$') {
        j++;
        while (j < source.length && RegExp(r'\w').hasMatch(source[j])) {
          j++;
        }
      } else {
        text.write(source[j]);
        j++;
      }
    }
    yield (base + i, text.toString(), raw);
    yield* nested;
    i = j + end.length;
  }
}

/// Whether [text] reads as words for the user rather than as a key, a path,
/// a pattern or a code.
bool _wording(String text, {required bool raw}) {
  if (raw) return false;
  text = text.replaceAll(
    RegExp(r'\\(u\{[0-9A-Fa-f]+\}|u[0-9A-Fa-f]{4}|.)'),
    ' ',
  );
  if (!RegExp(r'[A-Za-zÀ-ÿ]{2}').hasMatch(text)) return false;
  if (RegExp(r'^(package:|dart:|assets/|\.{0,2}/|[\w/]+\.dart$|https?:)')
      .hasMatch(text)) {
    return false;
  }
  final key = RegExp(r'^[a-z_][\w.\-]*$');
  final code = RegExp(r'^[A-Z0-9_]+$');
  return !key.hasMatch(text) && !code.hasMatch(text);
}

/// Written the same in every language: names, and the words of YNAB itself.
const _names = {
  'Pécule',
  'UTF-8',
  'ISO-8859-1',
  'OFX · QFX',
  'Wi-Fi',
  'Inflow: Ready to Assign',
  'Credit Card Payments',
  'Ready to Assign',
  'Payee',
  'Memo',
  'Cleared',
  'Reconciled',
  'Target',
};

void main() {
  test('the screens hold no wording outside the ARB files', () {
    final found = [
      for (final file in Directory('lib/ui').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final (line, text, raw) in _literals(file.readAsStringSync()))
            if (_wording(text, raw: raw) && !_names.contains(text))
              '${file.path}:$line: $text',
    ];
    expect(found, isEmpty);
  });

  test('the check sees wording and lets codes through', () {
    const sample = '''
import 'package:x/y.dart';
// 'Dans un commentaire'
const a = 'credit';
const b = 'Garder';
final c = 'Annuler\\u00A0: \$undoable';
final d = r'^\\d+\$';
const e = 'JSON';
final f = StringBuffer('\\uFEFF');
final g = '\${n ?? 'à choisir'}';
''';
    expect(
      [
        for (final (line, text, raw) in _literals(sample))
          if (_wording(text, raw: raw)) '$line: $text',
      ],
      ['4: Garder', r'5: Annuler\u00A0: ', '9: à choisir'],
    );
  });

  test('wording beside a count agrees with one', () {
    ImportCounts added(int n) =>
        (added: n, merged: 0, duplicates: 0, unreadable: 0);
    String done(int n) => ImportLabels.doneText(
      added(n),
      account: 'Compte courant',
      toReview: false,
      presetSaved: false,
    ).split('.').first;
    expect(
      [
        l10n.budgetAlreadyTaken(1),
        l10n.settingsReviewDesc(1),
        l10n.settingsDeletePayeeText(1),
        l10n.ynabHiddenText(1),
        Ynab.skippedScheduledText(['Loyer']),
        done(1),
      ],
      [
        'Déjà retirée du reste à attribuer',
        'Ligne bancaire en attente de validation',
        'Son opération garde son montant et sa catégorie, mais perd le tiers '
            'et sa règle.',
        'Elle arrive masquée, avec son historique.',
        'Loyer\u00A0: ventilée ou d’un rythme que Pécule ne connaît pas.',
        'Dans Compte courant, déjà validée',
      ],
    );
    expect(l10n.budgetAlreadyTaken(3), 'Déjà retirées du reste à attribuer');
    expect(
      l10n.settingsDeletePayeeText(0),
      'Aucune opération ne porte ce tiers\u00A0: il disparaît avec ses '
      'réglages.',
    );
    expect(
      Ynab.skippedScheduledText(['Loyer', 'Gym']),
      contains('ventilées ou'),
    );
    expect(done(2), 'Dans Compte courant, déjà validées');
    expect(
      Ynab.skippedGoalsText(['Loyer', 'Gym', 'Eau', 'Gaz']),
      startsWith('Loyer, Gym, Eau et 1 autre\u00A0:'),
    );
    expect(
      Ynab.skippedGoalsText(['Loyer', 'Gym', 'Eau', 'Gaz', 'Net']),
      startsWith('Loyer, Gym, Eau et 2 autres\u00A0:'),
    );
  });

  test('what anyone on the network can claim is not stated as a fact', () {
    for (final problem in [SyncProblem.unknownDevice, SyncProblem.wrongKey]) {
      final text = SyncLabels.exchangeProblem(problem);
      expect(text, contains('peut-être'));
      expect(
        text.indexOf('Ouvrez Pécule sur l’autre appareil'),
        inInclusiveRange(0, text.indexOf('supprimez le budget')),
      );
    }
  });
}
