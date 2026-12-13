import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../expeditions/game_controller.dart';

// The case reveal and notebook fragments stay out of the starter gallery.
const galleryFiles = [
  'dou-old-woman-reading.jpg',
  'terbrugghen-concert.jpg',
  'rembrandt-flora.jpg',
  'de-hooch-woman-and-maid.jpg',
  'bol-medea-and-jason.jpg',
  'rembrandt-holy-family.jpg',
  'honthorst-childhood-of-christ.jpg',
  'kalf-dessert.jpg',
  'ter-borch-glass-of-lemonade.jpg',
];

final museumPicturesProvider = Provider((ref) {
  final bundle = ref.watch(bundledContentProvider);
  final locale = ref.watch(localeProvider);
  final earned = ref
      .watch(adventureGameProvider)
      .events
      .map((e) => e['task_id'])
      .toSet()
      .length;
  return [
    for (final file in galleryFiles.take(3 + earned))
      if (bundle.pictureByFile(file, locale) case final picture?) picture
  ];
});

class MuseumLayout {
  const MuseumLayout(this.slots,
      {this.name = '',
      this.night = false,
      this.gold = true,
      this.selected,
      this.failed = false});
  final List<String?> slots;
  final String name;
  final bool night, gold, failed;
  final int? selected;
}

final museumProvider =
    NotifierProvider<MuseumController, MuseumLayout>(MuseumController.new);

class MuseumController extends Notifier<MuseumLayout> {
  Future<void> writes = Future.value();
  int revision = 0;
  @override
  MuseumLayout build() {
    revision++;
    ref.onDispose(() => revision++);
    final owner = ref.watch(progressOwnerProvider);
    final raw =
        ref.watch(preferencesProvider)?.getString('profile.gallery.$owner');
    final saved = raw == null
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
    final assets =
        ref.read(museumPicturesProvider).map((p) => p.asset).take(3).toList();
    final slots = (saved['slots'] as List<Object?>?)?.cast<String?>() ??
        List<String?>.generate(6, (i) => i < assets.length ? assets[i] : null);
    return MuseumLayout(slots,
        name: saved['name'] as String? ?? '',
        night: saved['night'] == true,
        gold: saved['gold'] != false);
  }

  void tap(int index) {
    final from = state.selected;
    if (from == null || from == index) {
      state = MuseumLayout(state.slots,
          name: state.name,
          night: state.night,
          gold: state.gold,
          selected: from == null ? index : null,
          failed: state.failed);
    } else {
      swap(from, index);
    }
  }

  void swap(int from, int to) {
    final slots = [...state.slots];
    slots[from] = state.slots[to];
    slots[to] = state.slots[from];
    save(slots: slots);
  }

  void place(String? asset) {
    final index = state.selected;
    if (index == null) return;
    if (asset != null) {
      if (!ref.read(museumPicturesProvider).any((p) => p.asset == asset)) {
        return;
      }
      final other = state.slots.indexOf(asset);
      if (other >= 0) {
        swap(index, other);
        return;
      }
    }
    save(slots: [...state.slots]..[index] = asset);
  }

  void save({List<String?>? slots, String? name, bool? night, bool? gold}) {
    final next = MuseumLayout(slots ?? state.slots,
        name: name ?? state.name,
        night: night ?? state.night,
        gold: gold ?? state.gold);
    state = next;
    final id = ++revision;
    final owner = ref.read(progressOwnerProvider);
    final prefs = ref.read(preferencesProvider);
    writes = writes.then((_) async {
      bool success = false;
      try {
        success = await prefs?.setString(
                'profile.gallery.$owner',
                jsonEncode({
                  'name': next.name,
                  'slots': next.slots,
                  'gold': next.gold,
                  'night': next.night
                })) ??
            false;
      } catch (_) {
        success = false;
      }
      if (!success &&
          id == revision &&
          ref.read(progressOwnerProvider) == owner) {
        state = MuseumLayout(next.slots,
            name: next.name, night: next.night, gold: next.gold, failed: true);
      }
    });
  }
}

class RoomStamp {
  RoomStamp(this.number, this.first);
  final String number;
  DateTime first;
  final tasks = <String>{};
}

final stampsProvider = Provider((ref) {
  final catalogue = ref.watch(adventureCatalogueProvider);
  final rooms = <String, RoomStamp>{};
  for (final event in ref.watch(adventureGameProvider).events) {
    final id = event['task_id'] as String;
    final task = catalogue.task(id);
    if (task == null || task['mode'] != 'museum') continue;
    final room = task['room'] as String?;
    if (room == null) continue;
    final date = DateTime.parse(event['occurred_at'] as String).toLocal();
    final stamp = rooms.putIfAbsent(room, () => RoomStamp(room, date));
    if (date.isBefore(stamp.first)) stamp.first = date;
    stamp.tasks.add(id);
  }
  return rooms.values.toList()..sort((a, b) => a.first.compareTo(b.first));
});

class LabelRound {
  LabelRound(this.pictures, this.choices, this.index, this.score,
      [this.answer]);
  final List<Picture> pictures;
  final List<List<Picture>> choices;
  final int index, score;
  final Picture? answer;
  Picture get guess => choices[index].firstWhere((p) => p != pictures[index]);
}

final labelsProvider =
    NotifierProvider.autoDispose<LabelsController, LabelRound>(
        LabelsController.new);

class LabelsController extends AutoDisposeNotifier<LabelRound> {
  @override
  LabelRound build() {
    ref.watch(progressOwnerProvider);
    ref.watch(localeProvider);
    final deck = [...ref.read(museumPicturesProvider)]..shuffle();
    final pictures = deck.take(3).toList();
    return LabelRound(
        pictures,
        [
          for (final picture in pictures)
            [
              picture,
              ...((deck.where((p) => p != picture).toList()..shuffle()).take(2))
            ]..shuffle()
        ],
        0,
        0);
  }

  void choose(Picture answer) {
    final current = state;
    if (current.answer != null) return;
    state = LabelRound(
        current.pictures,
        current.choices,
        current.index,
        current.score + (current.pictures[current.index] == answer ? 1 : 0),
        answer);
  }

  void next() {
    if (state.answer != null) {
      state = LabelRound(
          state.pictures, state.choices, state.index + 1, state.score);
    }
  }
}
