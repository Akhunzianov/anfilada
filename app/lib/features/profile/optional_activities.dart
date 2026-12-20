import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../l10n/app_localizations.dart';
import 'restorer_workshop.dart';

class OptionalActivities extends StatelessWidget {
  const OptionalActivities({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final entries = [
      (
        l10n.homeHermitage,
        l10n.storyOptionalMuseum,
        '/hermitage',
        Icons.museum_outlined
      ),
      (
        l10n.activityMissions,
        l10n.storyOptionalMissions,
        '/missions',
        Icons.search
      ),
      (
        l10n.activityStudioTitle,
        l10n.storyOptionalStudio,
        '/studio',
        Icons.palette_outlined
      ),
      (
        l10n.battlesTitle,
        l10n.storyOptionalBattles,
        '/battles',
        Icons.sports_kabaddi
      ),
      if (!const bool.fromEnvironment('ANFILADA_PREVIEW'))
        (
          l10n.territoryPanoramaTitle,
          l10n.storyOptionalPanorama,
          '/battles/territory/panorama',
          Icons.panorama_outlined
        ),
      (
        l10n.leaderboardTitle,
        l10n.leaderboardInfo,
        '/leaderboard',
        Icons.leaderboard_outlined
      ),
    ];
    return ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(l10n.storyMore),
        subtitle: Text(l10n.storyMoreHint),
        children: [
          for (final entry in entries)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(entry.$4),
                title: Text(entry.$1),
                onTap: () => context.push(entry.$3),
                trailing: IconButton(
                    tooltip: l10n.storyInfo,
                    icon: const Icon(Icons.info_outline),
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                                title: Text(entry.$1),
                                content: Text(entry.$2),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text(l10n.storyCancel)),
                                  FilledButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        context.push(entry.$3);
                                      },
                                      child: Text(l10n.storyOpen)),
                                ])))),
          const RestorerEntry(),
        ]);
  }
}
