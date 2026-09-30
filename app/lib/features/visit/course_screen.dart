import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

/// A course: the hall list with progress, and the check-in entry point.
///
/// This screen is reachable while the user is inside the museum, so it must render from
/// the local copy and must never block on the network. See docs/adr/0002-offline-first.md.
class CourseScreen extends ConsumerWidget {
  const CourseScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final course = ref.watch(courseProvider(slug));

    return Scaffold(
      appBar:
          AppBar(title: Text(course.valueOrNull?.title ?? l10n.commonLoading)),
      body: course.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(courseProvider(slug)),
        ),
        data: (data) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: data.halls.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) {
            if (i == 0) return _CourseHeader(course: data);
            return _HallTile(hall: data.halls[i - 1]);
          },
        ),
      ),
    );
  }
}

class _CourseHeader extends StatelessWidget {
  const _CourseHeader({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (course.hasUnverifiedContent) ...[
            UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(course.summary, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          AppProgressBar(value: course.progress),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.visitHallsVisited(course.visitedCount, course.halls.length),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HallTile extends ConsumerWidget {
  const _HallTile({required this.hall});

  final Hall hall;

  Future<void> _checkIn(
      BuildContext context, WidgetRef ref, VisitMode mode) async {
    String? answer;
    if (mode == VisitMode.physical) {
      answer = await _askCheckinQuestion(context, ref);
      if (answer == null) return;
    }
    await ref.read(checkInProvider)(hall.slug, mode, answer: answer);
  }

  Future<String?> _askCheckinQuestion(
      BuildContext context, WidgetRef ref) async {
    final prompt =
        await ref.read(apiClientProvider).getCheckinQuestion(hall.slug);
    if (!context.mounted) return null;
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(hall.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(prompt),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: controller, autofocus: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(AppL10n.of(context).visitCheckIn),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${hall.number} · ${hall.title}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (hall.visited)
                const Icon(Icons.check_circle,
                    color: AppColors.visited, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hall.blurb,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.muted),
          ),
          if (!hall.visited) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilledButton(
                  onPressed: () => _checkIn(context, ref, VisitMode.physical),
                  child: Text(l10n.visitCheckIn),
                ),
                OutlinedButton(
                  onPressed: () => _checkIn(context, ref, VisitMode.virtual),
                  child: Text(l10n.visitCheckInVirtual),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
