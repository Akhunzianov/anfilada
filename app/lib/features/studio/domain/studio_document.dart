import 'dart:convert';

enum StudioKind {
  vase,
  pear,
  apple,
  lemon,
  goblet,
  bowl,
  book,
  candle,
  flowers,
  shell
}

double _number(Map<String, Object?> json, String key, double min, double max) {
  final value = json[key];
  if (value is! num || !value.isFinite || value < min || value > max) {
    throw FormatException('Invalid $key');
  }
  return value.toDouble();
}

int _integer(Map<String, Object?> json, String key, int min, int max) {
  final value = json[key];
  if (value is! int || value < min || value > max) {
    throw FormatException('Invalid $key');
  }
  return value;
}

class StudioPoint {
  const StudioPoint(this.x, this.y);
  final double x, y;
  Map<String, Object?> toJson() => {'x': x, 'y': y};
  factory StudioPoint.fromJson(Map<String, Object?> json) =>
      StudioPoint(_number(json, 'x', 0, 1), _number(json, 'y', 0, 1));
}

class StudioObject {
  const StudioObject(
      {required this.id,
      required this.kind,
      required this.x,
      required this.y,
      this.scale = .2,
      this.angle = 0,
      this.color = 0});
  final String id;
  final StudioKind kind;
  final double x, y, scale, angle;
  final int color;
  StudioObject copyWith(
          {String? id,
          double? x,
          double? y,
          double? scale,
          double? angle,
          int? color}) =>
      StudioObject(
          id: id ?? this.id,
          kind: kind,
          x: x ?? this.x,
          y: y ?? this.y,
          scale: scale ?? this.scale,
          angle: angle ?? this.angle,
          color: color ?? this.color);
  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'x': x,
        'y': y,
        'scale': scale,
        'angle': angle,
        'color': color
      };
  factory StudioObject.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final kind = json['kind'];
    if (id is! String ||
        id.isEmpty ||
        id.length > 80 ||
        kind is! String ||
        !StudioKind.values.any((v) => v.name == kind)) {
      throw const FormatException('Invalid object');
    }
    return StudioObject(
        id: id,
        kind: StudioKind.values.byName(kind),
        x: _number(json, 'x', 0, 1),
        y: _number(json, 'y', 0, 1),
        scale: _number(json, 'scale', .08, .42),
        angle: _number(json, 'angle', -3.15, 3.15),
        color: _integer(json, 'color', 0, 5));
  }
}

class StudioStroke {
  StudioStroke(
      {required List<StudioPoint> points,
      required this.color,
      required this.width})
      : points = List.unmodifiable(points);
  final List<StudioPoint> points;
  final int color;
  final double width;
  Map<String, Object?> toJson() => {
        'points': points.map((p) => p.toJson()).toList(),
        'color': color,
        'width': width
      };
  factory StudioStroke.fromJson(Map<String, Object?> json) {
    final points = json['points'];
    if (points is! List<Object?> || points.isEmpty || points.length > 512) {
      throw const FormatException('Invalid stroke');
    }
    return StudioStroke(
        points: points
            .map((p) => StudioPoint.fromJson(p as Map<String, Object?>))
            .toList(),
        color: _integer(json, 'color', 0, 5),
        width: _number(json, 'width', .002, .025));
  }
}

class StudioDocument {
  StudioDocument(
      {required this.title,
      required this.palette,
      required this.light,
      required this.intensity,
      required this.warmth,
      required this.frame,
      required this.backdrop,
      required this.cloth,
      required List<StudioObject> objects,
      required List<StudioStroke> strokes})
      : objects = List.unmodifiable(objects),
        strokes = List.unmodifiable(strokes);
  factory StudioDocument.empty() => StudioDocument(
      title: '',
      palette: 'nocturne',
      light: .22,
      intensity: .72,
      warmth: .6,
      frame: 'gold',
      backdrop: 'window',
      cloth: true,
      objects: const [],
      strokes: const []);
  final String title, palette, frame, backdrop;
  final double light, intensity, warmth;
  final bool cloth;
  final List<StudioObject> objects;
  final List<StudioStroke> strokes;
  StudioDocument copyWith(
          {String? title,
          String? palette,
          double? light,
          double? intensity,
          double? warmth,
          String? frame,
          String? backdrop,
          bool? cloth,
          List<StudioObject>? objects,
          List<StudioStroke>? strokes}) =>
      StudioDocument(
          title: title ?? this.title,
          palette: palette ?? this.palette,
          light: light ?? this.light,
          intensity: intensity ?? this.intensity,
          warmth: warmth ?? this.warmth,
          frame: frame ?? this.frame,
          backdrop: backdrop ?? this.backdrop,
          cloth: cloth ?? this.cloth,
          objects: objects ?? this.objects,
          strokes: strokes ?? this.strokes);
  Map<String, Object?> toJson() => {
        'version': 1,
        'title': title,
        'palette': palette,
        'light': light,
        'intensity': intensity,
        'warmth': warmth,
        'frame': frame,
        'backdrop': backdrop,
        'cloth': cloth,
        'objects': objects.map((o) => o.toJson()).toList(),
        'strokes': strokes.map((s) => s.toJson()).toList()
      };
  factory StudioDocument.decode(String text) {
    try {
      return StudioDocument.fromJson(jsonDecode(text) as Map<String, Object?>);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Invalid artwork');
    }
  }
  factory StudioDocument.fromJson(Map<String, Object?> json) {
    final objects = json['objects'];
    final strokes = json['strokes'];
    if (json['version'] != 1 ||
        json['title'] is! String ||
        (json['title'] as String).length > 80 ||
        json['palette'] is! String ||
        !const ['nocturne', 'terracotta', 'lagoon', 'lavender', 'graphite']
            .contains(json['palette']) ||
        !const ['gold', 'wood', 'none'].contains(json['frame']) ||
        !const ['window', 'arch', 'plain'].contains(json['backdrop']) ||
        json['cloth'] is! bool ||
        objects is! List<Object?> ||
        objects.length > 24 ||
        strokes is! List<Object?> ||
        strokes.length > 80) {
      throw const FormatException('Invalid composition');
    }
    final parsed = objects
        .map((o) => StudioObject.fromJson(o as Map<String, Object?>))
        .toList();
    if (parsed.map((o) => o.id).toSet().length != parsed.length) {
      throw const FormatException('Duplicate object');
    }
    return StudioDocument(
        title: json['title'] as String,
        palette: json['palette'] as String,
        light: _number(json, 'light', 0, 1),
        intensity: _number(json, 'intensity', 0, 1),
        warmth: _number(json, 'warmth', 0, 1),
        frame: json['frame'] as String,
        backdrop: json['backdrop'] as String,
        cloth: json['cloth'] as bool,
        objects: parsed,
        strokes: strokes
            .map((s) => StudioStroke.fromJson(s as Map<String, Object?>))
            .toList());
  }
}
