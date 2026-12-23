import 'dart:convert';
import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/app/bank_sync.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/core/money.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/data/database.dart';
import 'package:pecule/data/journal.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/classify.dart';
import 'package:pecule/import/statement.dart';
import 'package:pecule/main.dart';
import 'package:pecule/theme/pecule_theme.dart';
import 'package:pecule/ui/budget/budget_screen.dart';
import 'package:pecule/ui/flow.dart';
import 'package:pecule/ui/import/import_screen.dart';
import 'package:pecule/ui/import/import_steps.dart';
import 'package:pecule/ui/labels.dart';

import '../bank_fake.dart';
import 'harness.dart';

const _narrow = Size(320, 640);
const _phone = Size(390, 844);
const _tablet = Size(1000, 800);
const _desktop = Size(1280, 800);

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

const _qif = '''
!Type:Bank
D12/15'26
T-1,234.56
PCOFFEE ROASTERS
^
D12/09'26
T21.50
PCPAM
^
''';

Uint8List _bytes(String text) => Uint8List.fromList(latin1.encode(text));

Future<BudgetData> _data(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(PeculeApp)),
  );
  return (await tester.runAsync(
    () async => (await container.read(repositoryProvider.future)).load(),
  ))!;
}

/// Opens the import from the accounts, as a phone or a tablet reaches it.
Future<void> _openFromAccounts(WidgetTester tester) async {
  await tapOn(tester, find.text('Comptes'));
  await tapOn(tester, find.text('Importer un fichier'));
}

/// Opens the import from the register of the current account, in the
/// sidebar of a desktop.
Future<void> _openFromSidebar(WidgetTester tester) async {
  await tapOn(tester, find.text('Compte courant'));
  await tapOn(tester, find.text('Importer un fichier'));
}

/// What desktop_drop's Linux plugin sends while a file is dragged over the
/// window and dropped on it.
Future<void> _fromPlatform(
  WidgetTester tester,
  String method, [
  Object? arguments,
]) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'desktop_drop',
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );
  await settle(tester);
}

Future<void> _dropOn(WidgetTester tester, Offset at, String path) async {
  await _fromPlatform(tester, 'entered', [at.dx, at.dy]);
  await _fromPlatform(tester, 'performOperation_linux', [
    Uri.file(path).toString(),
    [at.dx, at.dy],
  ]);
}

/// A budget whose disk refuses the import.
class _RefusingRepository extends BudgetRepository {
  _RefusingRepository(super.db, super.journal);

  @override
  Future<(int, int)> importStatement(
    AccountRow account,
    List<ImportRow> rows, {
    required bool pending,
  }) => Future.error(StateError('disk full'));
}

/// A budget whose disk takes its time over the import.
class _SlowRepository extends BudgetRepository {
  _SlowRepository(super.db, super.journal);

  @override
  Future<(int, int)> importStatement(
    AccountRow account,
    List<ImportRow> rows, {
    required bool pending,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return super.importStatement(account, rows, pending: pending);
  }
}

/// A budget that imports, but whose disk refuses to keep the column layout.
class _PresetRefusingRepository extends BudgetRepository {
  _PresetRefusingRepository(super.db, super.journal);

  @override
  Future<void> saveCsvPreset(String accountId, CsvSettings settings) =>
      Future.error(StateError('disk full'));
}

Color? _dropZoneColor(WidgetTester tester) {
  final zone = tester.widget<AnimatedContainer>(
    find
        .ancestor(
          of: find.text(ImportLabels.dropTitle),
          matching: find.byType(AnimatedContainer),
        )
        .first,
  );
  return (zone.decoration! as BoxDecoration).color;
}

void main() {
  testApp(
    'a CSV file goes through its columns and lands in the review',
    _phone,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    overrides: [
      repositoryProvider.overrideWith((ref) async {
        final db = ref.watch(databaseProvider);
        return _SlowRepository(db, await Journal.open(db));
      }),
    ],
    (tester) async {
      await _openFromAccounts(tester);
      expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);
      // Phones pick files; nothing listens for one being dropped.
      expect(find.text(ImportLabels.pickTitle), findsOneWidget);
      expect(find.text(ImportLabels.dropTitle), findsNothing);
      expect(find.byType(DropTarget), findsNothing);
      expect(find.text(ImportLabels.manual), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byType(ImportFileStep),
          matching: find.text(formatCents(-30609)),
        ),
        findsOneWidget,
      );
      expect(find.text(Ynab.fromImport), findsOneWidget);

      await tapOn(tester, find.text(ImportLabels.browse));
      expect(find.text('releve.csv'), findsOneWidget);
      expect(find.textContaining('5 lignes'), findsOneWidget);
      await tapOn(tester, find.text('Compte courant').first);
      await tapOn(tester, find.text('Continuer'));

      expect(
        find.text('Étape 2 sur 4 · Associer les colonnes'),
        findsOneWidget,
      );
      expect(find.text('Séparateur : point-virgule'), findsOneWidget);
      expect(find.text('Encodage : ISO-8859-1'), findsOneWidget);
      expect(find.text(ImportLabels.splitPhone), findsOneWidget);
      expect(find.text('Débit (sortie)'), findsOneWidget);
      expect(find.text('Crédit (entrée)'), findsOneWidget);
      expect(find.text('Exemple lu : 18/12/2026 → 18 déc.'), findsOneWidget);
      // The label column's sample, and the payee read from it.
      expect(find.text('CB MONOPRIX TOULOUSE 18/12'), findsNWidgets(2));
      expect(
        find.text('Enregistrer comme modèle pour Compte courant'),
        findsOneWidget,
      );
      expect(find.byType(ImportLivePreview), findsNothing);

      // Without a column for the credits the file cannot be read.
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('Colonne Crédit.*Changer')),
      );
      await tapOn(tester, find.text('Ignorer').last);
      expect(find.textContaining('Il manque le débit et le crédit'), findsOne);
      // Asking for the preview anyway shakes the warning.
      double shift() => tester
          .widget<Transform>(
            find
                .ancestor(
                  of: find.byType(WarnNote),
                  matching: find.byType(Transform),
                )
                .first,
          )
          .transform
          .getTranslation()
          .x;
      expect(shift(), closeTo(0, 0.01));
      await tester.ensureVisible(find.text(ImportLabels.seePreview));
      await tester.tap(find.text(ImportLabels.seePreview));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(shift(), closeTo(-4, 0.5));
      await settle(tester);
      expect(
        find.text('Étape 2 sur 4 · Associer les colonnes'),
        findsOneWidget,
      );
      await tapOn(
        tester,
        find.bySemanticsLabel(RegExp('Colonne Crédit.*Changer')),
      );
      await tapOn(tester, find.text('Crédit (entrée)'));

      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.text('2 nouvelles'), findsOneWidget);
      expect(find.text('1 correspond à une saisie'), findsOneWidget);
      expect(find.text('1 doublon ignoré'), findsOneWidget);
      expect(find.text('1 ligne illisible'), findsOneWidget);
      expect(find.text('Du 9 déc. au 18 déc. 2026'), findsOneWidget);
      // The total line is no misreading: nothing to correct.
      expect(find.text(ImportLabels.misread), findsNothing);
      expect(find.text(ImportLabels.bankLabel), findsNothing);
      expect(find.text(ImportLabels.directText), findsOneWidget);

      await tester.ensureVisible(find.text(ImportLabels.importShort));
      await tester.tap(find.text(ImportLabels.importShort));
      await tester.pump();
      expect(find.text(ImportLabels.busyShort), findsOneWidget);
      await settle(tester);
      expect(find.text('2 opérations ajoutées'), findsOneWidget);
      expect(
        find.textContaining('1 fusionnée avec votre saisie'),
        findsOneWidget,
      );
      expect(find.textContaining('Modèle de colonnes enregistré'), findsOne);
      expect(find.text(ImportLabels.seeAccount), findsOneWidget);

      await tapOn(tester, find.text('Ouvrir «\u00A0À valider\u00A0»'));
      expect(find.text('7 opérations en attente'), findsOneWidget);
      // The whole tooltip reads as one sentence, with a single colon.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Tooltip &&
              w.message ==
                  'Annuler\u00A0: Import dans Compte courant '
                      '(2 opérations ajoutées, 1 fusionnée)',
        ),
        findsOneWidget,
      );
    },
  );

  testApp(
    'a second file of the account reuses its columns, and starts over',
    _phone,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    (tester) async {
      await _openFromAccounts(tester);
      await tapOn(tester, find.text(ImportLabels.browse));
      // Scrolled to its end, the first step leaves the second at its top.
      await tester.ensureVisible(find.text(Ynab.fromImport));
      await settle(tester);
      await tapOn(tester, find.text('Continuer'));
      expect(
        tester.getTopLeft(find.text(ImportLabels.detected.toUpperCase())).dy,
        inInclusiveRange(80, 200),
      );

      await tapOn(tester, find.text(ImportLabels.change));
      expect(find.text(ImportLabels.readingTitle), findsOneWidget);
      await tapOn(tester, find.text('virgule'));
      await tapOn(tester, find.text('UTF-8'));
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      expect(find.text('Séparateur : virgule'), findsOneWidget);
      expect(find.text('Encodage : UTF-8'), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.change));
      await tapOn(tester, find.text('point-virgule'));
      await tapOn(tester, find.text('ISO-8859-1'));
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      expect(find.text('Séparateur : point-virgule'), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.single));
      expect(find.text('Montant'), findsOneWidget);
      // One column holds the amount, and it is gone.
      await tapOn(tester, find.bySemanticsLabel(RegExp('Colonne Débit')));
      await tapOn(tester, find.text('Ignorer').last);
      expect(find.textContaining('Il manque le montant'), findsOne);
      await tapOn(tester, find.text(ImportLabels.splitPhone));
      await tapOn(tester, find.bySemanticsLabel(RegExp('Colonne Débit')));
      await tapOn(tester, find.text('Débit (sortie)').last);
      await tapOn(tester, find.bySemanticsLabel(RegExp('Colonne Crédit')));
      await tapOn(tester, find.text('Crédit (entrée)').last);
      await tapOn(tester, find.bySemanticsLabel(RegExp('Colonne Référence')));
      await tapOn(tester, find.text('Note').last);
      await tapOn(tester, find.text(ImportLabels.seePreview));
      await tapOn(tester, find.text(ImportLabels.importShort));
      expect(find.text('2 opérations ajoutées'), findsOneWidget);

      await tapOn(tester, find.text(ImportLabels.another));
      expect(find.text('Étape 1 sur 4 · Choisir le fichier'), findsOneWidget);
      expect(find.text('releve.csv'), findsNothing);
      await tapOn(tester, find.text(ImportLabels.browse));
      await tapOn(tester, find.text('Continuer'));
      // The preset saved by the first import maps the columns again.
      expect(
        find.bySemanticsLabel(RegExp('Colonne Référence.*: Note')),
        findsOneWidget,
      );
      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.text('4 doublons ignorés'), findsOneWidget);
      expect(find.text('Rien à importer'), findsOneWidget);
    },
  );

  testApp(
    'a wide desktop gives the bank label a column of its own',
    const Size(1600, 900),
    platform: TargetPlatform.linux,
    picked: (
      name: 'releve.ofx',
      bytes: _bytes(
        '$_ofx<STMTTRN><DTPOSTED>20261217<TRNAMT>-23.45'
        '<NAME>CB LIDL TOULOUSE</STMTTRN>',
      ),
    ),
    (tester) async {
      await _openFromSidebar(tester);
      await tapOn(tester, find.text(ImportLabels.browseDesktop));
      await tapOn(tester, find.text('Continuer'));
      expect(find.text('LIBELLÉ BANCAIRE'), findsOneWidget);
      final label = tester.getTopLeft(find.text('CB LIDL TOULOUSE'));
      final payee = tester.getTopLeft(find.text('Lidl'));
      expect(label.dx, lessThan(payee.dx));
      expect(label.dy, closeTo(payee.dy, 6));
    },
  );

  testApp(
    'an OFX file skips the columns and is approved with the rules',
    _desktop,
    platform: TargetPlatform.linux,
    picked: (
      name: 'releve.ofx',
      bytes: _bytes(
        '$_ofx<STMTTRN><DTPOSTED>20261217<TRNAMT>-23.45'
        '<NAME>CB LIDL TOULOUSE</STMTTRN>',
      ),
    ),
    (tester) async {
      await _openFromSidebar(tester);
      expect(find.text(ImportLabels.dropTitle), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.browseDesktop));
      expect(find.text('Colonnes'), findsNothing);
      expect(find.text(ImportLabels.nextStructured), findsOneWidget);
      await tapOn(tester, find.text('Continuer'));

      expect(find.text('2 nouvelles'), findsOneWidget);
      // A table on a desktop, the rule naming the line.
      for (final head in ['Date', 'Tiers', 'Montant', 'État']) {
        expect(find.text(head.toUpperCase()), findsOneWidget);
      }
      expect(find.text('CB LIDL TOULOUSE'), findsOneWidget);
      expect(find.text('Lidl'), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.direct));
      expect(find.text(ImportLabels.summaryDirect), findsOneWidget);
      await tapOn(tester, find.text('Importer 2 opérations'));
      expect(find.text('2 opérations ajoutées'), findsOneWidget);
      expect(find.textContaining('déjà validées'), findsOneWidget);
      // Free of the column the other steps keep to, it stands in the middle.
      expect(
        tester.getCenter(find.text('2 opérations ajoutées')).dx,
        closeTo(tester.getCenter(find.byType(ImportScreen)).dx, 1),
      );

      final data = await _data(tester);
      final lidl = data.transactions.singleWhere(
        (t) => t.bankLabel == 'CB LIDL TOULOUSE',
      );
      final courses = data.categories.singleWhere((c) => c.name == 'Courses');
      expect(
        (lidl.payee, lidl.pending, lidl.categoryId),
        ('Lidl', false, courses.id),
      );

      await tapOn(tester, find.text(ImportLabels.seeAccountWide));
      expect(find.text('CB MONOPRIX'), findsOneWidget);
      expect(find.byType(ImportScreen), findsNothing);
    },
  );

  testApp(
    'a desktop previews the columns live, and says what it cannot read',
    _desktop,
    platform: TargetPlatform.linux,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    (tester) async {
      await _openFromSidebar(tester);
      await tapOn(tester, find.text(ImportLabels.browseDesktop));
      await tapOn(tester, find.text('Continuer'));

      expect(find.byType(ImportLivePreview), findsOneWidget);
      expect(find.text(ImportLabels.liveText(5)), findsOneWidget);
      expect(find.text(FlowLabels.summary), findsNothing);
      expect(find.text(ImportLabels.sample(4).toUpperCase()), findsNothing);
      expect(find.text(ImportLabels.splitWide), findsOneWidget);
      Finder live(String text) => find.descendant(
        of: find.byType(ImportLivePreview),
        matching: find.text(text),
      );
      // The payee is the label, which is not said twice.
      expect(live('CB MONOPRIX TOULOUSE 18/12'), findsOneWidget);
      expect(live(ImportLabels.amountUnread), findsOneWidget);

      await tapOn(tester, find.text(ImportLabels.decimalPoint));
      expect(live(ImportLabels.amountUnread), findsNWidgets(5));
      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.byType(ImportLivePreview), findsNothing);
      expect(find.text(ImportLabels.misread), findsOneWidget);
      expect(find.text('5 lignes illisibles'), findsOneWidget);
      expect(find.text('Rien à importer'), findsOneWidget);

      await tapOn(tester, find.text(ImportLabels.back));
      await tapOn(tester, find.text(ImportLabels.decimalComma));
      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.text(ImportLabels.misread), findsNothing);
      expect(find.text('Importer 3 opérations'), findsOneWidget);
    },
  );

  testApp(
    'a tablet has the summary beside the steps, and no live preview',
    _tablet,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    (tester) async {
      await _openFromAccounts(tester);
      expect(find.byType(DropTarget), findsNothing);
      expect(find.text(ImportLabels.pickTitle), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.browse));
      expect(find.text(ImportLabels.nextCsv), findsOneWidget);
      await tapOn(tester, find.text('Continuer'));
      expect(find.byType(ImportLivePreview), findsNothing);
      expect(find.text(FlowLabels.summary), findsOneWidget);
      expect(find.text(ImportLabels.sample(4).toUpperCase()), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.seePreview));
      // A table, the bank's label under the payee for want of room.
      expect(find.text('ÉTAT'), findsOneWidget);
      expect(find.text('LIBELLÉ BANCAIRE'), findsNothing);
      expect(find.text('PRLV SEPA EDF'), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.direct));
      await tapOn(tester, find.text('Importer 3 opérations'));
      expect(find.text(ImportLabels.backToBudget), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.backToBudget));
      expect(find.byType(BudgetScreen), findsOneWidget);
    },
  );

  testApp(
    'a desktop takes a file dropped on it, and refuses what it cannot read',
    _desktop,
    platform: TargetPlatform.linux,
    (tester) async {
      final folder = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('pecule_drop'),
      ))!;
      addTearDown(() => folder.deleteSync(recursive: true));
      final statement = File('${folder.path}/releve_2026-12.csv')
        ..writeAsBytesSync(_bytes(_csv));

      await _openFromSidebar(tester);
      final colors = Theme.of(tester.element(find.text(ImportLabels.dropTitle)))
          .extension<PeculeColors>()!;
      final zone = tester.getCenter(find.text(ImportLabels.dropTitle));

      await _fromPlatform(tester, 'entered', [zone.dx, zone.dy]);
      expect(_dropZoneColor(tester), colors.accentSoft);
      await _fromPlatform(tester, 'exited');
      expect(_dropZoneColor(tester), colors.surface);

      await _dropOn(tester, zone, '${folder.path}/notes.pdf');
      expect(find.text(ImportLabels.notStatement), findsOneWidget);
      await _dropOn(tester, zone, '${folder.path}/absent.csv');
      expect(find.text(ImportLabels.unreadableFile), findsOneWidget);

      await _dropOn(tester, zone, statement.path);
      expect(_dropZoneColor(tester), colors.surface);
      expect(find.text(ImportLabels.unreadableFile), findsNothing);
      expect(
        find.descendant(
          of: find.byType(PickedFileCard),
          matching: find.text('releve_2026-12.csv'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('5 lignes'), findsWidgets);
      await tapOn(tester, find.text('Continuer'));
      expect(find.text(ImportLabels.liveText(5)), findsOneWidget);
    },
  );

  testApp(
    'an account synced from its bank says so, and names the preset after it',
    _phone,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    prepare: (repo) async {
      final courant = (await repo.load()).accounts.firstWhere(
        (a) => a.name == 'Compte courant',
      );
      await repo.connectBank(
        bank: const BankInfo(name: 'Banque Populaire', country: 'FR'),
        session: BankSession(
          id: 'session-0',
          validUntil: DateTime.utc(2027, 6, 18),
          accounts: testAccounts,
        ),
        plans: [
          BankLinkPlan(
            account: testAccounts.first,
            target: IntoAccount(courant.id),
            since: '2026-12-01',
          ),
        ],
        today: DateTime(2026, 12, 20),
      );
    },
    overrides: [bankApiProvider.overrideWithValue((_) => FakeBankApi())],
    (tester) async {
      await _openFromAccounts(tester);
      expect(
        find.text(ImportLabels.synced('Banque Populaire')),
        findsOneWidget,
      );
      expect(find.text(ImportLabels.manual), findsNWidgets(2));
      await tapOn(tester, find.text(ImportLabels.browse));
      await tapOn(tester, find.text('Continuer'));
      expect(
        find.text('Enregistrer comme modèle pour Banque Populaire'),
        findsOneWidget,
      );
      await tapOn(
        tester,
        find.text(ImportLabels.savePreset('Banque Populaire')),
      );
      await tapOn(tester, find.text(ImportLabels.seePreview));
      await tapOn(tester, find.text(ImportLabels.importShort));
      expect(find.textContaining('Modèle de colonnes'), findsNothing);
    },
  );

  testApp(
    'a QIF file asks for the order of its dates',
    _phone,
    picked: (name: 'export.qif', bytes: _bytes(_qif)),
    (tester) async {
      await _openFromAccounts(tester);
      await tapOn(tester, find.text(ImportLabels.browse));
      await tapOn(tester, find.text('Continuer'));
      expect(
        find.text('Étape 2 sur 4 · Régler le format des dates'),
        findsOneWidget,
      );
      expect(find.text('MM/JJ/AAAA'), findsOneWidget);
      expect(find.text("Exemple lu : 12/15'26 → 15 déc."), findsOneWidget);
      expect(find.text(ImportLabels.fileColumns.toUpperCase()), findsNothing);

      await tapOn(tester, find.text('MM/JJ/AAAA'));
      await tapOn(tester, find.text('JJ/MM/AAAA'));
      expect(find.text(ImportLabels.datesUnread), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.text(ImportLabels.misread), findsOneWidget);
      expect(find.text('1 nouvelle'), findsOneWidget);
      expect(find.text('1 ligne illisible'), findsOneWidget);
    },
  );

  testApp(
    'a file with no line in the chosen format goes no further',
    _phone,
    picked: (name: 'releve.ofx', bytes: _bytes(_csv)),
    (tester) async {
      await _openFromAccounts(tester);
      await tapOn(tester, find.text(ImportLabels.browse));
      expect(find.text(ImportLabels.noLines), findsOneWidget);
      await tapOn(tester, find.text('Continuer'));
      expect(find.text('Étape 1 sur 3 · Choisir le fichier'), findsOneWidget);
      // Read as what it is, the file has lines.
      await tapOn(tester, find.text('CSV').first);
      expect(find.text(ImportLabels.noLines), findsNothing);
      await tapOn(tester, find.text('Continuer'));
      expect(
        find.text('Étape 2 sur 4 · Associer les colonnes'),
        findsOneWidget,
      );
    },
  );

  testApp(
    'an import the budget cannot write says so and can be tried again',
    _desktop,
    platform: TargetPlatform.linux,
    picked: (name: 'releve.ofx', bytes: _bytes(_ofx)),
    overrides: [
      repositoryProvider.overrideWith((ref) async {
        final db = ref.watch(databaseProvider);
        return _RefusingRepository(db, await Journal.open(db));
      }),
    ],
    (tester) async {
      await _openFromSidebar(tester);
      await tapOn(tester, find.text(ImportLabels.browseDesktop));
      await tapOn(tester, find.text('Continuer'));
      expect(find.text(ImportLabels.importFailed), findsNothing);
      await tapOn(tester, find.text('Importer 1 opération'));

      expect(find.text(ImportLabels.importFailed), findsOneWidget);
      expect(find.text(ImportLabels.busy), findsNothing);
      expect(
        find.text('Étape 2 sur 3 · Vérifier avant d’importer'),
        findsNothing,
      );
      expect(find.text(ImportLabels.stepPreview.$1), findsOneWidget);
      final data = await _data(tester);
      expect(
        data.transactions.where((t) => t.bankLabel == 'CB MONOPRIX'),
        isEmpty,
      );

      await tapOn(tester, find.text(ImportLabels.back));
      await tapOn(tester, find.text('Continuer'));
      expect(find.text(ImportLabels.importFailed), findsNothing);
      await tapOn(tester, find.text(ImportLabels.close));
      expect(find.byType(ImportScreen), findsNothing);
    },
  );

  testApp(
    'an import whose column layout cannot be kept still finishes',
    _tablet,
    picked: (name: 'releve.csv', bytes: _bytes(_csv)),
    overrides: [
      repositoryProvider.overrideWith((ref) async {
        final db = ref.watch(databaseProvider);
        return _PresetRefusingRepository(db, await Journal.open(db));
      }),
    ],
    (tester) async {
      await _openFromAccounts(tester);
      await tapOn(tester, find.text(ImportLabels.browse));
      await tapOn(tester, find.text('Continuer'));
      await tapOn(tester, find.text(ImportLabels.seePreview));
      await tapOn(tester, find.text(ImportLabels.direct));
      await tapOn(tester, find.text('Importer 3 opérations'));

      expect(find.text(ImportLabels.busy), findsNothing);
      expect(find.text(ImportLabels.backToBudget), findsOneWidget);
      final data = await _data(tester);
      expect(
        data.transactions.where((t) => t.bankLabel == 'PRLV SEPA EDF'),
        hasLength(1),
      );
    },
  );

  testApp(
    'a 320 px phone goes through every step',
    _narrow,
    picked: (name: 'releve_2026-12.csv', bytes: _bytes(_csv)),
    (tester) async {
      await _openFromAccounts(tester);
      await tapOn(tester, find.text(ImportLabels.browse));
      await scrollToTop(tester);
      await tapOn(tester, find.text('Continuer'));
      await tapOn(tester, find.text(ImportLabels.change));
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      await tapOn(tester, find.text(ImportLabels.decimalPoint));
      await tapOn(tester, find.text(ImportLabels.seePreview));
      expect(find.text(ImportLabels.misread), findsOneWidget);
      await tapOn(tester, find.text(ImportLabels.back));
      await tapOn(tester, find.text(ImportLabels.decimalComma));
      await tapOn(tester, find.text(ImportLabels.seePreview));
      await tapOn(tester, find.text(ImportLabels.importShort));
      expect(find.text('2 opérations ajoutées'), findsOneWidget);
    },
  );

  testApp(
    'without an account of the budget, the import offers to add one',
    _phone,
    prepare: (repo) async {
      for (final a in (await repo.load()).accounts) {
        if (a.kind != 'tracking') await repo.deleteAccount(a);
      }
    },
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(Prefs.importFile));
      expect(find.text(ImportLabels.noAccount), findsOneWidget);
      expect(find.textContaining('Étape'), findsNothing);
      await tapOn(tester, find.text(ImportLabels.addAccount));
      expect(find.text(BankLabels.manualChoice), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      await tapOn(tester, find.bySemanticsLabel(ImportLabels.exit));
      expect(find.byType(ImportScreen), findsNothing);
    },
  );
}
