import '../../design/game_symbols.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../design/vasily_companion_card.dart';
import '../pixel_trial/pixel_art.dart';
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
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});
  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void preview(String skin) {
    ref.read(shopPreviewSkinProvider.notifier).state = skin;
    ref.read(wardrobeMomentProvider.notifier).state = WardrobeMoment.exploring;
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(0);
    } else {
      scroll.animateTo(0,
          duration: kThemeAnimationDuration, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final shop = ref.watch(shopProvider);

    return Scaffold(
      appBar: AppBar(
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
                  controller: scroll,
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
                    _WardrobeCompanion(
                        data: data,
                        preview: ref.watch(shopPreviewSkinProvider),
                        moment: ref.watch(wardrobeMomentProvider)),
                    const SizedBox(height: AppSpacing.lg),
                    _ItemTile(
                      item: const ShopItem(
                          slug: _defaultSkin, price: 0, owned: true),
                      equipped: data.equipped == _defaultSkin,
                    ),
                    for (final item in data.items) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _ItemTile(
                          item: item,
                          equipped: data.equipped == item.slug,
                          onPreview: () => preview(item.slug)),
                    ],
                  ],
                ))),
      ),
    );
  }
}

class _WardrobeCompanion extends ConsumerWidget {
  const _WardrobeCompanion(
      {required this.data, required this.preview, required this.moment});
  final ShopState data;
  final String? preview;
  final WardrobeMoment moment;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final skin = preview ?? data.equipped;
    final goal = ref.watch(wardrobeGoalProvider);
    final catalogue = ref.watch(adventureCatalogueProvider);
    final name =
        catalogue.items.where((entry) => entry['slug'] == skin).firstOrNull;
    final goalData = catalogue.items
        .where((entry) => entry['slug'] == goal?.slug)
        .firstOrNull;
    final locale = ref.watch(localeProvider);
    return VasilyCompanionCard(
      key: ValueKey('shop-fitting-$skin'),
      title: name == null
          ? l10n.pixelVasily
          : catalogue.text(name['name'], locale),
      message: switch (moment) {
        WardrobeMoment.purchased => l10n.shopVasilyBought,
        WardrobeMoment.equipped => l10n.shopVasilyWearing,
        _ => preview == null ? l10n.shopVasilyWelcome : l10n.shopPreviewNotice,
      },
      skin: skin,
      prominent: true,
      motion: moment == WardrobeMoment.purchased
          ? VasilyMotion.celebration
          : VasilyMotion.presenting,
      child: goal == null
          ? null
          : Text(goal.price > data.coins
              ? l10n.shopGoalRemaining(goal.price - data.coins,
                  catalogue.text(goalData?['name'], locale))
              : l10n.shopGoalReady),
    );
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.item, required this.equipped, this.onPreview});

  final ShopItem item;
  final bool equipped;
  final VoidCallback? onPreview;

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
      if (onPreview != null)
        TextButton.icon(
            key: ValueKey('shop-preview-${item.slug}'),
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined),
            label: Text(l10n.shopPreview)),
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
