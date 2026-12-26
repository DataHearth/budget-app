import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/pecule_theme.dart';
import '../widgets.dart';

/// [color] blended into the muted surface, at [percent] of its strength.
Color softColor(PeculeColors c, Color color, num percent) =>
    Color.lerp(c.surfaceMuted, color, percent / 100)!;

/// A number of a chart: in the amount face, and hidden with the amounts.
class Figure extends StatelessWidget {
  const Figure(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    return Amount.text(text, style: base.amount);
  }
}

/// One line of a chart's tooltip: a key, a value and what it is.
class TipRow {
  const TipRow(
    this.value,
    this.name, {
    this.color,
    this.dashed = false,
    this.box = false,
  });

  final String value;
  final String name;

  /// The key drawn before the value; none without a colour.
  final Color? color;

  /// A dashed line for the key, for an estimate.
  final bool dashed;

  /// A square for the key, for a bar.
  final bool box;
}

class ChartTip {
  const ChartTip(this.title, this.rows);

  final String title;
  final List<TipRow> rows;
}

/// A key of a legend or tooltip: a square for bars, a line for curves.
class LegendKey extends StatelessWidget {
  const LegendKey(
    this.color, {
    super.key,
    this.line = false,
    this.dashed = false,
  });

  final Color color;
  final bool line;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    if (!line) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      );
    }
    return CustomPaint(
      size: const Size(16, 2),
      painter: _KeyPainter(color, dashed),
    );
  }
}

class _KeyPainter extends CustomPainter {
  const _KeyPainter(this.color, this.dashed);

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, 1), Offset(size.width, 1), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 1),
        Offset(math.min(x + 3, size.width), 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_KeyPainter old) =>
      old.color != color || old.dashed != dashed;
}

class TipBox extends StatelessWidget {
  const TipBox(this.tip, {super.key});

  final ChartTip tip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F14201C),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
            BoxShadow(
              color: Color(0x1A14201C),
              blurRadius: 28,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              tip.title,
              style: TextStyle(fontSize: 11, color: c.textTertiary),
            ),
            for (final row in tip.rows)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (row.color != null)
                    LegendKey(row.color!, line: !row.box, dashed: row.dashed),
                  Figure(
                    row.value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.text,
                    ),
                  ),
                  if (row.name.isNotEmpty)
                    Flexible(
                      child: Text(
                        row.name,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Places [child] at the fraction [f] of [span]:
/// from its left edge near the start, from its right edge near the end,
/// centred in between, so that it never runs out of the plot.
Widget _anchored(
  double f,
  double span,
  double offset, {
  double? top,
  double? bottom,
  required Widget child,
}) {
  if (f < 0.22) {
    return Positioned(
      left: offset + f * span,
      top: top,
      bottom: bottom,
      child: child,
    );
  }
  if (f > 0.78) {
    return Positioned(
      right: (1 - f) * span,
      top: top,
      bottom: bottom,
      child: child,
    );
  }
  return Positioned(
    left: offset + f * span,
    top: top,
    bottom: bottom,
    child: FractionalTranslation(
      translation: const Offset(-0.5, 0),
      child: child,
    ),
  );
}

typedef LinePoint = (int, double);

/// A point picked out on a line, with an optional label above it.
typedef LineMark = ({int i, double v, String? text, Color? color});

/// What a line chart draws over [n] positions, valued from [min] to [max].
class LineSpec {
  const LineSpec({
    required this.n,
    required this.max,
    required this.semantics,
    this.min = 0,
    this.solid = const [],
    this.dashed = const [],
    this.ghost = const [],
    this.low = const [],
    this.high = const [],
    this.area = false,
    this.reference,
    this.ticks = const [],
    this.xs = const [],
    this.marks = const [],
    this.tip,
    this.initial,
    this.color,
  });

  final int n;
  final double min;
  final double max;
  final String semantics;

  /// What happened, as a full line.
  final List<LinePoint> solid;

  /// What is expected, dashed.
  final List<LinePoint> dashed;

  /// A line to compare with, in the neutral colour.
  final List<LinePoint> ghost;

  /// The range around [dashed], from [low] to [high].
  final List<LinePoint> low;
  final List<LinePoint> high;

  /// Fills under [solid].
  final bool area;
  final ({double value, String label})? reference;

  /// Grid lines, with their labels in a gutter on the left.
  final List<(double, String)> ticks;
  final List<(int, String)> xs;
  final List<LineMark> marks;
  final ChartTip Function(int i)? tip;

  /// The position whose tooltip shows before the user points at another.
  final int? initial;

  /// Defaults to the accent.
  final Color? color;
}

const _gutter = 50.0;

class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    required this.spec,
    required this.width,
    required this.height,
  });

  final LineSpec spec;
  final double width;
  final double height;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> {
  int? _picked;
  final _focus = FocusNode();
  var _focused = false;

  /// A finger covers the chart and leaves it: what it read goes with it. A
  /// mouse still points at it once its button is up.
  var _finger = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  LineSpec get _spec => widget.spec;

  int get _index {
    final picked = _picked;
    if (picked != null) return math.min(picked, _spec.n - 1);
    return _spec.initial ?? -1;
  }

  double get _gut => _spec.ticks.isEmpty ? 0 : _gutter;

  double get _plotWidth => math.max(1, widget.width - _gut);

  double _x(int i) => _spec.n > 1 ? i / (_spec.n - 1) : 0;

  double _y(double v) {
    final span = _spec.max - _spec.min;
    return ((v - _spec.min) / (span == 0 ? 1 : span)).clamp(0, 1).toDouble();
  }

  void _pick(double dx) {
    if (_spec.n < 1) return;
    final f = (dx / _plotWidth).clamp(0, 1);
    final i = (f * (_spec.n - 1)).round();
    if (i != _picked) setState(() => _picked = i);
  }

  void _lift() {
    if (_finger && _picked != null) setState(() => _picked = null);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => 1,
      LogicalKeyboardKey.arrowLeft => -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    setState(
      () => _picked = (math.max(0, _index) + step).clamp(0, _spec.n - 1),
    );
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spec = _spec;
    final h = widget.height;
    final w = _plotWidth;
    final gut = _gut;
    final color = spec.color ?? c.accent;
    final index = _index;
    final tip = spec.tip != null && index >= 0 ? spec.tip!(index) : null;
    final x = _x(math.max(0, index)) * w;
    final tickStyle = TextStyle(fontSize: 10.5, color: c.textTertiary);

    final plot = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (value, label) in spec.ticks)
          Positioned(
            left: 0,
            right: 0,
            bottom: _y(value) * h,
            child: _Tick(label: label, style: tickStyle),
          ),
        if (spec.reference case final ref?)
          Positioned(
            left: gut,
            right: 0,
            bottom: _y(ref.value) * h,
            child: _DashedRule(color: c.textSecondary, label: ref.label),
          ),
        Positioned(
          left: gut,
          top: 0,
          width: w,
          height: h,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 500),
            builder: (context, fade, child) =>
                Opacity(opacity: fade, child: child),
            child: CustomPaint(
              painter: _LinePainter(
                spec: spec,
                color: color,
                ghost: c.chartOther,
                x: _x,
                y: _y,
              ),
            ),
          ),
        ),
        if (tip != null)
          Positioned(
            left: gut + x,
            top: 0,
            bottom: 0,
            child: Container(width: 1, color: c.textTertiary),
          ),
        for (final m in spec.marks) ...[
          Positioned(
            left: gut + _x(m.i) * w - 5,
            bottom: _y(m.v) * h - 5,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: m.color ?? color,
                shape: BoxShape.circle,
                border: Border.all(color: c.surface, width: 2),
              ),
            ),
          ),
          // The tooltip of the same point says it already, over it.
          if (m.text != null && !(tip != null && m.i == index))
            _anchored(
              _x(m.i),
              w,
              gut,
              bottom: _y(m.v) * h + 10,
              child: Amount.text(
                m.text!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: c.text,
                ),
              ),
            ),
        ],
        if (tip != null)
          Positioned(
            top: 0,
            left: x / w > 0.55 ? null : gut + x + 8,
            right: x / w > 0.55 ? w - x + 8 : null,
            child: TipBox(tip),
          ),
        // What is drawn above comes and goes with the point picked: without a
        // key this area would be rebuilt then, and drop the drag under way.
        Positioned(
          key: const ValueKey('pick'),
          left: gut,
          top: 0,
          width: w,
          height: h,
          child: Semantics(
            label: spec.semantics,
            child: Focus(
              focusNode: _focus,
              onKeyEvent: _key,
              onFocusChange: (on) => setState(() => _focused = on),
              child: MouseRegion(
                cursor: SystemMouseCursors.precise,
                onHover: (e) => _pick(e.localPosition.dx),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    _finger = d.kind != PointerDeviceKind.mouse;
                    _focus.requestFocus();
                    _pick(d.localPosition.dx);
                  },
                  onTapUp: (_) => _lift(),
                  onTapCancel: _lift,
                  onHorizontalDragStart: (d) {
                    _finger = d.kind != PointerDeviceKind.mouse;
                    _pick(d.localPosition.dx);
                  },
                  onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx),
                  onHorizontalDragEnd: (_) => _lift(),
                  onHorizontalDragCancel: _lift,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border:
                          _focused &&
                              FocusManager.instance.highlightMode ==
                                  FocusHighlightMode.traditional
                          ? Border.all(color: c.accent, width: 2)
                          : null,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: h, child: plot),
          if (spec.xs.isNotEmpty)
            SizedBox(
              height: 22,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, label) in spec.xs)
                    _anchored(
                      _x(i),
                      w,
                      gut,
                      top: 6,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 11, color: c.textTertiary),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A grid line with its value just above its left end.
class _Tick extends StatelessWidget {
  const _Tick({required this.label, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Figure(label, style: style),
        ),
        Container(height: 1, color: context.colors.chartGrid),
      ],
    );
  }
}

/// A dashed horizontal rule with a label sitting on it, at its [left] or
/// right end.
class _DashedRule extends StatelessWidget {
  const _DashedRule({
    required this.color,
    required this.label,
    this.left = true,
  });

  final Color color;
  final String label;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 1.5,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _RulePainter(color))),
          Positioned(
            left: left ? 0 : null,
            right: left ? null : 0,
            bottom: 4,
            child: Container(
              color: c.surface,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Amount.text(
                label,
                style: TextStyle(fontSize: 11, color: c.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  const _RulePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 3, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.color != color;
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.spec,
    required this.color,
    required this.ghost,
    required this.x,
    required this.y,
  });

  final LineSpec spec;
  final Color color;
  final Color ghost;
  final double Function(int) x;
  final double Function(double) y;

  Offset _at(LinePoint p, Size size) =>
      Offset(x(p.$1) * size.width, (1 - y(p.$2)) * size.height);

  Path _path(List<LinePoint> points, Size size) {
    final path = Path();
    for (final (k, p) in points.indexed) {
      final o = _at(p, size);
      k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    return path;
  }

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..color = color
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    if (spec.low.isNotEmpty && spec.high.isNotEmpty) {
      final band = _path(spec.high, size);
      for (final p in spec.low.reversed) {
        final o = _at(p, size);
        band.lineTo(o.dx, o.dy);
      }
      band.close();
      canvas.drawPath(band, Paint()..color = color.withValues(alpha: 0.14));
    }
    if (spec.area && spec.solid.isNotEmpty) {
      final area = _path(spec.solid, size)
        ..lineTo(_at(spec.solid.last, size).dx, size.height)
        ..lineTo(_at(spec.solid.first, size).dx, size.height)
        ..close();
      canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.10));
    }
    if (spec.ghost.length > 1) {
      canvas.drawPath(_path(spec.ghost, size), _stroke(ghost, 1.5));
    }
    if (spec.solid.length > 1) {
      canvas.drawPath(_path(spec.solid, size), _stroke(color, 2));
    }
    if (spec.dashed.length > 1) {
      final paint = _stroke(color, 2)..strokeCap = StrokeCap.butt;
      for (final metric in _path(spec.dashed, size).computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 10) {
          canvas.drawPath(
            metric.extractPath(d, math.min(d + 6, metric.length)),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}

/// One slot of a column chart: one bar, or two side by side.
class ColumnItem {
  const ColumnItem({
    required this.label,
    required this.a,
    required this.colorA,
    required this.semantics,
    this.b,
    this.colorB,
    this.value,
    this.tip,
  });

  final String label;
  final double a;
  final Color colorA;
  final double? b;
  final Color? colorB;

  /// Printed above the bars.
  final String? value;
  final String semantics;
  final ChartTip? tip;
}

class ColumnSpec {
  const ColumnSpec({
    required this.items,
    required this.max,
    this.ticks = const [],
    this.reference,
    this.line,
    this.initial,
    this.dim = false,
    this.tipRoom = false,
  });

  final List<ColumnItem> items;
  final double max;
  final List<(double, String)> ticks;
  final ({double value, String label})? reference;

  /// A line over the columns, one value per slot.
  final List<double>? line;
  final int? initial;

  /// Softens the bars that are not picked.
  final bool dim;

  /// Leaves room above the plot for the tooltip.
  final bool tipRoom;
}

class ColumnChart extends StatefulWidget {
  const ColumnChart({
    super.key,
    required this.spec,
    required this.width,
    required this.height,
  });

  final ColumnSpec spec;
  final double width;
  final double height;

  @override
  State<ColumnChart> createState() => _ColumnChartState();
}

class _ColumnChartState extends State<ColumnChart> {
  int? _picked;

  void _pick(int i) {
    if (_picked != i) setState(() => _picked = i);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spec = widget.spec;
    final n = spec.items.length;
    final gut = spec.ticks.isEmpty ? 0.0 : _gutter;
    final w = math.max(1.0, widget.width - gut);
    final h = widget.height;
    final plotRoom = h - MediaQuery.textScalerOf(context).scale(22);
    final slot = w / math.max(1, n);
    final selected = _picked ?? spec.initial ?? -1;
    final room = spec.tipRoom ? _tipRoom : 0.0;
    double y(double v) =>
        (math.max(0, v) / (spec.max == 0 ? 1 : spec.max)) * plotRoom;
    final tickStyle = TextStyle(fontSize: 10.5, color: c.textTertiary);

    Widget bar(double v, Color color, int i, double width, double grow) =>
        Container(
          width: width,
          height: y(v) * grow,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );

    final tipItem = selected >= 0 && selected < n ? spec.items[selected] : null;
    final tipTop = tipItem == null
        ? 0.0
        : y(math.max(tipItem.a, tipItem.b ?? 0));

    final plot = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: peculeCurve,
      builder: (context, grow, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (value, label) in spec.ticks.where((t) => t.$1 > 0))
            Positioned(
              left: 0,
              right: 0,
              bottom: y(value),
              child: _Tick(label: label, style: tickStyle),
            ),
          if (spec.reference case final ref?)
            Positioned(
              left: gut,
              right: 0,
              bottom: y(ref.value),
              child: _DashedRule(
                color: c.textSecondary,
                label: ref.label,
                left: false,
              ),
            ),
          for (final (i, item) in spec.items.indexed)
            Positioned(
              left: gut + i * slot,
              width: slot,
              top: 0,
              bottom: 0,
              child: Semantics(
                button: true,
                selected: i == selected,
                label: item.semantics,
                excludeSemantics: true,
                child: MouseRegion(
                  onEnter: (_) => _pick(i),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _pick(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 3,
                      children: [
                        if (item.value != null &&
                            !(i == selected && item.tip != null))
                          Figure(
                            item.value!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 2,
                          children: [
                            bar(
                              item.a,
                              spec.dim && selected >= 0 && i != selected
                                  ? softColor(c, item.colorA, 42)
                                  : item.colorA,
                              i,
                              math.min(
                                24,
                                slot * (item.b == null ? 0.7 : 0.42),
                              ),
                              grow,
                            ),
                            if (item.b != null)
                              bar(
                                item.b!,
                                item.colorB!,
                                i,
                                math.min(24, slot * 0.42),
                                grow,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (spec.line case final line?) ...[
            Positioned(
              left: gut,
              width: w,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _OverlayLinePainter(
                    points: [
                      for (final (i, v) in line.indexed)
                        Offset((i + 0.5) * slot, h - y(v) * grow),
                    ],
                    color: c.text,
                  ),
                ),
              ),
            ),
            for (final (i, v) in line.indexed)
              Positioned(
                left: gut + (i + 0.5) * slot - 5,
                bottom: y(v) * grow - 5,
                child: IgnorePointer(
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: c.text,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.surface, width: 2),
                    ),
                  ),
                ),
              ),
          ],
          if (tipItem?.tip case final tip?)
            Positioned(
              left: gut,
              right: 0,
              top: -room,
              bottom: 0,
              child: CustomSingleChildLayout(
                delegate: _TipLayout(
                  x: selected < n / 3
                      ? selected * slot
                      : selected >= n - n / 3
                      ? (selected + 1) * slot
                      : (selected + 0.5) * slot,
                  align: selected < n / 3
                      ? -1
                      : selected >= n - n / 3
                      ? 1
                      : 0,
                  above: tipTop + 8,
                ),
                child: TipBox(tip),
              ),
            ),
        ],
      ),
    );

    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: room),
          Container(
            height: h,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.chartGrid)),
            ),
            child: plot,
          ),
          Padding(
            padding: EdgeInsets.only(left: gut, top: 6),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (final (i, item) in spec.items.indexed)
                    Expanded(
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: i == selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: i == selected ? c.text : c.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _tipRoom = 40.0;

/// Puts a tooltip [above] the bottom of its box, at [x]: by its left edge
/// for [align] -1, its right edge for 1, its middle for 0. A tooltip taller
/// than the room left above stops at the top of the box instead of
/// running out of it.
class _TipLayout extends SingleChildLayoutDelegate {
  const _TipLayout({required this.x, required this.align, required this.above});

  final double x;
  final int align;
  final double above;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final left = switch (align) {
      -1 => x,
      1 => x - child.width,
      _ => x - child.width / 2,
    };
    return Offset(
      left.clamp(0, math.max(0, size.width - child.width)).toDouble(),
      math.max(0, size.height - above - child.height),
    );
  }

  @override
  bool shouldRelayout(_TipLayout old) =>
      old.x != x || old.align != align || old.above != above;
}

class _OverlayLinePainter extends CustomPainter {
  const _OverlayLinePainter({required this.points, required this.color});

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = color
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_OverlayLinePainter old) => true;
}

typedef DonutSlice = ({Color color, int value});

/// A ring split into [slices], the picked one standing out.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.slices,
    required this.selected,
    required this.onTap,
    required this.label,
    required this.value,
  });

  final List<DonutSlice> slices;
  final int? selected;
  final ValueChanged<int> onTap;

  /// Shown in the middle: what [value] is.
  final String label;
  final String value;

  static const size = 136.0;

  void _tap(Offset at) {
    const scale = size / 120;
    final d = at - const Offset(size / 2, size / 2);
    final r = d.distance / scale;
    if (r < 34 || r > 61) return;
    var angle = math.atan2(d.dx, -d.dy) / (2 * math.pi);
    if (angle < 0) angle += 1;
    final total = slices.fold(0, (sum, s) => sum + s.value);
    if (total <= 0) return;
    var from = 0.0;
    for (final (i, s) in slices.indexed) {
      final to = from + s.value / total;
      if (angle >= from && angle < to) {
        onTap(i);
        return;
      }
      from = to;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: GestureDetector(
        onTapUp: (d) => _tap(d.localPosition),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 400),
                  curve: peculeCurve,
                  builder: (context, t, _) => Opacity(
                    opacity: ((t - 0.6) / 0.4).clamp(0, 1),
                    child: CustomPaint(
                      painter: _DonutPainter(
                        slices: slices,
                        selected: selected,
                        gap: c.surface,
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 72),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: c.textTertiary),
                      ),
                    ),
                    Figure(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.selected,
    required this.gap,
  });

  final List<DonutSlice> slices;
  final int? selected;
  final Color gap;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold(0, (sum, s) => sum + s.value);
    if (total <= 0) return;
    canvas.scale(size.width / 120);
    const center = Offset(60, 60);
    var from = 0.0;
    for (final (i, s) in slices.indexed) {
      final share = s.value / total;
      final on = i == selected;
      final outer = on ? 59.0 : 56.0;
      const inner = 36.0;
      final sweep = math.min(share, 0.9999) * 2 * math.pi;
      final start = from * 2 * math.pi - math.pi / 2;
      final path = Path()
        ..arcTo(
          Rect.fromCircle(center: center, radius: outer),
          start,
          sweep,
          true,
        )
        ..arcTo(
          Rect.fromCircle(center: center, radius: inner),
          start + sweep,
          -sweep,
          false,
        )
        ..close();
      final faded = selected != null && !on;
      canvas.drawPath(
        path,
        Paint()..color = s.color.withValues(alpha: faded ? 0.45 : 1),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = gap,
      );
      from += share;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}
