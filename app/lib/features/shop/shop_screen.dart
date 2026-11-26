import '../../design/game_symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../design/theme_switch.dart';
import '../../l10n/app_localizations.dart';
import 'shop_providers.dart';
import '../../core/providers.dart';
import '../expeditions/game_controller.dart';

const String _defaultSkin = 'vasily.default';

String _itemName(AppL10n l10n, String slug) => switch (slug) {
      'vasily.bow' => l10n.shopItemBow,
      'vasily.top_hat' => l10n.shopItemTopHat,
      'vasily.crown' => l10n.shopItemCrown,
      _ => l10n.shopItemDefault,
    };

/// Vasily's wardrobe: spend coins earned in the museum on outfits for him.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final shop = ref.watch(shopProvider);
    final goal = ref.watch(wardrobeGoalProvider);
    final catalogue = ref.watch(adventureCatalogueProvider);
    final goalData = catalogue.items
        .where((entry) => entry['slug'] == goal?.slug)
        .firstOrNull;
    final goalName =
        catalogue.text(goalData?['name'], ref.watch(localeProvider));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/profile')),
        title: Text(l10n.shopTitle),
        actions: const [AppThemeSwitch()],
      ),
      body: shop.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.shopFailed,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(shopProvider),
        ),
        data: (data) => Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    Center(
                        child: CurrencyChip(
                            icon: Icons.monetization_on_rounded,
                            amount: data.coins,
                            label: l10n.commonCoins)),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.expShopHint),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                        child: VasilyAvatar(
                            skin: data.equipped,
                            size: MediaQuery.sizeOf(context).width < 600
                                ? 96
                                : 144)),
                    if (goal != null)
                      Text(goal.price > data.coins
                          ? l10n.shopGoalRemaining(
                              goal.price - data.coins, goalName)
                          : l10n.shopGoalReady),
                    const SizedBox(height: AppSpacing.lg),
                    _ItemTile(
                      item: const ShopItem(
                          slug: _defaultSkin, price: 0, owned: true),
                      equipped: data.equipped == _defaultSkin,
                    ),
                    for (final item in data.items) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _ItemTile(
                          item: item, equipped: data.equipped == item.slug),
                    ],
                  ],
                ))),
      ),
    );
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.item, required this.equipped});

  final ShopItem item;
  final bool equipped;

  Future<void> _act(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final outcome = item.owned
        ? await ref.read(equipItemProvider)(item.slug)
        : await ref.read(buyItemProvider)(item.slug);
    final message = switch (outcome) {
      ShopOutcome.done => null,
      ShopOutcome.notEnoughCoins => l10n.shopNotEnoughCoins,
      ShopOutcome.failed => l10n.shopFailed,
      ShopOutcome.levelRequired => l10n.expUnlocks,
    };
    if (message == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final catalogue = ref.watch(adventureCatalogueProvider);
    final data = catalogue.items
        .where((entry) => entry['slug'] == item.slug)
        .firstOrNull;
    final requiredLevel = data?['level'] as int? ?? 1;
    final level = (ref.watch(profileProvider).valueOrNull?.xp ?? 0) ~/ 100 + 1;
    final name = data == null
        ? _itemName(l10n, item.slug)
        : catalogue.text(data['name'], ref.watch(localeProvider));
    final String label;
    if (equipped) {
      label = l10n.shopEquipped;
    } else if (item.owned) {
      label = l10n.shopEquip;
    } else {
      label = l10n.shopBuy(item.price);
    }
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        VasilyAvatar(skin: item.slug, size: 44),
        const SizedBox(width: AppSpacing.md),
        Expanded(
            child: Text(name, style: Theme.of(context).textTheme.titleLarge))
      ]),
      if (requiredLevel > 1 && !item.owned)
        Text('${l10n.expLevel} $requiredLevel'),
      const SizedBox(height: AppSpacing.md),
      if (item.owned)
        OutlinedButton(
            onPressed: equipped ? null : () => _act(context, ref),
            child: Text(label))
      else
        FilledButton.icon(
            icon: const GameIcon(Icons.monetization_on_rounded),
            onPressed: !item.owned && level < requiredLevel
                ? null
                : () => _act(context, ref),
            label: Text(label)),
    ]));
  }
}
