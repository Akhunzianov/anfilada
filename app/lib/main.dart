import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/bundled_content.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bundle = await rootBundle.loadString(BundledContent.bundlePath);
  runApp(
    ProviderScope(
      overrides: [
        bundledContentProvider
            .overrideWithValue(BundledContent.fromJsonString(bundle)),
      ],
      child: const AnfiladaApp(),
    ),
  );
}
