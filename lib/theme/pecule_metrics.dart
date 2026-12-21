import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Phone and tablet take touch sizes; desktop is pointer-driven and denser.
enum PeculeForm { phone, tablet, desktop }

@immutable
class PeculeMetrics extends ThemeExtension<PeculeMetrics> {
  const PeculeMetrics({
    this.form = PeculeForm.phone,
    this.ios = false,
    required this.radius,
    required this.radiusLarge,
    required this.navHeight,
    required this.barHeight,
    required this.controlHeight,
    required this.rowHeight,
  });

  /// [wide] layouts move navigation to a side rail, so the bottom bar is gone.
  /// [compact] only applies on desktop.
  factory PeculeMetrics.of({
    required PeculeForm form,
    bool ios = false,
    bool wide = false,
    bool compact = false,
  }) {
    final desktop = form == PeculeForm.desktop;
    return PeculeMetrics(
      form: form,
      ios: ios,
      radius: ios ? 10 : 8,
      radiusLarge: ios ? 16 : 12,
      navHeight: wide
          ? 0
          : ios
          ? 76
          : 64,
      barHeight: wide
          ? 60
          : ios
          ? 52
          : 56,
      controlHeight: !desktop
          ? 44
          : compact
          ? 30
          : 34,
      rowHeight: !desktop
          ? 56
          : compact
          ? 36
          : 44,
    );
  }

  final PeculeForm form;

  /// Laid out the iOS way: the navigation tints what is current instead of
  /// lighting a pill behind it.
  final bool ios;

  /// Driven by touch: amounts are typed on a keypad of the app's own.
  bool get touch => form != PeculeForm.desktop;

  final double radius;
  final double radiusLarge;
  final double navHeight;
  final double barHeight;
  final double controlHeight;
  final double rowHeight;

  @override
  PeculeMetrics copyWith() => this;

  @override
  PeculeMetrics lerp(PeculeMetrics? other, double t) {
    if (other == null) return this;
    return PeculeMetrics(
      form: t < 0.5 ? form : other.form,
      ios: t < 0.5 ? ios : other.ios,
      radius: lerpDouble(radius, other.radius, t)!,
      radiusLarge: lerpDouble(radiusLarge, other.radiusLarge, t)!,
      navHeight: lerpDouble(navHeight, other.navHeight, t)!,
      barHeight: lerpDouble(barHeight, other.barHeight, t)!,
      controlHeight: lerpDouble(controlHeight, other.controlHeight, t)!,
      rowHeight: lerpDouble(rowHeight, other.rowHeight, t)!,
    );
  }
}
