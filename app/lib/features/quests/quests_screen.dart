import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'quest_providers.dart';

/// All quests of a course, grouped by hall, or just one hall's when [hallSlug] is set.
class QuestsScreen extends ConsumerWidget {
  const QuestsScreen({required this.courseSlug, this.hallSlug, super.key});

  final String courseSlug;
  final String? hallSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final all = ref.watch(questsProvider(courseSlug));
    final quests = [
      for (final q in all)
        if (hallSlug == null || q.hallSlug == hallSlug) q,
    ];
    final solved = ref.watch(solvedQuestIdsProvider);
    final course = ref.watch(courseViewProvider(courseSlug)).valueOrNull;
    final hallsBySlug = {
      for (final hall in course?.halls ?? const <Hall>[]) hall.slug: hall,
    };
    final solvedCount = quests.where((q) => solved.contains(q.id)).length;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.questsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _QuestsHero(solved: solvedCount, total: quests.length),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
              onPressed: () => context.push('/course/$courseSlug/photos'),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(l10n.activityPhotoTitle)),
          const SizedBox(height: AppSpacing.lg),
          if (quests.isEmpty) AppEmptyState(message: l10n.questsEmpty),
          for (final entry in _byHall(quests).entries) ...[
            Text(
              _sectionTitle(l10n, hallsBySlug[entry.key], entry.key),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final quest in entry.value) ...[
              _QuestTile(quest: quest, solved: solved.contains(quest.id)),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  static String _sectionTitle(AppL10n l10n, Hall? hall, String slug) =>
      hall == null ? slug : l10n.questsHallSection(hall.number, hall.title);

  static Map<String, List<Quest>> _byHall(List<Quest> quests) {
    final byHall = <String, List<Quest>>{};
    for (final quest in quests) {
      byHall.putIfAbsent(quest.hallSlug, () => []).add(quest);
    }
    return byHall;
  }
}

class _QuestsHero extends ConsumerWidget {
  const _QuestsHero({required this.solved, required this.total});

  final int solved;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final skin = ref.watch(profileProvider).valueOrNull?.equippedSkin ??
        'vasily.default';
    return GradientHeader(
      child: Row(
        children: [
          VasilyAvatar(skin: skin, size: 48),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.questsHeroTitle,
                    style: text.titleLarge?.copyWith(color: AppColors.card)),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.questsHeroSubtitle,
                    style: text.bodyMedium?.copyWith(color: AppColors.card)),
                const SizedBox(height: AppSpacing.sm),
                AppProgressBar(value: total == 0 ? 0 : solved / total),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.questsProgress(solved, total),
                    style:
                        text.labelLarge?.copyWith(color: AppColors.goldLight)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestTile extends StatelessWidget {
  const _QuestTile({required this.quest, required this.solved});

  final Quest quest;
  final bool solved;

  @override
  Widget build(BuildContext context) {
    final inHall = quest.mode == QuestMode.hall;
    return AppCard(
      onTap: () => context.push('/quest/${quest.id}'),
      child: Row(
        children: [
          IconBadge(
            icon: solved
                ? Icons.star_rounded
                : (inHall ? Icons.travel_explore : Icons.image_search),
            color: solved ? AppColors.palaceGold : AppColors.palaceGreen,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              quest.prompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
