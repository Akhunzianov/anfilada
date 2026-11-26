import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../quests/quest_providers.dart';

/// The Hermitage module. Courses today; activities, duels and the shop become further
/// modes on this screen in later sprints.
class HermitageScreen extends ConsumerWidget {
  const HermitageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final courses = ref.watch(coursesViewProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeHermitage)),
      body: courses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(coursesProvider),
        ),
        data: (list) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (list.isNotEmpty) ...[
              _QuestsEntry(courseSlug: list.first.slug),
              const SizedBox(height: AppSpacing.md),
            ],
            const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _MapEntry()),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: _ReviewEntry()),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.visitCourses,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            if (list.isEmpty)
              AppEmptyState(message: l10n.visitCourses)
            else
              for (final course in list) ...[
                _CourseCard(course: course),
                const SizedBox(height: AppSpacing.md),
              ],
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final started = course.visitedCount > 0;
    // A new course opens on its priming intro; a started one goes straight to the halls.
    final target = started || course.intro.isEmpty
        ? '/course/${course.slug}'
        : '/course/${course.slug}/intro';
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(target),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.palaceGreenDark,
              // The cover painting, darkened so the title stays readable.
              image: course.cover == null
                  ? null
                  : DecorationImage(
                      image: AssetImage(course.cover!.asset),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        AppColors.palaceGreenDark.withValues(alpha: 0.6),
                        BlendMode.srcOver,
                      ),
                    ),
            ),
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.xl * 2, AppSpacing.lg, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.title,
                    style: text.titleLarge?.copyWith(color: AppColors.card)),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    _Chip(
                      icon: Icons.schedule,
                      label: l10n.visitMinutes(course.estimatedMinutes),
                    ),
                    _Chip(
                      icon: Icons.meeting_room_outlined,
                      label: l10n.visitHallsVisited(
                          course.visitedCount, course.halls.length),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  course.summary,
                  style: text.bodyMedium?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(child: AppProgressBar(value: course.progress)),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${(course.progress * 100).round()}%',
                      style: text.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () => context.push(target),
                  child: Text(started
                      ? l10n.visitContinueCourse
                      : l10n.visitStartCourse),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small label on the course banner.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.15),
        borderRadius: AppRadius.button,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.goldLight),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: AppColors.card),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color),
          const SizedBox(height: AppSpacing.md),
          Text(label, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _MapEntry extends StatelessWidget {
  const _MapEntry();

  @override
  Widget build(BuildContext context) => _EntryTile(
        icon: Icons.map_outlined,
        color: AppColors.palaceGreen,
        label: AppL10n.of(context).mapOpen,
        route: '/map',
      );
}

class _ReviewEntry extends StatelessWidget {
  const _ReviewEntry();

  @override
  Widget build(BuildContext context) => _EntryTile(
        icon: Icons.style_outlined,
        color: AppColors.palaceGold,
        label: AppL10n.of(context).reviewOpen,
        route: '/review',
      );
}

/// The headline activity for kids: Vasily's quests.
class _QuestsEntry extends ConsumerWidget {
  const _QuestsEntry({required this.courseSlug});

  final String courseSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final quests = ref.watch(questsProvider(courseSlug));
    final solved = ref.watch(solvedQuestIdsProvider);
    final done = quests.where((q) => solved.contains(q.id)).length;
    return GradientHeader(
      onTap: () => context.push('/course/$courseSlug/quests'),
      child: Row(
        children: [
          const Text('🔎', style: TextStyle(fontSize: 40)),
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
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.questsProgress(done, quests.length),
                    style:
                        text.labelLarge?.copyWith(color: AppColors.goldLight)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
