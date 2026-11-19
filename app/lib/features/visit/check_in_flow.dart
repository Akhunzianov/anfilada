import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';

/// Checks into a hall from any screen: asks the proof-of-presence question for a
/// physical visit, records it through the outbox, and tells the user what happened.
Future<void> checkInWithFeedback(
  BuildContext context,
  WidgetRef ref,
  Hall hall,
  VisitMode mode,
) async {
  final l10n = AppL10n.of(context);
  final messenger = ScaffoldMessenger.of(context);
  String? answer;
  if (mode == VisitMode.physical) {
    answer = await _askCheckinQuestion(context, ref, hall);
    if (answer == null) return;
  }
  final outcome =
      await ref.read(checkInProvider)(hall.slug, mode, answer: answer);
  final message = switch (outcome) {
    CheckInOutcome.synced => l10n.visitCheckedIn,
    CheckInOutcome.pending => l10n.commonOffline,
    CheckInOutcome.rejected => l10n.visitCheckInWrongAnswer,
    CheckInOutcome.storageFailed => l10n.visitSaveFailed,
  };
  // Replace rather than queue: after a wrong answer the retry's result must show at
  // once, not after the old message times out.
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<String?> _askCheckinQuestion(
  BuildContext context,
  WidgetRef ref,
  Hall hall,
) async {
  final prompt =
      await ref.read(apiClientProvider).getCheckinQuestion(hall.slug);
  if (!context.mounted) return null;
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(hall.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(prompt),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: controller, autofocus: true),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(AppL10n.of(context).visitCheckIn),
        ),
      ],
    ),
  );
}
