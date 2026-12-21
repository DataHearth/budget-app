import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import 'assign_sheet.dart';
import 'move_sheet.dart';
import '../labels.dart';

/// What can be done with the money of a category. Covering comes first when
/// the category is overspent.
class CategoryActions extends StatelessWidget {
  const CategoryActions(this.line, {super.key, this.inline = false});

  final CategoryBudget line;

  /// In a bar: each button as wide as its label, with its icon.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final id = line.category.id;
    final over = line.available < 0;
    if (inline) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (over)
            _Action(
              label: BudgetLabels.cover,
              icon: PcIcons.shield,
              background: c.bad,
              foreground: c.surface,
              padding: 14,
              onTap: () => showCover(context, categoryId: id),
            ),
          _Action(
            label: BudgetLabels.assign,
            icon: PcIcons.plus,
            background: over ? null : c.accent,
            foreground: over ? c.text : c.onAccent,
            padding: 14,
            onTap: () => showAssign(context, categoryId: id),
          ),
          _Action(
            label: BudgetLabels.move,
            icon: PcIcons.swap,
            foreground: c.text,
            padding: 14,
            onTap: () => showMove(context, categoryId: id),
          ),
        ],
      );
    }
    // Three buttons with their icons do not fit the inspector of the wide
    // layout; the labels alone do.
    return LayoutBuilder(
      builder: (context, constraints) {
        final icons = !over || constraints.maxWidth >= 330;
        return Row(
          spacing: 8,
          children: [
            if (over)
              Expanded(
                child: _Action(
                  label: BudgetLabels.cover,
                  icon: icons ? PcIcons.shield : null,
                  background: c.bad,
                  foreground: c.surface,
                  onTap: () => showCover(context, categoryId: id),
                ),
              ),
            Expanded(
              child: _Action(
                label: BudgetLabels.assign,
                icon: icons ? PcIcons.plus : null,
                background: over ? null : c.accent,
                foreground: over ? c.text : c.onAccent,
                onTap: () => showAssign(context, categoryId: id),
              ),
            ),
            Expanded(
              child: _Action(
                label: BudgetLabels.move,
                icon: icons ? PcIcons.swap : null,
                foreground: c.text,
                onTap: () => showMove(context, categoryId: id),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.onTap,
    this.background,
    this.padding = 8,
  });

  final double padding;

  final String label;
  final String? icon;
  final Color foreground;

  /// Null draws an outlined button.
  final Color? background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final radius = BorderRadius.circular(m.radius);
    return Semantics(
      button: true,
      child: Material(
        color: background ?? c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: background == null
              ? BorderSide(color: c.line)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight + 4),
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                if (icon != null) PcIcon(icon!, size: 16, color: foreground),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
