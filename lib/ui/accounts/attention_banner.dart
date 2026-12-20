import 'package:material_ui/material_ui.dart';

import '../../budget/budget_math.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';

/// Says what accounts still ask of the user, and leads to it. Takes no room
/// when they ask nothing.
class AttentionBanner extends StatelessWidget {
  const AttentionBanner({
    super.key,
    required this.asked,
    required this.onShowReview,
    required this.onShowUncategorized,
  });

  final Attention asked;
  final VoidCallback onShowReview;
  final VoidCallback onShowUncategorized;

  @override
  Widget build(BuildContext context) {
    if (asked.toReview == 0 && asked.uncategorized == 0) {
      return const SizedBox.shrink();
    }
    final c = context.colors;
    final m = context.metrics;
    Widget row(String label, String hint, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: m.rowHeight),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: c.warn,
                    ),
                  ),
                  Text(hint, style: TextStyle(fontSize: 12.5, color: c.warn)),
                ],
              ),
            ),
            PcIcon(PcIcons.chevR, size: 16, color: c.warn),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: c.warnBackground,
        borderRadius: BorderRadius.circular(m.radiusLarge),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (asked.toReview > 0)
              row(
                reviewLines(asked.toReview),
                'Reçues de la banque, à vérifier',
                onShowReview,
              ),
            if (asked.uncategorized > 0)
              row(
                uncategorizedLabel(asked.uncategorized),
                'Afficher ces opérations',
                onShowUncategorized,
              ),
          ],
        ),
      ),
    );
  }
}
