import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool get photoPickerSupported =>
    defaultTargetPlatform == TargetPlatform.android;

Future<Uint8List?> pickQuestPhoto({required bool camera}) =>
    const MethodChannel(
      'anfilada/photos',
    ).invokeMethod<Uint8List>(camera ? 'camera' : 'gallery');
