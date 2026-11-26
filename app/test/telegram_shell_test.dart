import 'dart:async';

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

GoRouter _router() => GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => const Text('start'),
          routes: [
            GoRoute(
                path: 'details',
                builder: (context, state) => const Text('details')),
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
      builder: (context, child) =>
          TelegramShell(host: host, router: router, child: child!),
    );

void main() {
  testWidgets('tells Telegram the app is ready once', (tester) async {
    final host = _FakeTelegramHost();
    final router = _router();
    await tester.pumpWidget(_app(host, router));
    await tester.pumpWidget(_app(host, router));

    expect(host.readyCalls, 1);
  });

  testWidgets('shows Telegram back button only when a page can be closed',
      (tester) async {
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

  testWidgets('back button does nothing on the first page', (tester) async {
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
}
