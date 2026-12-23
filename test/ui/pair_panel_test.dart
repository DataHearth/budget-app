import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/l10n/l10n.dart';
import 'package:pecule/ui/sync/pair_panel.dart';

import 'harness.dart';

void main() {
  testApp(
    'an offer opened again while the last one still closes stays',
    const Size(390, 844),
    (tester) async {
      await tapOn(tester, find.text('Plus'));
      await tapOn(tester, find.text(l10n.settingsDevices));
      final add = find.bySemanticsLabel(l10n.syncAdd);
      await tapOn(tester, add);
      await settle(tester);
      // Widget tests have no network.
      expect(find.text(l10n.syncNoNetwork), findsOneWidget);
      final at = tester.getCenter(add.first);
      await tester.tap(find.bySemanticsLabel(l10n.commonClose));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(PairPanel), findsOneWidget);
      await tester.tapAt(at);
      await settle(tester);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.byType(PairPanel), findsOneWidget);
      expect(find.text(l10n.syncNoNetwork), findsOneWidget);
    },
  );
}
