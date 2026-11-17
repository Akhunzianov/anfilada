import '../../core/narration/narration_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import 'game_controller.dart';

final taskFactProvider =
    Provider.family<Map<String, Object?>?, String>((ref, taskId) {
  final catalogue = ref.watch(adventureCatalogueProvider);
  final id = catalogue.task(taskId)?['fact_id'];
  return (catalogue.json['facts'] as List<Object?>? ?? [])
      .cast<Map<String, Object?>>()
      .where((fact) => fact['id'] == id)
      .firstOrNull;
});

/// Optional offline reading: opening a fact never records an outcome or a reward.
class VasilyFact extends ConsumerWidget {
  const VasilyFact({required this.taskId, super.key});
  final String taskId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fact = ref.watch(taskFactProvider(taskId));
    if (fact == null) return const SizedBox();
    final catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: ValueKey('vasily-fact-$taskId'),
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Material(
        color: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
            side: BorderSide(color: colors.primary, width: 2)),
        child: ExpansionTile(
          key: ValueKey('fact-reading-$taskId'),
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          leading: PixelVasily(
              size: 56,
              motion: VasilyMotion.presenting,
              skin: ref.watch(cachedVasilySkinProvider),
              loop: false),
          title: Text(l10n.vasilyFactTitle,
              style: Theme.of(context).textTheme.labelLarge),
          subtitle: Text(catalogue.text(fact['title'], locale),
              style: Theme.of(context).textTheme.titleMedium),
          childrenPadding:
              const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text(catalogue.text(fact['text'], locale),
                      key: ValueKey('fact-text-$taskId'))),
              NarrationButton(text: catalogue.text(fact['text'], locale))
            ]),
            ExpansionTile(
              key: ValueKey('fact-source-$taskId'),
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.vasilyFactSource,
                  style: Theme.of(context).textTheme.bodySmall),
              children: [
                Align(
                    alignment: Alignment.centerLeft,
                    child: Text(catalogue.text(fact['source_title'], locale))),
                SelectableText(fact['source_url']! as String,
                    style: Theme.of(context).textTheme.bodySmall),
                if (fact['verified'] != true)
                  Text(l10n.commonUnverifiedContent,
                      style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
