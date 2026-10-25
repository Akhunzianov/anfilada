/// The guided path: a fixed sequence of steps that walks a new user through every part
/// of the app, one thing at a time. Each step is done when the user has actually done
/// it anywhere in the app, so free exploration counts towards the path too.
enum JourneyStepId {
  meet,
  intro,
  firstHall,
  firstQuest,
  review,
  mission,
  duel,
  threeHalls,
  photo,
  copy,
  panorama,
  studio,
  wholeCourse,
}

enum JourneyChapter { acquaintance, firstFinds, connoisseur }

enum JourneyStepStatus { done, current, locked }

/// What the user has done so far, gathered from the features that own it.
class JourneyFacts {
  const JourneyFacts({
    this.hasName = false,
    this.hallsVisited = 0,
    this.hallsInCourse = 0,
    this.questsSolved = 0,
    this.hasReviewed = false,
    this.hasMissionTrophy = false,
    this.hasPhoto = false,
    this.hasCopy = false,
    this.hasPanorama = false,
    this.hasStudioArtwork = false,
    this.opened = const {},
  });

  final bool hasName;
  final int hallsVisited;
  final int hallsInCourse;
  final int questsSolved;
  final bool hasReviewed;
  final bool hasMissionTrophy;
  final bool hasPhoto;
  final bool hasCopy;
  final bool hasPanorama;
  final bool hasStudioArtwork;

  /// Steps that leave no trace of their own (reading the intro, a practice duel) count
  /// as done once the user has started them from the path.
  final Set<JourneyStepId> opened;

  bool isDone(JourneyStepId id) => switch (id) {
        JourneyStepId.meet => hasName,
        JourneyStepId.intro => opened.contains(id),
        JourneyStepId.firstHall => hallsVisited >= 1,
        JourneyStepId.firstQuest => questsSolved >= 1,
        JourneyStepId.review => hasReviewed,
        JourneyStepId.mission => hasMissionTrophy,
        JourneyStepId.duel => opened.contains(id),
        JourneyStepId.threeHalls => hallsVisited >= 3,
        JourneyStepId.photo => hasPhoto,
        JourneyStepId.copy => hasCopy,
        JourneyStepId.panorama => hasPanorama,
        JourneyStepId.studio => hasStudioArtwork,
        JourneyStepId.wholeCourse =>
          hallsInCourse > 0 && hallsVisited >= hallsInCourse,
      };
}

class JourneyStep {
  const JourneyStep({
    required this.id,
    required this.chapter,
    required this.status,
  });

  final JourneyStepId id;
  final JourneyChapter chapter;
  final JourneyStepStatus status;
}

JourneyChapter chapterOf(JourneyStepId id) => switch (id) {
      JourneyStepId.meet ||
      JourneyStepId.intro ||
      JourneyStepId.firstHall =>
        JourneyChapter.acquaintance,
      JourneyStepId.firstQuest ||
      JourneyStepId.review ||
      JourneyStepId.mission ||
      JourneyStepId.duel =>
        JourneyChapter.firstFinds,
      _ => JourneyChapter.connoisseur,
    };

/// Every step in order. The first step not yet done is the current one; the steps
/// after it stay locked until the user gets there, unless they were already done.
List<JourneyStep> buildJourney(JourneyFacts facts) {
  final steps = <JourneyStep>[];
  var currentFound = false;
  for (final id in JourneyStepId.values) {
    var status = JourneyStepStatus.locked;
    if (facts.isDone(id)) {
      status = JourneyStepStatus.done;
    } else if (!currentFound) {
      status = JourneyStepStatus.current;
      currentFound = true;
    }
    steps.add(JourneyStep(id: id, chapter: chapterOf(id), status: status));
  }
  return steps;
}
