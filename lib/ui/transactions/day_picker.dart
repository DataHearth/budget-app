import 'package:material_ui/material_ui.dart';

import '../../core/month.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

/// Lets the user pick a day on a month grid: up to [today], or any day when
/// [future] ones are allowed.
Future<void> showDayPicker(
  BuildContext context, {
  required DateTime selected,
  required DateTime today,
  required ValueChanged<DateTime> onPick,
  bool future = false,
}) {
  return showPanel(
    context,
    (_) => _DayPicker(
      selected: selected,
      today: today,
      onPick: onPick,
      future: future,
    ),
  );
}

class _DayPicker extends StatefulWidget {
  const _DayPicker({
    required this.selected,
    required this.today,
    required this.onPick,
    required this.future,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onPick;
  final bool future;

  @override
  State<_DayPicker> createState() => _DayPickerState();
}

class _DayPickerState extends State<_DayPicker> {
  late Month _month = Month.of(widget.selected);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = Month.of(widget.today);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blanks = DateTime(_month.year, _month.month).weekday - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(title: 'Date'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  monthTitle(_month),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconAction(
                icon: const PcIcon(PcIcons.chevL),
                label: 'Mois précédent',
                onTap: () => setState(() => _month = _month.previous),
              ),
              IconAction(
                icon: const PcIcon(PcIcons.chevR),
                label: 'Mois suivant',
                onTap: widget.future || _month.compareTo(current) < 0
                    ? () => setState(() => _month = _month.next)
                    : null,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.15,
            children: [
              for (final day in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                Center(child: ExcludeSemantics(child: CapsLabel(day))),
              for (var i = 0; i < blanks; i++) const SizedBox(),
              for (var day = 1; day <= days; day++)
                _day(context, c, DateTime(_month.year, _month.month, day)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _day(BuildContext context, PeculeColors c, DateTime date) {
    final selected = date == widget.selected;
    final blocked = !widget.future && date.isAfter(widget.today);
    return Tappable(
      radius: 999,
      semanticLabel: longDate(date),
      selected: selected,
      onTap: blocked
          ? null
          : () {
              widget.onPick(date);
              Navigator.of(context).pop();
            },
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.accent : null,
          shape: BoxShape.circle,
          border: date == widget.today && !selected
              ? Border.all(color: c.line)
              : null,
        ),
        child: ExcludeSemantics(
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? c.onAccent
                  : blocked
                  ? c.textTertiary
                  : c.text,
            ).amount,
          ),
        ),
      ),
    );
  }
}
