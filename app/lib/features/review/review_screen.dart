import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final deck = ref.watch(reviewDeckProvider);
    final session = ref.watch(reviewSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: deck.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(reviewDeckProvider),
        ),
        data: (cards) {
          if (cards.isEmpty) return AppEmptyState(message: l10n.reviewEmpty);
          if (session == null) return _StartView(cards: cards);
          if (session.finished) {
            return _DoneView(cards: cards, learned: session.learned);
          }
          return _SessionView(session: session);
        },
      ),
    );
  }
}

class _StartView extends ConsumerWidget {
  const _StartView({required this.cards});

  final List<ReviewCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🐈', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.reviewIntro, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () =>
                  ref.read(reviewSessionProvider.notifier).start(cards),
              child: Text(l10n.reviewStart(cards.length)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneView extends ConsumerWidget {
  const _DoneView({required this.cards, required this.learned});

  final List<ReviewCard> cards;
  final int learned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.reviewDone(learned), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: () =>
                  ref.read(reviewSessionProvider.notifier).start(cards),
              child: Text(l10n.reviewAgain),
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
          _FeedbackCard(answer: answer)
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
  const _FeedbackCard({required this.answer});

  final ReviewAnswer answer;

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
          FilledButton(
            onPressed: () => ref.read(reviewSessionProvider.notifier).next(),
            child: Text(l10n.reviewNext),
          ),
        ],
      ),
    );
  }
}
