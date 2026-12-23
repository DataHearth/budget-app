import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/budgets.dart';
import '../../app/device_sync.dart';
import '../../app/preferences.dart';
import '../../l10n/l10n.dart';
import '../../sync/problem.dart';
import '../../theme/pecule_theme.dart';
import '../labels.dart';
import '../sync/pair_panel.dart';
import '../sync/sync_line.dart';
import 'settings_widgets.dart';

/// This device, the ones it is paired with, and how they sync.
class DevicesSection extends ConsumerStatefulWidget {
  const DevicesSection({super.key, required this.onDone});

  /// Told in a few words what was just done.
  final ValueChanged<String> onDone;

  @override
  ConsumerState<DevicesSection> createState() => _DevicesSectionState();
}

class _DevicesSectionState extends ConsumerState<DevicesSection> {
  /// Grows with every change of the name, to redraw its field: once emptied
  /// it shows the name of the system, which can be the one it showed before.
  var _renames = 0;

  DeviceSync get _sync => ref.read(deviceSyncProvider.notifier);

  Future<void> _rename(String name) async {
    await _sync.rename(name);
    if (mounted) setState(() => _renames++);
  }

  Future<void> _add() async {
    final name = await showPairing(context);
    if (name != null && mounted) widget.onDone(l10n.syncJoined(name));
  }

  Future<void> _remove(DeviceStatus device, {required bool others}) async {
    final sure = await askPanel(
      context,
      title: l10n.syncRemoveTitle(SyncLabels.name(device.info)),
      text: SyncLabels.removeText(others: others),
      confirm: l10n.syncRemoveConfirm,
      danger: true,
    );
    if (sure) await _sync.remove(device.info.id);
  }

  @override
  Widget build(BuildContext context) =>
      EveryMinute(builder: (context, now) => _build(context, now));

  Widget _build(BuildContext context, DateTime now) {
    final sync = ref.watch(deviceSyncProvider);
    final prefs = ref.watch(prefsProvider);
    final devices = sync.devices;
    final (tagFg, tagBg) = standingColors(context.colors, sync.standing);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        SettingsBlock(
          title: l10n.syncThisDevice,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: SavedField(
                key: ValueKey(_renames),
                label: l10n.syncDeviceName,
                value: sync.self?.name ?? '',
                allowEmpty: true,
                onSave: _rename,
              ),
            ),
            ToggleRow(
              label: l10n.syncVisible,
              description: l10n.syncVisibleDesc,
              value: prefs.syncVisible,
              onChanged: _sync.setVisible,
            ),
          ],
        ),
        SettingsBlock(
          title: l10n.commonPairedDevices,
          note: l10n.syncPairedNote,
          children: [
            for (final device in devices)
              SettingRow(
                label: SyncLabels.name(device.info),
                description: _deviceText(device, now),
                warning:
                    device.problem == null || device.elsewhere || device.syncing
                    ? null
                    : SyncLabels.exchangeProblem(device.problem!),
                trailing: RowButton(
                  label: l10n.commonRemove,
                  semanticLabel: l10n.onboardingRemoveGroup(
                    SyncLabels.name(device.info),
                  ),
                  tone: ButtonTone.danger,
                  onTap: () => _remove(device, others: devices.length > 1),
                ),
              ),
            SettingRow(
              label: l10n.syncAdd,
              description: l10n.syncAddDesc,
              trailing: RowButton(
                label: l10n.commonAdd,
                semanticLabel: l10n.syncAdd,
                tone: ButtonTone.accent,
                onTap: _add,
              ),
            ),
            SettingRow(
              label: l10n.syncJoin,
              description: l10n.syncJoinDesc,
              trailing: RowButton(
                label: l10n.syncJoinHere,
                semanticLabel: l10n.syncJoin,
                onTap: () =>
                    unawaited(ref.read(budgetsProvider).create(joining: true)),
              ),
            ),
          ],
        ),
        SettingsBlock(
          title: l10n.settingsSync,
          children: [
            SettingRow(
              label: l10n.commonStatus,
              description: _stateText(sync, now),
              warning: devices.isEmpty || sync.running
                  ? null
                  : switch (sync.problem) {
                      SyncProblem.cannotListen => l10n.syncCannotListen,
                      SyncProblem.unreachable
                          when sync.standing == SyncStanding.away =>
                        l10n.syncNobody,
                      _ => null,
                    },
              trailing: Semantics(
                liveRegion: true,
                child: ToneTag(
                  SyncLabels.state(sync.standing),
                  fg: tagFg,
                  bg: tagBg,
                ),
              ),
            ),
            SettingRow(
              label: l10n.syncSyncNow,
              description: l10n.syncSyncNowDesc,
              trailing: RowButton(
                label: sync.running ? l10n.syncSyncing : l10n.commonSync,
                onTap: devices.isEmpty || sync.running
                    ? null
                    : () => unawaited(_sync.syncNow()),
              ),
            ),
            ToggleRow(
              label: l10n.syncAuto,
              description: l10n.syncAutoDesc,
              value: prefs.syncAuto,
              onChanged: _sync.setAuto,
            ),
          ],
        ),
      ],
    );
  }

  String? _ago(DateTime? at, DateTime now) =>
      at == null ? null : BankLabels.ago(at, now);

  String _deviceText(DeviceStatus device, DateTime now) {
    if (device.syncing) return l10n.syncExchanging;
    final ago = _ago(device.lastSync, now);
    return [
      if (device.elsewhere)
        SyncLabels.otherBudget(ago)
      else if (!device.inSight)
        SyncLabels.far(ago)
      else if (device.inReach)
        SyncLabels.near(ago)
      else
        SyncLabels.silent(ago),
      if (device.waiting > 0) l10n.syncToSend(device.waiting),
    ].join(' · ');
  }

  String _stateText(DeviceSyncState sync, DateTime now) {
    // The same changes can wait for several devices.
    final waiting = [
      for (final device in sync.devices)
        if (!device.inReach) device.waiting,
    ].fold(0, max);
    final text = switch (sync.standing) {
      SyncStanding.alone => l10n.syncStateAlone,
      SyncStanding.running => l10n.syncStateRunning,
      SyncStanding.failing => l10n.syncStateFailing,
      SyncStanding.away when sync.devices.any((d) => d.inSight) =>
        l10n.syncStateSilent,
      SyncStanding.away => l10n.syncStateAway,
      SyncStanding.elsewhere => l10n.syncStateElsewhere,
      SyncStanding.behind => l10n.syncStateBehind,
      SyncStanding.upToDate => SyncLabels.stateUpToDate(
        _ago(sync.lastSync, now),
      ),
    };
    return waiting == 0 || sync.running
        ? text
        : '$text ${l10n.syncWaitingAway(waiting)}';
  }
}
