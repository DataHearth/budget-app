import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/budgets.dart';
import '../../app/device_sync.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../panel.dart';
import '../settings/settings_widgets.dart';

/// Opens what can be done with the budget [id], open or not.
Future<void> showBudgetManager(
  BuildContext context, {
  required String id,
  required String name,
}) => showPanel(context, (_) => _ManageBudget(id: id, name: name));

/// Asks for the name of a budget before erasing it. True to go on. [paired]
/// with other devices, which this one does not erase.
Future<bool> confirmBudgetDeletion(
  BuildContext context, {
  required String name,
  required bool paired,
}) async =>
    await showPanel<bool>(
      context,
      (_) => _DeleteBudget(name: name, paired: paired),
    ) ??
    false;

class _ManageBudget extends ConsumerStatefulWidget {
  const _ManageBudget({required this.id, required this.name});

  final String id;

  /// As the list shows it.
  final String name;

  @override
  ConsumerState<_ManageBudget> createState() => _ManageBudgetState();
}

class _ManageBudgetState extends ConsumerState<_ManageBudget> {
  late final _name = TextEditingController(
    text: widget.name == l10n.settingsUntitled ? '' : widget.name,
  );
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    if (_busy) return;
    setState(() => _busy = true);
    final done = await ref.read(budgetsProvider).rename(widget.id, _name.text);
    if (!mounted) return;
    if (done) return Navigator.of(context).pop();
    setState(() {
      _busy = false;
      _error = l10n.budgetsRenameFailed;
    });
  }

  Future<void> _delete() async {
    final budgets = ref.read(budgetsProvider);
    final open = budgets.open?.id == widget.id;
    final bool paired;
    if (open) {
      paired = ref.read(deviceSyncProvider).devices.isNotEmpty;
    } else {
      final all = await ref.read(deviceBudgetsProvider.future);
      paired = all.any((b) => b.id == widget.id && b.peers.isNotEmpty);
    }
    if (!mounted) return;
    final sure = await confirmBudgetDeletion(
      context,
      name: widget.name,
      paired: paired,
    );
    if (!sure || !mounted) return;
    // The screens of the budget open go with it, this one included.
    if (open) return budgets.delete();
    setState(() => _busy = true);
    await budgets.deleteClosed(widget.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PanelHeader(title: widget.name),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              LabeledField(
                label: l10n.commonBudgetName,
                controller: _name,
                hint: l10n.settingsNameHint,
                error: _error,
                onSubmitted: (_) => _rename(),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  RowButton(
                    label: l10n.settingsDeleteBudgetCta,
                    tone: ButtonTone.danger,
                    onTap: _busy ? null : _delete,
                  ),
                  RowButton(
                    label: l10n.commonSave,
                    tone: ButtonTone.accent,
                    onTap: _busy ? null : _rename,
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

class _DeleteBudget extends StatefulWidget {
  const _DeleteBudget({required this.name, required this.paired});

  final String name;

  /// With other devices, which this one does not erase.
  final bool paired;

  @override
  State<_DeleteBudget> createState() => _DeleteBudgetState();
}

class _DeleteBudgetState extends State<_DeleteBudget> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ready = _typed.text.trim() == widget.name;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.settingsDeleteTitle(widget.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  widget.paired
                      ? '${l10n.settingsDeleteBudgetText} ${l10n.settingsDeleteBudgetDevices}'
                      : l10n.settingsDeleteBudgetText,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
                LabeledField(
                  label: l10n.settingsDeleteBudgetField,
                  controller: _typed,
                  hint: widget.name,
                  onChanged: (_) => setState(() {}),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    RowButton(
                      label: l10n.commonCancel,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    RowButton(
                      label: l10n.settingsDeleteBudgetConfirm,
                      tone: ButtonTone.dangerFill,
                      onTap: ready
                          ? () => Navigator.of(context).pop(true)
                          : null,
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
}
