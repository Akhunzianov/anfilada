import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/story_widgets.dart';
import '../../design/widgets.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'pixel_art.dart';

class PixelTrialScreen extends ConsumerStatefulWidget {
  const PixelTrialScreen({super.key});
  @override
  ConsumerState<PixelTrialScreen> createState() => _PixelTrialState();
}

class _PixelTrialState extends ConsumerState<PixelTrialScreen> {
  bool playing = false, solved = false;
  final Set<int> wrong = {};
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    final content = ref.watch(bundledContentProvider);
    final docs = content.storyDocuments;
    final steps = docs.isEmpty
        ? <Map<String, Object?>>[]
        : (docs.first['steps']! as List<Object?>).cast<Map<String, Object?>>();
    final id = steps.where((s) => s['kind'] == 'quest').firstOrNull?['quest_id']
        as String?;
    final question = id == null ? null : content.quest(id, locale);
    return StoryFrame(
        leading: Text(l10n.pixelTrialTitle,
            style: Theme.of(context).textTheme.titleLarge),
        trailing: IconButton(
            tooltip: l10n.storyChange,
            onPressed: () => context.go('/where'),
            icon: const Icon(Icons.close)),
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.pixelTrialNotice,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: AppSpacing.md),
                      if (!playing) ...[
                        PixelRoom(
                            child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(children: [
                                  Text(l10n.storyWhere,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium),
                                  const PixelVasily(size: 256),
                                  Container(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      child: Text(l10n.pixelWelcome,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge)),
                                ]))),
                        const SizedBox(height: AppSpacing.lg),
                        for (final museum in [true, false])
                          Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.md),
                              child: PixelChoice(
                                  label: museum
                                      ? l10n.storyMuseum
                                      : l10n.storyHome,
                                  key: ValueKey(
                                      'pixel-location-${museum ? 'museum' : 'home'}'),
                                  onPressed: () => setState(() {
                                        playing = true;
                                      }))),
                      ] else if (question != null) ...[
                        if (question.picture != null)
                          PictureBanner(
                              picture: question.picture!,
                              height: 220,
                              borderRadius: BorderRadius.zero),
                        const SizedBox(height: AppSpacing.md),
                        Text(l10n.commonUnverifiedContent,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: AppSpacing.md),
                        Text(question.prompt,
                            style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: AppSpacing.lg),
                        if (!solved)
                          for (final (i, answer) in question.options.indexed)
                            Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md),
                                child: PixelChoice(
                                    key: ValueKey('pixel-answer-$i'),
                                    label: '${i + 1}. $answer',
                                    rejected: wrong.contains(i),
                                    onPressed: wrong.contains(i)
                                        ? null
                                        : () => setState(() {
                                              if (i == question.answerIndex) {
                                                solved = true;
                                              } else {
                                                wrong.add(i);
                                              }
                                            }))),
                        Row(children: [
                          PixelVasily(size: 128, celebrating: solved),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                              child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .outline,
                                          width: 2),
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerLow),
                                  child: Text(solved
                                      ? l10n.pixelCelebration
                                      : wrong.isNotEmpty
                                          ? l10n.pixelRetry
                                          : l10n.pixelClue))),
                        ]),
                        if (solved) ...[
                          Text(question.story,
                              style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: AppSpacing.lg),
                          PixelChoice(
                              label: l10n.pixelRestart,
                              onPressed: () => setState(() {
                                    playing = false;
                                    solved = false;
                                    wrong.clear();
                                  })),
                        ],
                      ] else
                        Text(l10n.storyMissing),
                    ]))));
  }
}

class PixelChoice extends StatelessWidget {
  const PixelChoice(
      {required this.label,
      required this.onPressed,
      this.rejected = false,
      super.key});
  final String label;
  final VoidCallback? onPressed;
  final bool rejected;
  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: const BoxDecoration(boxShadow: [
        BoxShadow(color: PixelPalette.ink, offset: Offset(4, 4))
      ]),
      child: OutlinedButton(
          style: OutlinedButton.styleFrom(
              backgroundColor: rejected
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              disabledForegroundColor:
                  Theme.of(context).colorScheme.onErrorContainer,
              shape: const RoundedRectangleBorder(),
              side: BorderSide(
                  color: rejected
                      ? Theme.of(context).colorScheme.error
                      : PixelPalette.green,
                  width: 2),
              minimumSize: const Size.fromHeight(64),
              padding: const EdgeInsets.all(AppSpacing.md)),
          onPressed: onPressed,
          child: Row(children: [
            if (rejected) ...[
              const Icon(Icons.close),
              const SizedBox(width: AppSpacing.sm)
            ],
            Expanded(
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w800)))
          ])));
}
