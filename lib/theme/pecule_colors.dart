import 'package:material_ui/material_ui.dart';

/// The accent the user picks in the settings. Status colours never follow it.
enum PeculeAccent {
  sarcelle(
    'Sarcelle',
    light: _Accent(0xFF0B6B5A, 0xFFFFFFFF, 0xFFD7ECE6, 0xFF0A5C4E),
    dark: _Accent(0xFF3DD6B0, 0xFF04241C, 0xFF12372E, 0xFF63E2C2),
  ),
  bleu(
    'Bleu',
    light: _Accent(0xFF1F5FBF, 0xFFFFFFFF, 0xFFDCE7F8, 0xFF1A4F9E),
    dark: _Accent(0xFF7FB0FF, 0xFF06203F, 0xFF152B4D, 0xFF9CC2FF),
  ),
  violet(
    'Violet',
    light: _Accent(0xFF6A3FB8, 0xFFFFFFFF, 0xFFE7DFF6, 0xFF57329B),
    dark: _Accent(0xFFB79CFF, 0xFF1E0F45, 0xFF2A1F4D, 0xFFC8B3FF),
  ),
  terracotta(
    'Terracotta',
    light: _Accent(0xFFA8481A, 0xFFFFFFFF, 0xFFF6E1D5, 0xFF8C3A12),
    dark: _Accent(0xFFFF9E6B, 0xFF3A1503, 0xFF45230F, 0xFFFFB48C),
  ),
  graphite(
    'Graphite',
    light: _Accent(0xFF33403A, 0xFFFFFFFF, 0xFFE0E5E1, 0xFF26302B),
    dark: _Accent(0xFFC9D3CD, 0xFF141A17, 0xFF2A332F, 0xFFDDE5E0),
  );

  const PeculeAccent(this.label, {required this._light, required this._dark});

  final String label;
  final _Accent _light;
  final _Accent _dark;
}

class _Accent {
  const _Accent(this.accent, this.onAccent, this.soft, this.text);

  final int accent;
  final int onAccent;
  final int soft;
  final int text;
}

@immutable
class PeculeColors extends ThemeExtension<PeculeColors> {
  const PeculeColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.line,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentText,
    required this.ok,
    required this.okBackground,
    required this.warn,
    required this.warnBackground,
    required this.bad,
    required this.badBackground,
    required this.info,
    required this.infoBackground,
    required this.chartSeries,
    required this.chartOther,
    required this.chartGrid,
    required this.scrim,
  });

  factory PeculeColors.of(
    Brightness brightness, {
    PeculeAccent accent = PeculeAccent.sarcelle,
  }) {
    final dark = brightness == Brightness.dark;
    final a = dark ? accent._dark : accent._light;
    return PeculeColors(
      background: Color(dark ? 0xFF0E1412 : 0xFFF2F4F1),
      surface: Color(dark ? 0xFF161D1A : 0xFFFFFFFF),
      surfaceMuted: Color(dark ? 0xFF1F2824 : 0xFFE8ECE6),
      line: Color(dark ? 0xFF2D3833 : 0xFFD3D9D1),
      text: Color(dark ? 0xFFE8EEEA : 0xFF15201C),
      textSecondary: Color(dark ? 0xFFA9B5AE : 0xFF4E5A54),
      textTertiary: Color(dark ? 0xFF8E9A93 : 0xFF5A655F),
      accent: Color(a.accent),
      onAccent: Color(a.onAccent),
      accentSoft: Color(a.soft),
      accentText: Color(a.text),
      ok: Color(dark ? 0xFF63DBAA : 0xFF0A6247),
      okBackground: Color(dark ? 0xFF123526 : 0xFFD5EFE2),
      warn: Color(dark ? 0xFFF4BE66 : 0xFF7A4300),
      warnBackground: Color(dark ? 0xFF3A2A0C : 0xFFFBE8C2),
      bad: Color(dark ? 0xFFFF9082 : 0xFFA3241B),
      badBackground: Color(dark ? 0xFF42170F : 0xFFFADBD6),
      info: Color(dark ? 0xFFA4BDF4 : 0xFF294A8C),
      infoBackground: Color(dark ? 0xFF18264A : 0xFFDCE6F8),
      chartSeries: dark
          ? const [
              Color(0xFF338CED),
              Color(0xFFE76624),
              Color(0xFF00A888),
              Color(0xFFD28E05),
              Color(0xFFE24D8B),
              Color(0xFF0AAC23),
            ]
          : const [
              Color(0xFF257DE0),
              Color(0xFFF47230),
              Color(0xFF00B894),
              Color(0xFFF2A600),
              Color(0xFFEE7FAC),
              Color(0xFF008A17),
            ],
      chartOther: Color(dark ? 0xFF5E6964 : 0xFF9AA39E),
      chartGrid: Color(dark ? 0xFF26302C : 0xFFE3E7E1),
      scrim: Color(dark ? 0x99000000 : 0x750E1412),
    );
  }

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color line;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentText;
  final Color ok;
  final Color okBackground;
  final Color warn;
  final Color warnBackground;
  final Color bad;
  final Color badBackground;
  final Color info;
  final Color infoBackground;

  /// Fixed order: blue, orange, aqua, yellow, magenta, green.
  final List<Color> chartSeries;
  final Color chartOther;
  final Color chartGrid;
  final Color scrim;

  @override
  PeculeColors copyWith() => this;

  @override
  PeculeColors lerp(PeculeColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return PeculeColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      line: mix(line, other.line),
      text: mix(text, other.text),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      accentText: mix(accentText, other.accentText),
      ok: mix(ok, other.ok),
      okBackground: mix(okBackground, other.okBackground),
      warn: mix(warn, other.warn),
      warnBackground: mix(warnBackground, other.warnBackground),
      bad: mix(bad, other.bad),
      badBackground: mix(badBackground, other.badBackground),
      info: mix(info, other.info),
      infoBackground: mix(infoBackground, other.infoBackground),
      chartSeries: [
        for (var i = 0; i < chartSeries.length; i++)
          mix(chartSeries[i], other.chartSeries[i]),
      ],
      chartOther: mix(chartOther, other.chartOther),
      chartGrid: mix(chartGrid, other.chartGrid),
      scrim: mix(scrim, other.scrim),
    );
  }
}
