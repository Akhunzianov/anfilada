import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models.dart';
import '../../../core/progress_sync.dart';
import '../../../core/providers.dart';
import '../../missions/mission_providers.dart';
import '../../review/review_providers.dart';
import '../../studio/application/studio_controller.dart';
import '../domain/journey.dart';

/// Steps started from the path that leave no other trace. Kept on this device only:
/// they unlock the next step and are worth nothing, so the server never needs them.
class JourneyOpenedController extends Notifier<Set<JourneyStepId>> {
  String get _key => 'anfilada.journey.${ref.read(progressOwnerProvider)}';

  @override
  Set<JourneyStepId> build() {
    ref.watch(progressOwnerProvider);
    final saved =
        ref.watch(preferencesProvider)?.getStringList(_key) ?? const [];
    return {
      for (final id in JourneyStepId.values)
        if (saved.contains(id.name)) id,
    };
  }

  Future<void> markOpened(JourneyStepId id) async {
    if (state.contains(id)) return;
    state = {...state, id};
    await ref
        .read(preferencesProvider)
        ?.setStringList(_key, [for (final opened in state) opened.name]);
  }
}

final journeyOpenedProvider =
    NotifierProvider<JourneyOpenedController, Set<JourneyStepId>>(
        JourneyOpenedController.new);

/// The course the path walks through: the first one on offer.
final journeyCourseProvider = Provider<Course?>((ref) {
  final courses = ref.watch(coursesViewProvider).valueOrNull ?? const [];
  return courses.isEmpty ? null : courses.first;
});

final journeyFactsProvider = Provider.autoDispose<JourneyFacts>((ref) {
  final profile = ref.watch(profileProvider).valueOrNull;
  final course = ref.watch(journeyCourseProvider);
  final halls = course?.halls ?? const <Hall>[];
  return JourneyFacts(
    hasName: (profile?.displayName ?? '').isNotEmpty,
    hallsVisited: halls.where((hall) => hall.visited).length,
    hallsInCourse: halls.length,
    questsSolved: ref.watch(solvedQuestIdsProvider).length,
    hasReviewed:
        (ref.watch(reviewHistoryProvider).valueOrNull ?? const {}).isNotEmpty,
    hasMissionTrophy:
        (ref.watch(missionTrophiesProvider).valueOrNull ?? const {}).isNotEmpty,
    hasPhoto: ref.watch(progressScoresProvider('photo')).isNotEmpty,
    hasCopy: ref.watch(progressScoresProvider('copy')).isNotEmpty,
    hasPanorama: ref.watch(progressScoresProvider('panorama')).isNotEmpty,
    hasStudioArtwork:
        (ref.watch(studioGalleryProvider).valueOrNull ?? const []).isNotEmpty,
    opened: ref.watch(journeyOpenedProvider),
  );
});

final journeyProvider = Provider.autoDispose<List<JourneyStep>>(
    (ref) => buildJourney(ref.watch(journeyFactsProvider)));

/// Where a step's button leads. Null when the step needs a course that has not
/// loaded yet.
String? journeyRoute(JourneyStepId id, Course? course) {
  final slug = course?.slug;
  return switch (id) {
    JourneyStepId.meet => null,
    JourneyStepId.review => '/review',
    JourneyStepId.mission => '/missions',
    JourneyStepId.duel => '/battles/practice',
    JourneyStepId.copy => '/review/copy',
    JourneyStepId.panorama => '/battles/territory/panorama',
    JourneyStepId.studio => '/studio',
    JourneyStepId.intro => slug == null ? null : '/course/$slug/intro',
    JourneyStepId.firstQuest => slug == null ? null : '/course/$slug/quests',
    JourneyStepId.photo => slug == null ? null : '/course/$slug/photos',
    JourneyStepId.firstHall ||
    JourneyStepId.threeHalls ||
    JourneyStepId.wholeCourse =>
      slug == null ? null : '/course/$slug',
  };
}
