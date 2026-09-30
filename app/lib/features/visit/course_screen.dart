import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/outbox.dart';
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
    final course = ref.watch(courseViewProvider(slug));

    return Scaffold(
      appBar: AppBar(
        title: Text(course.valueOrNull?.title ?? l10n.commonLoading),
        actions: const [
          _XpChip(),
          if (kUseStubApi) _DemoNetworkSwitch(),
        ],
      ),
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

class _XpChip extends ConsumerWidget {
  const _XpChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: CurrencyChip(
        icon: Icons.star,
        amount: profile.xp,
        label: AppL10n.of(context).commonXp,
      ),
    );
  }
}

/// Demo-only: the stub never touches the network, so turning off the laptop's wifi
/// would prove nothing. This makes the stub refuse to sync instead.
class _DemoNetworkSwitch extends ConsumerWidget {
  const _DemoNetworkSwitch();

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final goingOffline = !ref.read(demoOfflineProvider);
    final result = await ref.read(setDemoOfflineProvider)(goingOffline);
    if (goingOffline) return;
    _showSyncResult(messenger, l10n, result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final offline = ref.watch(demoOfflineProvider);
    return IconButton(
      tooltip: offline ? l10n.visitRestoreSignal : l10n.visitSimulateNoSignal,
      icon: Icon(offline ? Icons.wifi_off : Icons.wifi),
      color: offline ? AppColors.danger : null,
      onPressed: () => _toggle(context, ref),
    );
  }
}

void _showSyncResult(
  ScaffoldMessengerState messenger,
  AppL10n l10n,
  FlushResult result,
) {
  if (result.rejected.isNotEmpty) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.visitSyncRejected(result.rejected.length)),
      ));
  } else if (result.accepted > 0) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.visitSynced(result.accepted)),
      ));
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
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? answer;
    if (mode == VisitMode.physical) {
      answer = await _askCheckinQuestion(context, ref);
      if (answer == null) return;
    }
    final outcome =
        await ref.read(checkInProvider)(hall.slug, mode, answer: answer);
    final message = switch (outcome) {
      CheckInOutcome.synced => l10n.visitCheckedIn,
      CheckInOutcome.pending => l10n.commonOffline,
      CheckInOutcome.rejected => l10n.visitCheckInWrongAnswer,
    };
    // Replace rather than queue: after a wrong answer the retry's result must show at
    // once, not after the old message times out.
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
    final pending = ref.watch(pendingHallSlugsProvider).contains(hall.slug);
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
              if (pending)
                const Icon(Icons.cloud_upload_outlined,
                    color: AppColors.muted, size: 20)
              else if (hall.visited)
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
          if (pending) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.visitPendingSync,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
          ],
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
