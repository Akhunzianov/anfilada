import 'dart:convert';
import 'package:anfilada/core/guest_transfer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('guest transfer preserves confirmed account day rewards', () async {
    SharedPreferences.setMockInitialValues({
      'anfilada.adventure.game.guest': jsonEncode({
        'events': [
          {
            'idempotency_key': 'guest-event',
            'task_id': 'task',
            'answers': [1]
          }
        ],
        'active_day_rewards': [3, 7]
      }),
      'anfilada.adventure.game.alice': jsonEncode({
        'events': [],
        'pending': [],
        'coins': 20,
        'xp': 100,
        'active_day_rewards': [3]
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    await transferGuestProgress(prefs, 'alice');
    final game = jsonDecode(prefs.getString('anfilada.adventure.game.alice')!)
        as Map<String, Object?>;
    expect(game['active_day_rewards'], [3]);
    expect(game['coins'], 20);
  });
  test('task events keep original keys and balances await server validation',
      () async {
    SharedPreferences.setMockInitialValues({
      'anfilada.adventure.game.guest': jsonEncode({
        'events': [
          {
            'idempotency_key': 'original',
            'task_id': 'task',
            'answers': [1]
          }
        ],
        'xp': 999,
        'coins': 999
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    await transferGuestProgress(prefs, 'alice');
    await transferGuestProgress(prefs, 'alice');
    final game = jsonDecode(prefs.getString('anfilada.adventure.game.alice')!)
        as Map<String, Object?>;
    expect(game['xp'], 0);
    expect(game['coins'], 0);
    expect((game['pending'] as List<Object?>).single,
        containsPair('idempotency_key', 'original'));
  });
  test(
      'transfer keeps account checkpoints, excludes balances and cannot switch owner',
      () async {
    SharedPreferences.setMockInitialValues({
      'anfilada.story.v2.guest.hermitage.home.1': 'guest-home',
      'anfilada.story.v2.guest.hermitage.museum.1': 'guest-museum',
      'anfilada.story.v2.alice.hermitage.home.1': 'account-home',
      'anfilada.adventure.game.guest': jsonEncode({'coins': 100}),
    });
    final prefs = await SharedPreferences.getInstance();
    await transferGuestProgress(prefs, 'alice');
    await transferGuestProgress(prefs, 'alice');
    expect(prefs.getString('anfilada.story.v2.alice.hermitage.home.1'),
        'account-home');
    expect(prefs.getString('anfilada.story.v2.alice.hermitage.museum.1'),
        'guest-museum');
    expect(prefs.getString('anfilada.adventure.game.alice'), isNull);
    await expectLater(transferGuestProgress(prefs, 'bob'), throwsStateError);
  });
}
