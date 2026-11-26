import '../domain/studio_brief_rules.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../application/studio_controller.dart';
import '../domain/studio_document.dart';
import 'studio_labels.dart';
import 'studio_painter.dart';

class StudioObjects extends ConsumerWidget {
  const StudioObjects({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final session = ref.watch(studioControllerProvider).requireValue;
    final controller = ref.read(studioControllerProvider.notifier);
    final palette = ref
        .watch(studioCatalogProvider)
        .palettes
        .firstWhere((p) => p.id == session.document.palette);
    final selected =
        session.document.objects.where((o) => o.id == session.selected);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.activityStudioObjectsHelp),
      const SizedBox(height: AppSpacing.md),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final kind in StudioKind.values)
          SizedBox(
              width: AppSpacing.xl * 3,
              child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  onTap: session.document.objects.length >= 24
                      ? null
                      : () => controller.add(kind),
                  child: Column(children: [
                    SizedBox(
                        height: AppSpacing.xl * 2,
                        child: ExcludeSemantics(
                            child: CustomPaint(
                                size: const Size(96, 64),
                                painter: StudioPainter(
                                    palette: palette,
                                    document: StudioDocument.empty().copyWith(
                                        frame: 'none',
                                        backdrop: 'plain',
                                        cloth: false,
                                        objects: [
                                          StudioObject(
                                              id: 'preview',
                                              kind: kind,
                                              x: .5,
                                              y: .55,
                                              scale: .34,
                                              color: kind.index % 4 + 2)
                                        ]))))),
                    Text(studioObjectLabel(l10n, kind),
                        textAlign: TextAlign.center)
                  ])))
      ]),
      if (session.document.objects.length >= 24)
        Text(l10n.activityStudioObjectLimit),
      const SizedBox(height: AppSpacing.lg),
      if (session.document.objects.isNotEmpty) ...[
        Text(l10n.activityStudioLayers,
            style: Theme.of(context).textTheme.titleMedium),
        Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          for (final (index, object) in session.document.objects.indexed)
            ChoiceChip(
                label: Text(
                    '${index + 1} · ${studioObjectLabel(l10n, object.kind)}'),
                selected: object.id == session.selected,
                onSelected: (_) => controller.select(object.id))
        ])
      ],
      const SizedBox(height: AppSpacing.md),
      if (selected.isEmpty)
        Text(l10n.activityStudioSelectObject)
      else
        _ObjectEditor(object: selected.first),
    ]);
  }
}

class _ObjectEditor extends ConsumerWidget {
  const _ObjectEditor({required this.object});
  final StudioObject object;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final controller = ref.read(studioControllerProvider.notifier);
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(studioObjectLabel(l10n, object.kind),
          style: Theme.of(context).textTheme.titleLarge),
      StudioSlider(
          label: l10n.activityStudioSize,
          value: object.scale,
          min: .08,
          max: .42,
          onChanged: (value) {
            final doc =
                ref.read(studioControllerProvider).requireValue.document;
            controller.preview(doc.copyWith(objects: [
              for (final o in doc.objects)
                if (o.id == object.id) o.copyWith(scale: value) else o
            ]));
          }),
      StudioSlider(
          label: l10n.activityStudioRotation,
          value: object.angle,
          min: -math.pi,
          max: math.pi,
          onChanged: (value) {
            final doc =
                ref.read(studioControllerProvider).requireValue.document;
            controller.preview(doc.copyWith(objects: [
              for (final o in doc.objects)
                if (o.id == object.id) o.copyWith(angle: value) else o
            ]));
          }),
      StudioSwatches(
          selected: object.color,
          onSelect: (color) =>
              controller.editObject(object.copyWith(color: color))),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final direction in [
          (Icons.arrow_back, -.02, 0.0, l10n.activityStudioLeft),
          (Icons.arrow_forward, .02, 0.0, l10n.activityStudioRight),
          (Icons.arrow_upward, 0.0, -.02, l10n.activityStudioUp),
          (Icons.arrow_downward, 0.0, .02, l10n.activityStudioDown)
        ])
          IconButton(
              tooltip: direction.$4,
              icon: Icon(direction.$1),
              onPressed: () => controller.editObject(object.copyWith(
                  x: (object.x + direction.$2).clamp(.03, .97),
                  y: (object.y + direction.$3).clamp(.06, .94))))
      ]),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        TextButton.icon(
            onPressed: controller.duplicate,
            icon: const Icon(Icons.copy),
            label: Text(l10n.activityStudioDuplicate)),
        TextButton.icon(
            onPressed: () => controller.layer(true),
            icon: const Icon(Icons.flip_to_front),
            label: Text(l10n.activityStudioForward)),
        TextButton.icon(
            onPressed: () => controller.layer(false),
            icon: const Icon(Icons.flip_to_back),
            label: Text(l10n.activityStudioBackward)),
        TextButton.icon(
            onPressed: controller.removeSelected,
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.activityStudioRemove))
      ])
    ]));
  }
}

class StudioLighting extends ConsumerWidget {
  const StudioLighting({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final document = ref.watch(studioControllerProvider).requireValue.document;
    final controller = ref.read(studioControllerProvider.notifier);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.activityStudioLightingHelp),
      StudioSlider(
          label: l10n.activityStudioLightDirection,
          value: document.light,
          onChanged: (v) => controller.preview(ref
              .read(studioControllerProvider)
              .requireValue
              .document
              .copyWith(light: v))),
      StudioSlider(
          label: l10n.activityStudioIntensity,
          value: document.intensity,
          onChanged: (v) => controller.preview(ref
              .read(studioControllerProvider)
              .requireValue
              .document
              .copyWith(intensity: v))),
      StudioSlider(
          label: l10n.activityStudioWarmth,
          value: document.warmth,
          onChanged: (v) => controller.preview(ref
              .read(studioControllerProvider)
              .requireValue
              .document
              .copyWith(warmth: v))),
      Text(l10n.activityStudioPalette,
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      for (final palette in ref.watch(studioCatalogProvider).palettes)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton(
                onPressed: () =>
                    controller.change(document.copyWith(palette: palette.id)),
                child: Row(children: [
                  Icon(document.palette == palette.id
                      ? Icons.check_circle
                      : Icons.circle_outlined),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(palette.title)),
                  for (final color in palette.colors.skip(2))
                    Container(
                        width: AppSpacing.md,
                        height: AppSpacing.md,
                        decoration: BoxDecoration(
                            color: Color(color), shape: BoxShape.rectangle))
                ]))),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.activityStudioBackdrop,
          style: Theme.of(context).textTheme.titleMedium),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final item in [
          ('window', l10n.activityStudioWindow),
          ('arch', l10n.activityStudioArch),
          ('plain', l10n.activityStudioPlain)
        ])
          ChoiceChip(
              label: Text(item.$2),
              selected: document.backdrop == item.$1,
              onSelected: (_) =>
                  controller.change(document.copyWith(backdrop: item.$1)))
      ]),
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.activityStudioCloth),
          value: document.cloth,
          onChanged: (v) => controller.change(document.copyWith(cloth: v))),
      Text(l10n.activityStudioFrame,
          style: Theme.of(context).textTheme.titleMedium),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final item in [
          ('gold', l10n.activityStudioGold),
          ('wood', l10n.activityStudioWood),
          ('none', l10n.activityStudioNone)
        ])
          ChoiceChip(
              label: Text(item.$2),
              selected: document.frame == item.$1,
              onSelected: (_) =>
                  controller.change(document.copyWith(frame: item.$1)))
      ])
    ]);
  }
}

class StudioSlider extends ConsumerWidget {
  const StudioSlider(
      {required this.label,
      required this.value,
      required this.onChanged,
      this.min = 0,
      this.max = 1,
      super.key});
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Slider(
            value: value,
            min: min,
            max: max,
            semanticFormatterCallback: (v) =>
                '${((v - min) / (max - min) * 100).round()}%',
            onChangeStart: (_) =>
                ref.read(studioControllerProvider.notifier).beginGesture(),
            onChanged: onChanged,
            onChangeEnd: (_) =>
                ref.read(studioControllerProvider.notifier).endGesture())
      ]);
}

class StudioSwatches extends ConsumerWidget {
  const StudioSwatches(
      {required this.selected, required this.onSelect, super.key});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final document = ref.watch(studioControllerProvider).requireValue.document;
    final colors = ref
        .watch(studioCatalogProvider)
        .palettes
        .firstWhere((p) => p.id == document.palette)
        .colors;
    return Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
      for (final (index, color) in colors.indexed)
        Semantics(
            selected: selected == index,
            child: IconButton.filledTonal(
                tooltip: l10n.activityStudioColor(index + 1),
                style: IconButton.styleFrom(backgroundColor: Color(color)),
                onPressed: () => onSelect(index),
                icon: Icon(
                    selected == index ? Icons.check : Icons.circle_outlined,
                    color: Color(color).computeLuminance() > .4
                        ? AppColors.ink
                        : AppColors.card)))
    ]);
  }
}

class StudioInspiration extends ConsumerWidget {
  const StudioInspiration({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final catalog = ref.watch(studioCatalogProvider);
    final document = ref.watch(studioControllerProvider).requireValue.document;
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.activityStudioBriefs,
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      for (final brief in catalog.briefs)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AppCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Text(brief.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(brief.prompt),
                  for (final goal in brief.goals)
                    Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Row(children: [
                          Icon(
                              studioGoalMet(document, goal)
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: studioGoalMet(document, goal)
                                  ? AppColors.success
                                  : AppColors.muted),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(studioGoalLabel(l10n, goal)))
                        ]))
                ]))),
      Text(l10n.activityStudioReferences,
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.activityStudioReferenceHelp),
      for (final id in catalog.referenceIds)
        if (content.quest(id, locale)?.picture case final picture?)
          Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: PictureBanner(
                  picture: picture,
                  height: AppSpacing.xl * 5,
                  borderRadius: AppRadius.all)),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.commonUnverifiedContent,
          style: Theme.of(context).textTheme.bodySmall),
      Text(l10n.activityStudioNoRewards,
          style: Theme.of(context).textTheme.bodySmall)
    ]);
  }
}
