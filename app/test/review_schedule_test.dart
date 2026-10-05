import 'package:anfilada/features/review/review_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 10, 5, 12);

  test('a newly recalled card is due tomorrow, not immediately', () {
    final progress = ReviewProgress.afterAnswer(null, correct: true, now: now);
    expect(progress.box, 1);
    expect(progress.dueAt, now.add(const Duration(days: 1)));
    expect(progress.isDue(now), isFalse);
    expect(progress.isDue(progress.dueAt), isTrue);
  });

  test('successful recalls expand intervals and cap them at thirty days', () {
    ReviewProgress? progress;
    var reviewedAt = now;
    for (final days in [1, 3, 7, 14, 30, 30]) {
      progress =
          ReviewProgress.afterAnswer(progress, correct: true, now: reviewedAt);
      expect(progress.dueAt, reviewedAt.add(Duration(days: days)));
      reviewedAt = progress.dueAt;
    }
    expect(progress?.box, 5);
  });

  test('a forgotten card resets and returns after ten minutes', () {
    final known = ReviewProgress(box: 4, dueAt: now);
    final forgotten =
        ReviewProgress.afterAnswer(known, correct: false, now: now);
    expect(forgotten.box, 0);
    expect(forgotten.dueAt, now.add(const Duration(minutes: 10)));
    final recovered = ReviewProgress.afterAnswer(forgotten,
        correct: true, now: forgotten.dueAt);
    expect(recovered.box, 1);
  });

  test('local review times become UTC and preserve due boundaries', () {
    final progress =
        ReviewProgress.afterAnswer(null, correct: true, now: now.toLocal());
    expect(progress.dueAt, now.add(const Duration(days: 1)));
    expect(progress.dueAt.isUtc, isTrue);
    expect(progress.isDue(progress.dueAt.subtract(const Duration(seconds: 1))),
        isFalse);
  });
}
