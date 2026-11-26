import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';

class RecoveryScreen extends ConsumerStatefulWidget {
  const RecoveryScreen({super.key});
  @override
  ConsumerState<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends ConsumerState<RecoveryScreen> {
  final email = TextEditingController();
  final code = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? message;
  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool reset) async {
    setState(() => busy = true);
    final l10n = AppL10n.of(context);
    try {
      final client = ref.read(authClientProvider);
      if (reset) {
        await client.resetPassword(code.text, password.text);
      } else {
        await client.forgotPassword(email.text);
      }
      if (mounted) {
        setState(() =>
            message = reset ? l10n.accountResetDone : l10n.accountCodeSent);
      }
    } catch (_) {
      if (mounted) setState(() => message = l10n.accountActionFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
        appBar: AppBar(title: Text(l10n.accountRecovery)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: l10n.authEmail)),
          FilledButton(
              onPressed: busy ? null : () => submit(false),
              child: Text(l10n.accountSendCode)),
          const SizedBox(height: AppSpacing.lg),
          TextField(
              controller: code,
              decoration: InputDecoration(labelText: l10n.accountResetCode)),
          TextField(
              controller: password,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.accountNewPassword)),
          FilledButton(
              onPressed: busy ? null : () => submit(true),
              child: Text(l10n.accountResetPassword)),
          if (busy) const LinearProgressIndicator(),
          if (message case final value?) Text(value),
        ]));
  }
}
