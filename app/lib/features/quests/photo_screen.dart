import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../activities/image_similarity.dart';
import 'photo_controller.dart';
import 'photo_picker.dart';

class PhotoQuestScreen extends ConsumerStatefulWidget {
  const PhotoQuestScreen({required this.courseSlug, super.key});
  final String courseSlug;
  @override
  ConsumerState<PhotoQuestScreen> createState() => _PhotoQuestScreenState();
}

class _PhotoQuestScreenState extends ConsumerState<PhotoQuestScreen> {
  PhotoTarget? selected;
  Uint8List? photo;
  PhotoMatch? result;
  bool busy = false;
  double aspectRatio = 1;
  final cropKey = GlobalKey();
  final transform = TransformationController();

  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  Future<void> select(PhotoTarget target) async {
    setState(() => busy = true);
    try {
      final bytes = await DefaultAssetBundle.of(
        context,
      ).load(target.picture.asset);
      final image = await decodeComparisonImage(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      final ratio = image.width / image.height;
      image.dispose();
      if (mounted) {
        setState(() {
          selected = target;
          photo = null;
          result = null;
          aspectRatio = ratio;
        });
      }
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showError() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppL10n.of(context).activityImageError)),
      );
    }
  }

  Future<void> pick(bool camera) async {
    setState(() => busy = true);
    try {
      final bytes = await pickQuestPhoto(camera: camera);
      if (bytes == null) return;
      final image = await decodeComparisonImage(bytes);
      image.dispose();
      if (mounted) {
        setState(() {
          photo = bytes;
          result = null;
          transform.value = Matrix4.identity();
        });
      }
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> check() async {
    final target = selected;
    if (target == null || photo == null || busy) return;
    final boundary = cropKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    final targets = ref.read(photoTargetsProvider(widget.courseSlug));
    final save = ref.read(savePhotoScoreProvider);
    setState(() => busy = true);
    try {
      final image = await boundary.toImage();
      late Uint8List samples;
      try {
        samples = await imageSamples(image);
      } finally {
        image.dispose();
      }
      final match = await compareQuestPhoto(
        samples,
        targets,
        target.picture.asset,
      );
      if (match.correct) await save(target.picture.asset, match.score);
      if (mounted) setState(() => result = match);
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final targets = ref.watch(photoTargetsProvider(widget.courseSlug));
    final completed = ref.watch(photoScoresProvider);
    final target = selected;
    final bytes = photo;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.activityPhotoTitle)),
      body: !photoPickerSupported
          ? AppEmptyState(message: l10n.activityPhotoUnsupported)
          : target == null
              ? ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Text(l10n.activityPhotoIntro),
                    if (targets.isEmpty)
                      AppEmptyState(message: l10n.questsEmpty),
                    for (final item in targets)
                      ListTile(
                        leading: const Icon(Icons.search),
                        title: Text(item.description),
                        subtitle: Text(
                          l10n.questsHallSection(
                              item.hall.number, item.hall.title),
                        ),
                        trailing: completed.containsKey(item.picture.asset)
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                              )
                            : null,
                        onTap: busy ? null : () => select(item),
                      ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Text(
                      target.description,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      l10n.questsHallSection(
                          target.hall.number, target.hall.title),
                    ),
                    Text(l10n.activityPhotoHint),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.icon(
                          onPressed: busy ? null : () => pick(true),
                          icon: const Icon(Icons.camera_alt),
                          label: Text(l10n.activityPhotoCapture),
                        ),
                        OutlinedButton.icon(
                          onPressed: busy ? null : () => pick(false),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(l10n.activityPhotoUpload),
                        ),
                      ],
                    ),
                    if (bytes != null) ...[
                      Text(l10n.activityPhotoCrop),
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: AppSpacing.xl * 20,
                            maxHeight: MediaQuery.sizeOf(context).height * .55,
                          ),
                          child: AspectRatio(
                            aspectRatio: aspectRatio,
                            child: AbsorbPointer(
                              absorbing: busy,
                              child: RepaintBoundary(
                                key: cropKey,
                                child: ClipRect(
                                  child: InteractiveViewer(
                                    transformationController: transform,
                                    minScale: 1,
                                    maxScale: 6,
                                    onInteractionStart: (_) =>
                                        setState(() => result = null),
                                    child: SizedBox.expand(
                                      child: Image.memory(
                                        bytes,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                        cacheWidth: 2048,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: busy ? null : check,
                        child: Text(l10n.activityPhotoCheck),
                      ),
                    ],
                    if (busy) const LinearProgressIndicator(),
                    if (result case final match?) ...[
                      Text(
                        match.correct
                            ? l10n.activityPhotoCorrect
                            : l10n.activityPhotoRetry,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(l10n.activitySimilarity(match.score.round())),
                    ],
                    Text(l10n.activityPhotoPrivacy),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                                selected = null;
                                photo = null;
                                result = null;
                              }),
                      child: Text(l10n.activityCopyChoose),
                    ),
                  ],
                ),
    );
  }
}
