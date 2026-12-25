import 'package:material_ui/material_ui.dart';

import '../../core/calc.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// The keys a touch screen types an amount with, from its cents: digits,
/// two zeros at once and erase. See [typeCents].
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({super.key, required this.onKey});

  final ValueChanged<String> onKey;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [CalcKey.doubleZero, '0', CalcKey.erase],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(context.metrics.radius);
    Widget key(String k) => Expanded(
      child: Semantics(
        button: true,
        label: k == CalcKey.erase ? l10n.commonEraseDigit : k,
        excludeSemantics: true,
        child: Material(
          color: c.background,
          borderRadius: radius,
          child: InkWell(
            onTap: () => onKey(k),
            borderRadius: radius,
            child: SizedBox(
              height: 54,
              child: Center(
                child: k == CalcKey.erase
                    ? PcIcon(PcIcons.backspace, size: 24, color: c.text)
                    : Text(
                        k,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          color: c.text,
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
        for (final row in _rows)
          Row(spacing: 8, children: [for (final k in row) key(k)]),
      ],
    );
  }
}

/// The amount being typed on the keypad, large and centred.
class AmountDisplay extends StatelessWidget {
  const AmountDisplay(this.cents, {super.key});

  final int cents;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Semantics(
          liveRegion: true,
          child: Amount(
            cents,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: cents == 0 ? c.textTertiary : c.text,
            ),
          ),
        ),
      ),
    );
  }
}
