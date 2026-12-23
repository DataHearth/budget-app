import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../budget/split.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../accounts/account_widgets.dart';
import '../accounts/register_rows.dart' show CheckCell;
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../widgets.dart';
import 'review_lines.dart';

/// What the cards, rows and pane of the review do with a line.
class ReviewHandlers {
  const ReviewHandlers({
    required this.primary,
    required this.second,
    required this.reject,
    required this.choose,
    required this.split,
    required this.unsplit,
    required this.pick,
    required this.ruleOn,
    required this.toggleRule,
  });

  /// Merges a duplicate, approves a line that is ready, or asks for its
  /// category.
  final ValueChanged<ReviewLine> primary;

  /// Keeps both sides of a duplicate, or opens the line in the form.
  final ValueChanged<ReviewLine> second;
  final ValueChanged<ReviewLine> reject;

  /// Opens the chooser of categories, or the split of a split line.
  final ValueChanged<ReviewLine> choose;
  final ValueChanged<ReviewLine> split;
  final ValueChanged<ReviewLine> unsplit;

  /// Files the line under a category; null for income to assign.
  final void Function(ReviewLine line, CategoryRow? category) pick;
  final bool Function(ReviewLine line) ruleOn;
  final ValueChanged<ReviewLine> toggleRule;
}

String primaryLabel(ReviewLine line) => line.duplicate
    ? ReviewLabels.merge
    : line.ready
    ? ReviewLabels.approve
    : ReviewLabels.categorize;

String secondLabel(ReviewLine line, {required bool phone}) => line.duplicate
    ? (phone ? ReviewLabels.keepAll : ReviewLabels.keepBoth)
    : ReviewLabels.change;

/// `Compte courant · 15 déc.`.
String lineMeta(ReviewLine line) => [
  ?line.account?.name,
  if (line.t.date != null) shortDate(line.t.date!),
].join(' · ');

/// The colours of a line's state: a duplicate, ready, or still to file.
(Color, Color) lineTone(PeculeColors c, ReviewLine line) => line.duplicate
    ? (c.info, c.infoBackground)
    : line.ready
    ? (c.ok, c.okBackground)
    : (c.warn, c.warnBackground);

String lineStatus(ReviewLine line) => line.duplicate
    ? ReviewLabels.duplicate
    : line.ready
    ? ReviewLabels.ready
    : ReviewLabels.toFile;

/// `Prête`, `À classer` or `Doublon`, on its tint.
class StatusTag extends StatelessWidget {
  const StatusTag(this.line, {super.key});

  final ReviewLine line;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = lineTone(context.colors, line);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        lineStatus(line),
        maxLines: 1,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// The category a line gets and why, tinted by its state. On a phone it
/// carries the link that changes it.
class SuggestionBlock extends StatelessWidget {
  const SuggestionBlock({
    super.key,
    required this.line,
    required this.data,
    required this.phone,
    this.onChange,
  });

  final ReviewLine line;
  final BudgetData data;
  final bool phone;
  final VoidCallback? onChange;

  String _reason() {
    final names = {for (final c in data.categories) c.id: c.name};
    return switch (line.reason) {
      ReviewReason.duplicate => ReviewLabels.reasonDuplicate(
        line.entered!.date!,
      ),
      ReviewReason.split =>
        phone
            ? [
                for (final s in line.t.splitShares)
                  '${names[s.categoryId] ?? '—'} '
                      '${formatCents(s.amount.abs())}',
              ].join(' · ')
            : ReviewLabels.reasonSplitWide,
      ReviewReason.rule => ReviewLabels.reasonRule,
      ReviewReason.scheduled => ReviewLabels.reasonScheduled,
      ReviewReason.chosen => ReviewLabels.reasonChosen,
      ReviewReason.missing => ReviewLabels.reasonMissing,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plain = line.ready;
    final (tint, tintBg) = lineTone(c, line);
    final fg = plain ? c.text : tint;
    final icon = switch (line.reason) {
      ReviewReason.duplicate => PcIcons.link,
      ReviewReason.split => PcIcons.split,
      ReviewReason.missing => PcIcons.warn,
      ReviewReason.scheduled => PcIcons.repeat,
      _ => PcIcons.tag,
    };
    final reason = _reason();
    return Container(
      constraints: BoxConstraints(minHeight: phone ? 52 : 0),
      padding: phone
          ? const EdgeInsets.fromLTRB(12, 4, 8, 4)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: plain ? c.background : tintBg,
        borderRadius: BorderRadius.circular(context.metrics.radius),
      ),
      child: Row(
        spacing: 10,
        children: [
          PcIcon(icon, size: 16, color: fg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 1,
              children: [
                Text(
                  line.category ?? ReviewLabels.chooseCategory,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (line.split)
                  Amount.text(
                    reason,
                    wrap: true,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  )
                else
                  Text(
                    reason,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
              ],
            ),
          ),
          if (onChange != null && !line.duplicate)
            Tappable(
              onTap: onChange,
              semanticLabel:
                  '${ReviewLabels.change} ${line.category ?? ReviewLabels.chooseCategory}',
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                child: ExcludeSemantics(
                  child: Text(
                    ReviewLabels.change,
                    style: TextStyle(
                      fontSize: 13.5,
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
}

/// The outlined square that rejects a line.
class TrashButton extends StatelessWidget {
  const TrashButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.size,
  });

  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(context.metrics.radius);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: c.line),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: SizedBox.square(
              dimension: size,
              child: Center(child: PcIcon(PcIcons.trash, color: c.bad)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The three actions of a line: its primary one, the other, and reject.
class LineActions extends StatelessWidget {
  const LineActions({
    super.key,
    required this.line,
    required this.handlers,
    required this.phone,
    required this.height,
  });

  final ReviewLine line;
  final ReviewHandlers handlers;
  final bool phone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final primary = primaryLabel(line);
    final second = secondLabel(line, phone: phone);
    final size = phone ? 14.5 : 13.5;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: ToolButton(
            label: primary,
            semanticLabel: '$primary ${line.payee}',
            kind: ToolKind.primary,
            height: height,
            padding: 8,
            fontSize: size,
            onTap: () => handlers.primary(line),
          ),
        ),
        Expanded(
          child: ToolButton(
            label: second,
            semanticLabel: '$second ${line.payee}',
            height: height,
            padding: 8,
            fontSize: size,
            onTap: () => handlers.second(line),
          ),
        ),
        TrashButton(
          label: ReviewLabels.reject(line.payee),
          size: height,
          onTap: () => handlers.reject(line),
        ),
      ],
    );
  }
}

/// A bank line on a phone: everything about it, and what to do with it.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.line,
    required this.data,
    required this.handlers,
  });

  final ReviewLine line;
  final BudgetData data;
  final ReviewHandlers handlers;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  line.payee,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Amount(
                t.amount,
                plus: true,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: t.amount > 0 ? c.ok : c.text,
                ),
              ),
            ],
          ),
          if (labelBeside(t.bankLabel, line.payee))
            BankLabelText(t.bankLabel, size: 11.5),
          Text(
            lineMeta(line),
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
          SuggestionBlock(
            line: line,
            data: data,
            phone: true,
            onChange: () => handlers.choose(line),
          ),
          LineActions(line: line, handlers: handlers, phone: true, height: 44),
        ],
      ),
    );
  }
}

/// The label of a line as the bank wrote it, in the mono face.
class BankLabelText extends StatelessWidget {
  const BankLabelText(this.text, {super.key, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: peculeMonoFontFamily,
      fontSize: size,
      color: context.colors.textTertiary,
    ),
  );
}

/// A bank line in the touch list of a tablet: selecting it opens it beside.
class ReviewListRow extends StatelessWidget {
  const ReviewListRow({
    super.key,
    required this.line,
    required this.first,
    required this.selected,
    required this.onSelect,
  });

  final ReviewLine line;
  final bool first;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = line.t;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? c.accentSoft : Colors.transparent,
        child: InkWell(
          onTap: onSelect,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: first ? null : Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        line.payee,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (labelBeside(t.bankLabel, line.payee))
                        BankLabelText(t.bankLabel, size: 11.5),
                      Text(
                        [
                          lineMeta(line),
                          line.category ?? ReviewLabels.chooseCategory,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 6,
                  children: [
                    Amount(
                      t.amount,
                      plus: true,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: t.amount > 0 ? c.ok : c.text,
                      ),
                    ),
                    StatusTag(line),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The share of the width each column of the desktop table takes.
const _columns = [5, 10, 33, 25, 14, 13];

/// A line of the desktop table, or its head, on the columns of the mock-up.
class _TableLine extends StatelessWidget {
  const _TableLine({required this.cells, this.color});

  final List<Widget> cells;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Align(
                  alignment: i == 4
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: cell,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The bank lines on a desktop, in a table whose lines can be ticked.
class ReviewTable extends StatelessWidget {
  const ReviewTable({
    super.key,
    required this.lines,
    required this.selected,
    required this.checked,
    required this.handlers,
    required this.onSelect,
    required this.onCheck,
    required this.onCheckAll,
    required this.faded,
  });

  final List<ReviewLine> lines;
  final String? selected;
  final Set<String> checked;
  final ReviewHandlers handlers;
  final ValueChanged<String> onSelect;
  final void Function(String id, bool on) onCheck;
  final ValueChanged<bool> onCheckAll;

  /// Wraps a row that is leaving in its fade.
  final Widget Function(String id, Widget row) faded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget head(String text) => CapsLabel(text);
    Widget categoryCell(ReviewLine line) {
      final missing = line.category == null;
      final (String text, String? icon) = line.split
          ? (ReviewLabels.parts(line.t.splitShares.length), PcIcons.split)
          : (line.category ?? ReviewLabels.chooseCategory, null);
      return Tappable(
        onTap: () {
          onSelect(line.t.id);
          if (!line.duplicate) handlers.choose(line);
        },
        semanticLabel: line.split
            ? ReviewLabels.editSplitOf(line.payee)
            : ReviewLabels.categoryOf(line.payee),
        child: Container(
          constraints: BoxConstraints(
            minHeight: context.metrics.controlHeight - 6,
          ),
          padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(6),
          ),
          child: ExcludeSemantics(
            child: Row(
              spacing: 4,
              children: [
                if (icon != null) PcIcon(icon, size: 16, color: c.textTertiary),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: missing ? c.warn : c.text,
                    ),
                  ),
                ),
                if (!line.split)
                  PcIcon(PcIcons.chevD, size: 16, color: c.textTertiary),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TableLine(
          cells: [
            CheckCell(
              value: lines.isNotEmpty && checked.length == lines.length,
              label: RegisterLabels.selectAll,
              onChanged: onCheckAll,
            ),
            head(RegisterLabels.date),
            head(RegisterLabels.payee),
            head(RegisterLabels.category),
            head(RegisterLabels.amount),
            head(RegisterLabels.state),
          ],
        ),
        for (final line in lines)
          faded(
            line.t.id,
            Semantics(
              key: ValueKey(line.t.id),
              selected: line.t.id == selected,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => onSelect(line.t.id),
                  hoverColor: c.surfaceMuted.withValues(alpha: 0.6),
                  child: _TableLine(
                    color: line.t.id == selected ? c.accentSoft : null,
                    cells: [
                      CheckCell(
                        value: checked.contains(line.t.id),
                        label: RegisterLabels.select(line.payee),
                        onChanged: (on) => onCheck(line.t.id, on),
                      ),
                      Text(
                        line.t.date == null ? '' : shortDate(line.t.date!),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            line.payee,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (labelBeside(line.t.bankLabel, line.payee))
                            Text(
                              line.t.bankLabel,
                              style: TextStyle(
                                fontFamily: peculeMonoFontFamily,
                                fontSize: 11,
                                height: 1.3,
                                color: c.textTertiary,
                              ),
                            ),
                          if (line.account case final account?)
                            Text(
                              account.name,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.textTertiary,
                              ),
                            ),
                        ],
                      ),
                      categoryCell(line),
                      Amount(
                        line.t.amount,
                        plus: true,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: line.t.amount > 0 ? c.ok : c.text,
                        ),
                      ),
                      StatusTag(line),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The switch that makes the category of a line the rule of its payee.
class RuleToggle extends StatelessWidget {
  const RuleToggle({
    super.key,
    required this.text,
    required this.on,
    required this.onTap,
    this.fontSize = 13,
    this.padding = EdgeInsets.zero,
    this.minHeight = 44,
  });

  final String text;
  final bool on;
  final VoidCallback onTap;
  final double fontSize;
  final EdgeInsets padding;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      child: Tappable(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: padding,
          child: Row(
            spacing: 12,
            children: [
              SwitchTrack(on),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(fontSize: fontSize, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Ventiler… » at the top of the chooser of categories.
class SplitChoice extends StatelessWidget {
  const SplitChoice({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: PcIcon(PcIcons.split, color: c.accentText),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  const Text(
                    TxnLabels.splitOption,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    TxnLabels.splitHint,
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}
