import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

/// Asks the user what to call them and saves it. The mascot is Vasily; the user is
/// whoever they say they are.
Future<void> askForDisplayName(
  BuildContext context,
  WidgetRef ref, {
  String initial = '',
}) async {
  final l10n = AppL10n.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final controller = TextEditingController(text: initial);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.profileNamePrompt),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 32,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: l10n.profileNameHint),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(l10n.profileNameSave),
        ),
      ],
    ),
  );
  if (name == null || name.trim().isEmpty) return;
  final saved = await ref.read(setDisplayNameProvider)(name);
  if (!saved) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.profileNameFailed)));
  }
}
