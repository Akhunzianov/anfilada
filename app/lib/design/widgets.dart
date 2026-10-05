import 'package:flutter/material.dart';

import '../core/models.dart';
import 'tokens.dart';

/// Shared widget kit. Every other slice builds screens out of these so that five
/// people who are new to Flutter are not each inventing their own layout.

class AppCard extends StatelessWidget {
  const AppCard({required this.child, this.onTap, this.padding, super.key});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.all,
        boxShadow: AppShadows.card,
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(AppSpacing.md),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A banner in palace green with a gold hairline: screen headers and hero cards.
class GradientHeader extends StatelessWidget {
  const GradientHeader({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppGradients.palace,
        borderRadius: AppRadius.all,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.all,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.all,
              border: Border.all(
                  color: AppColors.palaceGold.withValues(alpha: 0.6)),
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: AppColors.card),
              child: IconTheme.merge(
                data: const IconThemeData(color: AppColors.goldLight),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An icon in a tinted circle, used to lead cards and tiles.
class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    this.color = AppColors.palaceGreen,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// One number with its label, for profile and progress summaries.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.icon,
    required this.value,
    required this.label,
    this.color = AppColors.palaceGreen,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.md),
      child: Column(
        children: [
          IconBadge(icon: icon, color: color, size: 40),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: AppColors.muted),
          ),
        ],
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
        backgroundColor: AppColors.palaceGold.withValues(alpha: 0.18),
        color: AppColors.palaceGold,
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

/// A painting, cropped to fill its box; tap to see it whole, zoomable, with its
/// caption and credit. Every bundled picture is shown with its author and licence.
class PictureBanner extends StatelessWidget {
  const PictureBanner({
    required this.picture,
    this.height = 180,
    this.borderRadius = BorderRadius.zero,
    this.showCaption = true,
    super.key,
  });

  final Picture picture;
  final double height;
  final BorderRadius borderRadius;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Material(
          color: AppColors.ink,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PictureViewer(
                  picture: picture,
                  showCaption: showCaption,
                ),
              ),
            ),
            child: Ink.image(
              image: AssetImage(picture.asset),
              fit: BoxFit.cover,
              child: showCaption
                  ? Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(AppSpacing.md,
                            AppSpacing.lg, AppSpacing.md, AppSpacing.sm),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.ink.withValues(alpha: 0),
                              AppColors.ink.withValues(alpha: 0.75),
                            ],
                          ),
                        ),
                        child: Text(
                          picture.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppColors.card),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen view of one picture.
class PictureViewer extends StatelessWidget {
  const PictureViewer(
      {required this.picture, this.showCaption = true, super.key});

  final Picture picture;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.ink,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.card,
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(child: Image.asset(picture.asset)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                if (showCaption) ...[
                  Text(
                    picture.caption,
                    textAlign: TextAlign.center,
                    style: text.titleMedium?.copyWith(color: AppColors.card),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                PictureCredit(picture: picture, color: AppColors.goldLight),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Author · licence" under a picture.
class PictureCredit extends StatelessWidget {
  const PictureCredit({
    required this.picture,
    this.color = AppColors.muted,
    super.key,
  });

  final Picture picture;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${picture.author} · ${picture.license}',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
    );
  }
}

/// Several pictures, swiped sideways; a single picture is just a banner.
class PictureGallery extends StatelessWidget {
  const PictureGallery({
    required this.pictures,
    this.height = 180,
    super.key,
  });

  final List<Picture> pictures;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (pictures.length == 1) {
      return PictureBanner(picture: pictures.first, height: height);
    }
    return SizedBox(
      height: height,
      child: PageView(
        children: [
          for (final picture in pictures)
            PictureBanner(picture: picture, height: height),
        ],
      ),
    );
  }
}
