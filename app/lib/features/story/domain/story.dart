enum StoryLocation { museum, home }

enum StoryTaskKind {
  introduction,
  quest,
  panorama,
  spot,
  memory,
  restore,
  sketch,
  lock,
  ending,
  field,
  duel,
  curate,
  palette,
  evidence,
  match,
  inspect,
  observation,
  deduction,
  difference,
  mosaic,
  order,
  pattern
}

class StoryStep {
  const StoryStep(
      {required this.id,
      required this.kind,
      required this.title,
      required this.text,
      required this.discovery,
      required this.action,
      this.questId,
      this.taskId,
      this.room,
      this.interaction,
      this.fallback = '',
      this.missionId,
      this.missionStep});
  factory StoryStep.fromJson(Map<String, Object?> json, String locale) {
    String pick(String key) =>
        (json[key]! as Map<String, Object?>)[locale]! as String;
    return StoryStep(
        id: json['id']! as String,
        kind: StoryTaskKind.values.byName(json['kind']! as String),
        title: pick('title'),
        text: pick('text'),
        discovery: pick('discovery'),
        action: pick('action'),
        questId: json['quest_id'] as String?,
        taskId: json['task_id'] as String?,
        room: json['room'] as String?,
        interaction: json['interaction'] == null
            ? null
            : StoryInteraction.fromJson(
                json['interaction']! as Map<String, Object?>, locale),
        fallback: json['fallback'] == null ? '' : pick('fallback'),
        missionId: json['mission_id'] as String?,
        missionStep: json['mission_step'] as int?);
  }
  final String id, title, text, discovery, action;
  final String fallback;
  final StoryInteraction? interaction;
  final StoryTaskKind kind;
  final String? questId, missionId, taskId, room;
  final int? missionStep;
}

class StoryAdventure {
  const StoryAdventure(
      {required this.id,
      required this.museumId,
      required this.museumName,
      required this.version,
      required this.location,
      required this.title,
      required this.steps,
      this.startingHall,
      this.panoramaRoom,
      this.caseId,
      this.practice = false});
  factory StoryAdventure.fromJson(Map<String, Object?> json, String locale) =>
      StoryAdventure(
          id: json['id']! as String,
          museumId: json['museum_id']! as String,
          museumName:
              (json['museum_name']! as Map<String, Object?>)[locale]! as String,
          version: json['version']! as int,
          startingHall: json['starting_hall'] as String?,
          panoramaRoom: json['panorama_room'] as String?,
          caseId: json['case_id'] as String?,
          practice: json['practice'] == true,
          location: StoryLocation.values.byName(json['location']! as String),
          title: (json['title']! as Map<String, Object?>)[locale]! as String,
          steps: List.unmodifiable((json['steps']! as List<Object?>).map(
              (s) => StoryStep.fromJson(s! as Map<String, Object?>, locale))));
  final StoryLocation location;
  final bool practice;
  final String id, museumId, museumName, title;
  final int version;
  final String? startingHall, panoramaRoom, caseId;
  final List<StoryStep> steps;

  List<StoryLevel> levels(StoryCheckpoint checkpoint) {
    var foundCurrent = false;
    final levels = <StoryLevel>[];
    for (final (index, step) in steps.indexed) {
      if (step.kind == StoryTaskKind.introduction ||
          step.kind == StoryTaskKind.ending) {
        continue;
      }
      final done = index < checkpoint.step ||
          index == checkpoint.step && checkpoint.solved;
      final status = done
          ? StoryLevelStatus.done
          : foundCurrent
              ? StoryLevelStatus.locked
              : StoryLevelStatus.current;
      if (!done) foundCurrent = true;
      levels.add(
          StoryLevel(number: levels.length + 1, step: step, status: status));
    }
    return levels;
  }

  StoryCheckpoint? checkpointForLevel(int number, StoryCheckpoint checkpoint) {
    final available = levels(checkpoint);
    if (number < 1 || number > available.length) return null;
    final level = available[number - 1];
    if (level.status != StoryLevelStatus.current) return null;
    final target = steps.indexOf(level.step);
    if (target == checkpoint.step) return checkpoint;
    return StoryCheckpoint(step: target, ink: checkpoint.ink);
  }
}

enum StoryLevelStatus { done, current, locked }

class StoryLevel {
  const StoryLevel(
      {required this.number, required this.step, required this.status});
  final int number;
  final StoryStep step;
  final StoryLevelStatus status;
}

class StoryCheckpoint {
  const StoryCheckpoint(
      {this.step = 0,
      this.solved = false,
      this.attempts = const [],
      this.puzzle = const [],
      this.ink = const []});
  factory StoryCheckpoint.fromJson(Map<String, Object?> json) =>
      StoryCheckpoint(
          step: json['step']! as int,
          solved: json['solved']! as bool,
          attempts: (json['attempts']! as List<Object?>).cast<int>(),
          puzzle: (json['puzzle']! as List<Object?>).cast<int>(),
          ink: [
            for (final line in json['ink'] as List<Object?>? ?? [])
              [for (final p in line! as List<Object?>) (p! as num).toDouble()]
          ]);
  final int step;
  final bool solved;
  final List<int> attempts, puzzle;
  final List<List<double>> ink;
  StoryCheckpoint complete() => copyWith(solved: true);
  StoryCheckpoint advance() =>
      solved ? StoryCheckpoint(step: step + 1, ink: ink) : this;
  StoryCheckpoint copyWith(
          {bool? solved,
          List<int>? attempts,
          List<int>? puzzle,
          List<List<double>>? ink}) =>
      StoryCheckpoint(
          step: step,
          solved: solved ?? this.solved,
          attempts: attempts ?? this.attempts,
          puzzle: puzzle ?? this.puzzle,
          ink: ink ?? this.ink);
  Map<String, Object?> toJson() => {
        'step': step,
        'solved': solved,
        'attempts': attempts,
        'puzzle': puzzle,
        'ink': ink
      };
}

class StoryInteraction {
  const StoryInteraction(
      {required this.labels,
      required this.solution,
      required this.initial,
      this.pictureQuestId});
  factory StoryInteraction.fromJson(Map<String, Object?> json, String locale) =>
      StoryInteraction(
        labels: [
          for (final label in json['labels']! as List<Object?>)
            (label! as Map<String, Object?>)[locale]! as String
        ],
        solution: (json['solution']! as List<Object?>).cast<int>(),
        initial: (json['initial']! as List<Object?>).cast<int>(),
        pictureQuestId: json['picture_quest_id'] as String?,
      );
  final List<String> labels;
  final List<int> solution, initial;
  final String? pictureQuestId;
}
