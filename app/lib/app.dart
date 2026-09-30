import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/providers.dart';
import 'core/router.dart';
import 'design/tokens.dart';
import 'l10n/app_localizations.dart';

class AnfiladaApp extends ConsumerStatefulWidget {
  const AnfiladaApp({super.key});

  @override
  ConsumerState<AnfiladaApp> createState() => _AnfiladaAppState();
}

class _AnfiladaAppState extends ConsumerState<AnfiladaApp> {
  // Built once: recreating the router on every rebuild would reset the navigation stack.
  late final GoRouter _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'Anfilada',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: _router,
      locale: Locale(locale),
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: const [
        AppL10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
