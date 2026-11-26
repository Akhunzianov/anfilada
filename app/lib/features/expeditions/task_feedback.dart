import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/vasily_companion_card.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import 'game_controller.dart';

/// Help is optional and never writes a completion or deducts a reward.
class ProgressiveHint extends ConsumerStatefulWidget {
  const ProgressiveHint(
      {required this.id,
      required this.hint,
      this.wrong = false,
      this.feedback = '',
      this.steps = const [],
      super.key});
  final String id, hint, feedback;
  final List<String> steps;
  final bool wrong;
  @override
  ConsumerState<ProgressiveHint> createState() => _ProgressiveHintState();
}

class _ProgressiveHintState extends ConsumerState<ProgressiveHint> {
  int level = 0;
  @override
  void didUpdateWidget(covariant ProgressiveHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) level = 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final visible = widget.wrong && level == 0 ? 1 : level;
    final hints = [widget.hint, ...widget.steps];
    final maximum = hints.length + 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (visible > 0)
        Semantics(
            liveRegion: true,
            child: VasilyCompanionCard(
                key: ValueKey('vasily-coach-${widget.id}'),
                title: visible > 2 ? l10n.coachVerify : l10n.coachThink,
                skin: ref.watch(cachedVasilySkinProvider),
                motion: visible > 1
                    ? VasilyMotion.inspecting
                    : VasilyMotion.thinking,
                message: visible == 1
                    ? (widget.feedback.isEmpty
                        ? l10n.feedbackGentleHint
                        : widget.feedback)
                    : hints[visible - 2])),
      if (visible >= 2 && widget.wrong && widget.feedback.isNotEmpty)
        Semantics(liveRegion: true, child: Text(widget.feedback)),
      if (visible < maximum)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                key: ValueKey('hint-next-${widget.id}'),
                onPressed: () => setState(() => level = visible + 1),
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(visible > 1
                    ? l10n.coachNext
                    : visible == 0
                        ? l10n.feedbackHint
                        : l10n.feedbackCloserHint))),
      if (visible >= maximum)
        Text(l10n.feedbackNoPenalty,
            style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

class TaskDebrief extends ConsumerWidget {
  const TaskDebrief(
      {required this.taskId, this.showReaction = true, super.key});
  final String taskId;
  final bool showReaction;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider);
    final task = catalogue.task(taskId);
    if (task == null) return const SizedBox();
    final reaction = catalogue.text(task['reaction'], locale);
    final explanations = [
      for (final question in (task['questions'] as List<Object?>? ?? [])
          .cast<Map<String, Object?>>())
        if (catalogue.text(question['explanation'], locale).isNotEmpty)
          catalogue.text(question['explanation'], locale)
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (showReaction && reaction.isNotEmpty)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PixelVasily(
              size: 80,
              motion: task['kind'] == 'deduction'
                  ? VasilyMotion.presenting
                  : VasilyMotion.inspecting,
              loop: false,
              skin: ref.watch(cachedVasilySkinProvider)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child: Text(reaction,
                  style: Theme.of(context).textTheme.titleMedium))
        ]),
      for (final question in (task['questions'] as List<Object?>? ?? [])
          .cast<Map<String, Object?>>())
        if (question['theory'] != null)
          VasilyTheory(question: question, corrected: true),
      if (explanations.isNotEmpty) ...[
        Text(AppL10n.of(context).feedbackWhy,
            style: Theme.of(context).textTheme.titleMedium),
        for (final explanation in explanations)
          Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(explanation)),
      ],
    ]);
  }
}

/// A deliberately labelled hypothesis, never a second authoritative museum fact.
/// Corrected notes derive from the same sourced explanation as answer validation.
class VasilyTheory extends ConsumerWidget {
  const VasilyTheory(
      {required this.question,
      this.corrected = false,
      this.wrong = false,
      super.key});
  final Map<String, Object?> question;
  final bool corrected, wrong;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    final claim = catalogue.text(question['theory'], locale);
    if (claim.isEmpty) return const SizedBox();
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PixelVasily(
              size: 64,
              motion:
                  corrected ? VasilyMotion.presenting : VasilyMotion.thinking,
              loop: false,
              skin: ref.watch(cachedVasilySkinProvider)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(corrected ? l10n.theoryCorrected : l10n.theoryGuess,
                    style: Theme.of(context).textTheme.titleMedium),
                Text(claim,
                    style: TextStyle(
                        decoration:
                            corrected ? TextDecoration.lineThrough : null)),
                if (wrong && !corrected) Text(l10n.theoryRetry),
              ])),
        ]));
  }
}
