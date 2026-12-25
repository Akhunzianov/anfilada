/// Plain immutable models shared across features. No framework imports here.
library;

enum VisitMode { physical, virtual }

/// A freely licensed image of a work, bundled with the app. Its author and licence
/// travel with it so every place that shows it can credit it.
class Picture {
  const Picture({
    required this.asset,
    required this.caption,
    required this.author,
    required this.license,
    required this.sourceUrl,
  });

  final String asset;
  final String caption;
  final String author;
  final String license;
  final String sourceUrl;
}

class Hall {
  const Hall({
    required this.slug,
    required this.number,
    required this.position,
    required this.title,
    required this.blurb,
    required this.visited,
    required this.sourceUrl,
    this.panoramaUrl,
    this.verified = false,
    this.pictures = const [],
  });

  factory Hall.fromJson(Map<String, Object?> json) => Hall(
        slug: json['slug']! as String,
        number: json['number']! as String,
        position: json['position']! as int,
        title: json['title']! as String,
        blurb: json['blurb']! as String,
        visited: json['visited']! as bool,
        sourceUrl: json['source_url'] as String? ?? '',
        panoramaUrl: json['panorama_url'] as String?,
        // Defaults to false: content whose provenance we cannot see is treated as
        // unverified, never the other way round.
        verified: json['verified'] as bool? ?? false,
      );

  final String slug;
  final String number;
  final int position;
  final String title;
  final String blurb;
  final bool visited;
  final String sourceUrl;
  final String? panoramaUrl;

  /// Whether a human has checked this hall's text against the museum's own published
  /// sources. False content still renders, but behind a banner — see
  /// docs/content-authoring.md.
  final bool verified;

  /// Works that hang here; the first leads the hall's card.
  final List<Picture> pictures;

  Hall copyWith({bool? visited}) => Hall(
        slug: slug,
        number: number,
        position: position,
        title: title,
        blurb: blurb,
        visited: visited ?? this.visited,
        sourceUrl: sourceUrl,
        panoramaUrl: panoramaUrl,
        verified: verified,
        pictures: pictures,
      );
}

/// One card of the pre-visit priming lesson.
class IntroSection {
  const IntroSection({required this.heading, required this.body, this.picture});

  factory IntroSection.fromJson(Map<String, Object?> json) => IntroSection(
        heading: json['heading']! as String,
        body: json['body']! as String,
      );

  final String heading;
  final String body;
  final Picture? picture;
}

class Course {
  const Course({
    required this.slug,
    required this.place,
    required this.title,
    required this.summary,
    required this.estimatedMinutes,
    required this.halls,
    this.intro = const [],
    this.cover,
  });

  factory Course.fromJson(Map<String, Object?> json) => Course(
        slug: json['slug']! as String,
        place: json['place']! as String,
        title: json['title']! as String,
        summary: json['summary']! as String,
        estimatedMinutes: json['estimated_minutes']! as int,
        halls: (json['halls'] as List<Object?>? ?? const [])
            .map((e) => Hall.fromJson(e! as Map<String, Object?>))
            .toList(),
        // The backend does not serve the intro yet, so it is optional on the wire.
        intro: (json['intro'] as List<Object?>? ?? const [])
            .map((e) => IntroSection.fromJson(e! as Map<String, Object?>))
            .toList(),
      );

  final String slug;
  final String place;
  final String title;
  final String summary;
  final int estimatedMinutes;
  final List<Hall> halls;
  final List<IntroSection> intro;
  final Picture? cover;

  int get visitedCount => halls.where((h) => h.visited).length;

  /// True if any hall in the course is still unverified, which is what the UI banners on.
  bool get hasUnverifiedContent => halls.any((h) => !h.verified);

  double get progress => halls.isEmpty ? 0 : visitedCount / halls.length;

  Course copyWith({List<Hall>? halls}) => Course(
        slug: slug,
        place: place,
        title: title,
        summary: summary,
        estimatedMinutes: estimatedMinutes,
        halls: halls ?? this.halls,
        intro: intro,
        cover: cover,
      );
}

class Profile {
  const Profile({
    required this.displayName,
    required this.xp,
    required this.coins,
    required this.hallsVisited,
    required this.equippedSkin,
  });

  factory Profile.fromJson(Map<String, Object?> json) {
    final balances = json['balances']! as Map<String, Object?>;
    return Profile(
      displayName: json['display_name']! as String,
      xp: balances['xp']! as int,
      coins: balances['coins']! as int,
      hallsVisited: json['halls_visited']! as int,
      equippedSkin: json['equipped_skin']! as String,
    );
  }

  final String displayName;
  final int xp;
  final int coins;
  final int hallsVisited;
  final String equippedSkin;
}

/// A user action recorded locally first and synced later. The idempotency key is
/// generated on the device so that a retry after losing signal cannot double-award.
/// See docs/adr/0002-offline-first.md.
enum OutboxKind { checkin, quest }

class OutboxEvent {
  const OutboxEvent({
    required this.hallSlug,
    required this.mode,
    required this.occurredAt,
    required this.idempotencyKey,
    this.answer,
    this.kind = OutboxKind.checkin,
    this.questId,
    this.answerIndex,
  });

  /// The hall a check-in is for, or the hall a quest is set in.
  final String hallSlug;
  final VisitMode mode;
  final DateTime occurredAt;
  final String idempotencyKey;
  final String? answer;
  final OutboxKind kind;

  /// Set for quest events only.
  final String? questId;
  final int? answerIndex;

  Map<String, Object?> toJson() => switch (kind) {
        OutboxKind.checkin => {
            'kind': 'checkin',
            'hall_slug': hallSlug,
            'mode': mode.name,
            'answer': answer,
            'occurred_at': occurredAt.toUtc().toIso8601String(),
            'idempotency_key': idempotencyKey,
          },
        OutboxKind.quest => {
            'kind': 'quest',
            'quest_id': questId,
            'answer_index': answerIndex,
            'occurred_at': occurredAt.toUtc().toIso8601String(),
            'idempotency_key': idempotencyKey,
          },
      };
}

enum QuestMode { hall, anywhere }

/// A playful task: find something in a hall, or spot it in a picture. Solving it
/// unlocks a short true story. See docs/adr/0006-kids-quests-and-battles.md.
class Quest {
  const Quest({
    required this.id,
    required this.hallSlug,
    required this.mode,
    required this.prompt,
    this.photoDescription,
    required this.options,
    required this.answerIndex,
    required this.story,
    required this.storySourceUrl,
    this.picture,
  });

  final String? photoDescription;
  final String id;
  final String hallSlug;
  final QuestMode mode;
  final String prompt;
  final List<String> options;
  final int answerIndex;
  final String story;
  final String storySourceUrl;
  final Picture? picture;
}

class ShopItem {
  const ShopItem(
      {required this.slug, required this.price, required this.owned});

  factory ShopItem.fromJson(Map<String, Object?> json) => ShopItem(
        slug: json['slug']! as String,
        price: json['price']! as int,
        owned: json['owned']! as bool,
      );

  final String slug;
  final int price;
  final bool owned;
}

/// The shop as the server sees it. Prices come from the server; the app never decides
/// what anything costs.
class ShopState {
  const ShopState({
    required this.items,
    required this.equipped,
    required this.coins,
  });

  factory ShopState.fromJson(Map<String, Object?> json) => ShopState(
        items: (json['items']! as List<Object?>)
            .map((e) => ShopItem.fromJson(e! as Map<String, Object?>))
            .toList(),
        equipped: json['equipped']! as String,
        coins: json['coins']! as int,
      );

  final List<ShopItem> items;
  final String equipped;
  final int coins;
}

/// A "guess the year" exercise about one hall. The deck is built only from halls the
/// user actually visited — see content/schema/exercise.schema.json.
class ReviewCard {
  const ReviewCard({
    required this.id,
    required this.hallSlug,
    required this.prompt,
    required this.answerYear,
    required this.rangeStart,
    required this.rangeEnd,
    this.verified = false,
    this.picture,
  });

  factory ReviewCard.fromJson(Map<String, Object?> json) => ReviewCard(
        id: json['id']! as String,
        hallSlug: json['hall_slug']! as String,
        prompt: json['prompt']! as String,
        answerYear: json['answer_year']! as int,
        rangeStart: json['range_start']! as int,
        rangeEnd: json['range_end']! as int,
        verified: json['verified'] as bool? ?? false,
      );

  final String id;
  final String hallSlug;
  final String prompt;
  final int answerYear;
  final int rangeStart;
  final int rangeEnd;
  final bool verified;

  /// The work the question is about.
  final Picture? picture;
}

/// One hall's box on a schematic floor map, in grid units.
class MapHall {
  const MapHall({
    required this.number,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.name,
  });

  final String number;
  final String? name;
  final int x;
  final int y;
  final int w;
  final int h;
}

class MapLabel {
  const MapLabel({required this.text, required this.x, required this.y});

  final String text;
  final int x;
  final int y;
}

/// A floor map: hall boxes over our own schematic grid, or over a plan image whose
/// pixels the boxes are measured in.
class PlaceMap {
  const PlaceMap({
    required this.title,
    required this.width,
    required this.height,
    required this.halls,
    required this.labels,
    required this.verified,
    this.imageAsset,
    this.attribution,
  });

  final String title;

  /// Grid columns and rows, or the plan image's size in pixels.
  final int width;
  final int height;
  final String? imageAsset;
  final String? attribution;
  final List<MapHall> halls;
  final List<MapLabel> labels;
  final bool verified;
}

enum BattleMode { turnBased, live }

enum BattleStatus { waiting, active, finished, cancelled }

class BattleAnswer {
  const BattleAnswer({
    required this.userId,
    required this.value,
    required this.points,
  });

  factory BattleAnswer.fromJson(Map<String, Object?> json) => BattleAnswer(
        userId: json['user_id']! as String,
        value: json['value']! as int,
        points: json['points']! as int,
      );

  final String userId;
  final int value;
  final int points;
}

enum BattleFormat {
  classic,
  detail,
  restore,
  flash,
  compare,
  dates;

  static BattleFormat parse(String? value) => values
      .firstWhere((format) => format.name == value, orElse: () => classic);
}

/// One round of a battle. The right answer and both players' answers are only known
/// once the round is resolved; until then the server keeps them back.
class BattleRound {
  const BattleRound({
    required this.index,
    required this.isYear,
    required this.prompt,
    required this.options,
    required this.resolved,
    required this.answeredBy,
    required this.answers,
    this.rangeStart,
    this.rangeEnd,
    this.pictureFile,
    this.pictureChoices = const [],
    this.format = BattleFormat.classic,
    this.previewMs = 3000,
    this.gap,
    this.tiles = const [],
    this.answer,
    this.explanation,
    this.captureOwner,
  });

  factory BattleRound.fromJson(Map<String, Object?> json, String locale) {
    String pick(Object? localised) =>
        (localised! as Map<String, Object?>)[locale]! as String;
    return BattleRound(
      index: json['index']! as int,
      isYear: json['kind'] == 'year',
      prompt: pick(json['prompt']),
      options: [
        for (final option in json['options'] as List<Object?>? ?? const [])
          pick(option),
      ],
      rangeStart: json['range_start'] as int?,
      rangeEnd: json['range_end'] as int?,
      pictureFile: json['picture'] as String?,
      pictureChoices: (json['picture_choices'] as List<Object?>? ?? const [])
          .cast<String>(),
      format: BattleFormat.parse(json['variant'] as String?),
      previewMs: json['preview_ms'] as int? ?? 3000,
      gap: json['gap'] as int?,
      tiles: (json['tiles'] as List<Object?>? ?? const []).cast<int>(),
      resolved: json['resolved'] as bool? ?? false,
      answer: json['answer'] as int?,
      explanation:
          json['explanation'] == null ? null : pick(json['explanation']),
      captureOwner: json['capture_owner'] as String?,
      answeredBy: {
        for (final id in json['answered_by'] as List<Object?>? ?? const [])
          id! as String,
      },
      answers: [
        for (final a in json['answers'] as List<Object?>? ?? const [])
          BattleAnswer.fromJson(a! as Map<String, Object?>),
      ],
    );
  }

  final int index;

  /// A guess-the-year round (slider) rather than a multiple-choice one.
  final bool isYear;
  final String prompt;
  final List<String> options;
  final int? rangeStart;
  final int? rangeEnd;
  final String? pictureFile;
  final List<String> pictureChoices;
  final BattleFormat format;
  final int previewMs;
  final int? gap;
  final List<int> tiles;
  final bool resolved;
  final int? answer;
  final String? explanation;
  final String? captureOwner;
  final Set<String> answeredBy;
  final List<BattleAnswer> answers;
}

class BattlePlayer {
  const BattlePlayer({
    required this.userId,
    required this.displayName,
    required this.score,
    required this.finished,
  });

  factory BattlePlayer.fromJson(Map<String, Object?> json) => BattlePlayer(
        userId: json['user_id']! as String,
        displayName: json['display_name'] as String? ?? '',
        score: json['score'] as int? ?? 0,
        finished: json['finished'] as bool? ?? false,
      );

  final String userId;
  final String displayName;
  final int score;
  final bool finished;
}

class Rematch {
  const Rematch({this.requestedBy, this.code});
  factory Rematch.fromJson(Map<String, Object?> data) => Rematch(
      requestedBy: data['requested_by'] as String?,
      code: data['code'] as String?);
  final String? requestedBy;
  final String? code;
}

class BattleState {
  const BattleState({
    required this.code,
    required this.mode,
    required this.status,
    required this.courseSlug,
    required this.rounds,
    required this.players,
    required this.me,
    this.winnerUserId,
    this.result,
    this.variant = 'classic',
    this.rematch = const Rematch(),
    this.territoryOwners = const {},
  });

  factory BattleState.fromJson(Map<String, Object?> json, String locale) =>
      BattleState(
        code: json['code']! as String,
        mode: json['mode'] == 'live' ? BattleMode.live : BattleMode.turnBased,
        status: switch (json['status']) {
          'active' => BattleStatus.active,
          'finished' => BattleStatus.finished,
          'cancelled' => BattleStatus.cancelled,
          _ => BattleStatus.waiting,
        },
        courseSlug: json['course_slug']! as String,
        rounds: [
          for (final r in json['rounds'] as List<Object?>? ?? const [])
            BattleRound.fromJson(r! as Map<String, Object?>, locale),
        ],
        players: [
          for (final p in json['players'] as List<Object?>? ?? const [])
            BattlePlayer.fromJson(p! as Map<String, Object?>),
        ],
        me: json['me']! as String,
        winnerUserId: json['winner_user_id'] as String?,
        result: json['result'] as String?,
        variant: json['variant'] as String? ?? 'classic',
        rematch: Rematch.fromJson(
            json['rematch'] as Map<String, Object?>? ?? const {}),
        territoryOwners:
            (json['territory_owners'] as Map<String, Object?>? ?? const {})
                .map((key, value) => MapEntry(key, value! as String)),
      );

  final String code;
  final BattleMode mode;
  final BattleStatus status;
  final String courseSlug;
  final List<BattleRound> rounds;
  final List<BattlePlayer> players;

  /// The current user's id, so the client knows which player it is.
  final String me;
  final String? winnerUserId;

  /// "won", "lost" or "draw" once finished.
  final String? result;
  final String variant;
  final Rematch rematch;
  final Map<String, String> territoryOwners;

  BattlePlayer? get myPlayer {
    for (final p in players) {
      if (p.userId == me) return p;
    }
    return null;
  }

  BattlePlayer? get opponent {
    for (final p in players) {
      if (p.userId != me) return p;
    }
    return null;
  }

  /// The first round the current user has not answered yet.
  BattleRound? get nextRoundForMe {
    for (final round in rounds) {
      if (!round.answeredBy.contains(me)) return round;
    }
    return null;
  }
}
