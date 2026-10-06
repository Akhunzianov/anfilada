import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/storage/providers.dart';
import '../data/studio_store.dart';
import '../domain/studio_document.dart';
import '../domain/studio_catalog.dart';

final studioCatalogProvider = Provider<StudioCatalog>((ref) => StudioCatalog(
    ref.watch(bundledContentProvider).studioDocument,
    ref.watch(localeProvider)));

final studioOwnerProvider = Provider<String>((ref) =>
    ref.watch(sessionProvider)?.userId ?? (kUseStubApi ? 'demo' : 'guest'));
final studioStoreProvider = Provider<StudioStore>((ref) => StudioStore(
    ref.watch(localDatabaseProvider), ref.watch(studioOwnerProvider)));
final studioGalleryProvider = FutureProvider<List<StudioArtwork>>(
    (ref) => ref.watch(studioStoreProvider).gallery());
final studioControllerProvider =
    AsyncNotifierProvider<StudioController, StudioSession>(
        StudioController.new);

class StudioSession {
  const StudioSession(
      {required this.document,
      this.selected,
      this.dirty = false,
      this.saving = false,
      this.error = false,
      this.publishing = false,
      this.canUndo = false,
      this.canRedo = false});
  final StudioDocument document;
  final String? selected;
  final bool dirty, saving, error, publishing, canUndo, canRedo;
}

class StudioController extends AsyncNotifier<StudioSession> {
  final _undo = <StudioDocument>[];
  final _redo = <StudioDocument>[];
  Timer? _timer;
  StudioDocument? _gestureStart;
  int _revision = 0;
  int _generation = 0;
  Future<bool>? _write;

  @override
  Future<StudioSession> build() async {
    final generation = ++_generation;
    _timer?.cancel();
    _undo.clear();
    _redo.clear();
    _gestureStart = null;
    _write = null;
    final store = ref.watch(studioStoreProvider);
    ref.onDispose(() => _timer?.cancel());
    final saved = await store.loadDraft();
    final preset = ref.read(studioCatalogProvider).presets.first;
    final document = saved ??
        StudioDocument.empty().copyWith(
            palette: preset.palette,
            objects: preset.objects.map(StudioObject.fromJson).toList());
    if (generation != _generation) {
      return StudioSession(document: StudioDocument.empty());
    }
    return StudioSession(document: document);
  }

  void _show(StudioDocument document,
      {String? selected,
      bool? dirty,
      bool? saving,
      bool? error,
      bool? publishing}) {
    final old = state.valueOrNull;
    final selection = selected ?? old?.selected;
    state = AsyncData(StudioSession(
        document: document,
        selected:
            document.objects.any((o) => o.id == selection) ? selection : null,
        dirty: dirty ?? old?.dirty ?? false,
        saving: saving ?? old?.saving ?? false,
        error: error ?? old?.error ?? false,
        publishing: publishing ?? old?.publishing ?? false,
        canUndo: _undo.isNotEmpty,
        canRedo: _redo.isNotEmpty));
  }

  void select(String? id) {
    final old = state.valueOrNull;
    if (old == null) return;
    state = AsyncData(StudioSession(
        document: old.document,
        selected: id,
        dirty: old.dirty,
        saving: old.saving,
        error: old.error,
        publishing: old.publishing,
        canUndo: old.canUndo,
        canRedo: old.canRedo));
  }

  void change(StudioDocument document) {
    final old = state.valueOrNull;
    if (old == null ||
        jsonEncode(old.document.toJson()) == jsonEncode(document.toJson())) {
      return;
    }
    _undo.add(old.document);
    if (_undo.length > 60) {
      _undo.removeAt(0);
    }
    _redo.clear();
    _revision++;
    _show(document, dirty: true, error: false);
    _schedule();
  }

  void beginGesture() {
    _timer?.cancel();
    _gestureStart = state.valueOrNull?.document;
  }

  void preview(StudioDocument document) {
    if (_gestureStart != null) _show(document);
  }

  void endGesture({bool cancel = false}) {
    final initial = _gestureStart;
    final current = state.valueOrNull?.document;
    _gestureStart = null;
    if (initial == null || current == null) return;
    _show(initial);
    if (!cancel) {
      change(current);
    } else if (state.valueOrNull?.dirty ?? false) {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 350), () => unawaited(flush()));
  }

  Future<bool> flush() {
    if (_gestureStart != null) endGesture();
    _timer?.cancel();
    final generation = _generation;
    return _write ??= _flush().whenComplete(() {
      if (generation == _generation) _write = null;
    });
  }

  Future<bool> _flush() async {
    final store = ref.read(studioStoreProvider);
    final generation = _generation;
    while (state.valueOrNull?.dirty ?? false) {
      final document = state.requireValue.document;
      final revision = _revision;
      _show(document, saving: true);
      try {
        await store.saveDraft(document);
        if (generation != _generation ||
            store != ref.read(studioStoreProvider)) {
          return false;
        }
        _show(state.requireValue.document,
            saving: false, dirty: revision != _revision, error: false);
      } catch (_) {
        if (generation != _generation) return false;
        _show(state.requireValue.document,
            saving: false, dirty: true, error: true);
        return false;
      }
    }
    return true;
  }

  void add(StudioKind kind) {
    final current = state.valueOrNull?.document;
    if (current == null || current.objects.length >= 24) return;
    final object = StudioObject(
        id: '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}',
        kind: kind,
        x: .35 + (current.objects.length % 4) * .1,
        y: .61,
        color: current.objects.length % 6);
    change(current.copyWith(objects: [...current.objects, object]));
    select(object.id);
  }

  void editObject(StudioObject object) {
    final current = state.valueOrNull?.document;
    if (current == null) return;
    change(current.copyWith(objects: [
      for (final o in current.objects)
        if (o.id == object.id) object else o
    ]));
  }

  void removeSelected() {
    final old = state.valueOrNull;
    if (old == null) return;
    change(old.document.copyWith(
        objects:
            old.document.objects.where((o) => o.id != old.selected).toList()));
  }

  void duplicate() {
    final old = state.valueOrNull;
    if (old == null || old.document.objects.length >= 24) return;
    final matching = old.document.objects.where((o) => o.id == old.selected);
    if (matching.isEmpty) return;
    final copy = matching.first.copyWith(
        id: '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}',
        x: (matching.first.x + .06).clamp(.05, .95));
    change(old.document.copyWith(objects: [...old.document.objects, copy]));
    select(copy.id);
  }

  void layer(bool forward) {
    final old = state.valueOrNull;
    if (old == null) return;
    final objects = [...old.document.objects];
    final index = objects.indexWhere((o) => o.id == old.selected);
    final target = index + (forward ? 1 : -1);
    if (index < 0 || target < 0 || target >= objects.length) return;
    final value = objects.removeAt(index);
    objects.insert(target, value);
    change(old.document.copyWith(objects: objects));
  }

  void undo() {
    if (_undo.isEmpty || state.valueOrNull == null) return;
    _redo.add(state.requireValue.document);
    _revision++;
    _show(_undo.removeLast(), dirty: true, error: false);
    _schedule();
  }

  void redo() {
    if (_redo.isEmpty || state.valueOrNull == null) return;
    _undo.add(state.requireValue.document);
    _revision++;
    _show(_redo.removeLast(), dirty: true, error: false);
    _schedule();
  }

  Future<bool> publish(String title) async {
    final old = state.valueOrNull;
    if (old == null ||
        old.publishing ||
        title.trim().isEmpty ||
        title.trim().length > 80) {
      return false;
    }
    final generation = _generation;
    change(old.document.copyWith(title: title.trim()));
    if (!await flush() || generation != _generation) return false;
    final store = ref.read(studioStoreProvider);
    final snapshot = state.requireValue.document;
    _show(snapshot, publishing: true);
    try {
      await store.save(
          '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}',
          snapshot);
      if (generation != _generation) return false;
      _show(state.requireValue.document, publishing: false);
      ref.invalidate(studioGalleryProvider);
      return true;
    } catch (_) {
      if (generation == _generation) {
        _show(state.requireValue.document, publishing: false);
      }
      return false;
    }
  }

  Future<bool> openArtwork(StudioDocument document) async {
    final generation = _generation;
    if (!await flush() || generation != _generation) return false;
    change(document);
    select(null);
    return flush();
  }

  Future<bool> deleteArtwork(StudioArtwork artwork) async {
    final store = ref.read(studioStoreProvider);
    try {
      await store.delete(artwork.id);
      if (store != ref.read(studioStoreProvider)) return false;
      ref.invalidate(studioGalleryProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreArtwork(StudioArtwork artwork, String owner) async {
    final store = ref.read(studioStoreProvider);
    if (store.owner != owner) return false;
    try {
      await store.save(artwork.id, artwork.document);
      if (store != ref.read(studioStoreProvider)) return false;
      ref.invalidate(studioGalleryProvider);
      return true;
    } catch (_) {
      return false;
    }
  }
}
