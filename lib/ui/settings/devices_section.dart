import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device_sync.dart';
import '../../app/preferences.dart';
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
    if (name != null && mounted) widget.onDone(SyncLabels.joined(name));
  }

  Future<void> _remove(DeviceStatus device, {required bool others}) async {
    final sure = await askPanel(
      context,
      title: SyncLabels.removeTitle(SyncLabels.name(device.info)),
      text: SyncLabels.removeText(others: others),
      confirm: SyncLabels.removeConfirm,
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
          title: SyncLabels.thisDevice,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: SavedField(
                key: ValueKey(_renames),
                label: SyncLabels.deviceName,
                value: sync.self?.name ?? '',
                allowEmpty: true,
                onSave: _rename,
              ),
            ),
            ToggleRow(
              label: SyncLabels.visible,
              description: SyncLabels.visibleDesc,
              value: prefs.syncVisible,
              onChanged: _sync.setVisible,
            ),
          ],
        ),
        SettingsBlock(
          title: SyncLabels.paired,
          note: SyncLabels.pairedNote,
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
                  label: SyncLabels.remove,
                  semanticLabel: SyncLabels.removeDevice(
                    SyncLabels.name(device.info),
                  ),
                  tone: ButtonTone.danger,
                  onTap: () => _remove(device, others: devices.length > 1),
                ),
              ),
            SettingRow(
              label: SyncLabels.add,
              description: SyncLabels.addDesc,
              trailing: RowButton(
                label: SyncLabels.addCta,
                semanticLabel: SyncLabels.add,
                tone: ButtonTone.accent,
                onTap: _add,
              ),
            ),
          ],
        ),
        SettingsBlock(
          title: Prefs.sync,
          children: [
            SettingRow(
              label: Prefs.syncState,
              description: _stateText(sync, now),
              warning: devices.isEmpty || sync.running
                  ? null
                  : switch (sync.problem) {
                      SyncProblem.cannotListen => SyncLabels.cannotListen,
                      SyncProblem.unreachable
                          when sync.standing == SyncStanding.away =>
                        SyncLabels.nobody,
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
              label: SyncLabels.syncNow,
              description: SyncLabels.syncNowDesc,
              trailing: RowButton(
                label: sync.running ? SyncLabels.syncing : SyncLabels.syncCta,
                onTap: devices.isEmpty || sync.running
                    ? null
                    : () => unawaited(_sync.syncNow()),
              ),
            ),
            ToggleRow(
              label: SyncLabels.auto,
              description: SyncLabels.autoDesc,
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
    if (device.syncing) return SyncLabels.exchanging;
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
      if (device.waiting > 0) SyncLabels.toSend(device.waiting),
    ].join(' · ');
  }

  String _stateText(DeviceSyncState sync, DateTime now) {
    // The same changes can wait for several devices.
    final waiting = [
      for (final device in sync.devices)
        if (!device.inReach) device.waiting,
    ].fold(0, max);
    final text = switch (sync.standing) {
      SyncStanding.alone => SyncLabels.stateAlone,
      SyncStanding.running => SyncLabels.stateRunning,
      SyncStanding.failing => SyncLabels.stateFailing,
      SyncStanding.away when sync.devices.any((d) => d.inSight) =>
        SyncLabels.stateSilent,
      SyncStanding.away => SyncLabels.stateAway,
      SyncStanding.elsewhere => SyncLabels.stateElsewhere,
      SyncStanding.behind => SyncLabels.stateBehind,
      SyncStanding.upToDate => SyncLabels.stateUpToDate(
        _ago(sync.lastSync, now),
      ),
    };
    return waiting == 0 || sync.running
        ? text
        : '$text ${SyncLabels.waitingAway(waiting)}';
  }
}
