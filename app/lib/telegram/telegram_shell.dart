import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'telegram_host.dart';

/// Connects the app shell to Telegram's own header and back button.
class TelegramShell extends StatefulWidget {
  const TelegramShell({
    super.key,
    required this.host,
    required this.router,
    required this.child,
  });

  final TelegramHost host;
  final GoRouter router;
  final Widget child;

  @override
  State<TelegramShell> createState() => _TelegramShellState();
}

class _TelegramShellState extends State<TelegramShell> {
  Color? _background;
  bool? _backButtonVisible;

  @override
  void initState() {
    super.initState();
    widget.host.onBackButtonPressed(() {
      if (widget.router.canPop()) widget.router.pop();
    });
    // Pushes reach the delegate's page stack only after the next frame.
    widget.router.routeInformationProvider
        .addListener(_checkBackButtonAfterFrame);
    widget.router.routerDelegate.addListener(_showBackButtonWhenPoppable);
    _showBackButtonWhenPoppable();
    widget.host.ready();
  }

  @override
  void dispose() {
    widget.router.routeInformationProvider
        .removeListener(_checkBackButtonAfterFrame);
    widget.router.routerDelegate.removeListener(_showBackButtonWhenPoppable);
    super.dispose();
  }

  void _checkBackButtonAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showBackButtonWhenPoppable();
    });
  }

  void _showBackButtonWhenPoppable() {
    final visible = widget.router.canPop();
    if (visible == _backButtonVisible) return;
    _backButtonVisible = visible;
    widget.host.setBackButtonVisible(visible);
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
