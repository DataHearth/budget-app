import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../import/bank_sync.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../settings/settings_widgets.dart';
import 'bank_widgets.dart';

/// Asks how often to sync [connection], when no preset suits.
Future<void> showBankFrequency(
  BuildContext context,
  BankConnectionRow connection,
) => showPanel(context, (_) => _FrequencyPanel(connection: connection));

class _FrequencyPanel extends ConsumerStatefulWidget {
  const _FrequencyPanel({required this.connection});

  final BankConnectionRow connection;

  @override
  ConsumerState<_FrequencyPanel> createState() => _FrequencyPanelState();
}

class _FrequencyPanelState extends ConsumerState<_FrequencyPanel> {
  late final TextEditingController _count;
  late BankUnit _unit;
  var _invalid = false;

  @override
  void initState() {
    super.initState();
    final held = frequencyOf(widget.connection.frequency);
    final start = held == BankFrequency.manual ? BankFrequency.every6h : held;
    _count = TextEditingController(text: '${start.count}');
    _unit = start.unit;
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  /// Null when what is typed cannot be followed.
  BankFrequency? get _typed {
    final count = int.tryParse(_count.text.trim());
    if (count == null) return null;
    final frequency = BankFrequency.every(count, _unit);
    return frequency.valid ? frequency : null;
  }

  Future<void> _save() async {
    final frequency = _typed;
    if (frequency == null) {
      setState(() => _invalid = true);
      return;
    }
    final repo = await ref.read(repositoryProvider.future);
    await repo.setBankFrequency(widget.connection, frequency);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final interval = _typed?.interval;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(
          title: l10n.bankFrequencyGroup,
          subtitle: l10n.bankFrequencyOpen,
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                LabeledField(
                  label: l10n.bankFrequencyCount,
                  controller: _count,
                  keyboard: TextInputType.number,
                  autofocus: true,
                  error: _invalid ? l10n.bankFrequencyInvalid : null,
                  onChanged: (_) => setState(() => _invalid = false),
                  onSubmitted: (_) => _save(),
                ),
                Segments<BankUnit>(
                  label: l10n.bankFrequencyUnit,
                  options: [
                    for (final unit in BankUnit.values)
                      (unit, BankLabels.unit(unit)),
                  ],
                  selected: _unit,
                  fill: true,
                  onPick: (unit) => setState(() {
                    _unit = unit;
                    _invalid = false;
                  }),
                ),
                if (interval != null && interval < bankSafeInterval)
                  BankNote(
                    l10n.bankFrequencyLimit,
                    icon: PcIcons.info,
                    fg: c.warn,
                    bg: c.warnBackground,
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: PrimaryButton(label: l10n.commonSave, onTap: _save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
