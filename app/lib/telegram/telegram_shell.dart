import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'telegram_host.dart';

/// Connects the app shell to Telegram's own header and back button.
class TelegramShell extends StatefulWidget {
  const TelegramShell({
    super.key,
    required this.host,
    required this.router,
    required this.parentLocation,
    required this.child,
  });

  final TelegramHost host;
  final GoRouter router;

  /// Where the current screen's own back control leads, or null at the top level.
  final String? Function(String path) parentLocation;
  final Widget child;

  @override
  State<TelegramShell> createState() => _TelegramShellState();
}

class _TelegramShellState extends State<TelegramShell> {
  Color? _background;
  bool? _backButtonVisible;

  GoRouterDelegate get _delegate => widget.router.routerDelegate;

  @override
  void initState() {
    super.initState();
    widget.host.onBackButtonPressed(_goBack);
    // Navigation reaches the delegate's page stack only after the next frame.
    widget.router.routeInformationProvider
        .addListener(_checkBackButtonAfterFrame);
    _delegate.addListener(_updateBackButton);
    _updateBackButton();
    widget.host.ready();
  }

  @override
  void dispose() {
    widget.router.routeInformationProvider
        .removeListener(_checkBackButtonAfterFrame);
    _delegate.removeListener(_updateBackButton);
    super.dispose();
  }

  String get _path => _delegate.currentConfiguration.uri.path;

  void _checkBackButtonAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateBackButton();
    });
  }

  void _updateBackButton() {
    final visible =
        widget.router.canPop() || widget.parentLocation(_path) != null;
    if (visible == _backButtonVisible) return;
    _backButtonVisible = visible;
    widget.host.setBackButtonVisible(visible);
  }

  /// Behaves like the system back button first, so screens that guard leaving
  /// (unsaved story answers, drawings) still decide; otherwise follows the screen's
  /// own back control.
  Future<void> _goBack() async {
    if (await _delegate.popRoute()) return;
    final screen = _innermostShellNavigator();
    if (screen != null && await screen.maybePop()) return;
    final parent = widget.parentLocation(_path);
    if (parent != null) widget.router.go(parent);
  }

  /// go_router only asks a shell's navigator when it holds more than one page, so a
  /// single guarded page inside a shell would otherwise never hear about back.
  NavigatorState? _innermostShellNavigator() {
    NavigatorState? navigator;
    RouteMatchBase match = _delegate.currentConfiguration.matches.last;
    while (match is ShellRouteMatch) {
      navigator = match.navigatorKey.currentState;
      match = match.matches.last;
    }
    if (navigator == null ||
        !(ModalRoute.of(navigator.context)?.isCurrent ?? true)) {
      return null;
    }
    return navigator;
  }

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    if (background != _background) {
      _background = background;
      widget.host.setColors(background);
    }
    return widget.child;
  }
}
