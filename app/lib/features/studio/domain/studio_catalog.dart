class StudioPalette {
  const StudioPalette(
      {required this.id, required this.title, required this.colors});
  final String id, title;
  final List<int> colors;
}

class StudioBrief {
  const StudioBrief(
      {required this.id,
      required this.title,
      required this.prompt,
      required this.goals});
  final String id, title, prompt;
  final List<String> goals;
}

class StudioPreset {
  const StudioPreset(
      {required this.id,
      required this.title,
      required this.palette,
      required this.objects});
  final String id, title, palette;
  final List<Map<String, Object?>> objects;
}

class StudioCatalog {
  StudioCatalog(Map<String, Object?> json, String locale)
      : palettes = [
          for (final node in (json['palettes'] as List<Object?>)
              .cast<Map<String, Object?>>())
            StudioPalette(
                id: node['id'] as String,
                title:
                    (node['title'] as Map<String, Object?>)[locale] as String,
                colors: [
                  for (final c in node['colors'] as List<Object?>)
                    int.parse('ff${(c as String).substring(1)}', radix: 16)
                ])
        ],
        briefs = [
          for (final node
              in (json['briefs'] as List<Object?>).cast<Map<String, Object?>>())
            StudioBrief(
                id: node['id'] as String,
                title:
                    (node['title'] as Map<String, Object?>)[locale] as String,
                prompt:
                    (node['prompt'] as Map<String, Object?>)[locale] as String,
                goals: (node['goals'] as List<Object?>).cast<String>())
        ],
        presets = [
          for (final node in (json['presets'] as List<Object?>)
              .cast<Map<String, Object?>>())
            StudioPreset(
                id: node['id'] as String,
                title:
                    (node['title'] as Map<String, Object?>)[locale] as String,
                palette: node['palette'] as String,
                objects: (node['objects'] as List<Object?>)
                    .cast<Map<String, Object?>>())
        ],
        referenceIds =
            (json['reference_quests'] as List<Object?>).cast<String>();
  final List<StudioPalette> palettes;
  final List<StudioBrief> briefs;
  final List<StudioPreset> presets;
  final List<String> referenceIds;
}
