import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../story/domain/story.dart';
import 'game_controller.dart';
import 'game_model.dart';
import 'case_board.dart';

final museumCaseProvider = StateProvider<Map<String, Object?>?>((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final raw =
      ref.watch(preferencesProvider)?.getString('anfilada.museum.case.$owner');
  return raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
});
final selectMuseumCaseProvider = Provider((ref) => (bool start) async {
      final owner = ref.read(progressOwnerProvider),
          prefs = ref.read(preferencesProvider);
      final value = start
          ? <String, Object?>{
              'id': 'postcard',
              'run': DateTime.now().microsecondsSinceEpoch.toString(),
              'started_at': DateTime.now().toUtc().toIso8601String()
            }
          : null;
      if (prefs != null) {
        final saved = value == null
            ? await prefs.remove('anfilada.museum.case.$owner')
            : await prefs.setString(
                'anfilada.museum.case.$owner', jsonEncode(value));
        if (!saved) return false;
      }
      if (owner != ref.read(progressOwnerProvider)) return false;
      ref.read(museumCaseProvider.notifier).state = value;
      return true;
    });

Map<String, Object?> caseStory(
    Map<String, Object?> template,
    AdventureCatalogue catalogue,
    String mode,
    Map<String, Object?> Function(Map<String, Object?>) step,
    {String? run,
    String lead = 'people'}) {
  final data = (catalogue.json['cases']! as List<Object?>).first!
      as Map<String, Object?>;
  final ids = [
    ...((data['tasks']! as Map<String, Object?>)[mode]! as List<Object?>)
  ];
  if (lead == 'objects') {
    final first = ids[0];
    ids[0] = ids[1];
    ids[1] = first;
  }
  final originals = template['steps']! as List<Object?>;
  return {
    ...template,
    'id':
        '${template['museum_id']}.case.${data['id']}.$mode${run == null ? '' : '.$run'}',
    'version': 1,
    'previous_ending_step': null,
    'case_id': data['id'],
    'title': data['title'],
    'starting_hall': '249',
    'steps': [
      {
        ...(originals.first! as Map<String, Object?>),
        'title': data['title'],
        'text': data['intro']
      },
      for (final id in ids) step(catalogue.task(id! as String)!),
      {
        ...(originals.last! as Map<String, Object?>),
        'title': data['ending_title'],
        'text': data['ending_text']
      },
    ],
  };
}

class CaseCluePanel extends ConsumerWidget {
  const CaseCluePanel(
      {required this.story,
      required this.checkpoint,
      this.expanded = false,
      super.key});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  final bool expanded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (story.caseId == null) return const SizedBox();
    final catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    final data = (catalogue.json['cases']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .firstWhere((item) => item['id'] == story.caseId);
    final clues =
        (data['clues']! as List<Object?>).cast<Map<String, Object?>>();
    bool unlocked(Map<String, Object?> clue) {
      final index = story.steps.indexWhere((step) =>
          catalogue.task(step.taskId ?? '')?['clue_id'] == clue['id']);
      return index >= 0 &&
          (checkpoint.step > index ||
              checkpoint.step == index && checkpoint.solved);
    }

    final body =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CaseBoard(story: story, checkpoint: checkpoint),
      const SizedBox(height: AppSpacing.md),
      Text(catalogue.text(data['fiction_notice'], locale),
          style: Theme.of(context).textTheme.bodySmall),
      for (final clue in clues)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(unlocked(clue)
                ? Icons.check_circle_outline
                : Icons.lock_outline),
            title: Text(unlocked(clue)
                ? catalogue.text(clue['title'], locale)
                : l10n.caseClueLocked),
            subtitle: unlocked(clue)
                ? Text(catalogue.text(clue['text'], locale))
                : null),
    ]);
    if (expanded) return body;
    return ExpansionTile(
        key: const ValueKey('case-clues'),
        tilePadding: EdgeInsets.zero,
        title: Text(
            '${l10n.caseClues} ${clues.where(unlocked).length} / ${clues.length}'),
        children: [
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: body),
        ]);
  }
}
