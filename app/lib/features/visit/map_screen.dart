import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'check_in_flow.dart';

enum _HallState { visited, pending, inCourse, other }

/// Smallest cell before the user zooms: still wide enough for a three-digit hall
/// number. Below this the map scrolls sideways instead of shrinking further.
const double _minCellSize = 22;

/// Schematic floor map: which halls the user has visited, and a tap target for checking
/// in. Renders from the bundle, so it works inside the museum with no signal.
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
            padding: const EdgeInsets.all(AppSpacing.md),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Fit the whole floor to the screen width; pinch to zoom in.
                final fitted =
                    (constraints.maxWidth - 2 * AppSpacing.md) / map.width;
                final cell = fitted < _minCellSize ? _minCellSize : fitted;
                return _MapCanvas(
                  map: map,
                  cell: cell,
                  hallsByNumber: hallsByNumber,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MapCanvas extends StatelessWidget {
  const _MapCanvas({
    required this.map,
    required this.cell,
    required this.hallsByNumber,
  });

  final PlaceMap map;
  final double cell;
  final Map<String, Hall> hallsByNumber;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      constrained: false,
      minScale: 1,
      maxScale: 4,
      boundaryMargin: const EdgeInsets.all(AppSpacing.xl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          width: map.width * cell,
          height: map.height * cell,
          child: Stack(
            children: [
              for (final label in map.labels)
                Positioned(
                  left: label.x * cell,
                  top: label.y * cell,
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
                  left: box.x * cell,
                  top: box.y * cell,
                  width: box.w * cell,
                  height: box.h * cell,
                  child: _HallBox(
                    box: box,
                    hall: hallsByNumber[box.number],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HallBox extends ConsumerWidget {
  const _HallBox({required this.box, required this.hall});

  final MapHall box;

  /// The course hall drawn here, or null for a hall no course visits yet.
  final Hall? hall;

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

    return Padding(
      padding: const EdgeInsets.all(1),
      child: Material(
        color: _fill(state),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: _border(state), width: 1.5),
          borderRadius: BorderRadius.circular(AppSpacing.xs),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.xs),
          onTap: () => _showHall(context, ref, box, course),
          child: Center(
            child: Column(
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
            ),
          ),
        ),
      ),
    );
  }

  static Color _fill(_HallState state) => switch (state) {
        _HallState.visited => AppColors.visited,
        _HallState.pending => AppColors.visited.withValues(alpha: 0.25),
        _HallState.inCourse => AppColors.palaceGold.withValues(alpha: 0.2),
        _HallState.other => AppColors.muted.withValues(alpha: 0.08),
      };

  static Color _border(_HallState state) => switch (state) {
        _HallState.visited => AppColors.visited,
        _HallState.pending => AppColors.visited,
        _HallState.inCourse => AppColors.palaceGold,
        _HallState.other => AppColors.muted.withValues(alpha: 0.3),
      };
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
