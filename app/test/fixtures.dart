import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';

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
];
