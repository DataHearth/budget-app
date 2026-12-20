import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../transactions/split_view.dart';
import '../transactions/transaction_form.dart';
import '../widgets.dart';
import 'category_actions.dart';
import 'goal_sheet.dart';
import 'note_field.dart';

/// Below this width the two panes of the wide layout leave the table too
/// narrow for its five columns: the single column of the phone is used.
const _twoPanesFrom = 840.0;

/// Everything about one category for the month shown: what is available and
/// why, its goal, its recent months, its note and its transactions.
class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({
    super.key,
    required this.categoryId,
    required this.wide,
    required this.desktop,
    required this.onBack,
    required this.onOpen,
  });

  final String categoryId;
  final bool wide;

  /// The name is edited in place in the title of the wide layout.
  final bool desktop;
  final VoidCallback onBack;

  /// Opens another category: the previous or the next one.
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budget = ref.watch(budgetMonthProvider).value;
    final data = ref.watch(budgetDataProvider).value;
    final line = budget?.categories
        .where((l) => l.category.id == categoryId)
        .firstOrNull;
    if (budget == null || data == null || line == null) {
      return const PendingScreen('Catégorie introuvable');
    }
    final view = _View.of(data, budget, line);
    if (!wide) return _PhoneLayout(view: view, onBack: onBack);
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          _WideHeader(
            view: view,
            desktop: desktop,
            onBack: onBack,
            onOpen: onOpen,
            roomy: constraints.maxWidth >= 920,
          ),
          Expanded(
            child: constraints.maxWidth >= _twoPanesFrom
                ? _TwoPanes(view: view)
                : _Column(view: view, padding: 20, underBar: true),
          ),
        ],
      ),
    );
  }
}

/// What the screen shows of a category, gathered once per build.
class _View {
  _View({
    required this.data,
    required this.budget,
    required this.line,
    required this.group,
    required this.history,
  });

  factory _View.of(BudgetData data, BudgetMonth budget, CategoryBudget line) {
    final id = line.category.id;
    final history = <_Month>[];
    for (var month = budget.month, i = 0; i < 6; month = month.previous, i++) {
      final past = i == 0 ? line : lineOf(computeBudget(data, month), id);
      history.insert(0, (
        month: month,
        assigned: past?.assigned ?? 0,
        spent: -(past?.activity ?? 0),
      ));
    }
    return _View(
      data: data,
      budget: budget,
      line: line,
      group: budget.groups
          .firstWhere((g) => g.categories.any((l) => l.category.id == id))
          .group,
      history: history,
    );
  }

  final BudgetData data;
  final BudgetMonth budget;
  final CategoryBudget line;
  final GroupRow group;

  /// The six months up to the one shown, oldest first.
  final List<_Month> history;

  CategoryRow get category => line.category;
  Month get month => budget.month;

  /// The transactions of the category over the [months] up to the one
  /// shown, latest first.
  List<TransactionRow> transactions([int months = 1]) {
    var first = month;
    for (var i = 1; i < months; i++) {
      first = first.previous;
    }
    return [
      for (final t in data.transactions)
        if (!t.deleted && t.date != null)
          if (categoryPart(t, category.id) case final part?)
            if (budgetMonthOf(parseDay(t.date!), budget.startDay) case final of
                when of.compareTo(first) >= 0 && of.compareTo(month) <= 0)
              part,
    ]..sort((a, b) => b.date!.compareTo(a.date!));
  }

  String accountName(String? id) =>
      data.accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
}

typedef _Month = ({Month month, int assigned, int spent});

String _payee(TransactionRow t) => t.payee.isEmpty ? t.bankLabel : t.payee;

class _PhoneLayout extends StatelessWidget {
  const _PhoneLayout({required this.view, required this.onBack});

  final _View view;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final m = context.metrics;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            height: m.barHeight,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              spacing: 2,
              children: [
                IconAction(
                  icon: PcIcon(ios ? PcIcons.chevL : PcIcons.back, size: 24),
                  label: 'Retour au budget',
                  onTap: onBack,
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      view.category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: ios ? TextAlign.center : TextAlign.start,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                _MenuButton(view: view, onBack: onBack),
              ],
            ),
          ),
          Expanded(child: _Column(view: view, padding: 16)),
        ],
      ),
    );
  }
}

/// The whole category in one column: the phone, and wide layouts too narrow
/// for two panes.
class _Column extends StatelessWidget {
  const _Column({
    required this.view,
    required this.padding,
    this.underBar = false,
  });

  final _View view;
  final double padding;

  /// Under the bar of the wide layout, which already shows the status and
  /// the actions.
  final bool underBar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = view.line;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: EdgeInsets.fromLTRB(padding, 8, padding, 24),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                if (!underBar) ...[
                  StatusBadge(statusLabel(line.status), line.status),
                  const SizedBox(height: 4),
                ],
                const CapsLabel('Disponible'),
                Amount(
                  line.available,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: line.available < 0 ? c.bad : c.text,
                  ),
                ),
                Amount.text(
                  statusHint(line, view.month),
                  wrap: true,
                  style: TextStyle(
                    fontSize: 13,
                    color: hintColor(c, line.status),
                  ),
                ),
              ],
            ),
            if (!underBar) ...[
              const SizedBox(height: 16),
              CategoryActions(line),
            ],
            const SizedBox(height: 16),
            _Card(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: _Detail(view: view),
            ),
            const SizedBox(height: 16),
            _Card(child: _Goal(view: view)),
            const SizedBox(height: 16),
            _Card(child: _History(history: view.history)),
            const SizedBox(height: 16),
            _Activity(view: view),
            const SizedBox(height: 16),
            _CategoryNote(view: view),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding, this.color});

  final Widget child;
  final EdgeInsets? padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        border: color == null ? Border.all(color: c.line) : null,
      ),
      child: child,
    );
  }
}

/// Where the available amount comes from, ending on the amount itself
/// unless [total] is false.
class _Detail extends StatelessWidget {
  const _Detail({required this.view, this.total = true, this.fontSize = 14});

  final _View view;
  final bool total;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = view.line;
    final vertical = fontSize < 14 ? 8.0 : 12.0;
    Widget row(
      String label,
      int cents, {
      bool plus = false,
      bool last = false,
    }) => Container(
      padding: EdgeInsets.symmetric(vertical: vertical),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: fontSize, color: c.textSecondary),
            ),
          ),
          Amount(
            cents,
            plus: plus,
            style: TextStyle(fontSize: fontSize),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: BudgetLabels.detail,
      child: Column(
        children: [
          row('Report de ${monthName(view.month.previous)}', line.carry),
          row('Attribué ce mois-ci', line.assigned, plus: true),
          row('Activité', line.activity, last: !total),
          if (total)
            Padding(
              padding: EdgeInsets.symmetric(vertical: vertical),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(
                      BudgetLabels.available,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Amount(
                    line.available,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: line.available < 0 ? c.bad : c.text,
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

class _Goal extends StatelessWidget {
  const _Goal({required this.view, this.fontSize = 15});

  final _View view;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = view.line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          spacing: 8,
          children: [
            PcIcon(PcIcons.target, size: 16, color: c.textTertiary),
            const Expanded(child: CapsLabel('Objectif')),
            GoalLink(line),
          ],
        ),
        Amount.text(
          goalText(line.category, view.month),
          wrap: true,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500),
        ),
        Meter(
          percent: line.hasGoal ? line.percent : 0,
          color: meterColor(c, line.status),
          height: 6,
        ),
        Amount.text(
          line.hasGoal ? statusHint(line, view.month) : BudgetLabels.noGoalHint,
          wrap: true,
          style: TextStyle(
            fontSize: 12.5,
            color: line.hasGoal ? hintColor(c, line.status) : c.textTertiary,
          ),
        ),
        GoalFill(line),
      ],
    );
  }
}

/// Six months of what was assigned beside what was spent.
class _History extends StatelessWidget {
  const _History({required this.history});

  final List<_Month> history;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = history.fold(
      1,
      (max, h) => [max, h.assigned, h.spent].reduce((a, b) => a > b ? a : b),
    );
    double bar(int cents) => cents > 0 ? (84 * cents / top).clamp(3, 84) : 2;
    final spent = (history.fold(0, (sum, h) => sum + h.spent) / 6).round();
    final assigned = (history.fold(0, (sum, h) => sum + h.assigned) / 6)
        .round();
    final note = BudgetLabels.historyNote(spent, assigned);
    Widget legend(String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: c.textSecondary)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 12,
          children: [
            const Expanded(child: CapsLabel(BudgetLabels.history)),
            legend(BudgetLabels.assigned, c.line),
            legend(BudgetLabels.spent, c.accent),
          ],
        ),
        Semantics(
          container: true,
          image: true,
          label: BudgetLabels.historyLabel(
            history.first.month,
            history.last.month,
            note,
          ),
          child: ExcludeSemantics(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  for (final (i, h) in history.indexed)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: 6,
                        children: [
                          SizedBox(
                            height: 84,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              spacing: 3,
                              children: [
                                for (final (cents, color) in [
                                  (h.assigned, c.line),
                                  (
                                    h.spent,
                                    h.spent > h.assigned ? c.bad : c.accent,
                                  ),
                                ])
                                  Container(
                                    width: 11,
                                    height: bar(cents),
                                    decoration: BoxDecoration(
                                      color: color,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(2),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            shortMonthName(h.month),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: i == history.length - 1
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: i == history.length - 1
                                  ? c.text
                                  : c.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Amount.text(
          note,
          wrap: true,
          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
        ),
      ],
    );
  }
}

/// The transactions of the month, under a button that adds one to the
/// category.
class _Activity extends ConsumerWidget {
  const _Activity({required this.view});

  final _View view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final transactions = view.transactions();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              Expanded(
                child: CapsLabel(
                  BudgetLabels.monthActivity,
                  color: c.textSecondary,
                ),
              ),
              Tappable(
                onTap: () => showTransactionForm(
                  context,
                  ref,
                  categoryId: view.category.id,
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      PcIcon(PcIcons.plus, size: 16, color: c.accentText),
                      Text(
                        BudgetLabels.add,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _Card(
          padding: EdgeInsets.zero,
          child: transactions.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    BudgetLabels.noActivity,
                    style: TextStyle(fontSize: 14, color: c.textSecondary),
                  ),
                )
              : Column(
                  children: [
                    for (final (i, t) in transactions.indexed)
                      Tappable(
                        radius: 0,
                        onTap: () =>
                            showTransactionForm(context, ref, transaction: t),
                        child: Container(
                          constraints: BoxConstraints(minHeight: m.rowHeight),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            border: i == transactions.length - 1
                                ? null
                                : Border(bottom: BorderSide(color: c.line)),
                          ),
                          child: Row(
                            spacing: 12,
                            children: [
                              SizedBox(
                                width: 46,
                                child: Text(
                                  shortDate(t.date!),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 2,
                                  children: [
                                    Text(
                                      _payee(t),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      t.pending
                                          ? BudgetLabels.pending(
                                              view.accountName(t.accountId),
                                            )
                                          : t.memo.isNotEmpty
                                          ? t.memo
                                          : view.accountName(t.accountId),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: t.pending
                                            ? c.warn
                                            : c.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Amount(
                                t.amount,
                                plus: true,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: t.amount > 0 ? c.ok : c.text,
                                ),
                              ),
                            ],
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

class _CategoryNote extends StatelessWidget {
  const _CategoryNote({required this.view, this.fontSize = 15, this.inset = 4});

  final _View view;
  final double fontSize;

  /// Of the label, to line it up with the edge of the field's text.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final category = view.category;
    return NoteField(
      key: ValueKey(category.id),
      label: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: CapsLabel(
          BudgetLabels.note,
          color: context.colors.textSecondary,
        ),
      ),
      name: BudgetLabels.note,
      hint: BudgetLabels.noteHint,
      initial: category.note ?? '',
      fontSize: fontSize,
      onSave: (repo, text) => repo.setCategoryNote(category, text),
    );
  }
}

class _WideHeader extends ConsumerWidget {
  const _WideHeader({
    required this.view,
    required this.desktop,
    required this.onBack,
    required this.onOpen,
    required this.roomy,
  });

  final _View view;
  final bool desktop;
  final VoidCallback onBack;
  final ValueChanged<String> onOpen;

  /// Room enough for the group's name and the icons of the actions.
  final bool roomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final m = context.metrics;
    final line = view.line;
    final all = view.budget.categories.toList();
    final at = all.indexWhere((l) => l.category.id == view.category.id);
    final previous = all[(at - 1 + all.length) % all.length].category;
    final next = all[(at + 1) % all.length].category;
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Tappable(
            onTap: onBack,
            semanticLabel: 'Retour au budget',
            child: Container(
              constraints: BoxConstraints(minHeight: m.controlHeight),
              padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  PcIcon(PcIcons.chevL, size: 16, color: c.accentText),
                  Text(
                    BudgetLabels.backToBudget,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: c.accentText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (roomy) ...[
            Flexible(
              child: Text(
                view.group.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: c.textTertiary),
              ),
            ),
            ExcludeSemantics(
              child: Text('/', style: TextStyle(color: c.textTertiary)),
            ),
          ],
          Flexible(
            flex: 2,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: desktop
                  ? _NameField(category: view.category)
                  : Semantics(
                      header: true,
                      child: Text(
                        view.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
            ),
          ),
          StatusBadge(statusLabel(line.status), line.status),
          const Spacer(),
          CategoryActions(line, inline: true),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              IconAction(
                icon: PcIcon(PcIcons.chevU, color: c.textSecondary),
                label: BudgetLabels.previous(previous.name),
                size: m.controlHeight,
                onTap: () => onOpen(previous.id),
              ),
              IconAction(
                icon: PcIcon(PcIcons.chevD, color: c.textSecondary),
                label: BudgetLabels.next(next.name),
                size: m.controlHeight,
                onTap: () => onOpen(next.id),
              ),
              _MenuButton(view: view, onBack: onBack),
            ],
          ),
        ],
      ),
    );
  }
}

/// The name of the category, renamed when the field is left or submitted.
class _NameField extends ConsumerStatefulWidget {
  const _NameField({required this.category});

  final CategoryRow category;

  @override
  ConsumerState<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends ConsumerState<_NameField> {
  late final _name = TextEditingController(text: widget.category.name);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  @override
  void didUpdateWidget(_NameField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _name.text != widget.category.name) {
      _name.text = widget.category.name;
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _name.text = widget.category.name;
      return;
    }
    if (name == widget.category.name) return;
    final repo = await ref.read(repositoryProvider.future);
    await repo.renameCategory(widget.category, name);
  }

  @override
  void dispose() {
    _focus.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(m.radius),
      borderSide: const BorderSide(color: Colors.transparent),
    );
    return Semantics(
      label: BudgetLabels.nameHint,
      child: TextField(
        controller: _name,
        focusNode: _focus,
        onSubmitted: (_) => _focus.unfocus(),
        onTapOutside: (_) => _focus.unfocus(),
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: c.accent, width: 2),
          ),
        ),
      ),
    );
  }
}

class _TwoPanes extends StatelessWidget {
  const _TwoPanes({required this.view});

  final _View view;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = view.line;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 372,
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(right: BorderSide(color: c.line)),
          ),
          child: Semantics(
            container: true,
            label: 'Résumé de la catégorie',
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    const CapsLabel('Disponible'),
                    Amount(
                      line.available,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        color: line.available < 0 ? c.bad : c.text,
                      ),
                    ),
                    Amount.text(
                      statusHint(line, view.month),
                      wrap: true,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: hintColor(c, line.status),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _Detail(view: view, total: false, fontSize: 13),
                const SizedBox(height: 20),
                _Card(
                  color: c.background,
                  child: _Goal(view: view, fontSize: 14),
                ),
                const SizedBox(height: 20),
                _History(history: view.history),
                const SizedBox(height: 20),
                _CategoryNote(view: view, fontSize: 13.5, inset: 0),
              ],
            ),
          ),
        ),
        Expanded(child: _Table(view: view)),
      ],
    );
  }
}

enum _Range {
  month(1, BudgetLabels.thisMonth),
  quarter(3, BudgetLabels.threeMonths),
  year(12, BudgetLabels.twelveMonths);

  const _Range(this.months, this.label);

  final int months;
  final String label;
}

/// The transactions of the category over a period, in columns.
class _Table extends ConsumerStatefulWidget {
  const _Table({required this.view});

  final _View view;

  @override
  ConsumerState<_Table> createState() => _TableState();
}

class _TableState extends ConsumerState<_Table> {
  var _range = _Range.month;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final view = widget.view;
    final transactions = view.transactions(_range.months);
    final total = transactions.fold(0, (sum, t) => sum + t.amount);
    void add() =>
        showTransactionForm(context, ref, categoryId: view.category.id);
    const flex = [12, 27, 23, 20, 18];
    final head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: c.textTertiary,
    );

    return Semantics(
      container: true,
      label: 'Opérations de la catégorie',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              spacing: 12,
              children: [
                Semantics(
                  container: true,
                  label: BudgetLabels.period,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: c.surfaceMuted,
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        for (final range in _Range.values)
                          Tappable(
                            selected: range == _range,
                            radius: m.radius - 2,
                            onTap: () => setState(() => _range = range),
                            child: Container(
                              constraints: BoxConstraints(
                                minHeight: m.controlHeight - 6,
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: range == _range ? c.surface : null,
                                borderRadius: BorderRadius.circular(
                                  m.radius - 2,
                                ),
                              ),
                              child: Text(
                                range.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: range == _range
                                      ? c.text
                                      : c.textSecondary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Flexible(
                  child: Amount.text(
                    '${BudgetLabels.count(transactions.length)} · ${formatCents(total)}',
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ),
                const Spacer(),
                Tappable(
                  onTap: add,
                  child: Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        const PcIcon(PcIcons.plus, size: 16),
                        Text(
                          BudgetLabels.addTransaction,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Column(
                      spacing: 12,
                      children: [
                        Text(
                          BudgetLabels.noTransactions,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.textSecondary,
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: PrimaryButton(
                            label: BudgetLabels.addTransaction,
                            onTap: add,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          spacing: 12,
                          children: [
                            for (final (i, label) in [
                              BudgetLabels.date,
                              BudgetLabels.payee,
                              BudgetLabels.account,
                              BudgetLabels.memo,
                              BudgetLabels.amount,
                            ].indexed)
                              Expanded(
                                flex: flex[i],
                                child: Text(
                                  label,
                                  textAlign: i == 4
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style: head,
                                ),
                              ),
                          ],
                        ),
                      ),
                      for (final t in transactions)
                        Tappable(
                          radius: 0,
                          onTap: () =>
                              showTransactionForm(context, ref, transaction: t),
                          child: Container(
                            constraints: BoxConstraints(
                              minHeight: m.rowHeight - 8,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: c.line)),
                            ),
                            child: Row(
                              spacing: 12,
                              children: [
                                Expanded(
                                  flex: flex[0],
                                  child: Text(
                                    shortDate(t.date!),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: flex[1],
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 2,
                                    children: [
                                      Text(
                                        _payee(t),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      if (t.pending)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c.warnBackground,
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Text(
                                            BudgetLabels.toReview,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: c.warn,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                for (final (i, text) in [
                                  view.accountName(t.accountId),
                                  t.memo.isEmpty ? '—' : t.memo,
                                ].indexed)
                                  Expanded(
                                    flex: flex[i + 2],
                                    child: Text(
                                      text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  flex: flex[4],
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Amount(
                                      t.amount,
                                      plus: true,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: t.amount > 0 ? c.ok : c.text,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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

/// Opens the options of the category: rename, move, hide or delete it.
class _MenuButton extends ConsumerWidget {
  const _MenuButton({required this.view, required this.onBack});

  final _View view;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = context.metrics;
    return IconAction(
      icon: PcIcon(
        PcIcons.more,
        size: 24,
        stroke: 3,
        color: context.colors.textSecondary,
      ),
      label: BudgetLabels.options,
      size: m.touch ? 44 : m.controlHeight,
      onTap: () => showPanel(
        context,
        (_) => _Options(
          view: view,
          onBack: onBack,
          onMoveGroup: () => showPicker<String>(
            context,
            title: BudgetLabels.pickGroup,
            options: [
              for (final group in view.budget.groups)
                PickOption(group.group.id, group.group.name),
            ],
            selected: view.group.id,
            onPick: (id) async {
              final repo = await ref.read(repositoryProvider.future);
              await repo.moveCategory(
                view.category,
                view.budget.groups.firstWhere((g) => g.group.id == id).group,
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _Step { menu, rename, delete }

class _Options extends ConsumerStatefulWidget {
  const _Options({
    required this.view,
    required this.onBack,
    required this.onMoveGroup,
  });

  final _View view;
  final VoidCallback onBack;

  /// Opened over the screen once the options are closed.
  final VoidCallback onMoveGroup;

  @override
  ConsumerState<_Options> createState() => _OptionsState();
}

class _OptionsState extends ConsumerState<_Options> {
  var _step = _Step.menu;
  late final _name = TextEditingController(text: widget.view.category.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _act(
    Future<void> Function(BudgetRepository repo) action, {
    bool leave = false,
  }) async {
    final repo = await ref.read(repositoryProvider.future);
    await action(repo);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (leave) widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final view = widget.view;
    final category = view.category;
    final wide = MediaQuery.sizeOf(context).width >= 600;

    Widget buttons(Widget primary) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: SecondaryButton(
              label: BudgetLabels.cancel,
              onTap: () => setState(() => _step = _Step.menu),
            ),
          ),
          Expanded(child: primary),
        ],
      ),
    );

    switch (_step) {
      case _Step.rename:
        void save() {
          final name = _name.text.trim();
          if (name.isEmpty) return;
          _act((repo) => repo.renameCategory(category, name));
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PanelHeader(title: BudgetLabels.renameTitle),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: LabeledField(
                label: BudgetLabels.name,
                controller: _name,
                hint: BudgetLabels.nameHint,
                autofocus: true,
                onSubmitted: (_) => save(),
              ),
            ),
            buttons(PrimaryButton(label: BudgetLabels.save, onTap: save)),
          ],
        );
      case _Step.delete:
        final count = view.transactions().length;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PanelHeader(title: BudgetLabels.removeTitle(category.name)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Amount.text(
                BudgetLabels.removeText(view.line.available, count),
                wrap: true,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: c.textSecondary,
                ),
              ),
            ),
            buttons(
              PrimaryButton(
                label: BudgetLabels.delete,
                danger: true,
                onTap: () =>
                    _act((repo) => repo.deleteCategory(category), leave: true),
              ),
            ),
          ],
        );
      case _Step.menu:
        break;
    }

    Widget item({
      required String icon,
      required String label,
      required String sub,
      required VoidCallback onTap,
      bool bad = false,
    }) => Tappable(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: m.touch ? 56 : 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          spacing: 14,
          children: [
            PcIcon(icon, color: bad ? c.bad : c.text),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: bad ? c.bad : c.text,
                    ),
                  ),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(8, wide ? 10 : 0, 8, wide ? 10 : 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Text(
                  view.group.name,
                  style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                ),
              ],
            ),
          ),
          item(
            icon: PcIcons.edit,
            label: BudgetLabels.rename,
            sub: BudgetLabels.renameSub,
            onTap: () => setState(() => _step = _Step.rename),
          ),
          item(
            icon: PcIcons.swap,
            label: BudgetLabels.moveGroup,
            sub: BudgetLabels.inGroup(view.group.name),
            onTap: () {
              Navigator.of(context).pop();
              widget.onMoveGroup();
            },
          ),
          if (!view.line.isCard) ...[
            item(
              icon: PcIcons.eyeOff,
              label: BudgetLabels.hide,
              sub: BudgetLabels.hideSub,
              onTap: () => _act(
                (repo) => repo.setCategoryHidden(category, true),
                leave: true,
              ),
            ),
            item(
              icon: PcIcons.trash,
              label: BudgetLabels.remove,
              sub: BudgetLabels.removeSub,
              bad: true,
              onTap: () => setState(() => _step = _Step.delete),
            ),
          ],
        ],
      ),
    );
  }
}
