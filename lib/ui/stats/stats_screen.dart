import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../budget/stats.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/accounts_screen.dart' show accountType;
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'charts.dart';
import 'stats_cards.dart';
import 'stats_export.dart';

enum StatsTab { spend, income, worth, forecast, habits }

enum StatsPeriod { month, quarter, year }

const _keep = Object();

/// What the statistics show: kept for the session, so that leaving the
/// screen and coming back finds it as it was.
@immutable
class StatsView {
  const StatsView({
    this.advanced = false,
    this.tab = StatsTab.spend,
    this.period = StatsPeriod.month,
    this.group,
    this.account,
    this.byGroup = false,
    this.slice,
  });

  final bool advanced;
  final StatsTab tab;
  final StatsPeriod period;

  /// The group the spending is narrowed to; null for all.
  final String? group;

  /// The account the spending is narrowed to; null for all.
  final String? account;

  /// The spending is shared out by group rather than by category.
  final bool byGroup;

  /// The slice picked out of the simple view's ring.
  final String? slice;

  StatsView copyWith({
    bool? advanced,
    StatsTab? tab,
    StatsPeriod? period,
    Object? group = _keep,
    Object? account = _keep,
    bool? byGroup,
    Object? slice = _keep,
  }) => StatsView(
    advanced: advanced ?? this.advanced,
    tab: tab ?? this.tab,
    period: period ?? this.period,
    group: group == _keep ? this.group : group as String?,
    account: account == _keep ? this.account : account as String?,
    byGroup: byGroup ?? this.byGroup,
    slice: slice == _keep ? this.slice : slice as String?,
  );
}

class StatsViewNotifier extends Notifier<StatsView> {
  @override
  StatsView build() => const StatsView();

  void advanced(bool on) => state = state.copyWith(advanced: on);

  void open(StatsTab tab) => state = state.copyWith(advanced: true, tab: tab);

  void period(StatsPeriod period) => state = state.copyWith(period: period);

  void group(String? id) => state = state.copyWith(group: id);

  void account(String? id) => state = state.copyWith(account: id);

  void byGroup(bool on) => state = state.copyWith(byGroup: on, slice: null);

  void pick(String? slice) =>
      state = state.copyWith(slice: state.slice == slice ? null : slice);
}

final statsViewProvider = NotifierProvider<StatsViewNotifier, StatsView>(
  StatsViewNotifier.new,
);

/// The id a slice of the ring is picked by: what has no category needs one.
String _sliceKey(Share s) => s.id ?? '-';

Month _plus(Month m, int months) {
  final index = m.year * 12 + m.month - 1 + months;
  return Month(index ~/ 12, index % 12 + 1);
}

DateTime _addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

String _cap(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// The figures every card draws from, computed once per build.
class _Figures {
  _Figures(this.data, DateTime now)
    : today = DateTime(now.year, now.month, now.day),
      month = Month.of(now),
      lines = spendingLines(data),
      budget = computeBudget(data, budgetMonthOfDay(data, dayKey(now)));

  final BudgetData data;
  final DateTime today;
  final Month month;
  final List<Spend> lines;
  final BudgetMonth budget;

  Month get previous => month.previous;

  late final now = monthPace(lines, month, today);
  late final before = monthPace(lines, previous, today);
  late final income = incomeIn(data, month);
  late final history = monthsWithData(data, monthsUpTo(month, 6));
  late final categories = {for (final c in data.categories) c.id: c};
  late final groups = {for (final g in data.groups) g.id: g};
  late final weekdays = weekdayAverages(lines, today);
  late final noWeek = weekdays.every((v) => v <= 0);
  late final worth = worthOn(data, today);

  /// Spending up to today: what is dated later has not happened yet.
  late final past = lines.where((l) => !l.date.isAfter(today)).toList();

  String categoryName(String? id) => id == null
      ? l10n.commonNoCategory
      : categories[id]?.name ?? l10n.commonNoCategory;

  String groupName(String? id) => switch (groups[id]) {
    final group? => groupLabel(group),
    null => l10n.commonNoCategory,
  };

  /// [byCategory] with names, or added up per group when [byGroup].
  List<Share> shares(Map<String?, int> byCategory, {required bool byGroup}) {
    final out = <String?, int>{};
    for (final MapEntry(key: id, value: amount) in byCategory.entries) {
      final key = byGroup ? groupOf(id) : id;
      out[key] = (out[key] ?? 0) + amount;
    }
    return [
      for (final MapEntry(key: id, value: amount) in out.entries)
        (
          id: id,
          name: byGroup ? groupName(id) : categoryName(id),
          amount: amount,
        ),
    ];
  }

  String? groupOf(String? categoryId) =>
      categoryId == null ? null : categories[categoryId]?.groupId;

  List<GroupRow> get liveGroups =>
      data.groups.where((g) => !g.deleted).toList()
        ..sort((a, b) => a.position.compareTo(b.position));

  List<AccountRow> get budgetAccounts =>
      data.accounts.where((a) => !a.deleted && a.kind != 'tracking').toList();

  /// Spent from the 1st of [m] through today, or through its last day.
  int spentThrough(Iterable<Spend> lines, Month m) =>
      spentBetween(lines, firstDay(m), monthCutoff(m, today));

  /// The first month of this year the budget has data for.
  Month get yearStart {
    final january = Month(month.year, 1);
    final first = monthsWithData(data, [
      for (var m = january; m.compareTo(month) <= 0; m = m.next) m,
    ]).first;
    return first;
  }

  List<Month> periodMonths(StatsPeriod p) => switch (p) {
    StatsPeriod.month => [month],
    StatsPeriod.quarter => monthsUpTo(month, 3),
    StatsPeriod.year => [
      for (var m = yearStart; m.compareTo(month) <= 0; m = m.next) m,
    ],
  };

  /// The months a chart of the period draws: six for a single month, for
  /// context. Months before the budget held anything are left out.
  List<Month> seriesMonths(StatsPeriod p) => switch (p) {
    StatsPeriod.month => history,
    StatsPeriod.quarter => monthsWithData(data, monthsUpTo(month, 3)),
    StatsPeriod.year => periodMonths(p),
  };
}

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, required this.wide, required this.desktop});

  final bool wide;

  /// Pointer layout: sections in a side list, figures to the cent.
  final bool desktop;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  final _tables = <String>{};
  final _chipKeys = [for (final _ in StatsTab.values) GlobalKey()];

  // Adjustments to the hypotheses of the projections.
  var _paceShift = 0;
  var _alert = 50000;
  var _extra = 5000;
  var _gainShift = 0;
  var _repayShift = 0;

  int? _heatDay;

  String? _toast;
  bool _toastOk = true;
  Timer? _toastTimer;

  List<StatCard> _cards = const [];

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  StatsViewNotifier get _view => ref.read(statsViewProvider.notifier);

  bool get _phone => !widget.wide;

  bool get _desktop => widget.desktop;

  String _money(int cents) =>
      _desktop ? formatCents(cents) : formatEuros(cents);

  Cell _cellMoney(int cents) => Cell.money(cents, desktop: _desktop);

  void _show(String message, {bool ok = true}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = message;
      _toastOk = ok;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _export(StatsTab tab, Month month) async {
    final tables = [
      for (final card in _cards)
        if (card.table ?? card.export case final t?) t.csv(card.title),
    ];
    final name = l10n.statsFile(Stats.fileSections[tab.index], month.key);
    try {
      final saved = await ref.read(fileSaverProvider)(
        name,
        csvDocument(tables),
      );
      if (saved != null && mounted) _show(l10n.statsFileSaved(saved));
    } catch (_) {
      if (mounted) _show(l10n.commonExportFailed, ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(budgetDataProvider).value;
    final today = ref.watch(todayProvider);
    final view = ref.watch(statsViewProvider);
    if (data == null) return const SizedBox();
    final f = _Figures(data, today);
    _cards = view.advanced
        ? _advanced(context, f, view)
        : _simple(context, f, view);
    final c = context.colors;
    final columns = _phone
        ? 1
        : view.advanced || !_desktop
        ? 2
        : 3;
    final viewKey = view.advanced ? 'a:${view.tab.name}' : 's';

    final body = ListView(
      key: PageStorageKey(viewKey),
      padding: _phone
          ? const EdgeInsets.fromLTRB(16, 4, 16, 24)
          : _desktop
          ? const EdgeInsets.fromLTRB(24, 20, 24, 28)
          : const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (view.advanced &&
            (view.tab == StatsTab.spend ||
                view.tab == StatsTab.income ||
                view.tab == StatsTab.worth)) ...[
          _filters(context, f, view),
          const SizedBox(height: 16),
        ],
        CardGrid(
          key: ValueKey(viewKey),
          columns: columns,
          gap: _phone ? 14 : 18,
          cards: _cards,
          tables: _tables,
          onTable: (id) => setState(() {
            if (!_tables.remove(id)) _tables.add(id);
          }),
        ),
      ],
    );

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context, f, view),
            if (view.advanced && !_desktop) _chips(context, view),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (view.advanced && _desktop) _sideNav(context, view),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: _phone ? 16 : 24,
          child: IgnorePointer(
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: peculeCurve,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _toast == null
                    ? const SizedBox.shrink()
                    : Semantics(
                        key: ValueKey(_toast),
                        liveRegion: true,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: c.text,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              PcIcon(
                                _toastOk ? PcIcons.check : PcIcons.warn,
                                size: 16,
                                color: c.background,
                              ),
                              Flexible(
                                child: Text(
                                  _toast!,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: c.background,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, _Figures f, StatsView view) {
    final c = context.colors;
    final modes = Segmented(
      label: l10n.statsDetail,
      labels: [l10n.statsSimple, l10n.statsAdvanced],
      selected: view.advanced ? 1 : 0,
      expand: _phone,
      onPick: (i) => _view.advanced(i == 1),
    );
    final export = !view.advanced
        ? null
        : Tooltip(
            message: l10n.statsExportView,
            excludeFromSemantics: true,
            child: Tappable(
              onTap: () => _export(view.tab, f.month),
              semanticLabel: l10n.statsExportView,
              child: ExcludeSemantics(
                child: Container(
                  height: _desktop ? context.metrics.controlHeight : 44,
                  width: _desktop ? null : 44,
                  padding: _desktop
                      ? const EdgeInsets.symmetric(horizontal: 12)
                      : null,
                  alignment: Alignment.center,
                  decoration: _phone
                      ? null
                      : BoxDecoration(
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(
                            context.metrics.radius,
                          ),
                        ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      PcIcon(
                        PcIcons.download,
                        color: _desktop ? c.text : c.textSecondary,
                      ),
                      if (_desktop)
                        Text(
                          l10n.statsExport,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
    final title = Semantics(
      header: true,
      child: Text(
        l10n.commonStatistics,
        style: _phone
            ? const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                height: 44 / 21,
              )
            : const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
      ),
    );
    if (_phone) {
      return SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              SizedBox(
                height: context.metrics.barHeight - 12,
                child: Row(children: [title, const Spacer(), ?export]),
              ),
              modes,
            ],
          ),
        ),
      );
    }
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 16,
        children: [title, const Spacer(), modes, ?export],
      ),
    );
  }

  Widget _chips(BuildContext context, StatsView view) {
    final c = context.colors;
    return Semantics(
      label: l10n.statsSection,
      container: true,
      child: _Swipe(
        padding: _phone
            ? const EdgeInsets.fromLTRB(16, 2, 16, 10)
            : const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Row(
          spacing: 8,
          children: [
            for (final tab in StatsTab.values)
              Tappable(
                onTap: () {
                  _view.open(tab);
                  final chip = _chipKeys[tab.index].currentContext;
                  if (chip != null) {
                    Scrollable.ensureVisible(
                      chip,
                      alignment: 0.5,
                      duration: const Duration(milliseconds: 240),
                      curve: peculeCurve,
                    );
                  }
                },
                selected: tab == view.tab,
                radius: 999,
                child: AnimatedContainer(
                  key: _chipKeys[tab.index],
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tab == view.tab ? c.text : c.surface,
                    border: tab == view.tab ? null : Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    Stats.tabs[tab.index].$1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tab == view.tab ? c.background : c.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sideNav(BuildContext context, StatsView view) {
    final c = context.colors;
    return Semantics(
      label: l10n.statsSections,
      container: true,
      child: Container(
        width: 208,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: c.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            for (final tab in StatsTab.values)
              Tappable(
                onTap: () => _view.open(tab),
                selected: tab == view.tab,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tab == view.tab ? c.accentSoft : null,
                    borderRadius: BorderRadius.circular(context.metrics.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        Stats.tabs[tab.index].$2,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: tab == view.tab
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: tab == view.tab ? c.accentText : c.text,
                        ),
                      ),
                      Text(
                        Stats.tabs[tab.index].$3,
                        style: TextStyle(fontSize: 12, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _periodLabel(_Figures f, StatsPeriod p) => switch (p) {
    StatsPeriod.month => monthTitle(f.month),
    StatsPeriod.quarter => l10n.statsQuarter,
    StatsPeriod.year => l10n.statsYear,
  };

  Widget _filters(BuildContext context, _Figures f, StatsView view) {
    final groups = f.liveGroups;
    final accounts = f.budgetAccounts;
    final group = groups.where((g) => g.id == view.group).firstOrNull;
    final account = accounts.where((a) => a.id == view.account).firstOrNull;
    final buttons = [
      _FilterButton<StatsPeriod>(
        what: l10n.commonPeriod,
        label: _periodLabel(f, view.period),
        icon: PcIcons.calendar,
        active: false,
        sheet: _phone,
        selected: view.period,
        onPick: _view.period,
        options: [
          PickOption(
            StatsPeriod.month,
            l10n.commonThisMonth,
            subtitle: monthTitle(f.month),
          ),
          PickOption(
            StatsPeriod.quarter,
            l10n.statsQuarter,
            subtitle: Stats.fromTo(_plus(f.month, -2), f.month),
          ),
          PickOption(
            StatsPeriod.year,
            l10n.statsYear,
            subtitle: Stats.yearSince(f.yearStart),
          ),
        ],
      ),
      if (view.tab == StatsTab.spend) ...[
        _FilterButton<String?>(
          what: l10n.commonCategories,
          label: group?.name ?? l10n.statsAllCategoriesShort,
          icon: PcIcons.tag,
          active: group != null,
          sheet: _phone,
          selected: group?.id,
          onPick: _view.group,
          options: [
            PickOption(null, l10n.statsAllCategories),
            for (final g in groups) PickOption(g.id, groupLabel(g)),
          ],
        ),
        _FilterButton<String?>(
          what: l10n.commonAccounts,
          label: account?.name ?? l10n.statsAllAccountsShort,
          icon: PcIcons.accounts,
          active: account != null,
          sheet: _phone,
          selected: account?.id,
          onPick: _view.account,
          options: [
            PickOption(null, l10n.commonAllAccounts),
            for (final a in accounts)
              PickOption(a.id, a.name, subtitle: accountType(a)),
          ],
        ),
      ],
    ];
    final row = Semantics(
      label: l10n.statsFilters,
      container: true,
      child: _phone
          ? _Swipe(child: Row(spacing: 8, children: buttons))
          : Wrap(spacing: 8, runSpacing: 8, children: buttons),
    );
    return row;
  }

  List<StatCard> _simple(BuildContext context, _Figures f, StatsView view) {
    final span = _phone
        ? 1
        : _desktop
        ? 3
        : 2;
    final now = f.now;
    final spent = now.spent;
    final income = f.income;
    final previous = f.previous;
    final prevDay = math.min(now.day, f.before.days);
    final prevAt = f.before.running[prevDay];
    final prevIncome = incomeIn(f.data, previous);

    final cards = <StatCard>[
      StatCard(
        id: 'now',
        title: l10n.commonThisMonth,
        span: span,
        say: l10n.statsNowSay(formatEuros(spent), formatEuros(income)),
        onMore: () => _view.open(StatsTab.income),
        chart: (w) => Tiles(
          width: w,
          tiles: [
            (
              label: l10n.commonSpent,
              value: formatEuros(spent),
              sub: prevAt == 0
                  ? l10n.statsNoComparison(monthName(previous))
                  : Stats.spentVs(
                      100 * (spent - prevAt) / prevAt,
                      prevDay,
                      previous,
                    ),
            ),
            (
              label: l10n.statsIncome,
              value: formatEuros(income),
              sub: prevIncome == 0
                  ? l10n.statsNoComparison(monthName(previous))
                  : Stats.incomeVs(
                      income - prevIncome,
                      formatEuros((income - prevIncome).abs()),
                      previous,
                    ),
            ),
            (
              label: l10n.statsKept,
              value: formatEuros(income - spent),
              sub: l10n.statsKeptShare(percent0(savedShare(income, spent))),
            ),
          ],
        ),
      ),
      _whereCard(context, f, view),
      _paceCard(context, f),
      _heldCard(context, f),
      _habitsCard(context, f, advanced: false),
      _fixedCard(context, f),
      _bufferCard(context, f),
      _worthCard(context, f),
      _goalsCard(context, f, span: _desktop ? 3 : 1),
    ];
    return cards;
  }

  StatCard _whereCard(BuildContext context, _Figures f, StatsView view) {
    final c = context.colors;
    final shares = f.shares(
      spentByCategory(f.past, [f.month]),
      byGroup: view.byGroup,
    );
    final slices = topShares(shares, 5, l10n.statsOthers);
    final total = f.now.spent;
    final picked = slices.indexWhere((s) => _sliceKey(s) == view.slice);
    Color colorOf(int i) =>
        slices[i].id == '' ? c.chartOther : c.chartSeries[i];
    final top = slices.firstOrNull;
    final rowHeight = _desktop ? 30.0 : 40.0;

    Widget rows() => Column(
      spacing: 2,
      children: [
        for (final (i, s) in slices.indexed)
          Tappable(
            onTap: () => _view.pick(_sliceKey(s)),
            selected: i == picked,
            child: Container(
              constraints: BoxConstraints(minHeight: rowHeight),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: i == picked ? c.surfaceMuted : null,
                borderRadius: BorderRadius.circular(context.metrics.radius),
              ),
              child: Row(
                spacing: 8,
                children: [
                  LegendKey(colorOf(i)),
                  Expanded(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: i == picked
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  Figure(
                    percent0(total == 0 ? 0 : 100 * s.amount / total),
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                  SizedBox(
                    width: 62,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Figure(
                        formatEuros(s.amount),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );

    return StatCard(
      id: 'where',
      title: l10n.statsWhere,
      say: top == null
          ? l10n.commonNoSpending
          : l10n.statsTopShare(
              top.name,
              percent0(total == 0 ? 0 : 100 * top.amount / total),
            ),
      onMore: () => _view.open(StatsTab.spend),
      top: [
        if (slices.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Segmented(
              label: l10n.statsGroupBy,
              labels: [l10n.commonCategories, l10n.statsGroups],
              selected: view.byGroup ? 1 : 0,
              onPick: (i) => _view.byGroup(i == 1),
            ),
          ),
      ],
      chart: slices.isEmpty
          ? null
          : (w) {
              final donut = DonutChart(
                slices: [
                  for (final (i, s) in slices.indexed)
                    (color: colorOf(i), value: s.amount),
                ],
                selected: picked < 0 ? null : picked,
                onTap: (i) => _view.pick(_sliceKey(slices[i])),
                label: picked < 0 ? l10n.statsTotal : slices[picked].name,
                value: formatEuros(picked < 0 ? total : slices[picked].amount),
              );
              // Beside the ring only when the names still fit.
              return widget.wide && !_desktop && w >= 420
                  ? Row(
                      spacing: 14,
                      children: [
                        donut,
                        Expanded(child: rows()),
                      ],
                    )
                  : Column(spacing: 14, children: [donut, rows()]);
            },
    );
  }

  StatCard _paceCard(BuildContext context, _Figures f) {
    final c = context.colors;
    final now = f.now;
    final before = f.before;
    final day = now.day;
    final cd = now.running;
    final cn = before.running;
    final prevDay = math.min(day, before.days);
    final gap = cd[day] - cn[prevDay];
    final max = math.max(cn.last, cd[day]) * 1.12;
    final alone = before.spent == 0;
    final blank = max == 0;
    return StatCard(
      id: 'pace',
      title: l10n.statsPace,
      say: alone
          ? l10n.statsPaceAlone(dayOfMonth(day), formatEuros(now.spent))
          : Stats.paceSay(day, gap, formatEuros(gap.abs()), f.previous),
      onMore: () => _view.open(StatsTab.forecast),
      legend: blank
          ? const []
          : [
              (LegendKey(c.accent, line: true), l10n.commonThisMonth),
              if (!alone)
                (
                  LegendKey(c.chartOther, line: true),
                  _cap(monthName(f.previous)),
                ),
            ],
      chart: blank
          ? null
          : (w) => LineChart(
              width: w,
              height: 130,
              spec: LineSpec(
                n: now.days,
                max: max == 0 ? 1 : max,
                semantics: l10n.statsPaceAria(
                  dayOfMonth(day),
                  formatEuros(now.spent),
                  formatEuros(cn[prevDay]),
                  monthName(f.previous),
                ),
                solid: [
                  for (var d = 1; d <= day; d++) (d - 1, cd[d].toDouble()),
                ],
                ghost: [
                  if (!alone)
                    for (var d = 1; d <= before.days; d++)
                      (d - 1, cn[d].toDouble()),
                ],
                marks: [
                  if (!alone)
                    (
                      i: day - 1,
                      v: cn[prevDay].toDouble(),
                      text: null,
                      color: c.chartOther,
                    ),
                  (
                    i: day - 1,
                    v: cd[day].toDouble(),
                    text: l10n.statsTodayMark(formatEuros(now.spent)),
                    color: null,
                  ),
                ],
                xs: _dayTicks(day, now.days, dayOfMonth(day)),
                tip: (i) => ChartTip(l10n.statsAtDay(dayOfMonth(i + 1)), [
                  if (i < day)
                    TipRow(
                      formatCents(cd[i + 1]),
                      l10n.statsThisMonthLower,
                      color: c.accent,
                    ),
                  if (!alone && i < before.days)
                    TipRow(
                      formatCents(cn[i + 1]),
                      monthName(f.previous),
                      color: c.chartOther,
                    ),
                ]),
              ),
            ),
    );
  }

  /// The first day, [day] and the last, without repeating one.
  List<(int, String)> _dayTicks(int day, int days, String label) {
    final ticks = {0: dayOfMonth(1), days - 1: dayOfMonth(days)};
    if (day > 1 && day < days) ticks[day - 1] = label;
    return [for (final e in ticks.entries) (e.key, e.value)];
  }

  StatCard _heldCard(BuildContext context, _Figures f) {
    final c = context.colors;
    final month = f.budget.month;
    final groups = [
      for (final g in f.budget.groups)
        if (g.categories.where((l) => !savesAhead(l.category, month)).toList()
            case final lines when lines.isNotEmpty)
          (
            name: groupLabel(g.group),
            spent: lines.fold(0, (s, l) => s - l.activity),
            assigned: lines.fold(0, (s, l) => s + l.assigned),
            over: lines
                .where((l) => l.available < 0)
                .fold(0, (s, l) => s - l.available),
            who: [
              for (final l in lines)
                if (l.available < 0) l.category.name,
            ],
          ),
    ].where((g) => g.spent != 0 || g.assigned != 0).toList();
    final top = groups.fold(
      1,
      (m, g) => math.max(m, math.max(g.spent, g.assigned)),
    );
    final count = f.budget.categories.length;
    final over = f.budget.overspent.length;
    return StatCard(
      id: 'held',
      title: l10n.statsHeld,
      say: Stats.heldSay(over, count),
      onMore: () => _view.open(StatsTab.spend),
      rows: (w) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final g in groups)
            BarRow(
              width: w,
              name: g.name,
              figure: l10n.statsSpentOf(
                formatEuros(g.spent),
                formatEuros(g.assigned),
              ),
              bar: (
                fill: 100 * (g.spent - g.over) / top,
                color: c.accent,
                over: 100 * g.over / top,
                rest: 100 * math.max(0, g.assigned - g.spent) / top,
              ),
              note: g.over > 0
                  ? (
                      text: l10n.statsOverBy(
                        formatCents(g.over),
                        g.who.join(', '),
                      ),
                      color: c.bad,
                      icon: PcIcons.warn,
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  ColumnSpec _weekColumns(BuildContext context, _Figures f, bool advanced) {
    final c = context.colors;
    final wd = f.weekdays;
    final top = wd.reduce(math.max);
    final best = wd.indexOf(top);
    final order = inWeekOrder([for (var i = 0; i < 7; i++) i]);
    return ColumnSpec(
      max: top == 0 ? 1 : top.toDouble(),
      dim: true,
      initial: order.indexOf(best),
      tipRoom: advanced,
      items: [
        for (final (i, v) in [for (final i in order) (i, wd[i])])
          ColumnItem(
            label: Stats.weekdayShort(i),
            a: v.toDouble(),
            colorA: c.accent,
            value: i == best && top > 0 ? formatEuros(v) : null,
            semantics: l10n.statsWeekdayAria(Stats.weekday(i), formatCents(v)),
            tip: advanced
                ? ChartTip(Stats.weekday(i), [
                    TipRow(formatCents(v), l10n.statsOnAverage),
                  ])
                : null,
          ),
      ],
    );
  }

  String _weekSay(_Figures f) {
    final wd = f.weekdays;
    final top = wd.reduce(math.max);
    if (top <= 0) return l10n.statsNoWeek;
    return l10n.statsWeekSay(
      l10n.dateWeekday('${wd.indexOf(top) + 1}'),
      formatEuros(top),
    );
  }

  StatCard _habitsCard(
    BuildContext context,
    _Figures f, {
    required bool advanced,
  }) {
    final payees = topPayees(f.lines, firstDay(f.month), f.today, count: 5);
    return StatCard(
      id: 'habits',
      title: l10n.statsHabits,
      say: _weekSay(f),
      onMore: () => _view.open(StatsTab.habits),
      chart: f.noWeek
          ? null
          : (w) => ColumnChart(
              width: w,
              height: 96,
              spec: _weekColumns(context, f, advanced),
            ),
      rowsTitle: payees.isEmpty ? null : l10n.statsTopPayeesNow,
      rows: payees.isEmpty
          ? null
          : (w) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in payees)
                  BarRow(
                    width: w,
                    name: p.payee.isEmpty
                        ? l10n.commonNoPayee
                        : payeeLabel(p.payee),
                    figure: formatEuros(p.total),
                    sub: l10n.settingsOps(p.count),
                  ),
              ],
            ),
    );
  }

  StatCard _fixedCard(BuildContext context, _Figures f) {
    final charges = recurringCharges(f.data);
    final perMonth = charges.fold(0, (s, ch) => s + ch.perMonth);
    return StatCard(
      id: 'fixed',
      title: l10n.statsFixedCharges,
      say: charges.isEmpty
          ? l10n.statsNoFixed
          : l10n.statsFixedSay(
              formatCents(perMonth),
              formatCents(perMonth * 12),
            ),
      onMore: () => _view.open(StatsTab.forecast),
      rows: charges.isEmpty
          ? null
          : (w) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final ch in charges)
                  BarRow(
                    width: w,
                    name: ch.row.payee.isEmpty
                        ? l10n.commonNoPayee
                        : payeeLabel(ch.row.payee),
                    figure: formatCents(-ch.row.amount),
                    sub: Stats.chargeLine(
                      repeatLabel(ch.every),
                      parseDay(ch.row.date!),
                      ch.every == Repeat.month
                          ? null
                          : formatCents(ch.perMonth),
                    ),
                  ),
              ],
            ),
    );
  }

  /// The buffer of every month of the history that has one.
  List<(Month, int)> _buffers(_Figures f) => [
    for (final m in f.history)
      if (bufferDays(f.data, f.lines, m, f.today) case final days?) (m, days),
  ];

  LineSpec _spark(
    List<(Month, int)> points,
    String Function(int) unit, {
    required bool area,
  }) {
    final values = [for (final p in points) p.$2];
    final low = values.reduce(math.min).toDouble();
    final high = values.reduce(math.max).toDouble();
    final pad = low == high ? math.max(1.0, high.abs() * 0.1) : 0.0;
    return LineSpec(
      n: values.length,
      min: low * (low > 0 ? 0.96 : 1.04) - pad,
      max: high * (high > 0 ? 1.02 : 0.98) + pad,
      area: area,
      solid: [for (final (i, v) in values.indexed) (i, v.toDouble())],
      marks: [
        (
          i: values.length - 1,
          v: values.last.toDouble(),
          text: null,
          color: null,
        ),
      ],
      xs: [
        (0, monthAxis(points.first.$1)),
        if (points.length > 1) (points.length - 1, monthAxis(points.last.$1)),
      ],
      semantics: l10n.statsSparkAria(
        values.length - 1,
        unit(values.first),
        unit(values.last),
      ),
      tip: (i) =>
          ChartTip(monthAxis(points[i].$1), [TipRow(unit(values[i]), '')]),
    );
  }

  StatCard _bufferCard(BuildContext context, _Figures f) {
    final points = _buffers(f);
    final now = points.lastOrNull;
    if (now == null || now.$1 != f.month) {
      return StatCard(
        id: 'buffer',
        title: l10n.statsBuffer,
        say: l10n.statsNoBuffer,
        onMore: () => _view.open(StatsTab.forecast),
      );
    }
    final first = points.first;
    return StatCard(
      id: 'buffer',
      title: l10n.statsBuffer,
      big: l10n.statsDays(now.$2),
      bigIsFigure: false,
      say: Stats.bufferSay(
        now.$2,
        points.length > 1 ? now.$2 - first.$2 : null,
        points.length > 1 ? first.$1 : null,
      ),
      onMore: () => _view.open(StatsTab.forecast),
      chart: (w) => LineChart(
        width: w,
        height: 52,
        spec: _spark(points, l10n.statsDays, area: false),
      ),
    );
  }

  List<(Month, int)> _netHistory(_Figures f) => [
    for (final m in f.history)
      (m, worthOn(f.data, monthCutoff(m, f.today)).net),
  ];

  StatCard _worthCard(BuildContext context, _Figures f) {
    final points = _netHistory(f);
    final net = f.worth.net;
    final change = net - points.first.$2;
    return StatCard(
      id: 'worth',
      title: l10n.statsWorth,
      big: formatEuros(net),
      say: Stats.worthSay(formatCents(change, plus: true), points.length - 1),
      onMore: () => _view.open(StatsTab.worth),
      chart: (w) => LineChart(
        width: w,
        height: 52,
        spec: _spark(points, formatCents, area: true),
      ),
    );
  }

  StatCard _goalsCard(BuildContext context, _Figures f, {required int span}) {
    final c = context.colors;
    final goals = goalForecasts(f.data, f.budget);
    final late = goals.where((g) => g.late).length;
    return StatCard(
      id: 'goals',
      title: l10n.commonGoals,
      span: span,
      say: goals.isEmpty
          ? l10n.statsNoGoals
          : Stats.goalsSay(late, goals.length),
      onMore: () => _view.open(StatsTab.forecast),
      rows: goals.isEmpty
          ? null
          : (w) => RowGrid(
              width: w,
              min: 280,
              children: [
                for (final g in goals)
                  (w) => BarRow(
                    width: w,
                    name: g.line.category.name,
                    figure: l10n.statsSpentOf(
                      formatEuros(g.have),
                      formatEuros(g.target),
                    ),
                    percent: percent0(g.share.toDouble()),
                    bar: (
                      fill: g.share.toDouble(),
                      color: c.accent,
                      over: 0,
                      rest: 100 - g.share.toDouble(),
                    ),
                    sub: g.left == 0
                        ? l10n.statsReached
                        : g.months == null
                        ? l10n.statsNoRate
                        : l10n.statsReachedIn(
                            monthYear(_plus(f.month, g.months!)),
                          ),
                    note: g.late && g.months != null
                        ? (
                            text: l10n.statsLateBy(
                              g.months! - g.dueIn!,
                              monthYear(_plus(f.month, g.dueIn!)),
                            ),
                            color: c.warn,
                            icon: PcIcons.clock,
                          )
                        : null,
                  ),
              ],
            ),
    );
  }

  List<StatCard> _advanced(BuildContext context, _Figures f, StatsView view) {
    return switch (view.tab) {
      StatsTab.spend => _spendCards(context, f, view),
      StatsTab.income => [_incomeCard(context, f, view)],
      StatsTab.worth => _worthCards(context, f, view),
      StatsTab.forecast => _forecastCards(context, f),
      StatsTab.habits => _habitCards(context, f),
    };
  }

  List<(double, String)> _ticks(List<int> values) => [
    for (final v in values) (v.toDouble(), formatEuros(v)),
  ];

  String _monthTitle(List<Month> months, StatsPeriod period) {
    if (period == StatsPeriod.year) return l10n.statsYear;
    return l10n.statsMonthsTitle('${months.length}');
  }

  List<StatCard> _spendCards(BuildContext context, _Figures f, StatsView view) {
    final c = context.colors;
    final group = f.liveGroups.where((g) => g.id == view.group).firstOrNull;
    final account = f.budgetAccounts
        .where((a) => a.id == view.account)
        .firstOrNull;
    final lines = f.past
        .where(
          (l) =>
              (account == null || l.accountId == account.id) &&
              (group == null || f.groupOf(l.categoryId) == group.id),
        )
        .toList();
    final list =
        f
            .shares(
              spentByCategory(lines, f.periodMonths(view.period)),
              byGroup: view.byGroup,
            )
            .where((r) => r.amount > 0)
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));
    final total = list.fold(0, (s, r) => s + r.amount);
    final top = list.firstOrNull?.amount ?? 1;
    final period = view.period == StatsPeriod.month
        ? monthYear(f.month)
        : _periodLabel(f, view.period).toLowerCase();

    final breakdown = StatCard(
      id: 'breakdown',
      title: l10n.statsBreakdown,
      span: _phone ? 1 : 2,
      rowsAreChart: true,
      say: list.isEmpty
          ? l10n.statsNoMatch
          : l10n.statsBreakdownSay(
              formatCents(total),
              period,
              list.first.name,
              percent1(100 * list.first.amount / total),
            ),
      top: [
        Align(
          alignment: Alignment.centerLeft,
          child: Segmented(
            label: l10n.statsGroupBy,
            labels: [l10n.commonCategories, l10n.statsGroups],
            selected: view.byGroup ? 1 : 0,
            onPick: (i) => _view.byGroup(i == 1),
          ),
        ),
      ],
      rows: list.isEmpty
          ? null
          : (w) => RowGrid(
              width: w,
              min: _phone ? null : 300,
              children: [
                for (final r in list)
                  (w) => BarRow(
                    width: w,
                    name: r.name,
                    figure: formatCents(r.amount),
                    percent: percent1(100 * r.amount / total),
                    bar: (
                      fill: 100 * r.amount / top,
                      color: c.accent,
                      over: 0,
                      rest: 100 - 100 * r.amount / top,
                    ),
                  ),
              ],
            ),
      table: StatTable(
        header: [
          view.byGroup ? l10n.commonGroup : l10n.commonCategory,
          l10n.commonAmount,
          l10n.statsShare,
        ],
        widths: const [38, 31, 31],
        rows: [
          for (final r in list)
            [
              Cell(r.name),
              _cellMoney(r.amount),
              Cell(percent1(100 * r.amount / total), figure: true),
            ],
        ],
      ),
    );

    final series = f.seriesMonths(view.period);
    final spent = [for (final m in series) f.spentThrough(lines, m)];
    final average = (spent.fold(0, (a, b) => a + b) / spent.length).round();
    final ticks = niceTicks(math.max(average, spent.reduce(math.max)));
    final max = math.max(spent.reduce(math.max), ticks.last);
    String versus(int v) =>
        average == 0 ? '—' : signedPercent(100 * (v - average) / average);
    final sixMonths = StatCard(
      id: 'months',
      title: _monthTitle(series, view.period),
      say: Stats.averageSay(formatCents(average), f.month),
      chart: (w) => ColumnChart(
        width: w,
        height: 170,
        spec: ColumnSpec(
          max: max == 0 ? 1 : max.toDouble(),
          ticks: _ticks(ticks),
          dim: true,
          tipRoom: true,
          initial: series.length - 1,
          reference: (
            value: average.toDouble(),
            label: l10n.statsAverage(formatEuros(average)),
          ),
          items: [
            for (final (i, m) in series.indexed)
              ColumnItem(
                label: monthAxis(m),
                a: spent[i].toDouble(),
                colorA: c.accent,
                semantics: l10n.commonLabelValue(
                  monthAxis(m),
                  formatCents(spent[i]),
                ),
                tip: ChartTip(Stats.inProgressIf(monthAxis(m), m == f.month), [
                  TipRow(formatCents(spent[i]), l10n.statsSpentLower),
                  TipRow(versus(spent[i]), l10n.statsVersusAverage),
                ]),
              ),
          ],
        ),
      ),
      table: StatTable(
        header: [l10n.statsMonth, l10n.commonSpent, l10n.statsVersusAverage],
        widths: const [38, 31, 31],
        rows: [
          for (final (i, m) in series.indexed)
            [
              Cell(monthAxis(m)),
              _cellMoney(spent[i]),
              Cell(versus(spent[i]), figure: true),
            ],
        ],
      ),
    );

    final moved = shifts(lines, f.month, f.today);
    final changed = StatCard(
      id: 'changed',
      title: l10n.statsChanged,
      say: moved == null
          ? l10n.statsNoHistory
          : moved.isEmpty
          ? l10n.statsNothingChanged
          : l10n.statsChangedSay(f.categoryName(moved.first.categoryId)),
      rows: moved == null || moved.isEmpty
          ? null
          : (w) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in moved)
                  BarRow(
                    width: w,
                    name: f.categoryName(s.categoryId),
                    figure: formatCents(s.now - s.usual, plus: true),
                    sub: Stats.changedLine(
                      s.now - s.usual,
                      formatCents((s.now - s.usual).abs()),
                      formatCents(s.usual),
                    ),
                    note: (
                      text: s.now > s.usual ? l10n.statsUp : l10n.statsDown,
                      color: c.textSecondary,
                      icon: s.now > s.usual ? PcIcons.chevU : PcIcons.chevD,
                    ),
                  ),
              ],
            ),
      export: StatTable(
        header: [l10n.commonCategory, l10n.statsGap, l10n.statsUsual],
        widths: const [38, 31, 31],
        rows: [
          for (final s in moved ?? const <Shift>[])
            [
              Cell(f.categoryName(s.categoryId)),
              _cellMoney(s.now - s.usual),
              _cellMoney(s.usual),
            ],
        ],
      ),
    );
    return [breakdown, sixMonths, changed];
  }

  StatCard _incomeCard(BuildContext context, _Figures f, StatsView view) {
    final c = context.colors;
    final series = f.seriesMonths(view.period);
    final income = [for (final m in series) incomeIn(f.data, m)];
    final spent = [for (final m in series) f.spentThrough(f.lines, m)];
    final period = f.periodMonths(view.period);
    final pIncome = period.fold(0, (s, m) => s + incomeIn(f.data, m));
    final pSpent = period.fold(0, (s, m) => s + f.spentThrough(f.lines, m));
    if ([...income, ...spent, pIncome, pSpent].every((v) => v == 0)) {
      return StatCard(
        id: 'income',
        title: l10n.statsIncomeTitle,
        span: _phone ? 1 : 2,
        say: l10n.statsNoIncome,
      );
    }
    final top = [...income, ...spent].reduce(math.max);
    final ticks = niceTicks(top);
    final max = math.max(top, ticks.last);
    final c1 = c.chartSeries[0];
    final c2 = c.chartSeries[1];
    return StatCard(
      id: 'income',
      title: l10n.statsIncomeTitle,
      span: _phone ? 1 : 2,
      say: l10n.statsIncomeSay(percent1(savedShare(pIncome, pSpent))),
      top: [
        LayoutBuilder(
          builder: (context, box) => Tiles(
            width: box.maxWidth,
            tiles: [
              (
                label: l10n.statsSaved,
                value: _money(pIncome - pSpent),
                sub: _periodLabel(f, view.period),
              ),
              (
                label: l10n.statsSavingRate,
                value: percent1(savedShare(pIncome, pSpent)),
                sub: l10n.statsOfIncome,
              ),
              (
                label: l10n.statsPerMonth,
                value: _money(((pIncome - pSpent) / period.length).round()),
                sub: l10n.statsOnAverage,
              ),
            ],
          ),
        ),
      ],
      legend: [
        (LegendKey(c1), l10n.statsIncome),
        (LegendKey(c2), l10n.statsExpenses),
      ],
      chart: (w) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          ColumnChart(
            width: w,
            height: 180,
            spec: ColumnSpec(
              max: max == 0 ? 1 : max.toDouble(),
              ticks: _ticks(ticks),
              tipRoom: true,
              initial: series.length - 1,
              items: [
                for (final (i, m) in series.indexed)
                  ColumnItem(
                    label: monthAxis(m),
                    a: income[i].toDouble(),
                    colorA: c1,
                    b: spent[i].toDouble(),
                    colorB: c2,
                    semantics: l10n.statsIncomeAria(
                      monthAxis(m),
                      formatCents(income[i]),
                      formatCents(spent[i]),
                      formatCents(income[i] - spent[i]),
                    ),
                    tip: ChartTip(
                      Stats.inProgressIf(monthAxis(m), m == f.month),
                      [
                        TipRow(
                          formatCents(income[i]),
                          l10n.statsIncomeLower,
                          color: c1,
                          box: true,
                        ),
                        TipRow(
                          formatCents(spent[i]),
                          l10n.statsExpensesLower,
                          color: c2,
                          box: true,
                        ),
                        TipRow(
                          formatCents(income[i] - spent[i]),
                          l10n.statsSavedLower(
                            percent1(savedShare(income[i], spent[i])),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      table: StatTable(
        header: [
          l10n.statsMonth,
          l10n.statsIncome,
          l10n.statsExpenses,
          l10n.statsSaved,
        ],
        widths: const [22, 26, 26, 26],
        rows: [
          for (final (i, m) in series.indexed)
            [
              Cell(monthAxis(m)),
              _cellMoney(income[i]),
              _cellMoney(spent[i]),
              _cellMoney(income[i] - spent[i]),
            ],
        ],
        footer: [
          Cell(l10n.statsTotal),
          _cellMoney(income.fold(0, (a, b) => a + b)),
          _cellMoney(spent.fold(0, (a, b) => a + b)),
          _cellMoney(
            income.fold(0, (a, b) => a + b) - spent.fold(0, (a, b) => a + b),
          ),
        ],
      ),
    );
  }

  List<StatCard> _worthCards(BuildContext context, _Figures f, StatsView view) {
    final c = context.colors;
    final c1 = c.chartSeries[0];
    final c2 = c.chartSeries[1];
    final series = f.seriesMonths(view.period);
    final worth = [
      for (final m in series) worthOn(f.data, monthCutoff(m, f.today)),
    ];
    final top = worth.map((w) => w.assets).reduce(math.max);
    final ticks = niceTicks(top);
    final max = math.max(top, ticks.last);
    final change = worth.last.net - worth.first.net;

    final history = worth.every((w) => w.assets == 0 && w.debts == 0)
        ? StatCard(
            id: 'history',
            title: l10n.statsWorthTitle,
            span: _phone ? 1 : 2,
            say: l10n.statsNoWorth,
          )
        : StatCard(
            id: 'history',
            title: l10n.statsWorthTitle,
            span: _phone ? 1 : 2,
            say: l10n.statsWorthAdvancedSay(
              formatCents(f.worth.net),
              formatCents(change, plus: true),
              monthName(series.first),
            ),
            legend: [
              (LegendKey(c1), l10n.commonAssets),
              (LegendKey(c2), l10n.commonDebts),
              (LegendKey(c.text, line: true), l10n.commonNetWorth),
            ],
            chart: (w) => ColumnChart(
              width: w,
              height: 190,
              spec: ColumnSpec(
                max: max == 0 ? 1 : max.toDouble(),
                ticks: _ticks(ticks),
                tipRoom: true,
                initial: series.length - 1,
                line: [for (final x in worth) x.net.toDouble()],
                items: [
                  for (final (i, m) in series.indexed)
                    ColumnItem(
                      label: monthAxis(m),
                      a: worth[i].assets.toDouble(),
                      colorA: c1,
                      b: worth[i].debts.toDouble(),
                      colorB: c2,
                      semantics: l10n.statsWorthAria(
                        monthAxis(m),
                        formatCents(worth[i].assets),
                        formatCents(worth[i].debts),
                        formatCents(worth[i].net),
                      ),
                      tip: ChartTip(monthAxis(m), [
                        TipRow(
                          formatCents(worth[i].assets),
                          l10n.commonAssets.toLowerCase(),
                          color: c1,
                          box: true,
                        ),
                        TipRow(
                          formatCents(worth[i].debts),
                          l10n.commonDebts.toLowerCase(),
                          color: c2,
                          box: true,
                        ),
                        TipRow(
                          formatCents(worth[i].net),
                          l10n.statsNet.toLowerCase(),
                        ),
                      ]),
                    ),
                ],
              ),
            ),
            table: StatTable(
              header: [
                l10n.statsMonth,
                l10n.commonAssets,
                l10n.commonDebts,
                l10n.statsNet,
              ],
              widths: const [31, 23, 23, 23],
              rows: [
                for (final (i, m) in series.indexed)
                  [
                    Cell(monthAxis(m)),
                    _cellMoney(worth[i].assets),
                    _cellMoney(worth[i].debts),
                    _cellMoney(worth[i].net),
                  ],
              ],
            ),
          );

    final balances = balancesOn(f.data, f.today);
    final accounts = {
      for (final a in f.data.accounts)
        if (!a.deleted) a.id: a,
    };
    final positive = [
      for (final e in balances.entries)
        if (e.value > 0) (account: accounts[e.key]!, balance: e.value),
    ]..sort((a, b) => b.balance.compareTo(a.balance));
    final negative = [
      for (final e in balances.entries)
        if (e.value < 0) (account: accounts[e.key]!, balance: e.value),
    ]..sort((a, b) => a.balance.compareTo(b.balance));
    final assets = positive.fold(0, (s, a) => s + a.balance);
    final debts = negative.fold(0, (s, a) => s - a.balance);
    double shareOf(int balance) =>
        100 * balance.abs() / (balance > 0 ? assets : debts);

    if (positive.isEmpty && negative.isEmpty) {
      return [
        history,
        StatCard(
          id: 'accounts',
          title: l10n.statsAccountShares,
          span: _phone ? 1 : 2,
          say: l10n.statsNoWorth,
        ),
      ];
    }
    final shares = StatCard(
      id: 'accounts',
      title: l10n.statsAccountShares,
      span: _phone ? 1 : 2,
      rowsAreChart: true,
      say: l10n.statsAccountsSay(formatCents(assets), formatCents(debts)),
      legend: [
        (LegendKey(c1), l10n.commonAssets),
        (LegendKey(c2), l10n.commonDebts),
      ],
      rows: (w) => RowGrid(
        width: w,
        min: 280,
        children: [
          for (final a in [...positive, ...negative])
            (w) => BarRow(
              width: w,
              name: a.account.name,
              figure: formatCents(a.balance.abs()),
              percent: percent0(shareOf(a.balance)),
              sub: Stats.accountShare(accountType(a.account), a.balance > 0),
              bar: (
                fill: shareOf(a.balance),
                color: a.balance > 0 ? c1 : c2,
                over: 0,
                rest: 100 - shareOf(a.balance),
              ),
            ),
        ],
      ),
      table: StatTable(
        header: [l10n.commonAccount, l10n.commonBalance, l10n.statsShare],
        widths: const [38, 31, 31],
        rows: [
          for (final a in [...positive, ...negative])
            [
              Cell(a.account.name),
              _cellMoney(a.balance),
              Cell(percent0(shareOf(a.balance)), figure: true),
            ],
        ],
      ),
    );
    return [history, shares];
  }

  Hypothesis _step(
    String label,
    String value,
    String what, {
    required VoidCallback minus,
    required VoidCallback plus,
  }) => Hypothesis(
    label,
    value: value,
    what: what,
    minus: () => setState(minus),
    plus: () => setState(plus),
  );

  List<StatCard> _forecastCards(BuildContext context, _Figures f) {
    final c = context.colors;
    final now = f.now;
    final pace0 = now.pace;
    final pace = math.max(0, pace0 + _paceShift);
    final paceStep = _step(
      l10n.statsDailySpending,
      formatCents(pace),
      l10n.statsDailySpendingLower,
      minus: () => _paceShift = math.max(-pace0, _paceShift - 500),
      plus: () => _paceShift += 500,
    );
    final day = now.day;
    final days = now.days;
    int at(int d, [double factor = 1]) => expectedBy(now, pace, d, factor);
    final expected = at(days);
    final low = at(days, 0.8);
    final high = at(days, 1.2);
    final assigned = assignedToSpend(f.budget);
    final gap = expected - assigned;
    final atRisk = risks(
      f.budget,
      f.lines,
      f.today,
      factor: pace0 == 0 ? 1 : pace / pace0,
    );
    final top = math.max(high, assigned);
    final band = Color.lerp(c.surface, c.accent, 0.22)!;

    // Nothing spent, nothing to spend: there is no month to project.
    if (top == 0) {
      return [
        StatCard(
          id: 'end',
          title: l10n.statsEndOfMonth,
          tag: l10n.statsEstimate,
          span: _phone ? 1 : 2,
          say: l10n.commonNoSpending,
        ),
        _cashCard(context, f, pace, paceStep),
        _goalsAheadCard(context, f),
        ..._aheadCards(context, f),
      ];
    }
    final end = StatCard(
      id: 'end',
      title: l10n.statsEndOfMonth,
      tag: l10n.statsEstimate,
      span: _phone ? 1 : 2,
      say: Stats.endSay(
        formatEuros(expected),
        formatEuros(low),
        formatEuros(high),
        gap,
        formatEuros(gap.abs()),
      ),
      legend: [
        (LegendKey(c.accent, line: true), l10n.commonSpent),
        (LegendKey(c.accent, line: true, dashed: true), l10n.statsEstimate),
        (LegendKey(band), l10n.statsRange),
      ],
      chart: (w) => LineChart(
        width: w,
        height: 190,
        spec: LineSpec(
          n: days,
          max: top == 0 ? 1 : top * 1.1,
          ticks: _ticks(niceTicks(top)),
          semantics: l10n.statsEndAria(
            days,
            formatEuros(expected),
            formatEuros(assigned),
          ),
          solid: [
            for (var d = 1; d <= day; d++) (d - 1, now.running[d].toDouble()),
          ],
          dashed: [for (var d = day; d <= days; d++) (d - 1, at(d).toDouble())],
          low: [
            for (var d = day; d <= days; d++) (d - 1, at(d, 0.8).toDouble()),
          ],
          high: [
            for (var d = day; d <= days; d++) (d - 1, at(d, 1.2).toDouble()),
          ],
          reference: (
            value: assigned.toDouble(),
            label: l10n.statsAssigned(formatEuros(assigned)),
          ),
          marks: [
            (i: day - 1, v: now.spent.toDouble(), text: null, color: null),
            (i: days - 1, v: expected.toDouble(), text: null, color: null),
          ],
          xs: _dayTicks(day, days, l10n.commonToday),
          initial: days - 1,
          tip: (i) => i < day
              ? ChartTip(l10n.statsAtDay(dayOfMonth(i + 1)), [
                  TipRow(
                    formatCents(now.running[i + 1]),
                    l10n.statsSpentSingular,
                    color: c.accent,
                  ),
                ])
              : ChartTip(l10n.statsEstimateAt(i + 1), [
                  TipRow(
                    formatCents(at(i + 1)),
                    l10n.statsExpectedLower,
                    color: c.accent,
                    dashed: true,
                  ),
                  TipRow(
                    l10n.statsBetween(
                      formatEuros(at(i + 1, 0.8)),
                      formatEuros(at(i + 1, 1.2)),
                    ),
                    l10n.statsRangeLower,
                  ),
                ]),
        ),
      ),
      rowsTitle: atRisk.isEmpty ? null : l10n.statsAtRisk,
      rows: atRisk.isEmpty
          ? null
          : (w) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in atRisk)
                  BarRow(
                    width: w,
                    name: r.line.category.name,
                    figure: r.day == 0
                        ? l10n.statsAlreadyOver
                        : l10n.statsRunsOutOn(r.day),
                    figureIsAmount: false,
                    sub: r.day == 0
                        ? l10n.commonOverspentBy(formatCents(-r.line.available))
                        : l10n.statsLeftAt(
                            formatCents(r.line.available),
                            formatCents(r.perDay),
                          ),
                    note: (
                      text: r.day == 0
                          ? l10n.budgetStatusOver
                          : l10n.statsWatch,
                      color: r.day == 0 ? c.bad : c.warn,
                      icon: PcIcons.warn,
                    ),
                  ),
              ],
            ),
      hypotheses: [
        paceStep,
        Hypothesis(l10n.statsEndNote(formatCents(now.fixed))),
      ],
      table: StatTable(
        header: [l10n.statsDay, l10n.commonSpent, l10n.statsEstimate],
        widths: const [38, 31, 31],
        rows: [
          for (final d in {1, 5, 10, 15, 20, 25, days}.where((d) => d <= days))
            [
              Cell(l10n.statsAtDay(dayOfMonth(d))),
              d <= day ? _cellMoney(now.running[d]) : const Cell('—'),
              d > day ? _cellMoney(at(d)) : const Cell('—'),
            ],
        ],
      ),
    );

    return [
      end,
      _cashCard(context, f, pace, paceStep),
      _goalsAheadCard(context, f),
      ..._aheadCards(context, f),
    ];
  }

  StatCard _cashCard(
    BuildContext context,
    _Figures f,
    int pace,
    Hypothesis paceStep,
  ) {
    final c = context.colors;
    final id = mainAccount(f.data, f.today);
    final account = f.data.accounts.where((a) => a.id == id).firstOrNull;
    if (account == null) {
      return StatCard(
        id: 'cash',
        title: l10n.statsCash,
        tag: l10n.statsEstimate,
        say: l10n.statsNoCash,
      );
    }
    const days = 90;
    final forecast = cashForecast(
      f.data,
      account.id,
      f.today,
      pace: pace,
      days: days,
    );
    final balance = forecast.balance;
    final events = forecast.events;
    final low = balance.reduce(math.min);
    final lowAt = balance.indexOf(low);
    final under = low < _alert;
    final top = math.max(balance.reduce(math.max), _alert);
    final bottom = math.min(0, low);
    DateTime dateAt(int i) => _addDays(f.today, i);
    final keyDays = {
      0,
      lowAt,
      for (final (i, e) in events.indexed)
        if (i > 0 && e.isNotEmpty) i,
      days,
    }.toList()..sort();
    final payees = {
      for (final day in events)
        for (final e in day)
          e.payee.isEmpty ? l10n.commonNoPayee : payeeLabel(e.payee),
    }.toList();
    String movement(int sum) => _desktop
        ? formatCents(sum, plus: true)
        : '${sum > 0 ? '+' : ''}${formatEuros(sum)}';

    return StatCard(
      id: 'cash',
      title: l10n.statsCash,
      tag: l10n.statsEstimate,
      span: _phone ? 1 : 2,
      say: l10n.statsCashSay(
        account.name,
        formatCents(low),
        longDayMonth(dateAt(lowAt)),
      ),
      status: under
          ? (text: l10n.statsUnderAlert, color: c.warn, icon: PcIcons.warn)
          : (text: l10n.statsAboveAlert, color: c.ok, icon: PcIcons.check),
      chart: (w) => LineChart(
        width: w,
        height: 190,
        spec: LineSpec(
          n: days + 1,
          min: bottom.toDouble(),
          max: top <= 0 ? 1 : top * 1.1,
          ticks: _ticks(niceTicks(math.max(0, top))),
          semantics: l10n.statsCashAria(
            account.name,
            formatCents(low),
            longDayMonth(dateAt(lowAt)),
          ),
          dashed: [for (final (i, v) in balance.indexed) (i, v.toDouble())],
          reference: (
            value: _alert.toDouble(),
            label: l10n.statsAlertAt(formatEuros(_alert)),
          ),
          marks: [
            (i: 0, v: balance.first.toDouble(), text: null, color: null),
            (
              i: lowAt,
              v: low.toDouble(),
              text: l10n.statsLowPoint,
              color: under ? c.warn : c.accent,
            ),
          ],
          xs: [
            (0, l10n.commonToday),
            (45, longDayMonth(dateAt(45))),
            (days, longDayMonth(dateAt(days))),
          ],
          initial: lowAt,
          tip: (i) => ChartTip(
            '${i == 0 ? l10n.commonToday : l10n.statsOn(longDayMonth(dateAt(i)))}'
            '${i == lowAt ? l10n.statsLowPointLower : ''}',
            [
              TipRow(
                formatCents(balance[i]),
                i == 0 ? l10n.statsBalanceLower : l10n.statsExpectedBalance,
                color: c.accent,
                dashed: i > 0,
              ),
              for (final e in events[i])
                TipRow(
                  formatCents(e.amount, plus: true),
                  payeeLabel(e.payee),
                  color: c.chartOther,
                ),
            ],
          ),
        ),
      ),
      hypotheses: [
        _step(
          l10n.statsAlert,
          formatEuros(_alert),
          l10n.statsAlertLower,
          minus: () => _alert = math.max(0, _alert - 10000),
          plus: () => _alert += 10000,
        ),
        paceStep,
        Hypothesis(Stats.cashNote(payees, account.name)),
      ],
      table: StatTable(
        header: [
          l10n.commonDate,
          l10n.statsMovement,
          l10n.statsExpectedBalanceTitle,
        ],
        widths: const [38, 31, 31],
        rows: [
          for (final i in keyDays)
            [
              Cell(
                '${i == 0 ? l10n.commonToday : Stats.longDay(dateAt(i))}'
                '${i == lowAt ? l10n.statsLowPointLower : ''}',
              ),
              events[i].isEmpty
                  ? const Cell('—')
                  : () {
                      final sum = events[i].fold(0, (s, e) => s + e.amount);
                      return Cell(
                        movement(sum),
                        csv: csvCents(sum),
                        figure: true,
                      );
                    }(),
              _cellMoney(balance[i]),
            ],
        ],
      ),
    );
  }

  StatCard _goalsAheadCard(BuildContext context, _Figures f) {
    final c = context.colors;
    final goals = goalForecasts(f.data, f.budget, extra: _extra);
    final late = goals.where((g) => g.late).length;
    String when(GoalForecast g) => g.left == 0
        ? l10n.statsGoalReached
        : g.months == null
        ? l10n.statsNever
        : _cap(monthYear(_plus(f.month, g.months!)));
    return StatCard(
      id: 'goals-ahead',
      title: l10n.commonGoals,
      tag: l10n.statsEstimate,
      say: goals.isEmpty ? l10n.statsNoGoals : l10n.statsGoalsDateSay,
      status: goals.isEmpty
          ? null
          : (
              text: l10n.statsGoalsStatus(late),
              color: late > 0 ? c.warn : c.ok,
              icon: late > 0 ? PcIcons.clock : PcIcons.check,
            ),
      rows: goals.isEmpty
          ? null
          : (w) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final g in goals)
                  BarRow(
                    width: w,
                    name: g.line.category.name,
                    figure: when(g),
                    figureIsAmount: false,
                    percent: percent0(g.share.toDouble()),
                    bar: (
                      fill: g.share.toDouble(),
                      color: c.accent,
                      over: 0,
                      rest: 100 - g.share.toDouble(),
                    ),
                    sub: Stats.goalLine(
                      formatEuros(g.left),
                      formatEuros(g.rate),
                      g.dueIn == null ? null : _plus(f.month, g.dueIn!),
                    ),
                    sub2: _extra > 0 && g.left > 0
                        ? Stats.withExtra(
                            formatEuros(_extra),
                            g.monthsWithExtra == null
                                ? null
                                : _plus(f.month, g.monthsWithExtra!),
                            g.months == null || g.monthsWithExtra == null
                                ? 0
                                : g.months! - g.monthsWithExtra!,
                          )
                        : null,
                    note: g.dueIn == null
                        ? null
                        : g.late
                        ? (
                            text: g.months == null
                                ? l10n.statsNever
                                : l10n.statsMonthsLate(g.months! - g.dueIn!),
                            color: c.warn,
                            icon: PcIcons.clock,
                          )
                        : (
                            text: l10n.statsOnTime,
                            color: c.ok,
                            icon: PcIcons.check,
                          ),
                  ),
              ],
            ),
      hypotheses: goals.isEmpty
          ? const []
          : [
              _step(
                l10n.statsWhatIf,
                formatEuros(_extra),
                l10n.statsWhatIfLower,
                minus: () => _extra = math.max(0, _extra - 1000),
                plus: () => _extra += 1000,
              ),
              Hypothesis(l10n.statsRateNote),
            ],
      export: StatTable(
        header: [l10n.commonGoal, l10n.statsReachedOn, l10n.statsLeft],
        widths: const [38, 31, 31],
        rows: [
          for (final g in goals)
            [Cell(g.line.category.name), Cell(when(g)), _cellMoney(g.left)],
        ],
      ),
    );
  }

  List<StatCard> _aheadCards(BuildContext context, _Figures f) {
    final c = context.colors;
    final nets = _netHistory(f);
    final net = nets.last.$2;
    final gain0 = monthlyTrend([for (final n in nets) n.$2]);
    final gain = gain0 + _gainShift;
    final gainStep = _step(
      l10n.statsNetSaving,
      formatEuros(gain),
      l10n.statsNetSavingLower,
      minus: () => _gainShift = math.max(-gain0 - 100000, _gainShift - 5000),
      plus: () => _gainShift += 5000,
    );
    final band = Color.lerp(c.surface, c.accent, 0.22)!;
    final legend = [
      (LegendKey(c.accent, line: true), l10n.statsSeen),
      (LegendKey(c.accent, line: true, dashed: true), l10n.statsEstimate),
      (LegendKey(band), l10n.statsRange),
    ];

    final buffers = _buffers(f);
    final StatCard buffer;
    if (buffers.isEmpty || buffers.last.$1 != f.month) {
      buffer = StatCard(
        id: 'buffer-ahead',
        title: l10n.statsBufferAhead,
        tag: l10n.statsEstimate,
        say: l10n.statsNoBuffer,
      );
    } else {
      final now = buffers.last.$2;
      final last = buffers.length - 1;
      final slope = last == 0 ? 0.0 : (now - buffers.first.$2) / last;
      int ahead(int k) =>
          bufferAhead(now, slope, k, gain: gain, recentGain: gain0);
      final labels = [
        for (final b in buffers) monthAxis(b.$1),
        for (var k = 1; k <= 6; k++) monthAxis(_plus(f.month, k)),
      ];
      int valueAt(int i) => i > last ? ahead(i - last) : buffers[i].$2;
      final n = labels.length;
      final top = [now, ahead(6), ...buffers.map((b) => b.$2)].reduce(math.max);
      buffer = StatCard(
        id: 'buffer-ahead',
        title: l10n.statsBufferAhead,
        tag: l10n.statsEstimate,
        big: l10n.statsDays(ahead(6)),
        bigIsFigure: false,
        say: l10n.statsBufferAheadSay(l10n.statsDays(now)),
        chart: (w) => LineChart(
          width: w,
          height: 120,
          spec: LineSpec(
            n: n,
            max: top == 0 ? 1 : top * 1.25,
            semantics: l10n.statsBufferAria(
              l10n.statsDays(now),
              l10n.statsDays(ahead(6)),
            ),
            solid: [for (final (i, b) in buffers.indexed) (i, b.$2.toDouble())],
            dashed: [
              for (var k = 0; k <= 6; k++) (last + k, ahead(k).toDouble()),
            ],
            marks: [
              (i: last, v: now.toDouble(), text: null, color: null),
              (i: n - 1, v: ahead(6).toDouble(), text: null, color: null),
            ],
            xs: {
              0: labels[0],
              last: labels[last],
              n - 1: labels[n - 1],
            }.entries.map((e) => (e.key, e.value)).toList(),
            initial: n - 1,
            tip: (i) => ChartTip(Stats.estimateIf(labels[i], i > last), [
              TipRow(
                l10n.statsDays(valueAt(i)),
                i > last ? l10n.statsExpectedPlural : '',
                color: c.accent,
                dashed: i > last,
              ),
            ]),
          ),
        ),
        hypotheses: [gainStep, Hypothesis(Stats.bufferNote(slope))],
        table: StatTable(
          header: [l10n.statsMonth, l10n.statsBuffer],
          widths: const [56, 44],
          rows: [
            for (var i = 0; i < n; i++)
              [
                Cell(Stats.estimateIf(labels[i], i > last)),
                Cell(l10n.statsDays(valueAt(i)), csv: '${valueAt(i)}'),
              ],
          ],
        ),
      );
    }

    final last = nets.length - 1;
    final up = gain >= 0;
    final lowF = up ? 0.7 : 1.3;
    final highF = up ? 1.3 : 0.7;
    int at(int k, [double factor = 1]) => worthAhead(net, gain, k, factor);
    final loans = loansOn(f.data, f.today);
    final loanHistory = [
      for (final m in f.history) loansOn(f.data, monthCutoff(m, f.today)),
    ];
    final repay0 = -monthlyTrend(loanHistory);
    final repay = math.max(0, repay0 + _repayShift);
    final loansLeft = math.max(0, loans - 12 * repay);
    final labels = [
      for (final n in nets) monthAxis(n.$1),
      for (var k = 1; k <= 12; k++)
        _plus(f.month, k).year != f.month.year && k == 12
            ? Stats.monthAxisYear(_plus(f.month, k))
            : monthAxis(_plus(f.month, k)),
    ];
    final n = labels.length;
    if (gain == 0 && nets.every((p) => p.$2 == 0)) {
      return [
        buffer,
        StatCard(
          id: 'worth-ahead',
          title: l10n.statsWorthAhead,
          tag: l10n.statsEstimate,
          span: _phone ? 1 : 2,
          say: l10n.statsNoWorth,
        ),
      ];
    }
    final values = [for (final p in nets) p.$2, at(12, lowF), at(12, highF)];
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final pad = hi == lo ? math.max(100, hi.abs() ~/ 10) : 0;
    final worth = StatCard(
      id: 'worth-ahead',
      title: l10n.statsWorthAhead,
      tag: l10n.statsEstimate,
      span: _phone ? 1 : 2,
      say: Stats.worthAheadSay(
        formatEuros(at(12)),
        formatEuros(at(12, lowF)),
        formatEuros(at(12, highF)),
        loans > 0 ? formatEuros(loansLeft) : null,
      ),
      legend: legend,
      chart: (w) => LineChart(
        width: w,
        height: 190,
        spec: LineSpec(
          n: n,
          min: (lo - (hi - lo) * 0.15 - pad).toDouble(),
          max: (hi + (hi - lo) * 0.12 + pad).toDouble(),
          semantics: l10n.statsWorthAheadAria(formatEuros(at(12))),
          solid: [for (final (i, p) in nets.indexed) (i, p.$2.toDouble())],
          dashed: [for (var k = 0; k <= 12; k++) (last + k, at(k).toDouble())],
          low: [
            for (var k = 0; k <= 12; k++) (last + k, at(k, lowF).toDouble()),
          ],
          high: [
            for (var k = 0; k <= 12; k++) (last + k, at(k, highF).toDouble()),
          ],
          marks: [
            (i: last, v: net.toDouble(), text: l10n.commonToday, color: null),
            (
              i: n - 1,
              v: at(12).toDouble(),
              text: formatEuros(at(12)),
              color: null,
            ),
          ],
          xs: {
            0: labels[0],
            last: labels[last],
            n - 1: labels[n - 1],
          }.entries.map((e) => (e.key, e.value)).toList(),
          initial: n - 1,
          tip: (i) => i <= last
              ? ChartTip(labels[i], [
                  TipRow(
                    formatCents(nets[i].$2),
                    l10n.statsSeenLower,
                    color: c.accent,
                  ),
                ])
              : ChartTip(Stats.estimateIf(labels[i], true), [
                  TipRow(
                    formatCents(at(i - last)),
                    l10n.statsExpectedLower,
                    color: c.accent,
                    dashed: true,
                  ),
                  TipRow(
                    l10n.statsBetween(
                      formatEuros(at(i - last, lowF)),
                      formatEuros(at(i - last, highF)),
                    ),
                    l10n.statsRangeLower,
                  ),
                ]),
        ),
      ),
      hypotheses: [
        gainStep,
        if (loans > 0)
          _step(
            l10n.statsRepay,
            formatEuros(repay),
            l10n.statsRepayLower,
            minus: () => _repayShift = math.max(-repay0, _repayShift - 1000),
            plus: () => _repayShift += 1000,
          ),
        Hypothesis(l10n.statsWorthNote),
      ],
      table: StatTable(
        header: [l10n.statsMonth, l10n.statsWorth, l10n.statsRange],
        widths: const [38, 31, 31],
        rows: [
          for (final (i, p) in nets.indexed)
            [Cell(labels[i]), _cellMoney(p.$2), const Cell('—')],
          for (final k in const [3, 6, 9, 12])
            [
              Cell(Stats.estimateIf(labels[last + k], true)),
              _cellMoney(at(k)),
              Cell(
                l10n.statsBetween(
                  formatEuros(at(k, lowF)),
                  formatEuros(at(k, highF)),
                ),
                figure: true,
              ),
            ],
        ],
      ),
    );
    return [buffer, worth];
  }

  List<StatCard> _habitCards(BuildContext context, _Figures f) {
    final c = context.colors;
    final month = f.month;
    final byDay = spentByDay(f.lines, month);
    final counts = paymentsByDay(f.lines, month);
    final day = f.now.day;
    final days = f.now.days;
    final past = byDay.sublist(1, day + 1);
    final top = past.fold(0, math.max);
    final busiest = past.indexOf(top) + 1;
    final empty = past.where((v) => v <= 0).length;
    final picked = _heatDay ?? day;
    DateTime date(int d) => DateTime(month.year, month.month, d);
    Color tone(int v) => v > 0
        ? softColor(c, c.accent, (12 + 88 * math.sqrt(v / top)).round())
        : c.surfaceMuted;
    final offset = weekColumn(date(1));

    Widget heat(double w) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        _HeatGrid(
          width: w,
          offset: offset,
          days: days,
          today: day,
          picked: picked,
          onPick: (d) => setState(() => _heatDay = d),
          label: (d) => Stats.heatAria(
            date(d),
            d > day ? null : formatCents(math.max(0, byDay[d])),
          ),
          color: (d) => d > day ? null : tone(math.max(0, byDay[d])),
        ),
        ExcludeSemantics(
          child: Row(
            spacing: 6,
            children: [
              Figure(
                formatEuros(0),
                style: TextStyle(fontSize: 11.5, color: c.textSecondary),
              ),
              for (final n in const [0, 12, 34, 56, 78, 100])
                Container(
                  width: 18,
                  height: 10,
                  decoration: BoxDecoration(
                    color: n == 0 ? c.surfaceMuted : softColor(c, c.accent, n),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Figure(
                formatEuros(top),
                style: TextStyle(fontSize: 11.5, color: c.textSecondary),
              ),
            ],
          ),
        ),
        Amount.text(
          Stats.heatRead(
            date(picked),
            picked > day ? null : formatCents(math.max(0, byDay[picked])),
            counts[picked],
          ),
          wrap: true,
          style: TextStyle(fontSize: 13, color: c.text),
        ),
      ],
    );

    final payees = topPayees(
      f.lines,
      firstDay(_plus(month, -5)),
      f.today,
      count: 8,
    );
    return [
      StatCard(
        id: 'heat',
        title: l10n.statsHeat,
        say: top <= 0
            ? l10n.statsHeatEmpty
            : l10n.statsHeatSay(dayOfMonth(busiest), formatCents(top), empty),
        chart: heat,
        table: StatTable(
          header: [l10n.statsDay, l10n.commonSpent, l10n.commonTransactions],
          widths: const [38, 31, 31],
          rows: [
            for (var d = 1; d <= day; d++)
              [
                Cell(Stats.heatRow(date(d))),
                _cellMoney(math.max(0, byDay[d])),
                Cell('${counts[d]}', figure: true),
              ],
          ],
        ),
      ),
      StatCard(
        id: 'weekdays',
        title: l10n.statsByWeekday,
        say: _weekSay(f),
        chart: f.noWeek
            ? null
            : (w) => ColumnChart(
                width: w,
                height: 170,
                spec: _weekColumns(context, f, true),
              ),
        table: StatTable(
          header: [l10n.statsDay, l10n.statsAverageColumn],
          widths: const [56, 44],
          rows: [
            for (final i in inWeekOrder([for (var i = 0; i < 7; i++) i]))
              [Cell(Stats.weekday(i)), _cellMoney(f.weekdays[i])],
          ],
        ),
      ),
      StatCard(
        id: 'payees',
        title: l10n.statsPayeesTitle,
        span: _phone ? 1 : 2,
        tableOnly: payees.isNotEmpty,
        say: payees.isEmpty ? l10n.statsNoPayees : l10n.statsPayeesSay,
        table: payees.isEmpty
            ? null
            : StatTable(
                header: [
                  l10n.commonPayee,
                  l10n.statsCount,
                  l10n.statsTotal,
                  l10n.statsBasket,
                ],
                widths: const [31, 23, 23, 23],
                rows: [
                  for (final p in payees)
                    [
                      Cell(
                        p.payee.isEmpty
                            ? l10n.commonNoPayee
                            : payeeLabel(p.payee),
                      ),
                      Cell('${p.count}', figure: true),
                      _cellMoney(p.total),
                      _cellMoney((p.total / p.count).round()),
                    ],
                ],
              ),
      ),
    ];
  }
}

/// A row that scrolls sideways under a finger, and under a mouse pressed
/// and dragged, which Flutter leaves out by default.
class _Swipe extends StatelessWidget {
  const _Swipe({required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: padding,
        child: child,
      ),
    );
  }
}

/// The month as a calendar, Monday first, each day shaded by what was
/// spent.
class _HeatGrid extends StatelessWidget {
  const _HeatGrid({
    required this.width,
    required this.offset,
    required this.days,
    required this.today,
    required this.picked,
    required this.onPick,
    required this.label,
    required this.color,
  });

  final double width;

  /// Empty cells before the 1st.
  final int offset;
  final int days;
  final int today;
  final int picked;
  final ValueChanged<int> onPick;
  final String Function(int day) label;

  /// Null for a day still to come.
  final Color? Function(int day) color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const gap = 4.0;
    final cell = (width - gap * 6) / 7;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final head in inWeekOrder(Stats.weekHeads))
          SizedBox(
            width: cell,
            child: ExcludeSemantics(
              child: Text(
                head,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: c.textTertiary,
                ),
              ),
            ),
          ),
        for (var i = 0; i < offset; i++) SizedBox(width: cell),
        for (var d = 1; d <= days; d++)
          SizedBox(
            width: cell,
            child: Semantics(
              button: true,
              selected: d == picked,
              label: label(d),
              excludeSemantics: true,
              child: MouseRegion(
                onEnter: (_) => onPick(d),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(d),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: d == picked
                          ? Border.all(color: c.text, width: 1.5)
                          : Border.all(color: Colors.transparent, width: 1.5),
                    ),
                    child: Column(
                      spacing: 2,
                      children: [
                        Text(
                          '$d',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: c.textTertiary,
                          ),
                        ),
                        Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: color(d),
                            borderRadius: BorderRadius.circular(4),
                            border: color(d) == null
                                ? Border.all(color: c.chartGrid)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A filter of the advanced view: a menu under the button on wide layouts,
/// a sheet on a phone.
class _FilterButton<T> extends StatefulWidget {
  const _FilterButton({
    super.key,
    required this.what,
    required this.label,
    required this.icon,
    required this.active,
    required this.sheet,
    required this.selected,
    required this.onPick,
    required this.options,
  });

  final String what;
  final String label;
  final String icon;
  final bool active;
  final bool sheet;
  final T selected;
  final ValueChanged<T> onPick;
  final List<PickOption<T>> options;

  @override
  State<_FilterButton<T>> createState() => _FilterButtonState<T>();
}

class _FilterButtonState<T> extends State<_FilterButton<T>> {
  final _menu = OverlayPortalController();
  final _link = LayerLink();

  void _open() {
    if (widget.sheet) {
      showPicker<T>(
        context,
        title: widget.what,
        options: widget.options,
        selected: widget.selected,
        onPick: widget.onPick,
      );
    } else {
      _menu.toggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final height = widget.sheet ? 44.0 : context.metrics.controlHeight;
    final active = widget.active;
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _menu,
        overlayChildBuilder: (overlay) => Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: l10n.statsCloseFilter,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _menu.hide,
                ),
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.bottomLeft,
              offset: const Offset(0, 6),
              child: Align(
                alignment: Alignment.topLeft,
                child: _Popover(
                  title: widget.what,
                  options: widget.options,
                  selected: widget.selected,
                  onPick: (v) {
                    _menu.hide();
                    widget.onPick(v);
                  },
                ),
              ),
            ),
          ],
        ),
        child: Tappable(
          onTap: _open,
          semanticLabel: l10n.commonLabelValue(widget.what, widget.label),
          child: ExcludeSemantics(
            child: Container(
              height: height,
              padding: const EdgeInsets.only(left: 12, right: 10),
              decoration: BoxDecoration(
                color: active ? c.accentSoft : c.surface,
                border: Border.all(color: active ? c.accent : c.line),
                borderRadius: BorderRadius.circular(context.metrics.radius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  PcIcon(
                    widget.icon,
                    size: 16,
                    color: active ? c.accentText : c.text,
                  ),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: active ? c.accentText : c.text,
                    ),
                  ),
                  PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Popover<T> extends StatelessWidget {
  const _Popover({
    required this.title,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final String title;
  final List<PickOption<T>> options;
  final T selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.97, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: peculeCurve,
      builder: (context, scale, child) => Opacity(
        opacity: ((scale - 0.97) / 0.03).clamp(0, 1),
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.topLeft,
          child: child,
        ),
      ),
      child: Semantics(
        label: title,
        scopesRoute: true,
        explicitChildNodes: true,
        child: Container(
          width: 264,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F14201C),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
              BoxShadow(
                color: Color(0x1A14201C),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              for (final o in options)
                Tappable(
                  onTap: () => onPick(o.value),
                  selected: o.value == selected,
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: context.metrics.controlHeight + 8,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                o.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: o.value == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: o.value == selected
                                      ? c.accentText
                                      : c.text,
                                ),
                              ),
                              if (o.subtitle != null)
                                Text(
                                  o.subtitle!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (o.value == selected)
                          PcIcon(PcIcons.check, color: c.accent),
                      ],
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
