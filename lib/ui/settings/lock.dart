import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/backup.dart';
import '../../app/budgets.dart';
import '../../app/preferences.dart';
import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../panel.dart';
import 'settings_widgets.dart';

/// Whether a fingerprint or a face is enrolled on the device. Overridden in
/// tests.
final biometricsEnrolledProvider = FutureProvider.autoDispose<bool>(
  (ref) async =>
      (await LocalAuthentication().getAvailableBiometrics()).isNotEmpty,
);

/// What is left to the user whose fingerprint or face is not recognised.
enum BiometricFallback {
  /// The code of the app.
  code,

  /// The screen lock of the device: without a code, an injured finger or a
  /// broken sensor would otherwise keep the budget shut for good.
  deviceLock,

  none,
}

Future<bool> _askBiometrics(BiometricFallback fallback) async {
  try {
    return await LocalAuthentication().authenticate(
      localizedReason: l10n.settingsBiometricsReason,
      authMessages: [
        AndroidAuthMessages(
          signInTitle: l10n.settingsLocked,
          signInHint: l10n.settingsBiometricsHint,
          cancelButton: fallback == BiometricFallback.code
              ? l10n.settingsUseCode
              : l10n.commonCancel,
        ),
        IOSAuthMessages(
          localizedFallbackTitle: switch (fallback) {
            BiometricFallback.code => l10n.settingsUseCode,
            // The words of the system.
            BiometricFallback.deviceLock => null,
            // Empty hides the button.
            BiometricFallback.none => '',
          },
        ),
      ],
      biometricOnly: fallback != BiometricFallback.deviceLock,
      sensitiveTransaction: false,
    );
  } on LocalAuthException {
    // Thrown for every way not to succeed, « Utiliser le code » included.
    return false;
  }
}

/// Asks for a fingerprint or a face; false unless the owner is recognised.
/// Overridden in tests.
final biometricPromptProvider =
    Provider<Future<bool> Function(BiometricFallback fallback)>(
      (ref) => _askBiometrics,
    );

/// Holds [child] behind the lock screen while the app is locked: at launch
/// when a lock is set, and when it comes back after staying away longer
/// than the delay chosen. [child] keeps its state meanwhile. Opening another
/// budget changes nothing to it: [AppLock] outlives the gate.
///
/// [child] has to hold the navigator: from inside a route, the gate would
/// leave the panels open above that route in sight.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> {
  late final _lock = ref.read(appLockProvider);
  late final AppLifecycleListener _lifecycle;

  bool get _locked => _lock.locked!;

  @override
  void initState() {
    super.initState();
    _lock.locked ??= ref.read(prefsProvider).locks;
    _lifecycle = AppLifecycleListener(onHide: _leave, onResume: _comeBack);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _leave() {
    // Once locked, time away changes nothing. Counting it would lock again
    // right after a biometric prompt that hid the app over the lock screen.
    if (_locked || !ref.read(prefsProvider).locks) return;
    _lock.left = ref.read(clockProvider)();
  }

  void _comeBack() {
    final left = _lock.left;
    _lock.left = null;
    if (left == null) return;
    final away = ref.read(clockProvider)().difference(left);
    if (away >= ref.read(prefsProvider).lockAfter.delay) {
      setState(() => _lock.locked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Offstage(
          offstage: _locked,
          child: TickerMode(
            enabled: !_locked,
            child: ExcludeFocus(excluding: _locked, child: widget.child),
          ),
        ),
        if (_locked)
          Positioned.fill(
            // The field of the code needs an overlay, and the one of the app
            // is out of sight.
            child: Overlay.wrap(
              child: FocusScope(
                child: LockScreen(
                  onUnlock: () => setState(() => _lock.locked = false),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Sends the back button of the system out of the app while it is locked,
/// where it would close what the lock hides. Has to be above the
/// [MaterialApp], which takes that button once nothing before it did.
class LockedBack extends ConsumerStatefulWidget {
  const LockedBack({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockedBack> createState() => _LockedBackState();
}

class _LockedBackState extends ConsumerState<LockedBack>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (ref.read(appLockProvider).locked != true) return false;
    unawaited(SystemNavigator.pop());
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Whether [code] is the one the preferences hold.
bool codeMatches(Preferences prefs, String code) {
  final hash = prefs.lockHash;
  final salt = prefs.lockSalt;
  return hash != null && salt != null && lockDigest(code, salt) == hash;
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _code = TextEditingController();
  String? _error;

  /// The fingerprint or the face did not open the app, or the user would
  /// rather type the code.
  bool _refused = false;

  @override
  void initState() {
    super.initState();
    // Only once per lock: asked again on each return to the front, a prompt
    // that pauses the app would never leave it.
    if (ref.read(prefsProvider).biometrics) unawaited(_ask());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final hasCode = ref.read(prefsProvider).lockHash != null;
    final known = await ref.read(biometricPromptProvider)(
      hasCode ? BiometricFallback.code : BiometricFallback.deviceLock,
    );
    if (!mounted) return;
    if (known) {
      widget.onUnlock();
    } else {
      setState(() => _refused = true);
    }
  }

  void _try() {
    if (codeMatches(ref.read(prefsProvider), _code.text)) {
      widget.onUnlock();
    } else {
      setState(() => _error = l10n.settingsWrongCode);
      _code.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final prefs = ref.watch(prefsProvider);
    final hasCode = prefs.lockHash != null;
    final typing = hasCode && (_refused || !prefs.biometrics);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: PcIcon(PcIcons.lock, size: 28, color: c.onAccent),
                    ),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.settingsLocked,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    typing
                        ? l10n.settingsLockedText
                        : hasCode
                        ? l10n.settingsBiometricsHint
                        : _refused
                        ? l10n.settingsLockedRefused
                        : l10n.settingsLockedDevice,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.textSecondary),
                  ),
                  if (typing) ...[
                    SecretField(
                      label: l10n.settingsCode,
                      controller: _code,
                      autofocus: true,
                      error: _error,
                      onSubmitted: (_) => _try(),
                    ),
                    PrimaryButton(label: l10n.settingsUnlock, onTap: _try),
                    if (prefs.biometrics)
                      SecondaryButton(
                        label: l10n.settingsBiometrics,
                        onTap: _ask,
                      ),
                  ] else ...[
                    PrimaryButton(label: l10n.settingsUnlock, onTap: _ask),
                    if (hasCode)
                      SecondaryButton(
                        label: l10n.settingsUseCode,
                        onTap: () => setState(() => _refused = true),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A code, or a password, typed without showing it nor letting the keyboard
/// learn it.
class SecretField extends StatelessWidget {
  const SecretField({
    super.key,
    required this.label,
    required this.controller,
    this.autofocus = false,
    this.error,
    this.onSubmitted,
    this.digits = true,
  });

  final String label;
  final TextEditingController controller;
  final bool autofocus;
  final String? error;
  final ValueChanged<String>? onSubmitted;

  /// The digits of a code rather than any text.
  final bool digits;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            keyboardType: digits ? TextInputType.number : null,
            inputFormatters: [
              if (digits) ...[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
            ],
            onSubmitted: onSubmitted,
            style: digits
                ? const TextStyle(fontSize: 18, letterSpacing: 6)
                : const TextStyle(fontSize: 14.5),
            decoration: fieldDecoration(context).copyWith(errorText: error),
          ),
        ),
      ],
    );
  }
}

/// Asks for a new code twice and locks the app with it.
Future<void> setLockCode(BuildContext context) {
  return showPanel(context, (context) => const _SetCode());
}

class _SetCode extends ConsumerStatefulWidget {
  const _SetCode();

  @override
  ConsumerState<_SetCode> createState() => _SetCodeState();
}

class _SetCodeState extends ConsumerState<_SetCode> {
  final _code = TextEditingController();
  final _again = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_code.text.length < 4) {
      setState(() => _error = l10n.settingsCodeShort);
      return;
    }
    if (_code.text != _again.text) {
      setState(() => _error = l10n.settingsCodeDiffers);
      return;
    }
    final random = Random.secure();
    final salt = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final prefs = ref.read(preferencesProvider.notifier);
    await prefs.set('lock_salt', salt);
    await prefs.set('lock_hash', lockDigest(_code.text, salt));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.settingsSetCode),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  l10n.settingsSetCodeText,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.colors.textSecondary,
                  ),
                ),
                SecretField(
                  label: l10n.settingsCode,
                  controller: _code,
                  autofocus: true,
                ),
                SecretField(
                  label: l10n.settingsCodeAgain,
                  controller: _again,
                  error: _error,
                  onSubmitted: (_) => _save(),
                ),
                PrimaryButton(label: l10n.settingsCodeSave, onTap: _save),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Asks for the code, then forgets it. Biometrics keep locking the app if
/// they did.
Future<void> removeLockCode(BuildContext context) {
  return showPanel(context, (context) => const _RemoveCode());
}

class _RemoveCode extends ConsumerStatefulWidget {
  const _RemoveCode();

  @override
  ConsumerState<_RemoveCode> createState() => _RemoveCodeState();
}

class _RemoveCodeState extends ConsumerState<_RemoveCode> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    if (!codeMatches(ref.read(prefsProvider), _code.text)) {
      setState(() => _error = l10n.settingsWrongCode);
      return;
    }
    final prefs = ref.read(preferencesProvider.notifier);
    // Nothing is enrolled any more: the code was all that opened the app.
    if (ref.read(prefsProvider).biometrics &&
        !await ref.read(biometricsEnrolledProvider.future)) {
      await prefs.set('biometrics', null);
    }
    await prefs.set('lock_hash', null);
    await prefs.set('lock_salt', null);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: l10n.settingsRemoveCode),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(
                l10n.settingsRemoveCodeText,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
              SecretField(
                label: l10n.settingsCode,
                controller: _code,
                autofocus: true,
                error: _error,
                onSubmitted: (_) => _remove(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: RowButton(
                  label: l10n.commonRemove,
                  tone: ButtonTone.dangerFill,
                  onTap: _remove,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
