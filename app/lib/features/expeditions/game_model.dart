class AdventureCatalogue {
  const AdventureCatalogue(this.json);
  final Map<String, Object?> json;
  List<Map<String, Object?>> get tasks =>
      (json['tasks'] as List<Object?>? ?? []).cast<Map<String, Object?>>();
  List<Map<String, Object?>> get routes =>
      (json['routes'] as List<Object?>? ?? []).cast<Map<String, Object?>>();
  Map<String, Object?> get rooms =>
      json['rooms'] as Map<String, Object?>? ?? {};
  Map<String, Object?> get game => json['game'] as Map<String, Object?>? ?? {};
  Map<String, Object?>? task(String id) =>
      tasks.where((task) => task['id'] == id).firstOrNull;
  List<String> coachingSteps(Map<String, Object?> question, String locale) => [
        for (final step in question['coaching_steps'] as List<Object?>? ?? [])
          text(step, locale)
      ];
  String text(Object? value, String locale) =>
      (value as Map<String, Object?>? ?? {})[locale] as String? ?? '';
  Map<String, int> reward(String kind) =>
      ((game['rewards'] as Map<String, Object?>? ?? {})[kind]
                  as Map<String, Object?>? ??
              {'xp': 20, 'coins': 4})
          .cast<String, int>();
  Map<String, int> get goals {
    final configured = game['goals'] as Map<String, Object?>? ??
        {'daily': 1, 'weekly': 5, 'monthly': 15};
    return {
      for (final kind in ['daily', 'weekly', 'monthly'])
        kind: configured[kind]! as int
    };
  }

  List<Map<String, Object?>> get discoveries =>
      (json['discoveries'] as List<Object?>? ?? [])
          .cast<Map<String, Object?>>();
  List<Map<String, Object?>> get collections =>
      (json['collections'] as List<Object?>? ?? [])
          .cast<Map<String, Object?>>();
  Set<String> collected(Set<String> tasks) => {
        for (final entry in discoveries)
          if ((entry['unlocks']! as List<Object?>).any(tasks.contains))
            entry['id']! as String,
      };
  Set<String> completeCollections(Set<String> entries) => {
        for (final group in collections)
          if (discoveries.any((item) => item['collection'] == group['id']) &&
              discoveries
                  .where((item) => item['collection'] == group['id'])
                  .every((item) => entries.contains(item['id'])))
            group['id']! as String,
      };
  List<Map<String, Object?>> get items =>
      (game['items'] as List<Object?>? ?? []).cast<Map<String, Object?>>();
  List<Map<String, Object?>> get activeDayMilestones =>
      (game['active_day_milestones'] as List<Object?>? ?? [])
          .cast<Map<String, Object?>>();
}

DateTime adventureDay(DateTime value) {
  final moscow = value.toUtc().add(const Duration(hours: 3));
  return DateTime.utc(moscow.year, moscow.month, moscow.day);
}

DateTime periodStart(DateTime day, String period) => switch (period) {
      'weekly' => day.subtract(Duration(days: day.weekday - 1)),
      'monthly' => DateTime.utc(day.year, day.month),
      _ => day,
    };
String eventDay(Map<String, Object?> event) =>
    adventureDay(DateTime.parse(event['occurred_at']! as String))
        .toIso8601String()
        .substring(0, 10);
String activityKey(Map<String, Object?> event) =>
    '${event['task_id']}:${eventDay(event)}';

class GameTotals {
  const GameTotals(this.xp, this.coins, this.claims);
  final int xp, coins;
  final Set<String> claims;
}

GameTotals gameTotals(
    AdventureCatalogue catalogue, List<Map<String, Object?>> events,
    {bool includeMilestones = true}) {
  var xp = 0, coins = 0;
  final tasks = <String>{};
  final periods = <String, Set<String>>{};
  for (final event in events) {
    final id = event['task_id']! as String;
    if (catalogue.task(id) == null) continue;
    if (tasks.add(id)) {
      xp += catalogue.reward('task')['xp']!;
      coins += catalogue.reward('task')['coins']!;
    }
    final day = adventureDay(DateTime.parse(event['occurred_at']! as String));
    for (final kind in catalogue.goals.keys) {
      final key =
          '$kind:${periodStart(day, kind).toIso8601String().substring(0, 10)}';
      (periods[key] ??= {}).add(id);
    }
  }
  final claims = <String>{};
  for (final period in periods.entries) {
    final kind = period.key.split(':').first;
    if (period.value.length >= catalogue.goals[kind]!) {
      claims.add(period.key);
      xp += catalogue.reward(kind)['xp']!;
      coins += catalogue.reward(kind)['coins']!;
    }
  }
  if (includeMilestones) {
    final days = events.map(eventDay).toSet().length;
    for (final milestone in catalogue.activeDayMilestones) {
      if (days >= (milestone['days']! as int)) {
        claims.add('active-days:${milestone['days']}');
        xp += milestone['xp']! as int;
        coins += milestone['coins']! as int;
      }
    }
  }
  return GameTotals(xp, coins, claims);
}

class AdventureStatus {
  AdventureStatus(this.catalogue, this.events, {DateTime? now}) : _now = now;
  final AdventureCatalogue catalogue;
  final List<Map<String, Object?>> events;
  final DateTime? _now;
  DateTime get today => adventureDay(_now ?? DateTime.now());
  Set<String> get taskIds =>
      events.map((event) => event['task_id']! as String).toSet();
  Set<String> get days => events.map(eventDay).toSet();
  int get streak {
    var day = today;
    if (!days.contains(day.toIso8601String().substring(0, 10))) {
      day = day.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (days.contains(day.toIso8601String().substring(0, 10))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  int progress(String kind) {
    final start = periodStart(today, kind);
    return events
        .where((event) =>
            !adventureDay(DateTime.parse(event['occurred_at']! as String))
                .isBefore(start) &&
            !adventureDay(DateTime.parse(event['occurred_at']! as String))
                .isAfter(today))
        .map((event) => event['task_id'])
        .toSet()
        .length;
  }

  Set<String> get rooms => {
        for (final id in taskIds)
          if (catalogue.task(id)?['mode'] == 'museum')
            catalogue.task(id)!['room']! as String
      };
  int get rivals => taskIds
      .where((id) =>
          catalogue.task(id)?['kind'] == 'duel' ||
          catalogue.task(id)?['activity'] == 'duel')
      .length;
  Set<String> get badges => {
        if (taskIds.isNotEmpty) 'first',
        if (rooms.length >= 2) 'explorer',
        if (rivals > 0) 'rival',
        if (taskIds.any((id) => catalogue.task(id)?['kind'] == 'curate'))
          'curator',
        if (taskIds.length >= 10) 'collector',
        if (days.length >= 7) 'regular',
      };
}

class ActivityCalendarStatus {
  ActivityCalendarStatus(
      {required List<Map<String, Object?>> events,
      required List<Map<String, Object?>> pending,
      required this.rewardedDays,
      DateTime? now})
      : today = adventureDay(now ?? DateTime.now()),
        days = events.map(eventDay).toSet(),
        pendingDays = pending.map(eventDay).toSet(),
        confirmedDays = events
            .where((event) => !pending
                .any((queued) => activityKey(queued) == activityKey(event)))
            .map(eventDay)
            .toSet();
  final DateTime today;
  final Set<String> days, pendingDays, confirmedDays;
  final Set<int> rewardedDays;
  String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);
  List<DateTime> get week => [
        for (var i = 0; i < 7; i++)
          periodStart(today, 'weekly').add(Duration(days: i))
      ];
  bool get todayConfirmed => confirmedDays.contains(dayKey(today));
  bool get todayPending => pendingDays.contains(dayKey(today));
  bool pendingMilestone(int target) =>
      days.length >= target && !rewardedDays.contains(target);
}

bool validateAdventureEvent(
    AdventureCatalogue catalogue, Map<String, Object?> event, DateTime now) {
  final task = catalogue.task(event['task_id'] as String? ?? '');
  final when = DateTime.tryParse(event['occurred_at'] as String? ?? '');
  if (task == null ||
      when == null ||
      when.isAfter(now.toUtc().add(const Duration(minutes: 5))) ||
      when.isBefore(now.toUtc().subtract(const Duration(days: 31)))) {
    return false;
  }
  final answers = (event['answers']! as List<Object?>).cast<int>();
  if (task['kind'] == 'evidence') {
    final question =
        (task['questions']! as List<Object?>).first! as Map<String, Object?>;
    final expected = (question['answers']! as List<Object?>).cast<int>();
    return answers.length == expected.length &&
        answers.toSet().containsAll(expected);
  }
  if (task['kind'] == 'match') {
    final expected = (task['solution']! as List<Object?>).cast<int>();
    return answers.length == expected.length &&
        answers.indexed.every((entry) => entry.$2 == expected[entry.$1]);
  }
  if (task['kind'] == 'inspect') {
    final targets =
        (task['targets']! as List<Object?>).cast<Map<String, Object?>>();
    return answers.length == targets.length * 2 &&
        targets.indexed.every((entry) {
          final rect = (entry.$2['rect']! as List<Object?>).cast<num>();
          return answers[entry.$1 * 2] >= rect[0] * 1000 &&
              answers[entry.$1 * 2] <= rect[2] * 1000 &&
              answers[entry.$1 * 2 + 1] >= rect[1] * 1000 &&
              answers[entry.$1 * 2 + 1] <= rect[3] * 1000;
        });
  }
  if (task['mode'] == 'museum' ||
      task['kind'] == 'observation' ||
      task['kind'] == 'deduction' ||
      task['kind'] == 'difference') {
    final questions =
        (task['questions']! as List<Object?>).cast<Map<String, Object?>>();
    return answers.length == questions.length &&
        answers.indexed
            .every((entry) => entry.$2 == questions[entry.$1]['answer']);
  }
  if (task['kind'] == 'duel') {
    final questions =
        (task['questions']! as List<Object?>).cast<Map<String, Object?>>();
    return answers.length == questions.length &&
        answers.indexed
                .where((answer) => answer.$2 == questions[answer.$1]['answer'])
                .length >=
            2;
  }
  if (task['kind'] == 'curate') {
    return answers.length == 3 &&
        answers.toSet().length == 3 &&
        answers.every((answer) => answer >= 0 && answer < 4);
  }
  if (task['kind'] == 'palette') return answers.join(',') == '0,1,2';
  return answers.length == 1 && answers.first == 1;
}
