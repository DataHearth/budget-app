import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../data/database.dart';
import '../../import/classify.dart';
import '../../import/statement.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/accounts_screen.dart' show accountType;
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

typedef PickedStatement = ({String name, Uint8List bytes});

Future<PickedStatement?> _pickFile() async {
  final desktop =
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;
  final file = await openFile(
    acceptedTypeGroups: [
      // Phones pick by MIME type, and none is registered for OFX or QIF:
      // filtering there would grey out the very files to import.
      if (desktop)
        XTypeGroup(
          label: 'Relevés bancaires',
          extensions: [for (final f in StatementFormat.values) f.name],
        ),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Overridden in tests, which cannot open the system's file dialog.
final statementPickerProvider = Provider<Future<PickedStatement?> Function()>(
  (ref) => _pickFile,
);

enum _Step { file, map, preview, done }

/// How many lines of a file the preview lists; the counts cover them all.
const _previewLimit = 200;

/// Brings a file exported from a bank into an account, in a few steps.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({
    super.key,
    required this.wide,
    required this.accountId,
    required this.onExit,
    required this.onOpenReview,
    required this.onOpenBudget,
    required this.onOpenAccount,
  });

  final bool wide;

  /// The account the import was opened from, picked to start with.
  final String? accountId;
  final VoidCallback onExit;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenBudget;
  final ValueChanged<String> onOpenAccount;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  var _step = _Step.file;
  PickedStatement? _file;
  var _encoding = StatementEncoding.utf8;
  var _text = '';
  var _format = StatementFormat.csv;
  late String? _accountId = widget.accountId;
  var _cells = const <List<String>>[];
  CsvSettings? _csv;
  var _qifOrder = DateOrder.dayFirst;
  var _savePreset = true;
  var _toReview = true;
  var _busy = false;
  ImportCounts? _done;

  bool get _isCsv => _format == StatementFormat.csv;
  bool get _isQif => _format == StatementFormat.qif;

  List<_Step> get _flow => [
    _Step.file,
    if (_isCsv || _isQif) _Step.map,
    _Step.preview,
    _Step.done,
  ];

  Future<void> _browse() async {
    final file = await ref.read(statementPickerProvider)();
    if (file == null || !mounted) return;
    setState(() {
      _file = file;
      _format = formatOfFile(file.name) ?? _format;
      _encoding = detectEncoding(file.bytes);
      _decode();
    });
  }

  void _decode() {
    _text = decodeStatement(_file!.bytes, _encoding);
    final separator = detectSeparator(_text);
    _cells = splitCsv(_text, separator);
    _csv = guessCsv(_cells, separator);
    _qifOrder = guessDateOrder(qifDates(_text));
  }

  void _setCsv(CsvSettings settings) {
    setState(() {
      if (settings.separator != _csv!.separator) {
        _cells = splitCsv(_text, settings.separator);
        // The columns were mapped for another cut of the file.
        settings = guessCsv(_cells, settings.separator);
      }
      _csv = settings;
    });
  }

  List<StatementLine> get _lines => switch (_format) {
    StatementFormat.csv => _csv == null ? const [] : readCsv(_cells, _csv!),
    StatementFormat.ofx || StatementFormat.qfx => readOfx(_text),
    StatementFormat.qif => readQif(_text, _qifOrder),
  };

  List<String> get _missing {
    final csv = _csv;
    if (!_isCsv || csv == null) return const [];
    return [
      if (!csv.has(CsvField.date)) 'la date',
      if (!csv.has(CsvField.label)) 'le libellé',
      if (!csv.has(CsvField.amount) &&
          !(csv.has(CsvField.debit) && csv.has(CsvField.credit)))
        'le débit et le crédit',
    ];
  }

  Future<void> _next(List<ImportRow> rows, AccountRow account) async {
    final flow = _flow;
    final next = flow[flow.indexOf(_step) + 1];
    final repo = await ref.read(repositoryProvider.future);
    if (_step == _Step.file && _isCsv) {
      final preset = await repo.csvPreset(account.id);
      if (preset != null) {
        final cells = splitCsv(_text, preset.separator);
        final width = cells.fold(0, (w, r) => r.length > w ? r.length : w);
        // A preset saved for another layout of file would map nonsense.
        if (width == preset.columns.length) {
          _cells = cells;
          _csv = preset;
        }
      }
    }
    if (_step == _Step.preview) {
      setState(() => _busy = true);
      final (added, merged) = await repo.importStatement(
        account,
        rows,
        pending: _toReview,
      );
      if (_isCsv && _savePreset) await repo.saveCsvPreset(account.id, _csv!);
      int count(LineStatus s) => rows.where((r) => r.status == s).length;
      _done = (
        added: added,
        merged: merged,
        duplicates: count(LineStatus.duplicate),
        unreadable: count(LineStatus.unreadable),
      );
      _busy = false;
    }
    if (mounted) setState(() => _step = next);
  }

  void _back() {
    final index = _flow.indexOf(_step);
    if (index == 0) return widget.onExit();
    setState(() => _step = _flow[index - 1]);
  }

  void _restart() {
    setState(() {
      _step = _Step.file;
      _file = null;
      _text = '';
      _cells = const [];
      _csv = null;
      _done = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final wide = widget.wide;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final accounts = [
      for (final a in data.accounts)
        if (!a.deleted && a.kind != 'tracking') a,
    ];
    if (accounts.isEmpty) {
      return const PendingScreen('Ajoutez d’abord un compte du budget');
    }
    final account = accounts.firstWhere(
      (a) => a.id == _accountId,
      orElse: () => accounts.first,
    );
    final lines = _lines;
    // While the import runs the budget fills up with these very lines:
    // classifying again would show them all as duplicates for a moment.
    final rows = _step == _Step.done
        ? const <ImportRow>[]
        : classifyLines(lines, account.id, [
            ...data.transactions,
            for (final d in data.duplicates) d.bank,
          ], payees: data.payees);
    int count(LineStatus s) => rows.where((r) => r.status == s).length;
    final toImport = count(LineStatus.fresh) + count(LineStatus.match);
    final flow = _flow;
    final index = flow.indexOf(_step);
    final canNext = switch (_step) {
      _Step.file => _file != null,
      _Step.map => _missing.isEmpty,
      _Step.preview => toImport > 0 && !_busy,
      _Step.done => false,
    };
    String stepName(_Step step, {bool long = false}) => switch (step) {
      _Step.file => long ? 'Choisir le fichier' : 'Fichier',
      _Step.map when _isCsv => long ? 'Associer les colonnes' : 'Colonnes',
      _Step.map => long ? 'Régler le format des dates' : 'Format des dates',
      _Step.preview => long ? 'Vérifier avant d’importer' : 'Aperçu',
      _Step.done => 'Terminé',
    };

    final Widget content = switch (_step) {
      _Step.file => _FileStep(
        file: _file,
        lineCount: lines.length,
        format: _format,
        accounts: accounts,
        balances: accountBalances(data),
        account: account,
        onBrowse: _browse,
        onRemove: _restart,
        onFormat: (f) => setState(() => _format = f),
        onAccount: (a) => setState(() => _accountId = a.id),
      ),
      _Step.map => _MapStep(
        csv: _isCsv ? _csv : null,
        cells: _cells,
        encoding: _encoding,
        dateOrder: _isCsv ? _csv!.dateOrder : _qifOrder,
        missing: _missing,
        sample: rows.take(4).toList(),
        savePreset: _savePreset,
        presetFor: account.name,
        onCsv: _setCsv,
        onEncoding: (e) => setState(() {
          _encoding = e;
          _decode();
        }),
        onDateOrder: (o) => _isCsv
            ? _setCsv(_csv!.copyWith(dateOrder: o))
            : setState(() => _qifOrder = o),
        onSavePreset: () => setState(() => _savePreset = !_savePreset),
      ),
      _Step.preview => _PreviewStep(
        rows: rows,
        wide: wide,
        toReview: _toReview,
        onTarget: (review) => setState(() => _toReview = review),
      ),
      _Step.done => _DoneStep(
        counts: _done!,
        account: account.name,
        toReview: _toReview,
        presetSaved: _isCsv && _savePreset,
        onMain: _toReview ? widget.onOpenReview : widget.onOpenBudget,
        onAccount: () => widget.onOpenAccount(account.id),
        onRestart: _restart,
      ),
    };

    final body = SingleChildScrollView(
      padding: wide
          ? const EdgeInsets.fromLTRB(28, 24, 28, 28)
          : const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide && _step != _Step.preview ? 560 : double.infinity,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: peculeCurve,
            child: KeyedSubtree(key: ValueKey(_step), child: content),
          ),
        ),
      ),
    );

    final bar = _step == _Step.done
        ? null
        : Container(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 20 : 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 8,
              children: [
                if (wide)
                  Expanded(
                    child: Text(
                      _file == null
                          ? ''
                          : '${_file!.name} · ${fileMeta(lines.length, _file!.bytes.length)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ),
                SizedBox(
                  width: 110,
                  child: SecondaryButton(
                    label: index == 0 ? 'Annuler' : 'Retour',
                    onTap: _busy ? null : _back,
                  ),
                ),
                SizedBox(
                  width: wide ? 220 : null,
                  child: PrimaryButton(
                    label: switch (_step) {
                      _Step.preview when _busy => 'Import en cours…',
                      _Step.preview => importAction(toImport),
                      _Step.map => 'Voir l’aperçu',
                      _ => 'Continuer',
                    },
                    onTap: canNext ? () => _next(rows, account) : null,
                  ),
                ).expandedUnless(wide),
              ],
            ),
          );

    final Widget screen;
    if (wide) {
      screen = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 24,
              children: [
                Semantics(
                  header: true,
                  child: const Text(
                    'Importer un fichier',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 10,
                      children: [
                        for (final (i, step) in flow.indexed) ...[
                          if (i > 0)
                            Container(width: 28, height: 1, color: c.line),
                          _StepDot(
                            number: i + 1,
                            label: stepName(step),
                            past: i < index,
                            current: i == index,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: 96,
                  height: m.controlHeight + 4,
                  child: SecondaryButton(label: 'Fermer', onTap: widget.onExit),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: body),
                if (_step != _Step.done)
                  _Summary(
                    rows: [
                      ('Fichier', _file?.name ?? '—'),
                      ('Type', _format.name.toUpperCase()),
                      ('Lignes', _file == null ? '—' : '${lines.length}'),
                      ('Compte', account.name),
                      (
                        'Après l’import',
                        _toReview ? 'À valider' : 'Validation directe',
                      ),
                    ],
                    next: switch (_step) {
                      _Step.file when _isCsv =>
                        'Vous associez les colonnes du fichier aux champs '
                            'd’une opération.',
                      _Step.file when _isQif =>
                        'Vous vérifiez le format des dates, puis l’aperçu.',
                      _Step.file =>
                        'Ce format est structuré : vous passez directement '
                            'à l’aperçu.',
                      _Step.map =>
                        'Vous vérifiez les lignes lues, les doublons et les '
                            'lignes illisibles avant d’importer.',
                      _ =>
                        'Les doublons sont ignorés. Les opérations déjà '
                            'saisies à la main sont fusionnées plutôt que '
                            'dupliquées.',
                    },
                  ),
              ],
            ),
          ),
          ?bar,
        ],
      );
    } else {
      screen = SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: m.barHeight,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.only(left: 4, right: 16),
              child: Row(
                spacing: 4,
                children: [
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: 'Retour aux comptes',
                    onTap: widget.onExit,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: const Text(
                        'Importer un fichier',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    'Étape ${index + 1} sur ${flow.length} · '
                    '${stepName(_step, long: true)}',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                  Row(
                    spacing: 4,
                    children: [
                      for (final i in flow.indexed.map((e) => e.$1))
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= index ? c.accent : c.line,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: body),
            ?bar,
          ],
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _back();
      },
      child: screen,
    );
  }
}

extension on Widget {
  Widget expandedUnless(bool fixed) => fixed ? this : Expanded(child: this);
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.label,
    required this.past,
    required this.current,
  });

  final int number;
  final String label;
  final bool past;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: current,
      child: Row(
        spacing: 8,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: current
                  ? c.accent
                  : past
                  ? c.accentSoft
                  : c.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: current
                    ? c.onAccent
                    : past
                    ? c.accentText
                    : c.textTertiary,
              ).amount,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: current ? FontWeight.w600 : FontWeight.w500,
              color: current ? c.text : c.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.rows, required this.next});

  final List<(String, String)> rows;
  final String next;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(left: BorderSide(color: c.line)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Récapitulatif',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            for (final (label, value) in rows)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(
                      label,
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(
                  context.metrics.radiusLarge,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  const CapsLabel('Ensuite'),
                  Text(
                    next,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [CapsLabel(label), child],
    );
  }
}

/// A bordered list whose lines are separated by a rule.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: c.line)),
              ),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// A few exclusive choices side by side, the chosen one filled.
class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.options,
    required this.value,
    required this.onPick,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Row(
      spacing: 6,
      children: [
        for (final (option, label) in options)
          Expanded(
            child: Tappable(
              selected: option == value,
              onTap: () => onPick(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: m.controlHeight,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: option == value ? c.text : c.surface,
                  border: Border.all(color: option == value ? c.text : c.line),
                  borderRadius: BorderRadius.circular(m.radius),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: option == value ? c.background : c.textSecondary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onTap,
    this.hint,
  });

  final String label;
  final String? hint;
  final bool value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      child: Tappable(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 12,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 44,
                height: 26,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value ? c.accent : c.line,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  curve: peculeCurve,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 14.5)),
                    if (hint != null)
                      Text(
                        hint!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the value picked and opens the list of the others.
class _Select extends StatelessWidget {
  const _Select({
    required this.value,
    required this.label,
    required this.onTap,
    this.muted = false,
    this.width = 168,
  });

  final String value;

  /// What is being chosen, for screen readers.
  final String label;
  final VoidCallback onTap;
  final bool muted;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return SizedBox(
      width: width,
      child: Tappable(
        onTap: onTap,
        semanticLabel: '$label\u00A0: $value. Changer',
        child: Container(
          height: m.controlHeight,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
              spacing: 6,
              children: [
                Flexible(
                  fit: width == null ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: muted ? c.textTertiary : c.text,
                    ),
                  ),
                ),
                PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio(this.on);

  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c.accent : null,
        border: Border.all(
          color: on ? c.accentSoft : c.line,
          width: on ? 4 : 1.5,
        ),
      ),
    );
  }
}

class _Alert extends StatelessWidget {
  const _Alert(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.warnBackground,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: PcIcon(PcIcons.warn, size: 16, color: c.warn),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 13, height: 1.4, color: c.warn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FileStep extends StatelessWidget {
  const _FileStep({
    required this.file,
    required this.lineCount,
    required this.format,
    required this.accounts,
    required this.balances,
    required this.account,
    required this.onBrowse,
    required this.onRemove,
    required this.onFormat,
    required this.onAccount,
  });

  final PickedStatement? file;
  final int lineCount;
  final StatementFormat format;
  final List<AccountRow> accounts;
  final Map<String, int> balances;
  final AccountRow account;
  final VoidCallback onBrowse;
  final VoidCallback onRemove;
  final ValueChanged<StatementFormat> onFormat;
  final ValueChanged<AccountRow> onAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final structured =
        format == StatementFormat.ofx || format == StatementFormat.qfx;
    final picked = file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        if (picked == null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line, width: 1.5),
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Column(
              spacing: 8,
              children: [
                PcIcon(PcIcons.upload, size: 24, color: c.textTertiary),
                const Text(
                  'Choisissez un fichier bancaire',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  'CSV, OFX, QFX ou QIF, exporté depuis le site de votre '
                  'banque.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: c.textSecondary,
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: SecondaryButton(label: 'Parcourir', onTap: onBrowse),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.only(left: 14, right: 6),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(m.radius),
            ),
            child: Row(
              spacing: 12,
              children: [
                PcIcon(PcIcons.note, color: c.accent),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        picked.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ).amount,
                      ),
                      Text(
                        fileMeta(lineCount, picked.bytes.length),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.x),
                  label: 'Retirer le fichier',
                  onTap: onRemove,
                ),
              ],
            ),
          ),
        _Block(
          'Type de fichier',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _Segments(
                options: [
                  for (final f in StatementFormat.values)
                    (f, f.name.toUpperCase()),
                ],
                value: format,
                onPick: onFormat,
              ),
              for (final (name, text, current) in [
                (
                  'OFX · QFX',
                  'Fichiers structurés : rien à associer.',
                  structured,
                ),
                (
                  'QIF',
                  'Les dates peuvent demander un format.',
                  format == StatementFormat.qif,
                ),
                (
                  'CSV',
                  'Vous associez les colonnes une fois, puis vous '
                      'enregistrez le modèle.',
                  format == StatementFormat.csv,
                ),
              ])
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    SizedBox(
                      width: 84,
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: current ? c.accentText : c.textTertiary,
                        ).amount,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        _Block(
          'Importer dans',
          _Card(
            children: [
              for (final a in accounts)
                Tappable(
                  selected: a.id == account.id,
                  onTap: () => onAccount(a),
                  child: Container(
                    color: a.id == account.id ? c.accentSoft : null,
                    constraints: BoxConstraints(minHeight: m.rowHeight),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        _Radio(a.id == account.id),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.name,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                accountType(a),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Amount(
                          balances[a.id] ?? 0,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

const _fieldNames = {
  CsvField.date: 'Date',
  CsvField.label: 'Libellé / tiers',
  CsvField.amount: 'Montant',
  CsvField.debit: 'Débit (sortie)',
  CsvField.credit: 'Crédit (entrée)',
  CsvField.memo: 'Note',
  CsvField.ignore: 'Ignorer',
};

const _separatorNames = {
  ';': 'point-virgule',
  ',': 'virgule',
  '\t': 'tabulation',
};

const _encodingNames = {
  StatementEncoding.utf8: 'UTF-8',
  StatementEncoding.latin1: 'ISO-8859-1',
};

const _dateOrderNames = {
  DateOrder.dayFirst: 'JJ/MM/AAAA',
  DateOrder.monthFirst: 'MM/JJ/AAAA',
  DateOrder.yearFirst: 'AAAA-MM-JJ',
};

class _MapStep extends StatelessWidget {
  const _MapStep({
    required this.csv,
    required this.cells,
    required this.encoding,
    required this.dateOrder,
    required this.missing,
    required this.sample,
    required this.savePreset,
    required this.presetFor,
    required this.onCsv,
    required this.onEncoding,
    required this.onDateOrder,
    required this.onSavePreset,
  });

  /// Null for a QIF file, which only asks for the order of its dates.
  final CsvSettings? csv;
  final List<List<String>> cells;
  final StatementEncoding encoding;
  final DateOrder dateOrder;
  final List<String> missing;
  final List<ImportRow> sample;
  final bool savePreset;
  final String presetFor;
  final ValueChanged<CsvSettings> onCsv;
  final ValueChanged<StatementEncoding> onEncoding;
  final ValueChanged<DateOrder> onDateOrder;
  final VoidCallback onSavePreset;

  void _pickField(BuildContext context, CsvSettings csv, int column) {
    showPicker<CsvField>(
      context,
      title: 'Contenu de la colonne',
      selected: csv.columns[column],
      options: [
        for (final field in CsvField.values)
          PickOption(field, _fieldNames[field]!),
      ],
      onPick: (field) => onCsv(
        csv.copyWith(
          columns: [
            for (final (i, held) in csv.columns.indexed)
              if (i == column)
                field
              // A field is read from one column only.
              else if (held == field)
                CsvField.ignore
              else
                held,
          ],
        ),
      ),
    );
  }

  void _setSplit(CsvSettings csv, bool split) {
    if (split == csv.split) return;
    onCsv(
      csv.copyWith(
        columns: [
          for (final held in csv.columns)
            if (split && held == CsvField.amount)
              CsvField.debit
            else if (!split && held == CsvField.debit)
              CsvField.amount
            else if (!split && held == CsvField.credit)
              CsvField.ignore
            else
              held,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final csv = this.csv;
    final titles = cells.isEmpty ? const <String>[] : cells.first;
    final example = cells.length > 1 && (csv?.header ?? false)
        ? cells[1]
        : titles;
    final unread = sample.any((r) => r.line.date == null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        if (csv != null) ...[
          _Block(
            'Détecté dans le fichier',
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Select(
                  width: null,
                  label: 'Séparateur',
                  value: 'Séparateur : ${_separatorNames[csv.separator]}',
                  onTap: () => showPicker<String>(
                    context,
                    title: 'Séparateur des colonnes',
                    selected: csv.separator,
                    options: [
                      for (final s in csvSeparators)
                        PickOption(s, _separatorNames[s]!),
                    ],
                    onPick: (s) => onCsv(csv.copyWith(separator: s)),
                  ),
                ),
                _Select(
                  width: null,
                  label: 'Encodage',
                  value: 'Encodage : ${_encodingNames[encoding]}',
                  onTap: () => showPicker<StatementEncoding>(
                    context,
                    title: 'Encodage du fichier',
                    selected: encoding,
                    options: [
                      for (final e in StatementEncoding.values)
                        PickOption(e, _encodingNames[e]!),
                    ],
                    onPick: onEncoding,
                  ),
                ),
              ],
            ),
          ),
          _Toggle(
            label: 'La première ligne contient les titres',
            value: csv.header,
            onTap: () => onCsv(csv.copyWith(header: !csv.header)),
          ),
          _Block(
            'Montants',
            _Segments(
              options: const [(true, 'Deux colonnes'), (false, 'Une colonne')],
              value: csv.split,
              onPick: (split) => _setSplit(csv, split),
            ),
          ),
          _Block(
            'Colonnes du fichier',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _Card(
                  children: [
                    for (final (i, field) in csv.columns.indexed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                        child: Row(
                          spacing: 10,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 1,
                                children: [
                                  Text(
                                    csv.header && i < titles.length
                                        ? titles[i]
                                        : 'Colonne ${i + 1}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    i < example.length && example[i].isNotEmpty
                                        ? example[i]
                                        : '(vide)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: c.textTertiary,
                                    ).amount,
                                  ),
                                ],
                              ),
                            ),
                            _Select(
                              label:
                                  'Colonne ${csv.header && i < titles.length ? titles[i] : i + 1}',
                              value: _fieldNames[field]!,
                              muted: field == CsvField.ignore,
                              onTap: () => _pickField(context, csv, i),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (missing.isNotEmpty) _Alert(missingColumns(missing)),
              ],
            ),
          ),
        ],
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  const Text(
                    'Format des dates',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (unread)
                    Text(
                      'Certaines dates ne se lisent pas avec ce format.',
                      style: TextStyle(fontSize: 12.5, color: c.warn),
                    ),
                ],
              ),
            ),
            _Select(
              label: 'Format des dates du fichier',
              value: _dateOrderNames[dateOrder]!,
              onTap: () => showPicker<DateOrder>(
                context,
                title: 'Format des dates',
                selected: dateOrder,
                options: [
                  for (final o in DateOrder.values)
                    PickOption(o, _dateOrderNames[o]!),
                ],
                onPick: onDateOrder,
              ),
            ),
          ],
        ),
        if (csv != null) ...[
          _Block(
            'Séparateur décimal',
            _Segments(
              options: const [
                (true, 'Virgule (23,60)'),
                (false, 'Point (23.60)'),
              ],
              value: csv.decimalComma,
              onPick: (comma) => onCsv(csv.copyWith(decimalComma: comma)),
            ),
          ),
          _Toggle(
            label: 'Inverser le signe des montants',
            hint: 'Si la banque note les dépenses en positif.',
            value: csv.invert,
            onTap: () => onCsv(csv.copyWith(invert: !csv.invert)),
          ),
          _Toggle(
            label: 'Enregistrer comme modèle pour $presetFor',
            value: savePreset,
            onTap: onSavePreset,
          ),
        ],
        if (sample.isNotEmpty)
          _Block(
            sample.length > 1
                ? 'Aperçu des ${sample.length} premières lignes'
                : 'Aperçu de la première ligne',
            _Card(
              children: [
                for (final row in sample)
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      spacing: 10,
                      children: [
                        SizedBox(width: 92, child: _DateText(row.line)),
                        Expanded(
                          child: Text(
                            row.payee,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        _AmountText(row, fontSize: 13.5),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DateText extends StatelessWidget {
  const _DateText(this.line);

  final StatementLine line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final date = line.date;
    return Text(
      date == null ? 'Date illisible' : shortDate(date),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12.5,
        color: date == null ? c.warn : c.textSecondary,
      ),
    );
  }
}

class _AmountText extends StatelessWidget {
  const _AmountText(this.row, {required this.fontSize, this.bold = false});

  final ImportRow row;
  final double fontSize;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = row.line.amount;
    final weight = bold ? FontWeight.w600 : FontWeight.w400;
    if (amount == null) {
      return Text(
        'Montant illisible',
        style: TextStyle(fontSize: fontSize, fontWeight: weight, color: c.warn),
      );
    }
    return Amount(
      amount,
      plus: true,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: row.status == LineStatus.duplicate
            ? c.textTertiary
            : amount > 0
            ? c.ok
            : c.text,
      ),
    );
  }
}

(Color, Color) _statusColors(PeculeColors c, LineStatus status) =>
    switch (status) {
      LineStatus.fresh => (c.ok, c.okBackground),
      LineStatus.match => (c.info, c.infoBackground),
      LineStatus.duplicate => (c.textTertiary, c.surfaceMuted),
      LineStatus.unreadable => (c.warn, c.warnBackground),
    };

class _StatusTag extends StatelessWidget {
  const _StatusTag(this.status);

  final LineStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _statusColors(context.colors, status);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          lineStatusLabel(status),
          maxLines: 1,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

class _PreviewStep extends StatelessWidget {
  const _PreviewStep({
    required this.rows,
    required this.wide,
    required this.toReview,
    required this.onTarget,
  });

  final List<ImportRow> rows;
  final bool wide;
  final bool toReview;
  final ValueChanged<bool> onTarget;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    int count(LineStatus s) => rows.where((r) => r.status == s).length;
    final kept = [
      for (final r in rows)
        if (r.status == LineStatus.fresh || r.status == LineStatus.match)
          r.line,
    ];
    final dates = [
      for (final r in rows)
        if (r.line.date != null) r.line.date!,
    ]..sort();
    int total(bool incoming) => kept.fold(
      0,
      (sum, l) => sum + ((l.amount! > 0) == incoming ? l.amount! : 0),
    );
    final broken =
        rows.isNotEmpty && count(LineStatus.unreadable) == rows.length;
    final targets = [
      for (final (review, title, text) in const [
        (
          true,
          'Envoyer dans «\u00A0À valider\u00A0»',
          'Vous vérifiez chaque opération avant de la valider.',
        ),
        (
          false,
          'Valider directement',
          'Les opérations entrent dans le compte sans passer par la '
              'validation.',
        ),
      ])
        Tappable(
          selected: review == toReview,
          onTap: () => onTarget(review),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: review == toReview ? c.accentSoft : c.surface,
              border: Border.all(
                color: review == toReview ? c.accent : c.line,
                width: review == toReview ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(m.radius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: _Radio(review == toReview),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        if (broken)
          const _Alert(
            'Les lignes sont illisibles avec ces réglages. Revenez à l’étape '
            'précédente pour corriger le format des dates ou le séparateur '
            'décimal.',
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final status in LineStatus.values)
                if (count(status) > 0)
                  () {
                    final (fg, bg) = _statusColors(c, status);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        lineStatusCount(status, count(status)),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: fg,
                        ),
                      ),
                    );
                  }(),
            ],
          ),
        if (dates.isNotEmpty)
          DefaultTextStyle.merge(
            style: TextStyle(fontSize: 13, color: c.textSecondary),
            child: Wrap(
              spacing: 20,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(dateRange(dates.first, dates.last)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Text('Sorties'),
                    Amount(-total(false), style: TextStyle(color: c.text)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Text('Entrées'),
                    Amount(
                      total(true),
                      plus: true,
                      style: TextStyle(color: c.ok),
                    ),
                  ],
                ),
              ],
            ),
          ),
        _Card(
          children: [
            for (final row in rows.take(_previewLimit))
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            row.payee.isEmpty ? '—' : row.payee,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: row.status == LineStatus.duplicate
                                  ? c.textTertiary
                                  : c.text,
                            ),
                          ),
                          Text(
                            row.line.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: c.textTertiary,
                            ).amount,
                          ),
                          Row(
                            spacing: 8,
                            children: [
                              _DateText(row.line),
                              _StatusTag(row.status),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _AmountText(row, fontSize: 15, bold: true),
                  ],
                ),
              ),
          ],
        ),
        Text(
          linesRead(rows.length, shown: _previewLimit),
          style: TextStyle(fontSize: 12.5, color: c.textTertiary),
        ),
        _Block(
          'Après l’import',
          wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [for (final t in targets) Expanded(child: t)],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: targets,
                ),
        ),
      ],
    );
  }
}

class _DoneStep extends StatelessWidget {
  const _DoneStep({
    required this.counts,
    required this.account,
    required this.toReview,
    required this.presetSaved,
    required this.onMain,
    required this.onAccount,
    required this.onRestart,
  });

  final ImportCounts counts;
  final String account;
  final bool toReview;
  final bool presetSaved;
  final VoidCallback onMain;
  final VoidCallback onAccount;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 56),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.okBackground,
                    shape: BoxShape.circle,
                  ),
                  child: PcIcon(PcIcons.check, size: 24, color: c.ok),
                ),
              ),
              Text(
                importDoneTitle(counts.added),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                importDoneText(
                  counts,
                  account: account,
                  toReview: toReview,
                  presetSaved: presetSaved,
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: toReview
                    ? 'Ouvrir «\u00A0À valider\u00A0»'
                    : 'Voir le budget',
                onTap: onMain,
              ),
              SecondaryButton(label: 'Voir le compte', onTap: onAccount),
              Tappable(
                onTap: onRestart,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  child: Text(
                    'Autre fichier',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
