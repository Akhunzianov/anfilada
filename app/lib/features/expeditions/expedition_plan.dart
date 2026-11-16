import '../story/application/story_progress.dart'
    show selectedStoryMuseumProvider;
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/progress_sync.dart';
import '../../core/providers.dart';
import 'game_controller.dart';
import 'game_model.dart';
import 'casebook.dart';
import 'epilogue.dart';
import 'case_choices.dart';

final expeditionsEnabledProvider = Provider((ref) => true);
final expeditionPlanProvider = NotifierProvider.family<ExpeditionPlanController,
    Map<String, Object?>?, String>(ExpeditionPlanController.new);

class ExpeditionPlanController
    extends FamilyNotifier<Map<String, Object?>?, String> {
  @override
  Map<String, Object?>? build(String arg) {
    final owner = ref.watch(progressOwnerProvider);
    final saved =
        ref.watch(preferencesProvider)?.getString('anfilada.plan.$owner.$arg');
    return saved == null ? null : jsonDecode(saved) as Map<String, Object?>;
  }

  Future<bool> create(String theme, String room, int length) async {
    final catalogue = ref.read(adventureCatalogueProvider);
    final route = catalogue.routes.firstWhere((route) => route['id'] == theme);
    final suggested = (route['rooms']! as List<Object?>).cast<String>();
    final rooms = [
      if (room != 'entrance') room,
      ...suggested.where((id) => id != room)
    ].take(length <= 3 ? 1 : 3).toList();
    final completed = ref.read(adventureStatusProvider).taskIds;
    final candidates = <String>[];
    for (final current in rooms) {
      final tasks = catalogue.tasks
          .where((task) =>
              task['mode'] == 'museum' &&
              task['room'] == current &&
              task['case_id'] == null)
          .toList();
      tasks.sort((a, b) => (completed.contains(a['id']) ? 1 : 0)
          .compareTo(completed.contains(b['id']) ? 1 : 0));
      candidates.addAll(tasks.take(3).map((task) => task['id']! as String));
    }
    final next = <String, Object?>{
      'theme': theme,
      'room': room,
      'tasks': candidates.take(length).toList(),
      'run': DateTime.now().microsecondsSinceEpoch.toString()
    };
    final owner = ref.read(progressOwnerProvider);
    final prefs = ref.read(preferencesProvider);
    if (prefs != null &&
        !await prefs.setString('anfilada.plan.$owner.$arg', jsonEncode(next))) {
      return false;
    }
    await ref.read(selectMuseumDetourProvider)(null);
    await ref.read(reportMuseumRoomProvider)(room == 'entrance' ? '' : room);
    await ref.read(selectMuseumCaseProvider)(false);
    state = next;
    return true;
  }
}

Map<String, Object?> expeditionStep(Map<String, Object?> task) => {
      'id': task['id'],
      'kind': task['kind'],
      'task_id': task['id'],
      'room': task['room'],
      'title': task['title'],
      'text': task['brief'],
      'action': {'ru': 'Продолжить', 'en': 'Continue'},
      'discovery': task['discovery'],
    };
final effectiveStoryDocumentsProvider =
    Provider.family<List<Map<String, Object?>>, String>((ref, museumId) {
  final originals = ref.watch(bundledContentProvider).storyDocuments;
  final catalogue = ref.watch(adventureCatalogueProvider);
  if (!ref.watch(expeditionsEnabledProvider) || catalogue.tasks.isEmpty) {
    return originals;
  }
  final plan = ref.watch(expeditionPlanProvider(museumId));
  final daily = ref.watch(homeDailyRunProvider);
  final bonus = ref.watch(homeBonusRunProvider);
  final changes = ref.watch(homeChangesRunProvider);
  final museumCase = ref.watch(museumCaseProvider);
  final detour = ref.watch(museumDetourProvider);
  final epilogue = ref.watch(homeEpilogueProvider);
  final dailySelection = dailyTasksFor(ref, catalogue, museumId, daily);
  final dailyCopy = catalogue.json['daily_story']! as Map<String, Object?>;
  return [
    for (final document in originals)
      if (document['museum_id'] != museumId)
        document
      else if (document['location'] == 'museum' && detour != null)
        {
          ...document,
          'id': '$museumId.detour.${detour['run']}',
          'version': 1,
          'previous_ending_step': null,
          'title': (catalogue.json['detour_story']!
              as Map<String, Object?>)['title'],
          'starting_hall': detour['room'],
          'steps': [
            {
              ...((document['steps']! as List<Object?>).first!
                  as Map<String, Object?>),
              'title': (catalogue.json['detour_story']!
                  as Map<String, Object?>)['title'],
              'text': (catalogue.json['detour_story']!
                  as Map<String, Object?>)['intro']
            },
            for (final id in detour['tasks']! as List<Object?>)
              expeditionStep(catalogue.task(id! as String)!),
            {
              ...((document['steps']! as List<Object?>).last!
                  as Map<String, Object?>),
              'title': (catalogue.json['detour_story']!
                  as Map<String, Object?>)['ending_title'],
              'text': (catalogue.json['detour_story']!
                  as Map<String, Object?>)['ending_text']
            },
          ],
        }
      else if (document['location'] == 'museum' && museumCase != null)
        selectedCaseStory(ref, document, catalogue, 'museum',
            run: museumCase['run']! as String)
      else if (document['location'] == 'museum' && plan != null)
        {
          ...document,
          'id':
              '$museumId.expedition.${plan['theme']}.${plan['run']}.questions2',
          'version': 1,
          'previous_ending_step': null,
          'title': catalogue.routes
              .firstWhere((route) => route['id'] == plan['theme'])['title'],
          'starting_hall': catalogue.task(
              (plan['tasks']! as List<Object?>).first! as String)!['room'],
          'steps': [
            {
              ...((document['steps']! as List<Object?>).first!
                  as Map<String, Object?>),
              'title': (plan['tasks']! as List<Object?>).length == 1
                  ? {
                      'ru': 'Одно любопытное открытие',
                      'en': 'One curious discovery'
                    }
                  : {'ru': 'По следам деталей', 'en': 'Follow the details'},
              'text': (plan['tasks']! as List<Object?>).length == 1
                  ? {
                      'ru':
                          'Ты выбрал одно открытие. Я покажу, в какой зал идти. Рассмотри настоящий экспонат и ответь на вопрос — это и будет наше маленькое законченное приключение.',
                      'en':
                          'You chose one discovery. I will show you which room to visit. Look at the real object and answer a question — that is our complete little adventure.'
                    }
                  : {
                      'ru':
                          'Будем искать любопытные детали, переходя из зала в зал. Я подскажу, куда идти и на что смотреть. Можно остановиться в любой момент: твоё место сохранится.',
                      'en':
                          'We will follow curious details from room to room. I will show you where to go and what to look at. You can pause whenever you like; your place is saved.'
                    },
            },
            for (final id in plan['tasks']! as List<Object?>)
              expeditionStep(catalogue.task(id! as String)!),
            {
              ...((document['steps']! as List<Object?>).last!
                  as Map<String, Object?>),
              'title': {
                'ru': 'Экспедиция завершена',
                'en': 'Expedition complete'
              },
              'text': (plan['tasks']! as List<Object?>).length == 1
                  ? {
                      'ru':
                          'Ты присмотрелся и нашёл ответ. Одно открытие — уже целое приключение! Сохрани открытку на память. На сегодня можно закончить.',
                      'en':
                          'You looked closely and found the answer. One discovery makes a complete little adventure! Save a postcard to remember it. You can stop here for today.'
                    }
                  : {
                      'ru':
                          'Все открытия этой экспедиции собраны. Сохрани открытку на память о том, что заметил. Следующее приключение подождёт, пока ты захочешь вернуться.',
                      'en':
                          'You found every discovery in this expedition. Save a postcard of what you noticed. The next adventure can wait until you want to return.'
                    }
            },
          ],
        }
      else if (document['location'] == 'home' && epilogue != null)
        {
          ...document,
          'id': '$museumId.home.epilogue.${epilogue['story_id']}',
          'version': 1,
          'previous_ending_step': null,
          'practice': true,
          'title': (catalogue.json['epilogue_story']!
              as Map<String, Object?>)['title'],
          'steps': [
            {
              ...((document['steps']! as List<Object?>).first!
                  as Map<String, Object?>),
              'title': (catalogue.json['epilogue_story']!
                  as Map<String, Object?>)['title'],
              'text': (catalogue.json['epilogue_story']!
                  as Map<String, Object?>)['intro']
            },
            for (final id in (epilogue['task_ids']! as List<Object?>)
                .cast<String>()
                .where((id) => catalogue.task(id) != null)
                .take(3))
              {
                ...expeditionStep(epilogueTask(
                    catalogue.task(id)!,
                    (catalogue.json['epilogue_pictures']
                            as Map<String, Object?>? ??
                        {}))),
                'text': (catalogue.json['epilogue_story']!
                    as Map<String, Object?>)['task_intro']
              },
            {
              ...((document['steps']! as List<Object?>).last!
                  as Map<String, Object?>),
              'title': (catalogue.json['epilogue_story']!
                  as Map<String, Object?>)['ending_title'],
              'text': (catalogue.json['epilogue_story']!
                  as Map<String, Object?>)['ending_text']
            },
          ],
        }
      else if (document['location'] == 'home' && changes)
        {
          ...document,
          'id': '$museumId.home.changes',
          'version': 1,
          'previous_ending_step': null,
          'title': (catalogue.json['changes_story']!
              as Map<String, Object?>)['title'],
          'steps': [
            {
              ...((document['steps']! as List<Object?>).first!
                  as Map<String, Object?>),
              'title': (catalogue.json['changes_story']!
                  as Map<String, Object?>)['title'],
              'text': (catalogue.json['changes_story']!
                  as Map<String, Object?>)['text']
            },
            for (final id in (catalogue.json['changes_story']!
                as Map<String, Object?>)['task_ids']! as List<Object?>)
              expeditionStep(catalogue.task(id! as String)!),
            {
              ...((document['steps']! as List<Object?>).last!
                  as Map<String, Object?>),
              'title': (catalogue.json['changes_story']!
                  as Map<String, Object?>)['ending_title'],
              'text': (catalogue.json['changes_story']!
                  as Map<String, Object?>)['ending_text']
            },
          ],
        }
      else if (document['location'] == 'home' && bonus && daily.isEmpty)
        selectedCaseStory(ref, document, catalogue, 'home')
      else if (document['location'] == 'home' && daily.isNotEmpty)
        {
          ...document,
          'id': '$museumId.home.daily.$daily',
          'version': 1,
          'title': {'ru': 'Приключение дня', 'en': 'Today’s adventure'},
          'steps': [
            {
              ...((document['steps']! as List<Object?>).first!
                  as Map<String, Object?>),
              'title': dailyCopy['title'],
              'text': dailyCopy['text']
            },
            for (final task in dailySelection) expeditionStep(task),
            {
              ...((document['steps']! as List<Object?>).last!
                  as Map<String, Object?>),
              'title': dailyCopy['ending_title'],
              'text': dailyCopy['ending_text']
            },
          ],
        }
      else if (document['location'] == 'home')
        {
          ...document,
          'version': 4,
          'previous_ending_step': 16,
          'steps': [
            for (final raw in (document['steps']! as List<Object?>)
                .take((document['steps']! as List<Object?>).length - 1)
                .cast<Map<String, Object?>>())
              {
                ...raw,
                if (raw['kind'] != 'introduction')
                  'task_id': 'legacy-home-${raw['id']}'
              },
            for (final task in catalogue.tasks.where((task) =>
                task['mode'] == 'home' &&
                task['kind'] != 'legacy' &&
                task['case_id'] == null &&
                task['episode_id'] == null))
              expeditionStep(task),
            (document['steps']! as List<Object?>).last,
          ],
        }
      else
        document,
  ];
});

List<Map<String, Object?>> dailyTasksFor(
    Ref ref, AdventureCatalogue catalogue, String museumId, String day) {
  final tasks = catalogue.tasks
      .where((task) =>
          task['mode'] == 'home' &&
          task['kind'] != 'legacy' &&
          task['case_id'] == null &&
          task['episode_id'] == null)
      .toList();
  final prefs = ref.read(preferencesProvider);
  final owner = ref.read(progressOwnerProvider);
  final saved =
      prefs?.getStringList('anfilada.daily.tasks.$owner.$museumId.$day');
  if (saved != null && saved.every((id) => catalogue.task(id) != null)) {
    return saved.map((id) => catalogue.task(id)!).toList();
  }
  var interactive = tasks.where((task) => task['kind'] != 'field').toList();
  final creative = tasks.where((task) => task['kind'] == 'field').toList();
  final old = prefs?.getString(
      'anfilada.story.v2.$owner.$museumId.$museumId.home.daily.$day.1');
  if (old != null) {
    interactive = ['home-vasily-duel', 'home-curator', 'home-palette']
        .map((id) => catalogue.task(id)!)
        .toList();
  }
  final date = day.isEmpty ? 0 : DateTime.parse(day).day;
  return [
    interactive[date % interactive.length],
    creative[(date ~/ 3) % creative.length],
    interactive[(date + 1) % interactive.length]
  ];
}

final homeBonusRunProvider = StateProvider<bool>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final prefs = ref.watch(preferencesProvider);
  final selected = prefs?.getBool('anfilada.home.bonus.$owner');
  if (selected != null) return selected;
  final museum = ref.watch(selectedStoryMuseumProvider);
  final previousVisit = prefs?.getKeys().any((key) =>
          key.startsWith('anfilada.story.v2.$owner.$museum.$museum.home.')) ??
      false;
  final daily = prefs?.getString('anfilada.home.daily.$owner') ?? '';
  final changes = prefs?.getBool('anfilada.home.changes.$owner') ?? false;
  // New guests get the complete reference case. Never displace an existing run.
  return !previousVisit && daily.isEmpty && !changes;
});
final selectHomeBonusProvider = Provider((ref) => (bool value) async {
      final owner = ref.read(progressOwnerProvider);
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setBool('anfilada.home.bonus.$owner', value)) {
        return false;
      }
      if (owner != ref.read(progressOwnerProvider)) return false;
      ref.read(homeBonusRunProvider.notifier).state = value;
      return true;
    });

final homeDailyRunProvider = StateProvider<String>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  return ref
          .watch(preferencesProvider)
          ?.getString('anfilada.home.daily.$owner') ??
      '';
});
final selectHomeDailyProvider = Provider((ref) => (bool daily) async {
      final owner = ref.read(progressOwnerProvider);
      final day =
          adventureDay(DateTime.now()).toIso8601String().substring(0, 10);
      final value = daily ? day : '';
      final prefs = ref.read(preferencesProvider);
      if (daily && prefs != null) {
        final catalogue = ref.read(adventureCatalogueProvider);
        final museum = catalogue.json['museum_id']! as String;
        final ids = dailyTasksFor(ref, catalogue, museum, day)
            .map((task) => task['id']! as String)
            .toList();
        if (!await prefs.setStringList(
            'anfilada.daily.tasks.$owner.$museum.$day', ids)) {
          return false;
        }
      }
      if (prefs != null &&
          !await prefs.setString('anfilada.home.daily.$owner', value)) {
        return false;
      }
      ref.read(homeDailyRunProvider.notifier).state = value;
      return true;
    });
final currentMuseumRoomProvider = StateProvider<String>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final day = adventureDay(DateTime.now()).toIso8601String().substring(0, 10);
  return ref
          .watch(preferencesProvider)
          ?.getString('anfilada.room.$owner.$day') ??
      '';
});
final reportMuseumRoomProvider = Provider((ref) => (String room) async {
      final owner = ref.read(progressOwnerProvider);
      final day =
          adventureDay(DateTime.now()).toIso8601String().substring(0, 10);
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setString('anfilada.room.$owner.$day', room)) {
        return false;
      }
      ref.read(currentMuseumRoomProvider.notifier).state = room;
      return true;
    });

final homeChangesRunProvider = StateProvider<bool>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  return ref
          .watch(preferencesProvider)
          ?.getBool('anfilada.home.changes.$owner') ??
      false;
});
final selectHomeChangesProvider = Provider((ref) => (bool value) async {
      final owner = ref.read(progressOwnerProvider);
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setBool('anfilada.home.changes.$owner', value)) {
        return false;
      }
      if (owner != ref.read(progressOwnerProvider)) return false;
      ref.read(homeChangesRunProvider.notifier).state = value;
      return true;
    });

// A detour overlays the selected visit; clearing it restores that visit's exact ID.
final museumDetourProvider = StateProvider<Map<String, Object?>?>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final raw = ref
      .watch(preferencesProvider)
      ?.getString('anfilada.museum.detour.$owner');
  return raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
});
final selectMuseumDetourProvider = Provider((ref) => (String? room) async {
      final owner = ref.read(progressOwnerProvider),
          prefs = ref.read(preferencesProvider);
      Map<String, Object?>? value;
      if (room != null) {
        final catalogue = ref.read(adventureCatalogueProvider);
        final completed = ref.read(adventureStatusProvider).taskIds;
        final tasks = catalogue.tasks
            .where((task) =>
                task['mode'] == 'museum' &&
                task['room'] == room &&
                task['case_id'] == null)
            .toList();
        tasks.sort((a, b) => (completed.contains(a['id']) ? 1 : 0)
            .compareTo(completed.contains(b['id']) ? 1 : 0));
        if (tasks.isEmpty) return false;
        value = {
          'room': room,
          'tasks': tasks.take(2).map((task) => task['id']).toList(),
          'run': DateTime.now().microsecondsSinceEpoch.toString()
        };
      }
      if (prefs != null) {
        final saved = value == null
            ? await prefs.remove('anfilada.museum.detour.$owner')
            : await prefs.setString(
                'anfilada.museum.detour.$owner', jsonEncode(value));
        if (!saved) return false;
      }
      if (owner != ref.read(progressOwnerProvider)) return false;
      ref.read(museumDetourProvider.notifier).state = value;
      return true;
    });

Map<String, Object?> selectedCaseStory(Ref ref, Map<String, Object?> template,
    AdventureCatalogue catalogue, String mode,
    {String? run}) {
  final baseline =
      caseStory(template, catalogue, mode, expeditionStep, run: run);
  final lead = ref.watch(caseLeadProvider(baseline['id']! as String));
  return lead == 'people'
      ? baseline
      : caseStory(template, catalogue, mode, expeditionStep,
          run: run, lead: lead);
}
