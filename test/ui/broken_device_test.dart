import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/ui/budgets/broken_device.dart';
import 'package:pecule/ui/labels.dart';

import 'harness.dart';

void main() {
  testWidgets('preferences that cannot be read are only reset when asked', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    var resets = 0;
    final done = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        child: BrokenDeviceApp(
          onReset: () {
            resets++;
            return done.future;
          },
        ),
      ),
    );
    expect(find.text(BudgetsLabels.deviceBroken), findsOneWidget);
    expect(resets, 0);
    final reset = find.text(BudgetsLabels.deviceReset);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
    await tester.tap(reset, warnIfMissed: false);
    expect(resets, 1);
    done.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
