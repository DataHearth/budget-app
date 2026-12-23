import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/preferences.dart';
import '../../app/sealed_backup.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../panel.dart';
import 'lock.dart';

/// Asks for a new password twice and encrypts the next backups with it.
Future<void> setBackupPassword(BuildContext context) {
  return showPanel(context, (context) => const _SetPassword());
}

class _SetPassword extends ConsumerStatefulWidget {
  const _SetPassword();

  @override
  ConsumerState<_SetPassword> createState() => _SetPasswordState();
}

class _SetPasswordState extends ConsumerState<_SetPassword> {
  final _password = TextEditingController();
  final _again = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_password.text.length < 8) {
      setState(() => _error = l10n.settingsPasswordShort);
      return;
    }
    if (_password.text != _again.text) {
      setState(() => _error = l10n.settingsPasswordDiffers);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    final key = await BackupKey.create(_password.text);
    // Closed meanwhile: the user gave up.
    if (!mounted) return;
    await ref
        .read(preferencesProvider.notifier)
        .set('backup_key', jsonEncode(key));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: l10n.settingsSetPassword,
      text: l10n.settingsSetPasswordText,
      children: [
        SecretField(
          label: l10n.settingsPassword,
          controller: _password,
          autofocus: true,
          digits: false,
        ),
        SecretField(
          label: l10n.settingsPasswordAgain,
          controller: _again,
          error: _error,
          onSubmitted: (_) => _save(),
          digits: false,
        ),
        PrimaryButton(
          label: l10n.settingsPasswordSave,
          onTap: _save,
          busy: _busy,
        ),
      ],
    );
  }
}

/// The backup [bytes] hold, once its password is given if it is encrypted;
/// null when the user gives up. Throws a [BackupException] when it cannot be
/// restored.
Future<Map<String, Object?>?> openBackup(
  BuildContext context,
  List<int> bytes,
) async {
  final file = readBackup(bytes);
  if (!isSealed(file)) return file;
  return showPanel(context, (context) => _AskPassword(file));
}

class _AskPassword extends StatefulWidget {
  const _AskPassword(this.file);

  final Map<String, Object?> file;

  @override
  State<_AskPassword> createState() => _AskPasswordState();
}

class _AskPasswordState extends State<_AskPassword> {
  final _password = TextEditingController();
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _busy = true;
    });
    final backup = await unsealBackup(widget.file, _password.text);
    if (!mounted) return;
    if (backup != null) return Navigator.of(context).pop(backup);
    setState(() {
      _error = l10n.settingsWrongPassword;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: l10n.settingsRestoreSealed,
      text: l10n.settingsRestoreSealedText,
      children: [
        SecretField(
          label: l10n.settingsPassword,
          controller: _password,
          autofocus: true,
          error: _error,
          onSubmitted: (_) => _open(),
          digits: false,
        ),
        PrimaryButton(
          label: l10n.settingsRestoreOpen,
          onTap: _open,
          busy: _busy,
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.text,
    required this.children,
  });

  final String title;
  final String text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: title),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.colors.textSecondary,
                  ),
                ),
                ...children,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
