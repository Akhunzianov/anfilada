import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/application/story_progress.dart';
import '../story/domain/story.dart';
import 'game_controller.dart';
import 'expedition_plan.dart';
import 'epilogue.dart';
import 'postcard_personalisation.dart';

final postcardsProvider =
    NotifierProvider<PostcardsController, List<Map<String, Object?>>>(
        PostcardsController.new);

class PostcardsController extends Notifier<List<Map<String, Object?>>> {
  Future<void> writes = Future.value();
  @override
  List<Map<String, Object?>> build() {
    final owner = ref.watch(progressOwnerProvider);
    final raw =
        ref.watch(preferencesProvider)?.getString('anfilada.postcards.$owner');
    return raw == null
        ? []
        : (jsonDecode(raw) as List<Object?>).cast<Map<String, Object?>>();
  }

  Future<bool> save(StoryAdventure story, String? favourite) async {
    final owner = ref.read(progressOwnerProvider);
    var success = false;
    final operation = writes = writes.catchError((Object _) {}).then((_) async {
      if (owner != ref.read(progressOwnerProvider)) return;
      // No caller may mint a souvenir for an unfinished or different visit.
      final current =
          ref.read(storyAdventureProvider(StoryLocation.museum)).valueOrNull;
      final checkpoint = ref.read(storyProgressProvider(StoryLocation.museum));
      if (story.location != StoryLocation.museum ||
          current?.id != story.id ||
          checkpoint.step < story.steps.length) {
        return;
      }
      if (state.any((card) => card['story_id'] == story.id)) {
        success = true;
        return;
      }
      final tasks =
          story.steps.map((step) => step.taskId).whereType<String>().toSet();
      final allowed = ref.read(adventureCatalogueProvider).collected(tasks);
      if (favourite != null && !allowed.contains(favourite)) return;
      final next = [
        ...state,
        <String, Object?>{
          'story_id': story.id,
          'museum_id': story.museumId,
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'task_ids': tasks.toList(),
          'rooms': story.steps
              .map((step) => step.room)
              .whereType<String>()
              .toSet()
              .toList(),
          'favourite': favourite,
        }
      ];
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setString(
              'anfilada.postcards.$owner', jsonEncode(next))) {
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

  Future<bool> personalise(
      String id, String? favourite, String caption, String stamp) async {
    final owner = ref.read(progressOwnerProvider);
    bool success = false;
    if (caption.runes.length > 140 || !postcardStamps.containsKey(stamp)) {
      return false;
    }
    final operation = writes = writes.catchError((Object _) {}).then((_) async {
      if (owner != ref.read(progressOwnerProvider)) return;
      final card = state.where((card) => card['story_id'] == id).firstOrNull;
      if (card == null) return;
      final allowed = ref.read(adventureCatalogueProvider).collected(
          (card['task_ids']! as List<Object?>).cast<String>().toSet());
      if (favourite != null && !allowed.contains(favourite)) return;
      final next = [
        for (final old in state)
          old['story_id'] == id
              ? {
                  ...old,
                  'favourite': favourite,
                  'caption': caption.trim(),
                  'stamp': stamp
                }
              : old
      ];
      final prefs = ref.read(preferencesProvider);
      if (prefs != null &&
          !await prefs.setString(
              'anfilada.postcards.$owner', jsonEncode(next))) {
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

class VisitPostcard extends ConsumerWidget {
  const VisitPostcard({required this.card, super.key});
  final Map<String, Object?> card;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PersonalPostcard(card: card);
  }
}

class PostcardLibrary extends ConsumerWidget {
  const PostcardLibrary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(postcardsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (cards.isEmpty)
        Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(AppL10n.of(context).postcardEmpty)),
      for (final card in cards.reversed)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: VisitPostcard(card: card)),
    ]);
  }
}

class MuseumVisitFinale extends ConsumerStatefulWidget {
  const MuseumVisitFinale({required this.story, super.key});
  final StoryAdventure story;
  @override
  ConsumerState<MuseumVisitFinale> createState() => _MuseumVisitFinaleState();
}

class _MuseumVisitFinaleState extends ConsumerState<MuseumVisitFinale> {
  String? favourite;
  bool saving = false, failed = false;
  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(adventureCatalogueProvider),
        l10n = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    final tasks = widget.story.steps
        .map((step) => step.taskId)
        .whereType<String>()
        .toSet();
    final ids = catalogue.collected(tasks);
    final entries = catalogue.discoveries
        .where((entry) => ids.contains(entry['id']))
        .toList();
    final card = ref
        .watch(postcardsProvider)
        .where((card) => card['story_id'] == widget.story.id)
        .firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.postcardVisitComplete,
          style: Theme.of(context).textTheme.displaySmall),
      Text(widget.story.steps.last.text),
      Text(
          '${l10n.postcardTasks}: ${tasks.length} · ${l10n.postcardRooms}: ${widget.story.steps.map((step) => step.room).whereType<String>().toSet().join(', ')}',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.md),
      if (card != null)
        VisitPostcard(card: card)
      else ...[
        PixelVasily(
            size: 192,
            skin: ref.watch(cachedVasilySkinProvider),
            motion: VasilyMotion.presenting,
            loop: false),
        if (entries.isNotEmpty) ...[
          Text(l10n.postcardFavourite,
              style: Theme.of(context).textTheme.headlineSmall),
          for (final entry in entries)
            Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: OutlinedButton(
                    key: ValueKey('postcard-favourite-${entry['id']}'),
                    onPressed: saving
                        ? null
                        : () =>
                            setState(() => favourite = entry['id']! as String),
                    child: Row(children: [
                      Icon(favourite == entry['id']
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                          child: Text(catalogue.text(entry['title'], locale)))
                    ]))),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
            key: const ValueKey('postcard-save'),
            onPressed: saving || entries.isNotEmpty && favourite == null
                ? null
                : () async {
                    setState(() {
                      saving = true;
                      failed = false;
                    });
                    final saved = await ref
                        .read(postcardsProvider.notifier)
                        .save(widget.story, favourite);
                    if (mounted) {
                      setState(() {
                        saving = false;
                        failed = !saved;
                      });
                    }
                  },
            child: Text(l10n.postcardSave)),
        if (failed) Text(l10n.commonRetry),
      ],
      const SizedBox(height: AppSpacing.md),
      if (ref.watch(museumDetourProvider) != null)
        FilledButton(
            key: const ValueKey('resume-museum-visit'),
            onPressed: () async {
              if (await ref.read(selectMuseumDetourProvider)(null) &&
                  context.mounted) {
                context.go('/adventures/museum');
              }
            },
            child: Text(l10n.visitResume)),
      const SizedBox(height: AppSpacing.sm),
      FilledButton(
          key: const ValueKey('epilogue-open'),
          onPressed: () async {
            if (!await ref
                .read(visitMemoryProvider.notifier)
                .remember(widget.story)) {
              return;
            }
            if (await ref.read(selectHomeEpilogueProvider)(
                    ref.read(visitMemoryProvider)) &&
                context.mounted) {
              await ref.read(selectStoryProvider)(StoryLocation.home);
              if (context.mounted) context.go('/adventures/home');
            }
          },
          child: Text(l10n.epilogueOpen)),
      const SizedBox(height: AppSpacing.sm),
      OutlinedButton(
          onPressed: () => context.go('/adventures/museum'),
          child: Text(l10n.storyYourAdventure)),
      const SizedBox(height: AppSpacing.sm),
      if (card != null)
        TextButton(
            onPressed: () => context.go('/notebook?tab=postcards'),
            child: Text(l10n.postcardLibrary)),
    ]);
  }
}
