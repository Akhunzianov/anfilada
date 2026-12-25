import '../../design/game_symbols.dart';
import '../../design/theme_switch.dart';
import '../../core/models.dart';
import 'arena_art.dart';
import '../pixel_trial/pixel_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'battle_widgets.dart';
import 'practice_battle.dart';
import 'practice_providers.dart';

class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({this.format = BattleFormat.classic, super.key});
  final BattleFormat format;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final view = ref.watch(practiceProvider);
    final match = view.match;
    return Scaffold(
      appBar: AppBar(
          actions: const [AppThemeSwitch()], title: Text(format.title(l10n))),
      body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                key: ValueKey((match?.index, match?.lastResult != null)),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (match == null)
                    _ChooseTheme(format: format)
                  else ...[
                    Scoreboard(
                        opponent: l10n.battlePracticeVasily,
                        myScore: match.myScore,
                        opponentScore: match.rivalScore),
                    const SizedBox(height: AppSpacing.md),
                    if (match.finished)
                      _Finished(match: match)
                    else if (match.lastResult case final result?)
                      _RoundFeedback(
                          result: result,
                          onNext: () =>
                              ref.read(practiceProvider.notifier).next())
                    else
                      _Playing(view: view, match: match),
                  ],
                ],
              ))),
    );
  }
}

class _ChooseTheme extends ConsumerWidget {
  const _ChooseTheme({required this.format});
  final BattleFormat format;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final narrow = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 18;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!narrow)
        Row(children: [
          Expanded(
              child: Text(format.hint(l10n),
                  style: Theme.of(context).textTheme.titleLarge)),
          PixelVasily(
              size: 96,
              skin: ref.watch(cachedVasilySkinProvider),
              motion: VasilyMotion.presenting)
        ]),
      Text(l10n.battlePracticeRules),
      const SizedBox(height: AppSpacing.lg),
      Text(l10n.battlePracticeChooseTheme,
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.md),
      if (content.courseSlugs.isEmpty)
        AppEmptyState(message: l10n.battleNoQuestions),
      for (final slug in content.courseSlugs)
        if (content.course(slug, locale, {}) case final course?) ...[
          AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                if (!narrow && course.cover != null) ...[
                  PictureBanner(
                      picture: course.cover!,
                      height: 96,
                      showCaption: false,
                      borderRadius: AppRadius.button),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(course.title,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed:
                      practiceQuestions(content, slug, locale, format: format)
                              .isEmpty
                          ? null
                          : () => ref
                              .read(practiceProvider.notifier)
                              .start(slug, format: format),
                  icon: ArenaSprite(format.icon, size: 26),
                  label: Text(l10n.battlePracticeStart),
                ),
              ])),
          const SizedBox(height: AppSpacing.md),
        ],
    ]);
  }
}

class _Playing extends ConsumerWidget {
  const _Playing({required this.view, required this.match});

  final PracticeView view;
  final PracticeMatch match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final question = match.current;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 4, children: [
        Text(l10n.battlePracticeProgress(
            match.index + 1, match.questions.length)),
        Text(l10n.battlePracticeTime(view.secondsLeft)),
      ]),
      const SizedBox(height: 6),
      ExcludeSemantics(
          child: LinearProgressIndicator(
              value: view.secondsLeft / practiceRoundSeconds,
              color:
                  view.secondsLeft > 5 ? AppColors.success : AppColors.danger)),
      const SizedBox(height: 10),
      RoundCard(
          key: ValueKey(question.id),
          code: 'practice-${question.id}',
          round: question.round,
          localPicture: question.picture,
          onAnswer: (value) =>
              ref.read(practiceProvider.notifier).answer(value)),
      const SizedBox(height: 12),
      UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
    ]);
  }
}

class _RoundFeedback extends StatelessWidget {
  const _RoundFeedback({required this.result, this.onNext});

  final PracticeResult result;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (result.question.picture != null &&
          (result.question.round.pictureChoices.isNotEmpty ||
              result.question.round.format == BattleFormat.restore))
        Image.asset(result.question.picture!.asset,
            height: 140, fit: BoxFit.contain),
      Icon(result.correct ? Icons.check_circle : Icons.lightbulb_outline,
          color: result.correct ? AppColors.success : AppColors.palaceGold,
          size: AppSpacing.xl),
      const SizedBox(height: AppSpacing.sm),
      Text(
          result.value == null
              ? l10n.battlePracticeTimeout
              : l10n.battleRightAnswer,
          textAlign: TextAlign.center),
      Text(result.question.shownAnswer(result.question.answer),
          textAlign: TextAlign.center, style: text.titleLarge),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.battlePracticeAnswer(
          result.question.shownAnswer(result.value), result.points)),
      Text(l10n.battlePracticeRivalAnswer(
          result.question.shownAnswer(result.rivalValue), result.rivalPoints)),
      if (result.question.story case final story?) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
            result.question.round.pictureChoices.isEmpty
                ? result.question.round.prompt
                : l10n.questStoryTitle,
            style: text.titleMedium),
        Text(story),
      ],
      if (onNext != null) ...[
        const SizedBox(height: AppSpacing.md),
        FilledButton(onPressed: onNext, child: Text(l10n.reviewNext)),
      ],
    ]));
  }
}

class _Finished extends ConsumerWidget {
  const _Finished({required this.match});

  final PracticeMatch match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final won = match.myScore > match.rivalScore;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GradientHeader(
          child: Column(children: [
        GameIcon(won ? Icons.emoji_events_rounded : Icons.auto_awesome,
            size: AppSpacing.xl * 2),
        const SizedBox(height: AppSpacing.md),
        Text(
            match.myScore == match.rivalScore
                ? l10n.battleDraw
                : won
                    ? l10n.battleWon
                    : l10n.battleLost,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: AppColors.card)),
      ])),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.battlePracticeNoRewards, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.md),
      FilledButton.icon(
          onPressed: () => ref.read(practiceProvider.notifier).rematch(),
          icon: const Icon(Icons.replay),
          label: Text(l10n.rematchAsk)),
      TextButton(
          onPressed: () => ref.read(practiceProvider.notifier).reset(),
          child: Text(l10n.battlePlayAgain)),
      const SizedBox(height: AppSpacing.lg),
      Text(l10n.battleReview, style: Theme.of(context).textTheme.titleLarge),
      for (final result in match.results) ...[
        const SizedBox(height: AppSpacing.md),
        Text(result.question.round.prompt),
        _RoundFeedback(result: result),
      ],
    ]);
  }
}
