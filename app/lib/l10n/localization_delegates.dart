import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

// gen-l10n still includes the legacy SDK design delegates in its generated list.
const appLocalizationDelegates = [
  AppL10n.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
