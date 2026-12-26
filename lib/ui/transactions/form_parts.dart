import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/calc.dart';
import '../../core/money.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// Moves its child from side to side once each time [count] goes up: a
/// refusal.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count) _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _motion,
      builder: (context, child) {
        final t = _motion.value;
        return Transform.translate(
          offset: Offset(math.sin(t * math.pi * 4) * 6 * (1 - t), 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Three choices side by side, the chosen one on a pill that slides under
/// them.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.label,
    required this.choices,
    required this.selected,
    required this.onPick,
    this.dense = false,
  });

  final String label;
  final List<String> choices;
  final int selected;
  final ValueChanged<int> onPick;

  /// The desktop's smaller version.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final gap = dense ? 2.0 : 4.0;
    final radius = BorderRadius.circular(dense ? 6 : m.radius);
    final height = dense ? m.controlHeight - 6 : 40.0;
    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: EdgeInsets.all(gap),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(dense ? m.radius : m.radiusLarge),
        ),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: peculeCurve,
                alignment: Alignment(
                  choices.length == 1
                      ? 0
                      : -1 + 2 * selected / (choices.length - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / choices.length,
                  heightFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: gap / 2),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: radius,
                        boxShadow: const [
                          BoxShadow(color: Color(0x1F000000), blurRadius: 2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                spacing: gap,
                children: [
                  for (final (i, choice) in choices.indexed)
                    Expanded(
                      child: Tappable(
                        selected: i == selected,
                        onTap: () => onPick(i),
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: dense ? 12 : 8,
                            ),
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontFamily: DefaultTextStyle.of(context)
                                    .style
                                    .fontFamily,
                                fontSize: dense ? 12.5 : 14,
                                fontWeight: FontWeight.w600,
                                color: i == selected ? c.text : c.textSecondary,
                              ),
                              // Shrinks rather than lose its end where a
                              // narrow phone or a large font leaves it short.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(choice, maxLines: 1),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A white card of the form, its rows separated by lines.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == children.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: c.line)),
              ),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// A field of the form on a touch screen, whose value is chosen in a
/// picker: its label, the value or an invitation to choose one, and what
/// the value does underneath.
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.dot,
    this.tag,
    this.below,
    this.active = false,
  });

  final String icon;
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final Color? dot;
  final String? tag;

  /// What the value does, under it.
  final Widget? below;

  /// Its picker is open beside the form.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = value;
    return Tappable(
      radius: 0,
      onTap: onTap,
      selected: active,
      child: Container(
        color: active ? c.accentSoft : null,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            PcIcon(icon, color: c.textTertiary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: c.textTertiary),
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      if (dot case final color?)
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          shown ?? placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: shown == null ? c.accentText : c.text,
                          ),
                        ),
                      ),
                      if (tag case final text?) InfoTag(text),
                    ],
                  ),
                  ?below,
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// What saving does to the money a category has left: [before] and
/// [after], said in red with what to do when it goes below zero.
class ImpactLine extends StatelessWidget {
  const ImpactLine({super.key, required this.before, required this.after});

  final int before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = after < 0 ? c.bad : c.textTertiary;
    return Wrap(
      spacing: 6,
      children: [
        Amount.text(
          after < 0
              ? l10n.transactionOverspend(formatCents(-after))
              : l10n.commonAvailable,
          wrap: true,
          style: TextStyle(fontSize: 12, color: color),
        ),
        Amount.text(
          '${formatCents(before)} → ${formatCents(after)}',
          style: TextStyle(fontSize: 12, color: color).amount,
        ),
      ],
    );
  }
}

/// A short tag in the information colour, as « Selon votre règle ».
class InfoTag extends StatelessWidget {
  const InfoTag(this.text, {super.key, this.dense = false});

  final String text;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.infoBackground,
        borderRadius: BorderRadius.circular(dense ? 5 : 6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: dense ? 11 : 11.5,
          fontWeight: FontWeight.w600,
          color: c.info,
        ),
      ),
    );
  }
}

/// A switch drawn as the design draws it: a track and its knob.
class TrackSwitch extends StatelessWidget {
  const TrackSwitch({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 46,
      height: 28,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: on ? c.accent : c.line,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 200),
        curve: peculeCurve,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// The amount of a touch form, large, with its sign, and the calculation
/// under way beneath it.
class AmountBox extends StatelessWidget {
  const AmountBox({
    super.key,
    required this.label,
    required this.tape,
    required this.sign,
    required this.typing,
    required this.income,
    required this.onTap,
    required this.shake,
    this.error,
  });

  final String label;
  final AmountTape tape;
  final String sign;

  /// The keypad types into it.
  final bool typing;
  final bool income;
  final VoidCallback onTap;
  final int shake;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final symbol = moneyFormat.currency.symbol;
    final figure = formatCents(math.max(0, tape.total), bare: true);
    return Shake(
      count: shake,
      child: Semantics(
        label: l10n.commonAmount,
        value: '$sign$figure $symbol',
        button: true,
        excludeSemantics: true,
        child: Tappable(
          onTap: onTap,
          radius: context.metrics.radiusLarge,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(
                color: error != null
                    ? c.bad
                    : typing
                    ? c.accent
                    : c.line,
              ),
              borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 2,
              children: [
                CapsLabel(label),
                TapeLines(tape),
                Amount.text(
                  '$sign$figure\u00A0$symbol',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: income ? c.ok : c.text,
                  ).amount,
                ),
                if (error case final text?)
                  Text(text, style: TextStyle(fontSize: 12.5, color: c.bad)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The lines of a calculation, one under the other, over what it comes to.
/// Nothing for an amount typed at once.
class TapeLines extends StatelessWidget {
  const TapeLines(this.tape, {super.key});

  final AmountTape tape;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (tape.lines.length < 2) return const SizedBox();
    return ConstrainedBox(
      // Three lines; the latest stay in sight.
      constraints: const BoxConstraints(maxHeight: 66),
      child: SingleChildScrollView(
        reverse: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, line) in tape.lines.indexed)
              SizedBox(
                height: 22,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Amount.text(
                    i == 0
                        ? formatCents(line.minus ? -line.cents : line.cents)
                        : '${line.minus ? '−' : '+'} ${formatCents(line.cents)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: i == tape.lines.length - 1
                          ? c.accentText
                          : c.textSecondary,
                    ).amount,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The keypad amounts are typed on, from their cents: digits, erase, plus and
/// minus to add a line, and « Terminé ». See [AmountTape].
class FormKeypad extends StatelessWidget {
  const FormKeypad({
    super.key,
    required this.onKey,
    required this.operator,
    required this.tall,
    this.cancels = false,
  });

  final ValueChanged<String> onKey;

  /// Whether a key leaves without keeping anything, in place of « 00 ».
  final bool cancels;

  /// The operator of the calculation under way, highlighted.
  final String? operator;

  /// Taller keys, for the tablet's dialog.
  final bool tall;

  static const done = 'done';
  static const cancel = 'cancel';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final gap = tall ? 10.0 : 6.0;
    final keyHeight = tall ? 72.0 : 52.0;
    Widget key(String k, {double? height}) {
      final isOperator = const {
        CalcKey.plus,
        CalcKey.minus,
        CalcKey.erase,
        cancel,
      }.contains(k);
      final isDone = k == done;
      final on = k == operator;
      final label = switch (k) {
        CalcKey.erase => l10n.commonEraseDigit,
        done => l10n.commonDone,
        cancel => l10n.commonCancel,
        CalcKey.plus => l10n.commonAdd,
        CalcKey.minus => l10n.transactionKeypadMinus,
        _ => k,
      };
      final foreground = isDone ? c.onAccent : c.text;
      return Expanded(
        child: Semantics(
          button: true,
          selected: k == CalcKey.plus || k == CalcKey.minus ? on : null,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: isDone
                ? c.accent
                : isOperator
                ? c.surfaceMuted
                : tall
                ? c.surface
                : c.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(m.radiusLarge),
              side: on
                  ? BorderSide(color: c.accent, width: 2)
                  : isOperator || isDone
                  ? BorderSide.none
                  : BorderSide(color: c.line),
            ),
            child: InkWell(
              onTap: () => onKey(k),
              borderRadius: BorderRadius.circular(m.radiusLarge),
              child: SizedBox(
                height: height ?? keyHeight,
                child: Center(
                  child: switch (k) {
                    CalcKey.erase => PcIcon(
                      PcIcons.backspace,
                      size: 24,
                      color: foreground,
                    ),
                    done => PcIcon(PcIcons.check, size: 24, color: foreground),
                    cancel => PcIcon(PcIcons.x, size: 24, color: foreground),
                    _ => Text(
                      k == CalcKey.minus ? '−' : k,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        color: foreground,
                      ).amount,
                    ),
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (cancels) {
      return Row(
        spacing: gap,
        children: [
          for (final column in const [
            ['1', '4', '7', cancel],
            ['2', '5', '8', '0'],
            ['3', '6', '9', CalcKey.erase],
            [CalcKey.plus, CalcKey.minus, done],
          ])
            Expanded(
              child: Column(
                spacing: gap,
                children: [
                  for (final k in column)
                    Row(
                      children: [
                        key(k, height: k == done ? 2 * keyHeight + gap : null),
                      ],
                    ),
                ],
              ),
            ),
        ],
      );
    }
    const keys = [
      '1',
      '2',
      '3',
      CalcKey.erase,
      '4',
      '5',
      '6',
      CalcKey.plus,
      '7',
      '8',
      '9',
      CalcKey.minus,
      '0',
      CalcKey.doubleZero,
      done,
    ];
    return Column(
      spacing: gap,
      children: [
        for (var row = 0; row < 4; row++)
          Row(
            spacing: gap,
            children: [
              // By halves: « Terminé » takes two columns, in line with those
              // above.
              for (final from in [row * 4, row * 4 + 2])
                Expanded(
                  child: Row(
                    spacing: gap,
                    children: [for (final k in keys.skip(from).take(2)) key(k)],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// What is left to spread over the lines of a split: green once nothing
/// is, red otherwise. Tapping it puts the rest on the last line.
class RestChip extends StatelessWidget {
  const RestChip({
    super.key,
    required this.rest,
    required this.onTap,
    required this.shake,
    this.dense = false,
  });

  final int rest;
  final VoidCallback onTap;
  final int shake;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fg, bg) = rest == 0
        ? (c.ok, c.okBackground)
        : (c.bad, c.badBackground);
    final style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: fg,
    );
    return Shake(
      count: shake,
      child: Semantics(
        label: l10n.transactionFillRest,
        value: '${l10n.transactionRest} ${formatCents(rest)}',
        button: true,
        excludeSemantics: true,
        child: Tappable(
          onTap: onTap,
          radius: 6,
          child: Container(
            constraints: BoxConstraints(minHeight: dense ? 26 : 32),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Text(l10n.transactionRest, style: style),
                Amount(rest, style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Splits the amount, right under the category it would otherwise go to.
class SplitButton extends StatelessWidget {
  const SplitButton({super.key, required this.onTap, this.dense = false});

  final VoidCallback onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      radius: dense ? null : 0,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: dense ? context.metrics.controlHeight : 48,
        ),
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 14),
        child: Row(
          spacing: dense ? 6 : 12,
          children: [
            PcIcon(PcIcons.split, size: dense ? 16 : 20, color: c.accentText),
            Expanded(
              child: Text(
                l10n.transactionSplitAcross,
                style: TextStyle(
                  fontSize: dense ? 13 : 14,
                  fontWeight: FontWeight.w600,
                  color: c.accentText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Ajouter une ligne », as the split block ends with.
class AddLineButton extends StatelessWidget {
  const AddLineButton({super.key, required this.onTap, this.dense = false});

  final VoidCallback onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: dense ? context.metrics.controlHeight : 44,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            PcIcon(PcIcons.plus, size: 16, color: c.accentText),
            Text(
              l10n.commonAddLine,
              style: TextStyle(
                fontSize: dense ? 13 : 14,
                fontWeight: FontWeight.w600,
                color: c.accentText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
