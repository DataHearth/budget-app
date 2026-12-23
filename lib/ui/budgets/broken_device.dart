import 'package:material_ui/material_ui.dart';

import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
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
    title: Onboard.appName,
    debugShowCheckedModeBanner: false,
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
                        child: const Text(
                          BudgetsLabels.deviceBroken,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        BudgetsLabels.deviceBrokenText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: c.textSecondary,
                        ),
                      ),
                      PrimaryButton(
                        label: BudgetsLabels.deviceReset,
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
