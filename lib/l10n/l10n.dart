import 'app_localizations.dart';
import 'app_localizations_fr.dart';

export 'app_localizations.dart';

/// The texts of the app, in the language it shows. Most of the code that
/// needs one has no BuildContext, so it is read from here rather than from a
/// `Localizations` widget; the widgets redraw when it changes.
AppLocalizations l10n = AppLocalizationsFr();
