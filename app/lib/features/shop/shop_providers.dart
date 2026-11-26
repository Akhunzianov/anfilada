import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/outbox.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../expeditions/game_controller.dart';

final shopProvider = FutureProvider<ShopState>(
  (ref) => ref.watch(apiClientProvider).getShop(),
);

final shopPreviewSkinProvider =
    StateProvider.autoDispose<String?>((ref) => null);

enum WardrobeMoment { exploring, purchased, equipped }

final wardrobeMomentProvider = StateProvider.autoDispose<WardrobeMoment>(
    (ref) => WardrobeMoment.exploring);
final wardrobeGoalProvider = Provider.autoDispose<ShopItem?>((ref) {
  final items = ref.watch(shopProvider).valueOrNull?.items ?? <ShopItem>[];
  final preview = ref.watch(shopPreviewSkinProvider);
  if (preview != null) {
    return items
        .where((item) => item.slug == preview && !item.owned)
        .firstOrNull;
  }
  final available = items.where((item) => !item.owned).toList()
    ..sort((a, b) => a.price.compareTo(b.price));
  return available.firstOrNull;
});

enum ShopOutcome { done, notEnoughCoins, levelRequired, failed }

/// The shop is used at home, not inside the museum, so unlike check-ins it talks to the
/// server directly rather than through the outbox.
final buyItemProvider = Provider<Future<ShopOutcome> Function(String)>(
  (ref) => (item) async {
    final owner = ref.read(progressOwnerProvider);
    try {
      final purchased = await ref
          .read(apiClientProvider)
          .buyItem(item, idempotencyKey: Outbox.newIdempotencyKey());
      if (owner == ref.read(progressOwnerProvider)) {
        await ref
            .read(adventureGameProvider.notifier)
            .cacheWallet(purchased.coins);
        ref.read(shopPreviewSkinProvider.notifier).state = item;
        ref.read(wardrobeMomentProvider.notifier).state =
            WardrobeMoment.purchased;
      }
    } on ApiException catch (e) {
      if (e.code == 'level_required') return ShopOutcome.levelRequired;
      return e.code == 'insufficient_coins'
          ? ShopOutcome.notEnoughCoins
          : ShopOutcome.failed;
    }
    ref.invalidate(shopProvider);
    ref.invalidate(profileProvider);
    return ShopOutcome.done;
  },
);

final equipItemProvider = Provider<Future<ShopOutcome> Function(String)>(
  (ref) => (item) async {
    final owner = ref.read(progressOwnerProvider);
    try {
      await ref.read(apiClientProvider).equipItem(item);
      if (owner == ref.read(progressOwnerProvider)) {
        ref.read(shopPreviewSkinProvider.notifier).state = null;
        ref.read(wardrobeMomentProvider.notifier).state =
            WardrobeMoment.equipped;
      }
    } on ApiException {
      return ShopOutcome.failed;
    }
    ref.invalidate(shopProvider);
    ref.invalidate(profileProvider);
    return ShopOutcome.done;
  },
);
