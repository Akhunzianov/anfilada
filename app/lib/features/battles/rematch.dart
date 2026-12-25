import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'battle_providers.dart';

/// The live socket closes at the end of a game. Both players can still
/// negotiate a new one, including when revisiting a turn-based result.
class RematchControls extends ConsumerStatefulWidget {
  const RematchControls({super.key, required this.battle});
  final BattleState battle;

  @override
  ConsumerState<RematchControls> createState() => _RematchControlsState();
}

class _RematchControlsState extends ConsumerState<RematchControls> {
  late Rematch _status;
  Timer? _timer;
  bool _busy = false;
  bool _error = false;
  bool _follow = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _status = widget.battle.rematch;
    _follow = _status.requestedBy == widget.battle.me && _status.code == null;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_status.code != null) return;
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (ModalRoute.of(context)?.isCurrent == true) {
        _update(RematchAction.read);
      } else {
        _schedule();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _open(String code) => context.pushReplacement('/battle/$code');

  Future<void> _update(RematchAction action) async {
    final api = ref.read(apiClientProvider);
    if (api is! RematchApi || _busy) return;
    final ticket = ++_revision;
    _timer?.cancel();
    final play = action == RematchAction.play;
    final read = action == RematchAction.read;
    if (!read) setState(() => _busy = true);
    try {
      final result =
          await (api as RematchApi).rematch(widget.battle.code, action);
      if (!mounted || ticket != _revision) return;
      if (!read) _follow = play;
      if (result.code != _status.code ||
          result.requestedBy != _status.requestedBy ||
          _error ||
          _busy) {
        setState(() {
          _status = result;
          _error = false;
          _busy = false;
        });
        ref.invalidate(myBattlesProvider);
      }
      if (result.code != null &&
          _follow &&
          ModalRoute.of(context)?.isCurrent == true) {
        _open(result.code!);
        return;
      }
    } on ApiException {
      if (!mounted || ticket != _revision) return;
      setState(() {
        _error = true;
        _busy = false;
      });
    }
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final ready = _status.code;
    final waiting = _status.requestedBy == widget.battle.me && ready == null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error) Text(l.authServerUnreachable, textAlign: TextAlign.center),
      if (waiting) ...[
        Text(l.rematchWaiting,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium),
        TextButton(
            onPressed: _busy ? null : () => _update(RematchAction.cancel),
            child: Text(l.rematchCancel))
      ] else
        FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.palaceGold,
                foregroundColor: AppColors.ink),
            icon: const Icon(Icons.replay),
            label: Text(ready != null
                ? l.rematchOpen
                : _status.requestedBy != null
                    ? l.rematchAccept
                    : l.rematchAsk),
            onPressed: _busy
                ? null
                : ready != null
                    ? () => _open(ready)
                    : () => _update(RematchAction.play)),
      TextButton(
          onPressed: () => context.go('/battles'),
          child: Text(l.battlePlayAgain))
    ]);
  }
}
