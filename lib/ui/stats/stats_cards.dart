import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';
import 'charts.dart';
import 'stats_export.dart';

/// One cell of a card's table, with what an export writes for it.
class Cell {
  const Cell(this.text, {String? csv, this.figure = false}) : csv = csv ?? text;

  /// An amount: whole euros on touch layouts, cents on a desktop, always
  /// cents in an export.
  Cell.money(int cents, {required bool desktop})
    : text = desktop ? formatCents(cents) : formatEuros(cents),
      csv = csvCents(cents),
      figure = true;

  final String text;
  final String csv;

  /// Set in the amount face.
  final bool figure;
}

/// The figures of a card as a table: what the chart shows, for those who
/// read numbers better than shapes, and what an export writes.
class StatTable {
  const StatTable({
    required this.header,
    required this.rows,
    required this.widths,
    this.footer,
  });

  final List<String> header;
  final List<List<Cell>> rows;
  final List<Cell>? footer;

  /// Share of the width of each column; the first is left-aligned, the
  /// others right-aligned.
  final List<double> widths;

  CsvTable csv(String title) => (
    title: title,
    header: header,
    rows: [
      for (final row in [...rows, ?footer]) [for (final c in row) c.csv],
    ],
  );
}

/// One adjustable or stated assumption behind an estimate.
class Hypothesis {
  const Hypothesis(this.label, {this.value, this.what, this.minus, this.plus});

  final String label;

  /// Shown between the minus and plus buttons; none for a plain statement.
  final String? value;

  /// What the buttons change, read by screen readers.
  final String? what;
  final VoidCallback? minus;
  final VoidCallback? plus;
}

typedef CardStatus = ({String text, Color color, String icon});

/// What a card holds. Everything but [id] and [title] is optional, so that
/// one frame serves every card of both views.
class StatCard {
  const StatCard({
    required this.id,
    required this.title,
    this.say = '',
    this.tag,
    this.big,
    this.bigIsFigure = true,
    this.status,
    this.span = 1,
    this.top = const [],
    this.legend = const [],
    this.chart,
    this.rowsTitle,
    this.rows,
    this.rowsAreChart = false,
    this.table,
    this.tableOnly = false,
    this.export,
    this.hypotheses = const [],
    this.onMore,
  });

  final String id;
  final String title;

  /// One sentence that says what the card shows.
  final String say;
  final String? tag;
  final String? big;
  final bool bigIsFigure;
  final CardStatus? status;

  /// Columns of the grid the card takes, at most as many as there are.
  final int span;

  /// Shown whatever the card shows: figures, a switch.
  final List<Widget> top;

  /// Keys of the chart, hidden with it.
  final List<(Widget, String)> legend;
  final Widget Function(double width)? chart;
  final String? rowsTitle;
  final Widget Function(double width)? rows;

  /// The rows are the chart: the table replaces them.
  final bool rowsAreChart;
  final StatTable? table;

  /// Only the table is shown, without a switch.
  final bool tableOnly;

  /// Written by an export when the card has no table of its own.
  final StatTable? export;
  final List<Hypothesis> hypotheses;
  final VoidCallback? onMore;
}

/// Lays [cards] out in [columns] columns, each row as tall as its tallest
/// card, filling the gaps a wide card leaves with the next cards that fit.
class CardGrid extends StatelessWidget {
  const CardGrid({
    super.key,
    required this.columns,
    required this.gap,
    required this.cards,
    required this.tables,
    required this.onTable,
  });

  final int columns;
  final double gap;
  final List<StatCard> cards;
  final Set<String> tables;
  final ValueChanged<String> onTable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final column = (width - gap * (columns - 1)) / columns;
        final rows = <List<(int, StatCard)>>[];
        final used = <int>[];
        for (final (i, card) in cards.indexed) {
          final span = math.min(card.span, columns);
          final row = used.indexWhere((u) => u + span <= columns);
          if (row < 0) {
            rows.add([(i, card)]);
            used.add(span);
          } else {
            rows[row].add((i, card));
            used[row] += span;
          }
        }
        Widget frame(int i, StatCard card, {required bool stretch}) {
          final span = math.min(card.span, columns);
          final w = column * span + gap * (span - 1);
          return SizedBox(
            width: w,
            child: _Entrance(
              index: i,
              child: StatCardView(
                card: card,
                width: w,
                stretch: stretch,
                table: card.tableOnly || tables.contains(card.id),
                onTable: () => onTable(card.id),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (final row in rows)
              row.length == 1
                  ? frame(row.single.$1, row.single.$2, stretch: false)
                  : IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: gap,
                        children: [
                          for (final (i, card) in row)
                            frame(i, card, stretch: true),
                        ],
                      ),
                    ),
          ],
        );
      },
    );
  }
}

/// Cards come in one after the other.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = math.min(index * 40, 320);
    final total = delay + 300;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, t, child) {
        final local = ((t * total - delay) / 300).clamp(0.0, 1.0);
        final eased = peculeCurve.transform(local);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - eased)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class StatCardView extends StatelessWidget {
  const StatCardView({
    super.key,
    required this.card,
    required this.width,
    required this.stretch,
    required this.table,
    required this.onTable,
  });

  final StatCard card;
  final double width;

  /// Sits in a row with others, as tall as the tallest: the links go to
  /// the bottom.
  final bool stretch;
  final bool table;
  final VoidCallback onTable;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inner = width - 34;
    final desktop = context.metrics.controlHeight < 44;
    final footer = <Widget>[
      if (card.table != null && !card.tableOnly)
        _LinkButton(
          label: table ? l10n.statsShowChart : l10n.statsShowTable,
          icon: table ? PcIcons.reports : PcIcons.menu,
          leading: true,
          selected: table,
          onTap: onTable,
        ),
      if (card.onMore != null)
        _LinkButton(
          label: l10n.statsMore,
          icon: PcIcons.chevR,
          onTap: card.onMore!,
        ),
    ];
    final status = card.status;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        card.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    if (card.tag != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.infoBackground,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          card.tag!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.info,
                          ),
                        ),
                      ),
                  ],
                ),
                if (card.big != null)
                  card.bigIsFigure
                      ? Figure(card.big!, style: _bigStyle)
                      : Text(
                          card.big!,
                          style: _bigStyle.copyWith(
                            fontFamily: peculeMonoFontFamily,
                          ),
                        ),
                if (card.say.isNotEmpty)
                  Amount.text(
                    card.say,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                    wrap: true,
                  ),
                if (status != null)
                  Row(
                    spacing: 6,
                    children: [
                      PcIcon(status.icon, size: 16, color: status.color),
                      Expanded(
                        child: Text(
                          status.text,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: status.color,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            ...card.top,
            if (card.legend.isNotEmpty && !table)
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  for (final (key, label) in card.legend)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        key,
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            if (card.chart != null && !table) card.chart!(inner),
            if (card.rows != null && !(table && card.rowsAreChart))
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  if (card.rowsTitle != null) CapsLabel(card.rowsTitle!),
                  card.rows!(inner),
                ],
              ),
            if (table && card.table != null)
              TableView(card.table!, width: inner),
            if (card.hypotheses.isNotEmpty)
              _Hypotheses(card.hypotheses, desktop: desktop),
            if (footer.isNotEmpty) ...[
              if (stretch) const Spacer(),
              Wrap(spacing: 16, runSpacing: 4, children: footer),
            ],
          ],
        ),
      ),
    );
  }
}

const _bigStyle = TextStyle(
  fontSize: 30,
  fontWeight: FontWeight.w600,
  height: 1.15,
);

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.leading = false,
    this.selected,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;
  final bool leading;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final children = [
      Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.accentText,
        ),
      ),
      PcIcon(icon, size: 16, color: c.accentText),
    ];
    return Tappable(
      onTap: onTap,
      selected: selected,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: context.metrics.controlHeight < 44 ? 30 : 44,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: leading ? children.reversed.toList() : children,
        ),
      ),
    );
  }
}

class _Hypotheses extends StatelessWidget {
  const _Hypotheses(this.items, {required this.desktop});

  final List<Hypothesis> items;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = desktop ? 30.0 : 44.0;
    Widget step(String icon, String label, VoidCallback? onTap) => Tappable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: PcIcon(icon, size: 16),
      ),
    );
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          CapsLabel(l10n.statsHypotheses),
          for (final h in items)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Amount.text(
                      h.label,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: c.textSecondary,
                      ),
                      wrap: true,
                    ),
                  ),
                  if (h.value != null) ...[
                    step(PcIcons.minus, l10n.statsDecrease(h.what!), h.minus),
                    SizedBox(
                      width: 74,
                      child: Center(
                        child: Figure(
                          h.value!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    step(PcIcons.plus, l10n.statsIncrease(h.what!), h.plus),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class TableView extends StatelessWidget {
  const TableView(this.table, {super.key, required this.width});

  final StatTable table;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rowHeight = context.metrics.rowHeight;
    final total = table.widths.fold(0.0, (a, b) => a + b);
    final columns = [for (final share in table.widths) width * share / total];
    double pad(int i) => columns[i] < 96 ? 6 : 12;
    Widget line(
      List<Widget> cells, {
      required double height,
      bool border = true,
    }) => Container(
      height: height,
      decoration: BoxDecoration(
        border: border ? Border(bottom: BorderSide(color: c.line)) : null,
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            SizedBox(
              width: columns[i],
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: pad(i)),
                child: Align(
                  alignment: i == 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: cell,
                ),
              ),
            ),
        ],
      ),
    );

    // What is too wide for its column on a narrow phone is set smaller
    // rather than cut.
    Widget fit(Widget child, int i) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
      child: child,
    );

    final headStyle = DefaultTextStyle.of(context).style.merge(
      TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.77,
        color: c.textTertiary,
      ),
    );
    final scaler = MediaQuery.textScalerOf(context);
    // A heading goes on two lines between its words; only a word wider
    // than its column is set smaller.
    Widget head(String label, int i) {
      final upper = label.toUpperCase();
      final widest = upper
          .split(' ')
          .map(
            (word) => (TextPainter(
              text: TextSpan(text: word, style: headStyle),
              textDirection: TextDirection.ltr,
              textScaler: scaler,
            )..layout()).width,
          )
          .fold(0.0, math.max);
      final text = Text(
        upper,
        maxLines: 2,
        textAlign: i == 0 ? TextAlign.left : TextAlign.right,
        style: headStyle,
      );
      return widest <= columns[i] - 2 * pad(i) ? text : fit(text, i);
    }

    Widget text(Cell cell, int i, {bool bold = false}) {
      final style = TextStyle(
        fontSize: 13.5,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      );
      if (cell.figure) return fit(Figure(cell.text, style: style), i);
      if (i > 0) return fit(Text(cell.text, style: style), i);
      return Text(
        cell.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line([
          for (final (i, h) in table.header.indexed) head(h, i),
        ], height: 38),
        for (final row in table.rows)
          line([
            for (final (i, cell) in row.indexed) text(cell, i),
          ], height: rowHeight),
        if (table.footer case final footer?)
          line([
            for (final (i, cell) in footer.indexed) text(cell, i, bold: true),
          ], height: rowHeight),
      ],
    );
  }
}

/// A line of a list with a bar under it: a ranking, a budget kept, a goal.
class BarRow extends StatelessWidget {
  const BarRow({
    super.key,
    required this.name,
    required this.figure,
    required this.width,
    this.figureIsAmount = true,
    this.percent,
    this.bar,
    this.sub,
    this.sub2,
    this.note,
  });

  final String name;
  final String figure;
  final bool figureIsAmount;
  final double width;
  final String? percent;

  /// Shares of the width, in percent: filled, over, and the track left.
  final ({double fill, Color color, double over, double rest})? bar;
  final String? sub;
  final String? sub2;
  final CardStatus? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bar = this.bar;
    final figStyle = const TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (percent != null)
                Figure(
                  percent!,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              figureIsAmount
                  ? Figure(figure, style: figStyle)
                  : Text(figure, style: figStyle),
            ],
          ),
          if (bar != null)
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 8,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 450),
                    curve: peculeCurve,
                    builder: (context, grow, _) {
                      double px(double share) =>
                          math.max(0, share) / 100 * width * grow;
                      final fill = px(bar.fill);
                      final over = px(bar.over);
                      final overAt = fill + (fill > 0 ? 2 : 0);
                      final restAt = overAt + over + (over > 0 ? 2 : 0);
                      return Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: fill,
                            child: ColoredBox(color: bar.color),
                          ),
                          if (over > 0)
                            Positioned(
                              left: overAt,
                              top: 0,
                              bottom: 0,
                              width: over,
                              child: ColoredBox(color: c.bad),
                            ),
                          Positioned(
                            left: restAt,
                            top: 0,
                            bottom: 0,
                            width: px(bar.rest),
                            child: ColoredBox(color: c.surfaceMuted),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          if (sub != null)
            Amount.text(
              sub!,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: c.textTertiary,
              ),
              wrap: true,
            ),
          if (sub2 != null)
            Amount.text(
              sub2!,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: c.textSecondary,
              ),
              wrap: true,
            ),
          if (note case final note?)
            Row(
              spacing: 5,
              children: [
                PcIcon(note.icon, size: 16, color: note.color),
                Flexible(
                  child: Amount.text(
                    note.text,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: note.color,
                    ),
                    wrap: true,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// [children] in as many columns of at least [min] wide as [width] holds.
class RowGrid extends StatelessWidget {
  const RowGrid({
    super.key,
    required this.width,
    required this.children,
    this.min,
  });

  final double width;
  final double? min;
  final List<Widget Function(double width)> children;

  static const gap = 28.0;

  @override
  Widget build(BuildContext context) {
    final least = math.min(min ?? double.infinity, width);
    final columns = math.max(1, ((width + gap) / (least + gap)).floor());
    final each = (width - gap * (columns - 1)) / columns;
    return Wrap(
      spacing: gap,
      children: [
        for (final child in children) SizedBox(width: each, child: child(each)),
      ],
    );
  }
}

/// Small figures side by side: what the card is about, in numbers.
class Tiles extends StatelessWidget {
  const Tiles({super.key, required this.width, required this.tiles});

  final double width;
  final List<({String label, String value, String sub})> tiles;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const gap = 8.0;
    final columns = math.max(
      1,
      math.min(tiles.length, ((width + gap) / (96 + gap)).floor()),
    );
    Widget tile(({String label, String value, String sub}) t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(context.metrics.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 3,
        children: [
          CapsLabel(t.label),
          Figure(
            t.value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          Amount.text(
            t.sub,
            wrap: true,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
    // A row of tiles is as tall as its tallest, like the cells of a grid.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (var i = 0; i < tiles.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                for (var k = i; k < i + columns; k++)
                  Expanded(
                    child: k < tiles.length ? tile(tiles[k]) : const SizedBox(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Two to five choices in a track, the picked one raised.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onPick,
    this.label,
    this.expand = false,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onPick;
  final String? label;

  /// Takes the whole width, the choices sharing it.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final height = context.metrics.controlHeight < 44 ? 28.0 : 38.0;
    const textStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
    // The choices share the track equally, as wide as the longest.
    final widest = labels
        .map(
          (l) => (TextPainter(
            text: TextSpan(
              text: l,
              style: DefaultTextStyle.of(context).style.merge(textStyle),
            ),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout()).width,
        )
        .fold(0.0, math.max);
    final buttons = [
      for (final (i, text) in labels.indexed)
        Tappable(
          onTap: () => onPick(i),
          selected: i == selected,
          radius: 6,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: peculeCurve,
            height: height,
            width: expand ? null : widest.ceilToDouble() + 28,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: i == selected ? c.surface : null,
              borderRadius: BorderRadius.circular(6),
              boxShadow: i == selected
                  ? const [
                      BoxShadow(
                        color: Color(0x24000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              style: textStyle.copyWith(
                color: i == selected ? c.text : c.textSecondary,
              ),
            ),
          ),
        ),
    ];
    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          spacing: 2,
          children: [for (final b in buttons) expand ? Expanded(child: b) : b],
        ),
      ),
    );
  }
}
