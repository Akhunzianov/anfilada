import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:anfilada/core/adventure_api.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/shop/shop_providers.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RemoteGame implements ApiClient, AdventureGameApi {
  RemoteGame(this.server);
  final StubApiClient server;
  bool offline = true;
  Completer<void>? gate;
  @override
  Future<Map<String, Object?>> getAdventureState() async {
    if (offline) throw const ApiException('offline');
    await gate?.future;
    return server.getAdventureState();
  }

  @override
  Future<Map<String, Object?>> syncAdventureEvents(
      List<Map<String, Object?>> events) async {
    if (offline) throw const ApiException('offline');
    await gate?.future;
    return server.syncAdventureEvents(events);
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late BundledContent content;
  late SharedPreferences prefs;
  setUp(() async {
    content = BundledContent.fromJsonString(
        File('assets/content.json').readAsStringSync());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  test('offline task survives restart and confirmed rewards sync only once',
      () async {
    final remote = RemoteGame(StubApiClient(content: content));
    ProviderContainer open() => ProviderContainer(overrides: [
          bundledContentProvider.overrideWithValue(content),
          preferencesProvider.overrideWithValue(prefs),
          apiClientProvider.overrideWithValue(remote),
        ]);
    var container = open();
    await container
        .read(adventureGameProvider.notifier)
        .record('249-table', [2]);
    expect(container.read(adventureGameProvider).pending.length, 1);
    expect(container.read(adventureGameProvider).coins, 0);
    await container.read(adventureGameProvider.notifier).sync();
    expect(container.read(adventureGameProvider).failed, isTrue);
    container.dispose();
    container = open();
    addTearDown(container.dispose);
    expect(container.read(adventureStatusProvider).badges, contains('first'));
    remote.offline = false;
    await container.read(adventureGameProvider.notifier).sync();
    expect(container.read(adventureGameProvider).pending, isEmpty);
    expect(container.read(adventureGameProvider).xp, 50);
    expect(container.read(adventureGameProvider).coins, 10);
    await container.read(adventureGameProvider.notifier).sync();
    expect(container.read(adventureGameProvider).coins, 10);
  });
  test(
      'outfit purchase updates the adventure wallet without a map network call',
      () async {
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(content),
      preferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    await container
        .read(adventureGameProvider.notifier)
        .record('249-table', [2]);
    expect(container.read(adventureGameProvider).coins, 10);
    expect(
        await container.read(buyItemProvider)('vasily.bow'), ShopOutcome.done);
    expect(container.read(adventureGameProvider).coins, 0);
    expect(container.read(adventureGameProvider).xp, 50);
  });
  test('in-flight sync cannot overwrite another account', () async {
    final owner = StateProvider((ref) => 'alice');
    final remote = RemoteGame(StubApiClient(content: content))..offline = false;
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(content),
      preferencesProvider.overrideWithValue(prefs),
      apiClientProvider.overrideWithValue(remote),
      progressOwnerProvider.overrideWith((ref) => ref.watch(owner)),
    ]);
    addTearDown(container.dispose);
    await container
        .read(adventureGameProvider.notifier)
        .record('249-table', [2]);
    remote.gate = Completer<void>();
    final request = container.read(adventureGameProvider.notifier).sync();
    container.read(owner.notifier).state = 'bob';
    expect(container.read(adventureGameProvider).events, isEmpty);
    remote.gate!.complete();
    await request;
    expect(container.read(adventureGameProvider).events, isEmpty);
    expect(container.read(adventureGameProvider).coins, 0);
    expect(prefs.getString('anfilada.adventure.game.bob'), isNull);
  });
  test('old checklist checkpoints cannot solve the new museum questions',
      () async {
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(content),
      preferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    await container
        .read(adventureGameProvider.notifier)
        .record('249-table', [2]);
    await container
        .read(expeditionPlanProvider('hermitage').notifier)
        .create('details', '249', 3);
    await container.read(storyDocumentProvider.future);
    final story = container
        .read(storyAdventureProvider(StoryLocation.museum))
        .requireValue;
    final oldId = story.id.replaceFirst('.questions2', '');
    final owner = container.read(progressOwnerProvider);
    await prefs.setString(
        'anfilada.story.v2.$owner.hermitage.$oldId.1',
        jsonEncode(const StoryCheckpoint(step: 2, solved: true, puzzle: [1])
            .toJson()));
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 0);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).solved,
        isFalse);
    expect(container.read(adventureGameProvider).xp, 50);
    expect(container.read(adventureGameProvider).coins, 10);
  });
  test('daily adventure keeps the main story and its partial puzzle intact',
      () async {
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(content),
      preferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    await container
        .read(storyProgressProvider(StoryLocation.home).notifier)
        .write(const StoryCheckpoint(step: 4, puzzle: [2, 0, 1]));
    expect(await container.read(selectHomeDailyProvider)(true), isTrue);
    await container.read(storyDocumentProvider.future);
    final daily =
        container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
    expect(daily.steps.where((step) => step.taskId != null).length, 3);
    final catalogue = container.read(adventureCatalogueProvider);
    expect(
        daily.steps
            .where((step) =>
                step.taskId != null &&
                catalogue.task(step.taskId!)?['kind'] != 'field')
            .length,
        2);
    await container
        .read(storyProgressProvider(StoryLocation.home).notifier)
        .write(const StoryCheckpoint(step: 2));
    await container.read(selectHomeDailyProvider)(false);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 4);
    expect(container.read(storyProgressProvider(StoryLocation.home)).puzzle,
        [2, 0, 1]);
    await container.read(selectHomeDailyProvider)(true);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 2);
  });
}
