import 'package:material_ui/material_ui.dart';

import '../../core/month.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

/// Lets the user pick a day on a month grid: up to [today], or any day when
/// [future] ones are allowed, and from [first] on when given.
Future<void> showDayPicker(
  BuildContext context, {
  required DateTime selected,
  required DateTime today,
  required ValueChanged<DateTime> onPick,
  bool future = false,
  DateTime? first,
}) {
  return showPanel(
    context,
    (panel) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.commonDate),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: DayGrid(
            selected: selected,
            today: today,
            future: future,
            first: first,
            onPick: (day) {
              onPick(day);
              Navigator.of(panel).pop();
            },
          ),
        ),
      ],
    ),
  );
}

/// A month of days to pick one from, the month changed with the arrows
/// above it: up to [today], or any day when [future] ones are allowed, and
/// from [first] on when given.
class DayGrid extends StatefulWidget {
  const DayGrid({
    super.key,
    required this.selected,
    required this.today,
    required this.onPick,
    this.future = false,
    this.first,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onPick;
  final bool future;
  final DateTime? first;

  @override
  State<DayGrid> createState() => _DayGridState();
}

class _DayGridState extends State<DayGrid> {
  late Month _month = Month.of(widget.selected);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = Month.of(widget.today);
    final first = widget.first;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final blanks = weekColumn(DateTime(_month.year, _month.month));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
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
                label: l10n.commonPreviousMonth,
                onTap: first == null || _month.compareTo(Month.of(first)) > 0
                    ? () => setState(() => _month = _month.previous)
                    : null,
              ),
              IconAction(
                icon: const PcIcon(PcIcons.chevR),
                label: l10n.commonNextMonth,
                onTap: widget.future || _month.compareTo(current) < 0
                    ? () => setState(() => _month = _month.next)
                    : null,
              ),
            ],
          ),
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
          childAspectRatio: 1.2,
          children: [
            for (final day in inWeekOrder(Stats.weekHeads))
              Center(child: ExcludeSemantics(child: CapsLabel(day))),
            for (var i = 0; i < blanks; i++) const SizedBox(),
            for (var day = 1; day <= days; day++)
              _day(context, c, DateTime(_month.year, _month.month, day)),
          ],
        ),
      ],
    );
  }

  Widget _day(BuildContext context, PeculeColors c, DateTime date) {
    final selected = date == widget.selected;
    final today = date == widget.today;
    final later = date.isAfter(widget.today);
    final early = widget.first != null && date.isBefore(widget.first!);
    final blocked = early || (!widget.future && later);
    final radius = BorderRadius.circular(context.metrics.radius);
    return Tappable(
      semanticLabel: longDate(date),
      selected: selected,
      onTap: blocked ? null : () => widget.onPick(date),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.accent : null,
          borderRadius: radius,
          border: today && !selected ? Border.all(color: c.accent) : null,
        ),
        child: ExcludeSemantics(
          child: Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: selected || today ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? c.onAccent
                  : today
                  ? c.accentText
                  : later || early
                  ? c.textTertiary
                  : c.text,
            ).amount,
          ),
        ),
      ),
    );
  }
}
