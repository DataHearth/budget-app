import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/device_sync.dart';
import 'package:pecule/app/providers.dart';
import 'package:pecule/budget/budget_math.dart';
import 'package:pecule/budget/schedule.dart';
import 'package:pecule/data/budget_repository.dart';
import 'package:pecule/sync/sync_store.dart';
import 'package:pecule/ui/shell.dart';

import '../ui/harness.dart';

/// Device sync that catches up, and starts and ends its exchanges, when told
/// to.
class _HandDriven extends DeviceSync {
  final caughtUp = Completer<void>();

  @override
  Future<void> catchUp() => caughtUp.future;

  void show({required bool syncing}) => state = DeviceSyncState(
    devices: [
      DeviceStatus(
        device: const PairedDevice(
          info: DeviceInfo(id: 'x', name: 'Tablette', kind: DeviceKind.tablet),
          key: [],
        ),
        inSight: true,
        syncing: syncing,
        waiting: 0,
      ),
    ],
  );
}

Future<void> _planRent(BudgetRepository repo) async => repo.saveScheduled(
  TransactionInput(
    accountId: (await repo.load()).accounts.first.id,
    date: '2026-12-19',
    amount: -700,
    payee: 'Loyer à venir',
  ),
  every: Repeat.month,
  today: DateTime(2026, 12, 18),
);

Future<int> _entered(WidgetTester tester) async {
  await settle(tester);
  final container = ProviderScope.containerOf(
    tester.element(find.byType(AppShell)),
  );
  final BudgetData data = container.read(budgetDataProvider).value!;
  return data.transactions.where((t) => t.payee == 'Loyer à venir').length;
}

void main() {
  late _HandDriven sync;
  final overrides = [
    deviceSyncProvider.overrideWith(() => sync = _HandDriven()),
  ];

  testApp(
    'what fell due is entered once the other devices had their say',
    const Size(400, 800),
    prepare: _planRent,
    overrides: overrides,
    (tester) async {
      expect(await _entered(tester), 0);
      sync.caughtUp.complete();
      expect(await _entered(tester), 1);
    },
  );

  testApp(
    'an exchange that outlasts the wait lets it in when it ends',
    const Size(400, 800),
    overrides: overrides,
    (tester) async {
      sync.caughtUp.complete();
      expect(await _entered(tester), 0);
      sync.show(syncing: true);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppShell)),
      );
      await tester.runAsync(
        () async => _planRent(await container.read(repositoryProvider.future)),
      );
      expect(await _entered(tester), 0);
      sync.show(syncing: false);
      expect(await _entered(tester), 1);
    },
  );
}
