import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';

final leaderboardProvider =
    NotifierProvider<LeaderboardController, AsyncValue<Map<String, Object?>?>>(
        LeaderboardController.new);

class LeaderboardController
    extends Notifier<AsyncValue<Map<String, Object?>?>> {
  String get key =>
      'anfilada.leaderboard.${ref.read(sessionProvider)?.userId ?? 'guest'}';
  @override
  AsyncValue<Map<String, Object?>?> build() {
    ref.watch(signedInUserEpochProvider);
    final saved = ref.watch(preferencesProvider)?.getString(key);
    return AsyncData(
        saved == null ? null : jsonDecode(saved) as Map<String, Object?>);
  }

  Future<void> refresh() async {
    if (state.isLoading) return;
    final api = ref.read(apiClientProvider);
    if (api is! HttpApiClient || ref.read(sessionProvider) == null) return;
    final ownerKey = key;
    final previous = state;
    state = const AsyncLoading();
    try {
      final result = await api.getLeaderboard();
      if (key != ownerKey) return;
      await ref
          .read(preferencesProvider)
          ?.setString(ownerKey, jsonEncode(result));
      state = AsyncData(result);
    } catch (error, stack) {
      if (key == ownerKey) {
        state = AsyncError<Map<String, Object?>?>(error, stack)
            .copyWithPrevious(previous);
      }
    }
  }
}

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final result = ref.watch(leaderboardProvider);
    final data = result.valueOrNull;
    return Scaffold(
        appBar: AppBar(title: Text(l10n.leaderboardTitle)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          Text(l10n.leaderboardInfo),
          TextButton.icon(
              onPressed: result.isLoading
                  ? null
                  : () => ref.read(leaderboardProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.commonRetry)),
          if (result.isLoading) const LinearProgressIndicator(),
          if (result.hasError) Text(l10n.commonOffline),
          if (data == null) Text(l10n.leaderboardEmpty),
          if (data?['own'] case final Map<String, Object?> own)
            ListTile(
                title: Text(l10n.leaderboardOwn),
                subtitle: Text('${own['rank']} · ${own['xp']} XP')),
          for (final row in (data?['entries'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>())
            ListTile(
                leading: Text('${row['rank']}'),
                title: Text(row['display_name'] as String),
                trailing: Text('${row['xp']} XP'),
                selected: row['is_self'] == true),
        ]));
  }
}
