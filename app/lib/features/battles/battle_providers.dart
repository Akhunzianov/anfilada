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
    // Live state and results come through the socket. Polling here could
    // replace a live results view in the middle of a rematch request.
    if (state.mode == BattleMode.live ||
        state.status == BattleStatus.finished ||
        state.status == BattleStatus.cancelled) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 1500));
  }
});

/// Starts a battle on a course (the theme the child picked) and returns its code.
final createBattleProvider =
    Provider<Future<String> Function(String, BattleMode, BattleFormat)>(
  (ref) => (courseSlug, mode, format) async {
    await ref.read(ensurePlayerProvider)();
    final state = await ref
        .read(apiClientProvider)
        .createBattle(courseSlug, mode, variant: format.name);
    ref.invalidate(myBattlesProvider);
    return state.code;
  },
);

final cancelBattleProvider = Provider<Future<void> Function(String)>(
  (ref) => (code) async {
    await ref.read(apiClientProvider).cancelBattle(code);
    ref.invalidate(myBattlesProvider);
  },
);

final joinBattleProvider = Provider<Future<String> Function(String)>(
  (ref) => (code) async {
    await ref.read(ensurePlayerProvider)();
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

enum LivePhase {
  connecting,
  waiting,
  countdown,
  round,
  roundResult,
  finished,
  cancelled,
}

class LiveRoundResult {
  const LiveRoundResult({
    required this.index,
    required this.answer,
    required this.answers,
    this.explanation,
    this.captureOwner,
  });

  final int index;
  final int answer;
  final List<BattleAnswer> answers;
  final String? explanation;
  final String? captureOwner;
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
    this.territoryOwners = const {},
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
  final Map<String, String> territoryOwners;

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
    Map<String, String>? territoryOwners,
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
        territoryOwners: territoryOwners ?? this.territoryOwners,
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
        if (state.phase != LivePhase.finished &&
            state.phase != LivePhase.cancelled) {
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

  void _onMessage(Map<String, Object?> message) {
    state = applyLiveMessage(state, message, ref.read(localeProvider));
    if (state.phase == LivePhase.finished) {
      ref.invalidate(myBattlesProvider);
      ref.invalidate(profileProvider);
    }
  }

  void answer(int value) {
    final round = state.round;
    if (round == null ||
        state.answered ||
        state.lostConnection ||
        state.phase != LivePhase.round) {
      return;
    }
    _channel?.sink.add(jsonEncode({
      'type': 'answer',
      'round_index': round.index,
      'value': value,
    }));
    state = state.copyWith(answered: true);
  }
}

/// How one server message changes what the live battle screen shows. Kept apart from
/// the socket so it can be tested on its own.
LiveBattleView applyLiveMessage(
  LiveBattleView view,
  Map<String, Object?> message,
  String locale,
) {
  switch (message['type']) {
    case 'state':
      final battle = BattleState.fromJson(message, locale);
      return view.copyWith(
        state: battle,
        territoryOwners: battle.territoryOwners,
        // Reconnecting to a battle that is already over must not say "get ready".
        phase: switch (battle.status) {
          BattleStatus.finished => LivePhase.finished,
          BattleStatus.cancelled => LivePhase.cancelled,
          BattleStatus.waiting => LivePhase.waiting,
          BattleStatus.active =>
            view.phase == LivePhase.connecting ? LivePhase.waiting : view.phase,
        },
      );
    case 'cancelled':
      return view.copyWith(phase: LivePhase.cancelled);
    case 'countdown':
      return view.copyWith(
        phase: LivePhase.countdown,
        countdown: message['seconds']! as int,
      );
    case 'round':
      final deadlineMs = message['deadline_ms'] as int? ?? 15000;
      return view.copyWith(
        phase: LivePhase.round,
        round: BattleRound.fromJson(message, locale),
        deadline: DateTime.now().add(Duration(milliseconds: deadlineMs)),
        answered: message['answered'] as bool? ?? false,
      );
    case 'round_result':
      return view.copyWith(
        phase: LivePhase.roundResult,
        lastResult: LiveRoundResult(
          index: message['index']! as int,
          answer: message['answer']! as int,
          explanation: (message['explanation']
              as Map<String, Object?>?)?[locale] as String?,
          captureOwner: message['capture_owner'] as String?,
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
        territoryOwners:
            (message['territory_owners'] as Map<String, Object?>? ?? const {})
                .map((key, value) => MapEntry(key, value! as String)),
      );
    case 'finished':
      return view.copyWith(
        phase: LivePhase.finished,
        state: BattleState.fromJson(message, locale),
        territoryOwners:
            (message['territory_owners'] as Map<String, Object?>? ?? const {})
                .map((key, value) => MapEntry(key, value! as String)),
      );
  }
  return view;
}

final liveBattleProvider = NotifierProvider.autoDispose
    .family<LiveBattleNotifier, LiveBattleView, String>(LiveBattleNotifier.new);
