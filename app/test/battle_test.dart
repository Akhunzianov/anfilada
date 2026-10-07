import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/features/battles/battle_providers.dart';

import 'fixtures.dart';

Map<String, Object?> _state({
  String status = 'active',
  List<Map<String, Object?>>? rounds,
  String? result,
}) =>
    {
      'code': 'ABC234',
      'mode': 'async',
      'status': status,
      'course_slug': 'demo.course',
      'me': 'u1',
      'winner_user_id': null,
      'result': result,
      'players': [
        {
          'user_id': 'u1',
          'display_name': 'Nina',
          'score': 80,
          'finished': false
        },
        {
          'user_id': 'u2',
          'display_name': 'Petya',
          'score': 100,
          'finished': false
        },
      ],
      'rounds': rounds ??
          [
            {
              'index': 0,
              'kind': 'year',
              'prompt': {'ru': 'Год?', 'en': 'Year?'},
              'range_start': 1600,
              'range_end': 1700,
              'picture': 'rembrandt-flora.jpg',
              'resolved': true,
              'answer': 1634,
              'answered_by': ['u1', 'u2'],
              'answers': [
                {'user_id': 'u1', 'value': 1644, 'points': 80},
                {'user_id': 'u2', 'value': 1634, 'points': 100},
              ],
            },
            {
              'index': 1,
              'kind': 'choice',
              'prompt': {'ru': 'Что?', 'en': 'What?'},
              'options': [
                {'ru': 'Очки', 'en': 'Glasses'},
                {'ru': 'Ничего', 'en': 'Nothing'},
              ],
              'resolved': false,
              'answered_by': ['u2'],
            },
          ],
    };

void main() {
  test('a battle state parses, in the chosen language', () {
    final battle = BattleState.fromJson(_state(), 'en');

    expect(battle.mode, BattleMode.turnBased);
    expect(battle.status, BattleStatus.active);
    expect(battle.myPlayer?.displayName, 'Nina');
    expect(battle.opponent?.displayName, 'Petya');
    expect(battle.rounds[0].isYear, isTrue);
    expect(battle.rounds[0].answers.last.points, 100);
    expect(battle.rounds[1].options, ['Glasses', 'Nothing']);
  });

  test('an unresolved round keeps its answer hidden', () {
    final round = BattleState.fromJson(_state(), 'en').rounds[1];
    expect(round.resolved, isFalse);
    expect(round.answer, isNull);
    expect(round.answers, isEmpty);
  });

  test("the next round is the first one I haven't answered", () {
    final battle = BattleState.fromJson(_state(), 'en');
    expect(battle.nextRoundForMe?.index, 1,
        reason: 'my opponent answering round 2 must not skip it for me');
  });

  test('the demo client says battles need the server', () {
    final api = StubApiClient(content: fixtureContent());
    expect(
      api.createBattle('demo.course', BattleMode.live),
      throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'server_required')),
    );
    expect(api.liveBattleUri('ABC234'), isNull);
  });

  group('live messages', () {
    Map<String, Object?> msg(String type, [Map<String, Object?>? extra]) =>
        {'type': type, ...?extra};

    test(
        'territory results replace ownership, so recapture lowers the old score',
        () {
      final view = applyLiveMessage(
          const LiveBattleView(
              territoryOwners: {'195': 'u1'}, totals: {'u1': 1, 'u2': 0}),
          msg('round_result', {
            'index': 6,
            'answer': 0,
            'answers': [],
            'totals': {'u1': 0, 'u2': 1},
            'territory_owners': {'195': 'u2'},
            'capture_owner': 'u2',
            'explanation': {
              'ru': 'Сравни колонны.',
              'en': 'Compare the columns.'
            },
          }),
          'en');
      expect(view.territoryOwners, {'195': 'u2'});
      expect(view.totals, {'u1': 0, 'u2': 1});
      expect(view.lastResult?.captureOwner, 'u2');
      expect(view.lastResult?.explanation, 'Compare the columns.');
    });

    test(
        'territory state restores ownership and finished result after reconnect',
        () {
      final view = applyLiveMessage(
          const LiveBattleView(),
          msg('state', {
            ..._state(status: 'finished', result: 'lost'),
            'variant': 'territory',
            'territory_owners': {'195': 'u2', '198': 'u1'},
          }),
          'ru');
      expect(view.phase, LivePhase.finished);
      expect(view.state?.variant, 'territory');
      expect(view.territoryOwners, {'195': 'u2', '198': 'u1'});
    });

    test('a resumed round keeps its submitted answer and remaining time', () {
      final before = DateTime.now();
      final view = applyLiveMessage(
        const LiveBattleView(),
        msg('round', {
          'index': 2,
          'kind': 'year',
          'prompt': {'ru': 'Год?', 'en': 'Year?'},
          'deadline_ms': 3000,
          'answered': true,
        }),
        'en',
      );
      expect(view.phase, LivePhase.round);
      expect(view.round?.index, 2);
      expect(view.round?.answer, isNull);
      expect(view.answered, isTrue);
      expect(view.deadline!.isBefore(before.add(const Duration(seconds: 3))),
          isFalse);
      expect(
          view.deadline!
              .isAfter(DateTime.now().add(const Duration(seconds: 3))),
          isFalse);
    });

    test('reopening a finished battle shows the result, not "get ready"', () {
      final view = applyLiveMessage(
        const LiveBattleView(),
        msg('state', _state(status: 'finished', result: 'won')),
        'en',
      );
      expect(view.phase, LivePhase.finished);
      expect(view.state?.result, 'won');
    });

    test('the countdown follows each tick the server sends', () {
      var view = const LiveBattleView(phase: LivePhase.waiting);
      final seen = <int>[];
      for (final s in [3, 2, 1]) {
        view = applyLiveMessage(view, msg('countdown', {'seconds': s}), 'en');
        seen.add(view.countdown);
      }
      expect(seen, [3, 2, 1]);
    });

    test('a round result keeps the right answer to show', () {
      final view = applyLiveMessage(
        const LiveBattleView(phase: LivePhase.round),
        msg('round_result', {
          'index': 0,
          'answer': 1634,
          'answers': [
            {'user_id': 'u1', 'value': 1634, 'points': 140},
          ],
          'totals': {'u1': 140},
        }),
        'en',
      );
      expect(view.phase, LivePhase.roundResult);
      expect(view.lastResult?.answer, 1634);
      expect(view.totals['u1'], 140);
    });

    test('a cancelled battle says so', () {
      final view = applyLiveMessage(
          const LiveBattleView(phase: LivePhase.waiting),
          msg('cancelled'),
          'en');
      expect(view.phase, LivePhase.cancelled);
    });
  });
}
