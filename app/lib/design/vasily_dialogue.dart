import 'package:material_ui/material_ui.dart';
import '../features/pixel_trial/pixel_art.dart';
import '../l10n/app_localizations.dart';
import 'tokens.dart';

enum VasilyChoice { proceed, stay }

Future<VasilyChoice?> showVasilyDialogue(
  BuildContext context, {
  required String id,
  required String title,
  required String message,
  required String primary,
  String? secondary,
  String skin = 'vasily.default',
  bool celebrating = false,
  VasilyMotion motion = VasilyMotion.idle,
}) =>
    showGeneralDialog<VasilyChoice>(
        context: context,
        barrierDismissible: true,
        barrierLabel: AppL10n.of(context).storyStay,
        barrierColor: Colors.black.withValues(alpha: .65),
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        transitionBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
                opacity: animation,
                child: SlideTransition(
                    position:
                        Tween(begin: const Offset(0, .18), end: Offset.zero)
                            .animate(CurvedAnimation(
                                parent: animation, curve: Curves.easeOutCubic)),
                    child: child)),
        pageBuilder: (context, animation, secondaryAnimation) => SafeArea(
            child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: 760,
                            maxHeight: MediaQuery.sizeOf(context).height * .88),
                        child: Material(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                                side: BorderSide(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    width: 3)),
                            child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        PixelVasily(
                                            size: MediaQuery.sizeOf(context)
                                                            .width <
                                                        350 ||
                                                    MediaQuery.textScalerOf(
                                                                context)
                                                            .scale(1) >
                                                        1.3
                                                ? 64
                                                : 160,
                                            skin: skin,
                                            motion: motion,
                                            loop: false,
                                            celebrating: celebrating),
                                        const SizedBox(width: AppSpacing.md),
                                        Expanded(
                                            child: Text(title,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge)),
                                        IconButton(
                                            key: ValueKey('vasily-$id-close'),
                                            tooltip:
                                                AppL10n.of(context).storyStay,
                                            onPressed: () => Navigator.pop(
                                                context, VasilyChoice.stay),
                                            icon: const Icon(Icons.close)),
                                      ]),
                                  Flexible(
                                      child: SingleChildScrollView(
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: AppSpacing.md),
                                              child: Text(message,
                                                  key: ValueKey(
                                                      'vasily-$id-message'),
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyLarge)))),
                                  const SizedBox(height: AppSpacing.sm),
                                  FilledButton(
                                      key: ValueKey('vasily-$id-proceed'),
                                      onPressed: () => Navigator.pop(
                                          context, VasilyChoice.proceed),
                                      child: Text(primary,
                                          textAlign: TextAlign.center)),
                                  if (secondary != null) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    OutlinedButton(
                                        key: ValueKey('vasily-$id-stay'),
                                        onPressed: () => Navigator.pop(
                                            context, VasilyChoice.stay),
                                        child: Text(secondary,
                                            textAlign: TextAlign.center)),
                                  ],
                                ]))))))));
