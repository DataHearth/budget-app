import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../data/budget_repository.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'settings_widgets.dart';

const _detailWidth = 360.0;

/// The payees of the budget and their rules.
class PayeesSection extends ConsumerStatefulWidget {
  const PayeesSection({
    super.key,
    required this.wide,
    required this.desktop,
    required this.padding,
    this.header,
  });

  /// The detail opens beside the list, when there is room for both.
  final bool wide;

  /// Payees can be checked to be merged together.
  final bool desktop;
  final EdgeInsets padding;
  final Widget? header;

  @override
  ConsumerState<PayeesSection> createState() => _PayeesSectionState();
}

class _PayeesSectionState extends ConsumerState<PayeesSection> {
  final _search = TextEditingController();
  final _checked = <String>{};
  String? _open;

  /// Whether the detail fits beside the list, as last laid out.
  var _beside = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openPayee(String name) {
    if (_beside) {
      setState(() => _open = name);
      return;
    }
    showPanel(context, (context) => _PhoneDetail(name: name));
  }

  Future<void> _mergeChecked(List<PayeeEntry> all) async {
    final checked = [
      for (final p in all)
        if (_checked.contains(p.name)) p,
    ];
    final keep = await _choosePayee(
      context,
      title: Prefs.mergeManyTitle(checked.length),
      text: Prefs.mergeManyText,
      options: checked,
    );
    if (keep == null) return;
    await (await ref.read(repositoryProvider.future))
        .mergePayees(checked, keep);
    if (!mounted) return;
    setState(() {
      _checked.clear();
      if (_open != null && _open != keep.name) _open = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final all = payeeList(data);
    _checked.removeWhere((name) => !all.any((p) => p.name == name));
    if (_open != null && !all.any((p) => p.name == _open)) _open = null;
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final p in all)
        if (query.isEmpty || p.name.toLowerCase().contains(query)) p,
    ];
    final names = {for (final cat in data.categories) cat.id: cat.name};

    Widget row(PayeeEntry p, bool last) {
      final category = names[p.categoryId];
      final rule = p.rule;
      final sub =
          '${category ?? Prefs.noDefault} · '
          '${rule == null ? Prefs.noRule : Prefs.ruleText(rule)}';
      return Container(
        decoration: BoxDecoration(
          color: _open == p.name ? c.accentSoft : null,
          border: last ? null : Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            if (widget.desktop)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Semantics(
                  label: Prefs.selectPayee(p.name),
                  child: Checkbox(
                    value: _checked.contains(p.name),
                    activeColor: c.accent,
                    onChanged: (on) => setState(() {
                      if (on ?? false) {
                        _checked.add(p.name);
                      } else {
                        _checked.remove(p.name);
                      }
                    }),
                  ),
                ),
              ),
            Expanded(
              child: Tappable(
                onTap: () => _openPayee(p.name),
                child: Container(
                  constraints: BoxConstraints(minHeight: m.controlHeight + 16),
                  padding: EdgeInsets.fromLTRB(
                    widget.desktop ? 4 : 14,
                    8,
                    10,
                    8,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Prefs.opsShort(p.count),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ).amount,
                      ),
                      PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final list = ListView(
      padding: widget.padding,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            ?widget.header,
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    label: Prefs.searchPayee,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 14.5),
                      decoration:
                          fieldDecoration(
                            context,
                            hint: Prefs.searchPayee,
                          ).copyWith(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(
                                left: 12,
                                right: 8,
                              ),
                              child: PcIcon(
                                PcIcons.search,
                                size: 18,
                                color: c.textTertiary,
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(),
                          ),
                    ),
                  ),
                ),
                if (widget.desktop && _checked.length >= 2)
                  RowButton(
                    label: Prefs.mergeCount(_checked.length),
                    tone: ButtonTone.accent,
                    onTap: () => _mergeChecked(all),
                  ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radiusLarge),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, p) in shown.indexed)
                    row(p, i == shown.length - 1),
                  if (shown.isEmpty && all.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 14, right: 6),
                      child: Row(
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Text(
                              Prefs.noMatch,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                          Tappable(
                            onTap: () => setState(_search.clear),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                Prefs.clearSearch,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: c.accentText,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (all.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        Prefs.noPayees,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              Prefs.rulesNote,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: c.textTertiary,
              ),
            ),
          ],
        ),
      ],
    );

    if (!widget.wide) return list;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Beside a list narrower than this, names would break mid-word: a
        // tablet opens the detail over the list instead.
        _beside = constraints.maxWidth >= _detailWidth + 420;
        final open = _beside ? _open : null;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: list),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: peculeCurve,
              alignment: Alignment.centerLeft,
              child: open == null
                  ? const SizedBox(width: 0)
                  : Container(
                      width: _detailWidth,
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border(left: BorderSide(color: c.line)),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: PayeeDetail(
                          key: ValueKey(open),
                          name: open,
                          onClose: () => setState(() => _open = null),
                          onRenamed: (name) => setState(() => _open = name),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// The detail of a payee in a bottom sheet, following its renames.
class _PhoneDetail extends StatefulWidget {
  const _PhoneDetail({required this.name});

  final String name;

  @override
  State<_PhoneDetail> createState() => _PhoneDetailState();
}

class _PhoneDetailState extends State<_PhoneDetail> {
  late var _name = widget.name;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: PayeeDetail(
        name: _name,
        onClose: () => Navigator.of(context).pop(),
        onRenamed: (name) => setState(() => _name = name),
      ),
    );
  }
}

/// Lets the user pick one of [options]; completes with it, or null.
Future<PayeeEntry?> _choosePayee(
  BuildContext context, {
  required String title,
  required String text,
  required List<PayeeEntry> options,
}) async {
  PayeeEntry? picked;
  await showPanel(context, (context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: title),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            text,
            style: TextStyle(fontSize: 14, height: 1.5, color: c.textSecondary),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(
                  context.metrics.radiusLarge,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, p) in options.indexed)
                    Tappable(
                      onTap: () {
                        picked = p;
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: context.metrics.controlHeight + 12,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: i == options.length - 1
                              ? null
                              : Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          spacing: 12,
                          children: [
                            PcIcon(PcIcons.user, color: c.textTertiary),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 1,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    Prefs.ops(p.count),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: c.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  });
  return picked;
}

/// Name, rule and suggestion of one payee, and the ways to merge or delete
/// it. Follows the payee called [name] in the budget.
class PayeeDetail extends ConsumerWidget {
  const PayeeDetail({
    super.key,
    required this.name,
    required this.onClose,
    required this.onRenamed,
  });

  final String name;
  final VoidCallback onClose;
  final ValueChanged<String> onRenamed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final all = payeeList(data);
    final payee = all.where((p) => p.name == name).firstOrNull;
    if (payee == null) return const SizedBox();
    Future<void> act(Future<void> Function(BudgetRepository repo) f) async =>
        f(await ref.read(repositoryProvider.future));
    final groups = computeBudget(data, ref.read(monthProvider)).groups;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  payee.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            IconAction(
              icon: const PcIcon(PcIcons.x),
              label: Prefs.close,
              onTap: onClose,
            ),
          ],
        ),
        SavedField(
          key: ValueKey('name-${payee.name}'),
          label: Prefs.name,
          value: payee.name,
          onSave: (text) async {
            await act((r) => r.renamePayee(payee, text));
            onRenamed(text);
          },
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const CapsLabel(Prefs.autoCategory),
              SavedField(
                label: Prefs.contains,
                value: payee.rule ?? '',
                hint: Prefs.containsHint,
                mono: true,
                allowEmpty: true,
                onSave: (text) => act(
                  (r) => r.setPayeeRule(
                    payee,
                    categoryId: payee.categoryId,
                    labelContains: text,
                  ),
                ),
              ),
              PickField<String?>(
                label: Prefs.fileUnder,
                options: [
                  const PickOption(null, Prefs.noDefault),
                  for (final g in groups)
                    for (final (i, line) in g.categories.indexed)
                      PickOption(
                        line.category.id,
                        line.category.name,
                        header: i == 0 ? g.group.name : null,
                      ),
                ],
                selected: payee.categoryId,
                onPick: (id) => act(
                  (r) => r.setPayeeRule(
                    payee,
                    categoryId: id,
                    labelContains: payee.rule,
                  ),
                ),
              ),
            ],
          ),
        ),
        ToggleRow(
          label: Prefs.suggest,
          description: Prefs.suggestDesc,
          padding: EdgeInsets.zero,
          value: payee.suggest,
          onChanged: (on) => act((r) => r.setPayeeSuggested(payee, on)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            RowButton(
              label: Prefs.mergeWith,
              icon: PcIcons.swap,
              onTap: all.length < 2
                  ? null
                  : () async {
                      final into = await _choosePayee(
                        context,
                        title: Prefs.mergeTitle(payee.name),
                        text: Prefs.mergeText,
                        options: [
                          for (final p in all)
                            if (p.name != payee.name) p,
                        ],
                      );
                      if (into == null) return;
                      await act((r) => r.mergePayees([payee], into));
                      onClose();
                    },
            ),
            RowButton(
              label: Prefs.delete,
              icon: PcIcons.trash,
              tone: ButtonTone.danger,
              onTap: () async {
                final sure = await askPanel(
                  context,
                  title: Prefs.deletePayeeTitle(payee.name),
                  text: Prefs.deletePayeeText(payee.count),
                  confirm: Prefs.delete,
                  danger: true,
                );
                if (!sure) return;
                await act((r) => r.deletePayee(payee));
                onClose();
              },
            ),
          ],
        ),
      ],
    );
  }
}
