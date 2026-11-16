import 'dart:convert';

import 'models.dart';

/// Content shipped inside the app, exported from content/ by
/// tools/export_app_content.py. Both locales are kept so the language can switch
/// without a download, and it is all available with no signal.
class BundledContent {
  BundledContent(this._json);

  factory BundledContent.fromJsonString(String text) =>
      BundledContent(jsonDecode(text) as Map<String, Object?>);

  final Map<String, Object?> _json;

  static const String bundlePath = 'assets/content.json';

  List<Map<String, Object?>> get missionDocuments => _list(_json, 'missions');
  List<Map<String, Object?>> get storyDocuments => _list(_json, 'stories');
  Map<String, Object?> get expeditionDocument =>
      _json['expeditions'] as Map<String, Object?>? ?? const {};
  Map<String, Object?> get studioDocument =>
      _json['studio'] as Map<String, Object?>;
  Map<String, Object?> get panoramaDocument =>
      _json['panoramas']! as Map<String, Object?>;
  Map<String, Object?>? panoramaFor(String museumId) {
    final collections = _json['panorama_collections'] as Map<String, Object?>?;
    return collections?[museumId] as Map<String, Object?>?;
  }

  Map<String, Object?> get territoryDocument =>
      _json['territory'] as Map<String, Object?>;

  List<Map<String, Object?>> get _courses =>
      (_json['courses']! as List<Object?>).cast<Map<String, Object?>>();

  List<Map<String, Object?>> _list(Map<String, Object?> node, String key) =>
      (node[key] as List<Object?>? ?? const []).cast<Map<String, Object?>>();

  static Picture? _picture(Object? json, String locale) {
    if (json is! Map<String, Object?>) return null;
    return Picture(
      asset: json['asset']! as String,
      caption: _pick(json['caption'], locale),
      author: json['author']! as String,
      license: json['license']! as String,
      sourceUrl: json['source_url']! as String,
    );
  }

  static String _pick(Object? localised, String locale) {
    final text = localised! as Map<String, Object?>;
    return text[locale]! as String;
  }

  Map<String, Object?>? _courseJson(String slug) {
    for (final course in _courses) {
      if (course['slug'] == slug) return course;
    }
    return null;
  }

  Map<String, Object?>? _hallJson(String hallSlug) {
    for (final course in _courses) {
      for (final hall in _list(course, 'halls')) {
        if (hall['slug'] == hallSlug) return hall;
      }
    }
    return null;
  }

  List<String> get courseSlugs =>
      [for (final course in _courses) course['slug']! as String];

  Course? course(String slug, String locale, Set<String> visited) {
    final json = _courseJson(slug);
    if (json == null) return null;
    final halls = _list(json, 'halls');
    return Course(
      slug: slug,
      place: json['place']! as String,
      title: _pick(json['title'], locale),
      summary: _pick(json['summary'], locale),
      estimatedMinutes: json['estimated_minutes']! as int,
      cover: _picture(json['cover'], locale),
      intro: [
        for (final section in _list(json, 'intro'))
          IntroSection(
            heading: _pick(section['heading'], locale),
            body: _pick(section['body'], locale),
            picture: _picture(section['picture'], locale),
          ),
      ],
      halls: [
        for (final (i, hall) in halls.indexed)
          Hall(
            slug: hall['slug']! as String,
            number: hall['number']! as String,
            position: i + 1,
            title: _pick(hall['title'], locale),
            blurb: _pick(hall['blurb'], locale),
            visited: visited.contains(hall['slug']),
            sourceUrl: hall['source_url']! as String,
            panoramaUrl: hall['panorama_url'] as String?,
            verified: hall['verified']! as bool,
            pictures: [
              for (final p in _list(hall, 'pictures'))
                if (_picture(p, locale) case final picture?) picture,
            ],
          ),
      ],
    );
  }

  List<String> checkinPrompts(String hallSlug, String locale) => [
        for (final q
            in _list(_hallJson(hallSlug) ?? const {}, 'checkin_questions'))
          _pick(q['prompt'], locale),
      ];

  /// Every accepted answer for the hall, normalised the way the server compares them.
  Set<String> checkinAnswers(String hallSlug) => {
        for (final q
            in _list(_hallJson(hallSlug) ?? const {}, 'checkin_questions'))
          normaliseAnswer(q['answer']! as String),
      };

  static String normaliseAnswer(String answer) => answer.trim().toLowerCase();

  /// Guess-the-year exercises; the app has no renderer for the other types yet.
  List<ReviewCard> exercises(String courseSlug, String locale) {
    final json = _courseJson(courseSlug);
    if (json == null) return const [];
    return [
      for (final ex in _list(json, 'exercises'))
        if (ex['type'] == 'guess_year')
          ReviewCard(
            id: ex['id']! as String,
            hallSlug: ex['hall_slug']! as String,
            prompt: _pick(ex['prompt'], locale),
            answerYear: ex['answer_year']! as int,
            rangeStart: ex['range_start']! as int,
            rangeEnd: ex['range_end']! as int,
            verified: ex['verified']! as bool,
            picture: _picture(ex['picture'], locale),
          ),
    ];
  }

  List<Quest> quests(String courseSlug, String locale) {
    final json = _courseJson(courseSlug);
    if (json == null) return const [];
    return [
      for (final q in _list(json, 'quests'))
        Quest(
          id: q['id']! as String,
          hallSlug: q['hall_slug']! as String,
          mode: q['mode'] == 'anywhere' ? QuestMode.anywhere : QuestMode.hall,
          prompt: _pick(q['prompt'], locale),
          photoDescription: q['photo_description'] == null
              ? null
              : _pick(q['photo_description'], locale),
          options: [
            for (final option in q['options']! as List<Object?>)
              _pick(option, locale),
          ],
          answerIndex: q['answer_index']! as int,
          story: _pick(q['story'], locale),
          storySourceUrl: q['story_source_url']! as String,
          picture: _picture(q['picture'], locale),
        ),
    ];
  }

  Quest? quest(String questId, String locale) {
    for (final slug in courseSlugs) {
      for (final quest in quests(slug, locale)) {
        if (quest.id == questId) return quest;
      }
    }
    return null;
  }

  /// A bundled picture by its file name, e.g. for a battle round that names one.
  Picture? pictureByFile(String file, String locale) {
    Picture? found;
    void look(Object? node) {
      if (found != null) return;
      if (node is Map<String, Object?>) {
        if (node['asset'] == 'assets/pictures/$file') {
          found = _picture(node, locale);
          return;
        }
        node.values.forEach(look);
      } else if (node is List<Object?>) {
        node.forEach(look);
      }
    }

    look(_json['courses']);
    return found;
  }

  PlaceMap? map(String place, String locale) {
    for (final json in _list(_json, 'maps')) {
      if (json['place'] != place) continue;
      final image = json['image'] as Map<String, Object?>?;
      return PlaceMap(
        title: _pick(json['title'], locale),
        imageAsset: image?['asset'] as String?,
        attribution: image == null ? null : _pick(image['attribution'], locale),
        width: json['width']! as int,
        height: json['height']! as int,
        verified: json['verified']! as bool,
        halls: [
          for (final box in _list(json, 'halls'))
            MapHall(
              number: box['number']! as String,
              name: box['name'] == null ? null : _pick(box['name'], locale),
              x: box['x']! as int,
              y: box['y']! as int,
              w: box['w']! as int,
              h: box['h']! as int,
            ),
        ],
        labels: [
          for (final label in _list(json, 'labels'))
            MapLabel(
              text: _pick(label['text'], locale),
              x: label['x']! as int,
              y: label['y']! as int,
            ),
        ],
      );
    }
    return null;
  }
}
