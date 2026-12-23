import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../import/classify.dart';
import '../../import/statement.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import '../ynab/ynab_entry.dart';

/// Below this width the preview lists its lines as cards, not as a table.
const _previewTableFrom = 480.0;

/// From this width the table of the preview gives the bank's label a column
/// of its own.
const _labelColumnFrom = 760.0;

/// A few exclusive choices side by side, the chosen one filled.
class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.options,
    required this.value,
    required this.onPick,
    required this.phone,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onPick;
  final bool phone;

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
                height: phone ? 44 : m.controlHeight,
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
                    fontSize: phone ? 14 : 13,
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
    required this.fontSize,
    this.hint,
  });

  final String label;
  final String? hint;
  final bool value;
  final VoidCallback onTap;
  final double fontSize;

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
              SwitchTrack(value),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(label, style: TextStyle(fontSize: fontSize)),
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

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onTap,
    required this.fontSize,
  });

  final String label;
  final bool value;
  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      checked: value,
      child: Tappable(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 18,
                  child: Checkbox(
                    value: value,
                    onChanged: (_) => onTap(),
                    activeColor: c.accent,
                    checkColor: c.onAccent,
                    side: BorderSide(color: c.textTertiary, width: 1.5),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: fontSize)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shakes its child sideways each time [count] goes up.
class _Shake extends StatelessWidget {
  const _Shake({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: count == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(-4 * math.sin(2 * math.pi * t), 0),
        child: child,
      ),
      child: child,
    );
  }
}

/// The dashed outline of the place a file is dropped on.
class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _width = 1.5;
  static const _dash = 5.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(_width / 2),
          Radius.circular(radius),
        ),
      );
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        dashes.addPath(metric.extractPath(at, at + _dash), Offset.zero);
      }
    }
    canvas.drawPath(
      dashes,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width,
    );
  }

  @override
  bool shouldRepaint(_DashedBorder old) =>
      old.color != color || old.radius != radius;
}

/// The file being imported, once picked.
class PickedFileCard extends StatelessWidget {
  const PickedFileCard({
    super.key,
    required this.name,
    required this.meta,
    required this.onRemove,
  });

  final String name;
  final String meta;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      key: ValueKey(name),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: peculeCurve,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - t)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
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
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ).amount,
                  ),
                  Text(
                    meta,
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            IconAction(
              icon: const PcIcon(PcIcons.x),
              label: ImportLabels.removeFile,
              onTap: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class ImportFileStep extends StatelessWidget {
  const ImportFileStep({
    super.key,
    required this.phone,
    required this.dropping,
    required this.dragging,
    required this.fileName,
    required this.fileMeta,
    required this.problem,
    required this.format,
    required this.accounts,
    required this.account,
    required this.onBrowse,
    required this.onRemove,
    required this.onFormat,
    required this.onAccount,
    required this.onOpenYnab,
  });

  final bool phone;

  /// A file can be dropped on the screen, as on a desktop.
  final bool dropping;

  /// A file is being dragged over the screen.
  final bool dragging;
  final String? fileName;
  final String fileMeta;

  /// Why the file chosen cannot be imported.
  final String? problem;
  final StatementFormat format;

  /// Each account of the budget, with where its lines come from and its
  /// balance.
  final List<(AccountRow, String, int)> accounts;
  final AccountRow account;
  final VoidCallback onBrowse;
  final VoidCallback onRemove;
  final ValueChanged<StatementFormat> onFormat;
  final ValueChanged<AccountRow> onAccount;
  final VoidCallback? onOpenYnab;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final fontSize = phone ? 15.0 : 13.5;
    final structured =
        format == StatementFormat.ofx || format == StatementFormat.qfx;
    final name = fileName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: phone ? 18 : 20,
      children: [
        CustomPaint(
          foregroundPainter: _DashedBorder(
            color: dragging ? c.accent : c.line,
            radius: m.radiusLarge,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: dragging ? c.accentSoft : c.surface,
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Column(
              spacing: 8,
              children: [
                PcIcon(
                  PcIcons.upload,
                  size: 24,
                  color: dragging ? c.accentText : c.textTertiary,
                ),
                Text(
                  dropping ? ImportLabels.dropTitle : ImportLabels.pickTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  ImportLabels.dropText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: c.textSecondary,
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: SecondaryButton(
                    label: dropping
                        ? ImportLabels.browseDesktop
                        : ImportLabels.browse,
                    onTap: onBrowse,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (name != null)
          PickedFileCard(name: name, meta: fileMeta, onRemove: onRemove),
        if (problem case final problem?) WarnNote(problem),
        LabeledBlock(
          ImportLabels.fileType,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _Segments(
                phone: phone,
                options: [
                  for (final f in StatementFormat.values)
                    (f, f.name.toUpperCase()),
                ],
                value: format,
                onPick: onFormat,
              ),
              LinedCard(
                border: false,
                color: Colors.transparent,
                children: [
                  for (final (title, text, current) in [
                    (
                      ImportLabels.structuredFormats,
                      ImportLabels.structuredHelp,
                      structured,
                    ),
                    (
                      StatementFormat.qif.name.toUpperCase(),
                      ImportLabels.qifHelp,
                      format == StatementFormat.qif,
                    ),
                    (
                      StatementFormat.csv.name.toUpperCase(),
                      ImportLabels.csvHelp,
                      format == StatementFormat.csv,
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          SizedBox(
                            width: 84,
                            child: Text(
                              title,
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
                    ),
                ],
              ),
            ],
          ),
        ),
        LabeledBlock(
          ImportLabels.importInto,
          LinedCard(
            children: [
              for (final (a, source, balance) in accounts)
                Tappable(
                  selected: a.id == account.id,
                  onTap: () => onAccount(a),
                  child: Container(
                    color: a.id == account.id ? c.accentSoft : null,
                    constraints: BoxConstraints(
                      minHeight: phone ? 56 : m.controlHeight + 14,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        RadioDot(a.id == account.id),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.name,
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                source,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Amount(
                          balance,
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
        if (onOpenYnab case final open?) YnabEntry.fromImport(onTap: open),
      ],
    );
  }
}

class ImportMapStep extends StatelessWidget {
  const ImportMapStep({
    super.key,
    required this.phone,
    required this.csv,
    required this.cells,
    required this.encoding,
    required this.dateOrder,
    required this.lines,
    required this.missing,
    required this.refusals,
    required this.sample,
    required this.savePreset,
    required this.presetFor,
    required this.onCsv,
    required this.onEncoding,
    required this.onDateOrder,
    required this.onSavePreset,
  });

  final bool phone;

  /// Null for a QIF file, which only asks for the order of its dates.
  final CsvSettings? csv;
  final List<List<String>> cells;
  final StatementEncoding encoding;
  final DateOrder dateOrder;
  final List<StatementLine> lines;
  final List<String> missing;

  /// How many times « Voir l'aperçu » was pressed while columns lacked.
  final int refusals;

  /// The first lines as read, unless the live preview shows them beside.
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
      title: ImportLabels.columnContent,
      selected: csv.columns[column],
      options: [
        for (final field in CsvField.values)
          PickOption(field, ImportLabels.fields[field]!),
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
    final fontSize = phone ? 15.0 : 13.5;
    final selectWidth = phone ? 168.0 : 176.0;
    final selectFont = phone ? 14.0 : 13.0;
    final titles = cells.isEmpty ? const <String>[] : cells.first;
    final example = cells.length > 1 && (csv?.header ?? false)
        ? cells[1]
        : titles;
    final unread = lines.any((l) => l.date == null && !l.blank);
    final read = lines.where((l) => l.date != null).firstOrNull;
    bool titled(int i) => csv!.header && i < titles.length;
    String columnName(int i) =>
        titled(i) ? titles[i] : ImportLabels.column(i + 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: phone ? 18 : 20,
      children: [
        if (csv != null) ...[
          LabeledBlock(
            ImportLabels.detected,
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final text in [
                  ImportLabels.separator(
                    ImportLabels.separators[csv.separator]!,
                  ),
                  ImportLabels.encoding(ImportLabels.encodings[encoding]!),
                ])
                  Container(
                    constraints: const BoxConstraints(minHeight: 28),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: c.surfaceMuted,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          text,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                Tappable(
                  onTap: () => _showReading(
                    context,
                    csv: csv,
                    encoding: encoding,
                    onCsv: onCsv,
                    onEncoding: onEncoding,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ImportLabels.change,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: c.accentText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _Toggle(
            label: ImportLabels.headerRow,
            fontSize: fontSize,
            value: csv.header,
            onTap: () => onCsv(csv.copyWith(header: !csv.header)),
          ),
          LabeledBlock(
            ImportLabels.amounts,
            _Segments(
              phone: phone,
              options: [
                (
                  true,
                  phone ? ImportLabels.splitPhone : ImportLabels.splitWide,
                ),
                (false, ImportLabels.single),
              ],
              value: csv.split,
              onPick: (split) => _setSplit(csv, split),
            ),
          ),
          LabeledBlock(
            ImportLabels.fileColumns,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                LinedCard(
                  children: [
                    for (final (i, field) in csv.columns.indexed)
                      Container(
                        constraints: BoxConstraints(minHeight: phone ? 60 : 52),
                        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                        child: Row(
                          spacing: 10,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 1,
                                children: [
                                  Text(
                                    columnName(i),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: fontSize,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    i < example.length && example[i].isNotEmpty
                                        ? example[i]
                                        : ImportLabels.emptyCell,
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
                            PcIcon(
                              PcIcons.chevR,
                              size: 16,
                              color: c.textTertiary,
                            ),
                            SelectBox(
                              width: selectWidth,
                              fontSize: selectFont,
                              label: ImportLabels.column(
                                titled(i) ? titles[i] : i + 1,
                              ),
                              value: ImportLabels.fields[field]!,
                              muted: field == CsvField.ignore,
                              onTap: () => _pickField(context, csv, i),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (missing.isNotEmpty)
                  _Shake(
                    count: refusals,
                    child: WarnNote(ImportLabels.missing(missing)),
                  ),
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
                  Text(
                    ImportLabels.dateFormat,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (unread)
                    Text(
                      ImportLabels.datesUnread,
                      style: TextStyle(fontSize: 12.5, color: c.warn),
                    )
                  else if (read != null)
                    Text(
                      ImportLabels.dateExample(read.dateText, read.date!),
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                ],
              ),
            ),
            SelectBox(
              width: selectWidth,
              fontSize: selectFont,
              label: ImportLabels.dateFormatOf,
              value: ImportLabels.dateOrders[dateOrder]!,
              onTap: () => showPicker<DateOrder>(
                context,
                title: ImportLabels.dateFormat,
                selected: dateOrder,
                options: [
                  for (final o in DateOrder.values)
                    PickOption(o, ImportLabels.dateOrders[o]!),
                ],
                onPick: onDateOrder,
              ),
            ),
          ],
        ),
        if (csv != null) ...[
          LabeledBlock(
            ImportLabels.decimal,
            _Segments(
              phone: phone,
              options: const [
                (true, ImportLabels.decimalComma),
                (false, ImportLabels.decimalPoint),
              ],
              value: csv.decimalComma,
              onPick: (comma) => onCsv(csv.copyWith(decimalComma: comma)),
            ),
          ),
          _Toggle(
            label: ImportLabels.invert,
            hint: ImportLabels.invertHint,
            fontSize: fontSize,
            value: csv.invert,
            onTap: () => onCsv(csv.copyWith(invert: !csv.invert)),
          ),
          _CheckRow(
            label: ImportLabels.savePreset(presetFor),
            fontSize: fontSize,
            value: savePreset,
            onTap: onSavePreset,
          ),
        ],
        if (sample.isNotEmpty)
          LabeledBlock(
            ImportLabels.sample(sample.length),
            LinedCard(
              children: [
                for (final row in sample)
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      spacing: 10,
                      children: [
                        SizedBox(
                          width: 92,
                          child: _LineDate(row.line, fontSize: 13),
                        ),
                        Expanded(
                          child: Text(
                            row.payee,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        _LineAmount(row, fontSize: 13.5),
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

/// Lets the user correct how the file is cut into columns and decoded.
Future<void> _showReading(
  BuildContext context, {
  required CsvSettings csv,
  required StatementEncoding encoding,
  required ValueChanged<CsvSettings> onCsv,
  required ValueChanged<StatementEncoding> onEncoding,
}) {
  var separator = csv.separator;
  return showPanel(
    context,
    (context) => StatefulBuilder(
      builder: (context, setState) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelHeader(title: ImportLabels.readingTitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                LabeledBlock(
                  ImportLabels.separatorTitle,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in csvSeparators)
                        ChoicePill(
                          label: ImportLabels.separators[s]!,
                          selected: s == separator,
                          onTap: () {
                            setState(() => separator = s);
                            onCsv(csv.copyWith(separator: s));
                          },
                        ),
                    ],
                  ),
                ),
                LabeledBlock(
                  ImportLabels.encodingTitle,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in StatementEncoding.values)
                        ChoicePill(
                          label: ImportLabels.encodings[e]!,
                          selected: e == encoding,
                          onTap: () {
                            setState(() => encoding = e);
                            onEncoding(e);
                          },
                        ),
                    ],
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

class _LineDate extends StatelessWidget {
  const _LineDate(this.line, {this.fontSize = 12.5, this.lines = 1});

  final StatementLine line;
  final double fontSize;

  /// How many lines « Date illisible » may take in a narrow column.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final date = line.date;
    return Text(
      date == null ? ImportLabels.dateUnread : shortDate(date),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: fontSize,
        color: date == null ? c.warn : c.textSecondary,
      ),
    );
  }
}

class _LineAmount extends StatelessWidget {
  const _LineAmount(this.row, {required this.fontSize, this.bold = false});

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
        ImportLabels.amountUnread,
        maxLines: 2,
        textAlign: TextAlign.end,
        overflow: TextOverflow.ellipsis,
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
          ImportLabels.status(status),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

/// A column of a [_Table]: of a fixed [width], or sharing what is left by
/// its [flex].
typedef _Column = ({String head, double? width, int flex, bool end});

_Column _fixed(String head, double width, {bool end = false}) =>
    (head: head, width: width, flex: 0, end: end);

_Column _flex(String head, int flex, {bool end = false}) =>
    (head: head, width: null, flex: flex, end: end);

class _Table extends StatelessWidget {
  const _Table({required this.columns, required this.rows});

  final List<_Column> columns;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget line(List<Widget> cells, {double? height}) => Container(
      constraints: BoxConstraints(
        minHeight: height ?? context.metrics.rowHeight,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            () {
              final column = columns[i];
              final padded = Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: column.end
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: cell,
                ),
              );
              return column.width == null
                  ? Expanded(flex: column.flex, child: padded)
                  : SizedBox(width: column.width, child: padded);
            }(),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(height: 38, [
          for (final column in columns)
            Semantics(header: true, child: CapsLabel(column.head)),
        ]),
        for (final row in rows) line(row),
      ],
    );
  }
}

class ImportPreviewStep extends StatelessWidget {
  const ImportPreviewStep({
    super.key,
    required this.phone,
    required this.rows,
    required this.limit,
    required this.misread,
    required this.failed,
    required this.toReview,
    required this.onTarget,
  });

  final bool phone;
  final List<ImportRow> rows;

  /// How many lines are listed; the counts cover them all.
  final int limit;

  /// Some lines hold a date or an amount the settings could not read.
  final bool misread;

  /// The last attempt to import could not be written.
  final bool failed;
  final bool toReview;
  final ValueChanged<bool> onTarget;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final fontSize = phone ? 15.0 : 13.5;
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
    final shown = rows.take(limit).toList();
    final targets = [
      for (final (review, title, text) in const [
        (true, ImportLabels.toReview, ImportLabels.toReviewText),
        (false, ImportLabels.direct, ImportLabels.directText),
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
                  child: RadioDot(review == toReview),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: fontSize,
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

    Widget payee(ImportRow row, {double? size}) => Text(
      row.payee.isEmpty ? '—' : row.payee,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w500,
        color: row.status == LineStatus.duplicate ? c.textTertiary : c.text,
      ),
    );
    Widget label(ImportRow row) => Text(
      row.line.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 11.5, color: c.textTertiary).amount,
    );

    final cards = LinedCard(
      large: true,
      children: [
        for (final row in shown)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      payee(row, size: 15),
                      if (labelBeside(row.line.label, row.payee)) label(row),
                      Row(
                        spacing: 8,
                        children: [
                          _LineDate(row.line),
                          Flexible(child: _StatusTag(row.status)),
                        ],
                      ),
                    ],
                  ),
                ),
                _LineAmount(row, fontSize: 15, bold: true),
              ],
            ),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: phone ? 18 : 20,
      children: [
        if (failed) const WarnNote(ImportLabels.importFailed),
        if (misread) const WarnNote(ImportLabels.misread),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final status in LineStatus.values)
              if (count(status) > 0)
                () {
                  final (fg, bg) = _statusColors(c, status);
                  return Container(
                    constraints: const BoxConstraints(minHeight: 30),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${count(status)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ).amount,
                              ),
                              TextSpan(
                                text:
                                    ' ${ImportLabels.statusCount(status, count(status))}',
                              ),
                            ],
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: fg,
                          ),
                        ),
                      ],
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
                Text(ImportLabels.dateRange(dates.first, dates.last)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Text(ImportLabels.outflows),
                    Amount(-total(false), style: TextStyle(color: c.text)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Text(ImportLabels.inflows),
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
        if (phone)
          cards
        else
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < _previewTableFrom) return cards;
              // Narrower, the bank's label goes under the payee.
              final split = box.maxWidth >= _labelColumnFrom;
              return _Table(
                columns: [
                  _fixed(ImportLabels.date, 100),
                  if (split) _flex(ImportLabels.bankLabel, 3),
                  _flex(ImportLabels.payee, 2),
                  _fixed(ImportLabels.amount, 124, end: true),
                  _fixed(ImportLabels.state, 176),
                ],
                rows: [
                  for (final row in shown)
                    [
                      _LineDate(row.line, fontSize: 13, lines: 2),
                      if (split) label(row),
                      if (split)
                        payee(row, size: 13.5)
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 1,
                            children: [
                              payee(row, size: 13.5),
                              if (labelBeside(row.line.label, row.payee))
                                label(row),
                            ],
                          ),
                        ),
                      _LineAmount(row, fontSize: 13.5, bold: true),
                      _StatusTag(row.status),
                    ],
                ],
              );
            },
          ),
        Text(
          ImportLabels.linesRead(rows.length, shown: limit),
          style: TextStyle(fontSize: 12.5, color: c.textTertiary),
        ),
        LabeledBlock(
          ImportLabels.afterImport,
          phone
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: targets,
                )
              : IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [for (final t in targets) Expanded(child: t)],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Beside the column mapping on a desktop: every line as the settings read
/// it, updated as they change.
class ImportLivePreview extends StatelessWidget {
  const ImportLivePreview({super.key, required this.rows, required this.limit});

  final List<ImportRow> rows;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: ImportLabels.live,
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(left: BorderSide(color: c.line)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: const Text(
                          ImportLabels.live,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      ImportLabels.liveText(rows.length),
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              _Table(
                columns: [
                  _flex(ImportLabels.number, 9),
                  _flex(ImportLabels.date, 20),
                  _flex(ImportLabels.payee, 43),
                  _flex(ImportLabels.amount, 28, end: true),
                ],
                rows: [
                  for (final (i, row) in rows.take(limit).indexed)
                    [
                      Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          color: c.textTertiary,
                        ).amount,
                      ),
                      _LineDate(row.line, fontSize: 13),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 1,
                          children: [
                            Text(
                              row.payee.isEmpty ? row.line.label : row.payee,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (labelBeside(row.line.label, row.payee))
                              Text(
                                row.line.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.textTertiary,
                                ).amount,
                              ),
                          ],
                        ),
                      ),
                      _LineAmount(row, fontSize: 13.5, bold: true),
                    ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ImportDoneStep extends StatelessWidget {
  const ImportDoneStep({
    super.key,
    required this.phone,
    required this.counts,
    required this.account,
    required this.toReview,
    required this.presetSaved,
    required this.onMain,
    required this.onAccount,
    required this.onRestart,
  });

  final bool phone;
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
        padding: EdgeInsets.only(top: phone ? 56 : 72),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: peculeCurve,
                  builder: (context, t, child) => Opacity(
                    opacity: t.clamp(0, 1),
                    child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
                  ),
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
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  ImportLabels.doneTitle(counts.added),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                ImportLabels.doneText(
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
                    ? ImportLabels.openReview
                    : phone
                    ? ImportLabels.seeBudget
                    : ImportLabels.backToBudget,
                onTap: onMain,
              ),
              SecondaryButton(
                label: phone
                    ? ImportLabels.seeAccount
                    : ImportLabels.seeAccountWide,
                onTap: onAccount,
              ),
              Tappable(
                onTap: onRestart,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  child: Text(
                    ImportLabels.another,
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

/// Shown in place of the steps when the budget has no account to import
/// into.
class ImportNoAccount extends StatelessWidget {
  const ImportNoAccount({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Center(
                child: PcIcon(
                  PcIcons.accounts,
                  size: 28,
                  color: c.textTertiary,
                ),
              ),
              const Text(
                ImportLabels.noAccount,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              Text(
                ImportLabels.noAccountText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              PrimaryButton(label: ImportLabels.addAccount, onTap: onAdd),
            ],
          ),
        ),
      ),
    );
  }
}
