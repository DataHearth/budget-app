import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxing2/qrcode.dart';

/// Whether [QrReader] works on this system. No desktop has a camera reader.
bool get canReadQrCodes => switch (defaultTargetPlatform) {
  TargetPlatform.android || TargetPlatform.iOS => true,
  _ => false,
};

enum QrReaderProblem {
  /// The user refused the camera, or the system does so on their behalf.
  denied,

  /// There is no camera, or it does not work.
  unavailable,
}

/// Shows what the camera sees, cropped to the space it is given, and reads
/// the QR codes in it. The camera only runs while the app is in front.
class QrReader extends StatefulWidget {
  const QrReader({
    super.key,
    required this.onRead,
    required this.problemBuilder,
  });

  /// Called with the text of a code, once as long as no other one is read.
  /// Reading goes on until the widget is removed.
  final ValueChanged<String> onRead;

  /// What to show in place of the camera when it cannot be used.
  final Widget Function(BuildContext context, QrReaderProblem problem)
  problemBuilder;

  @override
  State<QrReader> createState() => _QrReaderState();
}

class _QrReaderState extends State<QrReader> with WidgetsBindingObserver {
  CameraController? _camera;
  QrReaderProblem? _problem;
  bool _opening = false;
  bool _wasHidden = false;
  bool _decoding = false;
  String? _lastRead;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final camera = _camera;
    _camera = null;
    if (camera != null) unawaited(_release(camera));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The system's own permission dialog also ends with a resume, without
      // ever hiding the app: trying again then would ask again at once.
      if (_problem == null || _wasHidden) unawaited(_open());
      _wasHidden = false;
      return;
    }
    if (state != AppLifecycleState.inactive) _wasHidden = true;
    final camera = _camera;
    if (camera == null) return;
    setState(() => _camera = null);
    unawaited(_release(camera));
  }

  Future<void> _open() async {
    if (_opening || _camera != null) return;
    _opening = true;
    CameraController? camera;
    QrReaderProblem? problem;
    try {
      final cameras = await availableCameras();
      final back = cameras.where(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      final chosen = back.firstOrNull ?? cameras.firstOrNull;
      if (chosen == null) {
        problem = QrReaderProblem.unavailable;
      } else {
        camera = CameraController(
          chosen,
          ResolutionPreset.high,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.yuv420,
        );
        await camera.initialize();
        if (_isShown) await camera.startImageStream(_onFrame);
      }
    } catch (error) {
      debugPrint('$error');
      problem =
          error is CameraException &&
              error.code.startsWith(RegExp(r'CameraAccess'))
          ? QrReaderProblem.denied
          : QrReaderProblem.unavailable;
    }
    _opening = false;
    if (camera != null && (problem != null || !_isShown)) {
      unawaited(_release(camera));
      camera = null;
    }
    if (!mounted) return;
    setState(() {
      _camera = camera;
      _problem = problem;
    });
  }

  bool get _isShown =>
      mounted &&
      switch (WidgetsBinding.instance.lifecycleState) {
        null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
        _ => false,
      };

  static Future<void> _release(CameraController camera) async {
    try {
      await camera.dispose();
    } catch (error) {
      debugPrint('$error');
    }
  }

  Future<void> _onFrame(CameraImage frame) async {
    if (_decoding || !mounted) return;
    _decoding = true;
    // In both forms the systems give, the first plane is the brightness.
    final brightness = frame.planes.first;
    try {
      final text = await compute(readQrCode, (
        pixels: brightness.bytes,
        width: frame.width,
        height: frame.height,
        rowLength: brightness.bytesPerRow,
      ));
      if (text == null || text == _lastRead || !mounted) return;
      _lastRead = text;
      widget.onRead(text);
    } finally {
      _decoding = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_problem case final problem?) {
      return widget.problemBuilder(context, problem);
    }
    final camera = _camera;
    return ColoredBox(
      color: Colors.black,
      child: camera == null
          ? const SizedBox.expand()
          : ClipRect(
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: camera.value.previewSize!.shortestSide,
                    child: CameraPreview(camera),
                  ),
                ),
              ),
            ),
    );
  }
}

/// A picture as one byte of brightness per pixel. Its rows are [rowLength]
/// bytes apart, which can be more than [width].
typedef GreyImage = ({Uint8List pixels, int width, int height, int rowLength});

/// The text of the QR code in the middle square of [image], or null.
String? readQrCode(GreyImage image) {
  try {
    final bits = HybridBinarizer(_MiddleSquare(image));
    final result = QRCodeReader().decode(BinaryBitmap(bits));
    // zxing2 0.2.4 hands its text decoder signed bytes, which garbles every
    // character that is not ASCII. The codes read here hold a single segment.
    final segments =
        result.resultMetadata[ResultMetadataType.byteSegments]
            as List<Int8List>?;
    if (segments case [final bytes] when bytes.any((byte) => byte < 0)) {
      return utf8.decode(Uint8List.sublistView(bytes));
    }
    return result.text;
  } catch (_) {
    // Most frames hold no readable code, and what looks like one can send
    // the decoder out of its bounds: the next frame is another chance.
    return null;
  }
}

class _MiddleSquare extends LuminanceSource {
  factory _MiddleSquare(GreyImage image) {
    final side = math.min(image.width, image.height);
    final left = (image.width - side) ~/ 2;
    final top = (image.height - side) ~/ 2;
    final pixels = Int8List(side * side);
    final source = Int8List.sublistView(image.pixels);
    for (var row = 0; row < side; row++) {
      final from = (top + row) * image.rowLength + left;
      pixels.setRange(row * side, (row + 1) * side, source, from);
    }
    return _MiddleSquare._(pixels, side);
  }

  _MiddleSquare._(this._pixels, int side) : super(side, side);

  final Int8List _pixels;

  @override
  Int8List getMatrix() => _pixels;

  @override
  Int8List getRow(int y, Int8List? row) =>
      Int8List.sublistView(_pixels, y * width, (y + 1) * width);
}
