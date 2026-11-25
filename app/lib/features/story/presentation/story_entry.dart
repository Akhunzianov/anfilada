import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/story_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/story.dart';
import '../application/story_progress.dart';
import '../../expeditions/expedition_plan.dart';
import '../../expeditions/game_controller.dart';
import '../../expeditions/casebook.dart';
import '../../pixel_trial/pixel_art.dart';

class LocationChoiceScreen extends ConsumerWidget {
  const LocationChoiceScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    return StoryFrame(
        trailing: TextButton(
            onPressed: () =>
                ref.read(setLocaleProvider)(locale == 'ru' ? 'en' : 'ru'),
            child: Text(locale == 'ru'
                ? l10n.profileLanguageEn
                : l10n.profileLanguageRu)),
        child: const PlayLocationChoices());
  }
}

class PlayLocationChoices extends StatelessWidget {
  const PlayLocationChoices({this.compact = false, super.key});
  final bool compact;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final museum =
            _LocationChoice(location: StoryLocation.museum, compact: compact);
        final home =
            _LocationChoice(location: StoryLocation.home, compact: compact);
        if (compact || constraints.maxWidth < 700) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                museum,
                const SizedBox(height: AppSpacing.lg),
                home,
              ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: museum),
          const SizedBox(width: AppSpacing.xl),
          Expanded(child: home),
        ]);
      });
}

class _LocationChoice extends ConsumerWidget {
  const _LocationChoice({required this.location, this.compact = false});
  final StoryLocation location;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final museum = location == StoryLocation.museum;
    return Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            borderRadius: AppRadius.all,
            side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            key: ValueKey('story-location-${location.name}'),
            onTap: () async {
              final saved = await ref.read(selectStoryProvider)(location);
              if (!context.mounted) return;
              if (saved) {
                context.go(location == StoryLocation.museum &&
                        ref.read(expeditionsEnabledProvider) &&
                        ref.read(adventureCatalogueProvider).tasks.isNotEmpty &&
                        ref.read(expeditionPlanProvider(
                                ref.read(selectedStoryMuseumProvider))) ==
                            null &&
                        ref.read(museumCaseProvider) == null &&
                        ref.read(museumDetourProvider) == null
                    ? '/museum-plan'
                    : '/adventures/${location.name}');
              } else {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(l10n.storySaveError)));
              }
            },
            child: Padding(
                padding: EdgeInsets.all(AppSpacing.page(context)),
                child: compact
                    ? Row(children: [
                        PixelPlace(
                            museum: museum,
                            size: MediaQuery.sizeOf(context).width < 600
                                ? 64
                                : 80),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(museum ? l10n.storyMuseum : l10n.storyHome,
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: AppSpacing.sm),
                              Text(museum
                                  ? l10n.storyMuseumHint
                                  : l10n.storyHomeHint),
                            ])),
                      ])
                    : Column(children: [
                        PixelPlace(
                            museum: museum,
                            size: MediaQuery.sizeOf(context).width < 600
                                ? 112
                                : 164),
                        const SizedBox(height: AppSpacing.sm),
                        Text(museum ? l10n.storyMuseum : l10n.storyHome,
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center),
                        const SizedBox(height: AppSpacing.sm),
                        Text(museum ? l10n.storyMuseumHint : l10n.storyHomeHint,
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center),
                      ]))));
  }
}
