import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../story/application/story_progress.dart';
import '../story/domain/story.dart';
import 'postcards.dart';

final visitMemoryProvider =
    NotifierProvider<VisitMemoryController, Map<String, Object?>?>(
        VisitMemoryController.new);

class VisitMemoryController extends Notifier<Map<String, Object?>?> {
  @override
  Map<String, Object?>? build() {
    final owner = ref.watch(progressOwnerProvider);
    final raw = ref
        .watch(preferencesProvider)
        ?.getString('anfilada.visit.memory.$owner');
    return raw == null
        ? ref.watch(postcardsProvider).lastOrNull
        : jsonDecode(raw) as Map<String, Object?>;
  }

  Future<bool> remember(StoryAdventure story) async {
    final owner = ref.read(progressOwnerProvider);
    if (story.location != StoryLocation.museum ||
        ref
                .read(storyAdventureProvider(StoryLocation.museum))
                .valueOrNull
                ?.id !=
            story.id ||
        ref.read(storyProgressProvider(StoryLocation.museum)).step <
            story.steps.length) {
      return false;
    }
    final tasks = story.steps.map((s) => s.taskId).whereType<String>().toList();
    if (tasks.isEmpty) return false;
    final next = <String, Object?>{
      'story_id': story.id,
      'museum_id': story.museumId,
      'task_ids': tasks,
      'saved_at': DateTime.now().toUtc().toIso8601String()
    };
    try {
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setString(
              'anfilada.visit.memory.$owner', jsonEncode(next))) {
        return false;
      }
      if (owner != ref.read(progressOwnerProvider)) return false;
      state = next;
      return true;
    } catch (_) {
      return false;
    }
  }
}

final homeEpilogueProvider = StateProvider<Map<String, Object?>?>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final raw = ref
      .watch(preferencesProvider)
      ?.getString('anfilada.home.epilogue.$owner');
  return raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
});
final selectHomeEpilogueProvider =
    Provider((ref) => (Map<String, Object?>? memory) async {
          final owner = ref.read(progressOwnerProvider),
              prefs = ref.read(preferencesProvider);
          if (memory != null) {
            final known = {
              ...ref.read(postcardsProvider).map((card) => card['story_id']),
              ref.read(visitMemoryProvider)?['story_id']
            };
            if (!known.contains(memory['story_id'])) return false;
          }
          try {
            if (prefs != null) {
              final saved = memory == null
                  ? await prefs.remove('anfilada.home.epilogue.$owner')
                  : await prefs.setString(
                      'anfilada.home.epilogue.$owner', jsonEncode(memory));
              if (!saved) return false;
            }
            if (owner != ref.read(progressOwnerProvider)) return false;
            ref.read(homeEpilogueProvider.notifier).state = memory;
            return true;
          } catch (_) {
            return false;
          }
        });

Map<String, Object?> epilogueTask(
        Map<String, Object?> task, Map<String, Object?> pictures) =>
    {
      ...task,
      'mode': 'home',
      'kind': task['kind'] == 'field' ? 'observation' : task['kind'],
      if (pictures[task['id']] != null)
        'picture_quest_id': pictures[task['id']],
    };
