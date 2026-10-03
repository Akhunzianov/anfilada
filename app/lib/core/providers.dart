import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_client_stub.dart';
import 'bundled_content.dart';
import 'models.dart';
import 'outbox.dart';

/// Set to false to run against a real backend. Default is the stub so that `flutter run`
/// works with nothing else started — the graded demo must never depend on a live server.
const bool kUseStubApi = true;

const String kApiBaseUrl = String.fromEnvironment(
  'ANFILADA_API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

final localeProvider = StateProvider<String>((ref) => 'ru');

/// The content bundle, loaded once in main() before the app starts.
final bundledContentProvider = Provider<BundledContent>(
  (ref) =>
      throw UnimplementedError('Override with the bundle loaded in main()'),
);

/// The schematic floor map. Read from the bundle rather than the server, because it is
/// needed inside the museum where there is no signal.
final placeMapProvider = Provider.family<PlaceMap?, String>(
  (ref, place) =>
      ref.watch(bundledContentProvider).map(place, ref.watch(localeProvider)),
);

/// Demo switch that makes the stub behave as if the phone has no signal. Read through a
/// callback rather than watched, so flipping it does not rebuild the client and wipe
/// the stub's state and the outbox.
final demoOfflineProvider = StateProvider<bool>((ref) => false);

final apiClientProvider = Provider<ApiClient>((ref) {
  if (kUseStubApi) {
    return StubApiClient(
      content: ref.watch(bundledContentProvider),
      locale: () => ref.read(localeProvider),
      isOffline: () => ref.read(demoOfflineProvider),
    );
  }
  final dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  return HttpApiClient(dio: dio, locale: () => ref.read(localeProvider));
});

final outboxProvider =
    Provider<Outbox>((ref) => Outbox(ref.watch(apiClientProvider)));

final coursesProvider = FutureProvider<List<Course>>(
  (ref) => ref.watch(apiClientProvider).listCourses(place: 'hermitage'),
);

final courseProvider = FutureProvider.family<Course, String>(
  (ref, slug) => ref.watch(apiClientProvider).getCourse(slug),
);

final profileProvider = FutureProvider<Profile>(
  (ref) => ref.watch(apiClientProvider).getProfile(),
);

/// Renames the user. Returns false if the server refused the name or was unreachable.
final setDisplayNameProvider = Provider<Future<bool> Function(String)>(
  (ref) => (name) async {
    try {
      await ref.read(apiClientProvider).updateDisplayName(name);
    } on ApiException {
      return false;
    }
    ref.invalidate(profileProvider);
    return true;
  },
);

/// Switches the app language live. Course text is resolved per request on the server,
/// so it is refetched in the new language.
final setLocaleProvider = Provider<void Function(String)>(
  (ref) => (locale) {
    ref.read(localeProvider.notifier).state = locale;
    ref.invalidate(coursesProvider);
    ref.invalidate(courseProvider);
  },
);

/// Check-ins recorded on this device that the server has not answered yet. Kept in
/// step with the outbox so screens can show them as visited before they sync.
final pendingVisitsProvider =
    StateProvider<List<OutboxEvent>>((ref) => const []);

final pendingHallSlugsProvider = Provider<Set<String>>(
  (ref) => {
    for (final e in ref.watch(pendingVisitsProvider))
      if (e.kind == OutboxKind.checkin) e.hallSlug,
  },
);

Course _withPendingVisits(Course course, Set<String> pendingSlugs) {
  return course.copyWith(
    halls: [
      for (final hall in course.halls)
        pendingSlugs.contains(hall.slug) ? hall.copyWith(visited: true) : hall,
    ],
  );
}

/// What screens show: the server's courses, plus local check-ins that have not synced
/// yet. XP is not added here — only the server decides what a visit is worth.
final coursesViewProvider = Provider<AsyncValue<List<Course>>>((ref) {
  final pending = ref.watch(pendingHallSlugsProvider);
  return ref.watch(coursesProvider).whenData(
        (courses) => [for (final c in courses) _withPendingVisits(c, pending)],
      );
});

final courseViewProvider =
    Provider.family<AsyncValue<Course>, String>((ref, slug) {
  final pending = ref.watch(pendingHallSlugsProvider);
  return ref
      .watch(courseProvider(slug))
      .whenData((course) => _withPendingVisits(course, pending));
});

/// Quests the server has accepted for this user.
final solvedQuestIdsServerProvider = FutureProvider<Set<String>>(
  (ref) => ref.watch(apiClientProvider).getSolvedQuestIds(),
);

/// Quests solved: accepted by the server, plus solved here and waiting to sync.
final solvedQuestIdsProvider = Provider<Set<String>>((ref) {
  final server =
      ref.watch(solvedQuestIdsServerProvider).valueOrNull ?? const <String>{};
  return {
    ...server,
    for (final e in ref.watch(pendingVisitsProvider))
      if (e.kind == OutboxKind.quest && e.questId != null) e.questId!,
  };
});

/// Flushes the outbox and refreshes whatever the server's answer changed. When the
/// flush did not reach the server, nothing is refetched: the screens keep showing the
/// last copy plus the pending check-ins.
final syncOutboxProvider = Provider<Future<FlushResult> Function()>(
  (ref) => () async {
    final outbox = ref.read(outboxProvider);
    final result = await outbox.flush();
    ref.read(pendingVisitsProvider.notifier).state = outbox.pending;
    if (result.accepted > 0 || result.rejected.isNotEmpty) {
      ref.invalidate(coursesProvider);
      ref.invalidate(courseProvider);
      ref.invalidate(profileProvider);
      ref.invalidate(solvedQuestIdsServerProvider);
    }
    return result;
  },
);

enum CheckInOutcome { synced, pending, rejected }

/// Records a check-in locally, then tries to sync. The hall shows as visited from the
/// local write, so it updates instantly and correctly with no network.
final checkInProvider = Provider<
    Future<CheckInOutcome> Function(String, VisitMode, {String? answer})>(
  (ref) => (hallSlug, mode, {answer}) async {
    final outbox = ref.read(outboxProvider);
    final event = outbox.record(hallSlug: hallSlug, mode: mode, answer: answer);
    ref.read(pendingVisitsProvider.notifier).state = outbox.pending;

    final result = await ref.read(syncOutboxProvider)();
    if (result.rejected.contains(event)) return CheckInOutcome.rejected;
    if (outbox.pending.contains(event)) return CheckInOutcome.pending;
    return CheckInOutcome.synced;
  },
);

/// Flips the demo network switch. Coming back online flushes the outbox straight away,
/// which is the "syncs on reconnect" moment of the demo.
final setDemoOfflineProvider = Provider<Future<FlushResult> Function(bool)>(
  (ref) => (offline) async {
    ref.read(demoOfflineProvider.notifier).state = offline;
    return ref.read(syncOutboxProvider)();
  },
);
