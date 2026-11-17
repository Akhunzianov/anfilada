import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/game_symbols.dart';
import '../../design/companion_interaction.dart';
import '../../design/theme_switch.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import 'game_controller.dart';
import 'room_layout.dart';
import 'notebook.dart';
import 'postcards.dart';

class VasilyRoomScreen extends ConsumerWidget {
  const VasilyRoomScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context),
        locale = ref.watch(localeProvider),
        catalogue = ref.watch(adventureCatalogueProvider);
    final entries = ref.watch(notebookEntriesProvider),
        cards = ref.watch(postcardsProvider);
    final collections = catalogue.completeCollections(entries);
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () => context.go('/profile')),
            title: Text(l10n.roomTitle),
            actions: const [AppThemeSwitch()]),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PixelRoom(
                              child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(l10n.roomWelcome,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall),
                                        const SizedBox(height: AppSpacing.md),
                                        Text(l10n.roomGallery,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge),
                                        const RoomDisplay(),
                                        const SizedBox(height: AppSpacing.lg),
                                        Align(
                                            alignment: Alignment.center,
                                            child: InteractiveVasily(
                                                key: const ValueKey(
                                                    'room-companion'),
                                                label: l10n.pixelVasily,
                                                hint: l10n.pixelVasilyTouchHint,
                                                reactions: [
                                                  l10n.pixelVasilyWave,
                                                  l10n.pixelVasilyPurr,
                                                  l10n.pixelVasilyWink,
                                                ],
                                                size: 220,
                                                skin: ref.watch(
                                                    cachedVasilySkinProvider),
                                                motion:
                                                    VasilyMotion.presenting)),
                                        Text(l10n.roomOutfit,
                                            textAlign: TextAlign.center),
                                        Center(
                                            child: FilledButton.icon(
                                                onPressed: () =>
                                                    context.push('/shop'),
                                                icon:
                                                    const Icon(Icons.checkroom),
                                                label: Text(l10n.shopTitle))),
                                        const SizedBox(height: AppSpacing.lg),
                                      ]))),
                          const SizedBox(height: AppSpacing.lg),
                          Text(l10n.roomShelf,
                              style: Theme.of(context).textTheme.headlineSmall),
                          if (collections.isEmpty) Text(l10n.roomShelfEmpty),
                          for (final group in catalogue.collections.where(
                              (group) => collections.contains(group['id'])))
                            ListTile(
                                leading:
                                    const GameIcon(Icons.emoji_events_rounded),
                                title: Text(
                                    catalogue.text(group['title'], locale))),
                          const Divider(thickness: 3),
                          Text(l10n.postcardLibrary,
                              style: Theme.of(context).textTheme.headlineSmall),
                          if (cards.isEmpty) Text(l10n.postcardEmpty),
                          Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.md,
                              children: [
                                for (final card in cards.reversed)
                                  SizedBox(
                                      width: 160,
                                      child: Material(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHigh,
                                          shape: const RoundedRectangleBorder(
                                              side: BorderSide(
                                                  color: AppColors.palaceGold,
                                                  width: 2)),
                                          child: InkWell(
                                              key: ValueKey(
                                                  'room-postcard-${card['story_id']}'),
                                              onTap: () => showModalBottomSheet<void>(
                                                  context: context,
                                                  isScrollControlled: true,
                                                  showDragHandle: true,
                                                  builder: (context) => SafeArea(
                                                      child: SingleChildScrollView(
                                                          padding: const EdgeInsets.all(
                                                              AppSpacing.md),
                                                          child: VisitPostcard(
                                                              card: card)))),
                                              child: Padding(
                                                  padding: const EdgeInsets.all(
                                                      AppSpacing.md),
                                                  child: Column(children: [
                                                    const GameIcon(
                                                        Icons.mail_outline,
                                                        size: 48),
                                                    Text((card['saved_at']!
                                                            as String)
                                                        .substring(0, 10)),
                                                    Text(l10n.notebookOpen)
                                                  ]))))),
                              ]),
                          const SizedBox(height: AppSpacing.lg),
                        ])))));
  }
}
