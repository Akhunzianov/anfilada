import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/story_widgets.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/application/story_progress.dart';
import 'expedition_plan.dart';
import 'game_controller.dart';
import 'casebook.dart';

class ExpeditionPlannerScreen extends ConsumerStatefulWidget {
  const ExpeditionPlannerScreen({super.key});
  @override
  ConsumerState<ExpeditionPlannerScreen> createState() =>
      _ExpeditionPlannerState();
}

class _ExpeditionPlannerState extends ConsumerState<ExpeditionPlannerScreen> {
  int stage = 0, length = 1;
  String? theme;
  String room = 'entrance';
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider);
    final l10n = AppL10n.of(context);
    return StoryFrame(
      leading: Row(children: [
        BackButton(onPressed: () => context.go('/rest')),
        Expanded(child: Text(l10n.storyYourAdventure))
      ]),
      child: Center(
          child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: StoryLayout.readingWidth),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StoryPaper(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          Row(children: [
                            PixelVasily(
                                motion: stage == 1
                                    ? VasilyMotion.walking
                                    : VasilyMotion.thinking,
                                size: MediaQuery.sizeOf(context).width < 600
                                    ? 80
                                    : 128,
                                skin: ref.watch(cachedVasilySkinProvider)),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                                child: Text(
                                    switch (stage) {
                                      1 => l10n.expChooseRoom,
                                      2 => l10n.expChooseLength,
                                      _ => l10n.expChooseTheme
                                    },
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall)),
                          ]),
                          if (stage == 0) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(l10n.expIntro),
                          ],
                        ])),
                    const SizedBox(height: AppSpacing.lg),
                    if (stage == 0)
                      Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: FilledButton(
                              key: const ValueKey('start-museum-case'),
                              onPressed: () async {
                                await ref
                                    .read(selectMuseumDetourProvider)(null);
                                if (await ref
                                        .read(selectMuseumCaseProvider)(true) &&
                                    context.mounted) {
                                  context.go('/adventures/museum');
                                }
                              },
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.sm),
                                  child: Text(l10n.caseStartMuseum)))),
                    if (stage == 0)
                      for (final route in catalogue.routes)
                        Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            child: OutlinedButton(
                              key: ValueKey('route-${route['id']}'),
                              onPressed: () => setState(() {
                                theme = route['id']! as String;
                                stage = 1;
                              }),
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.md),
                                  child: Row(children: [
                                    Icon(switch (route['id']) {
                                      'people' => Icons.gesture,
                                      'palace' => Icons.auto_awesome,
                                      _ => Icons.search
                                    }),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(
                                              catalogue.text(
                                                  route['title'], locale),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium),
                                          const SizedBox(height: AppSpacing.xs),
                                          Text(
                                              catalogue.text(
                                                  route['hint'], locale),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium),
                                        ])),
                                  ])),
                            )),
                    if (stage == 1) ...[
                      for (final id in ['entrance', ...catalogue.rooms.keys])
                        Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: OutlinedButton(
                              key: ValueKey('room-$id'),
                              onPressed: () => setState(() {
                                room = id;
                                stage = 2;
                              }),
                              child: Text(id == 'entrance'
                                  ? l10n.expEntrance
                                  : '$id · ${catalogue.text((catalogue.rooms[id]! as Map<String, Object?>)['name'], locale)}'),
                            )),
                    ],
                    if (stage == 2) ...[
                      for (final count in [1, 6])
                        Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: OutlinedButton(
                              key: ValueKey('length-$count'),
                              style: OutlinedButton.styleFrom(
                                  backgroundColor: length == count
                                      ? Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                      : null),
                              onPressed: () => setState(() => length = count),
                              child: Text(
                                  count == 1 ? l10n.expShort : l10n.expLong),
                            )),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                          key: const ValueKey('build-expedition'),
                          onPressed: busy
                              ? null
                              : () async {
                                  setState(() => busy = true);
                                  final saved = await ref
                                      .read(expeditionPlanProvider(ref.read(
                                              selectedStoryMuseumProvider))
                                          .notifier)
                                      .create(theme!, room, length);
                                  if (!context.mounted) return;
                                  if (saved) {
                                    context.go('/adventures/museum');
                                  } else {
                                    setState(() => busy = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content:
                                                Text(l10n.storySaveError)));
                                  }
                                },
                          child: Text(l10n.expBuild)),
                    ],
                    if (stage > 0)
                      Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: TextButton(
                              onPressed:
                                  busy ? null : () => setState(() => stage--),
                              child: Text(l10n.expBack))),
                  ]))),
    );
  }
}
