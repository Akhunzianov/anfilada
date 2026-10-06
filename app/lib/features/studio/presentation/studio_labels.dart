import '../../../l10n/app_localizations.dart';
import '../domain/studio_document.dart';

String studioObjectLabel(AppL10n l10n, StudioKind kind) => switch (kind) {
      StudioKind.vase => l10n.activityStudioVase,
      StudioKind.pear => l10n.activityStudioPear,
      StudioKind.apple => l10n.activityStudioApple,
      StudioKind.lemon => l10n.activityStudioLemon,
      StudioKind.goblet => l10n.activityStudioGoblet,
      StudioKind.bowl => l10n.activityStudioBowl,
      StudioKind.book => l10n.activityStudioBook,
      StudioKind.candle => l10n.activityStudioCandle,
      StudioKind.flowers => l10n.activityStudioFlowers,
      StudioKind.shell => l10n.activityStudioShell,
    };

String studioGoalLabel(AppL10n l10n, String goal) => switch (goal) {
      'three' => l10n.activityStudioGoalThree,
      'light' => l10n.activityStudioGoalLight,
      'palette' => l10n.activityStudioGoalPalette,
      'scale' => l10n.activityStudioGoalScale,
      'brush' => l10n.activityStudioGoalBrush,
      'flowers' => l10n.activityStudioGoalFlowers,
      _ => l10n.activityStudioGoalRepeat,
    };
