import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import 'restoration.dart';
import 'restorer_canvas.dart';

class RestorerEntry extends StatelessWidget {
  const RestorerEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    void open() =>
        showDialog<void>(context: context, builder: (_) => const _Workshop());
    return ListTile(
        key: const ValueKey('restorer'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.brush_outlined),
        title: Text(l.profileRestoreTitle),
        onTap: open,
        trailing: IconButton(
            tooltip: l.storyInfo,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                        title: Text(l.profileRestoreTitle),
                        content: Text(l.profileRestoreIntro),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(dialog),
                              child: Text(l.storyCancel)),
                          FilledButton(
                              onPressed: () {
                                Navigator.pop(dialog);
                                open();
                              },
                              child: Text(l.storyOpen))
                        ]))));
  }
}

class _Workshop extends ConsumerWidget {
  const _Workshop({this.file});
  final String? file;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    final content = ref.watch(bundledContentProvider);
    final pictures = {
      for (final id in restorationFiles)
        if (content.pictureByFile(id, locale) case final picture?) id: picture
    };
    final selected = pictures[file];
    return Dialog.fullscreen(
        child: Scaffold(
            appBar: AppBar(
                leading: BackButton(
                    key: ValueKey(
                        file == null ? 'workshop-close' : 'workshop-back')),
                title: Text(l.profileRestoreTitle,
                    maxLines: 2,
                    style: Theme.of(context).textTheme.titleMedium)),
            body: SafeArea(
                child: SingleChildScrollView(
                    key: ValueKey(ref.watch(progressOwnerProvider)),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: selected != null && file != null
                                ? _Bench(file!, selected)
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                        Text(l.profileRestorePick,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall),
                                        const SizedBox(height: AppSpacing.sm),
                                        Text(l.profileRestoreIntro),
                                        if (pictures.isEmpty)
                                          Text(l.profileRestoreEmpty),
                                        for (final entry in pictures.entries)
                                          _PaintingCard(entry.key, entry.value),
                                        Text(l.commonUnverifiedContent,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall),
                                      ])))))));
  }
}

class _PaintingCard extends ConsumerWidget {
  const _PaintingCard(this.file, this.picture);
  final String file;
  final Picture picture;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final state = ref.watch(restorationProvider(file));
    final index = restorationFiles.indexOf(file);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: AppCard(
            key: ValueKey('canvas-$index'),
            onTap: () => showDialog<void>(
                context: context, builder: (_) => _Workshop(file: file)),
            child: Row(children: [
              Image.asset(picture.asset,
                  width: 76, height: 100, fit: BoxFit.contain),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(picture.caption,
                        style: Theme.of(context).textTheme.titleMedium),
                    PictureCredit(picture: picture),
                    if (state.done)
                      Text(l.profileRestoreDone,
                          key: ValueKey('finished-$index'))
                    else if (state.cleaned.isNotEmpty)
                      Text(l.profileRestoreContinue)
                  ])),
              Icon(state.done ? Icons.check_circle : Icons.chevron_right),
            ])));
  }
}

class _Bench extends ConsumerWidget {
  const _Bench(this.file, this.picture);
  final String file;
  final Picture picture;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppL10n.of(context);
    final state = ref.watch(restorationProvider(file));
    final controller = ref.read(restorationProvider(file).notifier);
    final instruction = [
      l.profileRestoreDust,
      l.profileRestoreTone,
      l.profileRestorePatch,
      l.profileRestoreFinish
    ][state.stage];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const PixelVasily(size: 72, loop: false),
        Expanded(
            child: Text(instruction,
                style: Theme.of(context).textTheme.titleMedium))
      ]),
      Row(children: [
        Expanded(child: Text(l.profileRestoreCopy)),
        Text(state.done ? l.profileRestoreDone : '${state.stage + 1} / 3')
      ]),
      const SizedBox(height: AppSpacing.sm),
      LinearProgressIndicator(
          value: switch (state.stage) {
        0 => state.cleaned.length / dustCount / 3,
        1 => 1 / 3,
        2 => (2 + state.repaired / 3) / 3,
        _ => 1
      }),
      const SizedBox(height: AppSpacing.md),
      RestorerCanvas(file, picture),
      if (state.failed)
        TextButton(
            onPressed: controller.retry,
            child: Text('${l.profileRestoreError} ${l.commonRetry}')),
      const SizedBox(height: AppSpacing.sm),
      Text(picture.caption, textAlign: TextAlign.center),
      PictureCredit(picture: picture),
      Text(l.commonUnverifiedContent,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall),
      if (state.done) ...[
        FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.profileRestoreBack)),
        TextButton(
            key: const ValueKey('replay'),
            onPressed: controller.replay,
            child: Text(l.profileRestoreReplay))
      ]
    ]);
  }
}
