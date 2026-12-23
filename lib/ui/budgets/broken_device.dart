import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../language.dart';
import '../panel.dart';

/// In place of the app when the database of the device cannot be read: no
/// budget is open, nor any preference known.
class BrokenDeviceApp extends StatefulWidget {
  const BrokenDeviceApp({super.key, required this.onReset});

  /// Starts the app over on new preferences.
  final Future<void> Function() onReset;

  @override
  State<BrokenDeviceApp> createState() => _BrokenDeviceAppState();
}

class _BrokenDeviceAppState extends State<BrokenDeviceApp> {
  var _busy = false;

  Future<void> _reset() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onReset();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: AppLocalizations.supportedLocales,
    localeResolutionCallback: appLocale,
    builder: (context, child) => LanguageScope(child: child!),
    theme: peculeTheme(brightness: Brightness.light),
    darkTheme: peculeTheme(brightness: Brightness.dark),
    home: Builder(
      builder: (context) {
        final c = context.colors;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Center(
                        child: PcIcon(PcIcons.warn, size: 32, color: c.warn),
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.budgetsDeviceBroken,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        l10n.budgetsDeviceBrokenText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: c.textSecondary,
                        ),
                      ),
                      PrimaryButton(
                        label: l10n.budgetsDeviceReset,
                        onTap: _reset,
                        busy: _busy,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
