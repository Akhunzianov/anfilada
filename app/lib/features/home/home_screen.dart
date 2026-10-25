import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../profile/name_dialog.dart';
import '../missions/mission_screen.dart';
import '../studio/presentation/studio_screen.dart';
import '../battles/territory/territory_screen.dart';

/// Main menu. One card per place. Today only the Hermitage; when more museums exist this
/// becomes a map rather than a longer list. See the product notes in AGENTS.md.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Greeting(),
              const SizedBox(height: AppSpacing.lg),
              SectionTitle(title: l10n.homeWhereTo),
              const _HermitageCard(),
              const SizedBox(height: AppSpacing.lg),
              SectionTitle(
                  title: l10n.homeGamesTitle, subtitle: l10n.homeGamesHint),
              const MissionEntry(),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              const StudioEntry(),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              const TerritoryEntry(),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Text(
                  l10n.homeMorePlacesSoon,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final name = profile?.displayName ?? '';
    final asksName = profile != null && name.isEmpty;
    return VasilySays(
      title: l10n.commonAppName,
      skin: profile?.equippedSkin ?? 'vasily.default',
      message: name.isEmpty
          ? l10n.homeVasilyAsksName
          : l10n.homeVasilyGreeting(name),
      actionLabel: asksName ? l10n.homeIntroduceYourself : null,
      onAction: asksName ? () => askForDisplayName(context, ref) : null,
    );
  }
}

class _HermitageCard extends ConsumerWidget {
  const _HermitageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final courses = ref.watch(coursesViewProvider).valueOrNull ?? const [];
    final cover = courses.isEmpty ? null : courses.first.cover;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/hermitage'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: cover == null ? 112 : 180,
            decoration: BoxDecoration(
              gradient: AppGradients.gilded,
              image: cover == null
                  ? null
                  : DecorationImage(
                      image: AssetImage(cover.asset),
                      fit: BoxFit.cover,
                    ),
            ),
            child: Stack(
              children: [
                if (cover == null)
                  Positioned(
                    right: -AppSpacing.md,
                    bottom: -AppSpacing.lg,
                    child: Icon(
                      Icons.account_balance,
                      size: 140,
                      color: AppColors.card.withValues(alpha: 0.35),
                    ),
                  ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.ink.withValues(alpha: 0),
                          AppColors.ink
                              .withValues(alpha: cover == null ? 0 : 0.6),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Text(
                    l10n.homeHermitage,
                    style: text.headlineSmall?.copyWith(
                        color: cover == null ? AppColors.ink : AppColors.card),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.homeHermitageSubtitle,
                    style: text.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                ),
                const Icon(Icons.arrow_forward, color: AppColors.palaceGreen),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
