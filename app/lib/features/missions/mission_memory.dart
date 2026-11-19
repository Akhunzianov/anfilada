import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'mission_models.dart';

class MissionMemory extends StatefulWidget {
  const MissionMemory({required this.step, required this.onSolved, super.key});
  final MissionStep step;
  final Future<bool> Function() onSolved;
  @override
  State<MissionMemory> createState() => _MissionMemoryState();
}

class _MissionMemoryState extends State<MissionMemory> {
  late final cards = [
    for (var pair = 0; pair < widget.step.fragments.length; pair++)
      for (var copy = 0; copy < 2; copy++) (pair: pair, copy: copy)
  ]..shuffle(Random());
  final matched = <int>{};
  final open = <int>[];
  bool saving = false;
  bool get mismatch =>
      open.length == 2 && cards[open[0]].pair != cards[open[1]].pair;

  void reveal(int index) {
    if (saving ||
        mismatch ||
        matched.contains(cards[index].pair) ||
        open.contains(index)) {
      return;
    }
    setState(() {
      open.add(index);
      if (open.length == 2 && cards[open[0]].pair == cards[index].pair) {
        matched.add(cards[index].pair);
        open.clear();
      }
    });
  }

  Future<void> collect() async {
    setState(() => saving = true);
    try {
      await widget.onSolved();
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final total = widget.step.fragments.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.activityMemoryHelp),
      const SizedBox(height: AppSpacing.sm),
      Semantics(
          liveRegion: true,
          child: Text(l10n.activityMemoryProgress(matched.length, total))),
      const SizedBox(height: AppSpacing.sm),
      ExcludeSemantics(
          child: LinearProgressIndicator(value: matched.length / total)),
      const SizedBox(height: AppSpacing.md),
      LayoutBuilder(
          builder: (context, constraints) => GridView.count(
                  crossAxisCount:
                      constraints.maxWidth < AppSpacing.xl * 12 ? 2 : 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  children: [
                    for (final (index, card) in cards.indexed)
                      _MemoryCard(
                          key:
                              ValueKey('memory-card-${card.pair}-${card.copy}'),
                          step: widget.step,
                          fragment: widget.step.fragments[card.pair],
                          label: l10n.activityMemoryCard(index + 1),
                          visible: matched.contains(card.pair) ||
                              open.contains(index),
                          matched: matched.contains(card.pair),
                          enabled: !saving &&
                              !mismatch &&
                              !matched.contains(card.pair) &&
                              !open.contains(index),
                          onTap: () => reveal(index))
                  ])),
      if (mismatch) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.activityMissionWrong),
        OutlinedButton(
            onPressed: () => setState(open.clear),
            child: Text(l10n.activityMemoryRetry))
      ],
      if (matched.length == total) ...[
        const SizedBox(height: AppSpacing.md),
        FilledButton(
            onPressed: saving ? null : collect,
            child: Text(l10n.activityMemoryCollect))
      ]
    ]);
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard(
      {required this.step,
      required this.fragment,
      required this.label,
      required this.visible,
      required this.matched,
      required this.enabled,
      required this.onTap,
      super.key});
  final MissionStep step;
  final MissionTarget fragment;
  final String label;
  final bool visible, matched, enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Semantics(
        container: true,
        excludeSemantics: true,
        button: true,
        enabled: enabled,
        onTap: enabled ? onTap : null,
        label: label,
        value: matched
            ? l10n.activityMemoryMatched
            : visible
                ? l10n.activityMemoryOpen
                : l10n.activityMemoryHidden,
        child: Material(
            color: AppColors.palaceGreenDark,
            borderRadius: AppRadius.all,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: enabled ? onTap : null,
                child: ExcludeSemantics(
                    child: Stack(fit: StackFit.expand, children: [
                  AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: visible
                          ? SizedBox.expand(
                              key: const ValueKey(true),
                              child:
                                  _MemoryFragment(step: step, target: fragment))
                          : Center(
                              key: const ValueKey(false),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.pets,
                                        color: AppColors.goldLight,
                                        size: AppSpacing.xl),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(label,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(color: AppColors.card))
                                  ]))),
                  if (matched)
                    const Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                            padding: EdgeInsets.all(AppSpacing.sm),
                            child: Icon(Icons.check_circle,
                                color: AppColors.goldLight)))
                ])))));
  }
}

class _MemoryFragment extends StatelessWidget {
  const _MemoryFragment({required this.step, required this.target});
  final MissionStep step;
  final MissionTarget target;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = max(
            constraints.maxWidth / (target.right - target.left),
            constraints.maxHeight *
                step.imageRatio /
                (target.bottom - target.top));
        final height = width / step.imageRatio;
        return ClipRect(
            child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: width,
                maxWidth: width,
                minHeight: height,
                maxHeight: height,
                child: Transform.translate(
                    offset: Offset(-target.left * width, -target.top * height),
                    child: Image.asset(step.quest.picture!.asset,
                        width: width,
                        height: height,
                        fit: BoxFit.fill,
                        excludeFromSemantics: true))));
      });
}
