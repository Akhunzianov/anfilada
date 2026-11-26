import 'dart:ui' show Color;

export 'telegram_host_stub.dart'
    if (dart.library.js_interop) 'telegram_host_web.dart';

/// The Telegram client around the app when it runs as a Telegram Mini App.
abstract class TelegramHost {
  /// Tells Telegram the first frame is ready, opens the app to full height and stops
  /// vertical drags (map, panoramas, drawing) from closing it.
  void ready();

  void setColors(Color background);

  void setBackButtonVisible(bool visible);

  void onBackButtonPressed(void Function() callback);
}
