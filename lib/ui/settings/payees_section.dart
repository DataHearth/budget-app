import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../import/rules.dart';
import '../../l10n/l10n.dart';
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
      title: l10n.settingsMergeCount(checked.length),
      text: l10n.settingsMergeManyText,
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
        if (query.isEmpty || p.label.toLowerCase().contains(query)) p,
    ];
    final names = {for (final cat in data.categories) cat.id: cat.name};

    Widget row(PayeeEntry p, bool last) {
      final category = names[p.categoryId];
      final rules = switch (p.rules) {
        [] => l10n.settingsNoRule,
        [final only] => ruleSummary(only, data.accounts),
        final all => l10n.settingsRulesCount(all.length),
      };
      final sub = '${category ?? l10n.settingsNoDefault} · $rules';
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
                  label: l10n.commonSelect(p.label),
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
                              p.label,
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
                        l10n.settingsOpsShort(p.count),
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
                    label: l10n.commonSearchPayee,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 14.5),
                      decoration:
                          fieldDecoration(
                            context,
                            hint: l10n.commonSearchPayee,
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
                    label: l10n.settingsMergeCount(_checked.length),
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
                              l10n.settingsNoMatch,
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
                                l10n.settingsClearSearch,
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
                        l10n.settingsNoPayees,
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
              l10n.settingsRulesNote,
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
                                    p.label,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    l10n.settingsOps(p.count),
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
                  payee.label,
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
              label: l10n.commonClose,
              onTap: onClose,
            ),
          ],
        ),
        SavedField(
          key: ValueKey('name-${payee.name}'),
          label: l10n.commonName,
          value: payee.label,
          onSave: (text) async {
            final name = storedPayee(text);
            await act((r) => r.renamePayee(payee, name));
            onRenamed(name);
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
              CapsLabel(l10n.settingsAutoCategory),
              if (payee.rules.isEmpty)
                Text(
                  l10n.settingsNoRules,
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
              for (final rule in payee.rules)
                _RuleTile(
                  summary: ruleSummary(rule, data.accounts),
                  onTap: () => showPanel(
                    context,
                    (_) => RuleEditor(payee: payee, held: rule),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: RowButton(
                  label: l10n.settingsAddRule,
                  icon: PcIcons.plus,
                  onTap: () =>
                      showPanel(context, (_) => RuleEditor(payee: payee)),
                ),
              ),
              PickField<String?>(
                label: l10n.settingsFileUnder,
                options: [
                  PickOption(null, l10n.settingsNoDefault),
                  for (final g in groups)
                    for (final (i, line) in g.categories.indexed)
                      PickOption(
                        line.category.id,
                        line.category.name,
                        header: i == 0 ? groupLabel(g.group) : null,
                      ),
                ],
                selected: payee.categoryId,
                onPick: (id) => act((r) => r.setPayeeCategory(payee, id)),
              ),
            ],
          ),
        ),
        ToggleRow(
          label: l10n.settingsSuggest,
          description: l10n.settingsSuggestDesc,
          padding: EdgeInsets.zero,
          value: payee.suggest,
          onChanged: (on) => act((r) => r.setPayeeSuggested(payee, on)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            RowButton(
              label: l10n.settingsMergeWith,
              icon: PcIcons.swap,
              onTap: all.length < 2
                  ? null
                  : () async {
                      final into = await _choosePayee(
                        context,
                        title: l10n.settingsMergeTitle(payee.label),
                        text: l10n.settingsMergeText,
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
              label: l10n.commonDelete,
              icon: PcIcons.trash,
              tone: ButtonTone.danger,
              onTap: () async {
                final sure = await askPanel(
                  context,
                  title: l10n.settingsDeletePayeeTitle(payee.label),
                  text: l10n.settingsDeletePayeeText(payee.count),
                  confirm: l10n.commonDelete,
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

/// What [rule] asks of a bank line, in a few words.
String ruleSummary(PayeeRuleRow rule, List<AccountRow> accounts) {
  final account = accounts.where((a) => a.id == rule.accountId).firstOrNull;
  String? money(int? cents) => cents == null ? null : formatCents(cents);
  return [
    Prefs.ruleText(RuleKind.of(rule.kind), rule.pattern),
    if (account != null) l10n.settingsRuleOn(account.name),
    if (rule.amountMin != null || rule.amountMax != null)
      Prefs.ruleAmount(money(rule.amountMin), money(rule.amountMax)),
  ].join(' · ');
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.summary, required this.onTap});

  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      semanticLabel: l10n.settingsEditRule(summary),
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          constraints: BoxConstraints(minHeight: m.controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(m.radius),
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  summary,
                  style: const TextStyle(fontSize: 13.5, height: 1.35),
                ),
              ),
              PcIcon(PcIcons.edit, size: 16, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Creates a rule of [payee], or changes [held], and shows the bank lines of
/// the budget it would catch as it is written.
class RuleEditor extends ConsumerStatefulWidget {
  const RuleEditor({super.key, required this.payee, this.held});

  final PayeeEntry payee;
  final PayeeRuleRow? held;

  @override
  ConsumerState<RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends ConsumerState<RuleEditor> {
  late var _kind = RuleKind.of(widget.held?.kind ?? RuleKind.contains.name);
  late final _pattern = TextEditingController(text: widget.held?.pattern);
  late var _account = widget.held?.accountId;
  late final _min = TextEditingController(
    text: widget.held?.amountMin == null
        ? ''
        : entryCents(widget.held!.amountMin!),
  );
  late final _max = TextEditingController(
    text: widget.held?.amountMax == null
        ? ''
        : entryCents(widget.held!.amountMax!),
  );

  @override
  void dispose() {
    _pattern.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  /// The bound typed in [field]: null when empty, and also when unread,
  /// which [_unread] tells apart.
  static int? _bound(TextEditingController field) =>
      field.text.trim().isEmpty ? null : parseCents(field.text);

  static bool _unread(TextEditingController field) =>
      field.text.trim().isNotEmpty && parseCents(field.text) == null;

  RuleDraft get _draft => (
    kind: _kind,
    pattern: _pattern.text.trim(),
    accountId: _account,
    amountMin: _bound(_min),
    amountMax: _bound(_max),
  );

  bool get _badBounds {
    final (min, max) = (_bound(_min), _bound(_max));
    return min != null && max != null && min > max;
  }

  bool get _valid =>
      validPattern(_kind, _pattern.text) &&
      !_unread(_min) &&
      !_unread(_max) &&
      !_badBounds;

  Future<void> _save() async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.savePayeeRule(widget.payee, _draft, held: widget.held);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.deletePayeeRule(widget.payee, widget.held!);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    String? error,
    bool amount = false,
  }) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            onChanged: (_) => setState(() {}),
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: amount
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
            style: const TextStyle(fontSize: 14).amount,
            decoration: fieldDecoration(
              context,
              hint: hint,
            ).copyWith(errorText: error),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final accounts = [
      for (final a in data.accounts)
        if (!a.deleted) a,
    ];
    final draft = _draft;
    final regex = _kind == RuleKind.regex;
    final badPattern =
        regex &&
        draft.pattern.isNotEmpty &&
        !validPattern(_kind, draft.pattern);
    final probe = PayeeRuleRow(
      id: '',
      payeeId: '',
      kind: _kind.name,
      pattern: draft.pattern,
      accountId: draft.accountId,
      amountMin: draft.amountMin,
      amountMax: draft.amountMax,
      deleted: false,
    );
    final caught = _valid
        ? [
            for (final t in [
              ...data.transactions,
              for (final d in data.duplicates) d.bank,
            ])
              if (!t.deleted &&
                  t.bankLabel.isNotEmpty &&
                  ruleMatches(
                    probe,
                    t.bankLabel,
                    amount: t.amount,
                    accountId: t.accountId,
                  ))
                t.bankLabel.trim(),
          ]
        : const <String>[];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(
          title: widget.held == null
              ? l10n.settingsNewRule
              : l10n.settingsChangeRule,
          subtitle: widget.payee.label,
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                PickField<RuleKind>(
                  label: l10n.settingsRuleWhen,
                  options: [
                    for (final k in RuleKind.values)
                      PickOption(k, Prefs.ruleKind(k)),
                  ],
                  selected: _kind,
                  onPick: (k) => setState(() => _kind = k),
                ),
                _field(
                  regex
                      ? l10n.settingsRuleExpression
                      : l10n.settingsRulePattern,
                  _pattern,
                  hint: regex
                      ? l10n.settingsExpressionHint
                      : l10n.settingsPatternHint,
                  error: badPattern ? l10n.settingsBadExpression : null,
                ),
                PickField<String?>(
                  label: l10n.settingsRuleAccount,
                  options: [
                    PickOption(null, l10n.commonAllAccounts),
                    for (final a in accounts) PickOption(a.id, a.name),
                  ],
                  selected: _account,
                  onPick: (id) => setState(() => _account = id),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Expanded(
                      child: _field(
                        l10n.settingsRuleMin,
                        _min,
                        hint: l10n.settingsOptional,
                        amount: true,
                        error: _unread(_min)
                            ? l10n.settingsBadAmount
                            : _badBounds
                            ? l10n.settingsBadBounds
                            : null,
                      ),
                    ),
                    Expanded(
                      child: _field(
                        l10n.settingsRuleMax,
                        _max,
                        hint: l10n.settingsOptional,
                        amount: true,
                        error: _unread(_max) ? l10n.settingsBadAmount : null,
                      ),
                    ),
                  ],
                ),
                Text(
                  l10n.settingsAmountNote,
                  style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                ),
                if (_valid)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      Text(
                        l10n.settingsRuleCatches(caught.length),
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                      for (final label in caught.toSet().take(3))
                        BankLabelText(label, size: 12),
                    ],
                  ),
                PrimaryButton(
                  label: l10n.commonSave,
                  onTap: _valid ? _save : null,
                ),
                if (widget.held != null)
                  RowButton(
                    label: l10n.settingsDeleteRule,
                    icon: PcIcons.trash,
                    tone: ButtonTone.danger,
                    onTap: _delete,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
