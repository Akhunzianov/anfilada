import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anfilada/core/providers.dart';
import 'dart:async';

class FailingStoryStore extends StoryProgressStore {
  FailingStoryStore() : super(null, 'guest');
  @override
  Future<void> save(StoryLocation location, StoryCheckpoint value) =>
      Future.error(StateError('disk full'));
}

class DelayedStoryStore extends StoryProgressStore {
  DelayedStoryStore(this.finished) : super(null, 'guest');
  final Completer<void> finished;
  @override
  Future<void> save(StoryLocation location, StoryCheckpoint value) async {
    await finished.future;
    await super.save(location, value);
  }
}

void main() {
  test('new chapters retain partial puzzles and reopen completed old endings',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final old = StoryProgressStore(prefs, 'guest', storyIds: const {
      StoryLocation.home: 'hermitage.home',
      StoryLocation.museum: 'hermitage.museum'
    }, versions: const {
      StoryLocation.home: 1,
      StoryLocation.museum: 1
    });
    await old.save(StoryLocation.home,
        const StoryCheckpoint(step: 3, puzzle: [2, 1], attempts: [0]));
    await old.save(
        StoryLocation.museum,
        const StoryCheckpoint(step: 6, ink: [
          [.1, .2]
        ]));
    final updated = StoryProgressStore(prefs, 'guest',
        storyIds: old.storyIds,
        versions: const {
          StoryLocation.home: 2,
          StoryLocation.museum: 2
        },
        previousEndSteps: const {
          StoryLocation.home: 7,
          StoryLocation.museum: 5
        });
    expect(updated.load(StoryLocation.home).puzzle, [2, 1]);
    expect(updated.load(StoryLocation.home).attempts, [0]);
    expect(updated.load(StoryLocation.museum).step, 5);
    expect(updated.load(StoryLocation.museum).ink, [
      [.1, .2]
    ]);
    await updated.save(StoryLocation.museum, const StoryCheckpoint(step: 7));
    expect(updated.load(StoryLocation.museum).step, 7);
    expect(old.load(StoryLocation.museum).step, 6);
  });
  test('museum-specific story checkpoints never overwrite another museum',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final hermitage = StoryProgressStore(prefs, 'guest',
        museumId: 'hermitage', storyIds: const {StoryLocation.home: 'cabinet'});
    final other = StoryProgressStore(prefs, 'guest',
        museumId: 'another-museum',
        storyIds: const {StoryLocation.home: 'another-adventure'});
    await hermitage.save(StoryLocation.home, const StoryCheckpoint(step: 3));
    expect(other.load(StoryLocation.home).step, 0);
    await other.save(StoryLocation.home, const StoryCheckpoint(step: 1));
    expect(hermitage.load(StoryLocation.home).step, 3);
  });

  test('the existing Hermitage checkpoint is retained in its new namespace',
      () async {
    SharedPreferences.setMockInitialValues({
      'anfilada.story.v1.guest.home':
          '{"step":2,"solved":true,"attempts":[],"puzzle":[],"ink":[]}'
    });
    final prefs = await SharedPreferences.getInstance();
    final store = StoryProgressStore(prefs, 'guest',
        museumId: 'hermitage',
        storyIds: const {StoryLocation.home: 'hermitage.home'});
    expect(store.load(StoryLocation.home).step, 2);
    expect(
        StoryProgressStore(prefs, 'guest', museumId: 'another-museum')
            .load(StoryLocation.home)
            .step,
        0);
  });

  test('a failed save does not advance or complete the task', () async {
    final container = ProviderContainer(overrides: [
      storyProgressStoreProvider.overrideWithValue(FailingStoryStore()),
    ]);
    addTearDown(container.dispose);
    final controller =
        container.read(storyProgressProvider(StoryLocation.home).notifier);
    expect(await controller.write(const StoryCheckpoint(step: 3, solved: true)),
        isFalse);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        isFalse);
  });

  test('an in-flight save cannot publish one owner’s checkpoint to another',
      () async {
    final finished = Completer<void>();
    final oldStore = DelayedStoryStore(finished);
    final newStore = StoryProgressStore(null, 'another-owner');
    final container = ProviderContainer(overrides: [
      storyProgressStoreProvider.overrideWith(
          (ref) => ref.watch(localeProvider) == 'ru' ? oldStore : newStore),
    ]);
    addTearDown(container.dispose);
    final controller =
        container.read(storyProgressProvider(StoryLocation.home).notifier);
    final saving = controller.write(const StoryCheckpoint(step: 4));
    container.read(localeProvider.notifier).state = 'en';
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
    finished.complete();
    expect(await saving, isFalse);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
  });
  test('a checkpoint survives restart and locations remain independent',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = StoryProgressStore(prefs, 'guest');
    await store.save(
        StoryLocation.home, const StoryCheckpoint(step: 2, solved: true));
    final restored = StoryProgressStore(prefs, 'guest');
    expect(restored.load(StoryLocation.home).step, 2);
    expect(restored.load(StoryLocation.home).solved, isTrue);
    expect(restored.load(StoryLocation.museum).step, 0);
    expect(
        StoryProgressStore(prefs, 'another-user').load(StoryLocation.home).step,
        0);
  });

  test('moving on clears task state and cannot skip an unfinished task', () {
    const start = StoryCheckpoint();
    expect(start.advance().step, 0);
    final solved = start.complete();
    expect(solved.advance().step, 1);
    expect(solved.advance().solved, isFalse);
    expect(solved.advance().attempts, isEmpty);
  });

  test('wrong attempts and puzzle positions survive restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = StoryProgressStore(prefs, 'guest');
    await store.save(StoryLocation.museum,
        const StoryCheckpoint(attempts: [1], puzzle: [2, 0, 1]));
    final saved = store.load(StoryLocation.museum);
    expect(saved.attempts, [1]);
    expect(saved.puzzle, [2, 0, 1]);
  });
}
