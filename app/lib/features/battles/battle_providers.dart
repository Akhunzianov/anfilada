import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../core/models.dart';
import '../../core/outbox.dart';
import '../../core/providers.dart';

final myBattlesProvider = FutureProvider.autoDispose<List<BattleState>>(
  (ref) => ref.watch(apiClientProvider).myBattles(),
);

/// A turn-based battle, re-fetched every few seconds until it is finished, so the
/// opponent's progress appears without the child having to refresh.
final battleProvider =
    StreamProvider.autoDispose.family<BattleState, String>((ref, code) async* {
  final api = ref.watch(apiClientProvider);
  while (true) {
    final state = await api.getBattle(code);
    yield state;
    if (state.status == BattleStatus.finished) return;
    await Future<void>.delayed(const Duration(seconds: 3));
  }
});

/// Starts a battle on the first course and returns its code.
final createBattleProvider = Provider<Future<String> Function(BattleMode)>(
  (ref) => (mode) async {
    final course = ref.read(bundledContentProvider).courseSlugs.first;
    final state = await ref.read(apiClientProvider).createBattle(course, mode);
    ref.invalidate(myBattlesProvider);
    return state.code;
  },
);

final joinBattleProvider = Provider<Future<String> Function(String)>(
  (ref) => (code) async {
    final state = await ref.read(apiClientProvider).joinBattle(code.trim());
    ref.invalidate(myBattlesProvider);
    return state.code;
  },
);

/// Answers a turn-based round; the server scores it.
final answerBattleProvider = Provider<Future<void> Function(String, int, int)>(
  (ref) => (code, roundIndex, value) async {
    await ref.read(apiClientProvider).answerBattle(
          code,
          roundIndex: roundIndex,
          value: value,
          idempotencyKey: Outbox.newIdempotencyKey(),
        );
    ref.invalidate(battleProvider(code));
  },
);

/// Where a round's slider sits, per battle and round; null until moved.
final battleGuessProvider =
    StateProvider.autoDispose.family<int?, (String, int)>((ref, key) => null);

enum LivePhase { connecting, waiting, countdown, round, roundResult, finished }

class LiveRoundResult {
  const LiveRoundResult({
    required this.index,
    required this.answer,
    required this.answers,
  });

  final int index;
  final int answer;
  final List<BattleAnswer> answers;
}

/// What the live battle screen shows, driven by the server's messages.
class LiveBattleView {
  const LiveBattleView({
    this.phase = LivePhase.connecting,
    this.state,
    this.countdown = 0,
    this.round,
    this.deadline,
    this.answered = false,
    this.lastResult,
    this.totals = const {},
    this.lostConnection = false,
  });

  final LivePhase phase;
  final BattleState? state;
  final int countdown;
  final BattleRound? round;
  final DateTime? deadline;
  final bool answered;
  final LiveRoundResult? lastResult;
  final Map<String, int> totals;
  final bool lostConnection;

  LiveBattleView copyWith({
    LivePhase? phase,
    BattleState? state,
    int? countdown,
    BattleRound? round,
    DateTime? deadline,
    bool? answered,
    LiveRoundResult? lastResult,
    Map<String, int>? totals,
    bool? lostConnection,
  }) =>
      LiveBattleView(
        phase: phase ?? this.phase,
        state: state ?? this.state,
        countdown: countdown ?? this.countdown,
        round: round ?? this.round,
        deadline: deadline ?? this.deadline,
        answered: answered ?? this.answered,
        lastResult: lastResult ?? this.lastResult,
        totals: totals ?? this.totals,
        lostConnection: lostConnection ?? this.lostConnection,
      );
}

/// A live battle over a WebSocket: the server runs the clock, sends each round, and
/// scores both answers; this only shows what it says and sends the child's answer.
class LiveBattleNotifier
    extends AutoDisposeFamilyNotifier<LiveBattleView, String> {
  WebSocketChannel? _channel;

  @override
  LiveBattleView build(String code) {
    final uri = ref.read(apiClientProvider).liveBattleUri(code);
    if (uri == null) return const LiveBattleView(lostConnection: true);
    final channel = WebSocketChannel.connect(uri);
    _channel = channel;
    final subscription = channel.stream.listen(
      (raw) => _onMessage(jsonDecode(raw as String) as Map<String, Object?>),
      onError: (_) => state = state.copyWith(lostConnection: true),
      onDone: () {
        if (state.phase != LivePhase.finished) {
          state = state.copyWith(lostConnection: true);
        }
      },
    );
    ref.onDispose(() {
      subscription.cancel();
      channel.sink.close();
    });
    return const LiveBattleView();
  }

  String get _locale => ref.read(localeProvider);

  void _onMessage(Map<String, Object?> message) {
    switch (message['type']) {
      case 'state':
        final battle = BattleState.fromJson(message, _locale);
        state = state.copyWith(
          state: battle,
          phase: battle.status == BattleStatus.waiting
              ? LivePhase.waiting
              : state.phase == LivePhase.connecting
                  ? LivePhase.waiting
                  : state.phase,
        );
      case 'countdown':
        state = state.copyWith(
          phase: LivePhase.countdown,
          countdown: message['seconds']! as int,
        );
      case 'round':
        final deadlineMs = message['deadline_ms'] as int? ?? 15000;
        state = state.copyWith(
          phase: LivePhase.round,
          round: BattleRound.fromJson(message, _locale),
          deadline: DateTime.now().add(Duration(milliseconds: deadlineMs)),
          answered: false,
        );
      case 'round_result':
        state = state.copyWith(
          phase: LivePhase.roundResult,
          lastResult: LiveRoundResult(
            index: message['index']! as int,
            answer: message['answer']! as int,
            answers: [
              for (final a in message['answers'] as List<Object?>? ?? const [])
                BattleAnswer.fromJson(a! as Map<String, Object?>),
            ],
          ),
          totals: {
            for (final entry
                in (message['totals'] as Map<String, Object?>? ?? const {})
                    .entries)
              entry.key: entry.value! as int,
          },
        );
      case 'finished':
        state = state.copyWith(
          phase: LivePhase.finished,
          state: BattleState.fromJson(message, _locale),
        );
    }
  }

  void answer(int value) {
    final round = state.round;
    if (round == null || state.answered) return;
    _channel?.sink.add(jsonEncode({
      'type': 'answer',
      'round_index': round.index,
      'value': value,
    }));
    state = state.copyWith(answered: true);
  }
}

final liveBattleProvider = NotifierProvider.autoDispose
    .family<LiveBattleNotifier, LiveBattleView, String>(LiveBattleNotifier.new);
