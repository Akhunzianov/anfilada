import 'dart:js_interop';
import 'dart:ui' show Color;

import 'telegram_host.dart';

@JS('Telegram')
external _Telegram? get _telegram;

extension type _Telegram._(JSObject _) implements JSObject {
  @JS('WebApp')
  external _WebApp? get webApp;
}

extension type _WebApp._(JSObject _) implements JSObject {
  external JSString get initData;
  external JSBoolean isVersionAtLeast(JSString version);
  external void ready();
  external void expand();
  external void disableVerticalSwipes();
  external void setHeaderColor(JSString color);
  external void setBackgroundColor(JSString color);
  external void setBottomBarColor(JSString color);
  @JS('BackButton')
  external _BackButton get backButton;
}

extension type _BackButton._(JSObject _) implements JSObject {
  external void show();
  external void hide();
  external void onClick(JSFunction callback);
}

/// Telegram's script defines `Telegram.WebApp` in any browser; only a real launch
/// carries signed init data.
TelegramHost? connectTelegram() {
  final webApp = _telegram?.webApp;
  if (webApp == null || webApp.initData.toDart.isEmpty) return null;
  return _WebTelegramHost(webApp);
}

class _WebTelegramHost implements TelegramHost {
  _WebTelegramHost(this._webApp);

  final _WebApp _webApp;

  bool _atLeast(String version) =>
      _webApp.isVersionAtLeast(version.toJS).toDart;

  @override
  void ready() {
    _webApp.ready();
    _webApp.expand();
    if (_atLeast('7.7')) _webApp.disableVerticalSwipes();
  }

  @override
  void setColors(Color background) {
    if (!_atLeast('6.1')) return;
    final hex =
        '#${(background.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
            .toJS;
    _webApp.setHeaderColor(hex);
    _webApp.setBackgroundColor(hex);
    if (_atLeast('7.10')) _webApp.setBottomBarColor(hex);
  }

  @override
  void setBackButtonVisible(bool visible) {
    if (!_atLeast('6.1')) return;
    visible ? _webApp.backButton.show() : _webApp.backButton.hide();
  }

  @override
  void onBackButtonPressed(void Function() callback) {
    if (!_atLeast('6.1')) return;
    _webApp.backButton.onClick(callback.toJS);
  }
}
