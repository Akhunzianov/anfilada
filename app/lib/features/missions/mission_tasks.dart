import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'mission_models.dart';
import 'mission_providers.dart';
import 'mission_screen.dart';

class MissionSpot extends StatefulWidget {
  const MissionSpot({required this.step, required this.onSolved, super.key});
  final MissionStep step;
  final Future<bool> Function() onSolved;
  @override
  State<MissionSpot> createState() => _MissionSpotState();
}

class _MissionSpotState extends State<MissionSpot> {
  bool wrong = false;
  Future<void> search(double x, double y) async {
    if (widget.step.target?.contains(x, y) ?? false) {
      await widget.onSolved();
    } else {
      setState(() => wrong = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
              key: const ValueKey('mission-spot-image'),
              onTapUp: (details) => search(
                  details.localPosition.dx / constraints.maxWidth,
                  details.localPosition.dy /
                      (constraints.maxWidth / widget.step.imageRatio)),
              child: AspectRatio(
                  aspectRatio: widget.step.imageRatio,
                  child: ClipRRect(
                      borderRadius: AppRadius.all,
                      child: Image.asset(widget.step.quest.picture!.asset,
                          fit: BoxFit.fill,
                          semanticLabel: widget.step.prompt))))),
      if (wrong)
        Text(l10n.activityMissionWrong,
            style: const TextStyle(color: AppColors.palaceGreen)),
      TextButton.icon(
          onPressed: () => showDialog<void>(
              context: context, builder: (_) => _AreaPicker(onSearch: search)),
          icon: const Icon(Icons.grid_on),
          label: Text(l10n.activityMissionChooseArea)),
    ]);
  }
}

class _AreaPicker extends StatefulWidget {
  const _AreaPicker({required this.onSearch});
  final Future<void> Function(double, double) onSearch;
  @override
  State<_AreaPicker> createState() => _AreaPickerState();
}

class _AreaPickerState extends State<_AreaPicker> {
  int row = 1, column = 1;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AlertDialog(
        title: Text(l10n.activityMissionChooseArea),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(l10n.activityMissionAreaHelp),
          DropdownButtonFormField<int>(
              initialValue: row,
              decoration: InputDecoration(labelText: l10n.activityMissionRow),
              items: [
                for (var i = 1; i <= 3; i++)
                  DropdownMenuItem(value: i, child: Text('$i'))
              ],
              onChanged: (v) => setState(() => row = v ?? row)),
          DropdownButtonFormField<int>(
              initialValue: column,
              decoration:
                  InputDecoration(labelText: l10n.activityMissionColumn),
              items: [
                for (var i = 1; i <= 3; i++)
                  DropdownMenuItem(value: i, child: Text('$i'))
              ],
              onChanged: (v) => setState(() => column = v ?? column)),
        ]),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onSearch((column - .5) / 3, (row - .5) / 3);
              },
              child: Text(l10n.activityMissionConfirmArea))
        ]);
  }
}

class MissionRestore extends StatefulWidget {
  const MissionRestore({required this.step, required this.onSolved, super.key});
  final MissionStep step;
  final Future<bool> Function() onSolved;
  @override
  State<MissionRestore> createState() => _MissionRestoreState();
}

class _MissionRestoreState extends State<MissionRestore> {
  final order = [2, 0, 1];
  bool wrong = false;
  void swap(int a, int b) => setState(() {
        final value = order[a];
        order[a] = order[b];
        order[b] = value;
        wrong = false;
      });
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth - AppSpacing.xl * 2;
        final height = width / widget.step.imageRatio;
        return Column(children: [
          for (var position = 0; position < 3; position++)
            Row(children: [
              SizedBox(
                  width: width,
                  height: height / 3,
                  child: ClipRect(
                      child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: height,
                          child: Transform.translate(
                              offset: Offset(0, -order[position] * height / 3),
                              child: Image.asset(
                                  widget.step.quest.picture!.asset,
                                  width: width,
                                  height: height,
                                  fit: BoxFit.fill,
                                  excludeFromSemantics: true))))),
              SizedBox(
                  width: AppSpacing.xl * 2,
                  child: Column(children: [
                    Text('${position + 1}'),
                    IconButton(
                        key: ValueKey('strip-up-$position'),
                        tooltip: '${l10n.activityMissionUp} ${position + 1}',
                        onPressed: position == 0
                            ? null
                            : () => swap(position, position - 1),
                        icon: const Icon(Icons.arrow_upward)),
                    IconButton(
                        key: ValueKey('strip-down-$position'),
                        tooltip: '${l10n.activityMissionDown} ${position + 1}',
                        onPressed: position == 2
                            ? null
                            : () => swap(position, position + 1),
                        icon: const Icon(Icons.arrow_downward)),
                  ])),
            ])
        ]);
      }),
      if (wrong) Text(l10n.activityMissionWrong),
      FilledButton(
          onPressed: () {
            if (order[0] == 0 && order[1] == 1 && order[2] == 2) {
              widget.onSolved();
            } else {
              setState(() => wrong = true);
            }
          },
          child: Text(l10n.activityMissionCheck)),
    ]);
  }
}

class MissionObserve extends StatefulWidget {
  const MissionObserve({required this.step, required this.onSolved, super.key});
  final MissionStep step;
  final Future<bool> Function() onSolved;
  @override
  State<MissionObserve> createState() => _MissionObserveState();
}

class _MissionObserveState extends State<MissionObserve> {
  final tried = <int>{};
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AspectRatio(
          aspectRatio: widget.step.imageRatio,
          child: ClipRRect(
              borderRadius: AppRadius.all,
              child: Image.asset(widget.step.quest.picture!.asset,
                  fit: BoxFit.contain, semanticLabel: widget.step.prompt))),
      const SizedBox(height: AppSpacing.md),
      if (tried.isNotEmpty) Text(l10n.activityMissionWrong),
      for (final (i, option) in widget.step.quest.options.indexed)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: FilledButton(
                onPressed: tried.contains(i)
                    ? null
                    : () {
                        if (i == widget.step.quest.answerIndex) {
                          widget.onSolved();
                        } else {
                          setState(() => tried.add(i));
                        }
                      },
                child: Text(option))),
    ]);
  }
}

class MissionLock extends ConsumerStatefulWidget {
  const MissionLock({required this.mission, super.key});
  final Mission mission;
  @override
  ConsumerState<MissionLock> createState() => _MissionLockState();
}

class _MissionLockState extends ConsumerState<MissionLock> {
  final order = <int>[];
  bool wrong = false;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final mission = widget.mission;
    return MissionPage(children: [
      MissionNotebook(mission: mission, count: 3),
      const Center(
          child: Icon(Icons.lock_outline,
              size: AppSpacing.xl * 3, color: AppColors.palaceGold)),
      Text(l10n.activityMissionLock,
          style: Theme.of(context).textTheme.headlineMedium),
      GradientHeader(child: Text(mission.lockHint)),
      Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
              child: AppCard(
                  child: Center(
                      child: Icon(
                          i < order.length
                              ? missionSymbol(mission.steps[order[i]].symbol)
                              : Icons.question_mark,
                          color: AppColors.palaceGold))))
      ]),
      for (final (i, step) in mission.steps.indexed)
        OutlinedButton.icon(
            onPressed: order.contains(i) || order.length == 3
                ? null
                : () => setState(() {
                      order.add(i);
                      wrong = false;
                    }),
            icon: Icon(missionSymbol(step.symbol)),
            label: Text(step.label)),
      if (wrong) Text(l10n.activityMissionWrong),
      if (ref.watch(missionWriteErrorProvider(mission.id)))
        Text(l10n.activityMissionSaveFailed,
            style: const TextStyle(color: AppColors.danger)),
      FilledButton(
          onPressed: order.length != 3
              ? null
              : () async {
                  final success = await ref
                      .read(missionProgressProvider(mission.id).notifier)
                      .finish(order, mission);
                  if (mounted && !success) setState(() => wrong = true);
                },
          child: Text(l10n.activityMissionLock)),
      TextButton(
          onPressed: () => setState(() {
                order.clear();
                wrong = false;
              }),
          child: Text(l10n.activityMissionResetLock)),
    ]);
  }
}
