import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'battle_providers.dart';
import 'battle_widgets.dart';
import 'territory/territory_screen.dart';

final _joinCodeProvider = StateProvider.autoDispose<String>((ref) => '');

/// The battles hub: start a live or turn-based battle, join one by code, see past ones.
class BattlesScreen extends ConsumerWidget {
  const BattlesScreen({super.key});

  Future<void> _open(
    BuildContext context,
    Future<String> Function() start,
  ) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final code = await start();
      if (context.mounted) await context.push('/battle/$code');
    } on ApiException catch (e) {
      final message = switch (e.code) {
        'not_found' => l10n.battleNotFound,
        'battle_full' => l10n.battleFull,
        'server_required' => l10n.battleNeedsServer,
        _ => l10n.authServerUnreachable,
      };
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final code = ref.watch(_joinCodeProvider);
    final battles = ref.watch(myBattlesProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.battlesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          GradientHeader(
            child: Row(
              children: [
                const Text('⚔️', style: TextStyle(fontSize: 44)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(l10n.battlesHero,
                      style: text.titleMedium?.copyWith(color: AppColors.card)),
                ),
              ],
            ),
          ),
          if (kUseStubApi) ...[
            const SizedBox(height: AppSpacing.md),
            UnverifiedContentBanner(message: l10n.battleNeedsServer),
          ],
          const SizedBox(height: AppSpacing.lg),
          _ModeButton(
            emoji: '🐈',
            title: l10n.battlePractice,
            subtitle: l10n.battlePracticeHint,
            color: AppColors.palaceGreen,
            onTap: () => context.push('/battles/practice'),
          ),
          const SizedBox(height: AppSpacing.md),
          _ModeButton(
            emoji: '⚡',
            title: l10n.battleLive,
            subtitle: l10n.battleLiveHint,
            color: AppColors.questOptions[1],
            onTap: () => context.push('/battles/new?mode=live'),
          ),
          const SizedBox(height: AppSpacing.md),
          _ModeButton(
            emoji: '📬',
            title: l10n.battleTurnBased,
            subtitle: l10n.battleTurnBasedHint,
            color: AppColors.questOptions[0],
            onTap: () => context.push('/battles/new?mode=async'),
          ),
          const SizedBox(height: AppSpacing.md),
          const TerritoryEntry(),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.battleJoinTitle, style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  decoration: InputDecoration(
                    hintText: l10n.battleCodeHint,
                    counterText: '',
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) =>
                      ref.read(_joinCodeProvider.notifier).state = v,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: code.trim().length == 6
                    ? () =>
                        _open(context, () => ref.read(joinBattleProvider)(code))
                    : null,
                child: Text(l10n.battleJoin),
              ),
            ],
          ),
          if (battles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.battleMine, style: text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final battle in battles) ...[
              _BattleTile(battle: battle),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: AppRadius.all,
      child: InkWell(
        borderRadius: AppRadius.all,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style:
                            text.titleLarge?.copyWith(color: AppColors.card)),
                    Text(subtitle,
                        style:
                            text.bodyMedium?.copyWith(color: AppColors.card)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.card),
            ],
          ),
        ),
      ),
    );
  }
}

class _BattleTile extends ConsumerWidget {
  const _BattleTile({required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final emoji = switch (battle.result) {
      'won' => '🏆',
      'draw' => '🤝',
      'lost' => '🐈',
      _ => battle.mode == BattleMode.live ? '⚡' : '📬',
    };
    return AppCard(
      onTap: () => context.push('/battle/${battle.code}'),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              '${battle.code} · '
              '${battle.opponent?.displayName ?? l10n.battleWaitingForOpponentShort}',
            ),
          ),
          if (battle.status == BattleStatus.waiting)
            IconButton(
              tooltip: l10n.battleCancel,
              icon: const Icon(Icons.close),
              onPressed: () => confirmCancelBattle(context, ref, battle.code),
            )
          else
            const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
