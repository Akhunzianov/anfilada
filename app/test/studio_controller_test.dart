import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/session.dart';
import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/core/storage/providers.dart';
import 'package:anfilada/features/studio/application/studio_controller.dart';
import 'package:anfilada/features/studio/data/studio_store.dart';
import 'package:anfilada/features/studio/domain/studio_document.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderContainer studioContainer(
        {StudioStore Function(LocalDatabase, String)? store}) =>
    ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync())),
      localDatabaseProvider.overrideWith((ref) {
        final database = LocalDatabase(NativeDatabase.memory());
        ref.onDispose(database.close);
        return database;
      }),
      localeProvider.overrideWith((ref) => 'en'),
      if (store != null)
        studioStoreProvider.overrideWith((ref) => store(
            ref.watch(localDatabaseProvider), ref.watch(studioOwnerProvider))),
    ]);

class FailStudioStore extends StudioStore {
  FailStudioStore(super.database, super.owner);
  bool fail = true;
  @override
  Future<void> saveDraft(StudioDocument document) async {
    if (fail) {
      fail = false;
      throw StateError('Disk full');
    }
    await super.saveDraft(document);
  }
}

class SlowStudioStore extends StudioStore {
  SlowStudioStore(super.database, super.owner);
  final entered = Completer<void>();
  final resume = Completer<void>();
  bool first = true;
  @override
  Future<void> saveDraft(StudioDocument document) async {
    if (first) {
      first = false;
      entered.complete();
      await resume.future;
    }
    await super.saveDraft(document);
  }
}

class FailGalleryStore extends StudioStore {
  FailGalleryStore(super.database, super.owner);
  bool fail = true;
  @override
  Future<void> save(String id, StudioDocument document,
      {bool draft = false}) async {
    if (!draft && fail) {
      fail = false;
      throw StateError('Disk full');
    }
    await super.save(id, document, draft: draft);
  }
}

void main() {
  test('gallery failure preserves saved draft and publishing can be retried',
      () async {
    final container = studioContainer(store: FailGalleryStore.new);
    addTearDown(container.dispose);
    await container.read(studioControllerProvider.future);
    final controller = container.read(studioControllerProvider.notifier);
    expect(await controller.publish('Retained'), isFalse);
    final state = container.read(studioControllerProvider).requireValue;
    expect(state.error, isFalse);
    expect(state.publishing, isFalse);
    expect((await container.read(studioStoreProvider).loadDraft())!.title,
        'Retained');
    expect(await controller.publish('Retained'), isTrue);
    expect(
        (await container.read(studioGalleryProvider.future))
            .single
            .document
            .title,
        'Retained');
  });

  test(
      'account change during a write never publishes old art to the new account',
      () async {
    final stores = <String, SlowStudioStore>{};
    final container = studioContainer(
        store: (db, owner) => stores[owner] = SlowStudioStore(db, owner));
    addTearDown(container.dispose);
    await container.read(studioControllerProvider.future);
    final controller = container.read(studioControllerProvider.notifier);
    final publishing = controller.publish('Alice');
    final oldStore = stores['demo']!;
    await oldStore.entered.future;
    final subject = base64Url.encode(utf8.encode('{"sub":"bob"}'));
    container.read(sessionProvider.notifier).state = AuthSession(
        accessToken: 'header.$subject.signature', refreshToken: 'refresh');
    await container.read(studioControllerProvider.future);
    oldStore.resume.complete();
    expect(await publishing, isFalse);
    expect(await container.read(studioGalleryProvider.future), isEmpty);
    expect(await container.read(studioStoreProvider).loadDraft(), isNull);
    expect((await oldStore.loadDraft())!.title, 'Alice');
  });
  test('gesture is one undo step; redo and layer order survive draft save',
      () async {
    final container = studioContainer();
    addTearDown(container.dispose);
    final initial = await container.read(studioControllerProvider.future);
    expect(initial.document.objects.length, 4);
    final controller = container.read(studioControllerProvider.notifier);
    final object = initial.document.objects.first;
    controller.select(object.id);
    controller.beginGesture();
    for (final x in [.5, .6, .7]) {
      controller.preview(initial.document.copyWith(objects: [
        object.copyWith(x: x),
        ...initial.document.objects.skip(1)
      ]));
    }
    controller.endGesture();
    controller.undo();
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects
            .first
            .x,
        object.x);
    controller.redo();
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects
            .first
            .x,
        .7);
    controller.layer(true);
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects[1]
            .id,
        object.id);
    expect(await controller.flush(), isTrue);
    final saved = await container.read(studioStoreProvider).loadDraft();
    expect(saved!.objects[1].x, .7);
    expect((await container.read(studioGalleryProvider.future)), isEmpty);
  });

  test('failed autosave keeps art and undo history and allows retry', () async {
    final container = studioContainer(store: FailStudioStore.new);
    addTearDown(container.dispose);
    await container.read(studioControllerProvider.future);
    final controller = container.read(studioControllerProvider.notifier);
    controller.add(StudioKind.flowers);
    expect(await controller.flush(), isFalse);
    final failed = container.read(studioControllerProvider).requireValue;
    expect(failed.error, isTrue);
    expect(failed.canUndo, isTrue);
    expect(failed.document.objects.last.kind, StudioKind.flowers);
    expect(await controller.flush(), isTrue);
    expect(
        container.read(studioControllerProvider).requireValue.dirty, isFalse);
    expect(
        (await container.read(studioStoreProvider).loadDraft())!.objects.length,
        5);
  });

  test('edits during an in-flight save are also persisted before flush returns',
      () async {
    late SlowStudioStore store;
    final container = studioContainer(
        store: (db, owner) => store = SlowStudioStore(db, owner));
    addTearDown(container.dispose);
    await container.read(studioControllerProvider.future);
    final controller = container.read(studioControllerProvider.notifier);
    controller.add(StudioKind.book);
    final saving = controller.flush();
    await store.entered.future;
    controller.add(StudioKind.candle);
    store.resume.complete();
    expect(await saving, isTrue);
    expect((await store.loadDraft())!.objects.length, 6);
    expect(
        container.read(studioControllerProvider).requireValue.dirty, isFalse);
  });

  test('publishing snapshots, remix and delete undo never change another owner',
      () async {
    final container = studioContainer();
    addTearDown(container.dispose);
    await container.read(studioControllerProvider.future);
    final controller = container.read(studioControllerProvider.notifier);
    expect(await controller.publish('My moonlight'), isTrue);
    final saved = (await container.read(studioGalleryProvider.future)).single;
    controller.add(StudioKind.shell);
    expect(
        (await container.read(studioStoreProvider).gallery())
            .single
            .document
            .objects
            .length,
        4);
    expect(await controller.openArtwork(saved.document), isTrue);
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects
            .length,
        4);
    expect(await controller.deleteArtwork(saved), isTrue);
    expect(await container.read(studioGalleryProvider.future), isEmpty);
    expect(await controller.restoreArtwork(saved, 'demo'), isTrue);
    final subject = base64Url.encode(utf8.encode('{"sub":"bob"}'));
    container.read(sessionProvider.notifier).state = AuthSession(
        accessToken: 'header.$subject.signature', refreshToken: 'refresh');
    await container.read(studioControllerProvider.future);
    expect(await container.read(studioGalleryProvider.future), isEmpty);
    expect(await controller.restoreArtwork(saved, 'demo'), isFalse);
    expect(container.read(outboxProvider).pending, isEmpty);
    container.read(sessionProvider.notifier).state = null;
    await container.read(studioControllerProvider.future);
    expect(
        (await container.read(studioGalleryProvider.future))
            .single
            .document
            .title,
        'My moonlight');
  });
}
