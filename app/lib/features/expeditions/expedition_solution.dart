import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/progress_sync.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'game_controller.dart';
import 'new_puzzles.dart';
import 'difference_puzzle.dart';

final curatedExhibitionProvider =
    Provider.family<Map<String, Object?>?, String>((ref, id) {
  final owner = ref.watch(progressOwnerProvider);
  final saved =
      ref.watch(preferencesProvider)?.getString('anfilada.exhibit.$owner.$id');
  return saved == null ? null : jsonDecode(saved) as Map<String, Object?>;
});

class ExpeditionSolution extends ConsumerWidget {
  const ExpeditionSolution({required this.taskId, super.key});
  final String taskId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    final task = catalogue.task(taskId);
    if (task == null || task['kind'] == 'legacy') return const SizedBox();
    final locale = ref.watch(localeProvider);
    final l10n = AppL10n.of(context);
    final creation = ref.watch(curatedExhibitionProvider(taskId));
    final taskPicture = task['picture_quest_id'] == null
        ? null
        : ref
            .read(bundledContentProvider)
            .quest(task['picture_quest_id']! as String, locale)
            ?.picture;
    final pictures = [
      for (final id in [
        'crab-for-breakfast',
        'the-feathered-musician',
        'floras-staff',
        'man-in-the-red-cap'
      ])
        if (ref.read(bundledContentProvider).quest(id, locale)?.picture
            case final picture?)
          picture
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (task['kind'] == 'field' && task['mode'] != 'museum')
        for (final action in task['actions']! as List<Object?>)
          ListTile(
              leading: const Icon(Icons.check),
              title: Text(catalogue.text(action, locale))),
      if (task['kind'] != 'evidence' &&
          (task['kind'] == 'duel' ||
              task['kind'] == 'observation' ||
              task['kind'] == 'deduction' ||
              task['kind'] == 'difference' ||
              task['mode'] == 'museum'))
        for (final question in (task['questions']! as List<Object?>)
            .cast<Map<String, Object?>>())
          ListTile(
              title: Text(catalogue.text(question['prompt'], locale)),
              subtitle: Text(catalogue.text(
                  (question['options']!
                      as List<Object?>)[question['answer']! as int],
                  locale))),
      if (task['kind'] == 'evidence')
        for (final question in (task['questions']! as List<Object?>)
            .cast<Map<String, Object?>>()) ...[
          Text(catalogue.text(question['prompt'], locale)),
          for (final index
              in (question['answers']! as List<Object?>).cast<int>())
            ListTile(
                leading: const Icon(Icons.check),
                title: Text(catalogue.text(
                    (question['options']! as List<Object?>)[index], locale))),
        ],
      if (task['kind'] == 'difference')
        DifferenceCopy(task: task, altered: true),
      if (task['kind'] == 'match')
        MatchingSolution(task: task, catalogue: catalogue, locale: locale),
      if (task['kind'] == 'inspect') ...[
        DetailHuntImage(
            task: task,
            picture: taskPicture!,
            found: (task['targets']! as List<Object?>).length),
        Text('${taskPicture.author} · ${taskPicture.license}',
            style: Theme.of(context).textTheme.bodySmall),
        for (final target
            in (task['targets']! as List<Object?>).cast<Map<String, Object?>>())
          ListTile(
              leading: const Icon(Icons.check),
              title: Text(catalogue.text(target['label'], locale))),
      ],
      if (task['kind'] == 'palette') ...[
        Text('${l10n.expRed} + ${l10n.expYellow} → ${l10n.expOrange}'),
        Text('${l10n.expYellow} + ${l10n.expBlue} → ${l10n.expGreen}'),
        Text('${l10n.expRed} + ${l10n.expBlue} → ${l10n.expPurple}'),
      ],
      if (creation != null) ...[
        Text(creation['title']! as String,
            style: Theme.of(context).textTheme.headlineSmall),
        for (final index in (creation['choices']! as List<Object?>).cast<int>())
          Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Column(children: [
                Image.asset(pictures[index].asset, height: 180),
                Text(pictures[index].caption),
                Text('${pictures[index].author} · ${pictures[index].license}',
                    style: Theme.of(context).textTheme.bodySmall)
              ])),
      ],
    ]);
  }
}
