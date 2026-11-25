import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/theme_switch.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'game_controller.dart';
import 'postcards.dart';

final notebookEntriesProvider = Provider((ref) => ref
    .watch(adventureCatalogueProvider)
    .collected(ref
        .watch(adventureGameProvider)
        .events
        .map((event) => event['task_id']! as String)
        .toSet()));

class DiscoveryIllustration extends ConsumerWidget {
  const DiscoveryIllustration(
      {required this.entry, this.height = 128, super.key});
  final Map<String, Object?> entry;
  final double height;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final picture = entry['picture_quest_id'] == null
        ? null
        : ref
            .watch(bundledContentProvider)
            .quest(entry['picture_quest_id']! as String, locale)
            ?.picture;
    if (picture == null) {
      return SizedBox(
          height: height,
          child: Center(
              child: Icon(
                  switch (entry['icon']) {
                    'palace' => Icons.account_balance,
                    'clock' => Icons.access_time,
                    _ => Icons.manage_search
                  },
                  size: 64,
                  color: Theme.of(context).colorScheme.primary)));
    }
    final rect = (entry['rect']! as List<Object?>).cast<num>();
    final ratio = (entry['image_ratio']! as num).toDouble();
    return SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRect(child: LayoutBuilder(builder: (context, box) {
          final width = math.max(box.maxWidth / (rect[2] - rect[0]),
              box.maxHeight * ratio / (rect[3] - rect[1]));
          final extent = width / ratio;
          return OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: width,
              maxWidth: width,
              minHeight: extent,
              maxHeight: extent,
              child: Transform.translate(
                  offset: Offset(
                      box.maxWidth / 2 - (rect[0] + rect[2]) * width / 2,
                      box.maxHeight / 2 - (rect[1] + rect[3]) * extent / 2),
                  child: Image.asset(picture.asset,
                      width: width, height: extent, fit: BoxFit.fill)));
        })));
  }
}

class NotebookCollections extends ConsumerWidget {
  const NotebookCollections({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    final collected = ref.watch(notebookEntriesProvider);
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    bool hasCollected(Map<String, Object?> group) =>
        catalogue.discoveries.any((entry) =>
            entry['collection'] == group['id'] &&
            collected.contains(entry['id']));
    final groups = [
      ...catalogue.collections.where(hasCollected),
      ...catalogue.collections.where((group) => !hasCollected(group)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.notebookIntro),
      Text('${collected.length} / ${catalogue.discoveries.length}',
          style: Theme.of(context).textTheme.headlineSmall),
      if (ref.watch(adventureGameProvider).pending.isNotEmpty)
        Text(l10n.expPending),
      for (final group in groups) ...[
        const SizedBox(height: AppSpacing.lg),
        Text(
            '${catalogue.text(group['title'], locale)} · ${catalogue.discoveries.where((entry) => entry['collection'] == group['id'] && collected.contains(entry['id'])).length} / ${catalogue.discoveries.where((entry) => entry['collection'] == group['id']).length}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(builder: (context, box) {
          final columns = box.maxWidth >= 640
              ? 3
              : box.maxWidth >= 320
                  ? 2
                  : 1;
          final width =
              (box.maxWidth - (columns - 1) * AppSpacing.md) / columns;
          return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final entry in [
                  ...catalogue.discoveries.where((entry) =>
                      entry['collection'] == group['id'] &&
                      collected.contains(entry['id'])),
                  ...catalogue.discoveries.where((entry) =>
                      entry['collection'] == group['id'] &&
                      !collected.contains(entry['id'])),
                ])
                  SizedBox(
                      width: width,
                      child: AppCard(
                          child: InkWell(
                              key: ValueKey('notebook-${entry['id']}'),
                              onTap: !collected.contains(entry['id'])
                                  ? null
                                  : () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      showDragHandle: true,
                                      builder: (context) => SafeArea(
                                          child: SingleChildScrollView(
                                              padding: const EdgeInsets.all(
                                                  AppSpacing.lg),
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    DiscoveryIllustration(
                                                        entry: entry,
                                                        height: 220),
                                                    const SizedBox(
                                                        height: AppSpacing.md),
                                                    Text(
                                                        catalogue.text(
                                                            entry['title'],
                                                            locale),
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .headlineSmall),
                                                    Text(catalogue.text(
                                                        entry['description'],
                                                        locale)),
                                                    FilledButton(
                                                        key: const ValueKey(
                                                            'discovery-open-context'),
                                                        onPressed: () {
                                                          Navigator.pop(
                                                              context);
                                                          context.go(
                                                              '/notebook/${entry['id']}');
                                                        },
                                                        child: Text(l10n
                                                            .discoveryContext)),
                                                    if (entry[
                                                            'picture_quest_id']
                                                        case final String id)
                                                      Text(
                                                          '${ref.read(bundledContentProvider).quest(id, locale)!.picture!.author} · ${ref.read(bundledContentProvider).quest(id, locale)!.picture!.license}',
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .bodySmall),
                                                    Text(
                                                        l10n
                                                            .commonUnverifiedContent,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodySmall),
                                                  ])))),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (collected.contains(entry['id']))
                                      DiscoveryIllustration(entry: entry)
                                    else
                                      const SizedBox(
                                          height: 128,
                                          child: Icon(Icons.lock_outline,
                                              size: 40)),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                        collected.contains(entry['id'])
                                            ? catalogue.text(
                                                entry['title'], locale)
                                            : l10n.notebookLocked,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    Text(
                                        collected.contains(entry['id'])
                                            ? l10n.notebookOpen
                                            : l10n.notebookFindInAdventure,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ])))),
              ]);
        }),
      ],
    ]);
  }
}

class DiscoveryNotebookScreen extends StatelessWidget {
  const DiscoveryNotebookScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
      length: 2,
      initialIndex:
          GoRouterState.of(context).uri.queryParameters['tab'] == 'postcards'
              ? 1
              : 0,
      child: Scaffold(
          appBar: AppBar(
              title: Text(AppL10n.of(context).notebookTitle),
              leading: BackButton(onPressed: () => context.go('/profile')),
              actions: const [AppThemeSwitch()],
              bottom: TabBar(tabs: [
                Tab(text: AppL10n.of(context).notebookTitle),
                Tab(text: AppL10n.of(context).postcardLibrary)
              ])),
          body: TabBarView(children: [
            for (final child in [
              const NotebookCollections(),
              const PostcardLibrary()
            ])
              Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: child))),
          ])));
}
