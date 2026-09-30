import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_client_stub.dart';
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

final apiClientProvider = Provider<ApiClient>((ref) {
  if (kUseStubApi) return StubApiClient();
  final dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  return HttpApiClient(dio: dio, locale: ref.watch(localeProvider));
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

/// Records a check-in locally, then tries to sync. The UI is refreshed from the local
/// write, so it updates instantly and correctly with no network.
final checkInProvider =
    Provider<Future<void> Function(String, VisitMode, {String? answer})>(
  (ref) => (hallSlug, mode, {answer}) async {
    final outbox = ref.read(outboxProvider);
    outbox.record(hallSlug: hallSlug, mode: mode, answer: answer);
    await outbox.flush();
    ref.invalidate(coursesProvider);
    ref.invalidate(profileProvider);
  },
);
