import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../panel.dart';
import '../settings/settings_widgets.dart';

/// Says that this device lacks the key that [banks] are reached with. True to
/// fill it in now.
Future<bool> showMissingBankKey(
  BuildContext context,
  List<String> banks,
) async =>
    await showPanel<bool>(context, (_) => _MissingKey(banks: banks)) ?? false;

class _MissingKey extends StatelessWidget {
  const _MissingKey({required this.banks});

  final List<String> banks;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PanelHeader(title: l10n.bankKeyMissingTitle),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                l10n.bankKeyMissingText(banks.join(', ')),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: context.colors.textSecondary,
                ),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  RowButton(
                    label: l10n.commonLater,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                  RowButton(
                    label: l10n.bankKeyAdd,
                    tone: ButtonTone.accent,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
