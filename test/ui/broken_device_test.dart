import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/budgets/broken_device.dart';

import 'harness.dart';

void main() {
  testWidgets('it speaks the language of the system', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    for (final (locale, text) in const [
      (Locale('fr', 'CA'), 'Repartir de réglages neufs'),
      (Locale('de'), 'Start over with new settings'),
      (Locale('fr'), 'Repartir de réglages neufs'),
    ]) {
      tester.platformDispatcher.localesTestValue = [locale];
      await tester.pumpWidget(
        ProviderScope(child: BrokenDeviceApp(onReset: () async {})),
      );
      await tester.pump();
      expect(find.text(text), findsOneWidget);
    }
  });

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
    expect(find.text(l10n.budgetsDeviceBroken), findsOneWidget);
    expect(resets, 0);
    final reset = find.text(l10n.budgetsDeviceReset);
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
