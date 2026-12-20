import 'package:budget_app/theme/pecule_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('accent changes the accent colours and leaves status colours alone', () {
    final teal = PeculeColors.of(Brightness.light);
    final blue = PeculeColors.of(Brightness.light, accent: PeculeAccent.bleu);
    expect(teal.accent, const Color(0xFF0B6B5A));
    expect(blue.accent, const Color(0xFF1F5FBF));
    expect(blue.bad, teal.bad);
  });

  test('dark theme carries the dark palette', () {
    final theme = peculeTheme(brightness: Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0E1412));
    expect(theme.colorScheme.primary, const Color(0xFF3DD6B0));
    expect(theme.extension<PeculeColors>()!.chartSeries, hasLength(6));
  });

  test('metrics follow form factor, platform and density', () {
    final phone = PeculeMetrics.of(form: PeculeForm.phone);
    expect(
      (phone.controlHeight, phone.rowHeight, phone.navHeight),
      (44, 56, 64),
    );

    final iosPhone = PeculeMetrics.of(form: PeculeForm.phone, ios: true);
    expect(
      (iosPhone.radius, iosPhone.navHeight, iosPhone.barHeight),
      (10, 76, 52),
    );

    final desktop = PeculeMetrics.of(form: PeculeForm.desktop, wide: true);
    expect(
      (desktop.controlHeight, desktop.rowHeight, desktop.navHeight),
      (34, 44, 0),
    );

    final compact = PeculeMetrics.of(
      form: PeculeForm.desktop,
      wide: true,
      compact: true,
    );
    expect((compact.controlHeight, compact.rowHeight), (30, 36));

    final compactPhone = PeculeMetrics.of(
      form: PeculeForm.phone,
      compact: true,
    );
    expect(compactPhone.rowHeight, 56);
  });
}
