import 'package:flutter/material.dart';
import 'tokens.dart';

/// One glyph and colour for each game resource on every screen.
class GameIcon extends StatelessWidget {
  const GameIcon(this.icon, {this.size = 20, super.key});
  final IconData icon;
  final double size;

  static IconData glyph(IconData icon) {
    if ([Icons.star, Icons.star_outline, Icons.star_rounded].contains(icon)) {
      return Icons.star_rounded;
    }
    if ([Icons.monetization_on, Icons.monetization_on_rounded].contains(icon)) {
      return Icons.monetization_on_rounded;
    }
    if ([
      Icons.emoji_events,
      Icons.workspace_premium,
      Icons.emoji_events_rounded
    ].contains(icon)) {
      return Icons.emoji_events_rounded;
    }
    return icon;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: Icon(glyph(icon), size: size, color: AppColors.palaceGold));
}

class GameStat extends StatelessWidget {
  const GameStat(
      {required this.icon,
      required this.amount,
      required this.label,
      super.key});
  final IconData icon;
  final String amount, label;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        GameIcon(icon),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: Text('$amount $label')),
      ]);
}

class GameReward extends StatelessWidget {
  const GameReward(
      {required this.xp,
      required this.coins,
      required this.xpLabel,
      required this.coinsLabel,
      super.key});
  final int xp, coins;
  final String xpLabel, coinsLabel;
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.xs, children: [
        GameStat(icon: Icons.star_rounded, amount: '+$xp', label: xpLabel),
        GameStat(
            icon: Icons.monetization_on_rounded,
            amount: '+$coins',
            label: coinsLabel),
      ]);
}
