import 'package:material_ui/material_ui.dart';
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
import '../../design/story_widgets.dart';
import '../pixel_trial/pixel_art.dart';
import 'arena_art.dart';

final _formatProvider =
    StateProvider<BattleFormat>((ref) => BattleFormat.classic);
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
    final l = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final format = ref.watch(_formatProvider);
    final online = !kUseStubApi;
    final code = ref.watch(_joinCodeProvider);
    final history = online ? ref.watch(myBattlesProvider) : null;
    final games = history?.valueOrNull ?? const <BattleState>[];
    const gap = SizedBox(height: 12);
    final select =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Banner(format: format),
      gap,
      Text(l.arenaFormat, style: text.titleLarge),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, c) {
        final two =
            c.maxWidth < 410 || MediaQuery.textScalerOf(context).scale(16) > 18;
        final width = (c.maxWidth - (two ? 8 : 16)) / (two ? 2 : 3);
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final choice in BattleFormat.values)
            SizedBox(
                width: width,
                child: _Picker(
                    format: choice,
                    selected: format == choice,
                    onTap: () =>
                        ref.read(_formatProvider.notifier).state = choice))
        ]);
      }),
      gap,
      FilledButton(
          key: const ValueKey('battle-solo'),
          style: FilledButton.styleFrom(
              backgroundColor: StoryLayout.sun,
              foregroundColor: StoryLayout.night,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              side: const BorderSide(color: StoryLayout.night, width: 2)),
          onPressed: () =>
              context.push('/battles/practice?format=${format.name}'),
          child: SizedBox(
              width: double.infinity,
              child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: [
                    Text(l.battlePractice,
                        style: text.titleLarge
                            ?.copyWith(color: StoryLayout.night)),
                    Text(l.arenaSolo,
                        style: text.labelMedium
                            ?.copyWith(color: StoryLayout.night)),
                  ]))),
    ]);
    final network =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.arenaFriend, style: text.headlineSmall),
      gap,
      if (!online) ...[
        Text(l.arenaOffline, style: text.bodyMedium),
        gap,
      ],
      IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            child: _Mode(
                icon: ArenaIcon.bolt,
                title: l.battleLive,
                hint: l.battleLiveHint,
                onTap: online
                    ? () => context
                        .push('/battles/new?mode=live&format=${format.name}')
                    : null)),
        const SizedBox(width: 12),
        Expanded(
            child: _Mode(
                icon: ArenaIcon.mail,
                title: l.battleTurnBased,
                hint: l.battleTurnBasedHint,
                onTap: online
                    ? () => context
                        .push('/battles/new?mode=async&format=${format.name}')
                    : null)),
      ])),
      if (online) ...[
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: TextField(
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  autocorrect: false,
                  decoration: InputDecoration(
                      labelText: l.battleJoinTitle,
                      hintText: l.battleCodeHint,
                      counterText: ''),
                  onChanged: (v) => ref.read(_joinCodeProvider.notifier).state =
                      v.trim().toUpperCase())),
          const SizedBox(width: 8),
          FilledButton(
              onPressed: code.length == 6
                  ? () =>
                      _open(context, () => ref.read(joinBattleProvider)(code))
                  : null,
              child: Text(l.battleJoin)),
        ]),
      ],
      if (!const bool.fromEnvironment('ANFILADA_PREVIEW')) ...[
        const SizedBox(height: 20),
        _Mode(
            icon: ArenaIcon.flag,
            title: l.territoryTitle,
            hint: l.territoryTagline,
            wide: true,
            onTap: () => context.push('/battles/territory')),
      ],
    ]);
    return StoryFrame(
        leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(l.battlesTitle, style: text.headlineMedium)),
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1024),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                      builder: (context, c) => c.maxWidth < 800
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                  select,
                                  const SizedBox(height: 20),
                                  network
                                ])
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  Expanded(flex: 6, child: select),
                                  const SizedBox(width: 32),
                                  Expanded(flex: 5, child: network)
                                ])),
                  if (history?.hasError ?? false)
                    TextButton(
                        onPressed: () => ref.invalidate(myBattlesProvider),
                        child: Text(l.commonRetry)),
                  if (games.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(l.battleMine, style: text.titleLarge),
                    for (final game in games) ...[
                      gap,
                      _BattleTile(battle: game)
                    ]
                  ],
                ])));
  }
}

class _Banner extends ConsumerWidget {
  const _Banner({required this.format});
  final BattleFormat format;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    return LayoutBuilder(builder: (context, c) {
      final compact = c.maxWidth < 400;
      final size = (c.maxWidth * .40).clamp(92.0, 176.0);
      return CustomPaint(
          painter: const ArenaHall(),
          child: Stack(alignment: Alignment.centerLeft, children: [
            Positioned(
                right: c.maxWidth * .21 - size * .42,
                bottom: size * .03,
                child: PixelVasily(
                    key: ValueKey(format),
                    skin: ref.watch(cachedVasilySkinProvider),
                    size: size * .84,
                    motion: switch (format) {
                      BattleFormat.detail => VasilyMotion.inspecting,
                      BattleFormat.dates => VasilyMotion.thinking,
                      BattleFormat.classic => VasilyMotion.presenting,
                      BattleFormat.compare => VasilyMotion.celebration,
                      BattleFormat.restore => VasilyMotion.inspecting,
                      BattleFormat.flash => VasilyMotion.thinking,
                    })),
            Container(
                constraints: BoxConstraints(minHeight: size + 10),
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.fromLTRB(
                    compact ? 12 : 22, 16, c.maxWidth * .42, 20),
                child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Column(
                        key: ValueKey(format),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(format.title(l),
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                      fontSize: compact ? 31 : 42,
                                      color: StoryLayout.sun,
                                      height: 1)),
                          const SizedBox(height: 8),
                          Text(format.hint(l),
                              style: TextStyle(
                                  fontSize: compact ? 14 : 16,
                                  height: 1.28,
                                  color: StoryLayout.nightText)),
                        ]))),
          ]));
    });
  }
}

class _Picker extends StatelessWidget {
  const _Picker(
      {required this.format, required this.selected, required this.onTap});
  final BattleFormat format;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(format.title(AppL10n.of(context)),
            style: TextStyle(
                fontSize: 21,
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w600,
                color: selected ? StoryLayout.night : colors.onSurface)));
    final art = ArenaSprite(format.icon, size: 26);
    return Semantics(
        selected: selected,
        button: true,
        child: Material(
            color: selected ? StoryLayout.mint : colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
                side: BorderSide(
                    width: 2,
                    color: selected
                        ? AppColors.palaceGreen
                        : colors.outlineVariant)),
            child: InkWell(
                key: ValueKey('arena-${format.name}'),
                onTap: onTap,
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    child: Row(children: [
                      art,
                      const SizedBox(width: 6),
                      Expanded(child: label)
                    ])))));
  }
}

class _Mode extends StatelessWidget {
  const _Mode(
      {required this.icon,
      required this.title,
      required this.hint,
      this.onTap,
      this.wide = false});
  final ArenaIcon icon;
  final String title, hint;
  final VoidCallback? onTap;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.titleLarge?.copyWith(height: 1.07)),
          const SizedBox(height: 4),
          Text(hint, style: text.bodySmall?.copyWith(height: 1.3)),
        ]);
    return Semantics(
        button: true,
        enabled: onTap != null,
        child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.all(12),
            child: wide
                ? Row(children: [
                    ArenaSprite(icon),
                    const SizedBox(width: 14),
                    Expanded(child: words)
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Row(children: [
                          ArenaSprite(icon),
                          const Spacer(),
                          if (onTap == null)
                            const Icon(Icons.lock_outline, size: 16)
                        ]),
                        const SizedBox(height: 8),
                        words
                      ])));
  }
}

class _BattleTile extends ConsumerWidget {
  const _BattleTile({required this.battle});
  final BattleState battle;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final title = battle.variant == 'territory'
        ? l.territoryTitle
        : BattleFormat.parse(battle.variant).title(l);
    return AppCard(
        onTap: () async {
          await context.push('/battle/${battle.code}');
          if (context.mounted) ref.invalidate(myBattlesProvider);
        },
        child: Row(children: [
          ArenaSprite(
              battle.mode == BattleMode.live ? ArenaIcon.bolt : ArenaIcon.mail,
              size: 26),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('$title · ${battle.code}',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(battle.opponent?.displayName ??
                    l.battleWaitingForOpponentShort),
                if (battle.rematch.requestedBy != null &&
                    battle.rematch.code == null)
                  Text(
                      battle.rematch.requestedBy == battle.me
                          ? l.rematchWaiting
                          : l.rematchAccept,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.primary)),
              ])),
          if (battle.status == BattleStatus.waiting)
            IconButton(
                tooltip: l.battleCancel,
                icon: const Icon(Icons.close),
                onPressed: () => confirmCancelBattle(context, ref, battle.code))
          else
            Text(
                '${battle.myPlayer?.score ?? 0} : ${battle.opponent?.score ?? 0}'),
        ]));
  }
}
