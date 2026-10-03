import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';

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
}
