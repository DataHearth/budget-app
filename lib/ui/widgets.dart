import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../budget/budget_math.dart';
import '../core/money.dart';
import '../l10n/l10n.dart';
import '../theme/pecule_theme.dart';
import 'icons.dart';

const peculeCurve = Cubic(0.2, 0.8, 0.2, 1);

/// How the keypad of the budget comes up or goes down, and the navigation the
/// other way: the two share the bottom of the screen, so they move as one.
const dockDuration = Duration(milliseconds: 320);
const dockCurve = Curves.fastOutSlowIn;

/// An amount of money: mono, tabular, and blurred while amounts are hidden.
class Amount extends ConsumerWidget {
  const Amount(this.cents, {super.key, this.style, this.plus = false})
    : text = null,
      wrap = false;

  /// A sentence that contains amounts: hidden with them, but set in the
  /// surrounding font. On one line unless it may [wrap].
  const Amount.text(
    String this.text, {
    super.key,
    this.style,
    this.wrap = false,
  }) : cents = 0,
       plus = false;

  final int cents;
  final String? text;
  final TextStyle? style;
  final bool plus;
  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideAmountsProvider);
    final base = DefaultTextStyle.of(context).style.merge(style);
    final label = Text.rich(
      amountSpan(text ?? formatCents(cents, plus: plus)),
      style: text == null ? base.amount : base,
      maxLines: wrap ? null : 1,
      softWrap: wrap,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: hidden ? 7 : 0),
      duration: const Duration(milliseconds: 320),
      curve: peculeCurve,
      builder: (context, sigma, child) => ImageFiltered(
        enabled: sigma > 0.01,
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: child,
      ),
      child: ExcludeSemantics(excluding: hidden, child: label),
    );
  }
}

/// The label of a line as the bank wrote it, in the mono face.
class BankLabelText extends StatelessWidget {
  const BankLabelText(this.text, {super.key, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: peculeMonoFontFamily,
      fontSize: size,
      color: context.colors.textTertiary,
    ),
  );
}

/// Whether the bank's [label] says more than [payee]: a line keeps its label
/// as its payee until the user renames it, and the label would then repeat it.
bool labelBeside(String label, String payee) =>
    label.trim().isNotEmpty && label.trim() != payee;

final _moneySpaces = RegExp('[\u00A0\u202F]+');

/// [text], an amount or a sentence holding amounts, with its money spaces
/// (the narrow one between thousands, the one before the currency) in the
/// text font. Every glyph of the monospace font of amounts is as wide as a
/// digit, so they would open a gap a digit wide; set in the text font, they
/// keep the width they have everywhere else. Elsewhere, a no-op.
InlineSpan amountSpan(String text, {TextStyle? style}) {
  if (!text.contains(_moneySpaces)) return TextSpan(text: text, style: style);
  const spaces = TextStyle(fontFamily: peculeFontFamily);
  final children = <InlineSpan>[];
  var at = 0;
  for (final m in _moneySpaces.allMatches(text)) {
    if (m.start > at) children.add(TextSpan(text: text.substring(at, m.start)));
    children.add(TextSpan(text: m[0], style: spaces));
    at = m.end;
  }
  if (at < text.length) children.add(TextSpan(text: text.substring(at)));
  return TextSpan(style: style, children: children);
}

/// Foreground and background of a category status.
(Color, Color) statusColors(PeculeColors c, CategoryStatus status) {
  return switch (status) {
    CategoryStatus.over => (c.bad, c.badBackground),
    CategoryStatus.under => (c.warn, c.warnBackground),
    CategoryStatus.onTrack ||
    CategoryStatus.funded ||
    CategoryStatus.paused ||
    CategoryStatus.available => (c.ok, c.okBackground),
    CategoryStatus.spent ||
    CategoryStatus.empty => (c.textTertiary, c.surfaceMuted),
    CategoryStatus.card => (c.info, c.infoBackground),
  };
}

Color meterColor(PeculeColors c, CategoryStatus status) {
  return switch (status) {
    CategoryStatus.over => c.bad,
    CategoryStatus.under => c.warn,
    // As funded as any other, but told apart from money still there.
    CategoryStatus.spent => Color.lerp(c.accent, Colors.black, 0.45)!,
    CategoryStatus.card => c.info,
    _ => c.accent,
  };
}

Color hintColor(PeculeColors c, CategoryStatus status) {
  return switch (status) {
    CategoryStatus.over => c.bad,
    CategoryStatus.under => c.warn,
    _ => c.textTertiary,
  };
}

/// The available amount of a category, on the colour of its state. Nothing
/// left, with nothing to do about it, gets no background.
class AvailableTag extends StatelessWidget {
  const AvailableTag(
    this.line, {
    super.key,
    this.fontSize = 15,
    this.height = 28,
  });

  /// On each side of the amount.
  static const padding = 8.0;

  final CategoryBudget line;
  final double fontSize;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = line.status;
    final (fg, bg) = statusColors(c, status);
    final filled =
        line.available > 0 ||
        status == CategoryStatus.over ||
        status == CategoryStatus.under ||
        status == CategoryStatus.card;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: padding),
      decoration: BoxDecoration(
        color: filled ? bg : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        widthFactor: 1,
        child: Amount(
          line.available,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: filled ? fg : c.textTertiary,
          ),
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, this.status, {super.key});

  final String label;
  final CategoryStatus status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = statusColors(context.colors, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class Meter extends StatelessWidget {
  const Meter({
    super.key,
    required this.percent,
    required this.color,
    this.height = 4,
  });

  final int percent;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: ColoredBox(
        color: context.colors.surfaceMuted,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: percent / 100),
            duration: const Duration(milliseconds: 450),
            curve: peculeCurve,
            builder: (context, fill, _) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fill.clamp(0, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small caps label above a block.
class CapsLabel extends StatelessWidget {
  const CapsLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.77,
        color: color ?? context.colors.textTertiary,
      ),
    );
  }
}

/// A tappable area with the design's hover and focus feedback.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.radius,
    this.semanticLabel,
    this.selected,
    this.hover = true,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double? radius;
  final String? semanticLabel;
  final bool? selected;

  /// Lights up under a mouse.
  final bool hover;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: semanticLabel,
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius ?? context.metrics.radius),
          hoverColor: hover
              ? c.surfaceMuted.withValues(alpha: 0.6)
              : Colors.transparent,
          splashColor: c.surfaceMuted,
          highlightColor: mouseDriven
              ? null
              : c.surfaceMuted.withValues(alpha: 0.6),
          focusColor: c.accentSoft,
          child: child,
        ),
      ),
    );
  }
}

class IconAction extends StatelessWidget {
  const IconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 44,
    this.selected,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Tappable(
        onTap: onTap,
        semanticLabel: label,
        selected: selected,
        child: SizedBox.square(
          dimension: size,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: context.colors.textSecondary),
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// Shows its child folded or unfolded, animating the height between both.
class Fold extends StatelessWidget {
  const Fold({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: open ? 1 : 0),
      duration: const Duration(milliseconds: 260),
      curve: peculeCurve,
      builder: (context, factor, child) => factor == 0
          ? const SizedBox(width: double.infinity)
          : ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: factor,
                child: child,
              ),
            ),
      // A folded body must be out of reach of the keyboard and of screen
      // readers, not just invisible.
      child: ExcludeFocus(
        excluding: !open,
        child: ExcludeSemantics(excluding: !open, child: child),
      ),
    );
  }
}

/// How many things wait behind a navigation entry. [soft] sits in a row;
/// otherwise it is drawn solid, to stand out over the corner of an icon.
class CountBadge extends StatelessWidget {
  const CountBadge(
    this.count, {
    super.key,
    this.soft = false,
    this.semanticLabel,
  });

  final int count;
  final bool soft;

  /// Read in place of the bare number. Without it the badge is silent, for
  /// when the entry it sits on already says the count.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = soft ? 20.0 : 18.0;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        height: size,
        constraints: BoxConstraints(minWidth: size),
        padding: EdgeInsets.symmetric(horizontal: soft ? 6 : 5),
        decoration: BoxDecoration(
          color: soft ? c.warnBackground : c.warn,
          borderRadius: BorderRadius.circular(size / 2),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: soft ? 11.5 : 11,
              height: 1,
              fontWeight: soft ? FontWeight.w600 : FontWeight.w700,
              color: soft ? c.warn : c.surface,
            ),
          ),
        ),
      ),
    );
  }
}

class PendingScreen extends StatelessWidget {
  const PendingScreen(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              l10n.commonNotYet,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short confirmation over the bottom of a screen: what was just done.
class ToastPill extends StatelessWidget {
  const ToastPill(this.text, {super.key, this.ok = true});

  final String text;

  /// A check; otherwise a warning.
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.text,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33142019),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            PcIcon(
              ok ? PcIcons.check : PcIcons.warn,
              size: 16,
              color: c.background,
            ),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: c.background,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
