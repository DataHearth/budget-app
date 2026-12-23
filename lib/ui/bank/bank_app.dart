import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../import/bank_api.dart';
import '../../import/bank_sync.dart';
import '../../import/rsa.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../import/import_screen.dart' show PickedStatement;
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';
import 'bank_widgets.dart';

Future<PickedStatement?> _pickKey() async {
  final desktop =
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows;
  final file = await openFile(
    acceptedTypeGroups: [
      // Phones pick by MIME type, and PEM files have none they agree on.
      if (desktop)
        XTypeGroup(label: l10n.bankKeyTypes, extensions: const ['pem']),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Overridden in tests, which cannot open the system's file dialog.
final bankKeyPickerProvider = Provider<Future<PickedStatement?> Function()>(
  (ref) => _pickKey,
);

enum _Test { ok, refused, inactive, redirect, unreachable, tooMany, incomplete }

/// Asks for one line of text in a panel. Completes with the text saved, or
/// null when the panel was closed.
Future<String?> editTextPanel(
  BuildContext context, {
  required String title,
  required String initial,
  required String hint,
  String? Function(String text)? validate,
}) {
  return showPanel<String>(
    context,
    (_) => _EditPanel(
      title: title,
      initial: initial,
      hint: hint,
      validate: validate,
    ),
  );
}

class _EditPanel extends StatefulWidget {
  const _EditPanel({
    required this.title,
    required this.initial,
    required this.hint,
    this.validate,
  });

  final String title;
  final String initial;
  final String hint;
  final String? Function(String text)? validate;

  @override
  State<_EditPanel> createState() => _EditPanelState();
}

class _EditPanelState extends State<_EditPanel> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    final error = widget.validate?.call(text);
    if (error != null) return setState(() => _error = error);
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: widget.title),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Semantics(
            label: widget.title,
            child: TextField(
              controller: _controller,
              autofocus: true,
              onSubmitted: (_) => _save(),
              style: const TextStyle(fontSize: 14).amount,
              decoration: fieldDecoration(
                context,
                hint: widget.hint,
              ).copyWith(errorText: _error),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: PrimaryButton(label: l10n.commonSave, onTap: _save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String? validateRedirect(String text) {
  final uri = Uri.tryParse(text);
  return uri == null || uri.scheme != 'https' || uri.host.isEmpty
      ? l10n.bankBadRedirect
      : null;
}

/// The application of the aggregator this device signs with: its id, its
/// key, the address banks return to, and a test of the whole.
class BankAppPane extends ConsumerStatefulWidget {
  const BankAppPane({super.key, required this.wide});

  final bool wide;

  @override
  ConsumerState<BankAppPane> createState() => _BankAppPaneState();
}

class _BankAppPaneState extends ConsumerState<BankAppPane> {
  var _testing = false;
  _Test? _test;
  var _keyError = false;
  var _copied = false;
  Timer? _copyTimer;

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _save(BankAppSettings Function(BankAppSettings) change) async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.saveBankApp(change(await repo.bankApp()));
    if (mounted) setState(() => _test = null);
  }

  Future<void> _editId(BankAppSettings app) async {
    final id = await editTextPanel(
      context,
      title: l10n.bankAppId,
      initial: app.id,
      hint: BankLabels.appIdHint,
    );
    if (id == null || id == app.id) return;
    await _save((a) => a.copyWith(id: id, forgetCheck: true));
  }

  Future<void> _editRedirect(BankAppSettings app) async {
    final url = await editTextPanel(
      context,
      title: l10n.bankRedirect,
      initial: app.redirectUrl,
      hint: l10n.bankRedirectHint,
      validate: validateRedirect,
    );
    if (url == null || url == app.redirectUrl) return;
    await _save((a) => a.copyWith(redirectUrl: url, forgetCheck: true));
  }

  Future<void> _loadKey() async {
    final file = await ref.read(bankKeyPickerProvider)();
    if (file == null || !mounted) return;
    final pem = utf8.decode(file.bytes, allowMalformed: true);
    try {
      parseRsaPrivateKey(pem);
    } on FormatException {
      setState(() => _keyError = true);
      return;
    }
    setState(() => _keyError = false);
    await _save(
      (a) => a.copyWith(pem: pem, keyName: file.name, forgetCheck: true),
    );
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    _copyTimer?.cancel();
    setState(() => _copied = true);
    _copyTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _runTest(BankAppSettings app) async {
    if (!app.complete) return setState(() => _test = _Test.incomplete);
    setState(() {
      _testing = true;
      _test = null;
    });
    _Test result;
    try {
      final application = await ref.read(bankSyncProvider).check();
      result = !application.active
          ? _Test.inactive
          : !application.redirectUrls.contains(app.redirectUrl.trim())
          ? _Test.redirect
          : _Test.ok;
    } on BankApiException catch (e) {
      result = switch (e.problem) {
        BankProblem.refused || BankProblem.rejected => _Test.refused,
        BankProblem.tooMany => _Test.tooMany,
        BankProblem.unreachable => _Test.unreachable,
      };
    }
    if (mounted) {
      setState(() {
        _testing = false;
        _test = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final app = ref.watch(bankDeviceProvider).value?.app;
    if (app == null) return const SizedBox();
    final hasKey = app.key != null;

    Widget row({
      required String label,
      required Widget value,
      required List<Widget> actions,
      bool last = false,
    }) => Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [CapsLabel(label), value],
            ),
          ),
          ...actions,
        ],
      ),
    );

    Text mono(String text, {bool muted = false}) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 14,
        color: muted ? c.textTertiary : c.text,
      ).amount,
    );

    final (testText, testColor) = switch (_test) {
      null => (null, c.ok),
      _Test.ok => (l10n.bankAccepted, c.ok),
      _Test.refused => (l10n.bankTestRefused, c.bad),
      _Test.inactive => (l10n.bankTestInactive, c.bad),
      _Test.redirect => (l10n.bankTestRedirect, c.warn),
      _Test.unreachable => (l10n.bankTestUnreachable, c.warn),
      _Test.tooMany => (l10n.bankTestTooMany, c.warn),
      _Test.incomplete => (l10n.bankIncomplete, c.warn),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (widget.wide)
          Semantics(
            header: true,
            child: Text(
              l10n.bankAppTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
        Text(
          l10n.bankAppIntro,
          style: TextStyle(fontSize: 13.5, height: 1.5, color: c.textSecondary),
        ),
        BankSection(
          spacing: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          children: [
            row(
              label: l10n.bankAppId,
              value: app.id.isEmpty
                  ? mono(l10n.bankNotSet, muted: true)
                  : mono(app.id),
              actions: [
                TextAction(
                  label: app.id.isEmpty ? l10n.bankFill : l10n.commonEdit,
                  semanticLabel: l10n.commonLabelValue(
                    app.id.isEmpty ? l10n.bankFill : l10n.commonEdit,
                    l10n.bankAppId,
                  ),
                  onTap: () => _editId(app),
                ),
              ],
            ),
            row(
              label: l10n.bankKey,
              value: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      hasKey
                          ? mono(app.keyName)
                          : mono(l10n.bankNoKey, muted: true),
                      if (hasKey)
                        BankTag(
                          l10n.bankKeyLoaded,
                          icon: PcIcons.check,
                          fg: c.ok,
                          bg: c.okBackground,
                        ),
                    ],
                  ),
                  if (_keyError)
                    Text(
                      l10n.bankBadKey,
                      style: TextStyle(fontSize: 12.5, color: c.bad),
                    ),
                ],
              ),
              actions: [
                TextAction(
                  label: hasKey ? l10n.bankReplace : l10n.bankLoad,
                  semanticLabel: l10n.commonLabelValue(
                    hasKey ? l10n.bankReplace : l10n.bankLoad,
                    l10n.bankKey,
                  ),
                  icon: PcIcons.upload,
                  onTap: _loadKey,
                ),
              ],
            ),
            row(
              last: true,
              label: l10n.bankRedirect,
              value: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  app.redirectUrl.isEmpty
                      ? mono(l10n.bankNotSet, muted: true)
                      : Text(
                          app.redirectUrl,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13).amount,
                        ),
                  Text(
                    l10n.bankRedirectText,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: c.textTertiary,
                    ),
                  ),
                ],
              ),
              actions: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    TextAction(
                      label: app.redirectUrl.isEmpty
                          ? l10n.bankFill
                          : l10n.commonEdit,
                      semanticLabel: l10n.commonLabelValue(
                        app.redirectUrl.isEmpty
                            ? l10n.bankFill
                            : l10n.commonEdit,
                        l10n.bankRedirect,
                      ),
                      onTap: () => _editRedirect(app),
                    ),
                    if (app.redirectUrl.isNotEmpty)
                      TextAction(
                        label: _copied ? l10n.bankCopied : l10n.bankCopy,
                        icon: _copied ? PcIcons.check : PcIcons.note,
                        onTap: () => _copy(app.redirectUrl),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
        BankSection(
          spacing: 10,
          children: [
            BankHeading(l10n.bankEnvironment, text: l10n.bankEnvironmentText),
            Row(
              children: [
                switch (app.environment) {
                  BankEnvironment.production => BankTag(
                    l10n.bankProduction,
                    fg: c.ok,
                    bg: c.okBackground,
                  ),
                  BankEnvironment.sandbox => BankTag(
                    l10n.bankSandbox,
                    fg: c.info,
                    bg: c.infoBackground,
                  ),
                  null => BankTag(
                    l10n.bankEnvironmentUnknown,
                    fg: c.textSecondary,
                    bg: c.surfaceMuted,
                  ),
                },
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SyncButton(
              label: _testing ? l10n.bankTesting : l10n.bankTest,
              busy: _testing,
              expand: false,
              onTap: () => _runTest(app),
            ),
            if (testText != null)
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    PcIcon(
                      _test == _Test.ok ? PcIcons.check : PcIcons.warn,
                      size: 16,
                      color: testColor,
                    ),
                    Flexible(
                      child: Text(
                        testText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: testColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
