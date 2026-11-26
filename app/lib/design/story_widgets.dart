import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import 'tokens.dart';
import 'pixel_atmosphere.dart';
import 'theme_switch.dart';
import '../features/pixel_trial/pixel_art.dart';

abstract final class StoryLayout {
  static const double maxWidth = 1240;
  static const double readingWidth = 720;
  static const double breakpoint = 900;
  static const double heroSize = 350;
  static const double mobileHero = 180;
  static const double openingHero = 150;
  static const double gap = 32;
  static const double titleSize = 56;
  static const double mobileTitle = 32;
  static const double compactArtHeight = 260;
  static const double canvasHeight = 280;
  static const double detailWidth = 360;
  static const double roadWidth = 320;
  static const Color night = Color(0xFF182C2B);
  static const Color coral = Color(0xFFFF987C);
  static const Color mint = Color(0xFFBFE5C7);
  static const Color nightText = Color(0xFFF8F5E9);
  static const Color paper = Color(0xFFF2F5F3);
  static const Color sun = Color(0xFFFFD479);
  static const Color peach = Color(0xFFFFDCC6);
  static const Color sage = Color(0xFFDDF1D6);
  static const Color line = Color(0xFFDCE6DF);
  static const Color lime = Color(0xFFDDF58E);
  static const Color blue = Color(0xFFDDEBFF);
  static const Color blueInk = Color(0xFF284E85);
  static const Color orangeInk = Color(0xFF813C25);
  static const Color road = Color(0xFFBDD9B9);
}

class StoryFrame extends StatelessWidget {
  const StoryFrame(
      {required this.child,
      this.leading,
      this.trailing,
      this.backgroundColor,
      this.bottom,
      this.scrollKey,
      super.key});
  final Widget child;
  final Color? backgroundColor;
  final Widget? leading, trailing, bottom;
  final Key? scrollKey;
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: backgroundColor ?? Theme.of(context).colorScheme.surface,
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (bottom != null) bottom!,
      ]),
      body: Stack(children: [
        const Positioned.fill(child: PixelAtmosphere()),
        SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
              child: Row(children: [
                Expanded(
                    child: leading ??
                        Text(AppL10n.of(context).commonAppName,
                            style: Theme.of(context).textTheme.titleLarge)),
                if (trailing != null)
                  Flexible(
                      child: Align(
                          alignment: Alignment.centerRight, child: trailing!)),
                const AppThemeSwitch(),
              ])),
          Expanded(
              child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                      key: scrollKey,
                      child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minHeight: constraints.maxHeight),
                          child: Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                      maxWidth: StoryLayout.maxWidth),
                                  child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          AppSpacing.page(context),
                                          AppSpacing.sm,
                                          AppSpacing.page(context),
                                          AppSpacing.page(context)),
                                      child: child))))))),
        ])),
      ]));
}

class StoryColumns extends StatelessWidget {
  const StoryColumns(
      {required this.introduction, required this.activity, super.key});
  final Widget introduction, activity;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < StoryLayout.breakpoint) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                introduction,
                const SizedBox(height: AppSpacing.lg),
                activity
              ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: introduction),
          const SizedBox(width: StoryLayout.gap),
          Expanded(flex: 6, child: activity)
        ]);
      });
}

class StoryPlayLayout extends StatelessWidget {
  const StoryPlayLayout(
      {required this.road, required this.activity, super.key});
  final Widget road, activity;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < StoryLayout.breakpoint) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                road,
                const SizedBox(height: AppSpacing.lg),
                activity
              ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: StoryLayout.roadWidth, child: road),
          const SizedBox(width: StoryLayout.gap),
          Expanded(child: activity)
        ]);
      });
}

class StoryVasily extends StatelessWidget {
  const StoryVasily(
      {this.size = StoryLayout.heroSize,
      this.skin = 'vasily.default',
      this.celebrating = false,
      this.animate = false,
      super.key});
  final double size;
  final String skin;
  final bool celebrating, animate;
  @override
  Widget build(BuildContext context) {
    return PixelVasily(
        size: size, skin: skin, celebrating: celebrating, animate: animate);
  }
}

class StoryPaper extends StatelessWidget {
  const StoryPaper({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
          borderRadius: AppRadius.all,
          side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant, width: 2)),
      child: Padding(
          padding: EdgeInsets.all(AppSpacing.page(context)), child: child));
}

class StoryPrimary extends StatelessWidget {
  const StoryPrimary({required this.label, required this.onPressed, super.key});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
      style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 16,
              fontWeight: FontWeight.w800)),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center));
}

class StoryBadge extends StatelessWidget {
  const StoryBadge(
      {required this.label, this.icon, this.dark = false, super.key});
  final String label;
  final IconData? icon;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: AppSpacing.sm)
        ],
        Flexible(
            child: Text(label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface))),
      ]));
}

class VasilyStage extends StatelessWidget {
  const VasilyStage(
      {required this.size,
      this.skin = 'vasily.default',
      this.animate = false,
      super.key});
  final double size;
  final String skin;
  final bool animate;
  @override
  Widget build(BuildContext context) => PixelRoom(
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(
              child: PixelVasily(
                  size: size,
                  skin: skin,
                  animate: animate,
                  motion: skin == 'vasily.default'
                      ? VasilyMotion.idle
                      : VasilyMotion.presenting))));
}
