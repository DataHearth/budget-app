import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/pecule_theme.dart';
import 'icons.dart';
import 'widgets.dart';

/// Opens a panel as a bottom sheet on a phone and as a dialog on wider
/// layouts, over the view it was opened from.
Future<void> showPanel(BuildContext context, WidgetBuilder builder) {
  final c = context.colors;
  final radius = context.metrics.radiusLarge;
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.surface,
      barrierColor: c.scrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius + 4)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: builder(context),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: c.scrim,
    builder: (context) => Dialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: builder(context),
      ),
    ),
  );
}

class PanelHeader extends StatelessWidget {
  const PanelHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          IconAction(
            icon: const PcIcon(PcIcons.x),
            label: 'Fermer',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? c.accent : c.surfaceMuted,
        borderRadius: BorderRadius.circular(m.radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radius),
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight + 4),
            alignment: Alignment.center,
            child: Amount.text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: enabled ? c.onAccent : c.textTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: m.controlHeight + 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radius),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration(BuildContext context, {String? hint}) {
  final c = context.colors;
  final radius = BorderRadius.circular(context.metrics.radius);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: c.textTertiary),
    isDense: true,
    filled: true,
    fillColor: c.surface,
    border: border(c.line),
    enabledBorder: border(c.line),
    focusedBorder: border(c.accent, 2),
    errorBorder: border(c.bad),
    focusedErrorBorder: border(c.bad, 2),
  );
}

/// A text field under its label, as the forms of the design lay them out.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.amount = false,
    this.autofocus = false,
    this.error,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// Right-aligned, in the amount face, with a numeric keyboard.
  final bool amount;
  final bool autofocus;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textAlign: amount ? TextAlign.right : TextAlign.start,
            keyboardType: amount
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : TextInputType.text,
            textCapitalization: amount
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            inputFormatters: [
              LengthLimitingTextInputFormatter(amount ? 14 : 60),
            ],
            style: amount ? style.amount : style,
            decoration: fieldDecoration(
              context,
              hint: hint,
            ).copyWith(errorText: error),
          ),
        ),
      ],
    );
  }
}

/// Asks before something is deleted. Completes with true on « Supprimer ».
Future<bool> confirmPanel(
  BuildContext context, {
  required String title,
  required String text,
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
              height: 1.45,
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Garder',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  label: 'Supprimer',
                  onTap: () {
                    confirmed = true;
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return confirmed;
}
