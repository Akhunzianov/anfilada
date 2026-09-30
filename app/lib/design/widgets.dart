import 'package:flutter/material.dart';

import 'tokens.dart';

/// Shared widget kit. Every other slice builds screens out of these so that five
/// people who are new to Flutter are not each inventing their own layout.

class AppCard extends StatelessWidget {
  const AppCard({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: InkWell(
        borderRadius: AppRadius.all,
        onTap: onTap,
        child:
            Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
      ),
    );
  }
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({required this.value, super.key});

  /// 0.0–1.0.
  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.xs),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: AppSpacing.sm,
        backgroundColor: AppColors.palaceGreen.withValues(alpha: 0.12),
      ),
    );
  }
}

class CurrencyChip extends StatelessWidget {
  const CurrencyChip(
      {required this.icon,
      required this.amount,
      required this.label,
      super.key});

  final IconData icon;
  final int amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$amount $label',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.palaceGold),
          const SizedBox(width: AppSpacing.xs),
          Text('$amount', style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}

/// Shown when a screen has nothing to display. Never leave a bare error string on
/// screen: the app is the graded demo.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState(
      {required this.message, this.onRetry, this.retryLabel, super.key});

  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🐈', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppSpacing.md),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                  onPressed: onRetry, child: Text(retryLabel ?? 'Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Banner for content that has not been fact-checked yet. Visible in debug builds so
/// nobody demos unverified material by accident.
class UnverifiedContentBanner extends StatelessWidget {
  const UnverifiedContentBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      color: AppColors.danger.withValues(alpha: 0.1),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              size: 18, color: AppColors.danger),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child: Text(message,
                  style: const TextStyle(color: AppColors.danger))),
        ],
      ),
    );
  }
}

/// Vasily, wearing whatever outfit is equipped. Emoji until the illustration set lands;
/// the equipped skin slug is what selects the look either way.
class VasilyAvatar extends StatelessWidget {
  const VasilyAvatar({required this.skin, required this.size, super.key});

  final String skin;
  final double size;

  static const Map<String, String> outfits = {
    'vasily.bow': '🎀',
    'vasily.top_hat': '🎩',
    'vasily.crown': '👑',
  };

  @override
  Widget build(BuildContext context) {
    final outfit = outfits[skin];
    return SizedBox(
      width: size * 1.3,
      height: size * 1.5,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Text('🐈', style: TextStyle(fontSize: size)),
          if (outfit != null)
            Positioned(
              top: 0,
              child: Text(outfit, style: TextStyle(fontSize: size * 0.5)),
            ),
        ],
      ),
    );
  }
}
