import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/story_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../battles/territory/panorama/panorama_surface.dart';
import '../application/story_progress.dart';
import '../domain/story.dart';

final storyPanoramaProvider = FutureProvider.autoDispose<ui.Image>((ref) async {
  final museumId = ref.watch(selectedStoryMuseumProvider);
  final document = ref.watch(bundledContentProvider).panoramaFor(museumId);
  final room = ref
      .watch(storyAdventureProvider(StoryLocation.home))
      .valueOrNull
      ?.panoramaRoom;
  if (document == null || room == null) {
    throw const FormatException('Missing story panorama');
  }
  final locations =
      (document['locations']! as List<Object?>).cast<Map<String, Object?>>();
  final location = locations.firstWhere((l) => l['number'].toString() == room);
  var disposed = false;
  ui.Image? result;
  ref.onDispose(() {
    disposed = true;
    result?.dispose();
  });
  final data = await rootBundle.load(location['asset']! as String);
  final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      targetWidth: 3072);
  try {
    final image = (await codec.getNextFrame()).image;
    if (disposed) {
      image.dispose();
      throw StateError('Panorama closed');
    }
    result = image;
    return image;
  } finally {
    codec.dispose();
  }
});

class StoryPanorama extends ConsumerWidget {
  const StoryPanorama({required this.fallback, super.key});
  final String fallback;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final document = ref
        .watch(bundledContentProvider)
        .panoramaFor(ref.watch(selectedStoryMuseumProvider));
    final credit = (document?['copyright']
        as Map<String, Object?>?)?[ref.watch(localeProvider)] as String?;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
          height: StoryLayout.canvasHeight,
          child: ClipRRect(
              borderRadius: AppRadius.button,
              child: ref.watch(storyPanoramaProvider).when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(l10n.storyPanoramaUnavailable),
                            Text(fallback),
                            TextButton(
                                onPressed: () =>
                                    ref.invalidate(storyPanoramaProvider),
                                child: Text(l10n.storyRetry)),
                          ]),
                  data: (image) =>
                      PanoramaSurface(image: image, cubeAtlas: true)))),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.storyPanoramaHelp,
          style: Theme.of(context).textTheme.bodySmall),
      if (credit != null)
        Text(credit, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: AppSpacing.lg),
    ]);
  }
}
