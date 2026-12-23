import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device_sync.dart';
import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../labels.dart';

/// Where this device stands with the others, in the few words shown under
/// the name of the budget. Given the time it is [now], it also says how long
/// ago they last synced.
String syncLine(DeviceSyncState sync, {DateTime? now}) {
  final last = sync.lastSync;
  return switch (sync.standing) {
    SyncStanding.alone => l10n.settingsOnlyHere,
    SyncStanding.running => l10n.syncRunning,
    SyncStanding.failing => l10n.syncFailing,
    SyncStanding.away => l10n.syncAway,
    SyncStanding.elsewhere => l10n.syncElsewhere,
    SyncStanding.behind => l10n.syncBehind,
    SyncStanding.upToDate => SyncLabels.upToDate(
      now == null || last == null ? null : BankLabels.ago(last, now),
    ),
  };
}

/// [syncLine] for the sidebar, which cuts what is longer.
String sidebarSyncLine(DeviceSyncState sync) => switch (sync.standing) {
  SyncStanding.alone => l10n.syncOnlyHere,
  SyncStanding.away => l10n.syncFar,
  SyncStanding.elsewhere => l10n.syncOtherOpen,
  _ => syncLine(sync),
};

/// Foreground and background of a state of the devices.
(Color, Color) standingColors(PeculeColors c, SyncStanding standing) =>
    switch (standing) {
      SyncStanding.alone ||
      SyncStanding.elsewhere => (c.textTertiary, c.surfaceMuted),
      SyncStanding.running => (c.info, c.infoBackground),
      SyncStanding.upToDate => (c.ok, c.okBackground),
      SyncStanding.failing ||
      SyncStanding.away ||
      SyncStanding.behind => (c.warn, c.warnBackground),
    };

/// Builds with the time it is, again every minute: « il y a 2 min » would
/// otherwise stay until something else changes.
class EveryMinute extends ConsumerStatefulWidget {
  const EveryMinute({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  ConsumerState<EveryMinute> createState() => _EveryMinuteState();
}

class _EveryMinuteState extends ConsumerState<EveryMinute> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, ref.read(clockProvider)());
}
