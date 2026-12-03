import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/bundled_content.dart';
import 'core/providers.dart';
import 'core/session.dart';
import 'telegram/telegram_host.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bundle = await rootBundle.loadString(BundledContent.bundlePath);
  // A child signs in once: the session saved on the device is picked up at start.
  final session = kUseStubApi ? null : await SessionStore().load();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        bundledContentProvider
            .overrideWithValue(BundledContent.fromJsonString(bundle)),
        sessionProvider.overrideWith((ref) => session),
        preferencesProvider.overrideWithValue(preferences),
      ],
      child: AnfiladaApp(telegram: connectTelegram()),
    ),
  );
}
