import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'quest_providers.dart';

/// One quest: Vasily asks, the child answers, and a right answer unlocks the story.
class QuestPlayScreen extends ConsumerWidget {
  const QuestPlayScreen({required this.questId, super.key});

  final String questId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final quest = ref.watch(questProvider(questId));
    if (quest == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.questTitle)),
        body: AppEmptyState(message: l10n.questsEmpty),
      );
    }
    final solved = ref.watch(solvedQuestIdsProvider).contains(quest.id);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.questTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _VasilyAsks(prompt: quest.prompt),
          const SizedBox(height: AppSpacing.md),
          if (!solved && quest.mode == QuestMode.hall)
            _FindInHallHint(hallSlug: quest.hallSlug),
          // An 'anywhere' quest is about the picture, so it is shown with the question;
          // a hall quest's picture would give the answer away until it is solved.
          if (!solved && quest.mode == QuestMode.anywhere)
            if (quest.picture case final picture?)
              PictureBanner(
                picture: picture,
                height: 240,
                borderRadius: AppRadius.all,
                showCaption: false,
              ),
          const SizedBox(height: AppSpacing.md),
          if (solved)
            _Solved(quest: quest)
          else
            for (final (i, option) in quest.options.indexed) ...[
              _OptionButton(quest: quest, index: i, label: option),
              const SizedBox(height: AppSpacing.sm),
            ],
        ],
      ),
    );
  }
}

class _VasilyAsks extends ConsumerWidget {
  const _VasilyAsks({required this.prompt});

  final String prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skin = ref.watch(profileProvider).valueOrNull?.equippedSkin ??
        'vasily.default';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        VasilyAvatar(skin: skin, size: 52),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.card,
              boxShadow: AppShadows.card,
              borderRadius: BorderRadius.only(
                topLeft: AppRadius.card,
                topRight: AppRadius.card,
                bottomRight: AppRadius.card,
              ),
            ),
            child: Text(prompt, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      ],
    );
  }
}

class _FindInHallHint extends ConsumerWidget {
  const _FindInHallHint({required this.hallSlug});

  final String hallSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    String? number;
    for (final course
        in ref.watch(coursesViewProvider).valueOrNull ?? const <Course>[]) {
      for (final hall in course.halls) {
        if (hall.slug == hallSlug) number = hall.number;
      }
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 4),
      decoration: const BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: AppRadius.button,
      ),
      child: Row(
        children: [
          const Icon(Icons.travel_explore, color: AppColors.ink),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(l10n.questFindInHall(number ?? '—'))),
        ],
      ),
    );
  }
}

class _OptionButton extends ConsumerWidget {
  const _OptionButton({
    required this.quest,
    required this.index,
    required this.label,
  });

  final Quest quest;
  final int index;
  final String label;

  Future<void> _answer(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await ref.read(answerQuestProvider)(quest, index);
    final String? message = switch (outcome) {
      QuestOutcome.wrong => l10n.questWrong,
      QuestOutcome.savedOffline => l10n.commonOffline,
      QuestOutcome.solved => null,
      QuestOutcome.storageFailed => l10n.activitySaveFailed,
    };
    if (outcome == QuestOutcome.wrong) {
      ref
          .read(questWrongTriesProvider(quest.id).notifier)
          .update((tried) => {...tried, index});
    }
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tried = ref.watch(questWrongTriesProvider(quest.id)).contains(index);
    final color = AppColors.questOptions[index % AppColors.questOptions.length];
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: tried ? 0.35 : 1,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size.fromHeight(56),
          alignment: Alignment.centerLeft,
        ),
        onPressed: tried ? null : () => _answer(context, ref),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.card.withValues(alpha: 0.25),
              child: Text('${index + 1}',
                  style: const TextStyle(color: AppColors.card)),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

/// Celebration, the story the quest unlocked, and the way on.
class _Solved extends ConsumerWidget {
  const _Solved({required this.quest});

  final Quest quest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.success,
              borderRadius: AppRadius.all,
            ),
            child: Row(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 32)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '${l10n.questSolved}\n${quest.options[quest.answerIndex]}',
                    style: text.titleMedium?.copyWith(color: AppColors.card),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (quest.picture case final picture?)
                  PictureBanner(picture: picture, height: 220),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('📜 ${l10n.questStoryTitle}',
                          style: text.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      Text(quest.story, style: text.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _NextQuestButton(after: quest),
        ],
      ),
    );
  }
}

class _NextQuestButton extends ConsumerWidget {
  const _NextQuestButton({required this.after});

  final Quest after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final solved = ref.watch(solvedQuestIdsProvider);
    Quest? next;
    for (final slug in ref.watch(bundledContentProvider).courseSlugs) {
      for (final quest in ref.watch(questsProvider(slug))) {
        if (next == null &&
            !solved.contains(quest.id) &&
            quest.id != after.id) {
          next = quest;
        }
      }
    }
    if (next == null) {
      return Text(l10n.questAllDone,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium);
    }
    final target = next;
    return FilledButton.icon(
      onPressed: () => context.pushReplacement('/quest/${target.id}'),
      icon: const Icon(Icons.arrow_forward),
      label: Text(l10n.questNext),
    );
  }
}
