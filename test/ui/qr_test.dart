import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/ui/sync/qr_code.dart';
import 'package:pecule/ui/sync/qr_reader.dart';

final _pairing =
    'pecule://pair?v=1&a=192.168.1.20:47800&a=10.0.0.5:47800'
    '&s=${'Ab-_0' * 8}xyz&n=${Uri.encodeQueryComponent('Téléphone de Camille')}';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('a code drawn in the ${brightness.name} theme reads back', (
      tester,
    ) async {
      final image = await _draw(tester, _pairing, brightness);
      expect(image.pixels.first, 255, reason: 'its margin is white');
      expect(readQrCode(image), _pairing);
    });
  }

  testWidgets('accents survive', (tester) async {
    const text = 'Téléphone de Camille, été à Noël';
    expect(readQrCode(await _draw(tester, text, Brightness.light)), text);
  });

  testWidgets('a code reads as a camera sees it', (tester) async {
    final code = await _draw(tester, _pairing, Brightness.light);
    for (final degrees in [0, 90, 180, 12, 37]) {
      final photo = _photograph(code, degrees: degrees);
      expect(photo.rowLength, greaterThan(photo.width));
      expect(readQrCode(photo), _pairing, reason: '$degrees degrees');
    }
  });

  test('a picture without a code gives nothing', () {
    final random = Random(1);
    for (final pixels in [
      Uint8List(320 * 240),
      Uint8List.fromList([
        for (var i = 0; i < 320 * 240; i++) random.nextInt(256),
      ]),
    ]) {
      expect(
        readQrCode((pixels: pixels, width: 320, height: 240, rowLength: 320)),
        isNull,
      );
    }
    expect(
      readQrCode((pixels: Uint8List(3), width: 320, height: 240, rowLength: 9)),
      isNull,
    );
  });

  group('the reader', () {
    late _FakeCameras cameras;
    late List<String> read;

    setUp(() {
      final before = CameraPlatform.instance;
      CameraPlatform.instance = cameras = _FakeCameras();
      addTearDown(() => CameraPlatform.instance = before);
      read = [];
    });

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 224,
              height: 224,
              child: QrReader(
                onRead: read.add,
                problemBuilder: (_, problem) => Text(problem.name),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    testWidgets('reads a code once', (tester) async {
      final photo = _photograph(
        await _draw(tester, _pairing, Brightness.light),
        degrees: 12,
      );
      await open(tester);
      expect(cameras.opened.single.lensDirection, CameraLensDirection.back);
      expect(cameras.audio, isFalse);
      expect(find.byType(Texture), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        cameras.frames.add(photo.asFrame());
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)),
        );
        await tester.pump();
        expect(read, [_pairing]);
      }
    });

    testWidgets('lets the camera go with the widget', (tester) async {
      await open(tester);
      expect(cameras.running, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(cameras.running, 0);
    });

    testWidgets('lets the camera go while the app is away', (tester) async {
      await open(tester);
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await tester.pumpAndSettle();
      expect(cameras.running, 0);
      lifecycle(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pumpAndSettle();
      expect(cameras.running, 1);
      expect(cameras.opened, hasLength(2));
    });

    testWidgets('does not ask again as the refusal closes', (tester) async {
      cameras.refusal = CameraException('CameraAccessDenied', null);
      await open(tester);
      expect(find.text('denied'), findsOneWidget);
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pumpAndSettle();
      expect(cameras.opened, hasLength(1));

      // Back from the system's settings, where it may have been allowed.
      cameras.refusal = null;
      lifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pumpAndSettle();
      expect(cameras.running, 1);
      expect(find.text('denied'), findsNothing);
    });

    testWidgets('says so when there is no camera', (tester) async {
      cameras.present = false;
      await open(tester);
      expect(find.text('unavailable'), findsOneWidget);
    });
  });

  test('only phones and tablets have a reader', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        canReadQrCodes,
        platform == TargetPlatform.android || platform == TargetPlatform.iOS,
      );
    }
    debugDefaultTargetPlatformOverride = null;
  });
}

Future<GreyImage> _draw(
  WidgetTester tester,
  String text,
  Brightness brightness,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Center(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: 224,
            child: QrCodeView(text, semanticsLabel: 'Code'),
          ),
        ),
      ),
    ),
  );
  expect(find.bySemanticsLabel('Code'), findsOneWidget);
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find
        .ancestor(
          of: find.byType(QrCodeView),
          matching: find.byType(RepaintBoundary),
        )
        .first,
  );
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 2)))!;
  final rgba = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  return (
    pixels: Uint8List.fromList([
      for (var i = 0; i < rgba.lengthInBytes; i += 4) rgba.getUint8(i),
    ]),
    width: image.width,
    height: image.height,
    rowLength: image.width,
  );
}

/// [code] on the grey desk of a 1280 by 720 picture, turned, dimmed, with
/// noise and with rows padded as some cameras hand them.
GreyImage _photograph(GreyImage code, {required int degrees}) {
  const width = 1280, height = 720, rowLength = 1344;
  final random = Random(degrees);
  final angle = degrees * pi / 180;
  final pixels = Uint8List(rowLength * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final dx = x - width / 2, dy = y - height / 2;
      final cx = (dx * cos(angle) + dy * sin(angle) + code.width / 2).floor();
      final cy = (dy * cos(angle) - dx * sin(angle) + code.height / 2).floor();
      final inside = cx >= 0 && cy >= 0 && cx < code.width && cy < code.height;
      final light = inside
          ? 40 + code.pixels[cy * code.rowLength + cx] * 150 ~/ 255
          : 90;
      pixels[y * rowLength + x] = light + x ~/ 40 + random.nextInt(20);
    }
  }
  return (pixels: pixels, width: width, height: height, rowLength: rowLength);
}

extension on GreyImage {
  CameraImageData asFrame() => CameraImageData(
    format: const CameraImageFormat(ImageFormatGroup.yuv420, raw: 35),
    width: width,
    height: height,
    planes: [CameraImagePlane(bytes: pixels, bytesPerRow: rowLength)],
  );
}

class _FakeCameras extends CameraPlatform {
  final opened = <CameraDescription>[];
  final frames = StreamController<CameraImageData>.broadcast();
  bool present = true;
  bool? audio;
  int running = 0;
  CameraException? refusal;

  @override
  Future<List<CameraDescription>> availableCameras() async => [
    if (present)
      for (final side in [CameraLensDirection.front, CameraLensDirection.back])
        CameraDescription(
          name: side.name,
          lensDirection: side,
          sensorOrientation: 90,
        ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    opened.add(cameraDescription);
    audio = mediaSettings.enableAudio;
    if (refusal case final refusal?) throw refusal;
    running++;
    return opened.length;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          1280,
          720,
          ExposureMode.auto,
          true,
          FocusMode.auto,
          true,
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  bool supportsImageStreaming() => true;

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(
    int cameraId, {
    CameraImageStreamOptions? options,
  }) => frames.stream;

  @override
  Widget buildPreview(int cameraId) => Texture(textureId: cameraId);

  @override
  Future<void> dispose(int cameraId) async {
    if (cameraId > 0) running--;
  }
}
