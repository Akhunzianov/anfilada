import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'battle_providers.dart';

/// The battle's code in big letters, to read out to a friend.
class BattleCodeCard extends StatelessWidget {
  const BattleCodeCard({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return GradientHeader(
      child: Column(
        children: [
          Text(l10n.battleShareCode,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.card)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                code,
                style: text.displaySmall?.copyWith(
                  color: AppColors.goldLight,
                  letterSpacing: 6,
                ),
              ),
              IconButton(
                tooltip: l10n.battleCopyCode,
                icon: const Icon(Icons.copy),
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Me against the opponent, with scores.
class Scoreboard extends StatelessWidget {
  const Scoreboard({
    required this.me,
    required this.opponent,
    required this.myScore,
    required this.opponentScore,
    super.key,
  });

  final String me;
  final String? opponent;
  final int myScore;
  final int opponentScore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    Widget side(String name, int score, Color color) => Expanded(
          child: Column(
            children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium),
              Text('$score',
                  style: text.headlineMedium?.copyWith(color: color)),
            ],
          ),
        );
    return AppCard(
      child: Row(
        children: [
          side(me, myScore, AppColors.palaceGreen),
          Text('⚔️', style: text.headlineSmall),
          side(opponent ?? l10n.battleWaitingForOpponentShort, opponentScore,
              AppColors.questOptions[1]),
        ],
      ),
    );
  }
}

/// One round's question: the painting, the prompt, and a year slider or choices.
class RoundCard extends ConsumerWidget {
  const RoundCard({
    required this.code,
    required this.round,
    required this.onAnswer,
    this.enabled = true,
    super.key,
  });

  final String code;
  final BattleRound round;
  final void Function(int value) onAnswer;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final file = round.pictureFile;
    final picture = file == null
        ? null
        : ref
            .watch(bundledContentProvider)
            .pictureByFile(file, ref.watch(localeProvider));
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (picture != null)
            PictureBanner(picture: picture, height: 200, showCaption: false),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.battleRound(round.index + 1),
                    style: text.labelLarge?.copyWith(color: AppColors.muted)),
                const SizedBox(height: AppSpacing.xs),
                Text(round.prompt, style: text.titleMedium),
                const SizedBox(height: AppSpacing.md),
                if (round.isYear)
                  _YearAnswer(
                    code: code,
                    round: round,
                    enabled: enabled,
                    onAnswer: onAnswer,
                  )
                else
                  for (final (i, option) in round.options.indexed) ...[
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors
                            .questOptions[i % AppColors.questOptions.length],
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: enabled ? () => onAnswer(i) : null,
                      child: Text(option),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearAnswer extends ConsumerWidget {
  const _YearAnswer({
    required this.code,
    required this.round,
    required this.enabled,
    required this.onAnswer,
  });

  final String code;
  final BattleRound round;
  final bool enabled;
  final void Function(int value) onAnswer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final start = round.rangeStart ?? 1500;
    final end = round.rangeEnd ?? 1900;
    final key = (code, round.index);
    final moved = ref.watch(battleGuessProvider(key));
    final guess = moved ?? (start + end) ~/ 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child:
              Text('$guess', style: Theme.of(context).textTheme.headlineMedium),
        ),
        Slider(
          value: guess.toDouble(),
          min: start.toDouble(),
          max: end.toDouble(),
          divisions: end - start,
          onChanged: enabled
              ? (v) =>
                  ref.read(battleGuessProvider(key).notifier).state = v.round()
              : null,
        ),
        FilledButton(
          onPressed: enabled && moved != null ? () => onAnswer(moved) : null,
          child: Text(l10n.reviewCheck),
        ),
      ],
    );
  }
}

/// Who won, with a rematch button.
class BattleResultCard extends StatelessWidget {
  const BattleResultCard({required this.battle, super.key});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final (emoji, title) = switch (battle.result) {
      'won' => ('🏆', l10n.battleWon),
      'draw' => ('🤝', l10n.battleDraw),
      _ => ('🐈', l10n.battleLost),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: GradientHeader(
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: AppSpacing.sm),
            Text(title,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(color: AppColors.card)),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.palaceGold,
                foregroundColor: AppColors.ink,
              ),
              onPressed: () => context.go('/battles'),
              child: Text(l10n.battlePlayAgain),
            ),
          ],
        ),
      ),
    );
  }
}
