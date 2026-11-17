import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../story/domain/story.dart';
import 'game_controller.dart';

class CaseBoard extends ConsumerWidget {
  const CaseBoard(
      {required this.story,
      required this.checkpoint,
      this.compact = false,
      super.key});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider),
        l10n = AppL10n.of(context);
    final data = (catalogue.json['cases']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .firstWhere((item) => item['id'] == story.caseId);
    final clues =
        (data['clues']! as List<Object?>).cast<Map<String, Object?>>();
    bool done(String id) {
      final index = story.steps.indexWhere(
          (step) => catalogue.task(step.taskId ?? '')?['clue_id'] == id);
      return index >= 0 &&
          (checkpoint.step > index ||
              checkpoint.step == index && checkpoint.solved);
    }

    final finalIndex =
        story.steps.indexWhere((step) => step.kind == StoryTaskKind.deduction);
    final solved = finalIndex >= 0 &&
        (checkpoint.step > finalIndex ||
            checkpoint.step == finalIndex && checkpoint.solved);
    final count = clues.where((clue) => done(clue['id']! as String)).length;
    final colors = Theme.of(context).colorScheme;
    if (compact) {
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(solved ? l10n.boardRestored : l10n.boardPostcard,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
              for (final (index, clue) in clues.indexed)
                Tooltip(
                    message: done(clue['id']! as String)
                        ? catalogue.text(clue['title'], locale)
                        : l10n.caseClueLocked,
                    child: Material(
                        color: done(clue['id']! as String)
                            ? colors.primaryContainer
                            : colors.surfaceContainerHighest,
                        shape: RoundedRectangleBorder(
                            side: BorderSide(
                                color: done(clue['id']! as String)
                                    ? colors.primary
                                    : colors.outlineVariant,
                                width: 2)),
                        child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Icon(
                                done(clue['id']! as String)
                                    ? switch (index) {
                                        0 => Icons.back_hand_outlined,
                                        1 => Icons.wine_bar_outlined,
                                        2 => Icons.directions_walk,
                                        _ => Icons.link
                                      }
                                    : Icons.lock_outline,
                                color: colors.primary))))
            ]),
          ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.boardPostcard, style: Theme.of(context).textTheme.titleLarge),
      Text(solved ? l10n.boardRestored : l10n.boardPieces(count, clues.length)),
      const SizedBox(height: AppSpacing.sm),
      LayoutBuilder(builder: (context, box) {
        final width = (box.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (index, clue) in clues.indexed)
                SizedBox(
                    width: width,
                    child: Material(
                      key: ValueKey('board-piece-${clue['id']}'),
                      color: done(clue['id']! as String)
                          ? colors.primaryContainer
                          : colors.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                          side: BorderSide(
                              color: done(clue['id']! as String)
                                  ? colors.primary
                                  : colors.outlineVariant,
                              width: 2)),
                      child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Column(children: [
                            AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 250),
                                child: Icon(
                                    done(clue['id']! as String)
                                        ? switch (index) {
                                            0 => Icons.back_hand_outlined,
                                            1 => Icons.wine_bar_outlined,
                                            2 => Icons.directions_walk,
                                            _ => Icons.link
                                          }
                                        : Icons.lock_outline,
                                    key: ValueKey(done(clue['id']! as String)),
                                    size: 40,
                                    color: colors.primary)),
                            Text(
                                done(clue['id']! as String)
                                    ? catalogue.text(clue['title'], locale)
                                    : l10n.caseClueLocked,
                                textAlign: TextAlign.center),
                          ])),
                    )),
            ]);
      }),
      const SizedBox(height: AppSpacing.md),
      Text(l10n.boardCandidates,
          style: Theme.of(context).textTheme.titleMedium),
      for (final clue in clues.take(3))
        ListTile(
          key: ValueKey('board-candidate-${clue['id']}'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(
              !done(clue['id']! as String)
                  ? Icons.lock_outline
                  : clue['id'] == 'table'
                      ? (solved ? Icons.verified_outlined : Icons.search)
                      : Icons.block,
              color: colors.primary),
          title: Text(done(clue['id']! as String)
              ? catalogue.text(clue['title'], locale)
              : l10n.boardUnknown),
          subtitle: !done(clue['id']! as String)
              ? null
              : Text(clue['id'] == 'table'
                  ? (solved ? l10n.boardChosen : l10n.boardPromising)
                  : l10n.boardRuledOut),
        ),
      if (solved)
        Material(
            key: const ValueKey('board-restored'),
            color: colors.primaryContainer,
            child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(children: [
                  Icon(Icons.mark_email_read_outlined, color: colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                      child: Text(catalogue.text(data['ending_title'], locale),
                          style: Theme.of(context).textTheme.titleMedium))
                ]))),
    ]);
  }
}
