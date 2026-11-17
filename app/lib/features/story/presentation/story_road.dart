import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../design/story_widgets.dart';
import '../../../design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/story.dart';

class StoryRoad extends StatelessWidget {
  const StoryRoad(
      {required this.story,
      required this.checkpoint,
      this.compact = false,
      super.key});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final levels = story.levels(checkpoint);
    final done =
        levels.where((level) => level.status == StoryLevelStatus.done).length;
    final horizontal = compact ||
        MediaQuery.sizeOf(context).width <
            StoryLayout.breakpoint + AppSpacing.lg * 2;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    return Container(
        key: const ValueKey('story-road'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(l10n.storyRoadTitle,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800))),
            StoryBadge(
                label: '$done / ${levels.length}',
                icon: Icons.check_circle_rounded),
          ]),
          if (!horizontal) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(story.museumName,
                style: Theme.of(context).textTheme.labelLarge),
          ],
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(builder: (context, constraints) {
            final height = horizontal ? 68.0 : levels.length * 110.0;
            final size = Size(constraints.maxWidth, height);
            final points = roadPoints(size, levels.length, horizontal);
            return SizedBox(
                height: height,
                child: Stack(children: [
                  Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                          tween: Tween(end: done.toDouble()),
                          duration: duration,
                          builder: (context, progress, child) => CustomPaint(
                              painter:
                                  _RoadPainter(points, progress, horizontal)))),
                  for (final (index, level) in levels.indexed)
                    Positioned(
                        left: points[index].dx - (horizontal ? 21 : 30),
                        top: points[index].dy - (horizontal ? 21 : 30),
                        child: _LevelNode(
                            level: level,
                            horizontal: horizontal,
                            duration: duration)),
                  if (!horizontal)
                    for (final (index, level) in levels.indexed)
                      Positioned(
                          top: points[index].dy - 18,
                          left: 112,
                          width: size.width - 112,
                          child: Text(level.step.title,
                              textAlign: TextAlign.left,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: level.status ==
                                              StoryLevelStatus.locked
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface))),
                ]));
          }),
          if (!horizontal) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(children: [
              Expanded(
                  child: Text(
                      done == levels.length
                          ? l10n.storyRoadComplete
                          : l10n.storyRoadHint,
                      style: Theme.of(context).textTheme.bodySmall)),
              StoryVasily(size: 88, celebrating: done == levels.length)
            ]),
          ],
        ]));
  }
}

List<Offset> roadPoints(Size size, int count, bool horizontal) => [
      for (var i = 0; i < count; i++)
        horizontal
            ? Offset(24 + i * (size.width - 48) / math.max(1, count - 1),
                32 + math.sin(i * 1.55) * 8)
            : Offset(size.width * (.17 + math.sin(i * 1.9) * .06),
                36 + i * (size.height - 110) / math.max(1, count - 1)),
    ];

class _LevelNode extends StatelessWidget {
  const _LevelNode(
      {required this.level, required this.horizontal, required this.duration});
  final StoryLevel level;
  final bool horizontal;
  final Duration duration;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final done = level.status == StoryLevelStatus.done;
    final current = level.status == StoryLevelStatus.current;
    final size = horizontal ? 42.0 : 60.0;
    final color = done
        ? AppColors.palaceGreen
        : current
            ? StoryLayout.lime
            : AppColors.card;
    return Semantics(
        container: true,
        label: l10n.storyLevelNumber(level.number),
        value: done
            ? l10n.storyLevelDone
            : current
                ? l10n.storyLevelCurrent
                : l10n.storyLevelLocked,
        child: ExcludeSemantics(
            child: AnimatedContainer(
          key: ValueKey('story-level-${level.number}-${level.status.name}'),
          duration: duration,
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.zero,
            border: Border.all(
                color: current
                    ? AppColors.palaceGreen
                    : done
                        ? AppColors.palaceGreenDark
                        : StoryLayout.road,
                width: current ? 3 : 2),
          ),
          child: done
              ? Icon(Icons.check_rounded,
                  color: AppColors.card, size: horizontal ? 22 : 30)
              : current
                  ? Text('${level.number}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900, color: AppColors.ink))
                  : Icon(Icons.lock_rounded,
                      color: AppColors.muted, size: horizontal ? 16 : 22),
        )));
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.points, this.completed, this.horizontal);
  final List<Offset> points;
  final double completed;
  final bool horizontal;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i + 1 < points.length; i++) {
      final start = points[i], end = points[i + 1];
      final path = Path()..moveTo(start.dx, start.dy);
      if (horizontal) {
        final middle = (start.dx + end.dx) / 2;
        path.cubicTo(middle, start.dy, middle, end.dy, end.dx, end.dy);
      } else {
        final middle = (start.dy + end.dy) / 2;
        path.cubicTo(start.dx, middle, end.dx, middle, end.dx, end.dy);
      }
      final base = Paint()
        ..color = StoryLayout.road
        ..strokeWidth = horizontal ? 2 : 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, base);
      final fraction = (completed - i).clamp(0.0, 1.0);
      if (fraction > 0) {
        final metric = path.computeMetrics().first;
        canvas.drawPath(metric.extractPath(0, metric.length * fraction),
            base..color = AppColors.palaceGreen);
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.completed != completed ||
      old.horizontal != horizontal ||
      old.points != points;
}
