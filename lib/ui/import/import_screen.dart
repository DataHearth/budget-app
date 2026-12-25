import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart' show linkedBankOf;
import '../../import/classify.dart';
import '../../import/statement.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/add_account.dart';
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'import_steps.dart';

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
          label: l10n.importStatementFiles,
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

/// How many lines of a file the previews list; the counts cover them all.
const _previewLimit = 200;

/// The width the column mapping keeps when the live preview is beside it.
const _mapWidth = 452.0;

/// From this width of the screen, a desktop shows the live preview beside
/// the column mapping: below it, the preview would be too narrow to read.
const _liveFrom = _mapWidth + 320;

/// Brings a file exported from a bank into an account, in a few steps.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({
    super.key,
    required this.wide,
    required this.desktop,
    required this.accountId,
    required this.onExit,
    required this.onOpenReview,
    required this.onOpenBudget,
    required this.onOpenAccount,
    this.file,
    this.onOpenYnab,
    this.onConnectBank,
  });

  final bool wide;

  /// Runs on a computer: a file can be dropped on the screen, and the
  /// mapping of the columns is previewed live when there is room.
  final bool desktop;

  /// The account the import was opened from, picked to start with.
  final String? accountId;

  /// The file to start with, when it was already picked.
  final PickedStatement? file;
  final VoidCallback onExit;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenBudget;
  final ValueChanged<String> onOpenAccount;
  final VoidCallback? onOpenYnab;
  final VoidCallback? onConnectBank;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  var _step = _Step.file;

  /// The way the last move between steps went, which the new step slides
  /// in from.
  var _forward = true;
  PickedStatement? _file;

  /// Why the file dropped or picked last could not be taken.
  String? _fileProblem;
  var _dragging = false;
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

  /// The last import could not be written.
  var _failed = false;
  var _refusals = 0;
  ImportCounts? _done;

  /// Each step opens at its top, whatever the last one was scrolled to.
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void initState() {
    super.initState();
    if (widget.file case final file?) _read(file);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  bool get _isCsv => _format == StatementFormat.csv;
  bool get _isQif => _format == StatementFormat.qif;

  List<_Step> get _flow => [
    _Step.file,
    if (_isCsv || _isQif) _Step.map,
    _Step.preview,
    _Step.done,
  ];

  void _open(PickedStatement file) => setState(() => _read(file));

  void _read(PickedStatement file) {
    _file = file;
    _fileProblem = null;
    _format = formatOfFile(file.name) ?? _format;
    _encoding = detectEncoding(file.bytes);
    _decode();
  }

  Future<void> _browse() async {
    final file = await ref.read(statementPickerProvider)();
    if (file == null || !mounted) return;
    _open(file);
  }

  Future<void> _drop(List<XFile> files) async {
    setState(() => _dragging = false);
    final file = files.firstOrNull;
    if (file == null) return;
    if (formatOfFile(file.name) == null) {
      setState(() => _fileProblem = l10n.importNotStatement);
      return;
    }
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on Exception {
      if (mounted) setState(() => _fileProblem = l10n.importUnreadableFile);
      return;
    }
    if (mounted) _open((name: file.name, bytes: bytes));
  }

  /// Reads the file anew, cut by [separator] if the user chose one.
  void _decode({String? separator}) {
    _text = decodeStatement(_file!.bytes, _encoding);
    separator ??= detectSeparator(_text);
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
    _ when _file == null => const [],
    StatementFormat.csv => _csv == null ? const [] : readCsv(_cells, _csv!),
    StatementFormat.ofx || StatementFormat.qfx => readOfx(_text),
    StatementFormat.qif => readQif(_text, _qifOrder),
  };

  List<String> get _missing {
    final csv = _csv;
    if (!_isCsv || csv == null) return const [];
    return [
      if (!csv.has(CsvField.date)) l10n.importNeedDate,
      if (!csv.has(CsvField.label)) l10n.importNeedLabel,
      if (!csv.has(CsvField.amount) &&
          !(csv.has(CsvField.debit) && csv.has(CsvField.credit)))
        csv.has(CsvField.debit) || csv.has(CsvField.credit)
            ? l10n.importNeedSplit
            : l10n.importNeedAmount,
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
      setState(() {
        _busy = true;
        _failed = false;
      });
      final int added, merged;
      try {
        (added, merged) = await repo.importStatement(
          account,
          rows,
          pending: _toReview,
        );
      } catch (_) {
        if (mounted) {
          setState(() {
            _busy = false;
            _failed = true;
          });
        }
        return;
      }
      if (_isCsv && _savePreset) {
        try {
          await repo.saveCsvPreset(account.id, _csv!);
        } catch (_) {
          // The lines are in: a layout that could not be kept only means
          // the next file of this account gets its columns guessed again.
        }
      }
      int count(LineStatus s) => rows.where((r) => r.status == s).length;
      _done = (
        added: added,
        merged: merged,
        duplicates: count(LineStatus.duplicate),
        unreadable: count(LineStatus.unreadable),
      );
      _busy = false;
    }
    if (mounted) {
      setState(() {
        _step = next;
        _forward = true;
      });
      _toTop();
    }
  }

  void _back() {
    final index = _flow.indexOf(_step);
    if (index == 0) return widget.onExit();
    setState(() {
      _step = _flow[index - 1];
      _forward = false;
      _failed = false;
    });
    _toTop();
  }

  void _restart() {
    setState(() {
      _forward = _step != _Step.done;
      _step = _Step.file;
      _file = null;
      _fileProblem = null;
      _text = '';
      _cells = const [];
      _csv = null;
      _done = null;
    });
    _toTop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final accounts = [
      for (final a in data.accounts)
        if (!a.deleted && a.closedOn == null && a.kind != 'tracking') a,
    ];
    if (accounts.isEmpty) {
      return _frame(
        context,
        steps: null,
        body: ImportNoAccount(
          onAdd: () =>
              showAddAccount(context, onConnectBank: widget.onConnectBank),
        ),
      );
    }
    final account = accounts.firstWhere(
      (a) => a.id == _accountId,
      orElse: () => accounts.first,
    );
    String? bankOf(AccountRow a) => linkedBankOf(
      a.id,
      connections: data.bankConnections,
      links: data.bankLinks,
    );
    final balances = accountBalances(data);
    final wide = widget.wide;
    final phone = !wide;
    final lines = _lines;
    // While the import runs the budget fills up with these very lines:
    // classifying again would show them all as duplicates for a moment.
    final rows = _step == _Step.done
        ? const <ImportRow>[]
        : classifyLines(
            lines,
            account.id,
            [...data.transactions, for (final d in data.duplicates) d.bank],
            payees: data.payees,
            rules: data.payeeRules,
          );
    int count(LineStatus s) => rows.where((r) => r.status == s).length;
    final toImport = count(LineStatus.fresh) + count(LineStatus.match);
    final flow = _flow;
    final index = flow.indexOf(_step);
    final file = _file;
    final fileMeta = file == null
        ? ''
        : ImportLabels.fileMeta(lines.length, file.bytes.length);
    final canNext = switch (_step) {
      _Step.file => file != null && lines.isNotEmpty,
      _Step.map => _missing.isEmpty,
      _Step.preview => toImport > 0,
      _Step.done => false,
    };
    (String, String) stepName(_Step step) => switch (step) {
      _Step.file => (l10n.commonFile, l10n.importStepFile),
      _Step.map when _isCsv => (
        l10n.importStepColumns,
        l10n.importStepColumnsLong,
      ),
      _Step.map => (l10n.importDateFormat, l10n.importStepDates),
      _Step.preview => (l10n.budgetPreview, l10n.importStepPreview),
      _Step.done => (l10n.commonDone, l10n.commonDone),
    };

    return LayoutBuilder(
      builder: (context, box) {
        final live =
            widget.desktop &&
            wide &&
            _step == _Step.map &&
            _isCsv &&
            box.maxWidth >= _liveFrom;
        final Widget content = switch (_step) {
          _Step.file => ImportFileStep(
            phone: phone,
            dropping: widget.desktop,
            dragging: _dragging,
            fileName: file?.name,
            fileMeta: fileMeta,
            problem:
                _fileProblem ??
                (file != null && lines.isEmpty ? l10n.importNoLines : null),
            format: _format,
            accounts: [
              for (final a in accounts)
                (
                  a,
                  switch (bankOf(a)) {
                    final bank? => l10n.importSynced(bank),
                    null => l10n.importManual,
                  },
                  balances[a.id] ?? 0,
                ),
            ],
            account: account,
            onBrowse: _browse,
            onRemove: _restart,
            onFormat: (f) => setState(() => _format = f),
            onAccount: (a) => setState(() => _accountId = a.id),
            onOpenYnab: widget.onOpenYnab,
          ),
          _Step.map => ImportMapStep(
            phone: phone,
            csv: _isCsv ? _csv : null,
            cells: _cells,
            encoding: _encoding,
            dateOrder: _isCsv ? _csv!.dateOrder : _qifOrder,
            lines: lines,
            missing: _missing,
            refusals: _refusals,
            sample: live ? const [] : rows.take(4).toList(),
            savePreset: _savePreset,
            presetFor: bankOf(account) ?? account.name,
            onCsv: _setCsv,
            onEncoding: (e) => setState(() {
              _encoding = e;
              _decode(separator: _csv?.separator);
            }),
            onDateOrder: (o) => _isCsv
                ? _setCsv(_csv!.copyWith(dateOrder: o))
                : setState(() => _qifOrder = o),
            onSavePreset: () => setState(() => _savePreset = !_savePreset),
          ),
          _Step.preview => ImportPreviewStep(
            phone: phone,
            rows: rows,
            limit: _previewLimit,
            misread: (_isCsv || _isQif) && lines.any((l) => l.misread),
            failed: _failed,
            toReview: _toReview,
            onTarget: (review) => setState(() => _toReview = review),
          ),
          _Step.done => ImportDoneStep(
            phone: phone,
            counts: _done!,
            account: account.name,
            toReview: _toReview,
            presetSaved: _isCsv && _savePreset,
            onMain: _toReview ? widget.onOpenReview : widget.onOpenBudget,
            onAccount: () => widget.onOpenAccount(account.id),
            onRestart: _restart,
          ),
        };

        Widget body = SingleChildScrollView(
          controller: _scroll,
          padding: wide
              ? const EdgeInsets.fromLTRB(28, 24, 28, 28)
              : const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: wide && (_step == _Step.file || _step == _Step.map)
                    ? 560
                    : double.infinity,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: peculeCurve,
                transitionBuilder: (child, animation) => AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) => Opacity(
                    opacity: animation.value,
                    child: Transform.translate(
                      offset: Offset(
                        (1 - animation.value) * (_forward ? 24 : -24),
                        0,
                      ),
                      child: child,
                    ),
                  ),
                  child: child,
                ),
                child: KeyedSubtree(key: ValueKey(_step), child: content),
              ),
            ),
          ),
        );
        if (widget.desktop && _step == _Step.file) {
          body = DropTarget(
            enable: !_busy,
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: (details) => _drop(details.files),
            child: body,
          );
        }

        final bar = _step == _Step.done
            ? null
            : _ActionBar(
                wide: wide,
                fileText: file == null ? '' : '${file.name} · $fileMeta',
                backLabel: index == 0 ? l10n.commonCancel : l10n.commonBack,
                onBack: _busy ? null : _back,
                nextLabel: switch (_step) {
                  _Step.preview when _busy =>
                    phone ? l10n.importBusyShort : l10n.importBusy,
                  _Step.preview when phone && toImport > 0 => l10n.commonImport,
                  _Step.preview => l10n.importAction(toImport),
                  _Step.map => l10n.importSeePreview,
                  _ => l10n.commonContinue,
                },
                busy: _busy,
                onNext: canNext ? () => _next(rows, account) : null,
                onRefused: _step == _Step.map
                    ? () => setState(() => _refusals++)
                    : null,
              );

        final summary = wide && !live && _step != _Step.done
            ? FlowSummary(
                rows: [
                  (l10n.commonFile, file?.name ?? '—'),
                  (l10n.commonType, _format.name.toUpperCase()),
                  (
                    l10n.importSummaryLines,
                    file == null ? '—' : '${lines.length}',
                  ),
                  (l10n.commonAccount, account.name),
                  (
                    l10n.importAfterImport,
                    _toReview ? l10n.commonToReview : l10n.importSummaryDirect,
                  ),
                ],
                next: switch (_step) {
                  _Step.file when _isCsv => l10n.importNextCsv,
                  _Step.file when _isQif => l10n.importNextQif,
                  _Step.file => l10n.importNextStructured,
                  _Step.map => l10n.importNextMap,
                  _ => l10n.importNextPreview,
                },
              )
            : null;

        return _frame(
          context,
          steps: (names: [for (final s in flow) stepName(s)], index: index),
          body: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (live)
                      SizedBox(width: _mapWidth, child: body)
                    else
                      Expanded(child: body),
                    if (live)
                      Expanded(
                        child: ImportLivePreview(
                          rows: rows,
                          limit: _previewLimit,
                        ),
                      ),
                    ?summary,
                  ],
                )
              : body,
          bar: bar,
        );
      },
    );
  }

  /// The header, with where the import stands among its [steps], above the
  /// [body] and the [bar] of actions.
  Widget _frame(
    BuildContext context, {
    required ({List<(String, String)> names, int index})? steps,
    required Widget body,
    Widget? bar,
  }) {
    final c = context.colors;
    final m = context.metrics;
    final Widget screen;
    if (widget.wide) {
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
                  child: Text(
                    l10n.commonImportFile,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Expanded(
                  child: steps == null
                      ? const SizedBox()
                      : Semantics(
                          label: l10n.importSteps,
                          container: true,
                          explicitChildNodes: true,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              spacing: 10,
                              children: [
                                for (final (i, (name, _))
                                    in steps.names.indexed) ...[
                                  if (i > 0)
                                    Container(
                                      width: 28,
                                      height: 1,
                                      color: c.line,
                                    ),
                                  StepDot(
                                    number: i + 1,
                                    label: name,
                                    past: i < steps.index,
                                    current: i == steps.index,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                ),
                SizedBox(
                  width: 96,
                  height: m.controlHeight + 4,
                  child: SecondaryButton(
                    label: l10n.commonClose,
                    onTap: _busy ? null : widget.onExit,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: body),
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
                    label: l10n.commonBackToAccounts,
                    onTap: _busy ? null : widget.onExit,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.commonImportFile,
                        style: const TextStyle(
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
            if (steps != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text(
                      l10n.importStepLine(
                        steps.index + 1,
                        steps.names.length,
                        steps.names[steps.index].$2,
                      ),
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        for (var i = 0; i < steps.names.length; i++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 4,
                              decoration: BoxDecoration(
                                color: i <= steps.index ? c.accent : c.line,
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

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.wide,
    required this.fileText,
    required this.backLabel,
    required this.onBack,
    required this.nextLabel,
    required this.busy,
    required this.onNext,
    required this.onRefused,
  });

  final bool wide;
  final String fileText;
  final String backLabel;
  final VoidCallback? onBack;
  final String nextLabel;
  final bool busy;
  final VoidCallback? onNext;
  final VoidCallback? onRefused;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = PrimaryButton(
      label: nextLabel,
      busy: busy,
      onTap: onNext,
      onRefused: onRefused,
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 20 : 16, vertical: 12),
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
                fileText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              ),
            ),
          SizedBox(
            width: 110,
            child: SecondaryButton(label: backLabel, onTap: onBack),
          ),
          if (wide)
            SizedBox(width: 220, child: next)
          else
            Expanded(child: next),
        ],
      ),
    );
  }
}
