import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers.dart';
import '../../../core/progress_sync.dart';
import '../../../core/models.dart';
import '../domain/story.dart';
import '../../expeditions/expedition_plan.dart';

class StoryProgressStore {
  StoryProgressStore(this.preferences, this.owner,
      {this.museumId = 'hermitage',
      this.storyIds = const {},
      this.versions = const {},
      this.previousEndSteps = const {}});
  final SharedPreferences? preferences;
  final String owner;
  final String museumId;
  final Map<StoryLocation, String> storyIds;
  final Map<StoryLocation, int> versions;
  final Map<StoryLocation, int> previousEndSteps;
  final Map<StoryLocation, StoryCheckpoint> _memory = {};
  String key(StoryLocation location) =>
      'anfilada.story.v2.$owner.$museumId.${storyIds[location] ?? location.name}.${versions[location] ?? 1}';
  StoryCheckpoint load(StoryLocation location) {
    var raw = preferences?.getString(key(location)) ??
        (museumId == 'hermitage' &&
                (versions[location] ?? 1) == 1 &&
                (storyIds[location] == null ||
                    storyIds[location] == 'hermitage.${location.name}')
            ? preferences
                ?.getString('anfilada.story.v1.$owner.${location.name}')
            : null);
    if (raw == null &&
        (versions[location] ?? 1) > 1 &&
        previousEndSteps.containsKey(location)) {
      var ending = previousEndSteps[location]!;
      for (var version = (versions[location] ?? 2) - 1;
          version >= 1 && raw == null;
          version--) {
        raw = preferences?.getString(
            'anfilada.story.v2.$owner.$museumId.${storyIds[location] ?? location.name}.$version');
        if (raw != null &&
            version == 2 &&
            location == StoryLocation.home &&
            museumId == 'hermitage') {
          ending = 10;
        }
        if (raw != null && version == 1 && museumId == 'hermitage') {
          ending = location == StoryLocation.home ? 7 : 5;
        }
      }
      if (raw == null &&
          museumId == 'hermitage' &&
          (storyIds[location] == null ||
              storyIds[location] == 'hermitage.${location.name}')) {
        raw =
            preferences?.getString('anfilada.story.v1.$owner.${location.name}');
        ending = location == StoryLocation.home ? 7 : 5;
      }
      if (raw != null) {
        final old =
            StoryCheckpoint.fromJson(jsonDecode(raw) as Map<String, Object?>);
        return old.step >= ending
            ? StoryCheckpoint(step: ending, ink: old.ink)
            : old;
      }
    }

    if (raw == null) return _memory[location] ?? const StoryCheckpoint();
    return StoryCheckpoint.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  Future<void> save(StoryLocation location, StoryCheckpoint value) async {
    final prefs = preferences;
    if (prefs != null &&
        !await prefs.setString(key(location), jsonEncode(value.toJson()))) {
      throw StateError('Story save failed');
    }
    _memory[location] = value;
  }
}

final storyMuseumIdsProvider = Provider<List<String>>((ref) => [
      ...ref
          .watch(bundledContentProvider)
          .storyDocuments
          .map((doc) => doc['museum_id']! as String)
          .toSet(),
    ]);
final selectedStoryMuseumProvider = StateProvider<String>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final ids = ref.watch(storyMuseumIdsProvider);
  final saved =
      ref.watch(preferencesProvider)?.getString('anfilada.story.museum.$owner');
  return ids.contains(saved) ? saved! : ids.firstOrNull ?? 'hermitage';
});
final selectStoryMuseumProvider =
    Provider<Future<bool> Function(String)>((ref) => (id) async {
          if (!ref.read(storyMuseumIdsProvider).contains(id)) return false;
          final owner = ref.read(progressOwnerProvider);
          final prefs = ref.read(preferencesProvider);
          if (prefs != null &&
              !await prefs.setString('anfilada.story.museum.$owner', id)) {
            return false;
          }
          ref.read(selectedStoryMuseumProvider.notifier).state = id;
          return true;
        });
final storyProgressStoreProvider = Provider((ref) {
  final museumId = ref.watch(selectedStoryMuseumProvider);
  final documents = ref
      .watch(effectiveStoryDocumentsProvider(museumId))
      .where((d) => d['museum_id'] == museumId);
  return StoryProgressStore(
      ref.watch(preferencesProvider), ref.watch(progressOwnerProvider),
      museumId: museumId,
      storyIds: {
        for (final doc in documents)
          StoryLocation.values.byName(doc['location']! as String):
              doc['id']! as String
      },
      previousEndSteps: {
        for (final doc in documents)
          if (doc['previous_ending_step'] case final int ending)
            StoryLocation.values.byName(doc['location']! as String): ending
      },
      versions: {
        for (final doc in documents)
          StoryLocation.values.byName(doc['location']! as String):
              doc['version']! as int
      });
});
final lastStoryLocationProvider = StateProvider<StoryLocation>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final value = ref.watch(preferencesProvider)?.getString(
      'anfilada.story.last.$owner.${ref.watch(selectedStoryMuseumProvider)}');
  return value == 'museum' ? StoryLocation.museum : StoryLocation.home;
});
final storyDocumentProvider = FutureProvider<List<Object?>>((ref) async =>
    ref.watch(effectiveStoryDocumentsProvider(
        ref.watch(selectedStoryMuseumProvider))));
final storyAdventureProvider =
    Provider.family<AsyncValue<StoryAdventure>, StoryLocation>((ref, location) {
  final locale = ref.watch(localeProvider);
  final museumId = ref.watch(selectedStoryMuseumProvider);
  return ref.watch(storyDocumentProvider).whenData((documents) => documents
      .map((doc) =>
          StoryAdventure.fromJson(doc! as Map<String, Object?>, locale))
      .firstWhere(
          (story) => story.location == location && story.museumId == museumId));
});
final storyProgressProvider = NotifierProvider.family<StoryProgressController,
    StoryCheckpoint, StoryLocation>(StoryProgressController.new);

class StoryProgressController
    extends FamilyNotifier<StoryCheckpoint, StoryLocation> {
  bool _saving = false;
  @override
  StoryCheckpoint build(StoryLocation arg) =>
      ref.watch(storyProgressStoreProvider).load(arg);
  Future<bool> enterLevel(StoryAdventure story, int number) async {
    final next = story.checkpointForLevel(number, state);
    if (next == null) return false;
    return identical(next, state) ? true : write(next);
  }

  Future<bool> write(StoryCheckpoint value) async {
    if (_saving) return false;
    _saving = true;
    final store = ref.read(storyProgressStoreProvider);
    try {
      await store.save(arg, value);
      // A sign-in may change owners while a device write is in flight.
      if (store != ref.read(storyProgressStoreProvider)) return false;
      state = value;
      return true;
    } catch (_) {
      return false;
    } finally {
      _saving = false;
    }
  }
}

final selectStoryProvider =
    Provider<Future<bool> Function(StoryLocation)>((ref) => (location) async {
          final prefs = ref.read(preferencesProvider);
          final owner = ref.read(progressOwnerProvider);
          final museumId = ref.read(selectedStoryMuseumProvider);
          if (prefs != null &&
              !await prefs.setString(
                  'anfilada.story.last.$owner.$museumId', location.name)) {
            return false;
          }
          ref.read(lastStoryLocationProvider.notifier).state = location;
          return true;
        });

// Only ordinary solved quests use the existing reward pipeline. Interactive practice
// tasks and the story checkpoint itself never submit XP or invent a physical visit.
final recordStoryQuestProvider =
    Provider<Future<void> Function(StoryStep)>((ref) => (step) async {
          if (step.questId == null) return;
          final quest = ref
              .read(bundledContentProvider)
              .quest(step.questId!, ref.read(localeProvider));
          if (quest == null) return;
          final outbox = ref.read(outboxProvider);
          if (!outbox.pending.any(
              (e) => e.kind == OutboxKind.quest && e.questId == quest.id)) {
            outbox.recordQuest(quest: quest, answerIndex: quest.answerIndex);
          }
          await outbox.persist();
          ref.read(pendingVisitsProvider.notifier).state = outbox.pending;
        });

// Rewards can sync in the resting/profile area, never while a museum task is open.
final storyRestSyncProvider = FutureProvider.autoDispose((ref) async {
  ref.watch(signedInUserEpochProvider);
  return ref.read(syncOutboxProvider)();
});
