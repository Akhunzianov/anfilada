import '../../core/progress_sync.dart';
import '../pixel_trial/pixel_art.dart';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../studio/platform/studio_download.dart';
import 'game_controller.dart';
import 'notebook.dart';
import 'postcards.dart';

const postcardStamps = {
  'paw': Icons.pets,
  'star': Icons.star_rounded,
  'palace': Icons.account_balance
};

class PersonalPostcard extends ConsumerStatefulWidget {
  const PersonalPostcard({required this.card, super.key});
  final Map<String, Object?> card;
  @override
  ConsumerState<PersonalPostcard> createState() => _PersonalPostcardState();
}

class _PersonalPostcardState extends ConsumerState<PersonalPostcard> {
  final boundary = GlobalKey();
  bool exporting = false;
  Future<void> export() async {
    setState(() => exporting = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 3);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG unavailable');
        downloadStudioPng(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            'anfilada-postcard.png');
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppL10n.of(context).postcardExportFailed)));
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = ref
        .watch(postcardsProvider)
        .where((c) => c['story_id'] == widget.card['story_id'])
        .firstOrNull;
    if (card == null) return Text(AppL10n.of(context).postcardEmpty);
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider),
        l10n = AppL10n.of(context);
    final entry = catalogue.discoveries
        .where((e) => e['id'] == card['favourite'])
        .firstOrNull;
    final picture = entry?['picture_quest_id'] == null
        ? null
        : ref
            .watch(bundledContentProvider)
            .quest(entry!['picture_quest_id']! as String, locale)
            ?.picture;
    final date = DateTime.parse(card['saved_at']! as String).toLocal();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      RepaintBoundary(
          key: boundary,
          child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                      border:
                          Border.all(color: AppColors.palaceGold, width: 3)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text(l10n.postcardTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall)),
                          Column(children: [
                            PixelVasily(
                                size: 72,
                                animate: false,
                                skin: ref.watch(cachedVasilySkinProvider)),
                            Icon(postcardStamps[card['stamp']] ?? Icons.pets,
                                color: AppColors.palaceGold, size: 24)
                          ])
                        ]),
                        Text('${date.day}.${date.month}.${date.year}'),
                        if (entry != null) ...[
                          DiscoveryIllustration(entry: entry, height: 180),
                          Text(catalogue.text(entry['title'], locale),
                              style: Theme.of(context).textTheme.titleLarge)
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Text(
                            (card['caption'] as String? ?? '').isEmpty
                                ? l10n.postcardMemory
                                : card['caption']! as String,
                            style: Theme.of(context).textTheme.bodyLarge),
                        if (picture != null)
                          Text('${picture.author} · ${picture.license}',
                              style: Theme.of(context).textTheme.bodySmall),
                        Text(
                            'Anfilada · ${l10n.postcardRooms}: ${(card['rooms']! as List<Object?>).join(', ')}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ])))),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        TextButton.icon(
            key: const ValueKey('postcard-personalise'),
            onPressed: () => editPostcard(context, ref, card),
            icon: const Icon(Icons.edit_outlined),
            label: Text(l10n.postcardPersonalise)),
        TextButton.icon(
            key: const ValueKey('postcard-download'),
            onPressed: exporting || !kIsWeb ? null : export,
            icon: const Icon(Icons.download_outlined),
            label: Text(l10n.postcardDownload)),
      ]),
      if (!kIsWeb)
        Text(l10n.postcardWebDownload,
            style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

Future<void> editPostcard(
        BuildContext context, WidgetRef ref, Map<String, Object?> card) =>
    showDialog<void>(
        context: context, builder: (_) => _PostcardEditor(card: card));

class _PostcardEditor extends ConsumerStatefulWidget {
  const _PostcardEditor({required this.card});
  final Map<String, Object?> card;
  @override
  ConsumerState<_PostcardEditor> createState() => _PostcardEditorState();
}

class _PostcardEditorState extends ConsumerState<_PostcardEditor> {
  late final caption =
      TextEditingController(text: widget.card['caption'] as String? ?? '');
  late String? favourite = widget.card['favourite'] as String?;
  late String stamp = widget.card['stamp'] as String? ?? 'paw';
  bool saving = false, failed = false;
  late final String owner;
  @override
  void initState() {
    super.initState();
    owner = ref.read(progressOwnerProvider);
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider),
        l10n = AppL10n.of(context);
    if (ref.watch(progressOwnerProvider) != owner) {
      return AlertDialog(content: Text(l10n.postcardEmpty));
    }
    final card = ref
        .watch(postcardsProvider)
        .where((card) => card['story_id'] == widget.card['story_id'])
        .firstOrNull;
    if (card == null) return AlertDialog(content: Text(l10n.postcardEmpty));
    final allowed = catalogue
        .collected((card['task_ids']! as List<Object?>).cast<String>().toSet());
    return AlertDialog(
        title: Text(l10n.postcardPersonalise),
        content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              TextField(
                  key: const ValueKey('postcard-caption'),
                  controller: caption,
                  enabled: !saving,
                  maxLength: 140,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l10n.postcardCaption)),
              if (allowed.isNotEmpty)
                DropdownButtonFormField<String>(
                    initialValue: favourite,
                    decoration:
                        InputDecoration(labelText: l10n.postcardFavourite),
                    isExpanded: true,
                    items: [
                      for (final e in catalogue.discoveries
                          .where((e) => allowed.contains(e['id'])))
                        DropdownMenuItem(
                            value: e['id']! as String,
                            child: Text(catalogue.text(e['title'], locale),
                                maxLines: 1, overflow: TextOverflow.ellipsis))
                    ],
                    onChanged: saving
                        ? null
                        : (value) => setState(() => favourite = value)),
              Text(l10n.postcardStamp),
              Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final e in postcardStamps.entries)
                      ChoiceChip(
                          key: ValueKey('postcard-stamp-${e.key}'),
                          label: Icon(e.value),
                          tooltip: switch (e.key) {
                            'paw' => l10n.stampPaw,
                            'star' => l10n.stampStar,
                            _ => l10n.stampPalace
                          },
                          selected: stamp == e.key,
                          onSelected: saving
                              ? null
                              : (_) => setState(() => stamp = e.key))
                  ]),
              if (failed) Text(l10n.storySaveError),
            ])),
        actions: [
          TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: Text(l10n.storyCancel)),
          FilledButton(
              key: const ValueKey('postcard-personalise-save'),
              onPressed: saving
                  ? null
                  : () async {
                      setState(() => saving = true);
                      final saved = await ref
                          .read(postcardsProvider.notifier)
                          .personalise(card['story_id']! as String, favourite,
                              caption.text, stamp);
                      if (!context.mounted) return;
                      if (saved) {
                        Navigator.pop(context);
                      } else {
                        setState(() {
                          saving = false;
                          failed = true;
                        });
                      }
                    },
              child: Text(l10n.postcardSave)),
        ]);
  }
}
