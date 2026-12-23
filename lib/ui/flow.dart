import 'package:material_ui/material_ui.dart';

import '../theme/pecule_theme.dart';
import 'icons.dart';
import 'labels.dart';
import 'widgets.dart';

/// One step in the header of the wide layout: its number in a disc, then
/// its name.
class StepDot extends StatelessWidget {
  const StepDot({
    super.key,
    required this.number,
    required this.label,
    required this.past,
    required this.current,
  });

  final int number;
  final String label;
  final bool past;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: current,
      child: Row(
        spacing: 8,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: current
                  ? c.accent
                  : past
                  ? c.accentSoft
                  : c.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: current
                    ? c.onAccent
                    : past
                    ? c.accentText
                    : c.textTertiary,
              ).amount,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: current ? FontWeight.w600 : FontWeight.w500,
              color: current ? c.text : c.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The pane beside the steps on wide layouts: what was chosen so far, and
/// what the next step does.
class FlowSummary extends StatelessWidget {
  const FlowSummary({super.key, required this.rows, required this.next});

  final List<(String, String)> rows;
  final String next;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(left: BorderSide(color: c.line)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              FlowLabels.summary,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            for (final (label, value) in rows)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(
                      label,
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(
                  context.metrics.radiusLarge,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  const CapsLabel(FlowLabels.next),
                  Text(
                    next,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A block of a step, under its caps label.
class LabeledBlock extends StatelessWidget {
  const LabeledBlock(this.label, this.child, {super.key, this.aside});

  final String label;
  final Widget child;

  /// Set at the right of the label, as a hint.
  final String? aside;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (aside == null)
          CapsLabel(label)
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 12,
            children: [
              Expanded(child: CapsLabel(label)),
              Text(
                aside!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        child,
      ],
    );
  }
}

/// A bordered list whose lines are separated by a rule.
class LinedCard extends StatelessWidget {
  const LinedCard({
    super.key,
    required this.children,
    this.large = false,
    this.color,
    this.border = true,
  });

  final List<Widget> children;

  /// With the larger corner radius of the cards that stand alone.
  final bool large;
  final Color? color;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final radius = BorderRadius.circular(large ? m.radiusLarge : m.radius);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: radius,
      ),
      // Over the lines rather than under them: a line with a background of
      // its own, a table header, would cover the border.
      foregroundDecoration: border
          ? BoxDecoration(
              border: Border.all(color: c.line),
              borderRadius: radius,
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: c.line)),
              ),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// The track and knob of an on/off switch.
class SwitchTrack extends StatelessWidget {
  const SwitchTrack(this.value, {super.key});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? c.accent : c.line,
        borderRadius: BorderRadius.circular(13),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 180),
        curve: peculeCurve,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// Shows the value picked and opens the list of the others.
class SelectBox extends StatelessWidget {
  const SelectBox({
    super.key,
    required this.value,
    required this.label,
    required this.onTap,
    this.muted = false,
    this.width = 168,
    this.fontSize = 13.5,
  });

  final String value;

  /// What is being chosen, for screen readers.
  final String label;
  final VoidCallback onTap;
  final bool muted;
  final double? width;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return SizedBox(
      width: width,
      child: Tappable(
        onTap: onTap,
        semanticLabel: FlowLabels.select(label, value),
        child: Container(
          height: m.controlHeight,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
              spacing: 6,
              children: [
                Flexible(
                  fit: width == null ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                      color: muted ? c.textTertiary : c.text,
                    ),
                  ),
                ),
                PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The small radio of a list of exclusive choices.
class RadioDot extends StatelessWidget {
  const RadioDot(this.on, {super.key});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? c.accent : null,
        border: Border.all(
          color: on ? c.accentSoft : c.line,
          width: on ? 4 : 1.5,
        ),
      ),
    );
  }
}

/// The title of a step of the setup, and what it is about.
class StepTitle extends StatelessWidget {
  const StepTitle(this.title, {super.key, this.text});

  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
        ),
        if (text != null)
          Text(
            text!,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: context.colors.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// A warning in a step, read out when it appears.
class WarnNote extends StatelessWidget {
  const WarnNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.warnBackground,
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: PcIcon(PcIcons.warn, size: 16, color: c.warn),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 13, height: 1.4, color: c.warn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
