import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/pecule_colors.dart';
import 'providers.dart';
import 'sealed_backup.dart';

enum ThemeChoice { system, light, dark }

/// The screen the app opens on.
enum StartScreen { budget, accounts, review, reports }

enum BackupEvery { day, week, month }

/// How long the app may stay in the background before it locks.
enum LockAfter {
  now(Duration.zero),
  minute(Duration(minutes: 1)),
  five(Duration(minutes: 5)),
  fifteen(Duration(minutes: 15));

  const LockAfter(this.delay);

  final Duration delay;
}

/// Choices of this device only: the other devices of the budget keep theirs.
class Preferences {
  const Preferences(this.values);

  final Map<String, String> values;

  T _pick<T extends Enum>(List<T> all, String key, T fallback) =>
      all.where((e) => e.name == values[key]).firstOrNull ?? fallback;

  bool _flag(String key, bool fallback) => switch (values[key]) {
    'true' => true,
    'false' => false,
    _ => fallback,
  };

  ThemeChoice get theme =>
      _pick(ThemeChoice.values, 'theme', ThemeChoice.system);
  PeculeAccent get accent =>
      _pick(PeculeAccent.values, 'accent', PeculeAccent.sarcelle);

  /// 0 small, 1 normal, 2 large.
  int get textSize => (int.tryParse(values['text'] ?? '') ?? 1).clamp(0, 2);

  /// Denser rows and controls, on a desktop only.
  bool get compact => _flag('compact', false);
  bool get hideAmounts => _flag('hide_amounts', false);
  bool get bars => _flag('bars', true);
  StartScreen get start =>
      _pick(StartScreen.values, 'start', StartScreen.budget);

  /// Null for the name of the system.
  String? get deviceName => values['device_name'];
  bool get syncVisible => _flag('sync_visible', true);
  bool get syncAuto => _flag('sync_auto', true);

  bool get autoBackup => _flag('auto_backup', true);
  BackupEvery get backupEvery =>
      _pick(BackupEvery.values, 'backup_every', BackupEvery.day);
  DateTime? get lastBackup => DateTime.tryParse(values['last_backup'] ?? '');

  /// Encrypts the backups; null when they are not. The password it was made
  /// from is not kept.
  BackupKey? get backupKey => switch (values['backup_key']) {
    final json? => BackupKey.fromJson(jsonDecode(json) as Map<String, Object?>),
    null => null,
  };

  /// SHA-256 of the lock code salted with [lockSalt]; null when the app
  /// does not lock.
  String? get lockHash => values['lock_hash'];
  String? get lockSalt => values['lock_salt'];
  LockAfter get lockAfter =>
      _pick(LockAfter.values, 'lock_after', LockAfter.minute);

  /// A fingerprint or a face unlocks the app too.
  bool get biometrics => _flag('biometrics', false);

  /// Nothing of the budget shows in the list of open applications.
  bool get hideInSwitcher => _flag('hide_in_switcher', false);
}

class PreferencesNotifier extends AsyncNotifier<Preferences> {
  @override
  Future<Preferences> build() async {
    final repo = await ref.watch(repositoryProvider.future);
    return Preferences(await repo.preferences());
  }

  /// Sets [key] to [value], or back to its default when null.
  Future<void> set(String key, String? value) async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.setPreference(key, value);
    final values = {...?state.value?.values};
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
    state = AsyncData(Preferences(values));
  }
}

final preferencesProvider =
    AsyncNotifierProvider<PreferencesNotifier, Preferences>(
      PreferencesNotifier.new,
    );

/// The preferences once read, defaults until then.
final prefsProvider = Provider<Preferences>(
  (ref) => ref.watch(preferencesProvider).value ?? const Preferences({}),
);
