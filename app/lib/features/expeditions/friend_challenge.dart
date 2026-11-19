import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/challenge_link.dart';
import '../../core/providers.dart';
import '../../design/story_widgets.dart';
import '../../design/theme_switch.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/domain/story.dart';
import 'expedition_tasks.dart';
import 'expedition_solution.dart';
import 'game_controller.dart';
import 'vasily_fact.dart';

bool shareableTask(Map<String, Object?>? task) =>
    task != null &&
    task['mode'] == 'home' &&
    (task['requires'] as List<Object?>? ?? []).isEmpty &&
    [
      'inspect',
      'match',
      'evidence',
      'observation',
      'difference',
      'duel',
      'palette'
    ].contains(task['kind']);

class CopyChallengeButton extends ConsumerWidget {
  const CopyChallengeButton({required this.taskId, super.key});
  final String taskId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!shareableTask(ref.watch(adventureCatalogueProvider).task(taskId))) {
      return const SizedBox();
    }
    final l10n = AppL10n.of(context);
    return OutlinedButton.icon(
        key: ValueKey('share-challenge-$taskId'),
        icon: const Icon(Icons.link),
        label: Text(l10n.challengeCopy),
        onPressed: () async {
          final link = challengeLink(
              Uri.base,
              ref
                  .read(adventureCatalogueProvider)
                  .task(taskId)!['challenge_code']! as String);
          if (link == null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l10n.challengeWebOnly)));
            return;
          }
          try {
            await Clipboard.setData(ClipboardData(text: link.toString()));
            if (!context.mounted) return;
            await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                        title: Text(l10n.challengeCopied),
                        content: SingleChildScrollView(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              Text(l10n.challengeCopyInfo),
                              SelectableText(link.toString()),
                              if (['localhost', '127.0.0.1', '::1']
                                  .contains(link.host))
                                Text(l10n.challengeLocalNotice)
                            ])),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(l10n.storyContinue))
                        ]));
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.challengeCopyFailed)));
            }
          }
        });
  }
}

class FriendChallengeScreen extends ConsumerStatefulWidget {
  const FriendChallengeScreen(
      {required this.code, this.quick = false, super.key});
  final String code;
  final bool quick;
  @override
  ConsumerState<FriendChallengeScreen> createState() => _FriendChallengeState();
}

class _FriendChallengeState extends ConsumerState<FriendChallengeScreen> {
  StoryCheckpoint checkpoint = const StoryCheckpoint();
  int run = 0;
  @override
  void didUpdateWidget(FriendChallengeScreen old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code) {
      checkpoint = const StoryCheckpoint();
      run++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context),
        catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider);
    final task = catalogue.tasks
        .where((task) => task['challenge_code'] == widget.code)
        .firstOrNull;
    final valid = shareableTask(task), taskId = task?['id'] as String? ?? '';
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(
                onPressed: () =>
                    context.go(widget.quick ? '/adventures/home' : '/where')),
            title: Text(widget.quick ? l10n.quickTitle : l10n.challengeTitle),
            actions: [
              TextButton(
                  onPressed: () =>
                      ref.read(setLocaleProvider)(locale == 'ru' ? 'en' : 'ru'),
                  child: Text(locale == 'ru'
                      ? l10n.profileLanguageEn
                      : l10n.profileLanguageRu)),
              const AppThemeSwitch()
            ]),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: StoryLayout.readingWidth),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!valid) ...[
                            Text(l10n.challengeUnavailable),
                            FilledButton(
                                onPressed: () => context.go(widget.quick
                                    ? '/adventures/home'
                                    : '/where'),
                                child: Text(l10n.storyChooseLocation))
                          ] else ...[
                            Text(catalogue.text(task!['title'], locale),
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            Text(widget.quick
                                ? l10n.quickInfo
                                : l10n.challengeSoloInfo),
                            const SizedBox(height: AppSpacing.md),
                            if (checkpoint.solved) ...[
                              PixelVasily(
                                  size: 144,
                                  motion: VasilyMotion.celebration,
                                  loop: false,
                                  skin: ref.watch(cachedVasilySkinProvider)),
                              Text(
                                  widget.quick
                                      ? l10n.quickDone
                                      : l10n.challengeDone,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall),
                              ExpeditionSolution(taskId: taskId),
                              VasilyFact(taskId: taskId),
                              FilledButton(
                                  key: const ValueKey('challenge-again'),
                                  onPressed: () => setState(() {
                                        checkpoint = const StoryCheckpoint();
                                        run++;
                                      }),
                                  child: Text(l10n.discoveryPracticeAgain)),
                              CopyChallengeButton(taskId: taskId),
                              TextButton(
                                  onPressed: () => context.go(widget.quick
                                      ? '/adventures/home'
                                      : '/where'),
                                  child: Text(widget.quick
                                      ? l10n.quickReturn
                                      : l10n.challengeExplore)),
                            ] else
                              ExpeditionTask(
                                  key: ValueKey('friend-$taskId-$run'),
                                  taskId: taskId,
                                  checkpoint: checkpoint,
                                  save: (value) async {
                                    if (mounted) {
                                      setState(() => checkpoint = value);
                                    }
                                    return true;
                                  }),
                          ],
                        ])))));
  }
}
