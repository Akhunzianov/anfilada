import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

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
            // Vasily, the mascot. Replaced by a real illustration set in Sprint 2, at
            // which point the equipped skin selects the asset.
            Center(
              child: Column(
                children: [
                  const Text('🐈', style: TextStyle(fontSize: 72)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(data.displayName,
                      style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CurrencyChip(
                    icon: Icons.star,
                    amount: data.xp,
                    label: l10n.commonXp,
                  ),
                  CurrencyChip(
                    icon: Icons.monetization_on,
                    amount: data.coins,
                    label: l10n.commonCoins,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.profileHallsVisited),
                  Text(
                    '${data.hallsVisited}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
