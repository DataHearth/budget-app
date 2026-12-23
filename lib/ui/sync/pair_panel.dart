import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device_sync.dart';
import '../../app/preferences.dart';
import '../../sync/pairing.dart';
import '../../sync/problem.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../labels.dart';
import '../panel.dart';
import '../settings/settings_widgets.dart';
import '../widgets.dart';
import 'code_card.dart';
import 'qr_code.dart';

/// Shows this device to one that wants to join its budget, for as long as the
/// panel is open. Completes with the name of the device that was let in, if
/// one was: its first exchange goes on in the background.
Future<String?> showPairing(BuildContext context) =>
    showPanel<String>(context, (_) => const PairPanel());

class PairPanel extends ConsumerStatefulWidget {
  const PairPanel({super.key});

  @override
  ConsumerState<PairPanel> createState() => _PairPanelState();
}

class _PairPanelState extends ConsumerState<PairPanel>
    with WidgetsBindingObserver {
  late final DeviceSync _sync = ref.read(deviceSyncProvider.notifier);
  final _news = GlobalKey();

  /// What the user just answered, until that shows.
  PairingCompare? _answered;

  void _host() => _sync.host(this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Not during a build: it changes what other widgets show.
    scheduleMicrotask(_host);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scheduleMicrotask(() => _sync.stopHosting(this));
    super.dispose();
  }

  // The lock screen only covers what is under this panel: left open, it would
  // let anyone who picks the device up take the budget.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final leaving =
        state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (leaving && ref.read(prefsProvider).lockHash != null) _close();
  }

  void _close([String? name]) {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(name);
    }
  }

  void _onState(PairingState? before, PairingState? now) {
    switch (now) {
      case PairingAccepted(:final device) || PairingDone(:final device):
        _close(SyncLabels.name(device.info));
      case PairingCompare() || PairingWaiting(lastProblem: _?):
        // Under the QR code, a small screen would not show it.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final news = _news.currentContext;
          if (news == null) return;
          Scrollable.ensureVisible(
            news,
            alignment: 1,
            duration: const Duration(milliseconds: 240),
            curve: peculeCurve,
          );
        });
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PairingState?>(
      deviceSyncProvider.select((s) => s.hosting?.state),
      _onState,
    );
    final c = context.colors;
    final hosting = ref.watch(deviceSyncProvider.select((s) => s.hosting));
    final visible = ref.watch(prefsProvider.select((p) => p.syncVisible));
    final state = hosting?.state;
    final note = TextStyle(fontSize: 14, height: 1.5, color: c.textSecondary);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(title: SyncLabels.add),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                if (state case PairingFailed(:final problem)) ...[
                  WarnNote(SyncLabels.hostProblem(problem)),
                  PrimaryButton(label: SyncLabels.newCode, onTap: _host),
                ] else ...[
                  Text(SyncLabels.pairText, style: note),
                  if (!visible)
                    Text(
                      SyncLabels.hidden,
                      style: note.copyWith(fontSize: 13, color: c.textTertiary),
                    ),
                  ..._offer(hosting),
                  if (state is PairingCompare) _ask(context, state),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _offer(HostedPairing? hosting) {
    final addresses = hosting?.addresses;
    if (hosting == null || addresses == null) {
      return const [
        SizedBox(
          height: 196,
          child: Center(
            child: PendingLine(SyncLabels.preparing, centered: true),
          ),
        ),
      ];
    }
    final invite = hosting.invite;
    if (addresses.isEmpty || invite == null) {
      final closed = ref.watch(
        deviceSyncProvider.select((s) => s.problem == SyncProblem.cannotListen),
      );
      return [
        WarnNote(closed ? SyncLabels.cannotListen : SyncLabels.noNetwork),
        SecondaryButton(label: SyncLabels.retry, onTap: _host),
      ];
    }
    final state = hosting.state;
    return [
      _Offer(
        invite: invite,
        // A computer can hold many, most of them of no use to a phone.
        addresses: [for (final address in addresses.take(2)) '$address'],
        code: hosting.code,
      ),
      if (state case PairingWaiting(lastProblem: final problem?))
        WarnNote(
          '${SyncLabels.hostProblem(problem)} '
          '${SyncLabels.attempts(hosting.attemptsLeft)}',
          key: _news,
        ),
      if (state case PairingWaiting(held: true)) ...[
        Text(
          SyncLabels.held,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: context.colors.textSecondary,
          ),
        ),
        SecondaryButton(label: SyncLabels.reopen, onTap: _sync.reopenOffer),
      ] else if (state is PairingWaiting)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: PendingLine(SyncLabels.waiting, centered: true),
        ),
    ];
  }

  Widget _ask(BuildContext context, PairingCompare state) {
    final c = context.colors;
    final answered = identical(state, _answered);
    return Semantics(
      key: _news,
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.accentSoft,
          borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              SyncLabels.asks(SyncLabels.name(state.device)),
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              SyncLabels.compare,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
            ComparisonDigits(state.code, fontSize: 24),
            if (!state.asked)
              PendingLine(
                SyncLabels.confirmThere(SyncLabels.name(state.device)),
              )
            else
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  // On the tint of the card, its outline alone hardly shows.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                    ),
                    child: RowButton(
                      label: SyncLabels.refuse,
                      onTap: answered
                          ? null
                          : () => _answer(state, _sync.refusePairing),
                    ),
                  ),
                  RowButton(
                    label: SyncLabels.accept,
                    tone: ButtonTone.accent,
                    onTap: answered
                        ? null
                        : () =>
                              _answer(state, () => _sync.acceptPairing(state)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _answer(PairingCompare state, VoidCallback answer) {
    setState(() => _answered = state);
    answer();
  }
}

/// The QR code, and what to type where there is no camera.
class _Offer extends StatelessWidget {
  const _Offer({
    required this.invite,
    required this.addresses,
    required this.code,
  });

  final String invite;
  final List<String> addresses;
  final String code;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      spacing: 12,
      children: [
        Container(
          width: 196,
          height: 196,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: QrCodeView(invite, semanticsLabel: SyncLabels.qr),
        ),
        Column(
          spacing: 3,
          children: [
            const CapsLabel(SyncLabels.noCamera),
            for (final address in addresses)
              Text(
                address,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: c.text).amount,
              ),
            Text.rich(
              TextSpan(
                text: '${SyncLabels.code} ',
                children: [
                  TextSpan(
                    text: code,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: c.text,
                    ).amount,
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            ),
          ],
        ),
      ],
    );
  }
}
