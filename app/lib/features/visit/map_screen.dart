import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'check_in_flow.dart';

enum _HallState { visited, pending, inCourse, other }

/// Pixels per cell for a schematic map drawn on a grid. A plan image is drawn at its
/// own pixel size instead.
const double _gridCell = 22;

/// The floor map: which halls the user has visited, and a tap target for checking in.
/// Renders from the bundle, so it works inside the museum with no signal.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final map = ref.watch(placeMapProvider('hermitage'));
    final courses = ref.watch(coursesViewProvider).valueOrNull ?? const [];

    if (map == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.mapTitle)),
        body: AppEmptyState(message: l10n.mapUnavailable),
      );
    }

    final hallsByNumber = {
      for (final course in courses)
        for (final hall in course.halls) hall.number: hall,
    };

    return Scaffold(
      appBar: AppBar(title: Text(map.title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!map.verified) ...[
                  UnverifiedContentBanner(message: l10n.mapNotVerified),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const _Legend(),
              ],
            ),
          ),
          Expanded(
            child: ClipRect(
              child: _MapViewer(map: map, hallsByNumber: hallsByNumber),
            ),
          ),
          if (map.attribution case final attribution?)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text(
                attribution,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pan and zoom over the floor. Opens framed on the course's halls, since the whole
/// floor at phone width makes every hall too small to tap; pinch out to see it all.
class _MapViewer extends StatefulWidget {
  const _MapViewer({required this.map, required this.hallsByNumber});

  final PlaceMap map;
  final Map<String, Hall> hallsByNumber;

  @override
  State<_MapViewer> createState() => _MapViewerState();
}

class _MapViewerState extends State<_MapViewer> {
  final TransformationController _controller = TransformationController();
  Size? _framedFor;

  double get _unit => widget.map.imageAsset == null ? _gridCell : 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The course halls' bounding box, or the whole floor if no course hall is drawn.
  Rect _focus() {
    final boxes = widget.map.halls
        .where((box) => widget.hallsByNumber.containsKey(box.number));
    if (boxes.isEmpty) {
      return Rect.fromLTWH(
          0, 0, widget.map.width * _unit, widget.map.height * _unit);
    }
    final rect = boxes
        .map((b) =>
            Rect.fromLTWH(b.x * _unit, b.y * _unit, b.w * _unit, b.h * _unit))
        .reduce((a, b) => a.expandToInclude(b));
    return rect.inflate(AppSpacing.lg);
  }

  void _frame(Size viewport) {
    if (_framedFor == viewport) return;
    _framedFor = viewport;
    final focus = _focus();
    final scale = [viewport.width / focus.width, viewport.height / focus.height]
        .reduce((a, b) => a < b ? a : b);
    final dx = (viewport.width - focus.width * scale) / 2 - focus.left * scale;
    final dy = (viewport.height - focus.height * scale) / 2 - focus.top * scale;
    _controller.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final map = widget.map;
    final width = map.width * _unit;
    final height = map.height * _unit;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        _frame(viewport);
        final fitAll = [viewport.width / width, viewport.height / height]
            .reduce((a, b) => a < b ? a : b);
        return InteractiveViewer(
          transformationController: _controller,
          constrained: false,
          // A small map may fit the screen several times over, so the limits follow
          // its size rather than being fixed.
          minScale: fitAll < 1 ? fitAll : 1,
          maxScale: fitAll * 8 > 6 ? fitAll * 8 : 6,
          boundaryMargin: EdgeInsets.all(viewport.shortestSide / 2),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                if (map.imageAsset case final asset?)
                  Positioned.fill(
                    child: Image.asset(asset, fit: BoxFit.fill),
                  ),
                for (final label in map.labels)
                  Positioned(
                    left: label.x * _unit,
                    top: label.y * _unit,
                    child: Text(
                      label.text,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                for (final box in map.halls)
                  Positioned(
                    left: box.x * _unit,
                    top: box.y * _unit,
                    width: box.w * _unit,
                    height: box.h * _unit,
                    child: _HallBox(
                      box: box,
                      hall: widget.hallsByNumber[box.number],
                      onPlan: map.imageAsset != null,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HallBox extends ConsumerWidget {
  const _HallBox({
    required this.box,
    required this.hall,
    required this.onPlan,
  });

  final MapHall box;

  /// The course hall drawn here, or null for a hall no course visits yet.
  final Hall? hall;

  /// Drawn over a plan image, which already shows walls and hall numbers: other halls
  /// are then invisible tap targets, and course halls a tint over the plan.
  final bool onPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingHallSlugsProvider);
    final course = hall;
    final _HallState state;
    if (course == null) {
      state = _HallState.other;
    } else if (pending.contains(course.slug)) {
      state = _HallState.pending;
    } else if (course.visited) {
      state = _HallState.visited;
    } else {
      state = _HallState.inCourse;
    }

    final hidden = onPlan && state == _HallState.other;
    final radius = BorderRadius.circular(onPlan ? 2 : AppSpacing.xs);
    return Padding(
      padding: EdgeInsets.all(onPlan ? 0 : 1),
      child: Material(
        color: hidden ? Colors.transparent : _fill(state, onPlan: onPlan),
        shape: RoundedRectangleBorder(
          side: hidden
              ? BorderSide.none
              : BorderSide(color: _border(state), width: onPlan ? 1 : 1.5),
          borderRadius: radius,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => _showHall(context, ref, box, course),
          child:
              Center(child: _HallMark(box: box, state: state, onPlan: onPlan)),
        ),
      ),
    );
  }

  static Color _fill(_HallState state, {bool onPlan = false}) {
    final alpha = onPlan ? 0.45 : 1.0;
    return switch (state) {
      _HallState.visited => AppColors.visited.withValues(alpha: 0.85 * alpha),
      _HallState.pending => AppColors.visited.withValues(alpha: 0.25),
      _HallState.inCourse => AppColors.palaceGold.withValues(alpha: 0.35),
      _HallState.other => AppColors.muted.withValues(alpha: 0.08),
    };
  }

  static Color _border(_HallState state) => switch (state) {
        _HallState.visited => AppColors.visited,
        _HallState.pending => AppColors.visited,
        _HallState.inCourse => AppColors.palaceGold,
        _HallState.other => AppColors.muted.withValues(alpha: 0.3),
      };
}

/// What is written inside a hall box. On a plan the number is already printed, so only
/// the visit status is marked.
class _HallMark extends StatelessWidget {
  const _HallMark({
    required this.box,
    required this.state,
    required this.onPlan,
  });

  final MapHall box;
  final _HallState state;
  final bool onPlan;

  @override
  Widget build(BuildContext context) {
    final icon = switch (state) {
      _HallState.visited => Icons.check_circle,
      _HallState.pending => Icons.cloud_upload_outlined,
      _ => null,
    };
    if (onPlan) {
      if (icon == null) return const SizedBox.shrink();
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Icon(icon, size: 14, color: AppColors.surface),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Shrinks instead of wrapping in the one-cell-wide halls.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            box.number,
            maxLines: 1,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: state == _HallState.visited
                      ? AppColors.surface
                      : AppColors.ink,
                ),
          ),
        ),
        if (state == _HallState.pending)
          const Icon(Icons.cloud_upload_outlined,
              size: 12, color: AppColors.muted),
      ],
    );
  }
}

/// The sheet closes with the chosen visit mode and the check-in starts from the map,
/// so the result message is shown on a screen that is still there.
Future<void> _showHall(
  BuildContext context,
  WidgetRef ref,
  MapHall box,
  Hall? hall,
) async {
  final mode = await showModalBottomSheet<VisitMode>(
    context: context,
    showDragHandle: true,
    builder: (_) => _HallSheet(box: box, hall: hall),
  );
  if (mode == null || hall == null || !context.mounted) return;
  await checkInWithFeedback(context, ref, hall, mode);
}

class _HallSheet extends ConsumerWidget {
  const _HallSheet({required this.box, required this.hall});

  final MapHall box;
  final Hall? hall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final course = hall;
    final title = course?.title ?? box.name;
    final pending = course != null &&
        ref.watch(pendingHallSlugsProvider).contains(course.slug);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, 0, AppSpacing.md, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title == null
                  ? l10n.mapHallNumber(box.number)
                  : '${box.number} · $title',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (course == null)
              Text(l10n.mapNotInCourse,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.muted))
            else ...[
              if (!course.verified) ...[
                UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (course.pictures.isNotEmpty) ...[
                PictureBanner(
                  picture: course.pictures.first,
                  height: 140,
                  borderRadius: AppRadius.button,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(course.blurb),
              const SizedBox(height: AppSpacing.md),
              if (pending)
                Text(l10n.visitPendingSync,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.muted))
              else if (course.visited)
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppColors.visited, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Text(l10n.visitVisited),
                  ],
                )
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton(
                      onPressed: () =>
                          Navigator.of(context).pop(VisitMode.physical),
                      child: Text(l10n.visitCheckIn),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).pop(VisitMode.virtual),
                      child: Text(l10n.visitCheckInVirtual),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        _LegendItem(state: _HallState.visited, label: l10n.mapLegendVisited),
        _LegendItem(state: _HallState.pending, label: l10n.mapLegendPending),
        _LegendItem(state: _HallState.inCourse, label: l10n.mapLegendInCourse),
        _LegendItem(state: _HallState.other, label: l10n.mapLegendOther),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.state, required this.label});

  final _HallState state;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpacing.md,
          height: AppSpacing.md,
          decoration: BoxDecoration(
            color: _HallBox._fill(state),
            border: Border.all(color: _HallBox._border(state), width: 1.5),
            borderRadius: BorderRadius.circular(AppSpacing.xs),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
