import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/game_symbols.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'game_controller.dart';
import 'notebook.dart';
import 'postcards.dart';

final roomLayoutProvider =
    NotifierProvider<RoomLayoutController, Map<String, Object?>>(
        RoomLayoutController.new);

class RoomLayoutController extends Notifier<Map<String, Object?>> {
  Future<void> writes = Future.value();
  @override
  Map<String, Object?> build() {
    final owner = ref.watch(progressOwnerProvider);
    final raw =
        ref.watch(preferencesProvider)?.getString('anfilada.room.$owner');
    return raw == null
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
  }

  List<String?> slots() {
    final earned = ref.read(notebookEntriesProvider);
    final saved = state['slots'] as List<Object?>?;
    final defaults = ref
        .read(adventureCatalogueProvider)
        .discoveries
        .where((e) => earned.contains(e['id']))
        .map((e) => e['id']! as String)
        .take(3)
        .toList();
    return List.generate(3, (i) {
      final id = saved == null
          ? (i < defaults.length ? defaults[i] : null)
          : (i < saved.length ? saved[i] as String? : null);
      return earned.contains(id) ? id : null;
    });
  }

  Future<bool> display(int slot, String? discovery) =>
      update(slot: slot, discovery: discovery);
  Future<bool> pin(String? postcard) =>
      update(postcard: postcard, pinning: true);
  Future<bool> update(
      {int? slot,
      String? discovery,
      String? postcard,
      bool pinning = false}) async {
    final owner = ref.read(progressOwnerProvider);
    bool success = false;
    final operation = writes = writes.catchError((Object _) {}).then((_) async {
      if (owner != ref.read(progressOwnerProvider)) return;
      final next = <String, Object?>{...state};
      if (pinning) {
        if (postcard != null &&
            !ref
                .read(postcardsProvider)
                .any((c) => c['story_id'] == postcard)) {
          return;
        }
        next['postcard'] = postcard;
      } else {
        if (slot == null || slot < 0 || slot >= 3) return;
        if (discovery != null &&
            !ref.read(notebookEntriesProvider).contains(discovery)) {
          return;
        }
        final frames = slots();
        for (int i = 0; i < frames.length; i++) {
          if (frames[i] == discovery) frames[i] = null;
        }
        frames[slot] = discovery;
        next['slots'] = frames;
      }
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setString('anfilada.room.$owner', jsonEncode(next))) {
        return;
      }
      if (owner != ref.read(progressOwnerProvider)) return;
      state = next;
      success = true;
    });
    try {
      await operation;
    } catch (_) {
      return false;
    }
    return success;
  }
}

class RoomDisplay extends ConsumerWidget {
  const RoomDisplay({super.key});
  Future<void> choose(BuildContext context, WidgetRef ref, {int? slot}) async {
    final l10n = AppL10n.of(context),
        locale = ref.read(localeProvider),
        catalogue = ref.read(adventureCatalogueProvider);
    final entries = ref.read(notebookEntriesProvider),
        cards = ref.read(postcardsProvider);
    final selected = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
            child: SingleChildScrollView(
                child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                              slot == null
                                  ? l10n.roomChoosePostcard
                                  : l10n.roomDisplayHere,
                              style: Theme.of(context).textTheme.titleLarge),
                          if (slot != null && entries.isEmpty)
                            Text(l10n.roomGalleryHint),
                          if (slot == null && cards.isEmpty)
                            Text(l10n.postcardEmpty),
                          if (slot != null)
                            for (final e in catalogue.discoveries
                                .where((e) => entries.contains(e['id'])))
                              ListTile(
                                  key: ValueKey('display-choice-${e['id']}'),
                                  leading: const GameIcon(Icons.crop_original),
                                  title:
                                      Text(catalogue.text(e['title'], locale)),
                                  onTap: () => Navigator.pop(
                                      context, e['id']! as String)),
                          if (slot == null)
                            for (final card in cards.reversed)
                              ListTile(
                                  key: ValueKey(
                                      'pin-choice-${card['story_id']}'),
                                  leading: const GameIcon(Icons.mail_outline),
                                  title: Text((card['saved_at']! as String)
                                      .substring(0, 10)),
                                  subtitle: Text(card['caption'] as String? ??
                                      l10n.postcardMemory),
                                  onTap: () => Navigator.pop(
                                      context, card['story_id']! as String)),
                          TextButton(
                              key: const ValueKey('room-clear-display'),
                              onPressed: () => Navigator.pop(context, ''),
                              child: Text(l10n.roomClearDisplay)),
                        ])))));
    if (selected == null) return;
    final controller = ref.read(roomLayoutProvider.notifier);
    final saved = slot == null
        ? await controller.pin(selected.isEmpty ? null : selected)
        : await controller.display(slot, selected.isEmpty ? null : selected);
    if (!saved && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.storySaveError)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context),
        locale = ref.watch(localeProvider),
        catalogue = ref.watch(adventureCatalogueProvider);
    ref.watch(notebookEntriesProvider);
    final cards = ref.watch(postcardsProvider),
        layout = ref.watch(roomLayoutProvider);
    final frames = ref.read(roomLayoutProvider.notifier).slots();
    final pinned = cards
        .where((card) => card['story_id'] == layout['postcard'])
        .firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.roomArrangeHint),
      const SizedBox(height: AppSpacing.md),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 600
            ? 3
            : box.maxWidth >= 300
                ? 2
                : 1;
        final width = (box.maxWidth - (columns - 1) * AppSpacing.md) / columns;
        return Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final (slot, id) in frames.indexed)
                SizedBox(
                    width: width,
                    child: Material(
                        color: Theme.of(context).colorScheme.surface,
                        shape: const RoundedRectangleBorder(
                            side: BorderSide(
                                color: AppColors.palaceGold, width: 3)),
                        child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Column(children: [
                              if (id != null) ...[
                                InkWell(
                                    key: ValueKey('room-discovery-$id'),
                                    onTap: () => context.push('/notebook/$id'),
                                    child: Semantics(
                                        label: catalogue.text(
                                            catalogue.discoveries.firstWhere(
                                                (e) => e['id'] == id)['title'],
                                            locale),
                                        image: true,
                                        child: DiscoveryIllustration(
                                            entry: catalogue.discoveries
                                                .firstWhere(
                                                    (e) => e['id'] == id),
                                            height: 96))),
                                Text(
                                    catalogue.text(
                                        catalogue.discoveries.firstWhere(
                                            (e) => e['id'] == id)['title'],
                                        locale),
                                    textAlign: TextAlign.center),
                              ] else
                                const SizedBox(
                                    height: 96,
                                    child: Icon(Icons.crop_original, size: 40)),
                              TextButton(
                                  key: ValueKey('room-arrange-$slot'),
                                  onPressed: () =>
                                      choose(context, ref, slot: slot),
                                  child: Text(id == null
                                      ? l10n.roomDisplayHere
                                      : l10n.roomChangeDisplay)),
                            ])))),
            ]);
      }),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.roomPinnedPostcard,
          style: Theme.of(context).textTheme.titleLarge),
      if (pinned != null)
        ListTile(
            key: const ValueKey('room-pinned-postcard'),
            leading: const GameIcon(Icons.mail_outline),
            title: Text((pinned['saved_at']! as String).substring(0, 10)),
            subtitle: Text(pinned['caption'] as String? ?? l10n.postcardMemory),
            onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (context) => SafeArea(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: VisitPostcard(card: pinned))))),
      Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              key: const ValueKey('room-pin-postcard'),
              onPressed: () => choose(context, ref),
              icon: const Icon(Icons.push_pin_outlined),
              label: Text(l10n.roomChoosePostcard))),
    ]);
  }
}
