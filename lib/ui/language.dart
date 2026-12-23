import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// The locale of the app for a system set to [locale]: French there gives
/// French, anything else English.
Locale appLocale(Locale? locale, Iterable<Locale> supported) =>
    Locale(locale?.languageCode == 'fr' ? 'fr' : 'en');

/// Rebuilds everything below [context]: a text or an amount written by a
/// plain function does not tell its widget when the language or the format
/// it reads changes.
void redrawBelow(BuildContext context) {
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  (context as Element).visitChildren(rebuild);
}

/// Keeps [l10n] on the locale of the app around it. It goes in the builder of
/// the [MaterialApp]: above the navigator, so that the panels already open
/// change language too.
class LanguageScope extends StatefulWidget {
  const LanguageScope({super.key, required this.child});

  final Widget child;

  @override
  State<LanguageScope> createState() => _LanguageScopeState();
}

class _LanguageScopeState extends State<LanguageScope> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (locale.languageCode == l10n.localeName) return;
    l10n = lookupAppLocalizations(locale);
    redrawBelow(context);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
