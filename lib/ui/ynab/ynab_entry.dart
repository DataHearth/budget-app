import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// The way into the takeover of a YNAB budget from another screen.
class YnabEntry extends StatelessWidget {
  const YnabEntry({
    super.key,
    required this.title,
    required this.text,
    required this.onTap,
  });

  /// Offered where a bank file is imported, one account at a time.
  YnabEntry.fromImport({super.key, required this.onTap})
    : title = l10n.ynabFromImport,
      text = l10n.ynabFromImportText;

  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Tappable(
      onTap: onTap,
      radius: m.radiusLarge,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(m.radiusLarge),
        ),
        child: Row(
          spacing: 12,
          children: [
            PcIcon(PcIcons.download, color: c.accentText),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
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
