import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/preferences.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/schedule.dart';
import '../../budget/stored_names.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../transactions/split_view.dart';
import '../widgets.dart';
import 'assign_pad.dart';
import 'assign_sheet.dart';
import 'assigned_cell.dart';
import 'auto_sheet.dart';
import 'category_actions.dart';
import 'goal_sheet.dart';
import 'month_sheet.dart';
import 'moves_sheet.dart';
import 'uncategorized.dart';

class _Collapsed extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String groupId) {
    state = state.contains(groupId)
        ? ({...state}..remove(groupId))
        : {...state, groupId};
  }
}

final _collapsedProvider = NotifierProvider<_Collapsed, Set<String>>(
  _Collapsed.new,
);

bool _passes(BudgetFilter filter, CategoryBudget line) => switch (filter) {
  BudgetFilter.all => true,
  BudgetFilter.under => line.status == CategoryStatus.under,
  BudgetFilter.over => line.status == CategoryStatus.over,
  BudgetFilter.withBalance => line.available > 0 && !line.isCard,
};

/// Width the table and its inspector need next to each other. A window
/// with a rail can be narrower than that: it gets the list layout instead.
const _tableFrom = 900.0;

/// The category whose assigned amount is typed in the table.
class _Editing extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String categoryId) => state = categoryId;

  /// Leaves alone a cell opened since.
  void close(String categoryId) {
    if (state == categoryId) state = null;
  }
}

final _editingProvider = NotifierProvider<_Editing, String?>(_Editing.new);

void _edit(WidgetRef ref, String categoryId) {
  ref.read(selectedCategoryProvider.notifier).pick(categoryId);
  ref.read(_editingProvider.notifier).open(categoryId);
}

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({
    super.key,
    required this.wide,
    required this.assigning,
    required this.onAssign,
    required this.onOpenCategory,
    required this.onOpenReview,
    required this.onOpenUncategorized,
    required this.onOpenScheduled,
    required this.onManageCategories,
  });

  final bool wide;

  /// The category whose amount is typed under the list; the table opens a
  /// dialog instead.
  final String? assigning;
  final ValueChanged<String?> onAssign;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenUncategorized;
  final VoidCallback onOpenScheduled;
  final VoidCallback onManageCategories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budget = ref.watch(budgetMonthProvider);
    return budget.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.budgetReadError('$error')),
        ),
      ),
      data: (budget) {
        final filter = ref.watch(budgetFilterProvider);
        // A group whose categories are all hidden stays out of the way; one
        // that has none yet waits for its first.
        final filled = {
          for (final category
              in ref.watch(budgetDataProvider).value!.categories)
            if (!category.deleted) category.groupId,
        };
        final groups =
            [
                  for (final g in budget.groups)
                    GroupBudget(g.group, [
                      for (final line in g.categories)
                        if (_passes(filter, line)) line,
                    ]),
                ]
                .where(
                  (g) =>
                      g.categories.isNotEmpty ||
                      filter == BudgetFilter.all &&
                          !filled.contains(g.group.id),
                )
                .toList();
        return LayoutBuilder(
          builder: (context, constraints) {
            final table = wide && constraints.maxWidth >= _tableFrom;
            // Deleted meanwhile, maybe by another device, or the window grew
            // into the table: the navigation and the back button come back.
            if (assigning != null &&
                (table || lineOf(budget, assigning!) == null)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) onAssign(null);
              });
            }
            return table
                ? _WideBudget(
                    budget: budget,
                    groups: groups,
                    onOpenCategory: onOpenCategory,
                    onOpenReview: onOpenReview,
                    onOpenUncategorized: onOpenUncategorized,
                    onOpenScheduled: onOpenScheduled,
                    onManageCategories: onManageCategories,
                  )
                : _PhoneBudget(
                    budget: budget,
                    groups: groups,
                    assigning: assigning,
                    onAssign: onAssign,
                    onOpenCategory: onOpenCategory,
                    onOpenReview: onOpenReview,
                    onOpenUncategorized: onOpenUncategorized,
                    onManageCategories: onManageCategories,
                  );
          },
        );
      },
    );
  }
}

class _HideAmountsAction extends ConsumerWidget {
  const _HideAmountsAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideAmountsProvider);
    return IconAction(
      icon: PcIcon(hidden ? PcIcons.eyeOff : PcIcons.eye, size: 24),
      label: hidden ? l10n.navShowAmounts : l10n.navHideAmounts,
      selected: hidden,
      onTap: ref.read(hideAmountsProvider.notifier).toggle,
    );
  }
}

// ---------------------------------------------------------------- phone

class _PhoneBudget extends ConsumerStatefulWidget {
  const _PhoneBudget({
    required this.budget,
    required this.groups,
    required this.assigning,
    required this.onAssign,
    required this.onOpenCategory,
    required this.onOpenReview,
    required this.onOpenUncategorized,
    required this.onManageCategories,
  });

  final BudgetMonth budget;
  final List<GroupBudget> groups;
  final String? assigning;
  final ValueChanged<String?> onAssign;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenUncategorized;
  final VoidCallback onManageCategories;

  @override
  ConsumerState<_PhoneBudget> createState() => _PhoneBudgetState();
}

class _PhoneBudgetState extends ConsumerState<_PhoneBudget> {
  /// The row whose amount is being typed.
  BuildContext? _row;
  double? _viewport;

  void _showRow([Duration duration = const Duration(milliseconds: 220)]) {
    final row = _row;
    if (widget.assigning == null || row == null || !row.mounted) return;
    Scrollable.ensureVisible(
      row,
      duration: duration,
      curve: peculeCurve,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  /// The keypad comes up over the list, and grows with every line typed on it.
  /// The row moves with its top edge: an animation of its own, started again
  /// at every frame, would trail behind.
  bool _onMetrics(ScrollMetricsNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis == Axis.vertical &&
        metrics.viewportDimension != _viewport) {
      _viewport = metrics.viewportDimension;
      _showRow(Duration.zero);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final _PhoneBudget(:budget, :assigning, :onAssign, :onOpenCategory) =
        widget;
    final line = assigning == null ? null : lineOf(budget, assigning);
    return PopScope(
      canPop: line == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && line != null) onAssign(null);
      },
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Expanded(
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: _onMetrics,
                child: _list(context),
              ),
            ),
            _AssignDock(
              maxHeight: constraints.maxHeight * 0.75,
              child: line == null
                  ? null
                  : AssignPad(
                      budget: budget,
                      line: line,
                      onClose: () => onAssign(null),
                      onOpenDetails: () => onOpenCategory(line.category.id),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final _PhoneBudget(
      :budget,
      :groups,
      :assigning,
      :onAssign,
      :onOpenReview,
      :onOpenUncategorized,
      :onManageCategories,
    ) = widget;
    final c = context.colors;
    final waiting = ref.watch(reviewCountProvider);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            height: context.metrics.barHeight,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.only(left: 8, right: 8),
            child: Row(
              children: [
                // Four buttons beside the month leave too little room on a
                // 320 px phone: the month shrinks rather than overflow.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Tappable(
                      onTap: () => showMonthPicker(context),
                      semanticLabel: l10n.budgetPickMonth,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: SizedBox(
                          height: 44,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: [
                              _MonthName(
                                budget: budget,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              PcIcon(PcIcons.chevD, color: c.textTertiary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const _HideAmountsAction(),
                Stack(
                  children: [
                    IconAction(
                      icon: const PcIcon(PcIcons.inbox, size: 24),
                      label: l10n.budgetReviewOps,
                      onTap: onOpenReview,
                    ),
                    if (waiting > 0)
                      Positioned(
                        top: 4,
                        right: 2,
                        child: IgnorePointer(child: CountBadge(waiting)),
                      ),
                  ],
                ),
                IconAction(
                  icon: const PcIcon(PcIcons.bolt, size: 24),
                  label: l10n.budgetAutoAssign,
                  onTap: () => showAutoAssign(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              children: [
                _Banner(
                  budget: budget,
                  onOpenReview: onOpenReview,
                  onOpenUncategorized: onOpenUncategorized,
                ),
                // The banner already says it, with the button that leads there.
                if (budget.shortfall != Shortfall.uncategorized)
                  UncategorizedNotice(
                    budget: budget,
                    onTap: onOpenUncategorized,
                  ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  // Scrolled chips run to the edges of the screen, over the
                  // padding of the list.
                  clipBehavior: Clip.none,
                  child: _Filters(budget: budget, height: 40, fontSize: 13.5),
                ),
                for (final group in groups) ...[
                  const SizedBox(height: 12),
                  _PhoneGroup(
                    group: group,
                    month: budget.month,
                    assigning: assigning,
                    onAssign: onAssign,
                    onSelected: (row) {
                      _row = row;
                      _showRow();
                    },
                    onAddCategory: onManageCategories,
                  ),
                ],
                if (groups.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Text(
                      budget.categories.isEmpty
                          ? l10n.budgetNoCategories
                          : l10n.budgetNoMatch,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: c.textSecondary),
                    ),
                  ),
                const SizedBox(height: 16),
                Center(
                  child: Tappable(
                    onTap: onManageCategories,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          PcIcon(PcIcons.plus, size: 16, color: c.accentText),
                          Flexible(
                            child: Text(
                              l10n.settingsManageCategories,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: c.accentText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Holds the keypad under the list: it comes up from the bottom edge, and goes
/// back down once [child] is null, the list following its top edge.
class _AssignDock extends StatefulWidget {
  const _AssignDock({required this.maxHeight, required this.child});

  final double maxHeight;
  final Widget? child;

  @override
  State<_AssignDock> createState() => _AssignDockState();
}

class _AssignDockState extends State<_AssignDock>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: dockDuration)
        ..addStatusListener((status) {
          // Also told when a keypad opened meanwhile starts over from zero.
          if (status.isDismissed && widget.child == null) {
            setState(() => _shown = null);
          }
        });
  late final _open = CurvedAnimation(
    parent: _controller,
    curve: dockCurve,
    reverseCurve: dockCurve.flipped,
  );

  /// The keypad on screen, kept while it goes down.
  Widget? _shown;

  /// A keypad opened while the last one goes down must not take over its
  /// state: it would save what the cross has just dropped.
  int _opening = 0;

  @override
  void initState() {
    super.initState();
    if (widget.child != null) _show();
  }

  @override
  void didUpdateWidget(_AssignDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.child == null) {
      if (oldWidget.child != null) _controller.reverse();
    } else if (oldWidget.child == null) {
      _opening++;
      _show();
    } else {
      _shown = widget.child;
    }
  }

  void _show() {
    _shown = widget.child;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _open.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    final c = context.colors;
    final closing = widget.child == null;
    return ClipRect(
      child: AnimatedBuilder(
        animation: _open,
        builder: (context, child) => Align(
          alignment: Alignment.topCenter,
          heightFactor: _open.value,
          child: child,
        ),
        child: IgnorePointer(
          ignoring: closing,
          child: ExcludeFocus(
            excluding: closing,
            child: ExcludeSemantics(
              excluding: closing,
              child: Container(
                constraints: BoxConstraints(maxHeight: widget.maxHeight),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: KeyedSubtree(key: ValueKey(_opening), child: shown),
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

/// How the « à attribuer » banner is painted: accent while money is left,
/// alert when too much was assigned, softer when transactions wait to be
/// looked at, neutral at zero.
({Color bg, Color fg, Color buttonBg, Color buttonFg, bool outlined}) _tone(
  PeculeColors c,
  BudgetMonth budget,
) {
  final toAssign = budget.toAssign;
  if (toAssign > 0) {
    return (
      bg: c.accent,
      fg: c.onAccent,
      buttonBg: c.onAccent,
      buttonFg: c.accent,
      outlined: false,
    );
  }
  if (budget.shortfall?.toCheck ?? false) {
    return (
      bg: c.warnBackground,
      fg: c.warn,
      buttonBg: c.warn,
      buttonFg: c.surface,
      outlined: false,
    );
  }
  if (toAssign < 0) {
    return (
      bg: c.bad,
      fg: c.surface,
      buttonBg: c.surface,
      buttonFg: c.bad,
      outlined: false,
    );
  }
  return (
    bg: c.surface,
    fg: c.text,
    buttonBg: c.accent,
    buttonFg: c.onAccent,
    outlined: true,
  );
}

class _BannerButton extends StatelessWidget {
  const _BannerButton({
    required this.budget,
    required this.onOpenReview,
    required this.onOpenUncategorized,
    required this.height,
    required this.fontSize,
    required this.radius,
    required this.padding,
  });

  final BudgetMonth budget;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenUncategorized;
  final double height;
  final double fontSize;
  final double radius;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final tone = _tone(context.colors, budget);
    final (label, onTap) = switch (budget.shortfall) {
      null => (l10n.budgetAssign, () => showAutoAssign(context)),
      Shortfall.overassigned => (l10n.budgetFix, () => showAutoAssign(context)),
      Shortfall.toReview => (l10n.budgetShortCheck, onOpenReview),
      Shortfall.uncategorized => (l10n.budgetShortCheck, onOpenUncategorized),
      // No amount the user could change makes up for it.
      Shortfall.overspent => (null, null),
    };
    if (label == null) return const SizedBox.shrink();
    return Material(
      color: tone.buttonBg,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: tone.buttonFg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.budget,
    required this.onOpenReview,
    required this.onOpenUncategorized,
  });

  final BudgetMonth budget;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenUncategorized;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final tone = _tone(c, budget);
    return Semantics(
      container: true,
      label: l10n.commonLeftToAssign,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: tone.bg,
          borderRadius: BorderRadius.circular(m.radiusLarge),
          border: tone.outlined ? Border.all(color: c.line) : null,
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: tone.fg),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(
                      toAssignLabel(budget).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                    // A narrow phone with a larger text has less room than
                    // the figure takes: it shrinks rather than lose digits.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Amount(
                        budget.toAssign,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ),
                    Text(
                      toAssignHint(budget),
                      style: const TextStyle(fontSize: 12.5, height: 1.35),
                    ),
                  ],
                ),
              ),
              _BannerButton(
                budget: budget,
                onOpenReview: onOpenReview,
                onOpenUncategorized: onOpenUncategorized,
                height: 44,
                fontSize: 14.5,
                radius: m.radius,
                padding: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({
    required this.budget,
    required this.height,
    required this.fontSize,
  });

  final BudgetMonth budget;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final current = ref.watch(budgetFilterProvider);
    final chips = [
      (BudgetFilter.all, l10n.budgetFilterAll, 0),
      (BudgetFilter.under, l10n.budgetFilterUnder, budget.underfunded.length),
      (BudgetFilter.over, l10n.budgetFilterOver, budget.overspent.length),
      (BudgetFilter.withBalance, l10n.budgetFilterBalance, 0),
    ];
    return Semantics(
      container: true,
      label: l10n.budgetFilter,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (final (filter, label, count) in chips)
            Tappable(
              onTap: () => ref.read(budgetFilterProvider.notifier).pick(filter),
              radius: 999,
              selected: filter == current,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: BoxConstraints(minHeight: height),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: filter == current ? c.text : c.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: filter == current ? c.text : c.line,
                  ),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: filter == current ? c.background : c.textSecondary,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Text(label),
                      if (count > 0)
                        Opacity(
                          opacity: 0.85,
                          child: Text(
                            '$count',
                            style: TextStyle(fontSize: fontSize - 1.5).amount,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron({required this.open, this.color});

  final bool open;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: open ? 0 : -0.25,
      duration: const Duration(milliseconds: 220),
      curve: peculeCurve,
      child: PcIcon(PcIcons.chevD, size: 16, color: color),
    );
  }
}

/// Stands in for the categories of a group that has none yet.
class _AddCategory extends StatelessWidget {
  const _AddCategory({
    required this.onTap,
    required this.height,
    required this.padding,
    required this.fontSize,
  });

  final VoidCallback onTap;
  final double height;
  final double padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 0,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
        child: Row(
          spacing: 8,
          children: [
            PcIcon(PcIcons.plus, size: 16, color: c.accentText),
            Expanded(
              child: Text(
                l10n.budgetAddCategory,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w500,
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

class _PhoneGroup extends ConsumerWidget {
  const _PhoneGroup({
    required this.group,
    required this.month,
    required this.assigning,
    required this.onAssign,
    required this.onSelected,
    required this.onAddCategory,
  });

  final GroupBudget group;
  final Month month;
  final String? assigning;
  final ValueChanged<String?> onAssign;
  final ValueChanged<BuildContext> onSelected;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final open = !ref.watch(_collapsedProvider).contains(group.group.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: open,
          child: Tappable(
            onTap: () =>
                ref.read(_collapsedProvider.notifier).toggle(group.group.id),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              // The total lines up with the amounts of the rows, which stand
              // inside a border, the padding of the row and that of the tag.
              padding: const EdgeInsets.only(
                left: 4,
                right: 1 + _rowEnd + AvailableTag.padding,
              ),
              child: Row(
                spacing: 6,
                children: [
                  _Chevron(open: open, color: c.textTertiary),
                  Expanded(
                    child: CapsLabel(
                      groupLabel(group.group),
                      color: c.textSecondary,
                    ),
                  ),
                  Amount(
                    group.available,
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        Fold(
          open: open,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(
                  context.metrics.radiusLarge,
                ),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (group.categories.isEmpty)
                    _AddCategory(
                      onTap: onAddCategory,
                      height: 52,
                      padding: 14,
                      fontSize: 14,
                    ),
                  for (final (i, line) in group.categories.indexed)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(top: BorderSide(color: c.line)),
                      ),
                      child: _PhoneRow(
                        line: line,
                        month: month,
                        selected: line.category.id == assigning,
                        onSelected: onSelected,
                        onTap: () => onAssign(line.category.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The padding of a row after its amount.
const _rowEnd = 12.0;

class _PhoneRow extends ConsumerStatefulWidget {
  const _PhoneRow({
    required this.line,
    required this.month,
    required this.selected,
    required this.onSelected,
    required this.onTap,
  });

  final CategoryBudget line;
  final Month month;

  /// Its amount is being typed.
  final bool selected;

  /// Given the context of the row, once it is laid out as such.
  final ValueChanged<BuildContext> onSelected;
  final VoidCallback onTap;

  @override
  ConsumerState<_PhoneRow> createState() => _PhoneRowState();
}

class _PhoneRowState extends ConsumerState<_PhoneRow> {
  @override
  void didUpdateWidget(_PhoneRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSelected(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bars = ref.watch(prefsProvider).bars;
    final c = context.colors;
    final line = widget.line;
    final name = Text(
      line.category.name,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
    );
    final hint = Amount.text(
      statusHint(line, widget.month),
      wrap: true,
      style: TextStyle(fontSize: 12, color: hintColor(c, line.status)),
    );
    return ColoredBox(
      color: widget.selected ? c.accentSoft : Colors.transparent,
      child: Tappable(
        onTap: widget.onTap,
        radius: 0,
        selected: widget.selected ? true : null,
        semanticLabel: l10n.budgetAssignMoneyTo(line.category.name),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: EdgeInsets.fromLTRB(14, bars ? 6 : 8, _rowEnd, bars ? 6 : 8),
          child: bars
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(child: name),
                        AvailableTag(line, height: 24),
                      ],
                    ),
                    // Below the amount rather than beside it: every bar has
                    // the same length, whatever the amount.
                    Meter(
                      percent: line.percent,
                      color: meterColor(c, line.status),
                    ),
                    hint,
                  ],
                )
              : Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [name, hint],
                      ),
                    ),
                    AvailableTag(line),
                  ],
                ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- wide

const _columns = [46, 18, 18, 18];

class _WideBudget extends ConsumerWidget {
  const _WideBudget({
    required this.budget,
    required this.groups,
    required this.onOpenCategory,
    required this.onOpenReview,
    required this.onOpenUncategorized,
    required this.onOpenScheduled,
    required this.onManageCategories,
  });

  final BudgetMonth budget;
  final List<GroupBudget> groups;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenUncategorized;
  final VoidCallback onOpenScheduled;
  final VoidCallback onManageCategories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final tone = _tone(c, budget);
    final month = budget.month;
    final selectedId = ref.watch(selectedCategoryProvider);
    final selected = budget.categories
        .where((line) => line.category.id == selectedId)
        .firstOrNull;
    final undoable = ref.watch(undoableProvider).value;
    final folded = ref.watch(_collapsedProvider);
    final rows = [
      for (final group in groups)
        if (!folded.contains(group.group.id))
          for (final line in group.categories) line.category.id,
    ];

    return Column(
      children: [
        Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              IconAction(
                icon: const PcIcon(PcIcons.chevL),
                label: l10n.commonPreviousMonth,
                size: m.controlHeight,
                onTap: () =>
                    ref.read(monthProvider.notifier).show(month.previous),
              ),
              Tappable(
                onTap: () => showMonthPicker(context),
                semanticLabel: l10n.budgetPickMonth,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  child: _MonthName(
                    budget: budget,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              IconAction(
                icon: const PcIcon(PcIcons.chevR),
                label: l10n.commonNextMonth,
                size: m.controlHeight,
                onTap: () => ref.read(monthProvider.notifier).show(month.next),
              ),
              const SizedBox(width: 16),
              Container(
                height: m.controlHeight + 14,
                padding: const EdgeInsets.only(left: 14, right: 8),
                decoration: BoxDecoration(
                  color: tone.bg,
                  borderRadius: BorderRadius.circular(m.radius),
                  border: tone.outlined ? Border.all(color: c.line) : null,
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: tone.fg),
                  child: Row(
                    spacing: 14,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            toAssignLabel(budget).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.74,
                            ),
                          ),
                          Amount(
                            budget.toAssign,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                      _BannerButton(
                        budget: budget,
                        onOpenReview: onOpenReview,
                        onOpenUncategorized: onOpenUncategorized,
                        height: m.controlHeight - 4,
                        fontSize: 13,
                        radius: 6,
                        padding: 12,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: _Filters(
                    budget: budget,
                    height: m.controlHeight - 2,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                  children: [
                    Row(
                      children: [
                        Tappable(
                          onTap: onManageCategories,
                          semanticLabel: l10n.settingsManageCategories,
                          child: Container(
                            constraints: BoxConstraints(
                              minHeight: m.controlHeight,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 6,
                                children: [
                                  PcIcon(
                                    PcIcons.plus,
                                    size: 16,
                                    color: c.textSecondary,
                                  ),
                                  Text(
                                    l10n.commonGroup,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        _Tool(
                          icon: PcIcons.undo,
                          label: l10n.budgetUndoTool,
                          semanticLabel: undoable == null
                              ? l10n.budgetNothingToUndo
                              : l10n.budgetUndo(undoable),
                          onTap: undoable == null
                              ? null
                              : () async {
                                  final repo = await ref.read(
                                    repositoryProvider.future,
                                  );
                                  await repo.undo();
                                },
                        ),
                        _Tool(
                          icon: PcIcons.clock,
                          label: l10n.budgetMovesTool,
                          onTap: () => showMoves(context),
                        ),
                        _Tool(
                          icon: PcIcons.bolt,
                          label: l10n.budgetAutoTool,
                          onTap: () => showAutoAssign(context),
                        ),
                      ],
                    ),
                    UncategorizedNotice(
                      budget: budget,
                      onTap: onOpenUncategorized,
                    ),
                    _TableRow(
                      height: 38,
                      cells: [
                        for (final label in [
                          l10n.commonCategory,
                          l10n.budgetAssigned,
                          l10n.budgetActivity,
                          l10n.commonAvailable,
                        ])
                          CapsLabel(label),
                      ],
                    ),
                    for (final group in groups)
                      _WideGroup(
                        group: group,
                        month: month,
                        onMove: (from, step) {
                          final to = rows.indexOf(from) + step;
                          if (to >= 0 && to < rows.length) _edit(ref, rows[to]);
                        },
                        onAddCategory: onManageCategories,
                      ),
                  ],
                ),
              ),
              Container(
                width: 320,
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(left: BorderSide(color: c.line)),
                ),
                child: SingleChildScrollView(
                  // The right margin is the panel's own to give: the cross that
                  // closes it goes past the text, to line up on its strokes.
                  padding: const EdgeInsets.fromLTRB(20, 20, 8, 20),
                  child: selected == null
                      ? Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: _MonthSummary(
                            budget: budget,
                            onOpenScheduled: onOpenScheduled,
                          ),
                        )
                      : _CategoryInspector(
                          line: selected,
                          month: month,
                          onOpenCategory: onOpenCategory,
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

/// One of the tools above the table of the wide layout.
class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticLabel,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    return Tappable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Container(
        constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            PcIcon(icon, size: 16, color: enabled ? c.textSecondary : c.line),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: enabled ? c.textSecondary : c.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.cells,
    this.height,
    this.color,
    this.boxed = false,
  });

  final List<Widget> cells;
  final double? height;
  final Color? color;

  /// The assigned and available amounts sit in a box, whose padding goes into
  /// that of the column: the figures line up with the titles, not the box.
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height ?? context.metrics.rowHeight,
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: context.colors.line)),
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            Expanded(
              flex: _columns[i],
              child: Padding(
                padding: EdgeInsets.only(
                  left: 12,
                  right: boxed && (i == 1 || i == 3) ? 4 : 12,
                ),
                child: Align(
                  alignment: i == 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  // An amount is never cut: it shrinks to its column. The
                  // assigned one shrinks inside its button instead, which
                  // keeps its width for the finger.
                  child: i >= 2
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: cell,
                        )
                      : cell,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WideGroup extends ConsumerWidget {
  const _WideGroup({
    required this.group,
    required this.month,
    required this.onMove,
    required this.onAddCategory,
  });

  final GroupBudget group;
  final Month month;

  /// Types in the cell so many rows below that of a category.
  final void Function(String categoryId, int step) onMove;
  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final open = !ref.watch(_collapsedProvider).contains(group.group.id);
    final selectedId = ref.watch(selectedCategoryProvider);
    final total = TextStyle(fontSize: 12.5, color: c.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          _TableRow(
            height: 38,
            cells: [
              Semantics(
                expanded: open,
                child: Tappable(
                  onTap: () => ref
                      .read(_collapsedProvider.notifier)
                      .toggle(group.group.id),
                  child: SizedBox(
                    height: 30,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        _Chevron(open: open, color: c.textSecondary),
                        CapsLabel(
                          groupLabel(group.group),
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Amount(group.assigned, style: total),
              Amount(group.activity, style: total),
              Amount(group.available, style: total),
            ],
          ),
          Fold(
            open: open,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (group.categories.isEmpty)
                  _AddCategory(
                    onTap: onAddCategory,
                    height: context.metrics.rowHeight,
                    padding: 12,
                    fontSize: 13,
                  ),
                for (final line in group.categories)
                  _WideRow(
                    line: line,
                    month: month,
                    selected: line.category.id == selectedId,
                    onMove: (step) => onMove(line.category.id, step),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WideRow extends ConsumerWidget {
  const _WideRow({
    required this.line,
    required this.month,
    required this.selected,
    required this.onMove,
  });

  final CategoryBudget line;
  final Month month;
  final bool selected;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      onTap: () =>
          ref.read(selectedCategoryProvider.notifier).pick(line.category.id),
      radius: 0,
      selected: selected,
      hover: false,
      child: _TableRow(
        color: selected ? c.accentSoft : null,
        boxed: true,
        cells: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 5,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 12,
                children: [
                  Text(
                    line.category.name,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      statusHint(line, month),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: hintColor(c, line.status),
                      ),
                    ),
                  ),
                ],
              ),
              if (ref.watch(prefsProvider).bars)
                Meter(percent: line.percent, color: meterColor(c, line.status)),
            ],
          ),
          AssignedCell(
            line: line,
            month: month,
            editing: ref.watch(_editingProvider) == line.category.id,
            // A finger has no keys to type with: it gets the keypad.
            onEdit: m.touch
                ? () => showAssign(context, categoryId: line.category.id)
                : () => _edit(ref, line.category.id),
            onClose: () =>
                ref.read(_editingProvider.notifier).close(line.category.id),
            onMove: onMove,
          ),
          line.activity == 0
              ? Text('—', style: TextStyle(color: c.textSecondary))
              : Amount(
                  line.activity,
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
          AvailableTag(line, fontSize: 13.5),
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.cents, {this.strong = false});

  final String label;
  final int cents;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: c.textSecondary),
            ),
          ),
          Amount(
            cents,
            style: TextStyle(
              fontSize: 13,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSummary extends ConsumerWidget {
  const _MonthSummary({required this.budget, required this.onOpenScheduled});

  final BudgetMonth budget;
  final VoidCallback onOpenScheduled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    final soon = data == null
        ? const <ScheduledRow>[]
        : upcoming(data).take(3).toList();
    final previous = monthName(budget.month.previous);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              monthTitle(budget.month),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
            Text(
              l10n.budgetSelectHint,
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
        Column(
          children: [
            _KeyValue(l10n.budgetCarryFrom(previous), budget.carry),
            _KeyValue(l10n.budgetMonthIncome, budget.income),
            _KeyValue(l10n.budgetAssigned, budget.assigned),
            _KeyValue(l10n.budgetActivity, budget.activity),
            _KeyValue(
              l10n.budgetAvailableInCategories,
              budget.available,
              strong: true,
            ),
          ],
        ),
        if (data != null) _AutoBlock(data: data, budget: budget),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Row(
              children: [
                Expanded(child: CapsLabel(l10n.scheduledUpcoming)),
                Tappable(
                  onTap: onOpenScheduled,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 28),
                    padding: const EdgeInsets.only(left: 4),
                    alignment: Alignment.center,
                    child: Text(
                      l10n.commonSeeAll,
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
            if (soon.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.scheduledNone,
                  style: TextStyle(fontSize: 13, color: c.textTertiary),
                ),
              ),
            for (final s in soon)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    SizedBox(
                      width: 48,
                      child: Text(
                        shortDate(s.date!),
                        style: TextStyle(fontSize: 13, color: c.textTertiary),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        s.payee.isEmpty
                            ? l10n.commonNoPayee
                            : payeeLabel(s.payee),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Amount(
                      s.amount,
                      plus: true,
                      style: TextStyle(
                        fontSize: 13,
                        color: s.amount > 0 ? c.ok : c.text,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The quickest ways to fill the month, under its summary: completing the
/// goals is done at once, the others open auto-assign on their preview.
class _AutoBlock extends ConsumerWidget {
  const _AutoBlock({required this.data, required this.budget});

  final BudgetData data;
  final BudgetMonth budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final plans = autoPlans(data, budget);
    Widget button(AutoAssign option, {bool amount = true}) {
      final changes = plans[option]!;
      return Tappable(
        onTap: option == AutoAssign.goals
            ? changes.isEmpty
                  ? null
                  : () => applyAuto(ref, budget.month, option, changes)
            : () => showAutoAssign(context, option: option),
        child: Container(
          constraints: BoxConstraints(minHeight: m.controlHeight + 4),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  BudgetLabels.autoOption(option, budget.month).$1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // What completing the goals adds, but what the month would
              // hold in all for the other options.
              if (amount)
                Amount(
                  option == AutoAssign.goals
                      ? autoDelta(changes)
                      : budget.assigned + autoDelta(changes),
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            PcIcon(PcIcons.bolt, size: 16, color: c.textTertiary),
            CapsLabel(l10n.budgetAutoAssign),
          ],
        ),
        button(AutoAssign.goals),
        button(AutoAssign.lastMonth),
        button(AutoAssign.spentLastMonth),
        button(AutoAssign.averageAssigned),
        button(AutoAssign.reset, amount: false),
      ],
    );
  }
}

class _CategoryInspector extends ConsumerWidget {
  const _CategoryInspector({
    required this.line,
    required this.month,
    required this.onOpenCategory,
  });

  final CategoryBudget line;
  final Month month;
  final ValueChanged<String> onOpenCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final transactions = [
      for (final t in ref.watch(budgetDataProvider).value?.transactions ?? [])
        if (!t.deleted && (t.date ?? '').startsWith(month.key))
          ?categoryPart(t, line.category.id),
    ]..sort((a, b) => b.date!.compareTo(a.date!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    line.category.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                  StatusBadge(statusLabel(line.status), line.status),
                ],
              ),
            ),
            IconAction(
              icon: const PcIcon(PcIcons.x),
              label: l10n.budgetCloseDetail,
              size: 36,
              onTap: () =>
                  ref.read(selectedCategoryProvider.notifier).pick(null),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  CapsLabel(l10n.commonAvailable),
                  Amount(
                    line.available,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: line.available < 0 ? c.bad : c.text,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  _KeyValue(
                    l10n.budgetCarryFrom(monthName(month.previous)),
                    line.carry,
                  ),
                  _KeyValue(l10n.budgetAssignedThisMonth, line.assigned),
                  _KeyValue(l10n.budgetActivity, line.activity),
                ],
              ),
              CategoryActions(line),
              Container(
                // The bin goes past the text too.
                padding: EdgeInsets.fromLTRB(14, 14, line.hasGoal ? 4 : 8, 14),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: BorderRadius.circular(m.radiusLarge),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        PcIcon(PcIcons.target, size: 16, color: c.textTertiary),
                        Expanded(child: CapsLabel(l10n.commonGoal)),
                        GoalLink(line),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: line.hasGoal ? 10 : 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Amount.text(
                            goalText(line.category, month),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          GoalProgress(line, month),
                          GoalFill(line),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  Row(
                    children: [
                      Expanded(child: CapsLabel(l10n.budgetMonthActivity)),
                      Tappable(
                        onTap: () => onOpenCategory(line.category.id),
                        child: SizedBox(
                          height: 28,
                          child: Center(
                            child: Text(
                              l10n.commonSeeAll,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.accentText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  for (final t in transactions.take(4))
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        spacing: 10,
                        children: [
                          SizedBox(
                            width: 48,
                            child: Text(
                              shortDate(t.date!),
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textTertiary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              payeeLabel(t.payee),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Amount(
                            t.amount,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  if (transactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.commonNoSpending,
                        style: TextStyle(fontSize: 13, color: c.textTertiary),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The month shown, with the days it covers when budget months do not start
/// on the 1st.
class _MonthName extends StatelessWidget {
  const _MonthName({required this.budget, required this.style});

  final BudgetMonth budget;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final title = Text(monthTitle(budget.month), style: style);
    if (budget.startDay == 1) return title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        Text(
          periodLabel(budget.period),
          style: TextStyle(
            fontSize: 12,
            height: 1.2,
            color: context.colors.textTertiary,
          ),
        ),
      ],
    );
  }
}
