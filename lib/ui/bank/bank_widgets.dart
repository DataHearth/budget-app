import 'package:material_ui/material_ui.dart';

import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../panel.dart';
import '../widgets.dart';

/// A block of the bank screens: a bordered card on the surface colour.
class BankSection extends StatelessWidget {
  const BankSection({
    super.key,
    required this.children,
    this.spacing = 12,
    this.padding = const EdgeInsets.all(16),
  });

  final List<Widget> children;
  final double spacing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: children,
      ),
    );
  }
}

/// A caps label over a line of explanation.
class BankHeading extends StatelessWidget {
  const BankHeading(this.label, {super.key, this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        CapsLabel(label),
        if (text != null)
          Text(
            text!,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: context.colors.textTertiary,
            ),
          ),
      ],
    );
  }
}

/// A square of colour holding an icon.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.size = 36,
    this.iconSize = 20,
    this.round = false,
    this.foreground,
    this.background,
  });

  final String icon;
  final double size;
  final double iconSize;
  final bool round;
  final Color? foreground;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? c.accentSoft,
        borderRadius: BorderRadius.circular(
          round ? size / 2 : context.metrics.radius,
        ),
      ),
      child: PcIcon(icon, size: iconSize, color: foreground ?? c.accentText),
    );
  }
}

/// A button drawn as text, in the accent unless told otherwise.
class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color,
    this.semanticLabel,
    this.fontSize = 13.5,
  });

  final String label;
  final VoidCallback? onTap;
  final String? icon;
  final Color? color;
  final String? semanticLabel;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = onTap == null ? c.textTertiary : color ?? c.accentText;
    return Tappable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: ExcludeSemantics(
          excluding: semanticLabel != null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon != null) PcIcon(icon!, size: 16, color: fg),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The accent button with the sync arrows, which turn while [busy].
class SyncButton extends StatelessWidget {
  const SyncButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final lit = onTap != null || busy;
    final fg = lit ? c.onAccent : c.textTertiary;
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      child: Material(
        color: lit ? c.accent : c.surfaceMuted,
        borderRadius: BorderRadius.circular(m.radius),
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: BorderRadius.circular(m.radius),
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight + 4),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                busy
                    ? SyncSpinner(color: fg)
                    : PcIcon(PcIcons.sync, size: 16, color: fg),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A short tag of a state, on a tinted background.
class BankTag extends StatelessWidget {
  const BankTag(
    this.label, {
    super.key,
    required this.fg,
    required this.bg,
    this.icon,
  });

  final String label;
  final Color fg;
  final Color bg;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null) PcIcon(icon!, size: 14, color: fg),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// A note on a tinted background, with its icon.
class BankNote extends StatelessWidget {
  const BankNote(
    this.text, {
    super.key,
    required this.icon,
    required this.fg,
    required this.bg,
  });

  final String text;
  final String icon;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: PcIcon(icon, size: 16, color: fg),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 13, height: 1.5, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
