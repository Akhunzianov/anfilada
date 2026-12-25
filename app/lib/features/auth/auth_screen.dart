import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

final _busyProvider = StateProvider.autoDispose<bool>((ref) => false);
final _errorProvider = StateProvider.autoDispose<String?>((ref) => null);

/// Sign in or sign up with email and password. Shown only on server builds.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({this.create = false, super.key});
  final bool create;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late bool signingUp = widget.create;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  String _message(AppL10n l10n, ApiException e) => switch (e.code) {
        'auth_failed' => l10n.authInvalidCredentials,
        'conflict' => l10n.authEmailTaken,
        'offline' => l10n.authServerUnreachable,
        'http_422' => l10n.authCheckFields,
        _ => l10n.authSomethingWrong,
      };

  Future<void> _submit() async {
    final l10n = AppL10n.of(context);
    if (ref.read(_busyProvider)) return;
    ref.read(_errorProvider.notifier).state = null;
    ref.read(_busyProvider.notifier).state = true;
    try {
      if (signingUp) {
        await ref.read(signUpProvider)(_email.text, _password.text, _name.text);
      } else {
        await ref.read(signInProvider)(_email.text, _password.text);
      }
    } on ApiException catch (e) {
      if (mounted) ref.read(_errorProvider.notifier).state = _message(l10n, e);
    } catch (_) {
      if (mounted) {
        ref.read(_errorProvider.notifier).state = l10n.accountActionFailed;
      }
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;

    final busy = ref.watch(_busyProvider);
    final error = ref.watch(_errorProvider);

    return Scaffold(
      appBar:
          AppBar(leading: BackButton(onPressed: () => context.go('/profile'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GradientHeader(
              child: Row(
                children: [
                  const VasilyAvatar(skin: 'vasily.default', size: 56),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.commonAppName,
                            style: text.headlineMedium
                                ?.copyWith(color: AppColors.card)),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          signingUp
                              ? l10n.authVasilySignUp
                              : l10n.authVasilySignIn,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.card,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.authSignIn)),
                ButtonSegment(value: true, label: Text(l10n.authSignUp)),
              ],
              selected: {signingUp},
              showSelectedIcon: false,
              onSelectionChanged:
                  busy ? null : (s) => setState(() => signingUp = s.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton(
                onPressed: () => context.push('/recover'),
                child: Text(l10n.accountRecovery)),
            if (!SessionStore.canPersist) Text(l10n.accountTemporarySession),
            if (signingUp) ...[
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.profileNameHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.authEmail,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.authPassword,
                helperText: signingUp ? l10n.authPasswordHint : null,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(error, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: busy ? null : _submit,
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(signingUp ? l10n.authSignUp : l10n.authSignIn),
            ),
          ],
        ),
      ),
    );
  }
}
