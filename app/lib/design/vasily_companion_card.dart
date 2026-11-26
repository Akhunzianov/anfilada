import 'package:flutter/material.dart';

import '../features/pixel_trial/pixel_art.dart';
import 'tokens.dart';

abstract final class CompanionLayout {
  static const double portrait = 80;
  static const double hero = 160;
  static const double breakpoint = 520;
}

class VasilyCompanionCard extends StatelessWidget {
  const VasilyCompanionCard(
      {required this.title,
      required this.message,
      this.skin = 'vasily.default',
      this.motion = VasilyMotion.thinking,
      this.prominent = false,
      this.child,
      super.key});
  final String title, message, skin;
  final VasilyMotion motion;
  final bool prominent;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final portrait = PixelVasily(
        size: prominent ? CompanionLayout.hero : CompanionLayout.portrait,
        skin: skin,
        motion: motion,
        loop: false);
    final words =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title,
          style: theme.textTheme.titleLarge
              ?.copyWith(color: theme.colorScheme.primary)),
      const SizedBox(height: AppSpacing.sm),
      Text(message, style: theme.textTheme.bodyLarge),
      if (child != null) ...[const SizedBox(height: AppSpacing.md), child!],
    ]);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          border: Border.all(color: theme.colorScheme.primary, width: 2)),
      child: DefaultTextStyle.merge(
          style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
          child: LayoutBuilder(builder: (context, constraints) {
            if (prominent &&
                constraints.maxWidth < CompanionLayout.breakpoint) {
              return Column(children: [
                portrait,
                const SizedBox(height: AppSpacing.sm),
                words
              ]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              portrait,
              const SizedBox(width: AppSpacing.md),
              Expanded(child: words),
            ]);
          })),
    );
  }
}
