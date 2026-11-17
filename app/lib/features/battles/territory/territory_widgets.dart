import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/models.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import 'territory_catalogue.dart';
import 'panorama_link_stub.dart'
    if (dart.library.js_interop) 'panorama_link_web.dart' as panorama;

class TerritoryPanoramaLink extends StatelessWidget {
  const TerritoryPanoramaLink({required this.room, super.key});
  final TerritoryRoom room;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return OutlinedButton.icon(
        icon: const Icon(
            panorama.canOpenPanorama ? Icons.open_in_new : Icons.copy),
        label: Text(panorama.canOpenPanorama
            ? l10n.territoryPanorama
            : l10n.territoryCopyPanorama),
        onPressed: () async {
          if (panorama.canOpenPanorama) {
            panorama.openPanorama(room.panoramaUrl);
          } else {
            await Clipboard.setData(ClipboardData(text: room.panoramaUrl));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.territoryLinkCopied)));
            }
          }
        });
  }
}

class TerritoryPhoto extends StatelessWidget {
  const TerritoryPhoto({required this.asset, this.room, super.key});
  final String asset;
  final TerritoryRoom? room;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: AppRadius.all,
        child: AspectRatio(
            aspectRatio: 3 / 2,
            child: Semantics(
                label: l10n.territoryPhoto,
                image: true,
                child: Image.asset(asset,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) =>
                        Center(child: Text(l10n.territoryNoPhoto))))),
      ),
      if (room != null)
        Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Text('${room!.author} · ${room!.license}\n${room!.changes}',
                style: Theme.of(context).textTheme.labelSmall)),
    ]);
  }
}

class TerritoryMap extends StatelessWidget {
  const TerritoryMap(
      {required this.rooms,
      required this.owners,
      required this.plan,
      this.selected,
      this.revealed,
      this.onSelect,
      this.roomIndices,
      super.key});
  final List<TerritoryRoom> rooms;
  final List<int>? roomIndices;
  final Map<int, int> owners;
  final PlaceMap plan;
  final int? selected;
  final int? revealed;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.territoryMap, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.territoryMapHint),
      const SizedBox(height: AppSpacing.md),
      ClipRRect(
          borderRadius: AppRadius.button,
          child: AspectRatio(
              aspectRatio: plan.width / plan.height,
              child: LayoutBuilder(builder: (context, constraints) {
                final scale = constraints.maxWidth / plan.width;
                return InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: Stack(children: [
                      if (plan.imageAsset != null)
                        Positioned.fill(
                            child: Image.asset(plan.imageAsset!,
                                fit: BoxFit.fill)),
                      for (final i in roomIndices ??
                          List.generate(rooms.length, (index) => index))
                        Positioned(
                            left: rooms[i].x * scale,
                            top: rooms[i].y * scale,
                            width: rooms[i].w * scale,
                            height: rooms[i].h * scale,
                            child: Semantics(
                                button: true,
                                selected: selected == i,
                                label: '${rooms[i].number} · ${rooms[i].title}',
                                child: GestureDetector(
                                    onTap: onSelect == null
                                        ? null
                                        : () => onSelect!(i),
                                    child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 450),
                                        decoration: BoxDecoration(
                                            color: (owners[i] == 0
                                                    ? AppColors.questOptions[0]
                                                    : owners[i] == 1
                                                        ? AppColors
                                                            .questOptions[1]
                                                        : AppColors.card)
                                                .withValues(
                                                    alpha: owners.containsKey(i)
                                                        ? .8
                                                        : .35),
                                            border: Border.all(
                                                width: selected == i || revealed == i
                                                    ? 3
                                                    : 1,
                                                color: selected == i || revealed == i
                                                    ? AppColors.palaceGold
                                                    : AppColors.ink)),
                                        child: FittedBox(
                                            child: Padding(
                                                padding: const EdgeInsets.all(
                                                    AppSpacing.xs),
                                                child: Text(rooms[i].number,
                                                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                                        color: owners.containsKey(i)
                                                            ? AppColors.card
                                                            : AppColors.ink)))))))),
                    ]));
              }))),
      const SizedBox(height: AppSpacing.md),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final i
            in roomIndices ?? List.generate(rooms.length, (index) => index))
          ChoiceChip(
              key: ValueKey('territory-room-$i'),
              selected: selected == i || revealed == i,
              avatar: Icon(
                  owners[i] == 0
                      ? Icons.flag
                      : owners[i] == 1
                          ? Icons.pets
                          : Icons.circle_outlined,
                  color: owners[i] == 0
                      ? AppColors.questOptions[0]
                      : owners[i] == 1
                          ? AppColors.questOptions[1]
                          : AppColors.muted),
              label: Text('${rooms[i].number} · ${rooms[i].title}'),
              onSelected: onSelect == null ? null : (_) => onSelect!(i)),
      ]),
      const SizedBox(height: AppSpacing.sm),
      Text(plan.attribution ?? '',
          style: Theme.of(context).textTheme.labelSmall),
      if (!plan.verified)
        Text(l10n.territoryMapUnverified,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.muted)),
    ]));
  }
}

class TerritoryScore extends StatelessWidget {
  const TerritoryScore(
      {required this.myScore,
      required this.rivalScore,
      required this.rivalName,
      super.key});
  final int myScore, rivalScore;
  final String rivalName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Row(children: [
      Expanded(
          child: _ScoreTile(
              label: l10n.territoryYou,
              score: myScore,
              color: AppColors.questOptions[0],
              icon: Icons.flag)),
      const SizedBox(width: AppSpacing.md),
      Expanded(
          child: _ScoreTile(
              label: rivalName,
              score: rivalScore,
              color: AppColors.questOptions[1],
              icon: Icons.pets)),
    ]);
  }
}

class _ScoreTile extends StatelessWidget {
  const _ScoreTile(
      {required this.label,
      required this.score,
      required this.color,
      required this.icon});
  final String label;
  final int score;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: AppRadius.all,
          border: Border.all(color: color)),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
        AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text('$score',
                key: ValueKey(score),
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: color)))
      ]));
}

class TerritoryPuzzle extends StatefulWidget {
  const TerritoryPuzzle(
      {required this.rooms,
      required this.plan,
      required this.owners,
      required this.asset,
      required this.remainingMilliseconds,
      required this.onAnswer,
      required this.locked,
      this.revealed,
      this.capture,
      this.explanation,
      this.photoRoom,
      super.key});
  final List<TerritoryRoom> rooms;
  final PlaceMap plan;
  final Map<int, int> owners;
  final String asset;
  final int remainingMilliseconds;
  final ValueChanged<int> onAnswer;
  final bool locked;
  final int? revealed, capture;
  final String? explanation;
  final TerritoryRoom? photoRoom;
  @override
  State<TerritoryPuzzle> createState() => _TerritoryPuzzleState();
}

class _TerritoryPuzzleState extends State<TerritoryPuzzle> {
  int? _selected;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final revealed = widget.revealed;
    final canAnswer =
        !widget.locked && revealed == null && widget.remainingMilliseconds > 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (revealed == null) ...[
        LinearProgressIndicator(
            value: widget.remainingMilliseconds / 15000,
            color: widget.remainingMilliseconds < 4000
                ? AppColors.danger
                : AppColors.palaceGold),
        const SizedBox(height: AppSpacing.sm),
        Text('${(widget.remainingMilliseconds / 1000).ceil()}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
      ],
      LayoutBuilder(builder: (context, constraints) {
        final photo =
            TerritoryPhoto(asset: widget.asset, room: widget.photoRoom);
        final map = TerritoryMap(
            rooms: widget.rooms,
            owners: widget.owners,
            plan: widget.plan,
            selected: _selected,
            revealed: revealed,
            onSelect: canAnswer
                ? (value) => setState(() => _selected = value)
                : null);
        return constraints.maxWidth >= 1000
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: photo),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: map)
              ])
            : Column(
                children: [photo, const SizedBox(height: AppSpacing.md), map]);
      }),
      const SizedBox(height: AppSpacing.md),
      if (revealed == null)
        FilledButton.icon(
            key: const ValueKey('territory-confirm'),
            icon: const Icon(Icons.location_on),
            onPressed: canAnswer && _selected != null
                ? () => widget.onAnswer(_selected!)
                : null,
            label: Text(widget.locked
                ? l10n.territoryLocked
                : _selected == null
                    ? l10n.territoryChoose
                    : '${l10n.territoryConfirm} · ${widget.rooms[_selected!].number}')),
      if (revealed != null)
        AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              widget.capture == 0
                  ? l10n.territoryCaptured
                  : widget.capture == 1
                      ? l10n.territoryLost
                      : l10n.territoryUnchanged,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
              '${l10n.territoryReveal}: ${widget.rooms[revealed].number} · ${widget.rooms[revealed].title}'),
          const SizedBox(height: AppSpacing.sm),
          Text(widget.explanation ?? widget.rooms[revealed].explanation),
          const SizedBox(height: AppSpacing.md),
          TerritoryPanoramaLink(room: widget.rooms[revealed]),
          ExpansionTile(title: Text(l10n.territorySources), children: [
            SelectableText(
                '${widget.rooms[revealed].author}\n${widget.rooms[revealed].sourceUrl}\n'
                '${widget.rooms[revealed].license}\n${widget.rooms[revealed].licenseUrl}'),
          ]),
        ])),
    ]);
  }
}
