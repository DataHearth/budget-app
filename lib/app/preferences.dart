import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/pecule_colors.dart';
import 'providers.dart';
import 'sealed_backup.dart';

enum ThemeChoice { system, light, dark }

/// The language of the texts, the one of the system unless told otherwise.
enum Language { system, french, english }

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

/// Choices of this device only, the same whatever the budget.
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
  Language get language => _pick(Language.values, 'language', Language.system);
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

  /// Asks for the latest version once a day.
  bool get updateCheck => _flag('update_check', true);

  /// The day it was last asked for, `YYYY-MM-DD`.
  String? get updateChecked => values['update_checked'];

  /// The latest version seen, as `Release.parse` reads it.
  String? get updateSeen => values['update_seen'];

  /// The last build a panel offered, so that no panel offers it again on its
  /// own.
  int? get updateOffered => int.tryParse(values['update_offered'] ?? '');

  /// Null for the name of the system.
  String? get deviceName => values['device_name'];
  bool get syncVisible => _flag('sync_visible', true);
  bool get syncAuto => _flag('sync_auto', true);

  bool get autoBackup => _flag('auto_backup', true);
  BackupEvery get backupEvery =>
      _pick(BackupEvery.values, 'backup_every', BackupEvery.day);

  /// Encrypts the backups; null when they are not. The password it was made
  /// from is not kept.
  BackupKey? get backupKey => switch (values['backup_key']) {
    final json? => BackupKey.fromJson(jsonDecode(json) as Map<String, Object?>),
    null => null,
  };

  /// Whether the app locks: with a code, with [biometrics], or with both.
  bool get locks => lockHash != null || biometrics;

  /// SHA-256 of the lock code salted with [lockSalt]; null without a code.
  String? get lockHash => values['lock_hash'];
  String? get lockSalt => values['lock_salt'];
  LockAfter get lockAfter =>
      _pick(LockAfter.values, 'lock_after', LockAfter.minute);

  /// A fingerprint or a face unlocks the app, before the code if there is
  /// one.
  bool get biometrics => _flag('biometrics', false);

  /// Nothing of the budget shows in the list of open applications.
  bool get hideInSwitcher => _flag('hide_in_switcher', false);
}

class PreferencesNotifier extends AsyncNotifier<Preferences> {
  @override
  Future<Preferences> build() async {
    return Preferences(await ref.watch(deviceDatabaseProvider).preferences());
  }

  /// Sets [key] to [value], or back to its default when null.
  Future<void> set(String key, String? value) async {
    await ref.read(deviceDatabaseProvider).setPreference(key, value);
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
