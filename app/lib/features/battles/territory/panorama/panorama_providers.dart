import 'dart:math';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import 'panorama_expedition.dart';
import '../territory_catalogue.dart';

final panoramaDocumentProvider =
    Provider((ref) => ref.watch(bundledContentProvider).panoramaDocument);

final panoramaCatalogueProvider = Provider((ref) {
  final document = ref.watch(panoramaDocumentProvider);
  final base = ref.watch(bundledContentProvider).territoryDocument;
  final originals =
      (base['locations'] as List<Object?>).cast<Map<String, Object?>>();
  final locations = <Map<String, Object?>>[];
  for (final value in (document['locations'] as List<Object?>)
      .cast<Map<String, Object?>>()) {
    final original = originals
        .where((room) => room['number'] == value['number'])
        .firstOrNull;
    locations.add({
      ...?original,
      ...?value['map'] as Map<String, Object?>?,
      'number': value['number'],
      'title': value['title'] ?? original?['title'],
      'panorama_url': '${document['source']}#${value['node']}',
      'explanation': original?['explanation'] ?? {'ru': '', 'en': ''},
      'picture': original?['picture'] ??
          {
            'changes': {'ru': '', 'en': ''}
          },
    });
  }
  return TerritoryCatalogue(
      {...base, 'locations': locations}, ref.watch(localeProvider));
});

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
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        targetWidth: 3072);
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
  Future<void> _writes = Future.value();
  @override
  PanoramaExpedition? build() {
    final preferences = ref.watch(preferencesProvider);
    final owner =
        ref.watch(sessionProvider.select((session) => session?.userId)) ??
            (kUseStubApi ? 'demo' : 'guest');
    final saved = preferences?.getString('anfilada.expedition.$owner');
    if (saved == null) return null;
    final count =
        (ref.watch(panoramaDocumentProvider)['locations'] as List<Object?>)
            .length;
    return PanoramaExpedition.fromJson(
        jsonDecode(saved) as Map<String, Object?>,
        roomCount: count);
  }

  Future<void> _save() async {
    final preferences = ref.read(preferencesProvider);
    final game = state;
    if (preferences == null || game == null) return;
    final owner =
        ref.read(sessionProvider)?.userId ?? (kUseStubApi ? 'demo' : 'guest');
    final snapshot = jsonEncode(game.toJson());
    final link = ref.keepAlive();
    try {
      await (_writes = _writes.catchError((Object _) {}).then((_) async {
        if (!await preferences.setString(
            'anfilada.expedition.$owner', snapshot)) {
          throw StateError('Could not save expedition');
        }
      }));
    } finally {
      link.close();
    }
  }

  Future<void> start(int roomCount) async {
    state = PanoramaExpedition.start(roomCount: roomCount, random: Random());
    await _save();
  }

  Future<void> answer(int guess) async {
    final game = state;
    if (game == null) return;
    final rooms = ref.read(panoramaCatalogueProvider).rooms;
    state = game.answer(
        rooms[guess].number == rooms[game.target].number ? game.target : guess);
    await _save();
  }

  Future<void> next() async {
    state = state?.next();
    await _save();
  }
}

final panoramaExpeditionProvider = NotifierProvider.autoDispose<
    PanoramaExpeditionNotifier,
    PanoramaExpedition?>(PanoramaExpeditionNotifier.new);
