import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(profileProvider),
        ),
        data: (data) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            GradientHeader(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.gilded,
                      boxShadow: AppShadows.card,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                      ),
                      child: VasilyAvatar(skin: data.equippedSkin, size: 64),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          data.displayName.isEmpty
                              ? l10n.profileNamePrompt
                              : data.displayName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: AppColors.card),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.profileEditName,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => askForDisplayName(context, ref,
                            initial: data.displayName),
                      ),
                    ],
                  ),
                  Text(
                    l10n.profileCompanion,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.goldLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.star_rounded,
                      value: '${data.xp}',
                      label: l10n.commonXp,
                      color: AppColors.palaceGold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StatTile(
                      icon: Icons.monetization_on_outlined,
                      value: '${data.coins}',
                      label: l10n.commonCoins,
                      color: AppColors.palaceGold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StatTile(
                      icon: Icons.meeting_room_outlined,
                      value: '${data.hallsVisited}',
                      label: l10n.profileHallsVisited,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: () => context.push('/shop'),
              icon: const Icon(Icons.checkroom),
              label: Text(l10n.shopTitle),
            ),
            const SizedBox(height: AppSpacing.md),
            const _LanguageCard(),
            if (!kUseStubApi) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => ref.read(signOutProvider)(),
                icon: const Icon(Icons.logout),
                label: Text(l10n.authSignOut),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageCard extends ConsumerWidget {
  const _LanguageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    return AppCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l10n.profileLanguage),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ru', label: Text(l10n.profileLanguageRu)),
              ButtonSegment(value: 'en', label: Text(l10n.profileLanguageEn)),
            ],
            selected: {locale},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                ref.read(setLocaleProvider)(selection.first),
          ),
        ],
      ),
    );
  }
}
