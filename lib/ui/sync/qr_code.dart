import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// Draws [text] as a QR code that fills the square it is given. Black on
/// white whatever the theme: many readers do not see an inverted code.
class QrCodeView extends StatelessWidget {
  const QrCodeView(this.text, {super.key, required this.semanticsLabel});

  final String text;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: semanticsLabel,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: _QrPainter(text)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.text);

  /// The blank margin the standard asks for, in modules.
  static const _margin = 4;

  final String text;

  late final _image = QrImage(QrCode(payload: QrPayload.fromString(text)));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final count = _image.moduleCount;
    final module = size.shortestSide / (count + 2 * _margin);
    final dark = Path();
    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        final start = column;
        while (column < count && _image.isDark(row, column)) {
          column++;
        }
        if (column == start) continue;
        dark.addRect(
          Rect.fromLTRB(
            (_margin + start) * module,
            (_margin + row) * module,
            (_margin + column) * module,
            (_margin + row + 1) * module,
          ),
        );
      }
    }
    canvas.drawPath(
      dark,
      Paint()
        ..color = Colors.black
        // Otherwise a pale line shows between two rows.
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.text != text;
}
