import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase, Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:uuid/uuid.dart';

import '../budget/settings.dart';
import '../data/budget_files.dart';
import '../data/budget_repository.dart';
import '../data/database.dart';
import '../data/device_database.dart';
import '../data/journal.dart';
import '../l10n/l10n.dart';
import 'device_sync.dart';
import 'preferences.dart';
import 'providers.dart';

/// The id of the budget of a device that holds a single one: the name its
/// file had before a device could hold several.
const firstBudget = 'pecule';

/// A budget open on this device: its database, and all that the app keeps in
/// memory about it.
class OpenBudget {
  OpenBudget._(
    this.id,
    this.db, {
    required this.needsSetup,
    this.joining = false,
    this.problem,
  });

  final String id;
  final AppDatabase db;
  final bool needsSetup;

  /// Its setup opens on receiving it from another device.
  final bool joining;

  /// Why its database does not open; null when it does.
  final Object? problem;
  late final ProviderContainer container;
  Completer<void>? _onScreen;

  /// To call when its screens come up, and once they are gone: they need
  /// [container] until then.
  void appear() => _onScreen = Completer();
  void disappear() => _onScreen!.complete();

  Future<void> _close() async {
    await _onScreen?.future;
    container.dispose();
    await _closeDatabase(db);
  }
}

/// Whether the app is locked, which does not depend on the budget open.
class AppLock {
  /// Null until a budget shows.
  bool? locked;

  /// When the app left the front, unlocked.
  DateTime? left;
}

/// The budgets of this device, one of which is open. Each has providers of
/// its own, so that nothing of one can reach another: what still runs for a
/// budget that closes finds its providers gone, or its database closed.
class Budgets extends ChangeNotifier {
  Budgets(this._device, this._files);

  final DeviceDatabase _device;
  final BudgetFiles _files;
  final _lock = AppLock();
  Future<void> _turn = Future.value();
  OpenBudget? _open;
  late String _home;

  /// Null for the time it takes to delete the only one.
  OpenBudget? get open => _open;

  /// Whether the budget open is being set up while there is another to go
  /// back to.
  bool get canLeave => _open!.id != _home;

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final done = _turn.then((_) => work());
    _turn = done.then<void>((_) {}, onError: (_) {});
    return done;
  }

  /// Opens the budget the app was left on, after finishing what it was
  /// closed in the middle of.
  Future<void> load() async {
    final home = await _device.home();
    for (final budget in await _device.budgets()) {
      if (budget.state == BudgetState.deleted) {
        await _erase(budget.id);
      } else if (budget.state == BudgetState.draft && budget.id != home) {
        await _settleDraft(budget.id);
      }
    }
    _home = home ?? await _addFirst();
    final open = _open = await _start(_home);
    if (open.problem == null && !open.needsSetup) await _settle(_home);
  }

  Future<void> _settle(String id) => _device.updateBudget(
    id,
    const DeviceBudgetsCompanion(state: Value(BudgetState.ready)),
  );

  /// Drops a budget whose setup was left, unless there was only its last
  /// step to leave. One that does not open may hold anything: it stays.
  Future<void> _settleDraft(String id) async {
    final (:db, :needsSetup, :problem) = await _openDatabase(id);
    if (problem == null && !needsSetup) {
      await _remember(id, BudgetRepository(db, await Journal.open(db)));
    }
    await _closeDatabase(db);
    if (problem != null) return;
    if (needsSetup) return _erase(id);
    await _settle(id);
  }

  Future<String> _addFirst() async {
    final known = await _device.budgets();
    final taken = known.any((b) => b.id == firstBudget);
    final id = taken ? _newId() : firstBudget;
    final state = await _files.exists(id)
        ? BudgetState.ready
        : BudgetState.draft;
    // At once: a budget on the list of a device that opens none would be
    // taken for another one than the first.
    await _device.transaction(() async {
      await _device.addBudget(id, state);
      await _device.setHome(id);
    });
    if (known.isEmpty) {
      // The list went with the file of the device, but not the budgets.
      for (final other in await _files.ids()) {
        if (other == id) continue;
        await _device.addBudget(other, BudgetState.draft);
        await _settleDraft(other);
      }
    }
    return id;
  }

  /// Notes what the device shows of a budget while it is closed, and the
  /// devices to tell that it is, when they call.
  Future<void> _remember(
    String id,
    BudgetRepository repo, {
    DateTime? lastOpen,
  }) async => _device.updateBudget(
    id,
    DeviceBudgetsCompanion(
      name: Value(await repo.name()),
      peers: Value(await repo.pairedDevices()),
      lastOpen: Value.absentIfNull(lastOpen),
    ),
  );

  static String _newId() => '$firstBudget-${const Uuid().v4()}';

  Future<({AppDatabase db, bool needsSetup, Object? problem})> _openDatabase(
    String id,
  ) async {
    final state = (await _device.budgets())
        .singleWhere((b) => b.id == id)
        .state;
    final missing = state == BudgetState.ready && !await _files.exists(id);
    final db = AppDatabase(
      missing
          // Opening it would create an empty one in its place.
          ? LazyDatabase(() => throw StateError('its file is missing'))
          : _files.open(id),
    );
    try {
      final repo = BudgetRepository(db, await Journal.open(db));
      if (id == firstBudget && await _device.takePreferences(repo)) {
        // A code may have come with them after the app opened without one.
        final prefs = Preferences(await _device.preferences());
        _lock.locked = prefs.locks;
      }
      await _device.takeBankApp(repo);
      return (db: db, needsSetup: await repo.needsSetup(), problem: null);
    } catch (error) {
      debugPrint('Budget $id: $error');
      return (db: db, needsSetup: false, problem: error);
    }
  }

  Future<OpenBudget> _start(String id, {bool joining = false}) async {
    final (:db, :needsSetup, :problem) = await _openDatabase(id);
    final budget = OpenBudget._(
      id,
      db,
      needsSetup: needsSetup,
      joining: joining,
      problem: problem,
    );
    budget.container = ProviderContainer(
      overrides: overrides(budget),
      // Nothing here fails for a while only. Tried again for half a minute, a
      // damaged budget would show a spinner and hold back the others.
      retry: (_, _) => null,
    );
    // The lock and the theme are known before anything shows.
    await budget.container.read(preferencesProvider.future);
    return budget;
  }

  /// What the providers of [budget] are given.
  @protected
  List<Override> overrides(OpenBudget budget) => [
    budgetsProvider.overrideWithValue(this),
    openBudgetProvider.overrideWithValue(budget),
    appLockProvider.overrideWithValue(_lock),
    deviceDatabaseProvider.overrideWithValue(_device),
    databaseProvider.overrideWithValue(budget.db),
  ];

  /// Shows [next] in place of the budget open, then closes that one once its
  /// screens are gone and it writes nothing any more, and may [erase] it.
  /// [home] is the budget the app then opens on, unless it stays the same.
  Future<void> _show(
    OpenBudget? next, {
    required bool erase,
    String? home,
  }) async {
    final last = _open!;
    final container = last.container;
    if (last.problem == null) {
      try {
        // The next one listens on the same port.
        await container.read(deviceSyncProvider.notifier).halt();
        await _remember(
          last.id,
          await container.read(repositoryProvider.future),
          lastOpen: container.read(clockProvider)(),
        );
      } catch (error) {
        // Never a reason to stay on it.
        debugPrint('Budget ${last.id}: $error');
      }
    }
    // Last: closed before, the app would not know what it is about to leave.
    if (home != null) await _device.setHome(_home = home);
    if (next != null &&
        container.read(hideAmountsProvider) !=
            next.container.read(hideAmountsProvider)) {
      next.container.read(hideAmountsProvider.notifier).toggle();
    }
    _open = next;
    notifyListeners();
    await last._close();
    if (erase) await _erase(last.id);
  }

  /// Opens the budget [id]. One being set up is dropped.
  Future<void> switchTo(String id) => _inTurn(() async {
    if (id == _open!.id) return;
    await _show(await _start(id), erase: canLeave, home: id);
  });

  /// Opens a new budget on its setup, or on [joining] a device that has it. It
  /// only counts once [keep] is called.
  Future<void> create({bool joining = false}) => _inTurn(() async {
    final id = _newId();
    await _device.addBudget(id, BudgetState.draft);
    await _show(await _start(id, joining: joining), erase: canLeave);
  });

  /// Goes back to the budget that was open before [create].
  Future<void> leave() => switchTo(_home);

  /// The budget open is set up.
  Future<void> keep() {
    final id = _open!.id;
    return _inTurn(() async {
      if (_open!.id != id) return;
      await _settle(id);
      await _device.setHome(_home = id);
    });
  }

  /// Names the budget [id], open or not; an empty [name] leaves it without
  /// one. False when it cannot be read.
  Future<bool> rename(String id, String name) => _inTurn(() async {
    Future<void> write(BudgetRepository repo) {
      final text = name.trim();
      return repo.setSetting(
        SettingKey.name,
        text.isEmpty ? null : text,
        label: l10n.commonBudgetName,
      );
    }

    final open = _open!;
    if (open.id == id) {
      if (open.problem != null) return false;
      await write(await open.container.read(repositoryProvider.future));
      return true;
    }
    final (:db, needsSetup: _, :problem) = await _openDatabase(id);
    try {
      if (problem != null) return false;
      final repo = BudgetRepository(db, await Journal.open(db));
      await write(repo);
      await _remember(id, repo);
      return true;
    } finally {
      await _closeDatabase(db);
    }
  });

  /// Deletes the budget [id], but not its backups, while another one is open.
  Future<void> deleteClosed(String id) => _inTurn(() async {
    // Opened since it was confirmed, or the one to go back to.
    if (id == _open!.id || id == _home) return;
    await _device.updateBudget(
      id,
      const DeviceBudgetsCompanion(state: Value(BudgetState.deleted)),
    );
    await _erase(id);
  });

  /// Deletes the budget open, but not its backups, and opens the one that was
  /// open last, or a new one when there is no other.
  Future<void> delete() {
    final id = _open!.id;
    return _inTurn(() async {
      // Confirmed for that one, and not for the one that took its place.
      if (_open!.id != id) return;
      final other = await _device.deleteBudget(id);
      if (other != null) {
        return _show(await _start(_home = other), erase: true);
      }
      // The new one takes the place of the file deleted, and finds its
      // backups.
      await _show(null, erase: true);
      _open = await _start(_home = await _addFirst());
      notifyListeners();
    });
  }

  /// Keeps on the device the consents that the banks gave the budget [id]:
  /// asking for them again takes the user back to each bank.
  Future<void> _keepBankConsents(String id) async {
    final (:db, needsSetup: _, :problem) = await _openDatabase(id);
    try {
      if (problem != null) return;
      final repo = BudgetRepository(db, await Journal.open(db));
      final consents = await repo.bankConsents();
      if (consents.isNotEmpty) await _device.keepBankConsents(consents);
    } catch (error) {
      // Never a reason to keep a budget the user deleted.
      debugPrint('Budget $id: $error');
    } finally {
      await _closeDatabase(db);
    }
  }

  /// When this fails, [load] tries again.
  Future<void> _erase(String id) async {
    if (await _files.exists(id)) await _keepBankConsents(id);
    try {
      await _files.delete(id);
    } on FileSystemException catch (error) {
      debugPrint('Budget $id: $error');
      return;
    }
    await _device.forgetBudget(id);
  }
}

/// A database whose file is gone or unreadable may not even close.
Future<void> _closeDatabase(AppDatabase db) async {
  try {
    await db.closeWhenIdle();
  } catch (error) {
    debugPrint('Closing a budget: $error');
  }
}

/// Given by [Budgets], like the next two.
final budgetsProvider = Provider<Budgets>((ref) => throw UnimplementedError());

final openBudgetProvider = Provider<OpenBudget>(
  (ref) => throw UnimplementedError(),
);

final appLockProvider = Provider<AppLock>((ref) => throw UnimplementedError());

/// The budgets that can be opened, in the order they were created.
final deviceBudgetsProvider = StreamProvider<List<DeviceBudget>>(
  (ref) => ref
      .watch(deviceDatabaseProvider)
      .watchBudgets()
      .map(
        (all) => [
          for (final b in all)
            if (b.state == BudgetState.ready) b,
        ],
      ),
);
