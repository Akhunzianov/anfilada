import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/application/story_progress.dart';
import '../story/domain/story.dart';

final caseLeadProvider = StateProvider.family<String, String>((ref, id) {
  final owner = ref.watch(progressOwnerProvider);
  return ref
          .watch(preferencesProvider)
          ?.getString('anfilada.case.lead.$owner.$id') ??
      'people';
});
final chooseCaseLeadProvider =
    Provider((ref) => (StoryLocation location, String lead) async {
          if (!['people', 'objects'].contains(lead)) return false;
          final story = ref.read(storyAdventureProvider(location)).valueOrNull;
          if (story?.caseId == null ||
              ref.read(storyProgressProvider(location)).step != 0) {
            return false;
          }
          final id = story!.id,
              owner = ref.read(progressOwnerProvider),
              prefs = ref.read(preferencesProvider);
          if (prefs != null &&
              !await prefs.setString('anfilada.case.lead.$owner.$id', lead)) {
            return false;
          }
          if (owner != ref.read(progressOwnerProvider)) return false;
          ref.read(caseLeadProvider(id).notifier).state = lead;
          return true;
        });
Future<String?> showCaseLeadChoice(BuildContext context,
    {required String intro, required String skin}) {
  final l10n = AppL10n.of(context);
  return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      PixelVasily(
                          size: 96,
                          skin: skin,
                          motion: VasilyMotion.inspecting,
                          loop: false),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                          child: Text(l10n.caseChooseLead,
                              style: Theme.of(context).textTheme.headlineSmall))
                    ]),
                    Text(intro),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.caseLeadNotice),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                        key: const ValueKey('vasily-intro-proceed'),
                        onPressed: () => Navigator.pop(context, 'people'),
                        child: Text(l10n.caseLeadPeople)),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                        key: const ValueKey('case-lead-objects'),
                        onPressed: () => Navigator.pop(context, 'objects'),
                        child: Text(l10n.caseLeadObjects)),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                        key: const ValueKey('vasily-intro-close'),
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.pixelStayOnMap)),
                  ]))));
}
