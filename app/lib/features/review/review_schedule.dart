class ReviewProgress {
  const ReviewProgress({required this.box, required this.dueAt});

  final int box;
  final DateTime dueAt;

  static const _intervals = [1, 3, 7, 14, 30];

  static ReviewProgress afterAnswer(ReviewProgress? previous,
      {required bool correct, required DateTime now}) {
    final box = correct ? ((previous?.box ?? 0) + 1).clamp(1, 5) : 0;
    return ReviewProgress(
      box: box,
      dueAt: now.toUtc().add(correct
          ? Duration(days: _intervals[box - 1])
          : const Duration(minutes: 10)),
    );
  }

  bool isDue(DateTime now) => !dueAt.isAfter(now);
}
