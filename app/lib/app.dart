import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/providers.dart';
import 'core/progress_sync.dart';
import 'core/router.dart';
import 'design/tokens.dart';
import 'l10n/app_localizations.dart';
import 'l10n/localization_delegates.dart';
import 'telegram/telegram_host.dart';
import 'telegram/telegram_shell.dart';

class AnfiladaApp extends ConsumerStatefulWidget {
  const AnfiladaApp({super.key, this.telegram});

  /// Present only when Telegram launched the app as a Mini App.
  final TelegramHost? telegram;

  @override
  ConsumerState<AnfiladaApp> createState() => _AnfiladaAppState();
}

class _AnfiladaAppState extends ConsumerState<AnfiladaApp> {
  /// Fires when the user signs in or out, so the router re-checks where they belong.
  final ValueNotifier<int> _authChanges = ValueNotifier(0);

  // Built once: recreating the router on every rebuild would reset the navigation stack.
  late final GoRouter _router = buildRouter(
    needsSignIn: () => !kUseStubApi && ref.read(sessionProvider) == null,
    authChanges: _authChanges,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(sessionProvider) != null) {
        ref.read(progressSyncProvider.notifier).sync();
      }
    });
  }

  @override
  void dispose() {
    _authChanges.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(signedInUserEpochProvider, (_, __) {
      _authChanges.value++;
      if (ref.read(sessionProvider) != null) {
        ref.read(progressSyncProvider.notifier).sync();
      }
    });
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'Anfilada',
      builder: (context, child) {
        final page = child ?? const SizedBox.shrink();
        final telegram = widget.telegram;
        return Theme(
            data: adaptAppTheme(
                Theme.of(context), MediaQuery.sizeOf(context).width),
            child: telegram == null
                ? page
                : TelegramShell(
                    host: telegram,
                    router: _router,
                    parentLocation: parentLocation,
                    child: page));
      },
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: _router,
      locale: Locale(locale),
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: appLocalizationDelegates,
    );
  }
}
