class TerritoryRoom {
  TerritoryRoom(Map<String, Object?> json, String locale)
      : number = json['number']! as String,
        title = (json['title']! as Map<String, Object?>)[locale]! as String,
        panoramaUrl = json['panorama_url']! as String,
        explanation =
            (json['explanation']! as Map<String, Object?>)[locale]! as String,
        changes = ((json['picture']! as Map<String, Object?>)['changes']!
            as Map<String, Object?>)[locale]! as String,
        x = json['x']! as int,
        y = json['y']! as int,
        w = json['w']! as int,
        h = json['h']! as int,
        picture = json['picture']! as Map<String, Object?>;
  final String number;
  final String title;
  final String panoramaUrl;
  final String explanation;
  final String changes;
  final int x, y, w, h;
  final Map<String, Object?> picture;
  String get asset => picture['asset']! as String;
  String get author => picture['author']! as String;
  String get license => picture['license']! as String;
  String get sourceUrl => picture['source_url']! as String;
  String get licenseUrl => picture['license_url']! as String;
}

class TerritoryCatalogue {
  TerritoryCatalogue(Map<String, Object?> json, String locale)
      : courseSlug = json['course_slug']! as String,
        place = json['place']! as String,
        rooms = List.unmodifiable([
          for (final room in json['locations']! as List<Object?>)
            TerritoryRoom(room! as Map<String, Object?>, locale)
        ]);
  final String courseSlug;
  final String place;
  final List<TerritoryRoom> rooms;
}
