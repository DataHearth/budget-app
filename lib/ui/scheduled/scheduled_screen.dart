import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';

/// Lines further than this many days are grouped under « plus tard ».
const _farOff = 45;

/// The table and the detail pane need this much room side by side; a
/// narrower window gets the phone's list, with the detail in a dialog.
const _paneFrom = 760.0;

/// « Saisir maintenant », with its icon, and « Passer cette fois » need this
/// much room to sit side by side in the phone's sheet; a 320 px wide phone
/// stacks them.
const _sheetButtonsSideBySide = 330.0;

/// What the user did to a line since the screen opened.
enum _Done { entered, skipped }

/// One scheduled transaction, with what the screen shows of it.
class _Line {
  _Line(this.row, BudgetData data, DateTime today)
    : date = parseDay(row.date!),
      every = repeatOf(row.every),
      account =
          data.accounts.where((a) => a.id == row.accountId).firstOrNull?.name ??
          '',
      category = _categoryOf(data, row) {
    days = daysBetween(today, date);
    withYear = date.year != today.year && days > _farOff;
  }

  final ScheduledRow row;
  final DateTime date;
  final Repeat? every;
  final String account;
  final String category;
  late final int days;

  /// Far enough into another year for the day and month to be ambiguous.
  late final bool withYear;

  String get id => row.id;
  String get payee =>
      row.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(row.payee);
  int get amount => row.amount;
  String get when => withYear ? dayMonthYear(date) : dayMonth(date);

  static String _categoryOf(BudgetData data, ScheduledRow s) {
    if (s.transferAccountId != null) return l10n.commonTransfer;
    final account = data.accounts.where((a) => a.id == s.accountId).firstOrNull;
    if (account?.kind == 'tracking') return '';
    if (s.inflow) return l10n.commonToAssign;
    return data.categories
            .where((c) => c.id == s.categoryId && !c.deleted)
            .firstOrNull
            ?.name ??
        l10n.commonNoCategory;
  }
}

/// The scheduled transactions: the next thirty days at a glance, every line
/// with its next date, and, on a desktop, the month as a calendar.
class ScheduledScreen extends ConsumerStatefulWidget {
  const ScheduledScreen({
    super.key,
    required this.wide,
    required this.desktop,
    this.onBack,
  });

  final bool wide;

  /// Adds the calendar, and boxes to act on several lines at once.
  final bool desktop;

  /// Null where the screen is reached from the navigation itself.
  final VoidCallback? onBack;

  @override
  ConsumerState<ScheduledScreen> createState() => _ScheduledScreenState();
}

class _ScheduledScreenState extends ConsumerState<ScheduledScreen> {
  String? _selected;
  final _done = <String, _Done>{};
  final _checked = <String>{};
  var _calendarOpen = true;

  /// The month the calendar shows, counted from the current one.
  var _calendarMonth = 0;

  /// The calendar day showing all its lines, as a `YYYY-MM-DD` key.
  String? _openDay;

  DateTime get _today {
    final now = ref.read(todayProvider);
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _enter(List<ScheduledRow> rows) async {
    await (await ref.read(repositoryProvider.future))
        .enterScheduled(rows, today: _today);
    if (!mounted) return;
    setState(() {
      for (final r in rows) {
        _done[r.id] = _Done.entered;
      }
      _checked.clear();
    });
  }

  Future<void> _skip(List<ScheduledRow> rows) async {
    await (await ref.read(repositoryProvider.future)).skipScheduled(rows);
    if (!mounted) return;
    setState(() {
      for (final r in rows) {
        _done[r.id] = _Done.skipped;
      }
      _checked.clear();
    });
  }

  Future<void> _delete(ScheduledRow row) async {
    await (await ref.read(repositoryProvider.future)).deleteScheduled(row);
    if (!mounted) return;
    setState(() {
      _checked.remove(row.id);
      if (_selected == row.id) _selected = null;
    });
  }

  void _edit(ScheduledRow row) =>
      showTransactionForm(context, ref, scheduled: row);

  void _add() => showTransactionForm(context, ref, planned: true);

  /// The detail of [line] over the list, for layouts without a pane.
  void _openDetail(_Line line) {
    showPanel(
      context,
      (panel) => _Detail(
        line: line,
        done: _done[line.id],
        sheet: true,
        onEnter: () {
          Navigator.of(panel).pop();
          _enter([line.row]);
        },
        onSkip: () {
          Navigator.of(panel).pop();
          _skip([line.row]);
        },
        onEdit: () {
          Navigator.of(panel).pop();
          _edit(line.row);
        },
        onDelete: () {
          Navigator.of(panel).pop();
          _delete(line.row);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(budgetDataProvider).value;
    // Only to rebuild on a new day, which [_today] then reads.
    ref.watch(todayProvider);
    if (data == null) return const SizedBox();
    final today = _today;
    final lines = [for (final s in upcoming(data)) _Line(s, data, today)];
    final soon = forecast([for (final l in lines) l.row], today, 30);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: l10n.commonUndo(undoable),
            onTap: () async {
              // What was entered or skipped may be what is undone.
              setState(_done.clear);
              await (await ref.read(repositoryProvider.future)).undo();
            },
          );

    final body = LayoutBuilder(
      builder: (context, constraints) =>
          widget.wide && constraints.maxWidth >= _paneFrom
          ? _wide(context, lines, soon, undo)
          : _phone(context, lines, soon, undo),
    );
    // The shell holds every back while this screen shows, and passes it on.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      child: body,
    );
  }

  Widget _phone(
    BuildContext context,
    List<_Line> lines,
    Forecast soon,
    Widget? undo,
  ) {
    final c = context.colors;
    final today = _today;
    final weeks = <String, (String, List<_Line>)>{};
    for (final line in lines) {
      final d = line.date;
      final week = startOfWeek(d);
      final (key, label) = line.days > _farOff
          ? ('later', l10n.commonLater)
          : (
              dayKey(week),
              line.days < 7 && !week.isAfter(today)
                  ? l10n.scheduledThisWeek
                  : l10n.scheduledWeekOf(dayMonth(week)),
            );
      weeks.putIfAbsent(key, () => (label, [])).$2.add(line);
    }
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: context.metrics.barHeight,
            margin: const EdgeInsets.only(top: 12),
            padding: EdgeInsets.only(
              left: widget.onBack == null ? 16 : 4,
              right: 4,
            ),
            child: Row(
              spacing: 2,
              children: [
                if (widget.onBack != null)
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: l10n.commonBackToAccounts,
                    onTap: widget.onBack,
                  ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        l10n.commonScheduled,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ),
                ?undo,
                IconAction(
                  icon: PcIcon(PcIcons.plus, size: 24, color: c.accentText),
                  label: l10n.scheduledAdd,
                  onTap: _add,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _WindowCard(soon: soon),
                const SizedBox(height: 16),
                if (lines.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                    child: Text(
                      l10n.scheduledEmpty,
                      style: TextStyle(fontSize: 14, color: c.textSecondary),
                    ),
                  ),
                for (final (label, group) in weeks.values) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: CapsLabel(label, color: c.textSecondary),
                        ),
                        Amount(
                          group.fold(0, (sum, l) => sum + l.amount),
                          plus: true,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(
                        context.metrics.radiusLarge,
                      ),
                    ),
                    child: Column(
                      children: [
                        for (final (i, line) in group.indexed)
                          _PhoneRow(
                            line: line,
                            done: _done[line.id],
                            first: i == 0,
                            onTap: () => _openDetail(line),
                          ),
                      ],
                    ),
                  ),
                ],
                _OutlineButton(
                  label: l10n.scheduledAdd,
                  icon: PcIcons.plus,
                  onTap: _add,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wide(
    BuildContext context,
    List<_Line> lines,
    Forecast soon,
    Widget? undo,
  ) {
    final c = context.colors;
    final selected =
        lines.where((l) => l.id == _selected).firstOrNull ?? lines.firstOrNull;
    final checked = [
      for (final l in lines)
        if (_checked.contains(l.id)) l.row,
    ];
    final desktop = widget.desktop;

    final header = Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 20,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.commonScheduledTransactions,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (checked.isEmpty)
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: _WindowStrip(soon: soon),
              ),
            )
          else
            const Spacer(),
          if (checked.isNotEmpty)
            Row(
              spacing: 6,
              children: [
                Text(
                  l10n.commonSelected(checked.length),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                _OutlineButton(
                  label: l10n.scheduledEnter,
                  compact: true,
                  onTap: () => _enter(checked),
                ),
                _OutlineButton(
                  label: l10n.scheduledSkipShort,
                  compact: true,
                  onTap: () => _skip(checked),
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.x, size: 16),
                  label: l10n.scheduledClear,
                  size: context.metrics.controlHeight,
                  onTap: () => setState(_checked.clear),
                ),
              ],
            ),
          Row(
            spacing: 4,
            children: [
              ?undo,
              _FilledButton(label: l10n.scheduledPlan, onTap: _add),
            ],
          ),
        ],
      ),
    );

    Widget headCell(String label, {bool end = false}) => Align(
      alignment: end ? Alignment.centerRight : Alignment.centerLeft,
      child: FittedBox(fit: BoxFit.scaleDown, child: CapsLabel(label)),
    );

    final allChecked = lines.isNotEmpty && checked.length == lines.length;
    Widget tableHead(_Table table) => _TableLine(
      table: table,
      height: 38,
      check: desktop
          ? _Check(
              value: allChecked,
              label: l10n.commonSelectAll,
              onChanged: (_) => setState(() {
                if (allChecked) {
                  _checked.clear();
                } else {
                  _checked.addAll(lines.map((l) => l.id));
                }
              }),
            )
          : null,
      date: headCell(desktop ? l10n.commonDue : l10n.scheduledNext),
      payee: headCell(l10n.commonPayee),
      category: headCell(l10n.commonCategory),
      repeat: headCell(l10n.scheduledRepeat),
      amount: headCell(l10n.commonAmount, end: true),
    );

    final list = LayoutBuilder(
      builder: (context, box) {
        final table = _Table(box.maxWidth - 40, desktop: desktop);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (desktop)
              _Calendar(
                lines: lines,
                today: _today,
                selected: selected?.id,
                open: _calendarOpen,
                month: _calendarMonth,
                openDay: _openDay,
                onToggle: () => setState(() => _calendarOpen = !_calendarOpen),
                onMonth: (month) => setState(() {
                  _calendarMonth = month;
                  _openDay = null;
                }),
                onOpenDay: (day) => setState(() => _openDay = day),
                onPick: (id) => setState(() => _selected = id),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: tableHead(table),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                children: [
                  for (final line in lines)
                    _WideRow(
                      line: line,
                      table: table,
                      done: _done[line.id],
                      selected: line.id == selected?.id,
                      checked: _checked.contains(line.id),
                      onTap: () => setState(() => _selected = line.id),
                      onCheck: (on) => setState(() {
                        if (on) {
                          _checked.add(line.id);
                        } else {
                          _checked.remove(line.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: list),
              Semantics(
                label: l10n.scheduledDetail,
                container: true,
                child: Container(
                  width: 360,
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(left: BorderSide(color: c.line)),
                  ),
                  child: selected == null
                      ? _NoLine(onAdd: _add)
                      : _Detail(
                          key: ValueKey(selected.id),
                          line: selected,
                          done: _done[selected.id],
                          sheet: false,
                          // Pinned, so that the pane stays on the line
                          // while it moves down the list.
                          onEnter: () {
                            _selected = selected.id;
                            _enter([selected.row]);
                          },
                          onSkip: () {
                            _selected = selected.id;
                            _skip([selected.row]);
                          },
                          onEdit: () => _edit(selected.row),
                          onDelete: () => _delete(selected.row),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The next thirty days, as a card on top of the phone's list.
class _WindowCard extends StatelessWidget {
  const _WindowCard({required this.soon});

  final Forecast soon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final net = soon.inflow + soon.outflow;
    Widget side(String label, int cents, Color color) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 1,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: c.textTertiary)),
          Amount(
            cents,
            plus: true,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: l10n.scheduledWindowName,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        ),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  CapsLabel(l10n.scheduledWindow),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Amount(
                      net,
                      plus: true,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                        color: net < 0 ? c.bad : c.text,
                      ),
                    ),
                  ),
                  Text(
                    l10n.scheduledCount(soon.count, dayMonth(soon.until)),
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              spacing: 8,
              children: [
                side(l10n.commonInflows, soon.inflow, c.ok),
                side(l10n.commonOutflows, soon.outflow, c.text),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The next thirty days, in the header of the wide layouts.
class _WindowStrip extends StatelessWidget {
  const _WindowStrip({required this.soon});

  final Forecast soon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final net = soon.inflow + soon.outflow;
    Widget figure(String label, int cents, Color color, {bool bold = false}) =>
        MergeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 1,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11.5, color: c.textTertiary),
              ),
              Amount(
                cents,
                plus: true,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        );
    return Semantics(
      label: l10n.scheduledWindowName,
      container: true,
      child: Container(
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: c.line)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            spacing: 18,
            children: [
              CapsLabel(l10n.scheduledWindowShort),
              figure(l10n.commonInflows, soon.inflow, c.ok),
              figure(l10n.commonOutflows, soon.outflow, c.text),
              figure(
                l10n.scheduledNet,
                net,
                net < 0 ? c.bad : c.text,
                bold: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What a line says under its amount: how often it comes, or what was just
/// done with it.
(String, String, Color, FontWeight) _note(
  PeculeColors c,
  _Line line,
  _Done? done,
) => switch (done) {
  _Done.entered => (
    PcIcons.check,
    l10n.scheduledEntered,
    c.ok,
    FontWeight.w600,
  ),
  _Done.skipped => (
    PcIcons.check,
    l10n.scheduledSkipped,
    c.textTertiary,
    FontWeight.w600,
  ),
  null => (
    PcIcons.repeat,
    repeatLabel(line.every),
    c.textTertiary,
    FontWeight.w400,
  ),
};

class _PhoneRow extends StatelessWidget {
  const _PhoneRow({
    required this.line,
    required this.done,
    required this.first,
    required this.onTap,
  });

  final _Line line;
  final _Done? done;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, note, noteColor, noteWeight) = _note(c, line, done);
    final sub = [
      line.category,
      line.account,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Tappable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 38,
                child: Column(
                  spacing: 1,
                  children: [
                    Text(
                      '${line.date.day}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ).amount,
                    ),
                    Text(
                      shortMonth(line.date).toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.55,
                        color: c.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      line.payee,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 3,
                children: [
                  Amount(
                    line.amount,
                    plus: true,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: line.amount > 0 ? c.ok : c.text,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      PcIcon(icon, size: 13, color: noteColor),
                      Text(
                        note,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: noteWeight,
                          color: noteColor,
                        ),
                      ),
                    ],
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

/// Which columns of the table fit, and how wide the fixed ones are. The
/// cadence, then the category, give way first: the pane shows both for the
/// selected line.
class _Table {
  _Table(double width, {required this.desktop}) {
    final names = width - (desktop ? _checkColumn : 0) - date - amount;
    category = names >= _minNames;
    repeat = desktop && names - repeatWidth >= _minNames;
  }

  final bool desktop;
  late final bool category;
  late final bool repeat;

  /// Wide enough for « 14 avr. 2027 », and for « Prochaine date » on a
  /// tablet.
  double get date => desktop ? 106 : 120;
  static const amount = 118.0;
  static const repeatWidth = 116.0;

  /// What the payee, with the state of the line, and the category share.
  static const _minNames = 240.0;
  static const _checkColumn = 12 + _Check.size;
}

class _TableLine extends StatelessWidget {
  const _TableLine({
    required this.table,
    required this.date,
    required this.payee,
    required this.category,
    required this.repeat,
    required this.amount,
    this.check,
    this.height,
    this.color,
  });

  final _Table table;
  final Widget date;
  final Widget payee;
  final Widget category;
  final Widget repeat;
  final Widget amount;

  /// At the box's own width: a share of a narrow table would leave it a few
  /// pixels to be clicked in.
  final Widget? check;
  final double? height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    Widget cell(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: child,
    );
    return Container(
      height: height ?? context.metrics.rowHeight,
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: context.colors.line)),
      ),
      child: Row(
        children: [
          if (check case final check?)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: SizedBox(width: _Check.size, child: check),
            ),
          SizedBox(width: table.date, child: cell(date)),
          Expanded(flex: 3, child: cell(payee)),
          if (table.category) Expanded(flex: 2, child: cell(category)),
          if (table.repeat)
            SizedBox(width: _Table.repeatWidth, child: cell(repeat)),
          SizedBox(width: _Table.amount, child: cell(amount)),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  static const size = 18.0;

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: size,
        child: Checkbox(
          value: value,
          onChanged: (on) => onChanged(on ?? false),
          activeColor: c.accent,
          checkColor: c.onAccent,
          side: BorderSide(color: c.textTertiary, width: 1.5),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({
    required this.line,
    required this.table,
    required this.done,
    required this.selected,
    required this.checked,
    required this.onTap,
    required this.onCheck,
  });

  final _Line line;
  final _Table table;
  final _Done? done;
  final bool selected;
  final bool checked;
  final VoidCallback onTap;
  final ValueChanged<bool> onCheck;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final desktop = table.desktop;
    final secondary = TextStyle(fontSize: 13.5, color: c.textSecondary);
    Widget left(Widget child) =>
        Align(alignment: Alignment.centerLeft, child: child);
    final payee = Text(
      line.payee,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: desktop ? 13.5 : 14.5,
        fontWeight: FontWeight.w500,
        color: c.text,
      ),
    );
    final (_, note, noteColor, _) = _note(c, line, done);
    return Tappable(
      onTap: onTap,
      selected: selected,
      radius: 0,
      child: _TableLine(
        table: table,
        color: selected ? c.accentSoft : null,
        check: desktop
            ? _Check(
                value: checked,
                label: l10n.commonSelect(line.payee),
                onChanged: onCheck,
              )
            : null,
        date: left(
          Text(
            line.when,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ),
        payee: left(
          desktop
              ? LayoutBuilder(
                  builder: (context, cell) => Row(
                    spacing: 8,
                    children: [
                      Flexible(child: payee),
                      if (done != null)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: cell.maxWidth / 2,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: done == _Done.entered
                                  ? c.okBackground
                                  : c.surfaceMuted,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: done == _Done.entered
                                    ? c.ok
                                    : c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    payee,
                    Text(
                      note,
                      style: TextStyle(fontSize: 12, color: noteColor),
                    ),
                  ],
                ),
        ),
        category: left(
          Text(
            line.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ),
        repeat: left(
          Text(
            repeatLabel(line.every),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ),
        amount: Align(
          alignment: Alignment.centerRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Amount(
              line.amount,
              plus: true,
              style: TextStyle(
                fontSize: desktop ? 13.5 : 14.5,
                color: line.amount > 0 ? c.ok : c.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything about one line, and what can be done with it: in the pane of
/// the wide layouts, or in a sheet over the list.
class _Detail extends StatelessWidget {
  const _Detail({
    super.key,
    required this.line,
    required this.done,
    required this.sheet,
    required this.onEnter,
    required this.onSkip,
    required this.onEdit,
    required this.onDelete,
  });

  final _Line line;
  final _Done? done;
  final bool sheet;
  final VoidCallback onEnter;
  final VoidCallback onSkip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final later = laterOccurrences(line.row, 3);
    final fg = line.amount > 0 ? c.ok : c.text;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: sheet ? 4 : 6,
      children: [
        Semantics(
          header: true,
          child: Text(
            line.payee,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
        Row(
          spacing: 6,
          children: [
            PcIcon(PcIcons.repeat, size: 16, color: c.textSecondary),
            Flexible(
              child: Text(
                cadence(line.every, line.date, line.row.day),
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
    Widget pair(String key, String value) => Container(
      padding: EdgeInsets.symmetric(vertical: sheet ? 11 : 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            key,
            style: TextStyle(fontSize: sheet ? 14 : 13, color: c.textSecondary),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: sheet ? 14 : 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    final facts = Column(
      children: [
        pair(l10n.scheduledNext, Planned.nextOn(line.date, line.days)),
        pair(l10n.commonAccount, line.account),
        if (line.category.isNotEmpty) pair(l10n.commonCategory, line.category),
        pair(l10n.scheduledOnDue, l10n.scheduledOnDueValue),
      ],
    );
    final enter = _FilledButton(
      label: l10n.scheduledEnter,
      icon: sheet ? PcIcons.check : null,
      height: m.controlHeight + 4,
      onTap: onEnter,
    );
    final skip = _OutlineButton(
      label: l10n.scheduledSkip,
      height: m.controlHeight + 4,
      onTap: onSkip,
    );
    final actions = LayoutBuilder(
      builder: (context, constraints) =>
          sheet && constraints.maxWidth < _sheetButtonsSideBySide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [enter, skip],
            )
          : Row(
              spacing: 8,
              children: [
                Expanded(child: enter),
                Expanded(child: skip),
              ],
            ),
    );
    final manage = Row(
      spacing: 8,
      children: [
        Expanded(
          child: _TextButton(
            label: l10n.commonEdit,
            icon: PcIcons.edit,
            color: c.accentText,
            onTap: onEdit,
          ),
        ),
        Expanded(
          child: _TextButton(
            label: l10n.commonDelete,
            icon: PcIcons.trash,
            color: c.bad,
            onTap: onDelete,
          ),
        ),
      ],
    );

    if (sheet) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(child: title),
                Amount(
                  line.amount,
                  plus: true,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            facts,
            const SizedBox(height: 16),
            actions,
            const SizedBox(height: 4),
            manage,
          ],
        ),
      );
    }

    final state = switch (done) {
      _Done.entered => l10n.scheduledEnteredOn(
        line.account,
        dayMonth(line.date),
      ),
      _Done.skipped => l10n.scheduledSkippedTo(dayMonth(line.date)),
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                title,
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      CapsLabel(l10n.commonAmount),
                      Amount(
                        line.amount,
                        plus: true,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
                facts,
                actions,
                if (state != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: done == _Done.entered
                          ? c.okBackground
                          : c.surfaceMuted,
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        PcIcon(
                          PcIcons.check,
                          size: 16,
                          color: done == _Done.entered ? c.ok : c.textSecondary,
                        ),
                        Expanded(
                          child: Text(
                            state,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: done == _Done.entered
                                  ? c.ok
                                  : c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (later.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      CapsLabel(l10n.scheduledLater),
                      for (final d in later)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: c.line)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dayMonthYear(d),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                              Amount(
                                line.amount,
                                plus: true,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: manage,
        ),
      ],
    );
  }
}

class _NoLine extends StatelessWidget {
  const _NoLine({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
      child: Column(
        spacing: 12,
        children: [
          Text(
            l10n.scheduledEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
          _FilledButton(label: l10n.scheduledPlan, onTap: onAdd),
        ],
      ),
    );
  }
}

/// One month, Monday first, with the lines on the days they fall on.
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.lines,
    required this.today,
    required this.selected,
    required this.open,
    required this.month,
    required this.openDay,
    required this.onToggle,
    required this.onMonth,
    required this.onOpenDay,
    required this.onPick,
  });

  final List<_Line> lines;
  final DateTime today;
  final String? selected;
  final bool open;

  /// Counted from the current month.
  final int month;
  final String? openDay;
  final VoidCallback onToggle;
  final ValueChanged<int> onMonth;
  final ValueChanged<String?> onOpenDay;
  final ValueChanged<String> onPick;

  /// How far ahead the arrow looks for a month with something in it.
  static const _reach = 24;

  DateTime _first(int offset) => DateTime(today.year, today.month + offset);

  /// The lines on each day from [first] through [last].
  Map<String, List<_Line>> _days(DateTime first, DateTime last) {
    final days = <String, List<_Line>>{};
    for (final line in lines) {
      for (final d in occurrences(line.row, last)) {
        if (d.isBefore(first)) continue;
        days.putIfAbsent(dayKey(d), () => []).add(line);
      }
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    bool busy(int offset) {
      final first = _first(offset);
      return _days(first, DateTime(first.year, first.month + 1, 0)).isNotEmpty;
    }

    var next = month + 1;
    for (var k = month + 1; k <= month + _reach; k++) {
      if (busy(k)) {
        next = k;
        break;
      }
    }
    var previous = 0;
    for (var k = month - 1; k > 0; k--) {
      if (busy(k)) {
        previous = k;
        break;
      }
    }
    final first = _first(month);
    final shown = Month.of(first);
    final lead = weekColumn(first);
    final length = DateTime(first.year, first.month + 1, 0).day;
    final weeks = ((lead + length) / 7).ceil();
    final start = DateTime(first.year, first.month, 1 - lead);
    final byDay = _days(
      start,
      DateTime(start.year, start.month, start.day + weeks * 7 - 1),
    );

    Widget cell(int index) {
      final d = DateTime(start.year, start.month, start.day + index);
      final key = dayKey(d);
      final isToday = d == today;
      final out = d.isBefore(today) || d.month != first.month;
      final all = byDay[key] ?? const <_Line>[];
      final opened = openDay == key;
      final extra = all.length - 2;
      return Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
        color: out ? c.background : c.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 3,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isToday ? c.accent : null,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  d.day == 1 || index == 0 ? dayMonth(d) : '${d.day}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isToday ? c.onAccent : c.textTertiary,
                  ),
                ),
              ),
            ),
            for (final line in opened ? all : all.take(2))
              _CalendarItem(
                line: line,
                selected: line.id == selected,
                onTap: () => onPick(line.id),
              ),
            if (extra > 0)
              Tappable(
                onTap: () => onOpenDay(opened ? null : key),
                radius: 4,
                semanticLabel: opened
                    ? l10n.scheduledFoldLabel(dayMonth(d))
                    : l10n.scheduledMoreLabel(extra, dayMonth(d)),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.centerLeft,
                  child: ExcludeSemantics(
                    child: Text(
                      opened ? l10n.scheduledFold : l10n.scheduledMore(extra),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 2,
            children: [
              Semantics(
                expanded: open,
                child: Tappable(
                  onTap: onToggle,
                  child: Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.only(left: 4, right: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        AnimatedRotation(
                          turns: open ? 0 : -0.25,
                          duration: const Duration(milliseconds: 220),
                          curve: peculeCurve,
                          child: PcIcon(
                            PcIcons.chevD,
                            size: 16,
                            color: c.textSecondary,
                          ),
                        ),
                        CapsLabel(
                          l10n.scheduledCalendar,
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconAction(
                icon: PcIcon(
                  PcIcons.chevL,
                  size: 16,
                  color: month == 0 ? c.line : null,
                ),
                label: l10n.scheduledPreviousMonth,
                size: m.controlHeight,
                onTap: month == 0 ? null : () => onMonth(previous),
              ),
              SizedBox(
                width: 124,
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    monthTitle(shown),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              IconAction(
                icon: const PcIcon(PcIcons.chevR, size: 16),
                label: l10n.scheduledGoTo(monthYear(Month.of(_first(next)))),
                size: m.controlHeight,
                onTap: () => onMonth(next),
              ),
              const Spacer(),
              if (month != 0)
                Tappable(
                  onTap: () => onMonth(0),
                  child: Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    child: Text(
                      l10n.scheduledCurrentMonth,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Fold(
            open: open,
            child: Container(
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: c.line,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radius),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                spacing: 1,
                children: [
                  Row(
                    spacing: 1,
                    children: [
                      for (final head in inWeekOrder(weekdayHeads))
                        Expanded(
                          child: Container(
                            color: c.background,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                head.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.66,
                                  color: c.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (var w = 0; w < weeks; w++)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 1,
                        children: [
                          for (var k = 0; k < 7; k++)
                            Expanded(child: cell(w * 7 + k)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarItem extends StatelessWidget {
  const _CalendarItem({
    required this.line,
    required this.selected,
    required this.onTap,
  });

  final _Line line;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = line.amount > 0
        ? (c.okBackground, c.ok)
        : selected
        ? (c.accentSoft, c.accentText)
        : (c.surfaceMuted, c.text);
    final euros = (line.amount / 100).round() * 100;
    return Tappable(
      onTap: onTap,
      radius: 4,
      selected: selected,
      semanticLabel: '${line.payee}, ${formatCents(line.amount)}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
        ),
        child: ExcludeSemantics(
          child: Row(
            spacing: 4,
            children: [
              Expanded(
                child: Text(
                  line.payee,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
              Amount.text(
                formatCents(
                  euros,
                  plus: true,
                  bare: true,
                ).replaceAll(',00', ''),
                style: TextStyle(fontSize: 10.5, color: fg).amount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilledButton extends StatelessWidget {
  const _FilledButton({
    required this.label,
    required this.onTap,
    this.icon = PcIcons.plus,
    this.height,
  });

  final String label;
  final VoidCallback onTap;
  final String? icon;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Material(
      color: c.accent,
      borderRadius: BorderRadius.circular(m.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(m.radius),
        child: Container(
          constraints: BoxConstraints(minHeight: height ?? m.controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              if (icon != null) PcIcon(icon!, size: 16, color: c.onAccent),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.onAccent,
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

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.compact = false,
    this.height,
  });

  final String label;
  final VoidCallback onTap;
  final String? icon;
  final bool compact;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(m.radius),
        side: BorderSide(color: c.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(m.radius),
        child: Container(
          constraints: BoxConstraints(
            minHeight: height ?? (compact ? m.controlHeight : 48),
          ),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 10),
          child: Row(
            mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              if (icon != null) PcIcon(icon!, size: 16, color: c.text),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 13 : 14.5,
                    fontWeight: FontWeight.w600,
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

class _TextButton extends StatelessWidget {
  const _TextButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: context.metrics.controlHeight + 4,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            PcIcon(icon, size: 16, color: color),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
