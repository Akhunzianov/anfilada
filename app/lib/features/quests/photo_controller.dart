import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../activities/image_similarity.dart';
import '../activities/photo_similarity.dart';

class PhotoTarget {
  const PhotoTarget(this.picture, this.hall, {this.description = ""});
  final Picture picture;
  final Hall hall;
  final String description;
}

final photoTargetsProvider = Provider.family<List<PhotoTarget>, String>((
  ref,
  slug,
) {
  final content = ref.watch(bundledContentProvider);
  final locale = ref.watch(localeProvider);
  final course = content.course(slug, locale, {});
  final descriptions = {
    for (final quest in content.quests(slug, locale))
      if (quest.mode == QuestMode.hall &&
          quest.picture != null &&
          quest.photoDescription != null)
        quest.picture!.asset: quest.photoDescription!,
  };
  final seen = <String>{};
  return [
    for (final hall in course?.halls ?? const <Hall>[])
      for (final picture in hall.pictures)
        if (descriptions.containsKey(picture.asset) && seen.add(picture.asset))
          PhotoTarget(picture, hall, description: descriptions[picture.asset]!),
  ];
});

typedef PhotoMatch = ({double score, bool correct});

PhotoMatch classifyPhoto(Map<String, double> scores, String target) {
  final score = scores[target] ?? 0;
  final others = scores.entries
      .where((entry) => entry.key != target)
      .map((entry) => entry.value);
  final next = others.fold<double>(
    0,
    (best, value) => value > best ? value : best,
  );
  return (score: score, correct: score >= 60 && score - next >= 15);
}

Future<PhotoMatch> compareQuestPhoto(
  Uint8List samples,
  List<PhotoTarget> targets,
  String target,
) async {
  final scores = <String, double>{};
  for (final item in targets) {
    final bytes = await rootBundle.load(item.picture.asset);
    final image = await decodeComparisonImage(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      scores[item.picture.asset] = photoSimilarity(
        await imageSamples(image),
        samples,
      );
    } finally {
      image.dispose();
    }
  }
  return classifyPhoto(scores, target);
}

final photoOwnerProvider = progressOwnerProvider;
final photoScoresProvider = StateProvider<Map<String, double>>((ref) {
  final owner = ref.watch(photoOwnerProvider);
  final saved =
      ref.watch(preferencesProvider)?.getString('anfilada.photos.$owner');
  final scores = saved == null
      ? <String, double>{}
      : (jsonDecode(saved) as Map<String, Object?>).map(
          (key, value) => MapEntry(key, (value as num).toDouble()),
        );
  for (final entry in ref.watch(progressScoresProvider('photo')).entries) {
    if (entry.value > (scores[entry.key] ?? 0)) scores[entry.key] = entry.value;
  }
  return scores;
});

final savePhotoScoreProvider = Provider<Future<void> Function(String, double)>((
  ref,
) {
  final owner = ref.watch(photoOwnerProvider);
  return (asset, score) async {
    final previous = ref.read(photoScoresProvider);
    final updated = {
      ...previous,
      asset: score > (previous[asset] ?? 0) ? score : previous[asset]!,
    };
    final preferences = ref.read(preferencesProvider);
    if (preferences != null &&
        !await preferences.setString(
          'anfilada.photos.$owner',
          jsonEncode(updated),
        )) {
      throw StateError('Photo result could not be saved');
    }
    await ref.read(recordProgressProvider)('photo', asset, score);
    if (owner == ref.read(photoOwnerProvider)) {
      ref.read(photoScoresProvider.notifier).state = updated;
    }
  };
});
