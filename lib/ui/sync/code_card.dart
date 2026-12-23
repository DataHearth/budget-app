import 'package:material_ui/material_ui.dart';

import '../../theme/pecule_theme.dart';
import '../labels.dart';
import '../panel.dart';

/// The six digits both devices show, to compare.
class ComparisonDigits extends StatelessWidget {
  const ComparisonDigits(this.code, {super.key, this.fontSize = 30});

  final String code;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      SyncLabels.digits(code),
      semanticsLabel: SyncLabels.spokenDigits(code),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        color: context.colors.text,
      ).amount.copyWith(letterSpacing: fontSize / 10),
    );
  }
}

/// Something under way, read out when it appears.
class PendingLine extends StatelessWidget {
  const PendingLine(this.text, {super.key, this.centered = false});

  final String text;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: centered
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        spacing: 8,
        children: [
          SyncSpinner(color: c.textSecondary),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
