import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 824);

const _csv = '''
Date;Libellé;Débit;Crédit;Référence
18/12/2026;CB MONOPRIX TOULOUSE 18/12;18,45;;1
15/12/2026;CB CARREFOUR CITY TOULOUSE 14/12;23,60;;2
12/12/2026;PRLV SEPA EDF;61,30;;3
09/12/2026;VIR SEPA CPAM HAUTE GARONNE;;21,50;4
;TOTAL DES OPERATIONS;;;
''';

const _ofx = '''
<OFX><STMTTRN><DTPOSTED>20261218<TRNAMT>-18.45<NAME>CB MONOPRIX</STMTTRN></OFX>
''';

Uint8List _bytes(String text) => Uint8List.fromList(latin1.encode(text));

Finder _undo(String label) => find.byWidgetPredicate(
  (w) => w is Tooltip && (w.message ?? '').contains(label),
);

void main() {
  testApp(
    'a CSV file goes through its columns and lands in the review',
    _phone,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    (tester) async {
      await tapOn(tester, find.text('Comptes'));
      await tapOn(
        tester,
        find.bySemanticsLabel('Importer un fichier bancaire'),
      );
      expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);

      await tapOn(tester, find.text('Parcourir'));
      expect(find.text('releve.csv'), findsOneWidget);
      expect(find.textContaining('5 lignes'), findsOneWidget);
      // The demo account is named after its type, which sits under it.
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Continuer'));

      expect(
        find.text('Étape 2 sur 4 · Associer les colonnes'),
        findsOneWidget,
      );
      expect(find.text('Séparateur : point-virgule'), findsOneWidget);
      expect(find.text('Encodage : ISO-8859-1'), findsOneWidget);
      expect(find.text('Débit (sortie)'), findsOneWidget);
      expect(find.text('Crédit (entrée)'), findsOneWidget);
      expect(find.text('Monoprix Toulouse'), findsOneWidget);

      // Without a column for the credits the file cannot be read.
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('Colonne Crédit.*Changer')),
      );
      await tapOn(tester, find.text('Ignorer').last);
      expect(find.textContaining('Il manque le débit et le crédit'), findsOne);
      await tapOn(tester, find.text('Voir l’aperçu'));
      expect(
        find.text('Étape 2 sur 4 · Associer les colonnes'),
        findsOneWidget,
      );
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('Colonne Crédit.*Changer')),
      );
      await tapOn(tester, find.text('Crédit (entrée)'));

      await tapOn(tester, find.text('Voir l’aperçu'));
      expect(find.text('2 nouvelles'), findsOneWidget);
      expect(find.text('1 correspond à une saisie'), findsOneWidget);
      expect(find.text('1 doublon ignoré'), findsOneWidget);
      expect(find.text('1 ligne illisible'), findsOneWidget);
      expect(find.text('Du 9 déc. au 18 déc. 2026'), findsOneWidget);

      await tapOn(tester, find.text('Importer 3 opérations'));
      expect(find.text('2 opérations ajoutées'), findsOneWidget);
      expect(
        find.textContaining('1 fusionnée avec votre saisie'),
        findsOneWidget,
      );
      expect(find.textContaining('Modèle de colonnes enregistré'), findsOne);

      await tapOn(tester, find.text('Ouvrir «\u00A0À valider\u00A0»'));
      expect(find.text('À valider · 7'), findsOneWidget);
      expect(
        _undo('Import de 3 opérations dans Compte courant'),
        findsOneWidget,
      );
    },
  );

  testApp(
    'an OFX file skips the columns and can be approved at once',
    _desktop,
    platform: TargetPlatform.linux,
    picked: (name: 'releve.ofx', bytes: _bytes(_ofx)),
    (tester) async {
      await tapOn(tester, find.text('Compte courant'));
      await tapOn(
        tester,
        find.bySemanticsLabel('Importer un fichier bancaire'),
      );
      await tapOn(tester, find.text('Parcourir'));
      expect(find.text('Colonnes'), findsNothing);
      await tapOn(tester, find.text('Continuer'));

      expect(find.text('1 nouvelle'), findsOneWidget);
      await tapOn(tester, find.text('Valider directement'));
      await tapOn(tester, find.text('Importer 1 opération'));
      expect(find.text('1 opération ajoutée'), findsOneWidget);
      expect(find.textContaining('déjà validées'), findsOneWidget);

      await tapOn(tester, find.text('Voir le compte'));
      expect(find.text('CB Monoprix'), findsNothing);
      expect(find.text('Monoprix'), findsOneWidget);
      expect(find.text('À valider · 4'), findsOneWidget);
    },
  );
}
