import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/preferences.dart';
import '../app/updates.dart';
import '../l10n/l10n.dart';
import '../theme/pecule_theme.dart';
import 'labels.dart';
import 'panel.dart';
import 'settings/settings_widgets.dart';
import 'widgets.dart';

/// Offers to install the build of [updateProvider].
Future<void> showUpdate(BuildContext context) =>
    showPanel(context, (_) => const _UpdatePanel());

enum _Step { offer, permission, downloading, confirming }

class _UpdatePanel extends ConsumerStatefulWidget {
  const _UpdatePanel();

  @override
  ConsumerState<_UpdatePanel> createState() => _UpdatePanelState();
}

class _UpdatePanelState extends ConsumerState<_UpdatePanel> {
  late final AppLifecycleListener _lifecycle;
  var _step = _Step.offer;
  UpdateProblem? _problem;
  var _received = 0;

  /// The attempt under way; null once it is over, or left.
  UpdateInstall? _attempt;

  /// What waits for the app to be in front again.
  Completer<void>? _front;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _comeBack);
    _setOffered(ref.read(updateProvider)?.build);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _attempt?.cancel();
    _attempt = null;
    super.dispose();
  }

  Future<void> _setOffered(int? build) => ref
      .read(preferencesProvider.notifier)
      .set('update_offered', build?.toString());

  void _comeBack() {
    _front?.complete();
    _front = null;
    if (_step != _Step.permission) return;
    _setOffered(ref.read(updateProvider)?.build);
    _install();
  }

  Future<void> _openSettings() async {
    // Android 11 ends the app as it gives the permission: the panel then has
    // to come up again on its own.
    await _setOffered(null);
    await ref.read(updatesProvider).openSettings();
  }

  void _cancel() {
    _attempt?.cancel();
    setState(() {
      _attempt = null;
      _step = _Step.offer;
    });
  }

  Future<void> _install() async {
    final updates = ref.read(updatesProvider);
    final allowed = await updates.allowed();
    if (!mounted || _attempt != null) return;
    if (!allowed) {
      setState(() => _step = _Step.permission);
      return;
    }
    final attempt = _attempt = UpdateInstall(ref.read(updateFetchProvider));
    bool left() => _attempt != attempt;
    setState(() {
      _step = _Step.downloading;
      _received = 0;
      _problem = null;
    });
    try {
      // The APK may have been replaced since the last check.
      await updates.check();
      if (left()) return;
      final release = ref.read(updateProvider);
      if (release == null) return _cancel();
      await _setOffered(release.build);
      await attempt.prepare(
        release,
        onReceived: (count) {
          if (!left()) setState(() => _received = count);
        },
      );
      if (left()) return;
      setState(() => _step = _Step.confirming);
      // Android lets no app open a window from behind the others.
      if (WidgetsBinding.instance.lifecycleState
          case AppLifecycleState.hidden || AppLifecycleState.paused) {
        await (_front = Completer()).future;
        if (left()) return;
      }
      await attempt.commit();
    } on UpdateException catch (e) {
      if (left()) return;
      setState(() {
        _attempt = null;
        _step = _Step.offer;
        _problem = e.problem;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final release = ref.watch(updateProvider);
    final problem = _problem;
    final text = switch (_step) {
      _ when release == null => l10n.updateNone,
      _Step.offer when problem != null => switch (problem) {
        UpdateProblem.unreachable => l10n.updateUnreachable,
        UpdateProblem.damaged => l10n.updateDamaged,
        UpdateProblem.cancelled => l10n.updateCancelled,
        UpdateProblem.conflict => l10n.updateConflict,
        UpdateProblem.refused => l10n.updateRefused,
      },
      _Step.offer => l10n.updateOffer(release.version, fileSize(release.size)),
      _Step.permission => l10n.updatePermission,
      _Step.downloading => l10n.updateDownloading(
        fileSize(_received),
        fileSize(release.size),
      ),
      _Step.confirming => l10n.updateConfirm,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.updateTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Semantics(
            // Not read out at every chunk received.
            liveRegion: _step != _Step.downloading,
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: c.textSecondary,
              ),
            ),
          ),
        ),
        if (release != null && _step == _Step.downloading)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Meter(
              percent: 100 * _received ~/ release.size,
              color: c.accent,
              height: 8,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: switch (_step) {
              _ when release == null => [
                RowButton(
                  label: l10n.commonClose,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
              _Step.offer || _Step.permission => [
                RowButton(
                  label: l10n.commonLater,
                  onTap: () => Navigator.of(context).pop(),
                ),
                if (_step == _Step.permission)
                  RowButton(
                    label: l10n.updateOpenSettings,
                    tone: ButtonTone.accent,
                    onTap: _openSettings,
                  )
                else
                  RowButton(
                    label: problem == null
                        ? l10n.updateInstall
                        : l10n.commonRetry,
                    tone: ButtonTone.accent,
                    onTap: _install,
                  ),
              ],
              _Step.downloading || _Step.confirming => [
                RowButton(label: l10n.commonCancel, onTap: _cancel),
              ],
            },
          ),
        ),
      ],
    );
  }
}

enum _Check { running, done, failed }

/// Whether there is a newer build, in the settings: looks for one, then
/// installs it.
class UpdateRow extends ConsumerStatefulWidget {
  const UpdateRow({super.key});

  @override
  ConsumerState<UpdateRow> createState() => _UpdateRowState();
}

class _UpdateRowState extends ConsumerState<UpdateRow> {
  _Check? _check;

  Future<void> _look() async {
    setState(() => _check = _Check.running);
    var outcome = _Check.done;
    try {
      await ref.read(updatesProvider).check();
    } on UpdateException {
      outcome = _Check.failed;
    }
    if (mounted) setState(() => _check = outcome);
  }

  @override
  Widget build(BuildContext context) {
    final release = ref.watch(updateProvider);
    return SettingRow(
      label: l10n.updateRow,
      description: release != null
          ? l10n.updateAvailable(release.version)
          : switch (_check) {
              null => null,
              _Check.running => l10n.updateChecking,
              _Check.done => l10n.updateNone,
              _Check.failed => l10n.updateCheckFailed,
            },
      trailing: release != null
          ? RowButton(
              label: l10n.updateInstall,
              tone: ButtonTone.accent,
              onTap: () => showUpdate(context),
            )
          : RowButton(
              label: l10n.updateCheck,
              onTap: _check == _Check.running ? null : _look,
            ),
    );
  }
}
