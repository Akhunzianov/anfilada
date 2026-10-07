import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import 'panorama_expedition.dart';

final panoramaDocumentProvider =
    Provider((ref) => ref.watch(bundledContentProvider).panoramaDocument);

final panoramaImagesProvider =
    FutureProvider.autoDispose<List<ui.Image>>((ref) async {
  final document = ref.watch(panoramaDocumentProvider);
  final images = <ui.Image>[];
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    for (final image in images) {
      image.dispose();
    }
    images.clear();
  });
  for (final value in document['locations']! as List<Object?>) {
    final room = value! as Map<String, Object?>;
    final data = await rootBundle.load(room['asset']! as String);
    if (disposed) throw StateError('Panorama loading cancelled');
    final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    ui.Image image;
    try {
      image = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
    if (disposed) {
      image.dispose();
      throw StateError('Panorama loading cancelled');
    }
    if (image.width != image.height * 6) {
      image.dispose();
      throw const FormatException('Expected a six-face cube atlas');
    }
    images.add(image);
  }
  return List.unmodifiable(images);
});

class PanoramaExpeditionNotifier
    extends AutoDisposeNotifier<PanoramaExpedition?> {
  @override
  PanoramaExpedition? build() => null;

  void start(int roomCount) {
    state = PanoramaExpedition.start(roomCount: roomCount, random: Random());
  }

  void answer(int guess) {
    state = state?.answer(guess);
  }

  void next() {
    state = state?.next();
  }
}

final panoramaExpeditionProvider = NotifierProvider.autoDispose<
    PanoramaExpeditionNotifier,
    PanoramaExpedition?>(PanoramaExpeditionNotifier.new);
