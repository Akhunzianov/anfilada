import 'dart:async';

import 'package:anfilada/core/router.dart';
import 'package:anfilada/telegram/telegram_host.dart';
import 'package:anfilada/telegram/telegram_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTelegramHost implements TelegramHost {
  int readyCalls = 0;
  final List<Color> colors = [];
  final List<bool> backButtonStates = [];
  void Function()? pressBackButton;

  @override
  void ready() => readyCalls++;

  @override
  void setColors(Color background) => colors.add(background);

  @override
  void setBackButtonVisible(bool visible) => backButtonStates.add(visible);

  @override
  void onBackButtonPressed(void Function() callback) =>
      pressBackButton = callback;
}

class _GuardedPage extends StatelessWidget {
  const _GuardedPage({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: const Text('guarded'));
}

String? _parents(String path) => switch (path) {
      '/section' || '/guarded' => '/',
      _ => null,
    };

GoRouter _router({VoidCallback? onGuardedBack}) => GoRouter(routes: [
      ShellRoute(builder: (context, state, child) => child, routes: [
        GoRoute(
            path: '/',
            builder: (context, state) => const Text('start'),
            routes: [
              GoRoute(
                  path: 'details',
                  builder: (context, state) => const Text('details')),
            ]),
        GoRoute(
            path: '/section',
            builder: (context, state) => const Text('section')),
        GoRoute(
            path: '/guarded',
            builder: (context, state) =>
                _GuardedPage(onBack: onGuardedBack ?? () {})),
      ]),
    ]);

Widget _app(TelegramHost host, GoRouter router, {ThemeMode? mode}) =>
    MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(scaffoldBackgroundColor: const Color(0xFFFFF4E0)),
      darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF1A1420)),
      themeMode: mode ?? ThemeMode.light,
      builder: (context, child) => TelegramShell(
          host: host, router: router, parentLocation: _parents, child: child!),
    );

void main() {
  testWidgets('tells Telegram the app is ready once', (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));
    await tester.pumpWidget(_app(host, router));

    expect(host.readyCalls, 1);
  });

  testWidgets('back button closes a pushed page', (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));
    expect(host.backButtonStates, [false]);

    unawaited(router.push('/details'));
    await tester.pumpAndSettle();
    expect(find.text('details'), findsOneWidget);
    expect(host.backButtonStates, [false, true]);

    host.pressBackButton!();
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(host.backButtonStates, [false, true, false]);
  });

  testWidgets('back button follows the screen\'s own back control after go',
      (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));

    router.go('/section');
    await tester.pumpAndSettle();
    expect(host.backButtonStates.last, isTrue);

    host.pressBackButton!();
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
    expect(host.backButtonStates.last, isFalse);
  });

  testWidgets('a screen that guards leaving decides what back does',
      (tester) async {
    final host = _FakeTelegramHost();
    var guardedBacks = 0;
    final router = _router(onGuardedBack: () => guardedBacks++);
    await tester.pumpWidget(_app(host, router));
    router.go('/guarded');
    await tester.pumpAndSettle();

    host.pressBackButton!();
    await tester.pumpAndSettle();

    expect(guardedBacks, 1);
    expect(find.text('guarded'), findsOneWidget);
  });

  testWidgets('back button does nothing on a top-level screen', (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));

    host.pressBackButton!();
    await tester.pumpAndSettle();

    expect(find.text('start'), findsOneWidget);
  });

  testWidgets('paints Telegram header with the current app background',
      (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));
    await tester.pumpWidget(_app(host, router, mode: ThemeMode.dark));
    await tester.pumpAndSettle();

    expect(host.colors.first, const Color(0xFFFFF4E0));
    expect(host.colors.last, const Color(0xFF1A1420));
  });

  test('parent locations mirror the screens\' own back controls', () {
    expect(parentLocation('/where'), isNull);
    expect(parentLocation('/rest'), isNull);
    expect(parentLocation('/profile'), '/rest');
    expect(parentLocation('/adventures/museum'), '/rest');
    expect(parentLocation('/story/home'), '/adventures/home');
    expect(parentLocation('/solutions/museum/2'), '/adventures/museum');
    expect(parentLocation('/shop'), '/profile');
    expect(parentLocation('/notebook/vase'), '/notebook');
    expect(parentLocation('/notebook/vase/practice'), '/notebook/vase');
    expect(parentLocation('/mission/3/album'), '/missions');
    expect(parentLocation('/studio/gallery'), '/studio');
  });
}
