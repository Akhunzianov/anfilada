import '../../core/narration/narration_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/domain/story.dart';
import 'game_controller.dart';
import 'game_model.dart';
import 'new_puzzles.dart';
import 'difference_puzzle.dart';
import 'museum_guidance.dart';
import 'task_feedback.dart';
import 'expedition_solution.dart';
import 'expedition_plan.dart';
import 'dart:convert';
import '../../core/progress_sync.dart';

class ExpeditionTask extends ConsumerStatefulWidget {
  const ExpeditionTask(
      {required this.taskId,
      required this.checkpoint,
      required this.save,
      this.taskOverride,
      super.key});
  final String taskId;
  final Map<String, Object?>? taskOverride;
  final StoryCheckpoint checkpoint;
  final Future<bool> Function(StoryCheckpoint) save;
  @override
  ConsumerState<ExpeditionTask> createState() => _ExpeditionTaskState();
}

class _ExpeditionTaskState extends ConsumerState<ExpeditionTask> {
  bool away = false;
  final Set<int> colours = {};
  final title = TextEditingController();
  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<bool> complete(List<int> answers) =>
      widget.save(widget.checkpoint.copyWith(puzzle: answers, solved: true));
  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    final task = widget.taskOverride ?? catalogue.task(widget.taskId)!;
    final locale = ref.watch(localeProvider);
    final l10n = AppL10n.of(context);
    final activity = switch (task['kind']) {
      'difference' => DifferencePuzzle(
          task: task, checkpoint: widget.checkpoint, save: widget.save),
      'duel' => duel(context, catalogue, task, locale),
      'curate' => curate(context, catalogue, task, locale),
      'palette' => palette(context),
      'match' => MatchingPuzzle(
          task: task,
          catalogue: catalogue,
          locale: locale,
          checkpoint: widget.checkpoint,
          save: widget.save),
      'inspect' => DetailHuntPuzzle(
          task: task,
          catalogue: catalogue,
          locale: locale,
          checkpoint: widget.checkpoint,
          save: widget.save),
      _ => field(context, catalogue, task, locale, l10n),
    };
    if (task['mode'] != 'museum') {
      if (task['kind'] == 'observation' && task['picture_quest_id'] is String) {
        final picture = ref
            .read(bundledContentProvider)
            .quest(task['picture_quest_id']! as String, locale)
            ?.picture;
        if (picture != null) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PictureBanner(picture: picture, showCaption: true, height: 240),
                activity
              ]);
        }
      }
      return activity;
    }
    final room = task['room']! as String;
    final arrived = widget.checkpoint.puzzle.contains(-1) ||
        ref.watch(currentMuseumRoomProvider) == room;
    if (!arrived || away) return activity;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      activity,
      const SizedBox(height: AppSpacing.md),
      ExpansionTile(
        key: ValueKey('arrived-guidance-$room'),
        title: Text(
            '${AppL10n.of(context).visitAtDestination} · ${AppL10n.of(context).storyRoom(room)}'),
        children: [
          MuseumGuidance(
              task: task,
              checkpoint: widget.checkpoint,
              save: widget.save,
              arrived: true)
        ],
      ),
    ]);
  }

  Widget field(BuildContext context, AdventureCatalogue catalogue,
      Map<String, Object?> task, String locale, AppL10n l10n) {
    final inMuseum = task['mode'] == 'museum';
    final room = task['room']! as String;
    final arrived = !inMuseum ||
        widget.checkpoint.puzzle.contains(-1) ||
        ref.watch(currentMuseumRoomProvider) == room;
    final actions = task['actions']! as List<Object?>;
    if (!arrived) {
      return MuseumGuidance(
          task: task,
          checkpoint: widget.checkpoint,
          save: widget.save,
          arrived: false);
    }
    if (away) {
      return Column(children: [
        const PixelVasily(size: 192, motion: VasilyMotion.walking),
        Text(l10n.expAway,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
            key: const ValueKey('field-return'),
            onPressed: () => setState(() => away = false),
            child: Text(inMuseum ? l10n.expAnswerReady : l10n.expReturn)),
      ]);
    }
    if (task['kind'] == 'evidence') {
      return EvidencePuzzle(
          task: task,
          catalogue: catalogue,
          locale: locale,
          checkpoint: widget.checkpoint,
          save: widget.save,
          onExplore: inMuseum ? () => setState(() => away = true) : null,
          picture: inMuseum || task['picture_quest_id'] == null
              ? null
              : ref
                  .read(bundledContentProvider)
                  .quest(task['picture_quest_id']! as String, locale)
                  ?.picture);
    }
    if (inMuseum ||
        task['kind'] == 'observation' ||
        task['kind'] == 'deduction') {
      return museumQuestion(context, catalogue, task, locale);
    }
    final checked =
        widget.checkpoint.puzzle.where((index) => index >= 0).toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton(
          key: const ValueKey('field-explore'),
          onPressed: () => setState(() => away = true),
          child: Text(l10n.expLook)),
      for (final (index, action) in actions.indexed)
        CheckboxListTile(
          key: ValueKey('field-check-$index'),
          contentPadding: EdgeInsets.zero,
          value: checked.contains(index),
          title: Text(catalogue.text(action, locale)),
          onChanged: (value) => widget.save(widget.checkpoint.copyWith(puzzle: [
            -1,
            ...{...checked}
              ..remove(index)
              ..addAll(value == true ? [index] : [])
          ])),
        ),
      FilledButton(
          key: const ValueKey('field-complete'),
          onPressed:
              checked.length == actions.length ? () => complete([1]) : null,
          child: Text(l10n.expDone)),
      if (inMuseum)
        Text(l10n.expHonest, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }

  Widget museumQuestion(BuildContext context, AdventureCatalogue catalogue,
      Map<String, Object?> task, String locale) {
    final l10n = AppL10n.of(context);
    final questions =
        (task['questions']! as List<Object?>).cast<Map<String, Object?>>();
    final answers =
        widget.checkpoint.puzzle.where((value) => value >= 0).toList();
    final question = questions[answers.length];
    final options = question['options']! as List<Object?>;
    final wrong = widget.checkpoint.attempts;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (questions.length > 1)
        Text('${l10n.expClue} ${answers.length + 1} / ${questions.length}'),
      if (answers.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
                catalogue.text(
                    questions[answers.length - 1]['explanation'], locale),
                key: const ValueKey('previous-answer-explanation'))),
      VasilyTheory(question: question, wrong: wrong.isNotEmpty),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Text(catalogue.text(question['prompt'], locale),
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w600))),
        NarrationButton(
            text: [
          catalogue.text(question['prompt'], locale),
          ...options.map((option) => catalogue.text(option, locale))
        ].join('. '))
      ]),
      const SizedBox(height: AppSpacing.sm),
      if (task['mode'] == 'museum')
        OutlinedButton.icon(
            key: const ValueKey('field-explore'),
            onPressed: () => setState(() => away = true),
            icon: const Icon(Icons.search),
            label: Text(l10n.expLook)),
      const SizedBox(height: AppSpacing.sm),
      for (final (index, option) in options.indexed)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton(
              key: ValueKey('museum-answer-$index'),
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(AppSpacing.md)),
              onPressed: wrong.contains(index)
                  ? null
                  : () async {
                      if (index != question['answer']) {
                        await widget.save(widget.checkpoint
                            .copyWith(attempts: [...wrong, index]));
                      } else {
                        final next = [...answers, index];
                        if (next.length == questions.length) {
                          await widget.save(widget.checkpoint.copyWith(
                              puzzle: next, attempts: [], solved: true));
                        } else {
                          await widget.save(widget.checkpoint
                              .copyWith(puzzle: [-1, ...next], attempts: []));
                        }
                      }
                    },
              child: Row(children: [
                Icon(
                    wrong.contains(index)
                        ? Icons.close
                        : Icons.radio_button_unchecked,
                    size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(catalogue.text(option, locale))),
              ]),
            )),
      ProgressiveHint(
          key: ValueKey(
              'museum-observation-hint-${task['id']}-${answers.length}'),
          id: '${task['id']}-${answers.length}',
          steps: catalogue.coachingSteps(question, locale),
          wrong: wrong.isNotEmpty,
          feedback: wrong.isEmpty
              ? ''
              : catalogue.text(
                  (question['response_hints']
                      as Map<String, Object?>?)?['${wrong.last}'],
                  locale),
          hint: catalogue.text(question['hint'], locale).isNotEmpty
              ? catalogue.text(question['hint'], locale)
              : l10n.feedbackCompare),
      if (wrong.isNotEmpty)
        const SizedBox(key: ValueKey('museum-observation-hint')),
    ]);
  }

  Widget duel(BuildContext context, AdventureCatalogue catalogue,
      Map<String, Object?> task, String locale) {
    final l10n = AppL10n.of(context);
    final questions =
        (task['questions']! as List<Object?>).cast<Map<String, Object?>>();
    final answers = widget.checkpoint.puzzle;
    final right = answers.indexed
        .where((entry) => entry.$2 == questions[entry.$1]['answer'])
        .length;
    if (answers.length == questions.length) {
      return Column(children: [
        PixelVasily(
            size: 160,
            skin: ref.watch(cachedVasilySkinProvider),
            loop: false,
            motion:
                right >= 2 ? VasilyMotion.sheepish : VasilyMotion.inspecting),
        if (right >= 2) Text(l10n.vasilyAdmitsMistake),
        Text(right >= 2 ? l10n.expDuelWin : l10n.expDuelLose,
            style: Theme.of(context).textTheme.headlineSmall),
        if (right >= 2)
          FilledButton(
              key: const ValueKey('duel-complete'),
              onPressed: () => complete(answers),
              child: Text(l10n.expDone))
        else
          FilledButton(
              key: const ValueKey('duel-retry'),
              onPressed: () =>
                  widget.save(widget.checkpoint.copyWith(puzzle: [])),
              child: Text(l10n.expRetryDuel)),
      ]);
    }
    final question = questions[answers.length];
    final options = (question['options']! as List<Object?>);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const PixelVasily(size: 128, motion: VasilyMotion.thinking),
        Expanded(
            child: Text(
                '${l10n.expYou}: $right\n${l10n.expVasily}: ${answers.isNotEmpty ? 1 : 0}\n${answers.length + 1} / ${questions.length}',
                style: Theme.of(context).textTheme.titleLarge))
      ]),
      Text(catalogue.text(question['prompt'], locale),
          style: Theme.of(context).textTheme.headlineSmall),
      for (final (index, option) in options.indexed)
        Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: OutlinedButton(
                key: ValueKey('duel-answer-$index'),
                onPressed: () => widget.save(
                    widget.checkpoint.copyWith(puzzle: [...answers, index])),
                child: Text(catalogue.text(option, locale)))),
    ]);
  }

  List<Picture> paintings() {
    final content = ref.read(bundledContentProvider);
    final locale = ref.read(localeProvider);
    return [
      for (final id in [
        'crab-for-breakfast',
        'the-feathered-musician',
        'floras-staff',
        'man-in-the-red-cap'
      ])
        if (content.quest(id, locale)?.picture case final picture?) picture
    ];
  }

  Widget curate(BuildContext context, AdventureCatalogue catalogue,
      Map<String, Object?> task, String locale) {
    final l10n = AppL10n.of(context);
    final selected = widget.checkpoint.puzzle.toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.expCuratorChoose),
      for (final (index, picture) in paintings().indexed)
        CheckboxListTile(
            key: ValueKey('curate-$index'),
            value: selected.contains(index),
            title: Text(picture.caption),
            secondary: SizedBox(
                width: 64,
                height: 64,
                child: Image.asset(picture.asset, fit: BoxFit.cover)),
            onChanged: (value) {
              final next = {...selected};
              if (value == true) {
                if (next.length < 3) next.add(index);
              } else {
                next.remove(index);
              }
              widget.save(widget.checkpoint.copyWith(puzzle: next.toList()));
            }),
      TextField(
          controller: title,
          decoration: InputDecoration(labelText: l10n.expCuratorTitle),
          maxLength: 80),
      FilledButton(
          key: const ValueKey('curate-complete'),
          onPressed: selected.length == 3
              ? () async {
                  final prefs = ref.read(preferencesProvider);
                  final owner = ref.read(progressOwnerProvider);
                  final saved = prefs == null ||
                      await prefs.setString(
                          'anfilada.exhibit.$owner.${widget.taskId}',
                          jsonEncode({
                            'title': title.text.trim().isEmpty
                                ? catalogue.text(task['title'], locale)
                                : title.text.trim(),
                            'choices': selected.toList()
                          }));
                  if (!saved || !context.mounted) return;
                  ref.invalidate(curatedExhibitionProvider(widget.taskId));
                  await complete(selected.toList());
                }
              : null,
          child: Text(l10n.expCuratorSave)),
    ]);
  }

  Widget palette(BuildContext context) {
    final l10n = AppL10n.of(context);
    final done = widget.checkpoint.puzzle;
    final targets = [l10n.expOrange, l10n.expGreen, l10n.expPurple];
    final names = [l10n.expRed, l10n.expYellow, l10n.expBlue];
    final paints = [
      Colors.red.shade700,
      Colors.amber.shade600,
      Colors.blue.shade700
    ];
    final goal = done.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const PixelVasily(size: 144, motion: VasilyMotion.thinking),
        AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Container(
                key: ValueKey('mix-goal-$goal'),
                width: 80,
                height: 80,
                color: [Colors.orange, Colors.green, Colors.purple][goal])),
      ]),
      Text(targets[goal],
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (var index = 0; index < 3; index++)
          FilterChip(
              key: ValueKey('paint-$index'),
              avatar: Icon(Icons.square, color: paints[index]),
              label: Text(names[index]),
              selected: colours.contains(index),
              onSelected: (value) => setState(() {
                    if (value) {
                      colours.add(index);
                    } else {
                      colours.remove(index);
                    }
                  }))
      ]),
      FilledButton(
          key: const ValueKey('paint-mix'),
          onPressed: colours.length == 2
              ? () async {
                  final needed = const [
                    {0, 1},
                    {1, 2},
                    {0, 2}
                  ][goal];
                  if (colours.containsAll(needed)) {
                    setState(() => colours.clear());
                    if (goal == 2) {
                      await complete([0, 1, 2]);
                    } else {
                      await widget.save(widget.checkpoint
                          .copyWith(puzzle: [...done, goal], attempts: []));
                    }
                  } else {
                    await widget
                        .save(widget.checkpoint.copyWith(attempts: [1]));
                  }
                }
              : null,
          child: Text(l10n.expMix)),
      if (widget.checkpoint.attempts.isNotEmpty) Text(l10n.commonRetry),
    ]);
  }
}
