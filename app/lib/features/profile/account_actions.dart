import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/guest_transfer.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/widgets.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../story/application/story_progress.dart';
import '../expeditions/game_controller.dart';

class AccountActions extends ConsumerWidget {
  const AccountActions({super.key});

  Future<void> run(BuildContext context, Future<void> Function() action) async {
    final l10n = AppL10n.of(context);
    try {
      await action();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.accountActionFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Column(spacing: AppSpacing.sm, children: [
      OutlinedButton.icon(
          onPressed: () => run(context, ref.read(signOutProvider)),
          icon: const Icon(Icons.logout),
          label: Text(l10n.authSignOut)),
      TextButton(
          onPressed: () => run(context, ref.read(signOutAllProvider)),
          child: Text(l10n.accountLogoutAll)),
      if (!(ref
              .watch(preferencesProvider)
              ?.containsKey('anfilada.slotPlayer.guest') ??
          false))
        TextButton(
            onPressed: () => run(context, () async {
                  final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                              title: Text(l10n.accountImportGuest),
                              content: Text(l10n.accountImportInfo),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: Text(l10n.storyCancel)),
                                FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: Text(l10n.accountImportGuest)),
                              ]));
                  if (confirmed != true) return;
                  final prefs = ref.read(preferencesProvider);
                  final owner = ref.read(sessionProvider)?.userId;
                  if (prefs == null || owner == null) return;
                  await transferGuestProgress(prefs, owner);
                  ref.invalidate(progressJournalProvider);
                  ref.invalidate(storyProgressStoreProvider);
                  ref.invalidate(storyProgressProvider);
                  ref.invalidate(adventureGameProvider);
                  ref.invalidate(outboxProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.accountImported)));
                  }
                }),
            child: Text(l10n.accountImportGuest)),
    ]);
  }
}

class SyncIssuesCard extends ConsumerWidget {
  const SyncIssuesCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    ref.watch(progressRevisionProvider);
    final owner = ref.watch(progressOwnerProvider);
    final prefs = ref.watch(preferencesProvider);
    final events = [
      ...ref.watch(progressJournalProvider).rejected,
      for (final key in [
        'anfilada.guest.unsynced.$owner',
        'anfilada.outbox.$owner.rejected',
        'anfilada.adventure.rejected.$owner'
      ])
        ...(jsonDecode(prefs?.getString(key) ?? '[]') as List<Object?>)
            .cast<Map<String, Object?>>(),
    ];
    if (events.isEmpty) return const SizedBox.shrink();
    return AppCard(
        child: ExpansionTile(
            title: Text(l10n.syncIssuesTitle),
            subtitle: Text(l10n.syncIssuesInfo),
            children: [
          for (final event in events)
            ListTile(
                title: Text(
                    '${event['target'] ?? event['task_id'] ?? event['hall_slug'] ?? event['quest_id'] ?? ''}')),
        ]));
  }
}
