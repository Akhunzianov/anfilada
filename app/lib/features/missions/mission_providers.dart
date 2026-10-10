import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../core/models.dart';
import '../../core/storage/providers.dart';
import 'mission_models.dart';
import 'mission_store.dart';

final missionsProvider = Provider<List<Mission>>((ref) {
  final content = ref.watch(bundledContentProvider);
  final locale = ref.watch(localeProvider);
  String text(Object? value) =>
      (value as Map<String, Object?>)[locale] as String;
  final missions = <Mission>[];
  for (final doc in content.missionDocuments) {
    final steps = <MissionStep>[];
    for (final node
        in (doc['steps'] as List<Object?>).cast<Map<String, Object?>>()) {
      final quest = content.quest(node['quest_id'] as String, locale);
      if (quest?.picture == null) continue;
      final target = (node['target'] as List<Object?>?)?.cast<num>();
      Hall? hall;
      for (final slug in content.courseSlugs) {
        final halls = content.course(slug, locale, {})?.halls ?? const <Hall>[];
        for (final candidate in halls) {
          if (candidate.slug == quest?.hallSlug) hall = candidate;
        }
      }
      steps.add(MissionStep(
          kind: MissionKind.values.byName(node['kind'] as String),
          quest: quest!,
          title: text(node['title']),
          prompt: text(node['prompt']),
          hint: text(node['hint']),
          discovery: text(node['discovery']),
          symbol: node['symbol'] as String,
          label: text(node['label']),
          imageRatio: (node['image_ratio'] as num).toDouble(),
          fragments: List.unmodifiable([
            for (final area in node['fragments'] as List<Object?>? ?? [])
              MissionTarget(
                  left: ((area as List<Object?>)[0] as num).toDouble(),
                  top: (area[1] as num).toDouble(),
                  right: (area[2] as num).toDouble(),
                  bottom: (area[3] as num).toDouble())
          ]),
          hall: hall,
          target: target == null
              ? null
              : MissionTarget(
                  left: target[0].toDouble(),
                  top: target[1].toDouble(),
                  right: target[2].toDouble(),
                  bottom: target[3].toDouble())));
    }
    if (steps.length != 3) continue;
    missions.add(Mission(
        id: doc['id'] as String,
        title: text(doc['title']),
        intro: text(doc['intro']),
        ending: text(doc['ending']),
        trophy: text(doc['trophy']),
        lockHint: text(doc['lock_hint']),
        lockOrder: (doc['lock_order'] as List<Object?>).cast<int>(),
        steps: List.unmodifiable(steps)));
  }
  return missions;
});

final missionOwnerProvider = Provider<String>((ref) =>
    ref.watch(sessionProvider)?.userId ?? (kUseStubApi ? 'demo' : 'guest'));
final missionStoreProvider = Provider<MissionStore>((ref) => MissionStore(
    ref.watch(localDatabaseProvider), ref.watch(missionOwnerProvider)));
final missionTrophiesProvider =
    FutureProvider.autoDispose<Set<String>>((ref) async => {
          ...await ref.watch(missionStoreProvider).trophies(),
          ...ref.watch(progressScoresProvider('mission')).keys
        });
final missionProgressProvider = AsyncNotifierProvider.autoDispose
    .family<MissionController, MissionProgress, String>(MissionController.new);

class MissionController
    extends AutoDisposeFamilyAsyncNotifier<MissionProgress, String> {
  @override
  Future<MissionProgress> build(String arg) =>
      ref.watch(missionStoreProvider).load(arg);

  Future<bool> _save(MissionProgress progress) async {
    if (state.isLoading) return false;
    final store = ref.read(missionStoreProvider);
    final link = ref.keepAlive();
    ref.read(missionWriteErrorProvider(arg).notifier).state = false;
    final previous = state;
    final saved = MissionProgress(
        step: progress.step,
        found: progress.found,
        completed: progress.completed,
        trophyUnlocked: progress.completed ||
            progress.trophyUnlocked ||
            (previous.valueOrNull?.trophyUnlocked ?? false));
    state = const AsyncLoading<MissionProgress>().copyWithPrevious(previous);
    try {
      await store.save(arg, saved);
      if (saved.trophyUnlocked) {
        await ref.read(recordProgressProvider)('mission', arg, 1);
      }
      if (store != ref.read(missionStoreProvider)) return false;
      state = AsyncData(saved);
      ref.invalidate(missionTrophiesProvider);
      return true;
    } catch (_) {
      if (store != ref.read(missionStoreProvider)) return false;
      state = previous;
      ref.read(missionWriteErrorProvider(arg).notifier).state = true;
      return false;
    } finally {
      link.close();
    }
  }

  Future<bool> discover() async {
    final p = state.valueOrNull;
    if (p == null || p.found || p.completed || p.step >= 3) return false;
    return _save(MissionProgress(step: p.step, found: true));
  }

  Future<bool> restart() async {
    final p = state.valueOrNull;
    if (p == null || !p.trophyUnlocked) return false;
    return _save(const MissionProgress(trophyUnlocked: true));
  }

  Future<bool> next() async {
    final p = state.valueOrNull;
    if (p == null || !p.found || p.completed) return false;
    return _save(MissionProgress(step: p.step + 1));
  }

  Future<bool> finish(List<int> order, Mission mission) async {
    final p = state.valueOrNull;
    if (p == null || p.step != 3 || p.completed || order.length != 3) {
      return false;
    }
    for (var i = 0; i < 3; i++) {
      if (order[i] != mission.lockOrder[i]) return false;
    }
    return _save(const MissionProgress(step: 3, completed: true));
  }
}

final missionWriteErrorProvider =
    StateProvider.autoDispose.family<bool, String>((ref, id) => false);
