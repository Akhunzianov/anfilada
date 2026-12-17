import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';

const restorationFiles = [
  'rembrandt-flora.jpg',
  'terbrugghen-concert.jpg',
  'dou-old-woman-reading.jpg'
];
const dustColumns = 8, dustRows = 10, dustCount = dustColumns * dustRows;

class Restoration {
  Restoration(
      {required this.holes,
      required this.seed,
      this.cleaned = const {},
      this.coloured = false,
      this.repaired = 0,
      this.before = false,
      this.missed = false,
      this.failed = false});
  final List<int> holes;
  final int seed, repaired;
  final Set<int> cleaned;
  final bool coloured, before, missed, failed;
  bool get clean => cleaned.length == dustCount;
  bool get done => repaired == holes.length;
  int get stage => !clean
      ? 0
      : !coloured
          ? 1
          : done
              ? 3
              : 2;
  List<int> get choices {
    final target = coloured ? holes[repaired] : 0;
    return [target, (target + 1) % 12, (target + (coloured ? 5 : 2)) % 12]
      ..shuffle(Random(seed + repaired + stage));
  }

  Restoration copy(
          {Set<int>? cleaned,
          bool? coloured,
          int? repaired,
          bool before = false,
          bool missed = false,
          bool? failed}) =>
      Restoration(
          holes: holes,
          seed: seed,
          cleaned: cleaned ?? this.cleaned,
          coloured: coloured ?? this.coloured,
          repaired: repaired ?? this.repaired,
          before: before,
          missed: missed,
          failed: failed ?? this.failed);
  factory Restoration.fresh() {
    final tiles = List.generate(12, (i) => i)..shuffle();
    return Restoration(
        holes: tiles.take(3).toList(), seed: Random().nextInt(100000));
  }
}

final restorationProvider =
    NotifierProvider.family<RestorationController, Restoration, String>(
        RestorationController.new);

class RestorationController extends FamilyNotifier<Restoration, String> {
  Future<void> writes = Future.value();
  int revision = 0;
  late String key;
  @override
  Restoration build(String arg) {
    final owner = ref.watch(progressOwnerProvider);
    key = 'profile.restore.v1.$owner.$arg';
    ref.onDispose(() => revision++);
    final raw = ref.watch(preferencesProvider)?.getString(key);
    if (raw == null) return Restoration.fresh();
    final json = jsonDecode(raw) as Map<String, Object?>;
    return Restoration(
        holes: (json['holes'] as List<Object?>).cast<int>(),
        seed: json['seed'] as int,
        cleaned: (json['cleaned'] as List<Object?>).cast<int>().toSet(),
        coloured: json['coloured'] == true,
        repaired: json['repaired'] as int);
  }

  void brush(double x, double y) {
    if (state.clean) return;
    final col = (x * dustColumns).floor(), row = (y * dustRows).floor();
    final cleaned = {...state.cleaned};
    for (int r = row - 1; r <= row + 1; r++) {
      for (int c = col - 1; c <= col + 1; c++) {
        if (r >= 0 && r < dustRows && c >= 0 && c < dustColumns) {
          cleaned.add(r * dustColumns + c);
        }
      }
    }
    if (cleaned.length != state.cleaned.length) {
      save(state.copy(cleaned: cleaned));
    }
  }

  void row() {
    if (state.clean) return;
    final first = List.generate(dustCount, (i) => i)
        .firstWhere((i) => !state.cleaned.contains(i));
    final start = first - first % dustColumns;
    save(state.copy(cleaned: {
      ...state.cleaned,
      for (int i = 0; i < dustColumns; i++) start + i
    }));
  }

  void choose(int choice) {
    if (!state.clean || state.done) return;
    if (choice != (state.coloured ? state.holes[state.repaired] : 0)) {
      state = state.copy(missed: true);
      return;
    }
    save(state.coloured
        ? state.copy(repaired: state.repaired + 1)
        : state.copy(coloured: true));
  }

  void compare() => state = state.copy(before: !state.before);
  void replay() => save(Restoration.fresh());
  void retry() => save(state);
  void save(Restoration next) {
    state = next.copy(failed: false);
    final prefs = ref.read(preferencesProvider);
    final storageKey = key;
    final id = ++revision;
    writes = writes.then((_) async {
      if (id != revision) return;
      bool ok = false;
      try {
        ok = await prefs?.setString(
                storageKey,
                jsonEncode({
                  'seed': next.seed,
                  'holes': next.holes,
                  'cleaned': next.cleaned.toList(),
                  'coloured': next.coloured,
                  'repaired': next.repaired
                })) ??
            false;
      } catch (_) {
        ok = false;
      }
      if (!ok && id == revision) state = state.copy(failed: true);
    });
  }
}
