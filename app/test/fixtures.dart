import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/core/storage/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, String> _both(String text) => {'ru': text, 'en': text};

Map<String, Object?> _hall(String slug, String number, String title) => {
      'slug': slug,
      'number': number,
      'title': _both(title),
      'blurb': _both('Fixture hall.'),
      'source_url': 'https://example.org/',
      'verified': false,
      'checkin_questions': [
        {'prompt': _both('How many windows?'), 'answer': '3'},
      ],
    };

Map<String, Object?> _card(String id, String hall, int year) => {
      'id': id,
      'type': 'guess_year',
      'hall_slug': hall,
      'prompt': _both('Guess the year for $hall.'),
      'answer_year': year,
      'range_start': 1600,
      'range_end': 1800,
      'source_url': 'https://example.org/',
      'verified': false,
    };

/// A small, stable content bundle so tests do not depend on the real content, which
/// changes as it is researched and verified.
BundledContent fixtureContent() => BundledContent({
      'expeditions': {
        'game': {
          'items': [
            {
              'slug': 'vasily.bow',
              'price': 10,
              'level': 1,
              'name': _both('Bow')
            },
            {
              'slug': 'vasily.top_hat',
              'price': 60,
              'level': 1,
              'name': _both('Top hat')
            },
            {
              'slug': 'vasily.crown',
              'price': 200,
              'level': 1,
              'name': _both('Crown')
            },
          ]
        }
      },
      'stories': [
        for (final location in ['museum', 'home'])
          {
            'id': 'hermitage.$location',
            'museum_id': 'hermitage',
            'museum_name': {'ru': 'Эрмитаж', 'en': 'The Hermitage'},
            'version': 1,
            'location': location,
            'course_slug': 'demo.course',
            'starting_hall': '254',
            'title': _both('Fixture adventure'),
            'steps': [
              {
                'id': 'intro',
                'kind': 'introduction',
                'title': _both('Welcome'),
                'text': _both('Fixture introduction.'),
                'discovery': _both('Ready.'),
                'action': _both('Start')
              },
              {
                'id': 'clue',
                'kind': 'quest',
                'quest_id': 'find-the-crab',
                'title': _both('A clue'),
                'text': _both('Fixture clue.'),
                'discovery': _both('Found.'),
                'action': _both('Continue')
              },
              {
                'id': 'end',
                'kind': 'ending',
                'title': _both('Finished'),
                'text': _both('Fixture ending.'),
                'discovery': _both('Done.'),
                'action': _both('Finish')
              },
            ],
          }
      ],
      'courses': [
        {
          'slug': 'demo.course',
          'place': 'hermitage',
          'title': {'ru': 'Демо-курс', 'en': 'Demo course'},
          'summary': _both('Fixture course.'),
          'estimated_minutes': 45,
          'intro': [
            {
              'heading': _both('Demo intro, part one'),
              'body': _both('Fixture intro.'),
            },
            {
              'heading': _both('Demo intro, part two'),
              'body': _both('Fixture intro.'),
            },
          ],
          'halls': [
            _hall('demo.hall.1', '254', 'Demo hall one'),
            _hall('demo.hall.2', '255', 'Demo hall two'),
            _hall('demo.hall.3', '256', 'Demo hall three'),
          ],
          'quests': [
            {
              'id': 'find-the-crab',
              'hall_slug': 'demo.hall.1',
              'mode': 'hall',
              'prompt': _both('Find the crab. What fell over next to it?'),
              'options': [
                _both('A golden cup'),
                _both('A cat'),
                _both('A hat')
              ],
              'answer_index': 0,
              'story': _both('Crabs were a luxury.'),
              'story_source_url': 'https://example.org/',
              'source_url': 'https://example.org/',
              'verified': false,
            },
            {
              'id': 'spot-the-glasses',
              'hall_slug': 'demo.hall.2',
              'mode': 'anywhere',
              'prompt': _both('What is on her nose?'),
              'options': [_both('Nothing'), _both('Glasses')],
              'answer_index': 1,
              'story': _both('Glasses were rare.'),
              'story_source_url': 'https://example.org/',
              'source_url': 'https://example.org/',
              'verified': false,
            },
          ],
          'exercises': [
            _card('demo-1', 'demo.hall.1', 1700),
            _card('demo-2', 'demo.hall.2', 1650),
            _card('demo-3', 'demo.hall.3', 1750),
          ],
        },
      ],
      'maps': [
        {
          'place': 'hermitage',
          'title': {'ru': 'Схема', 'en': 'Schematic'},
          'source_url': 'https://example.org/',
          'verified': false,
          'width': 4,
          'height': 2,
          'halls': [
            {'number': '254', 'x': 0, 'y': 0, 'w': 1, 'h': 1},
            {'number': '255', 'x': 1, 'y': 0, 'w': 1, 'h': 1},
            {'number': '256', 'x': 2, 'y': 0, 'w': 1, 'h': 1},
            {'number': '999', 'x': 3, 'y': 0, 'w': 1, 'h': 2},
          ],
        },
      ],
    });

final fixtureOverrides = [
  bundledContentProvider.overrideWithValue(fixtureContent()),
  localDatabaseProvider.overrideWith((ref) {
    final database = LocalDatabase(NativeDatabase.memory());
    ref.onDispose(database.close);
    return database;
  }),
];

/// Unmounts the whole app so the local database closes its streams; otherwise the
/// test ends with their clean-up timers still pending.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}
