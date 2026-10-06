import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/studio_controller.dart';
import '../domain/studio_document.dart';
import '../platform/studio_download.dart';
import 'studio_canvas.dart';
import 'studio_controls.dart';
import 'studio_export.dart';
import 'studio_painter.dart';

class StudioEntry extends StatelessWidget {
  const StudioEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
        onTap: () => context.push('/studio'),
        child: Row(children: [
          const IconBadge(
              icon: Icons.palette_outlined, color: AppColors.palaceGold),
          const SizedBox(width: AppSpacing.md),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l10n.activityStudioTitle,
                    style: Theme.of(context).textTheme.titleLarge),
                Text(l10n.activityStudioTeaser)
              ])),
          const Icon(Icons.arrow_forward, color: AppColors.palaceGreen)
        ]));
  }
}

class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});
  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioTitleDialog extends StatefulWidget {
  const _StudioTitleDialog({required this.initialTitle});
  final String initialTitle;
  @override
  State<_StudioTitleDialog> createState() => _StudioTitleDialogState();
}

class _StudioTitleDialogState extends State<_StudioTitleDialog> {
  late final controller = TextEditingController(text: widget.initialTitle);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AlertDialog(
        title: Text(l10n.activityStudioName),
        content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 80,
            decoration: InputDecoration(hintText: l10n.activityStudioTitleHint),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) Navigator.pop(context, value);
            }),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.activityStudioCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(
                  context,
                  controller.text.trim().isEmpty
                      ? l10n.activityStudioUntitled
                      : controller.text),
              child: Text(l10n.activityStudioSave))
        ]);
  }
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  int tab = 0;
  bool brush = false, leaving = false, exporting = false;
  int brushColor = 2;
  double brushWidth = .008;

  Future<void> leave(String route) async {
    if (leaving) return;
    setState(() => leaving = true);
    final controller = ref.read(studioControllerProvider.notifier);
    final success = ref.read(studioControllerProvider).hasValue
        ? await controller.flush()
        : true;
    if (!mounted) return;
    setState(() => leaving = false);
    if (success) {
      context.go(route);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppL10n.of(context).activityStudioSaveError)));
    }
  }

  Future<void> publish() async {
    final l10n = AppL10n.of(context);
    final document = ref.read(studioControllerProvider).requireValue.document;
    final title = await showDialog<String>(
        context: context,
        builder: (_) => _StudioTitleDialog(initialTitle: document.title));
    if (title == null || !mounted) return;
    final success =
        await ref.read(studioControllerProvider.notifier).publish(title);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success
              ? l10n.activityStudioPublished
              : l10n.activityStudioSaveError)));
    }
  }

  Future<void> newScene() async {
    final l10n = AppL10n.of(context);
    final catalog = ref.read(studioCatalogProvider);
    final choice = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.activityStudioPresets,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.activityStudioPresetHelp),
                      const SizedBox(height: AppSpacing.md),
                      for (final preset in catalog.presets) ...[
                        AppCard(
                            onTap: () => Navigator.pop(context, preset.id),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AspectRatio(
                                      aspectRatio: 4 / 3,
                                      child: CustomPaint(
                                          painter: StudioPainter(
                                              palette: catalog.palettes
                                                  .firstWhere((p) =>
                                                      p.id == preset.palette),
                                              document: StudioDocument.empty()
                                                  .copyWith(
                                                      palette: preset.palette,
                                                      objects: preset.objects
                                                          .map(StudioObject
                                                              .fromJson)
                                                          .toList())))),
                                  Text(preset.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium)
                                ])),
                        const SizedBox(height: AppSpacing.md)
                      ],
                      OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context, 'blank'),
                          icon: const Icon(Icons.crop_square),
                          label: Text(l10n.activityStudioBlank))
                    ]))));
    if (choice == null || !mounted) return;
    final preset = catalog.presets.where((p) => p.id == choice);
    final document = preset.isEmpty
        ? StudioDocument.empty()
        : StudioDocument.empty().copyWith(
            palette: preset.first.palette,
            objects: preset.first.objects.map(StudioObject.fromJson).toList());
    ref.read(studioControllerProvider.notifier).change(document);
    ref.read(studioControllerProvider.notifier).select(null);
    setState(() => brush = false);
  }

  Future<void> export() async {
    if (exporting) return;
    final l10n = AppL10n.of(context);
    setState(() => exporting = true);
    try {
      if (!await ref.read(studioControllerProvider.notifier).flush()) {
        throw StateError('Save failed');
      }
      final document = ref.read(studioControllerProvider).requireValue.document;
      final palette = ref
          .read(studioCatalogProvider)
          .palettes
          .firstWhere((p) => p.id == document.palette);
      final bytes = await renderStudioPng(document, palette);
      downloadStudioPng(bytes,
          'anfilada-studio-${DateTime.now().millisecondsSinceEpoch}.png');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.activityStudioExported)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.activityStudioExportError)));
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final state = ref.watch(studioControllerProvider);
    final controller = ref.read(studioControllerProvider.notifier);
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leave('/home');
        },
        child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
                  controller.undo,
              const SingleActivator(LogicalKeyboardKey.keyZ,
                  control: true, shift: true): controller.redo,
              const SingleActivator(LogicalKeyboardKey.keyZ, meta: true):
                  controller.undo,
              const SingleActivator(LogicalKeyboardKey.keyZ,
                  meta: true, shift: true): controller.redo,
            },
            child: Focus(
                autofocus: true,
                child: Scaffold(
                    appBar: AppBar(
                        leading: BackButton(
                            onPressed: leaving ? null : () => leave('/home')),
                        title: Text(l10n.activityStudioTitle,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        actions: [
                          IconButton(
                              tooltip: l10n.activityStudioGallery,
                              icon: const Icon(Icons.collections_outlined),
                              onPressed: leaving
                                  ? null
                                  : () => leave('/studio/gallery')),
                          IconButton(
                              tooltip: l10n.activityStudioSave,
                              icon: const Icon(
                                  Icons.add_photo_alternate_outlined),
                              onPressed: state.hasValue &&
                                      !(state.valueOrNull?.publishing ?? false)
                                  ? publish
                                  : null)
                        ]),
                    body: state.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) => AppEmptyState(
                            message: l10n.activityStudioLoadError,
                            retryLabel: l10n.commonRetry,
                            onRetry: () =>
                                ref.invalidate(studioControllerProvider)),
                        data: (session) =>
                            LayoutBuilder(builder: (context, constraints) {
                              final wide = constraints.maxWidth >= 1000;
                              final tools = _StudioToolbox(
                                  session: session,
                                  tab: tab,
                                  brush: brush,
                                  brushColor: brushColor,
                                  brushWidth: brushWidth,
                                  onTab: (value) => setState(() {
                                        tab = value;
                                        brush = value == 2;
                                      }),
                                  onBrush: (value) =>
                                      setState(() => brush = value),
                                  onColor: (value) =>
                                      setState(() => brushColor = value),
                                  onWidth: (value) =>
                                      setState(() => brushWidth = value));
                              final board = _StudioBoard(
                                  session: session,
                                  constraints: constraints,
                                  wide: wide,
                                  brush: brush,
                                  brushColor: brushColor,
                                  brushWidth: brushWidth,
                                  exporting: exporting,
                                  newScene: newScene,
                                  export: export);
                              return wide
                                  ? Padding(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.lg),
                                      child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(child: board),
                                            const SizedBox(
                                                width: AppSpacing.lg),
                                            SizedBox(
                                                width: AppSpacing.xl * 12,
                                                child: tools)
                                          ]))
                                  : Column(children: [
                                      board,
                                      Expanded(child: tools)
                                    ]);
                            }))))));
  }
}

class _StudioBoard extends ConsumerWidget {
  const _StudioBoard(
      {required this.session,
      required this.constraints,
      required this.wide,
      required this.brush,
      required this.brushColor,
      required this.brushWidth,
      required this.exporting,
      required this.newScene,
      required this.export});
  final StudioSession session;
  final BoxConstraints constraints;
  final bool wide, brush, exporting;
  final int brushColor;
  final double brushWidth;
  final VoidCallback newScene, export;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final controller = ref.read(studioControllerProvider.notifier);
    final maxWidth = wide
        ? constraints.maxWidth - AppSpacing.xl * 12 - AppSpacing.lg * 3
        : constraints.maxWidth;
    final height =
        math.min(maxWidth * .75, constraints.maxHeight * (wide ? .72 : .4));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Wrap(
              spacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                    tooltip: l10n.activityStudioUndo,
                    onPressed: session.canUndo ? controller.undo : null,
                    icon: const Icon(Icons.undo)),
                IconButton(
                    tooltip: l10n.activityStudioRedo,
                    onPressed: session.canRedo ? controller.redo : null,
                    icon: const Icon(Icons.redo)),
                TextButton.icon(
                    onPressed: newScene,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(l10n.activityStudioNew)),
                if (studioDownloadSupported)
                  IconButton(
                      tooltip: l10n.activityStudioExport,
                      onPressed: exporting ? null : export,
                      icon: const Icon(Icons.download_outlined)),
                IconButton(
                    tooltip: l10n.activityStudioFocus,
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => Dialog.fullscreen(
                            child: Scaffold(
                                appBar: AppBar(
                                    title: Text(session.document.title.isEmpty
                                        ? l10n.activityStudioUntitled
                                        : session.document.title)),
                                body: Center(
                                    child: Padding(
                                        padding:
                                            const EdgeInsets.all(AppSpacing.lg),
                                        child: AspectRatio(
                                            aspectRatio: 4 / 3,
                                            child: CustomPaint(
                                                painter: StudioPainter(
                                                    document: session.document,
                                                    palette: ref.read(studioCatalogProvider).palettes.firstWhere((p) => p.id == session.document.palette))))))))),
                    icon: const Icon(Icons.fullscreen))
              ])),
      Center(
          child: SizedBox(
              height: height,
              width: height * 4 / 3,
              child: StudioCanvas(
                brush: brush,
                brushColor: brushColor,
                brushWidth: brushWidth,
              ))),
      Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(
                session.error
                    ? Icons.error_outline
                    : session.dirty || session.saving
                        ? Icons.sync
                        : Icons.check_circle_outline,
                color: session.error ? AppColors.danger : AppColors.palaceGreen,
                size: AppSpacing.md),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
                child: Text(
                    session.error
                        ? l10n.activityStudioSaveError
                        : session.dirty || session.saving
                            ? l10n.activityStudioSaving
                            : l10n.activityStudioAutosaved,
                    style: Theme.of(context).textTheme.bodySmall)),
            if (session.error)
              TextButton(
                  onPressed: controller.flush, child: Text(l10n.commonRetry))
          ])),
      if (wide) ...[
        Text(l10n.activityStudioCanvasHelp,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
        Text(l10n.activityStudioKeyboardHelp,
            style: Theme.of(context).textTheme.bodySmall)
      ]
    ]);
  }
}

class _StudioToolbox extends ConsumerWidget {
  const _StudioToolbox(
      {required this.session,
      required this.tab,
      required this.brush,
      required this.brushColor,
      required this.brushWidth,
      required this.onTab,
      required this.onBrush,
      required this.onColor,
      required this.onWidth});
  final StudioSession session;
  final int tab, brushColor;
  final bool brush;
  final double brushWidth;
  final ValueChanged<int> onTab, onColor;
  final ValueChanged<bool> onBrush;
  final ValueChanged<double> onWidth;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Column(children: [
      Wrap(children: [
        for (final (index, item) in [
          (Icons.category_outlined, l10n.activityStudioObjects),
          (Icons.wb_sunny_outlined, l10n.activityStudioLight),
          (Icons.brush_outlined, l10n.activityStudioBrush),
          (Icons.auto_awesome_outlined, l10n.activityStudioInspiration)
        ].indexed)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: ChoiceChip(
                  label: Text(item.$2),
                  avatar: Icon(item.$1, size: AppSpacing.md),
                  selected: tab == index,
                  onSelected: (_) => onTab(index)))
      ]),
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: switch (tab) {
                0 => const StudioObjects(),
                1 => const StudioLighting(),
                2 => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.activityStudioBrushHelp),
                        const SizedBox(height: AppSpacing.md),
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.activityStudioBrushMode),
                            value: brush,
                            onChanged: onBrush),
                        StudioSwatches(selected: brushColor, onSelect: onColor),
                        const SizedBox(height: AppSpacing.md),
                        Text(l10n.activityStudioBrushSize),
                        Slider(
                            value: brushWidth,
                            min: .002,
                            max: .025,
                            onChanged: onWidth),
                        OutlinedButton.icon(
                            onPressed: session.document.strokes.isEmpty
                                ? null
                                : () => ref
                                    .read(studioControllerProvider.notifier)
                                    .change(session.document
                                        .copyWith(strokes: const [])),
                            icon: const Icon(Icons.layers_clear),
                            label: Text(l10n.activityStudioClearStrokes)),
                        if (session.document.strokes.length >= 80)
                          Text(l10n.activityStudioStrokeLimit)
                      ]),
                _ => const StudioInspiration()
              }))
    ]);
  }
}
