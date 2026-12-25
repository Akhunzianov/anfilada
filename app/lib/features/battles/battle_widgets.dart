import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'battle_providers.dart';
import 'arena_art.dart';
import 'visual_round.dart';
import '../../design/story_widgets.dart';
import '../pixel_trial/pixel_art.dart';

/// The battle's code in big letters, to read out to a friend.
class BattleCodeCard extends StatelessWidget {
  const BattleCodeCard({required this.code, this.onCancel, super.key});

  final String code;

  /// Shown while nobody has joined: the creator may call the battle off.
  final VoidCallback? onCancel;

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
                  fontFamily: AppFonts.body,
                  fontSize: MediaQuery.sizeOf(context).width < 400 ? 24 : 32,
                  letterSpacing: 3,
                ),
              ),
              IconButton(
                tooltip: l10n.battleCopyCode,
                icon: const Icon(Icons.copy),
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              ),
            ],
          ),
          if (onCancel != null)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.goldLight),
              onPressed: onCancel,
              icon: const Icon(Icons.close),
              label: Text(l10n.battleCancel),
            ),
        ],
      ),
    );
  }
}

/// Asks before calling a battle off, then cancels it and goes back to the hub.
Future<void> confirmCancelBattle(
  BuildContext context,
  WidgetRef ref,
  String code,
) async {
  final l10n = AppL10n.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.battleCancelQuestion),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.battleKeep),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.battleCancel),
        ),
      ],
    ),
  );
  if (yes != true) return;
  await ref.read(cancelBattleProvider)(code);
  if (context.mounted) context.go('/battles');
}

/// Every round once the battle is over: the question, the right answer, and what each
/// player answered and scored.
class BattleReview extends StatelessWidget {
  const BattleReview({required this.battle, super.key});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.battleReview, style: text.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        for (final round in battle.rounds) ...[
          _ReviewRound(battle: battle, round: round),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _ReviewRound extends StatelessWidget {
  const _ReviewRound({required this.battle, required this.round});

  final BattleState battle;
  final BattleRound round;

  String _shown(int? value) {
    if (value == null) return '—';
    if (round.isYear) return '$value';
    return value >= 0 && value < round.options.length
        ? round.options[value]
        : '—';
  }

  BattleAnswer? _answerOf(String? userId) {
    for (final a in round.answers) {
      if (a.userId == userId) return a;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final mine = _answerOf(battle.me);
    final theirs = _answerOf(battle.opponent?.userId);
    Widget line(String who, BattleAnswer? a) {
      final scored = (a?.points ?? 0) > 0;
      return Row(
        children: [
          Icon(scored ? Icons.check_circle : Icons.cancel,
              size: 18, color: scored ? AppColors.success : AppColors.danger),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text('$who: ${_shown(a?.value)}')),
          Text('+${a?.points ?? 0}', style: text.labelLarge),
        ],
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.battleRound(round.index + 1),
              style: text.labelLarge?.copyWith(color: AppColors.muted)),
          Text(round.prompt, maxLines: 3, style: text.bodyMedium),
          if (round.answer != null) BattleReveal(round),
          const SizedBox(height: AppSpacing.sm),
          Text('${l10n.battleRightAnswer}: ${_shown(round.answer)}',
              style: text.titleMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: AppSpacing.xs),
          line(l10n.battlePracticeYou, mine),
          if (battle.opponent case final opponent?)
            line(opponent.displayName, theirs),
        ],
      ),
    );
  }
}

/// Shown for a battle that was called off before it started.
class BattleCancelledCard extends StatelessWidget {
  const BattleCancelledCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
      child: Column(
        children: [
          const PixelVasily(size: 80, motion: VasilyMotion.sheepish),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.battleCancelled, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () => context.go('/battles'),
            child: Text(l10n.battlePlayAgain),
          ),
        ],
      ),
    );
  }
}

/// Me against the opponent, with scores.
class Scoreboard extends StatelessWidget {
  const Scoreboard({
    required this.opponent,
    required this.myScore,
    required this.opponentScore,
    super.key,
  });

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
                  style: text.headlineMedium
                      ?.copyWith(fontFamily: AppFonts.body, color: color)),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      child: Row(
        children: [
          side(l10n.battlePracticeYou, myScore,
              Theme.of(context).colorScheme.primary),
          const ArenaSprite(ArenaIcon.swords),
          side(opponent ?? l10n.battleWaitingForOpponentShort, opponentScore,
              Theme.of(context).colorScheme.onSurface),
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
    this.localPicture,
    super.key,
  });

  final String code;
  final BattleRound round;
  final void Function(int value) onAnswer;
  final bool enabled;
  final Picture? localPicture;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final file = round.pictureFile;
    final picture = file == null
        ? localPicture
        : ref
            .watch(bundledContentProvider)
            .pictureByFile(file, ref.watch(localeProvider));
    if (picture != null &&
        (round.format == BattleFormat.flash ||
            round.format == BattleFormat.restore)) {
      return VisualRound(
          round: round,
          picture: picture,
          practice: localPicture != null,
          onAnswer: enabled ? onAnswer : null);
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (picture != null)
            Container(
                height: MediaQuery.sizeOf(context).height < 740 ? 108 : 166,
                color: StoryLayout.night,
                child: round.pictureChoices.isEmpty
                    ? Image.asset(picture.asset,
                        fit: BoxFit.contain, excludeFromSemantics: true)
                    : Center(
                        child: AspectRatio(
                            aspectRatio: 1.55,
                            child: ClipRect(
                                child: Transform.scale(
                                    scale: 2.6,
                                    child: Image.asset(picture.asset,
                                        fit: BoxFit.cover,
                                        excludeFromSemantics: true)))))),
          if (picture == null && file != null) Text(l10n.arenaMissing),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (localPicture == null) ...[
                  Text(l10n.battleRound(round.index + 1),
                      style: text.labelLarge?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: AppSpacing.xs)
                ],
                Text(round.prompt, style: text.titleMedium),
                const SizedBox(height: AppSpacing.md),
                if (round.pictureChoices.isNotEmpty)
                  _PictureAnswers(
                      round: round, onAnswer: enabled ? onAnswer : null)
                else if (round.isYear)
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
                        foregroundColor: Colors.white,
                        backgroundColor: Color.alphaBlend(
                            const Color(0x38000000),
                            AppColors.questOptions[
                                i % AppColors.questOptions.length]),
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

/// Titles and dates are shown only after a round has been scored.
class BattleReveal extends ConsumerWidget {
  const BattleReveal(this.round, {this.explanation, super.key});
  final String? explanation;
  final BattleRound round;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = round.pictureFile;
    if (file == null) return const SizedBox.shrink();
    final picture = ref
        .watch(bundledContentProvider)
        .pictureByFile(file, ref.watch(localeProvider));
    if (picture == null) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          if (round.format == BattleFormat.restore ||
              round.format == BattleFormat.flash)
            SizedBox.square(
                dimension: 80,
                child: PaintingTile(asset: picture.asset, cell: round.gap ?? 4))
          else
            Image.asset(picture.asset,
                width: 80, height: 80, fit: BoxFit.contain),
          const SizedBox(width: 12),
          Expanded(
              child: Text(explanation ?? round.explanation ?? picture.caption,
                  style: Theme.of(context).textTheme.bodyMedium))
        ]));
  }
}

/// Keep the same crop and option order on both devices, even on wide screens.
class _PictureAnswers extends ConsumerWidget {
  const _PictureAnswers({required this.round, required this.onAnswer});
  final BattleRound round;
  final ValueChanged<int>? onAnswer;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final colors = Theme.of(context).colorScheme;
    final pictures = [
      for (final file in round.pictureChoices)
        content.pictureByFile(file, locale)
    ];
    if (pictures.contains(null)) return Text(AppL10n.of(context).arenaMissing);
    return Row(children: [
      for (final (i, picture) in pictures.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
            child: Material(
                color: colors.primaryContainer,
                child: InkWell(
                    key: ValueKey('picture-choice-$i'),
                    onTap: onAnswer == null ? null : () => onAnswer!(i),
                    child: Column(children: [
                      Container(
                          height: MediaQuery.sizeOf(context).height < 740
                              ? 80
                              : 116,
                          width: double.infinity,
                          color: StoryLayout.night,
                          child: Image.asset(picture!.asset,
                              fit: BoxFit.contain, excludeFromSemantics: true)),
                      Text(round.options[i],
                          style: TextStyle(
                              fontSize: 20,
                              fontFamily: AppFonts.display,
                              fontWeight: FontWeight.w700,
                              color: colors.onPrimaryContainer))
                    ]))))
      ]
    ]);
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
          child: Text('$guess',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontFamily: AppFonts.body)),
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

/// The final outcome, shown as soon as both scores are available.
class BattleResultCard extends StatelessWidget {
  const BattleResultCard({required this.battle, super.key});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final title = switch (battle.result) {
      'won' => l10n.battleWon,
      'draw' => l10n.battleDraw,
      _ => l10n.battleLost
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.93, end: 1),
      duration: const Duration(milliseconds: 210),
      curve: Curves.easeOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: GradientHeader(
        child: Column(
          children: [
            PixelVasily(
                size: 80,
                skin: 'vasily.crown',
                motion: battle.result == 'won'
                    ? VasilyMotion.celebration
                    : VasilyMotion.presenting),
            const SizedBox(height: AppSpacing.sm),
            Text(title,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(color: AppColors.card)),
          ],
        ),
      ),
    );
  }
}
