import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  for (final (platform, size, kind, answers) in [
    (
      TargetPlatform.linux,
      const Size(1280, 824),
      PointerDeviceKind.mouse,
      false,
    ),
    (
      TargetPlatform.android,
      const Size(390, 844),
      PointerDeviceKind.touch,
      true,
    ),
  ]) {
    testApp(
      'pressing a transaction ${answers ? 'ripples' : 'changes nothing'} '
      'on ${platform.name}',
      size,
      platform: platform,
      (tester) async {
        if (answers) await tapOn(tester, find.text('Comptes'));
        await tapOn(tester, find.text('Compte courant').first);
        final row = tester.getCenter(find.text('Carrefour City').first);

        Future<Uint8List> look() async {
          final layer = tester.binding.renderViews.first.debugLayer!;
          return (await tester.runAsync(() async {
            final image = await (layer as OffsetLayer).toImage(
              Offset.zero & size,
            );
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            image.dispose();
            return bytes!.buffer.asUint8List();
          }))!;
        }

        final pointer = await tester.createGesture(kind: kind);
        if (kind == PointerDeviceKind.mouse) {
          await pointer.addPointer(location: row);
        }
        await settle(tester);
        final before = await look();
        await pointer.down(row);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 150));
        expect(await look(), answers ? isNot(equals(before)) : equals(before));
        await pointer.cancel();
        await settle(tester);
      },
    );
  }
}
