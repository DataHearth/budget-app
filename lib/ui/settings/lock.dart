import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/backup.dart';
import '../../app/preferences.dart';
import '../../app/providers.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import 'settings_widgets.dart';

/// Holds [child] behind the lock screen while the app is locked: at launch
/// when a code is set, and when it comes back after staying away longer
/// than the delay chosen. [child] keeps its state meanwhile.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  late var _locked = ref.read(prefsProvider).lockHash != null;
  DateTime? _left;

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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final prefs = ref.read(prefsProvider);
    if (prefs.lockHash == null) return;
    final now = ref.read(clockProvider)();
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _left ??= now;
      case AppLifecycleState.resumed:
        final left = _left;
        _left = null;
        if (left != null && now.difference(left) >= prefs.lockAfter.delay) {
          setState(() => _locked = true);
        }
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Offstage(
          offstage: _locked,
          child: TickerMode(enabled: !_locked, child: widget.child),
        ),
        if (_locked)
          Positioned.fill(
            child: LockScreen(onUnlock: () => setState(() => _locked = false)),
          ),
      ],
    );
  }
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

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _try() {
    if (codeMatches(ref.read(prefsProvider), _code.text)) {
      widget.onUnlock();
    } else {
      setState(() => _error = Prefs.wrongCode);
      _code.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                      Prefs.locked,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    Prefs.lockedText,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.textSecondary),
                  ),
                  _CodeField(
                    label: Prefs.code,
                    controller: _code,
                    autofocus: true,
                    error: _error,
                    onSubmitted: (_) => _try(),
                  ),
                  PrimaryButton(label: Prefs.unlock, onTap: _try),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CodeField extends StatelessWidget {
  const _CodeField({
    required this.label,
    required this.controller,
    this.autofocus = false,
    this.error,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final bool autofocus;
  final String? error;
  final ValueChanged<String>? onSubmitted;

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
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            onSubmitted: onSubmitted,
            style: const TextStyle(fontSize: 18, letterSpacing: 6),
            decoration: fieldDecoration(context).copyWith(errorText: error),
          ),
        ),
      ],
    );
  }
}

/// Asks for a new code twice and turns the lock on with it.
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
      setState(() => _error = Prefs.codeShort);
      return;
    }
    if (_code.text != _again.text) {
      setState(() => _error = Prefs.codeDiffers);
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
        const PanelHeader(title: Prefs.setCode),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  Prefs.setCodeText,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.colors.textSecondary,
                  ),
                ),
                _CodeField(
                  label: Prefs.code,
                  controller: _code,
                  autofocus: true,
                ),
                _CodeField(
                  label: Prefs.codeAgain,
                  controller: _again,
                  error: _error,
                  onSubmitted: (_) => _save(),
                ),
                PrimaryButton(label: Prefs.codeSave, onTap: _save),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Asks for the code, then turns the lock off.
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
      setState(() => _error = Prefs.wrongCode);
      return;
    }
    final prefs = ref.read(preferencesProvider.notifier);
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
        const PanelHeader(title: Prefs.removeCode),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Text(
                Prefs.removeCodeText,
                style: TextStyle(
                  fontSize: 14,
                  color: context.colors.textSecondary,
                ),
              ),
              _CodeField(
                label: Prefs.code,
                controller: _code,
                autofocus: true,
                error: _error,
                onSubmitted: (_) => _remove(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: RowButton(
                  label: Prefs.removeConfirm,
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
