import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/widgets.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../expeditions/game_controller.dart';
import '../pixel_trial/pixel_art.dart';
import 'museum_state.dart';
import 'museum_gallery.dart';

class MuseumActivities extends ConsumerWidget {
  const MuseumActivities({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final owner = ref.watch(progressOwnerProvider);
    return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppCard(
            child: Column(children: [
          for (final (icon, title, intro, body) in [
            (
              Icons.account_balance,
              l.profileMuseum,
              l.profileMuseumIntro,
              const MuseumGallery()
            ),
            (
              Icons.book_outlined,
              l.profilePassport,
              l.profilePassportIntro,
              const _Passport()
            ),
            (
              Icons.pets,
              l.profileLabels,
              l.profileLabelsIntro,
              const _Labels()
            ),
          ])
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon),
                title: Text(title),
                trailing: IconButton(
                    icon: const Icon(Icons.info_outline),
                    tooltip:
                        MaterialLocalizations.of(context).moreButtonTooltip,
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                            title: Text(title),
                            content: Text(intro),
                            actions: const [CloseButton()]))),
                onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => _ActivityDialog(title, owner, body))),
        ])));
  }
}

class _ActivityDialog extends ConsumerWidget {
  const _ActivityDialog(this.title, this.owner, this.body);
  final String title, owner;
  final Widget body;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog.fullscreen(
        child: Scaffold(
      appBar: AppBar(
          leading: const BackButton(),
          title: Text(title,
              maxLines: 2, style: Theme.of(context).textTheme.titleMedium)),
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ref.watch(progressOwnerProvider) == owner
              ? body
              : const SizedBox.shrink(),
        )),
      )),
    ));
  }
}

class _Passport extends ConsumerWidget {
  const _Passport();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final stamps = ref.watch(stampsProvider);
    final catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          color: AppColors.palaceGreenDark,
          child: Column(children: [
            const Icon(Icons.account_balance,
                size: 48, color: AppColors.palaceGold),
            const SizedBox(height: AppSpacing.sm),
            Text(
                l.profileStampCount(stamps.length,
                    stamps.fold<int>(0, (n, s) => n + s.tasks.length)),
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: AppColors.goldLight))
          ])),
      const SizedBox(height: AppSpacing.md),
      Text(l.profilePassportIntro),
      const SizedBox(height: AppSpacing.md),
      if (stamps.isEmpty) AppCard(child: Text(l.profileStampEmpty)),
      for (final stamp in stamps)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
                key: ValueKey('stamp-${stamp.number}'),
                child: Row(children: [
                  Transform.rotate(
                      angle: -0.12,
                      child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                  width: 2)),
                          child: const Icon(Icons.pets))),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(l.profileStampRoom(stamp.number),
                            style: Theme.of(context).textTheme.titleLarge),
                        if (catalogue.rooms[stamp.number]
                            case final Map<String, Object?> room)
                          Text(catalogue.text(room['name'], locale)),
                        Text(MaterialLocalizations.of(context)
                            .formatCompactDate(stamp.first)),
                      ]))
                ]))),
    ]);
  }
}

class _Labels extends ConsumerWidget {
  const _Labels();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final round = ref.watch(labelsProvider);
    final controller = ref.read(labelsProvider.notifier);
    if (round.pictures.length < 3) return Text(l.profileEmptyArt);
    if (round.index == round.pictures.length) {
      return Column(children: [
        const PixelVasily(size: 128, celebrating: true, loop: false),
        Text(l.profileFinish, style: Theme.of(context).textTheme.titleLarge),
        Text('${round.score} / ${round.pictures.length}'),
        FilledButton(
            onPressed: () => ref.invalidate(labelsProvider),
            child: Text(l.profileAgain))
      ]);
    }
    final picture = round.pictures[round.index];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.profileLabelsIntro),
      const SizedBox(height: AppSpacing.sm),
      LinearProgressIndicator(value: (round.index + 1) / round.pictures.length),
      const SizedBox(height: AppSpacing.sm),
      Image.asset(picture.asset,
          height: 210, fit: BoxFit.contain, excludeFromSemantics: true),
      Row(children: [
        const PixelVasily(size: 80, loop: false),
        Expanded(child: Text(l.profileGuess(round.guess.caption)))
      ]),
      if (round.answer == null)
        for (final choice in round.choices[round.index])
          OutlinedButton(
              onPressed: () => controller.choose(choice),
              child: Text(choice.caption))
      else ...[
        AppCard(
            child: Column(children: [
          Icon(round.answer == picture ? Icons.check_circle : Icons.search),
          Text(
              round.answer == picture ? l.profileCorrect : l.profileCorrection),
          Text(picture.caption, style: Theme.of(context).textTheme.titleMedium),
          PictureCredit(picture: picture),
          const Divider(),
          Text(l.profileCompare),
          Image.asset(round.guess.asset, height: 128, fit: BoxFit.contain),
          Text(round.guess.caption),
          PictureCredit(picture: round.guess),
        ])),
        FilledButton(
            key: const ValueKey('next-label'),
            onPressed: controller.next,
            child: Text(l.reviewNext)),
      ],
      Text(l.commonUnverifiedContent,
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
