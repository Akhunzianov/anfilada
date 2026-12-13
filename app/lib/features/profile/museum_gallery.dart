import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../studio/platform/studio_download.dart';
import 'museum_state.dart';

class MuseumGallery extends ConsumerStatefulWidget {
  const MuseumGallery({super.key});
  @override
  ConsumerState<MuseumGallery> createState() => _MuseumGalleryState();
}

class _MuseumGalleryState extends ConsumerState<MuseumGallery> {
  final boundary = GlobalKey();
  Future<void> exportGallery() async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      final render = boundary.currentContext?.findRenderObject();
      if (render is! RenderRepaintBoundary) return;
      final image = await render.toImage(pixelRatio: 2);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG unavailable');
        downloadStudioPng(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            'anfilada-gallery.png');
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppL10n.of(context).postcardExportFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final state = ref.watch(museumProvider);
    final controller = ref.read(museumProvider.notifier);
    final pictures = ref.watch(museumPicturesProvider);
    if (pictures.isEmpty) return Text(l.profileEmptyArt);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.profileAvailable(pictures.length, galleryFiles.length),
          style: Theme.of(context).textTheme.titleLarge),
      Text(l.profileMuseumIntro),
      const SizedBox(height: AppSpacing.sm),
      RepaintBoundary(
          key: boundary,
          child: PixelRoom(
              dark: state.night,
              child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(children: [
                    Container(
                        color: AppColors.palaceGreenDark,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                        child: Text(
                            state.name.isEmpty ? l.profileMuseum : state.name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.goldLight))),
                    const SizedBox(height: AppSpacing.md),
                    for (final start in [0, 3])
                      Row(children: [
                        for (int i = start; i < start + 3; i++)
                          Expanded(
                              child: _Frame(
                                  index: i,
                                  picture: pictures
                                      .where((p) => p.asset == state.slots[i])
                                      .firstOrNull))
                      ]),
                    Semantics(
                      button: true,
                      label: l.pixelVasily,
                      hint: l.pixelVasilyTouchHint,
                      child: InkWell(
                        onTap: () {
                          final comment = state.night
                              ? l.profileCat2
                              : state.gold
                                  ? l.profileCat1
                                  : l.profileCat3;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(content: Text(comment)));
                        },
                        child: const PixelVasily(
                            size: 128, motion: VasilyMotion.walking),
                      ),
                    ),
                  ])))),
      const SizedBox(height: AppSpacing.sm),
      Text(l.pixelVasilyTouchHint, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.sm),
      if (state.failed)
        TextButton(
            onPressed: () => controller.save(),
            child: Text('${l.profileSavedError} ${l.commonRetry}')),
      if (state.selected == null)
        Text(l.profileChooseFrame)
      else ...[
        Text('${l.profileFrame(state.selected! + 1)} · ${l.profilePickArt}'),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final p in pictures)
                IconButton(
                    tooltip: p.caption,
                    onPressed: () => controller.place(p.asset),
                    icon: Image.asset(p.asset,
                        width: 70, height: 76, fit: BoxFit.contain)),
            ])),
        TextButton(
            onPressed: () => controller.place(null),
            child: Text(l.roomClearDisplay))
      ],
      const SizedBox(height: AppSpacing.md),
      TextFormField(
          initialValue: state.name,
          maxLength: 32,
          decoration: InputDecoration(labelText: l.profileNameMuseum),
          onChanged: (value) => controller.save(name: value)),
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.profileNight),
          value: state.night,
          onChanged: (v) => controller.save(night: v)),
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.profileGold),
          value: state.gold,
          onChanged: (v) => controller.save(gold: v)),
      if (kIsWeb)
        FilledButton.icon(
            onPressed: state.selected == null ? exportGallery : null,
            icon: const Icon(Icons.download),
            label: Text(l.profileExport)),
      Text(l.commonUnverifiedContent,
          style: Theme.of(context).textTheme.bodySmall),
      for (final p in pictures.where((p) => state.slots.contains(p.asset)))
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Image.asset(p.asset, width: 48),
            title: Text(p.caption),
            subtitle: PictureCredit(picture: p)),
    ]);
  }
}

class _Frame extends ConsumerWidget {
  const _Frame({required this.index, required this.picture});
  final int index;
  final Picture? picture;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final state = ref.watch(museumProvider);
    final controller = ref.read(museumProvider.notifier);
    final art = picture;
    final label = l.profileFrame(index + 1);
    return DragTarget<int>(
        onWillAcceptWithDetails: (d) => d.data != index,
        onAcceptWithDetails: (d) => controller.swap(d.data, index),
        builder: (context, candidates, _) {
          final tile = Semantics(
              label: art == null ? label : '$label · ${art.caption}',
              button: true,
              selected: state.selected == index,
              child: GestureDetector(
                  key: ValueKey('frame-$index'),
                  onTap: () => controller.tap(index),
                  child: AspectRatio(
                      aspectRatio: 0.95,
                      child: Container(
                          margin: const EdgeInsets.all(AppSpacing.xs),
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          decoration: BoxDecoration(
                              color: AppColors.ink,
                              border: Border.all(
                                  width: AppSpacing.xs,
                                  color: candidates.isNotEmpty ||
                                          state.selected == index
                                      ? AppColors.card
                                      : state.gold
                                          ? AppColors.palaceGold
                                          : AppColors.palaceGreen)),
                          child: art == null
                              ? const Icon(Icons.crop_landscape,
                                  color: AppColors.goldLight)
                              : Image.asset(art.asset, fit: BoxFit.contain)))));
          if (art == null) return tile;
          return LongPressDraggable<int>(
              data: index,
              feedback: Image.asset(art.asset, width: 90, height: 90),
              child: tile);
        });
  }
}
