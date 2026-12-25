import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/expeditions/game_controller.dart';
import 'api_client.dart';
import 'progress_sync.dart';
import 'providers.dart';

/// Network availability is a wake-up signal. Only an API response tells us
/// whether the server is reachable (e.g. on museum Wi-Fi).
final connectionRestoredProvider = Provider<Stream<void>>((ref) =>
    Connectivity()
        .onConnectivityChanged
        .where((links) => links.any((link) => link != ConnectivityResult.none))
        .map((_) {}));

final _pendingPracticeCount = Provider.autoDispose<int>((ref) {
  ref.watch(progressRevisionProvider);
  return ref.watch(progressJournalProvider).pending.length;
});

final automaticSyncProvider = Provider.autoDispose<void>((ref) {
  if (ref.watch(serverDioProvider) == null) return;
  final sync = _AutomaticSync(ref);
  ref.onDispose(sync.dispose);
  final lifecycle = AppLifecycleListener(onStateChange: sync.lifecycle);
  ref.onDispose(lifecycle.dispose);
  final connection = ref
      .watch(connectionRestoredProvider)
      .listen((_) => sync.wake(), onError: (Object _) => sync.wake());
  ref.onDispose(() => unawaited(connection.cancel()));

  ref.listen(signedInUserEpochProvider, (_, __) => sync.playerChanged());
  ref.listen(adventureGameProvider.select((game) => game.pending.length),
      (before, after) {
    if (after > (before ?? 0)) sync.changed();
  });
  ref.listen(pendingVisitsProvider.select((events) => events.length),
      (before, after) {
    if (after > (before ?? 0)) sync.changed();
  });
  ref.listen(_pendingPracticeCount, (before, after) {
    if (after > (before ?? 0)) sync.changed();
  });
  // Schedule after the current build. No request gates the first frame.
  sync.wake();
});

class _AutomaticSync {
  _AutomaticSync(this.ref);
  final Ref ref;
  Timer? _timer;
  bool _active = true, _disposed = false, _running = false;
  bool _connecting = false, _pull = false, _again = false;
  int _delaySeconds = 2;

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }

  void lifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _active = true;
      wake();
    } else if (state != AppLifecycleState.inactive) {
      _active = false;
      _timer?.cancel();
    }
  }

  void playerChanged() {
    // Successful guest provisioning is already followed by a full sync.
    if (!_connecting || ref.read(sessionProvider)?.isGuest != true) wake();
  }

  void wake() {
    _pull = true;
    _delaySeconds = 2;
    _schedule(Duration.zero);
  }

  void changed() {
    if (_timer?.isActive == true) return;
    _schedule(const Duration(milliseconds: 300));
  }

  void _schedule(Duration delay) {
    if (_disposed || !_active) return;
    if (_running) {
      _again = true;
      return;
    }
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(_run()));
  }

  Future<void> _run() async {
    _running = true;
    final pull = _pull || ref.read(sessionProvider) == null;
    _pull = false;
    var retry = false;
    try {
      if (ref.read(sessionProvider) == null) {
        _connecting = true;
        await ref.read(ensurePlayerProvider)();
        _connecting = false;
      }
      if (_disposed || !_active) return;
      final epoch = ref.read(signedInUserEpochProvider);
      bool current() =>
          !_disposed && _active && ref.read(signedInUserEpochProvider) == epoch;

      // Visits can credit the same wallet that the adventure response returns.
      final visits = ref.read(outboxProvider);
      final hadVisits = visits.pending.isNotEmpty;
      if (hadVisits) {
        await ref.read(syncOutboxProvider)();
        if (!current()) return;
        retry = visits.pending.isNotEmpty;
      }
      if (pull ||
          hadVisits ||
          ref.read(adventureGameProvider).pending.isNotEmpty) {
        final reached = await ref.read(adventureGameProvider.notifier).sync();
        if (!current()) return;
        retry |= !reached || ref.read(adventureGameProvider).pending.isNotEmpty;
      }
      final journal = ref.read(progressJournalProvider);
      if (pull || journal.pending.isNotEmpty) {
        await ref.read(progressSyncProvider.notifier).sync();
        if (!current()) return;
        retry |= journal.pending.isNotEmpty ||
            ref.read(progressSyncProvider) == ProgressSyncStatus.offline;
      }
    } on ApiException catch (error) {
      retry = error.isOffline ||
          error.statusCode == 429 ||
          (error.statusCode ?? 0) >= 500;
      if (error.statusCode == 429) _delaySeconds = 60;
    } catch (error) {
      // Storage/plugin failures must not break the player's current task.
      debugPrint('Automatic sync interrupted (${error.runtimeType})');
      retry = true;
    } finally {
      _connecting = false;
      _running = false;
      if (retry) _pull = true;
      if (_again) {
        _again = false;
        _schedule(const Duration(milliseconds: 300));
      } else if (retry) {
        _schedule(Duration(seconds: _delaySeconds));
        _delaySeconds = min(_delaySeconds * 2, 60);
      } else {
        _delaySeconds = 2;
      }
    }
  }
}
