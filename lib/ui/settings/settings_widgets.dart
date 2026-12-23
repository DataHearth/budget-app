import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../panel.dart';
import '../widgets.dart';

/// A titled block of settings: a caps label, an optional note, then its rows
/// in a card. A [form] card lays its fields out with room between them.
class SettingsBlock extends StatelessWidget {
  const SettingsBlock({
    super.key,
    required this.title,
    required this.children,
    this.note,
    this.form = false,
    this.columns = 1,
  });

  final String title;
  final String? note;
  final List<Widget> children;
  final bool form;

  /// Fields side by side in a [form] card, on a large screen.
  final int columns;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    Widget body;
    if (form) {
      final rows = <Widget>[];
      for (var i = 0; i < children.length; i += columns) {
        final slice = children.skip(i).take(columns).toList();
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              for (final child in slice) Expanded(child: child),
              for (var k = slice.length; k < columns; k++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
      body = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: rows,
        ),
      );
    } else {
      body = Column(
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
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Semantics(header: true, child: CapsLabel(title)),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              note!,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: c.textSecondary,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radiusLarge),
          ),
          clipBehavior: Clip.antiAlias,
          child: body,
        ),
      ],
    );
  }
}

/// A label and its description, with what acts on it at the end. The end
/// goes under the text when the row is too narrow for both.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.label,
    this.description,
    this.warning,
    this.trailing,
    this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  final String label;
  final String? description;

  /// What goes wrong with it, under the description.
  final String? warning;
  final Widget? trailing;
  final Color? color;

  /// Inside a card's border by default; none where the row stands alone.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: color ?? c.text,
          ),
        ),
        if (description != null)
          Text(
            description!,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: c.textTertiary,
            ),
          ),
        if (warning != null)
          Text(
            warning!,
            style: TextStyle(fontSize: 12.5, height: 1.4, color: c.warn),
          ),
      ],
    );
    return Container(
      constraints: BoxConstraints(
        minHeight: context.metrics.controlHeight + 16,
      ),
      padding: padding,
      alignment: Alignment.centerLeft,
      child: trailing == null ? text : _TextThenControl(text, trailing!),
    );
  }
}

/// The text, and the control at its end while the text keeps at least
/// [_minText] pixels; under it otherwise.
class _TextThenControl extends MultiChildRenderObjectWidget {
  _TextThenControl(Widget text, Widget control)
    : super(children: [text, control]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTextThenControl();
}

const _minText = 150.0;
const _across = 12.0;
const _down = 8.0;

class _TextThenControlData extends ContainerBoxParentData<RenderBox> {}

class _RenderTextThenControl extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TextThenControlData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TextThenControlData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TextThenControlData) {
      child.parentData = _TextThenControlData();
    }
  }

  /// Where the text and the control go, and the size they take, for
  /// [constraints]; [layout] sizes a child, laying it out or not.
  (Offset, Offset, Size) _arrange(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) layout,
  ) {
    final text = firstChild!;
    final control = childAfter(text)!;
    final width = constraints.maxWidth;
    final controlSize = layout(control, BoxConstraints(maxWidth: width));
    final textWidth = width - controlSize.width - _across;
    if (textWidth >= _minText) {
      final textSize = layout(text, BoxConstraints.tightFor(width: textWidth));
      final height = textSize.height > controlSize.height
          ? textSize.height
          : controlSize.height;
      return (
        Offset(0, (height - textSize.height) / 2),
        Offset(width - controlSize.width, (height - controlSize.height) / 2),
        constraints.constrain(Size(width, height)),
      );
    }
    final textSize = layout(text, BoxConstraints.tightFor(width: width));
    return (
      Offset.zero,
      Offset(0, textSize.height + _down),
      constraints.constrain(
        Size(width, textSize.height + _down + controlSize.height),
      ),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _arrange(constraints, (child, c) => child.getDryLayout(c)).$3;

  @override
  void performLayout() {
    final (text, control, size) = _arrange(constraints, (child, c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    });
    (firstChild!.parentData! as _TextThenControlData).offset = text;
    (lastChild!.parentData! as _TextThenControlData).offset = control;
    this.size = size;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// The on-off switch of the design.
class PcSwitch extends StatelessWidget {
  const PcSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;

  /// What it turns on, unless a row around it already says so.
  final String? label;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      enabled: onChanged != null,
      excludeSemantics: true,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 48,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                color: value ? c.accent : c.textTertiary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: peculeCurve,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: c.surface,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x4D000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A [SettingRow] with a switch.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    // One node, read as the row's text and the switch's state; the whole
    // row flips it.
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SettingRow(
          label: label,
          description: description,
          padding: padding,
          trailing: PcSwitch(value: value, onChanged: onChanged),
        ),
      ),
    );
  }
}

/// A few options side by side; the chosen one is lifted. With [fill], they
/// share the whole width equally while every label fits its share.
class Segments<T> extends StatelessWidget {
  const Segments({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onPick,
    this.fill = false,
  });

  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onPick;
  final bool fill;

  static const _style = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const _padding = 10.0;

  Widget _segment(BuildContext context, T value, String text) {
    final c = context.colors;
    final m = context.metrics;
    return Semantics(
      button: true,
      selected: value == selected,
      child: GestureDetector(
        onTap: () => onPick(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: BoxConstraints(minHeight: m.controlHeight - 4),
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          decoration: BoxDecoration(
            color: value == selected ? c.surface : null,
            borderRadius: BorderRadius.circular(6),
            boxShadow: value == selected
                ? const [
                    BoxShadow(
                      color: Color(0x29000000),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          // Sized to its text: a Wrap would let an alignment stretch it
          // across the whole line.
          child: Center(
            widthFactor: 1,
            child: Text(
              text,
              style: _style.copyWith(
                color: value == selected ? c.text : c.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    // Options that do not fit on one line go on the next rather than out of
    // sight: four of them overflow a 320 px phone.
    final wrap = Wrap(
      spacing: 2,
      runSpacing: 2,
      children: [
        for (final (value, text) in options) _segment(context, value, text),
      ],
    );
    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: !fill
            ? wrap
            : LayoutBuilder(
                builder: (context, box) {
                  final style = DefaultTextStyle.of(context).style
                      .merge(_style);
                  final scaler = MediaQuery.textScalerOf(context);
                  var widest = 0.0;
                  for (final (_, text) in options) {
                    final painter = TextPainter(
                      text: TextSpan(text: text, style: style),
                      textDirection: TextDirection.ltr,
                      textScaler: scaler,
                    )..layout();
                    if (painter.width > widest) widest = painter.width;
                    painter.dispose();
                  }
                  final share =
                      (box.maxWidth - 2 * (options.length - 1)) /
                      options.length;
                  if (widest + 2 * _padding > share) return wrap;
                  return Row(
                    spacing: 2,
                    children: [
                      for (final (value, text) in options)
                        Expanded(child: _segment(context, value, text)),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

enum ButtonTone { plain, accent, danger, dangerFill }

/// The compact button at the end of a settings row. Without [onTap] it is
/// greyed out.
class RowButton extends StatelessWidget {
  const RowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.tone = ButtonTone.plain,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final ButtonTone tone;
  final String? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final enabled = onTap != null;
    final (bg, fg, border) = !enabled
        ? (c.surfaceMuted, c.textTertiary, null)
        : switch (tone) {
            ButtonTone.plain => (null, c.text, c.line),
            ButtonTone.accent => (c.accent, c.onAccent, null),
            ButtonTone.danger => (null, c.bad, c.bad),
            ButtonTone.dangerFill => (c.bad, c.surface, null),
          };
    final radius = BorderRadius.circular(m.radius);
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: bg ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (icon != null) PcIcon(icon!, size: 16, color: fg),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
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

/// A value chosen in a list: its label above, the value in a button that
/// opens the list.
class PickField<T> extends StatelessWidget {
  const PickField({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<PickOption<T>> options;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final value =
        options.where((o) => o.value == selected).firstOrNull?.title ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
        Tappable(
          semanticLabel: l10n.settingsEditValue(label, value),
          onTap: () => showPicker<T>(
            context,
            title: label,
            options: options,
            selected: selected,
            onPick: onPick,
          ),
          child: ExcludeSemantics(
            child: Container(
              height: m.controlHeight,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5),
                    ),
                  ),
                  PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A text saved when the field is submitted or left. An empty text puts
/// back the saved one unless [allowEmpty].
class SavedField extends StatefulWidget {
  const SavedField({
    super.key,
    required this.label,
    required this.value,
    required this.onSave,
    this.hint,
    this.mono = false,
    this.allowEmpty = false,
  });

  final String label;
  final String value;
  final String? hint;
  final bool mono;
  final bool allowEmpty;
  final ValueChanged<String> onSave;

  @override
  State<SavedField> createState() => _SavedFieldState();
}

const _line = 1.3;

/// The vertical padding that makes a one-line field as tall as the other
/// controls, its text set [_line] high: the decorator cannot be given a
/// height itself, as it sizes its outline to what it holds.
double _padding(BuildContext context, double fontSize) {
  final line = MediaQuery.textScalerOf(context).scale(fontSize) * _line;
  final padding = (context.metrics.controlHeight - line) / 2;
  return padding < 4 ? 4 : padding;
}

class _SavedFieldState extends State<SavedField> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  @override
  void didUpdateWidget(SavedField old) {
    super.didUpdateWidget(old);
    // An undo can change the value under the field.
    if (widget.value != old.value && !_focus.hasFocus) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty && !widget.allowEmpty) {
      _controller.text = widget.value;
    } else if (text != widget.value) {
      widget.onSave(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = TextStyle(fontSize: widget.mono ? 13.5 : 14.5, height: _line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onSubmitted: (_) => _focus.unfocus(),
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
            style: widget.mono ? style.amount : style,
            decoration: fieldDecoration(context, hint: widget.hint).copyWith(
              // Desktop platforms default to a compact density, which
              // would take a further 8 pixels off the height worked out.
              visualDensity: VisualDensity.standard,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: _padding(context, style.fontSize!),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A short tag of a state, coloured by its tone.
class ToneTag extends StatelessWidget {
  const ToneTag(this.label, {super.key, required this.fg, required this.bg});

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// Asks a question with a body and two buttons; completes with true when
/// [confirm] is chosen.
Future<bool> askPanel(
  BuildContext context, {
  required String title,
  required String text,
  required String confirm,
  bool danger = false,
}) async {
  var confirmed = false;
  await showPanel(
    context,
    (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: title),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              RowButton(
                label: l10n.commonCancel,
                onTap: () => Navigator.of(context).pop(),
              ),
              RowButton(
                label: confirm,
                tone: danger ? ButtonTone.dangerFill : ButtonTone.accent,
                onTap: () {
                  confirmed = true;
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return confirmed;
}
