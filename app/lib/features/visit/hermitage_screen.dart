import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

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
        data: (list) => list.isEmpty
            ? AppEmptyState(message: l10n.visitCourses)
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: list.length + 2,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) => switch (i) {
                  0 => const _MapEntry(),
                  1 => const _ReviewEntry(),
                  _ => _CourseCard(course: list[i - 2]),
                },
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
    final started = course.visitedCount > 0;
    // A new course opens on its priming intro; a started one goes straight to the halls.
    final target = started || course.intro.isEmpty
        ? '/course/${course.slug}'
        : '/course/${course.slug}/intro';
    return AppCard(
      onTap: () => context.push(target),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(course.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            course.summary,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.visitMinutes(course.estimatedMinutes)} · '
            '${l10n.visitHallsVisited(course.visitedCount, course.halls.length)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppProgressBar(value: course.progress),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () => context.push(target),
              child: Text(
                  started ? l10n.visitContinueCourse : l10n.visitStartCourse),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewEntry extends StatelessWidget {
  const _ReviewEntry();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
      onTap: () => context.push('/review'),
      child: Row(
        children: [
          const Icon(Icons.style, color: AppColors.palaceGold),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.reviewOpen,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _MapEntry extends StatelessWidget {
  const _MapEntry();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
      onTap: () => context.push('/map'),
      child: Row(
        children: [
          const Icon(Icons.map_outlined, color: AppColors.palaceGreen),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.mapOpen,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
