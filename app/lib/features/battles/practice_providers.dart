import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/models.dart';
import 'practice_battle.dart';

final practiceClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

class PracticeView {
  const PracticeView({this.match, this.secondsLeft = practiceRoundSeconds});

  final PracticeMatch? match;
  final int secondsLeft;
}

class PracticeNotifier extends AutoDisposeNotifier<PracticeView> {
  Timer? _timer;
  final Random _random = Random();
  DateTime? _deadline;
  late String _course;
  late BattleFormat _format;

  void rematch() => start(_course, format: _format);

  @override
  PracticeView build() {
    ref.onDispose(() => _timer?.cancel());
    return const PracticeView();
  }

  void start(String courseSlug, {BattleFormat format = BattleFormat.classic}) {
    _timer?.cancel();
    _course = courseSlug;
    _format = format;
    final questions = practiceQuestions(
        ref.read(bundledContentProvider), courseSlug, ref.read(localeProvider),
        random: _random, format: format);
    state = PracticeView(match: PracticeMatch(questions: questions));
    if (questions.isNotEmpty) _startClock();
  }

  void _startClock() {
    _deadline = ref
        .read(practiceClockProvider)()
        .add(const Duration(seconds: practiceRoundSeconds));
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final remaining = _remaining();
      if (remaining == 0) {
        answer(null);
      } else if (remaining != state.secondsLeft) {
        state = PracticeView(match: state.match, secondsLeft: remaining);
      }
    });
  }

  int _remaining() {
    final deadline = _deadline;
    if (deadline == null) return 0;
    return (deadline
                .difference(ref.read(practiceClockProvider)())
                .inMilliseconds /
            1000)
        .ceil()
        .clamp(0, practiceRoundSeconds);
  }

  void answer(int? value) {
    final match = state.match;
    if (match == null || match.finished || match.lastResult != null) return;
    final remaining = _remaining();
    _timer?.cancel();
    final question = match.current;
    final int rival;
    if (question.round.isYear) {
      rival = (question.answer + _random.nextInt(41) - 20).clamp(
          question.round.rangeStart ?? 0, question.round.rangeEnd ?? 3000);
    } else {
      rival = _random.nextDouble() < 0.65
          ? question.answer
          : (question.answer +
                  1 +
                  _random.nextInt(question.round.options.length - 1)) %
              question.round.options.length;
    }
    state = PracticeView(
      match: match.answer(remaining == 0 ? null : value,
          secondsLeft: remaining, rivalValue: rival),
      secondsLeft: remaining,
    );
  }

  void next() {
    final match = state.match;
    if (match == null || match.lastResult == null) return;
    final next = match.next();
    state = PracticeView(match: next);
    if (!next.finished) _startClock();
  }

  void reset() {
    _timer?.cancel();
    state = const PracticeView();
  }
}

final practiceProvider =
    NotifierProvider.autoDispose<PracticeNotifier, PracticeView>(
  PracticeNotifier.new,
);
