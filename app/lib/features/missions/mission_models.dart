import '../../core/models.dart';

enum MissionKind { spot, restore, observe, memory }

class MissionTarget {
  const MissionTarget(
      {required this.left,
      required this.top,
      required this.right,
      required this.bottom});
  final double left, top, right, bottom;
  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}

class MissionStep {
  const MissionStep(
      {required this.kind,
      required this.quest,
      required this.title,
      required this.prompt,
      required this.hint,
      required this.discovery,
      required this.symbol,
      required this.label,
      required this.imageRatio,
      this.hall,
      this.fragments = const [],
      this.target});
  final MissionKind kind;
  final Quest quest;
  final String title, prompt, hint, discovery, symbol, label;
  final MissionTarget? target;
  final List<MissionTarget> fragments;
  final double imageRatio;
  final Hall? hall;
}

class Mission {
  const Mission(
      {required this.id,
      required this.title,
      required this.intro,
      required this.ending,
      required this.trophy,
      required this.lockHint,
      required this.lockOrder,
      required this.steps});
  final String id, title, intro, ending, lockHint, trophy;
  final List<int> lockOrder;
  final List<MissionStep> steps;
}

class MissionProgress {
  const MissionProgress(
      {this.step = 0,
      this.found = false,
      this.completed = false,
      this.trophyUnlocked = false});
  final int step;
  final bool found, completed, trophyUnlocked;
}
