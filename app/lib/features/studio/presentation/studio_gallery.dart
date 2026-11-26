import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/studio_controller.dart';
import '../data/studio_store.dart';
import '../platform/studio_download.dart';
import 'studio_export.dart';
import 'studio_painter.dart';

class StudioGalleryScreen extends ConsumerWidget {
  const StudioGalleryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final gallery = ref.watch(studioGalleryProvider);
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () => context.go('/studio')),
            title: Text(l10n.activityStudioGallery)),
        body: gallery.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => AppEmptyState(
                message: l10n.activityStudioLoadError,
                retryLabel: l10n.commonRetry,
                onRetry: () => ref.invalidate(studioGalleryProvider)),
            data: (works) => works.isEmpty
                ? AppEmptyState(
                    message: l10n.activityStudioGalleryEmpty,
                    retryLabel: l10n.activityStudioTitle,
                    onRetry: () => context.go('/studio'))
                : LayoutBuilder(builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1000
                        ? 3
                        : constraints.maxWidth >= 600
                            ? 2
                            : 1;
                    return CustomScrollView(slivers: [
                      SliverToBoxAdapter(
                          child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Text(l10n.activityStudioGalleryHelp))),
                      SliverPadding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          sliver: SliverGrid(
                              delegate: SliverChildBuilderDelegate(
                                  (context, index) =>
                                      _ArtworkCard(artwork: works[index]),
                                  childCount: works.length),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      mainAxisExtent: AppSpacing.xl * 13,
                                      mainAxisSpacing: AppSpacing.md,
                                      crossAxisSpacing: AppSpacing.md)))
                    ]);
                  })));
  }
}

class _ArtworkCard extends ConsumerWidget {
  const _ArtworkCard({required this.artwork});
  final StudioArtwork artwork;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = ref
        .watch(studioCatalogProvider)
        .palettes
        .firstWhere((p) => p.id == artwork.document.palette);
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
          child: Center(
              child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Semantics(
                      label: artwork.document.title,
                      child: CustomPaint(
                          painter: StudioPainter(
                              document: artwork.document,
                              palette: palette)))))),
      const SizedBox(height: AppSpacing.md),
      Text(artwork.document.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge),
      Text(
          '${palette.title} · ${MaterialLocalizations.of(context).formatMediumDate(artwork.updated)}',
          style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: AppSpacing.sm),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        TextButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(l10n.activityStudioRemix),
            onPressed: () async {
              final owner = ref.read(studioOwnerProvider);
              bool success = false;
              try {
                await ref.read(studioControllerProvider.future);
                if (context.mounted && owner == ref.read(studioOwnerProvider)) {
                  success = await ref
                      .read(studioControllerProvider.notifier)
                      .openArtwork(artwork.document);
                }
              } catch (_) {
                success = false;
              }
              if (context.mounted) {
                if (success) {
                  context.go('/studio');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.activityStudioSaveError)));
                }
              }
            }),
        if (studioDownloadSupported)
          IconButton(
              tooltip: l10n.activityStudioExport,
              icon: const Icon(Icons.download_outlined),
              onPressed: () async {
                try {
                  downloadStudioPng(
                      await renderStudioPng(artwork.document, palette),
                      'anfilada-${artwork.id}.png');
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(l10n.activityStudioExportError)));
                  }
                }
              }),
        IconButton(
            tooltip: l10n.activityStudioDelete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                          title: Text(l10n.activityStudioDeleteConfirm),
                          content: Text(artwork.document.title),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text(l10n.activityStudioCancel)),
                            FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: Text(l10n.activityStudioDelete))
                          ]));
              if (confirm != true || !context.mounted) return;
              final owner = ref.read(studioOwnerProvider);
              final success = await ref
                  .read(studioControllerProvider.notifier)
                  .deleteArtwork(artwork);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(success
                      ? l10n.activityStudioDeleted
                      : l10n.activityStudioSaveError),
                  action: success
                      ? SnackBarAction(
                          label: l10n.activityStudioUndo,
                          onPressed: () async {
                            final restored = await ref
                                .read(studioControllerProvider.notifier)
                                .restoreArtwork(artwork, owner);
                            if (!restored && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(l10n.activityStudioSaveError)));
                            }
                          })
                      : null));
            })
      ])
    ]));
  }
}
