import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'review_providers.dart';

/// Spaced-repetition review of the halls the user visited: guess the year.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final overview = ref.watch(reviewOverviewProvider);
    final session = ref.watch(reviewSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle), actions: [
        IconButton(
            tooltip: l10n.activityCopyTitle,
            icon: const Icon(Icons.brush_outlined),
            onPressed: () => context.push('/review/copy')),
      ]),
      body: session != null
          ? session.finished
              ? _DoneView(learned: session.learned, practice: session.practice)
              : _SessionView(session: session)
          : overview.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => AppEmptyState(
                message: l10n.reviewLoadFailed,
                retryLabel: l10n.commonRetry,
                onRetry: () => ref.invalidate(reviewOverviewProvider),
              ),
              data: (plan) => plan.cards.isEmpty
                  ? AppEmptyState(message: l10n.reviewEmpty)
                  : _StartView(overview: plan),
            ),
    );
  }
}

class _StartView extends ConsumerWidget {
  const _StartView({required this.overview});

  final ReviewOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final next = overview.nextDue?.toLocal();
    final dates = MaterialLocalizations.of(context);
    return ListView(padding: const EdgeInsets.all(AppSpacing.lg), children: [
      GradientHeader(
          child: Column(children: [
        const VasilyAvatar(skin: 'vasily.default', size: AppSpacing.xl * 2),
        const SizedBox(height: AppSpacing.md),
        Text(
            l10n.reviewScheduleCount(
                overview.due.length, overview.cards.length),
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppColors.card)),
      ])),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.reviewIntro, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.reviewScheduleRules, textAlign: TextAlign.center),
      if (overview.due.isEmpty) ...[
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.reviewCaughtUp,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium),
      ],
      if (next != null) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
            l10n.reviewNextDue(
                '${dates.formatMediumDate(next)} · ${dates.formatTimeOfDay(TimeOfDay.fromDateTime(next))}'),
            textAlign: TextAlign.center),
      ],
      const SizedBox(height: AppSpacing.lg),
      if (overview.due.isNotEmpty)
        FilledButton(
          onPressed: () =>
              ref.read(reviewSessionProvider.notifier).start(overview.due),
          child: Text(l10n.reviewStart(overview.due.length)),
        ),
      const SizedBox(height: AppSpacing.sm),
      OutlinedButton(
          onPressed: () => ref
              .read(reviewSessionProvider.notifier)
              .start(overview.cards, practice: true),
          child: Text(l10n.reviewPractice)),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.reviewPracticeHint, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.md),
      OutlinedButton.icon(
          onPressed: () => context.push('/review/copy'),
          icon: const Icon(Icons.brush_outlined),
          label: Text(l10n.activityCopyTitle)),
    ]);
  }
}

class _DoneView extends ConsumerWidget {
  const _DoneView({required this.learned, required this.practice});

  final int learned;
  final bool practice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.celebration,
                size: AppSpacing.xl * 2, color: AppColors.palaceGold),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.reviewDone(learned), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            Text(practice ? l10n.reviewPracticeHint : l10n.reviewScheduleSaved,
                textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: () => ref.read(reviewSessionProvider.notifier).end(),
              child: Text(l10n.reviewBackToPlan),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionView extends StatelessWidget {
  const _SessionView({required this.session});

  final ReviewSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final answer = session.lastAnswer;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          l10n.reviewProgress(session.learned, session.queue.length),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (answer != null)
          _FeedbackCard(
              answer: answer,
              saving: session.saving,
              saveFailed: session.saveFailed)
        else
          _QuestionCard(card: session.queue.first),
      ],
    );
  }
}

class _QuestionCard extends ConsumerWidget {
  const _QuestionCard({required this.card});

  final ReviewCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final middle = (card.rangeStart + card.rangeEnd) ~/ 2;
    final moved = ref.watch(reviewGuessProvider);
    final guess = moved ?? middle;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!card.verified) ...[
            UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (card.picture case final picture?) ...[
            // The caption would give the year away, so it is left off here.
            PictureBanner(
              picture: picture,
              height: 220,
              borderRadius: AppRadius.button,
              showCaption: false,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(card.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              '$guess',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Slider(
            value: guess.toDouble(),
            min: card.rangeStart.toDouble(),
            max: card.rangeEnd.toDouble(),
            divisions: card.rangeEnd - card.rangeStart,
            onChanged: (value) =>
                ref.read(reviewGuessProvider.notifier).state = value.round(),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Disabled until the slider is moved: otherwise its starting point in the
          // middle of the range would score as a guess.
          FilledButton(
            onPressed: moved == null
                ? null
                : () => ref.read(reviewSessionProvider.notifier).answer(moved),
            child: Text(l10n.reviewCheck),
          ),
        ],
      ),
    );
  }
}

class _FeedbackCard extends ConsumerWidget {
  const _FeedbackCard(
      {required this.answer, required this.saving, required this.saveFailed});

  final ReviewAnswer answer;
  final bool saving;
  final bool saveFailed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final year = answer.card.answerYear;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            answer.correct ? Icons.check_circle : Icons.replay,
            color: answer.correct ? AppColors.visited : AppColors.danger,
            size: 48,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            answer.correct ? l10n.reviewCorrect(year) : l10n.reviewWrong(year),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (saveFailed) ...[
            Text(l10n.reviewSaveFailed, textAlign: TextAlign.center),
            TextButton(
                onPressed: () =>
                    ref.read(reviewSessionProvider.notifier).retrySave(),
                child: Text(l10n.commonRetry)),
            const SizedBox(height: AppSpacing.sm),
          ],
          FilledButton(
            onPressed: saving || saveFailed
                ? null
                : () => ref.read(reviewSessionProvider.notifier).next(),
            child: Text(saving ? l10n.reviewSaving : l10n.reviewNext),
          ),
        ],
      ),
    );
  }
}
