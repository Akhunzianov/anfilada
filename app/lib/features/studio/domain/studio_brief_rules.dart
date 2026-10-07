import 'studio_document.dart';

bool studioGoalMet(StudioDocument document, String goal) => switch (goal) {
      'three' => document.objects.length >= 3,
      'light' => (document.light - .22).abs() > .1 ||
          (document.intensity - .72).abs() > .1,
      'palette' => document.palette != 'nocturne',
      'scale' => document.objects.any((o) => o.scale >= .3),
      'brush' => document.strokes.isNotEmpty,
      'flowers' => document.objects.any((o) => o.kind == StudioKind.flowers),
      _ => document.objects.map((o) => o.kind).toSet().length <
          document.objects.length,
    };
