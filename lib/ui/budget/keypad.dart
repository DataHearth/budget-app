import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// The key that erases the last character typed.
const eraseKey = 'del';

/// What [entry], an amount typed on the keypad, becomes once [key] is
/// pressed: a digit, the decimal separator or [eraseKey]. Two decimals and
/// seven figures at most.
String typeKey(String entry, String key) {
  final decimal = moneyFormat.style.decimal;
  if (key == eraseKey) {
    return entry.isEmpty ? entry : entry.substring(0, entry.length - 1);
  }
  if (key == decimal) {
    return entry.contains(decimal)
        ? entry
        : '${entry.isEmpty ? '0' : entry}$decimal';
  }
  final at = entry.indexOf(decimal);
  if (at >= 0 && entry.length - at > 2) return entry;
  if (entry.replaceAll(decimal, '').length >= 7) return entry;
  return '${entry == '0' ? '' : entry}$key';
}

/// One operation key of the keypad: its sign and what it is read aloud as.
typedef KeypadOperator = ({String sign, String label});

/// The keys a touch screen types amounts with: digits, the decimal
/// separator and erase, plus a column of [operators] when given.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    super.key,
    required this.onKey,
    this.operators = const [],
    this.operator,
    this.onOperator,
  });

  final ValueChanged<String> onKey;
  final List<KeypadOperator> operators;

  /// The sign of the operation picked among [operators].
  final String? operator;
  final ValueChanged<String>? onOperator;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final decimal = moneyFormat.style.decimal;
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      [decimal, '0', eraseKey],
    ];
    Widget key(
      String label, {
      required VoidCallback onTap,
      required String semantic,
      Color? background,
      Color? foreground,
      bool selected = false,
      Widget? child,
    }) => Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: semantic,
        excludeSemantics: true,
        child: Material(
          color: background ?? c.background,
          borderRadius: BorderRadius.circular(m.radius),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(m.radius),
            child: SizedBox(
              height: 54,
              child: Center(
                child:
                    child ??
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: operators.any((o) => o.sign == label)
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: foreground ?? c.text,
                      ).amount,
                    ),
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      spacing: 8,
      children: [
        for (final (i, row) in rows.indexed)
          Row(
            spacing: 8,
            children: [
              for (final k in row)
                key(
                  k,
                  onTap: () => onKey(k),
                  semantic: k == eraseKey
                      ? l10n.commonEraseDigit
                      : k == decimal
                      ? l10n.commonComma
                      : k,
                  child: k == eraseKey
                      ? PcIcon(PcIcons.backspace, size: 24, color: c.text)
                      : null,
                ),
              if (i < operators.length)
                key(
                  operators[i].sign,
                  onTap: () => onOperator?.call(operators[i].sign),
                  semantic: operators[i].label,
                  selected: operators[i].sign == operator,
                  background: operators[i].sign == operator
                      ? c.accent
                      : c.accentSoft,
                  foreground: operators[i].sign == operator
                      ? c.onAccent
                      : c.accentText,
                ),
            ],
          ),
      ],
    );
  }
}

/// The amount being typed on the keypad, large and centred, with the sign
/// of the operation beside it when there is one.
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    super.key,
    required this.entry,
    this.sign,
    this.unit = true,
  });

  final String entry;
  final String? sign;

  /// Followed by the currency: a factor is not an amount.
  final bool unit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final empty = (parseCents(entry) ?? 0) == 0;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          if (sign != null)
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  sign!,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: c.accentText,
                  ).amount,
                ),
              ),
            ),
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Amount.text(
                '${entry.isEmpty ? '0' : entry}${unit ? '\u00A0${moneyFormat.currency.symbol}' : ''}',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: empty ? c.textTertiary : c.text,
                ).amount,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
