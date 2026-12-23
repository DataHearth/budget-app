import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../budget/stored_names.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart';
import '../icons.dart';
import '../labels.dart';
import '../transactions/split_view.dart';
import '../widgets.dart';
import 'review_lines.dart';
import 'review_parts.dart';

/// The bank line selected in the list or the table of a tablet or a
/// desktop: what the bank said, where it goes, and what to do with it.
class ReviewPane extends StatelessWidget {
  const ReviewPane({
    super.key,
    required this.line,
    required this.data,
    required this.handlers,
    required this.width,
  });

  final ReviewLine line;
  final BudgetData data;
  final ReviewHandlers handlers;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final t = line.t;
    final names = {for (final cat in data.categories) cat.id: cat.name};
    final iban = accountFacts(data)[t.accountId]?.iban;
    Widget fact(String key, String value, {bool mono = false}) => Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(key, style: TextStyle(fontSize: 13, color: c.textSecondary)),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: mono ? 12 : 13,
                  fontFamily: mono ? peculeMonoFontFamily : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Widget outlined(
      String label,
      VoidCallback onTap, {
      String? icon,
      bool grow = true,
    }) {
      final button = ToolButton(
        label: label,
        icon: icon,
        padding: 12,
        onTap: onTap,
      );
      return grow ? Expanded(child: button) : button;
    }

    final previous = previousOf(data, line);
    final canPick = !line.duplicate && !line.split;
    final income = t.amount > 0;

    final List<Widget> categoryList;
    if (canPick) {
      final budget = computeBudget(data, budgetMonthOfDay(data, t.date!));
      Widget option(String? id, String name, int? available) {
        final on = id == null ? t.inflow : t.categoryId == id;
        return Semantics(
          selected: on,
          child: Material(
            color: on ? c.accentSoft : Colors.transparent,
            child: InkWell(
              onTap: () => handlers.pick(
                line,
                data.categories.where((x) => x.id == id).firstOrNull,
              ),
              child: Container(
                constraints: BoxConstraints(minHeight: m.controlHeight),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? c.accent : null,
                        border: Border.all(
                          color: on ? c.accentSoft : c.line,
                          width: on ? 3 : 1.5,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                          color: on ? c.accentText : c.text,
                        ),
                      ),
                    ),
                    if (available != null)
                      Amount(
                        available,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: available < 0
                              ? c.bad
                              : available > 0
                              ? c.ok
                              : c.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      Widget group(String name) => Container(
        color: c.background,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: CapsLabel(name),
      );
      categoryList = [
        if (income) option(null, l10n.registerInflow, null),
        for (final g in budget.groups)
          if (g.categories.any((x) => !x.isCard)) ...[
            group(groupLabel(g.group)),
            for (final x in g.categories)
              if (!x.isCard)
                option(x.category.id, x.category.name, x.available),
          ],
      ];
    } else {
      categoryList = const [];
    }

    final children = <Widget>[
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: Semantics(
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
              ),
              StatusTag(line),
            ],
          ),
          Amount(
            t.amount,
            plus: true,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: t.amount > 0 ? c.ok : c.text,
            ),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: CapsLabel(l10n.reviewBankData),
          ),
          if (t.bankLabel.isNotEmpty)
            fact(l10n.reviewLabel, t.bankLabel, mono: true),
          if (t.date != null)
            fact(
              l10n.reviewDate,
              '${shortDate(t.date!)} ${t.date!.substring(0, 4)}',
            ),
          fact(l10n.commonAccount, [?line.account?.name, ?iban].join(' · ')),
          if (t.bankReference case final reference?)
            fact(l10n.reviewReference, reference, mono: true),
        ],
      ),
      SuggestionBlock(line: line, data: data, phone: false),
      if (line.entered case final entered?)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            CapsLabel(l10n.reviewYourEntry),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(m.radius),
              ),
              child: Row(
                spacing: 10,
                children: [
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(48),
                    child: Text(
                      entered.date == null ? '' : shortDate(entered.date!),
                      style: TextStyle(fontSize: 13, color: c.textTertiary),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payeeLabel(entered.payee),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          entered.memo.isNotEmpty
                              ? entered.memo
                              : names[entered.categoryId] ??
                                    splitCategoryLabel(entered) ??
                                    l10n.commonNoCategory,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Amount(entered.amount, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
            Text(
              l10n.reviewMergeKeeps,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      if (line.split)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            CapsLabel(l10n.transactionSplit),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radius),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final share in t.splitShares)
                    Container(
                      constraints: BoxConstraints(minHeight: m.controlHeight),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        spacing: 10,
                        children: [
                          Expanded(
                            child: Text(
                              names[share.categoryId] ?? '—',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                          Amount(
                            share.amount,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    color: c.background,
                    child: Row(
                      spacing: 8,
                      children: [
                        PcIcon(PcIcons.link, size: 16, color: c.textSecondary),
                        Expanded(
                          child: Text(
                            l10n.reviewOneBankLine,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        Amount(
                          t.amount,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              spacing: 8,
              children: [
                outlined(
                  l10n.reviewEditSplit,
                  () => handlers.split(line),
                  icon: PcIcons.split,
                ),
                outlined(
                  l10n.commonRemove,
                  () => handlers.unsplit(line),
                  grow: false,
                ),
              ],
            ),
          ],
        ),
      if (canPick)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            CapsLabel(l10n.commonCategory),
            Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line),
                borderRadius: BorderRadius.circular(m.radius),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: categoryList,
                ),
              ),
            ),
            if (line.splittable)
              ToolButton(
                label: l10n.reviewSplitAmount,
                icon: PcIcons.split,
                padding: 12,
                onTap: () => handlers.split(line),
              ),
            if (t.payee.isNotEmpty)
              RuleToggle(
                text: l10n.reviewRule(line.payee),
                on: handlers.ruleOn(line),
                onTap: () => handlers.toggleRule(line),
              ),
          ],
        ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          CapsLabel(l10n.reviewPrevious),
          for (final p in previous)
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
                      shortDate(p.date!),
                      style: TextStyle(fontSize: 13, color: c.textTertiary),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      names[p.categoryId] ??
                          splitCategoryLabel(p) ??
                          (p.inflow
                              ? l10n.registerInflow
                              : l10n.commonNoCategory),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Amount(p.amount, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          if (previous.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.reviewFirstOne,
                style: TextStyle(fontSize: 13, color: c.textTertiary),
              ),
            ),
        ],
      ),
    ];

    return Semantics(
      label: l10n.reviewSelected,
      container: true,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(left: BorderSide(color: c.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: children.length,
                separatorBuilder: (_, _) => const SizedBox(height: 18),
                itemBuilder: (_, i) => children[i],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: LineActions(
                line: line,
                handlers: handlers,
                phone: false,
                height: m.controlHeight + 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
