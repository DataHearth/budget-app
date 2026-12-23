import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

/// Stroke icons of the design, as SVG path data on a 24×24 grid.
abstract final class PcIcons {
  static const budget =
      'M18 8V6a1 1 0 0 0-1-1H5.5a2.5 2.5 0 0 0 0 5 M3 7.5V17a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7a2 2 0 0 0-2-2H5.5A2.5 2.5 0 0 1 3 7.5z M16.5 13.5h.01';
  static const accounts =
      'M3 10l9-6 9 6 M5 10v8 M10 10v8 M14 10v8 M19 10v8 M3 20h18';
  static const reports = 'M4 20V10 M10 20V4 M16 20v-7 M21 20H3';
  static const settings = 'M4 7h10 M18 7h2 M4 17h2 M10 17h10 M16 5v4 M8 15v4';
  static const plus = 'M12 5v14 M5 12h14';
  static const bolt = 'M13 3L5 13h6l-1 8 8-10h-6z';
  static const more = 'M5 12h.01 M12 12h.01 M19 12h.01';
  static const backspace = 'M9 5h12v14H9l-6-7z M13 10l4 4 M17 10l-4 4';
  static const upload = 'M12 16V5 M7 9l5-5 5 5 M4 20h16';
  static const search = 'M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14z M20 20l-4-4';
  static const warn = 'M12 4l9 16H3z M12 10v4 M12 17v.5';
  static const shield = 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z';
  static const key =
      'M15 4a5 5 0 1 0 0 10a5 5 0 1 0 0-10z M11.5 12.5L3 21 M6 18l2 2';
  static const swap = 'M7 7h12l-3-3 M17 17H5l3 3';
  static const calendar = 'M4 6h16v14H4z M4 10h16 M8 3v4 M16 3v4';
  static const note = 'M5 4h14v16H5z M8 9h8 M8 13h8 M8 17h5';
  static const circle = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16z';
  static const chevR = 'M9 6l6 6-6 6';
  static const chevL = 'M15 6l-6 6 6 6';
  static const chevD = 'M6 9l6 6 6-6';
  static const back = 'M19 12H5 M11 6l-6 6 6 6';
  static const check = 'M5 12.5l4.5 4.5L19 7.5';
  static const x = 'M6 6l12 12 M18 6L6 18';
  static const sync =
      'M4 12a8 8 0 0 1 14-5l2 2 M20 4v5h-5 M20 12a8 8 0 0 1-14 5l-2-2 M4 20v-5h5';
  static const eye =
      'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z';
  static const eyeOff =
      'M3 3l18 18 M10.6 5.1A10.4 10.4 0 0 1 12 5c6 0 10 7 10 7a17.6 17.6 0 0 1-3.2 3.9 M6.5 6.6C3.7 8.4 2 12 2 12s4 7 10 7c1.7 0 3.2-.5 4.6-1.3 M9.9 9.9a3 3 0 0 0 4.2 4.2';
  static const target =
      'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8z';
  static const repeat =
      'M17 2l4 4-4 4 M3 11V9a3 3 0 0 1 3-3h15 M7 22l-4-4 4-4 M21 13v2a3 3 0 0 1-3 3H3';
  static const inbox = 'M4 13l2-8h12l2 8v6H4z M4 13h5l1 2h4l1-2h5';
  static const clock = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z M12 7v5l3 2';
  static const lock = 'M7 11V8a5 5 0 0 1 10 0v3 M5 11h14v9H5z';
  static const info =
      'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z M12 11v6 M12 7.5v.5';
  static const trash = 'M4 7h16 M9 7V4h6v3 M6 7l1 13h10l1-13 M10 11v6 M14 11v6';
  static const undo = 'M9 7L4 12l5 5 M4 12h11a5 5 0 0 1 0 10h-2';
  static const edit = 'M4 20h4l10-10-4-4L4 16z M13 7l4 4';
  static const minus = 'M5 12h14';
  static const chevU = 'M6 15l6-6 6 6';
  static const menu = 'M4 7h16 M4 12h16 M4 17h16';
  static const download = 'M12 4v11 M7 11l5 5 5-5 M4 20h16';
  static const tag = 'M4 4h8l8 8-8 8-8-8z M8.5 8.5h.01';
  static const devices =
      'M4 6h11v8H4z M2 17h12 M17 9h4a1 1 0 0 1 1 1v8a1 1 0 0 1-1 1h-4a1 1 0 0 1-1-1v-8a1 1 0 0 1 1-1z';
  static const phone = 'M7 3h10v18H7z M11 18h2';
  static const tablet = 'M5 3h14v18H5z M11 18h2';
  static const computer = 'M3 5h18v11H3z M9 20h6 M12 16v4';
  static const grip =
      'M9 6h.01 M15 6h.01 M9 12h.01 M15 12h.01 M9 18h.01 M15 18h.01';
  static const link =
      'M10 14a4 4 0 0 0 6 0l3-3a4 4 0 0 0-6-6l-1 1 M14 10a4 4 0 0 0-6 0l-3 3a4 4 0 0 0 6 6l1-1';
  static const user = 'M12 4a4 4 0 1 0 0 8a4 4 0 1 0 0-8z M4 21a8 8 0 0 1 16 0';
  static const star =
      'M12 4l2.4 5 5.6.8-4 3.9.9 5.5-4.9-2.6-4.9 2.6.9-5.5-4-3.9 5.6-.8z';
  static const flag = 'M6 21V4 M6 4h11l-2 4 2 4H6';
  static const split = 'M4 12h6 M10 12l6-6h4 M10 12l6 6h4';
}

class _PathSink extends PathProxy {
  final path = Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

final _parsed = <String, Path>{};

Path _pathOf(String data) {
  return _parsed.putIfAbsent(data, () {
    final sink = _PathSink();
    writeSvgPathDataToPath(data, sink);
    return sink.path;
  });
}

class PcIcon extends StatelessWidget {
  const PcIcon(
    this.data, {
    super.key,
    this.size = 20,
    this.color,
    this.stroke = 1.8,
    this.fill = false,
  });

  final String data;
  final double size;

  /// On the 24-unit grid of the icon.
  final double stroke;

  /// Defaults to the colour of the surrounding text.
  final Color? color;

  /// Painted inside its outline too, as a closed shape such as a star.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(
          _pathOf(data),
          color ?? DefaultTextStyle.of(context).style.color ?? Colors.black,
          stroke,
          fill,
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.path, this.color, this.stroke, this.fill);

  final Path path;
  final Color color;
  final double stroke;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    if (fill) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.path != path ||
      old.color != color ||
      old.stroke != stroke ||
      old.fill != fill;
}
