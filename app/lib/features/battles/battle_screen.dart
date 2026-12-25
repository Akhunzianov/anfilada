import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'battle_providers.dart';
import '../../design/theme_switch.dart';
import 'arena_art.dart';
import 'battle_widgets.dart';
import 'rematch.dart';
import 'territory/territory_screen.dart';

/// One battle. Turn-based battles are played round by round over HTTP; live ones
/// follow the server over a WebSocket.
class BattleScreen extends ConsumerWidget {
  const BattleScreen({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final battle = ref.watch(battleProvider(code));
    return Scaffold(
      appBar: AppBar(
          actions: const [AppThemeSwitch()],
          title: Text(battle.valueOrNull == null
              ? l10n.battlesTitle
              : battle.valueOrNull!.variant == 'territory'
                  ? l10n.territoryTitle
                  : BattleFormat.parse(battle.valueOrNull!.variant)
                      .title(l10n))),
      body: battle.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.authServerUnreachable,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(battleProvider(code)),
        ),
        data: (state) => state.variant == 'territory'
            ? TerritoryLiveBody(initial: state)
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: switch (state.status) {
                      BattleStatus.finished => _BattleOver(battle: state),
                      BattleStatus.cancelled => const Padding(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: BattleCancelledCard(),
                        ),
                      _ => state.mode == BattleMode.live
                          ? _LiveBattle(code: code)
                          : _TurnBasedBattle(battle: state),
                    })),
      ),
    );
  }
}

/// A finished battle: who won, the scores, and every round with its right answer.
class _BattleOver extends StatelessWidget {
  const _BattleOver({required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final last = battle.rounds.lastOrNull;
    final l = AppL10n.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        BattleResultCard(battle: battle),
        const SizedBox(height: AppSpacing.md),
        Scoreboard(
          opponent: battle.opponent?.displayName,
          myScore: battle.myPlayer?.score ?? 0,
          opponentScore: battle.opponent?.score ?? 0,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (last != null && last.answer != null) ...[
          Text(
              '${l.battleRound(last.index + 1)} · ${l.battleRightAnswer}: ${last.isYear ? last.answer : last.options[last.answer!]}',
              textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
        ],
        RematchControls(key: ValueKey(battle.code), battle: battle),
        const SizedBox(height: AppSpacing.lg),
        BattleReview(battle: battle),
      ],
    );
  }
}

class _TurnBasedBattle extends ConsumerWidget {
  const _TurnBasedBattle({required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final next = battle.nextRoundForMe;
    final resolved = [
      for (final round in battle.rounds)
        if (round.resolved) round,
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (battle.opponent == null)
          BattleCodeCard(
            code: battle.code,
            onCancel: () => confirmCancelBattle(context, ref, battle.code),
          ),
        const SizedBox(height: AppSpacing.md),
        Scoreboard(
          opponent: battle.opponent?.displayName,
          myScore: battle.myPlayer?.score ?? 0,
          opponentScore: battle.opponent?.score ?? 0,
        ),
        const SizedBox(height: AppSpacing.md),
        if (next != null)
          RoundCard(
            key: ValueKey(next.index),
            code: battle.code,
            round: next,
            onAnswer: (value) =>
                ref.read(answerBattleProvider)(battle.code, next.index, value),
          )
        else
          AppCard(
            child: Text(l10n.battleAllAnswered, textAlign: TextAlign.center),
          ),
        for (final round in resolved.reversed) ...[
          const SizedBox(height: AppSpacing.sm),
          _ResolvedRound(battle: battle, round: round),
        ],
      ],
    );
  }
}

/// A finished round: the right answer and both players' points.
class _ResolvedRound extends StatelessWidget {
  const _ResolvedRound({required this.battle, required this.round});

  final BattleState battle;
  final BattleRound round;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final answer = round.answer;
    final shown = answer == null
        ? '—'
        : round.isYear
            ? '$answer'
            : round.options[answer];
    int points(String? userId) {
      for (final a in round.answers) {
        if (a.userId == userId) return a.points;
      }
      return 0;
    }

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${l10n.battleRound(round.index + 1)}: $shown',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text('+${points(battle.me)} / +${points(battle.opponent?.userId)}'),
        ],
      ),
    );
  }
}

class _LiveBattle extends ConsumerWidget {
  const _LiveBattle({required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final view = ref.watch(liveBattleProvider(code));
    final battle = view.state;
    final me = battle?.me;
    final opponent = battle?.opponent;
    if (view.phase == LivePhase.finished && battle != null) {
      return _BattleOver(battle: battle);
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (view.lostConnection) ...[
          UnverifiedContentBanner(message: l10n.battleConnectionLost),
          TextButton.icon(
            onPressed: () => ref.invalidate(liveBattleProvider(code)),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ],
        if (view.phase == LivePhase.cancelled)
          const BattleCancelledCard()
        else if (opponent == null && view.phase != LivePhase.connecting)
          BattleCodeCard(
            code: code,
            onCancel: () => confirmCancelBattle(context, ref, code),
          ),
        const SizedBox(height: AppSpacing.md),
        if (battle != null && view.phase != LivePhase.cancelled)
          Scoreboard(
            opponent: opponent?.displayName,
            myScore: view.totals[me] ?? battle.myPlayer?.score ?? 0,
            opponentScore:
                view.totals[opponent?.userId] ?? opponent?.score ?? 0,
          ),
        const SizedBox(height: AppSpacing.md),
        switch (view.phase) {
          LivePhase.connecting || LivePhase.waiting => AppCard(
              child: Text(
                opponent == null
                    ? l10n.battleWaitingForOpponent
                    : l10n.battleGetReady,
                textAlign: TextAlign.center,
                style: text.titleMedium,
              ),
            ),
          LivePhase.countdown => Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(view.countdown),
                tween: Tween(begin: 1.6, end: 1),
                duration: const Duration(milliseconds: 400),
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Text('${view.countdown}',
                    style: text.displaySmall?.copyWith(fontSize: 96)),
              ),
            ),
          LivePhase.round => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (view.deadline case final deadline?)
                  _RoundTimer(
                      key: ValueKey(view.round?.index), until: deadline),
                const SizedBox(height: AppSpacing.sm),
                if (view.round case final round?)
                  RoundCard(
                    key: ValueKey(round.index),
                    code: code,
                    round: round,
                    enabled: !view.answered && !view.lostConnection,
                    onAnswer: (value) => ref
                        .read(liveBattleProvider(code).notifier)
                        .answer(value),
                  ),
                if (view.answered) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.battleAnswerSent, textAlign: TextAlign.center),
                ],
              ],
            ),
          LivePhase.roundResult => _LiveRoundResult(view: view),
          LivePhase.finished || LivePhase.cancelled => const SizedBox.shrink(),
        },
      ],
    );
  }
}

/// A bar that drains until the round's deadline.
class _RoundTimer extends StatelessWidget {
  const _RoundTimer({required this.until, super.key});

  final DateTime until;

  @override
  Widget build(BuildContext context) {
    final remaining = until.difference(DateTime.now());
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: remaining.isNegative ? Duration.zero : remaining,
      builder: (context, value, _) => ClipRRect(
        borderRadius: AppRadius.button,
        child: ExcludeSemantics(
            child: LinearProgressIndicator(
          value: value,
          minHeight: AppSpacing.sm + 2,
          color: value > 0.3 ? AppColors.success : AppColors.danger,
          backgroundColor: AppColors.muted.withValues(alpha: 0.2),
        )),
      ),
    );
  }
}

class _LiveRoundResult extends StatelessWidget {
  const _LiveRoundResult({required this.view});

  final LiveBattleView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final result = view.lastResult;
    final round = view.round;
    if (result == null || round == null) return const SizedBox.shrink();
    final shown =
        round.isYear ? '${result.answer}' : round.options[result.answer];
    int points(String? userId) {
      for (final a in result.answers) {
        if (a.userId == userId) return a.points;
      }
      return 0;
    }

    final battle = view.state;
    return AppCard(
      child: Column(
        children: [
          Text(l10n.battleRightAnswer, style: text.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(shown, textAlign: TextAlign.center, style: text.titleLarge),
          BattleReveal(round, explanation: result.explanation),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${l10n.battlePracticeYou} +${points(battle?.me)}   ·   '
            '${battle?.opponent?.displayName ?? ''} +${points(battle?.opponent?.userId)}',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
