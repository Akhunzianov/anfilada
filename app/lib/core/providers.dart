import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'api_client_stub.dart';
import 'bundled_content.dart';
import 'models.dart';
import 'auth_client.dart';
import 'outbox.dart';
import 'server_config.dart';
import 'session.dart';
import 'guest_play.dart';

/// True when the app was built without a server: it then runs on the built-in demo
/// client and needs no sign-in, so a demo never depends on a live server.
final bool kUseStubApi = serverBaseUrl() == null;

final localeProvider = StateProvider<String>((ref) => 'ru');
final preferencesProvider = Provider<SharedPreferences?>((ref) => null);
final themeModeProvider = StateProvider<ThemeMode>((ref) {
  final saved = ref.watch(preferencesProvider)?.getString('anfilada.theme');
  return saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
});
final setThemeModeProvider =
    Provider<Future<bool> Function(ThemeMode)>((ref) => (mode) async {
          final prefs = ref.read(preferencesProvider);
          if (prefs != null &&
              !await prefs.setString('anfilada.theme', mode.name)) {
            return false;
          }
          ref.read(themeModeProvider.notifier).state = mode;
          return true;
        });
final cachedVasilySkinProvider = StateProvider<String>((ref) {
  ref.watch(signedInUserEpochProvider);
  return 'vasily.default';
});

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

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

/// The signed-in user's tokens, loaded from the device in main(); null when signed
/// out. Always null in demo mode.
final sessionProvider = StateProvider<AuthSession?>((ref) => null);

final localOwnerProvider = Provider<String>((ref) => playerSlot(
    ref.watch(preferencesProvider),
    ref.watch(sessionProvider.select((s) => s?.userId)),
    demo: ref.watch(serverDioProvider) == null));

final isRegisteredProvider = Provider<bool>(
    (ref) => ref.watch(sessionProvider.select((s) => s != null && !s.isGuest)));

/// Bumped when a different user signs in or out. The API client, and with it the
/// outbox and every cached screen, is rebuilt on that — but not on a token refresh,
/// which must keep the outbox and its unsynced check-ins.
final signedInUserEpochProvider = StateProvider<int>((ref) => 0);

Dio _dio(String baseUrl) => Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

final serverDioProvider = Provider<Dio?>((ref) {
  final url = serverBaseUrl();
  if (url == null) return null;
  final dio = _dio(url);
  ref.onDispose(() => dio.close(force: true));
  return dio;
});

final authClientProvider = Provider<AuthClient>(
  (ref) => AuthClient(ref.watch(serverDioProvider) ?? _dio('')),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  ref.watch(signedInUserEpochProvider);
  final session =
      ref.watch(sessionProvider.select((session) => session?.userId));
  final dio = ref.watch(serverDioProvider);
  if (dio == null || session == null) {
    return StubApiClient(
      content: ref.watch(bundledContentProvider),
      locale: () => ref.read(localeProvider),
      isOffline: () => ref.read(demoOfflineProvider),
      preferences: ref.watch(preferencesProvider),
      storageKey: 'anfilada.${ref.watch(localOwnerProvider)}',
    );
  }
  // An old batch must never retry using the next player's credentials.
  final sessions = ref.read(sessionProvider.notifier);
  final refresh = ref.read(refreshSessionProvider);
  AuthSession? current() =>
      sessions.state?.userId == session ? sessions.state : null;
  return HttpApiClient(
    dio: dio,
    locale: () => ref.read(localeProvider),
    content: ref.watch(bundledContentProvider),
    session: current,
    refreshSession: () async => current() == null ? null : await refresh(),
    preferences: ref.watch(preferencesProvider),
  );
});

/// Trades the refresh token for new tokens. If that fails the user is signed out.
final refreshSessionProvider = Provider<Future<AuthSession?> Function()>((ref) {
  Future<AuthSession?>? refreshing;
  Future<AuthSession?> refresh() async {
    final current = ref.read(sessionProvider);
    if (current == null) return null;
    try {
      final auth = ref.read(authClientProvider);
      AuthSession fresh;
      try {
        final tokens = await auth.refresh(current.refreshToken);
        fresh = AuthSession(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            isGuest: current.isGuest);
      } on ApiException catch (e) {
        if (!current.isGuest || e.code != 'auth_failed') rethrow;
        fresh = await auth
            .guest(await ref.read(sessionStoreProvider).guestSecret());
        if (current.userId != fresh.userId) {
          throw const ApiException('guest_mismatch');
        }
      }
      if (!identical(ref.read(sessionProvider), current)) return null;
      await ref.read(sessionStoreProvider).save(fresh);
      if (!identical(ref.read(sessionProvider), current)) return null;
      ref.read(sessionProvider.notifier).state = fresh;
      return fresh;
    } on ApiException catch (e) {
      // Offline is not a reason to sign out: the tokens may still be good later.
      if (e.code == 'auth_failed' &&
          identical(ref.read(sessionProvider), current)) {
        await _startSession(ref, null);
      }
      return null;
    }
  }

  return () => refreshing ??= refresh().whenComplete(() => refreshing = null);
});

Future<void> _startSession(Ref ref, AuthSession? session) async {
  final store = ref.read(sessionStoreProvider);
  if (session == null) {
    await store.clear();
  } else {
    await store.save(session);
  }
  ref.read(pendingVisitsProvider.notifier).state = const [];
  ref.read(sessionProvider.notifier).state = session;
  ref.read(signedInUserEpochProvider.notifier).state++;
}

/// Startup, reconnect, sign-up and multiplayer share one in-flight request.
/// Local play continues while the guest profile is being provisioned.
final ensurePlayerProvider = Provider<Future<void> Function()>((ref) {
  Future<void>? pending;
  Future<void> connect() async {
    if (ref.read(sessionProvider) != null) return;
    final dio = ref.read(serverDioProvider);
    if (dio == null) throw const ApiException('server_required');
    final epoch = ref.read(signedInUserEpochProvider);
    bool changed() =>
        ref.read(sessionProvider) != null ||
        ref.read(signedInUserEpochProvider) != epoch;
    final prefs = ref.read(preferencesProvider)!;
    final slot = guestSlot(prefs);
    final store = ref.read(sessionStoreProvider);
    final profile = await ref.read(apiClientProvider).getProfile();
    final guest = await ref
        .read(authClientProvider)
        .guest(await store.guestSecret(), displayName: profile.displayName);
    final id = guest.userId;
    if (id == null || changed()) {
      throw const ApiException('guest_mismatch');
    }
    await bindGuestSlot(prefs, slot, id, temporary: !SessionStore.canPersist);
    final api = HttpApiClient(
        dio: dio,
        locale: () => ref.read(localeProvider),
        content: ref.read(bundledContentProvider),
        session: () => guest,
        refreshSession: () async => null);
    if (!prefs.containsKey('anfilada.replayed.$id')) {
      // The player can finish another level while the previous batch uploads.
      // Already confirmed actions are safe to replay with their original keys.
      String? snapshot;
      do {
        snapshot = prefs.getString('anfilada.$slot');
        await replayGuest(prefs, slot, api);
        if (changed()) throw const ApiException('guest_mismatch');
      } while (prefs.getString('anfilada.$slot') != snapshot);
      if (!await prefs.setBool('anfilada.replayed.$id', true)) {
        throw const ApiException('storage_failed');
      }
    }
    if (changed()) {
      throw const ApiException('guest_mismatch');
    }
    await _startSession(ref, guest);
  }

  return () => pending ??= connect().whenComplete(() => pending = null);
});

// A successful email login also completes a registration whose response was
// lost. Never claim a different guest's slot just because someone logged in.
Future<void> _startAccount(Ref ref, AuthSession account) async {
  final prefs = ref.read(preferencesProvider);
  final id = account.userId;
  if (prefs != null && id != null && await finishGuestSlot(prefs, id)) {
    await ref.read(sessionStoreProvider).retireGuest();
  }
  await _startSession(ref, account);
}

final signInProvider = Provider<Future<void> Function(String, String)>(
  (ref) => (email, password) async => _startAccount(
        ref,
        await ref.read(authClientProvider).login(email.trim(), password),
      ),
);

final signUpProvider = Provider<Future<void> Function(String, String, String)>(
  (ref) => (email, password, name) async {
    await ref.read(ensurePlayerProvider)();
    final guest = ref.read(sessionProvider);
    if (guest == null || !guest.isGuest) {
      throw const ApiException('auth_failed');
    }
    final auth = ref.read(authClientProvider);
    AuthSession account;
    try {
      account = await auth.upgrade(guest, email.trim(), password, name.trim());
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
      final fresh = await ref.read(refreshSessionProvider)();
      if (fresh == null || !fresh.isGuest || guest.userId != fresh.userId) {
        rethrow;
      }
      account = await auth.upgrade(fresh, email.trim(), password, name.trim());
    }
    if (account.userId != guest.userId ||
        ref.read(sessionProvider)?.userId != guest.userId) {
      throw const ApiException('guest_mismatch');
    }
    await _startAccount(ref, account);
  },
);

final signOutProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    final session = ref.read(sessionProvider);
    if (session != null) {
      await ref.read(authClientProvider).logout(session);
    }
    await _startSession(ref, null);
  },
);

final signOutAllProvider = Provider<Future<void> Function()>((ref) => () async {
      final session = ref.read(sessionProvider);
      if (session != null) {
        await ref.read(authClientProvider).logout(session, all: true);
      }
      await _startSession(ref, null);
    });

final outboxProvider = Provider<Outbox>((ref) => Outbox(
      ref.watch(apiClientProvider),
      preferences: ref.watch(preferencesProvider),
      owner: ref.watch(localOwnerProvider),
    ));

final coursesProvider = FutureProvider<List<Course>>(
  (ref) => ref.watch(apiClientProvider).listCourses(place: 'hermitage'),
);

final courseProvider = FutureProvider.family<Course, String>(
  (ref, slug) => ref.watch(apiClientProvider).getCourse(slug),
);

final profileProvider = FutureProvider<Profile>(
  (ref) async {
    var active = true;
    ref.onDispose(() => active = false);
    final profile = await ref.watch(apiClientProvider).getProfile();
    if (active) {
      ref.read(cachedVasilySkinProvider.notifier).state = profile.equippedSkin;
    }
    return profile;
  },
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
final pendingVisitsProvider = StateProvider<List<OutboxEvent>>(
    (ref) => ref.watch(outboxProvider).pending);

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
    if (outbox != ref.read(outboxProvider)) return result;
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

enum CheckInOutcome { synced, pending, rejected, storageFailed }

/// Records a check-in locally, then tries to sync. The hall shows as visited from the
/// local write, so it updates instantly and correctly with no network.
final checkInProvider = Provider<
    Future<CheckInOutcome> Function(String, VisitMode, {String? answer})>(
  (ref) => (hallSlug, mode, {answer}) async {
    final outbox = ref.read(outboxProvider);
    final event = outbox.record(hallSlug: hallSlug, mode: mode, answer: answer);
    try {
      await outbox.persist();
    } on ApiException {
      return CheckInOutcome.storageFailed;
    }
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
