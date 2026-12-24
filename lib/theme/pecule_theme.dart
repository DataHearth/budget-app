import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'pecule_colors.dart';
import 'pecule_metrics.dart';

export 'pecule_colors.dart';
export 'pecule_metrics.dart';

const peculeFontFamily = 'IBM Plex Sans';
const peculeMonoFontFamily = 'IBM Plex Mono';

/// Text size setting, as a zoom factor: small, normal, large.
const peculeTextScales = [0.92, 1.0, 1.1];

/// Driven by a mouse: hovering shows what can be pressed, and the ripple that
/// answers a finger would only run across the whole row at every click.
bool get mouseDriven => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  _ => false,
};

ThemeData peculeTheme({
  required Brightness brightness,
  PeculeAccent accent = PeculeAccent.sarcelle,
  PeculeMetrics? metrics,
}) {
  final colors = PeculeColors.of(brightness, accent: accent);
  final m = metrics ?? PeculeMetrics.of(form: PeculeForm.phone);
  return ThemeData(
    brightness: brightness,
    fontFamily: peculeFontFamily,
    scaffoldBackgroundColor: colors.background,
    dividerColor: colors.line,
    splashFactory: mouseDriven ? NoSplash.splashFactory : null,
    highlightColor: mouseDriven ? Colors.transparent : null,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.accent,
      onPrimary: colors.onAccent,
      secondary: colors.accent,
      onSecondary: colors.onAccent,
      error: colors.bad,
      onError: colors.surface,
      surface: colors.surface,
      onSurface: colors.text,
    ),
    extensions: [colors, m],
  );
}

extension PeculeThemeContext on BuildContext {
  PeculeColors get colors => Theme.of(this).extension<PeculeColors>()!;
  PeculeMetrics get metrics => Theme.of(this).extension<PeculeMetrics>()!;
}

extension PeculeNumberStyle on TextStyle {
  /// Amounts are always mono with tabular figures so columns line up.
  TextStyle get amount => copyWith(
    fontFamily: peculeMonoFontFamily,
    fontFeatures: const [FontFeature.tabularFigures()],
    letterSpacing: -0.02 * (fontSize ?? 14),
  );
}
