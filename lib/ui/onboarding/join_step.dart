import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/device_sync.dart';
import '../../sync/address.dart';
import '../../sync/discovery.dart';
import '../../sync/pairing.dart';
import '../../sync/problem.dart';
import '../../sync/sync_store.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../settings/settings_widgets.dart';
import '../sync/code_card.dart';
import '../sync/qr_reader.dart';
import '../widgets.dart';

enum JoinWay { qr, wifi, address }

/// What the user chose and typed to join a device. The step shows it, the
/// foot of the setup acts on it.
class JoinForm extends ChangeNotifier {
  static JoinWay get _first => canReadQrCodes ? JoinWay.qr : JoinWay.wifi;

  JoinWay _way = _first;
  JoinWay get way => _way;

  final address = TextEditingController();
  final code = TextEditingController();

  /// Whether to point at what is wrong in the fields: not before the user is
  /// done with them.
  var _checked = false;

  /// A code was read. The reader stays off until asked again: still aimed at
  /// the same code, it would spend all the attempts the other device allows.
  var _scanned = false;
  bool get scanned => _scanned;

  /// The id of the device tapped among those found.
  String? _picked;
  String? get picked => _picked;

  SyncAddress? get target => SyncAddress.tryParse(address.text);

  bool get _codeValid =>
      RegExp(r'\d').allMatches(code.text).length == 8 &&
      RegExp(r'^[\d\s\-–]+$').hasMatch(code.text);

  String? get addressError =>
      _checked && target == null ? SyncLabels.addressBad : null;
  String? get codeError => _checked && !_codeValid ? SyncLabels.codeBad : null;

  void clear() {
    address.clear();
    code.clear();
    choose(_first);
  }

  void choose(JoinWay way) {
    _way = way;
    _checked = false;
    _scanned = false;
    _picked = null;
    notifyListeners();
  }

  void scan(DeviceSync sync, String text) {
    _scanned = true;
    notifyListeners();
    unawaited(sync.joinScanned(text));
  }

  void scanAgain(DeviceSync sync) {
    _scanned = false;
    notifyListeners();
    unawaited(sync.cancelJoin());
  }

  void pick(DeviceSync sync, NearbyDevice device) {
    _picked = device.info.id;
    notifyListeners();
    unawaited(sync.joinFound(device));
  }

  void submit(DeviceSync sync) {
    _checked = true;
    notifyListeners();
    final target = this.target;
    if (target == null || !_codeValid) return;
    unawaited(sync.joinTyped(target, code.text));
  }

  void cancel(DeviceSync sync) {
    _picked = null;
    notifyListeners();
    unawaited(sync.cancelJoin());
  }

  /// To call when a field changes.
  void typed() {
    if (_checked) notifyListeners();
  }

  @override
  void dispose() {
    address.dispose();
    code.dispose();
    super.dispose();
  }
}

bool _underWay(PairingState? state) =>
    state is PairingWaiting || state is PairingCompare;

/// The button of the step, null when there is nothing to press.
Widget? joinFooter(JoinForm form, PairingState? state, DeviceSync sync) {
  if (_underWay(state)) {
    return SecondaryButton(
      label: SyncLabels.cancel,
      onTap: () => form.cancel(sync),
    );
  }
  if (state is PairingAccepted || form.way != JoinWay.address) return null;
  return PrimaryButton(
    label: SyncLabels.joinCta,
    onTap: () => form.submit(sync),
  );
}

/// Joins a device that already holds the budget: by its QR code, by finding
/// it on the network, or by its address.
class JoinStep extends ConsumerStatefulWidget {
  const JoinStep(this.form, {super.key, this.erasing = false});

  final JoinForm form;

  /// What had arrived is being erased.
  final bool erasing;

  @override
  ConsumerState<JoinStep> createState() => _JoinStepState();
}

class _JoinStepState extends ConsumerState<JoinStep> {
  final _news = GlobalKey();

  /// Why the camera shows nothing.
  QrReaderProblem? _camera;

  DeviceSync get _sync => ref.read(deviceSyncProvider.notifier);
  JoinForm get _form => widget.form;

  void _choose(JoinWay way) {
    if (way == _form.way) return;
    _form.choose(way);
    unawaited(_sync.cancelJoin());
  }

  void _showCamera(QrReaderProblem? problem) {
    if (mounted) setState(() => _camera = problem);
  }

  /// Scrolls to what the user has to read: that the join is under way, the
  /// digits to compare, or why the attempt ended.
  void _reveal(PairingState? before, PairingState? now) {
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
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PairingState?>(
      deviceSyncProvider.select((s) => s.joining),
      _reveal,
    );
    final state = ref.watch(deviceSyncProvider.select((s) => s.joining));
    if (widget.erasing) return const PendingLine(SyncLabels.erasing);
    if (state is PairingAccepted) return _Receiving(state);
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const StepTitle(SyncLabels.join, text: SyncLabels.joinText),
          Segments<JoinWay>(
            label: SyncLabels.ways,
            fill: true,
            options: [
              if (canReadQrCodes) (JoinWay.qr, SyncLabels.wayQr),
              (JoinWay.wifi, SyncLabels.wayWifi),
              (JoinWay.address, SyncLabels.wayAddress),
            ],
            selected: _form.way,
            onPick: _choose,
          ),
          switch (_form.way) {
            JoinWay.qr => _scan(context, state),
            JoinWay.wifi => _found(context, state),
            JoinWay.address => _typed(context, state),
          },
        ],
      ),
    );
  }

  /// How the attempt under way goes, or how the last one ended.
  Widget? _status(PairingState? state) => switch (state) {
    PairingWaiting() => PendingLine(
      SyncLabels.connecting,
      centered: _form.way == JoinWay.qr,
      key: _news,
    ),
    PairingCompare() => _CodeCard(
      state,
      onConfirm: ref.read(deviceSyncProvider.notifier).confirmJoin,
      key: _news,
    ),
    PairingRefused() => WarnNote(
      SyncLabels.joinProblem(SyncProblem.refused),
      key: _news,
    ),
    PairingFailed(:final problem) => WarnNote(
      SyncLabels.joinProblem(problem),
      key: _news,
    ),
    _ => null,
  };

  Widget _scan(BuildContext context, PairingState? state) {
    final c = context.colors;
    final off = _form.scanned;
    final (text, hint) = switch (_camera) {
      _ when off => (SyncLabels.scanned, null),
      null => (SyncLabels.aim, SyncLabels.aimHint),
      QrReaderProblem.denied => (
        SyncLabels.cameraDenied,
        SyncLabels.cameraDeniedHint,
      ),
      QrReaderProblem.unavailable => (
        SyncLabels.cameraMissing,
        SyncLabels.cameraMissingHint,
      ),
    };
    final failed = off && !_underWay(state);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (!failed) ...[
          Center(
            child: _Finder(
              scanned: off,
              child: off
                  ? null
                  : QrReader(
                      onRead: (text) => _form.scan(_sync, text),
                      problemBuilder: (context, problem) => _NoCamera(
                        onShown: (shown) => _showCamera(shown ? problem : null),
                      ),
                    ),
            ),
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          if (hint != null)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: c.textTertiary,
                  ),
                ),
              ),
            ),
        ],
        ?_status(state),
        if (failed)
          SecondaryButton(
            label: SyncLabels.scanAgain,
            onTap: () => _form.scanAgain(_sync),
          ),
      ],
    );
  }

  Widget _found(BuildContext context, PairingState? state) {
    final c = context.colors;
    final joinable = ref.watch(deviceSyncProvider.select((s) => s.joinable));
    final others = ref.watch(deviceSyncProvider.select((s) => s.nearby));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: const CapsLabel(SyncLabels.found),
              ),
            ),
            if (joinable.isNotEmpty && !_underWay(state))
              SyncSpinner(color: c.textTertiary),
          ],
        ),
        LinedCard(
          large: true,
          children: [
            for (final device in joinable)
              _FoundRow(
                device,
                picked: device.info.id == _form.picked && _underWay(state),
                onTap: device.info.id == _form.picked && _underWay(state)
                    ? null
                    : () => _form.pick(_sync, device),
              ),
            if (joinable.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                child: PendingLine(SyncLabels.searching),
              ),
          ],
        ),
        ?_status(state),
        if (joinable.isEmpty && others.isNotEmpty)
          Text(
            SyncLabels.notOffering([
              for (final device in others) SyncLabels.name(device.info),
            ]),
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: c.textSecondary,
            ),
          ),
        Text(
          SyncLabels.nothingFound,
          style: TextStyle(fontSize: 12.5, height: 1.45, color: c.textTertiary),
        ),
      ],
    );
  }

  Widget _typed(BuildContext context, PairingState? state) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        LabeledField(
          label: SyncLabels.address,
          controller: _form.address,
          hint: SyncLabels.addressHint,
          keyboard: TextInputType.url,
          error: _form.addressError,
          onChanged: (_) => _form.typed(),
        ),
        LabeledField(
          label: SyncLabels.code,
          controller: _form.code,
          hint: SyncLabels.codeHint,
          keyboard: TextInputType.number,
          error: _form.codeError,
          onChanged: (_) => _form.typed(),
          onSubmitted: (_) {
            if (!_underWay(state)) _form.submit(_sync);
          },
        ),
        Text(
          SyncLabels.addressText,
          style: TextStyle(fontSize: 12.5, height: 1.45, color: c.textTertiary),
        ),
        ?_status(state),
      ],
    );
  }
}

/// The square the camera shows in, framed as a finder.
class _Finder extends StatelessWidget {
  const _Finder({required this.scanned, required this.child});

  final bool scanned;

  /// The camera, until a code was read.
  final Widget? child;

  // The same in both themes: it frames a picture.
  static const _light = Color(0xFF3DD6B0);
  static const _onLight = Color(0xFF04241C);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: scanned ? SyncLabels.scanned : SyncLabels.camera,
      child: Container(
        width: 224,
        height: 224,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF24302B), Color(0xFF0B100E)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?child,
            const CustomPaint(painter: _Corners()),
            if (scanned)
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _light,
                    shape: BoxShape.circle,
                  ),
                  child: const PcIcon(PcIcons.check, size: 24, color: _onLight),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Corners extends CustomPainter {
  const _Corners();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final corner = Path()
      ..moveTo(1.5, 34)
      ..lineTo(1.5, 12)
      ..arcToPoint(const Offset(12, 1.5), radius: const Radius.circular(10.5))
      ..lineTo(34, 1.5);
    canvas.translate(size.width / 2, size.height / 2);
    for (final (x, y) in const [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..scale(x, y)
        ..translate(18 - size.width / 2, 18 - size.height / 2)
        ..drawPath(corner, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Corners old) => false;
}

/// Stands where the camera cannot show, and says so to the text below it:
/// the square is too small for what there is to explain.
class _NoCamera extends StatefulWidget {
  const _NoCamera({required this.onShown});

  final ValueChanged<bool> onShown;

  @override
  State<_NoCamera> createState() => _NoCameraState();
}

class _NoCameraState extends State<_NoCamera> {
  // Once the frame is over: the text to change is built already.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown(true);
    });
  }

  @override
  void dispose() {
    final onShown = widget.onShown;
    WidgetsBinding.instance.addPostFrameCallback((_) => onShown(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Center(
    child: PcIcon(PcIcons.eyeOff, size: 40, color: Colors.white70),
  );
}

class _FoundRow extends StatelessWidget {
  const _FoundRow(this.device, {required this.picked, required this.onTap});

  final NearbyDevice device;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: picked ? c.accentSoft : Colors.transparent,
      child: Tappable(
        radius: 0,
        selected: picked,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              PcIcon(
                deviceIcon(device.info.kind),
                color: picked ? c.accentText : c.textTertiary,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      SyncLabels.name(device.info),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      SyncLabels.foundDesc(device.info.kind, device.host),
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                  ],
                ),
              ),
              if (picked) PcIcon(PcIcons.check, size: 16, color: c.accentText),
            ],
          ),
        ),
      ),
    );
  }
}

String deviceIcon(DeviceKind kind) => switch (kind) {
  DeviceKind.phone => PcIcons.phone,
  DeviceKind.tablet => PcIcons.tablet,
  DeviceKind.computer => PcIcons.computer,
};

/// The six digits to compare with those of the device that is joined.
class _CodeCard extends StatelessWidget {
  const _CodeCard(this.state, {super.key, required this.onConfirm});

  final PairingCompare state;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.background,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const CapsLabel(SyncLabels.verification),
            ComparisonDigits(state.code),
            if (state.asked) ...[
              Text(
                SyncLabels.verifyHere(SyncLabels.name(state.device)),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: RowButton(
                  label: SyncLabels.sameCode,
                  tone: ButtonTone.accent,
                  onTap: onConfirm,
                ),
              ),
            ] else
              PendingLine(SyncLabels.verify(SyncLabels.name(state.device))),
          ],
        ),
      ),
    );
  }
}

/// The devices are paired, and the budget arrives.
class _Receiving extends StatelessWidget {
  const _Receiving(this.state);

  final PairingAccepted state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final progress = state.progress;
    final share = progress.toReceive == 0
        ? null
        : 100 * progress.received / progress.toReceive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        Semantics(
          liveRegion: true,
          child: StepTitle(
            SyncLabels.receiving,
            text: SyncLabels.receivingText(SyncLabels.name(state.device.info)),
          ),
        ),
        if (share == null)
          const PendingLine(SyncLabels.receivingStart)
        else ...[
          Meter(percent: share.floor(), color: c.accent, height: 8),
          Text(
            SyncLabels.receivedShare(share.floorToDouble()),
            style: TextStyle(fontSize: 13.5, color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}
