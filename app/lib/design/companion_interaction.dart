import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/pixel_trial/pixel_art.dart';
import 'tokens.dart';

class InteractiveVasily extends StatefulWidget {
  const InteractiveVasily(
      {required this.label,
      required this.hint,
      required this.reactions,
      this.size = 240,
      this.skin = 'vasily.default',
      this.animate = true,
      this.loop = true,
      this.enabled = true,
      this.motion = VasilyMotion.idle,
      super.key})
      : assert(reactions.length == 3);

  final String label, hint, skin;
  final List<String> reactions;
  final double size;
  final bool animate, loop, enabled;
  final VasilyMotion motion;

  @override
  State<InteractiveVasily> createState() => _InteractiveVasilyState();
}

class _InteractiveVasilyState extends State<InteractiveVasily>
    with TickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  late final AnimationController _wander =
      AnimationController(vsync: this, duration: const Duration(seconds: 8));
  bool _hovered = false;
  Timer? _wanderPause;

  @override
  void initState() {
    super.initState();
    _wander.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _wanderPause = Timer(const Duration(seconds: 8), _syncWander);
      }
    });
  }

  Timer? _returnToIdle;
  VasilyTouchReaction? _reaction;
  int _nextReaction = 0;
  bool _focused = false;

  bool get _canAnimate =>
      widget.animate &&
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_canAnimate) _clock.stop();
    _syncWander();
  }

  @override
  void didUpdateWidget(InteractiveVasily oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _returnToIdle?.cancel();
      _clock.stop();
      _reaction = null;
    } else if (!_canAnimate) {
      _clock.stop();
    }
    _syncWander();
  }

  void _syncWander() {
    if (_canAnimate &&
        widget.enabled &&
        widget.loop &&
        !_hovered &&
        _reaction == null) {
      if (!_wander.isAnimating) {
        _wander.forward(from: _wander.isCompleted ? 0 : _wander.value);
      }
    } else {
      _wander.stop();
    }
  }

  void _sayHello() {
    if (!widget.enabled) return;
    _returnToIdle?.cancel();
    setState(() {
      _reaction = VasilyTouchReaction.values[_nextReaction];
      _nextReaction = (_nextReaction + 1) % VasilyTouchReaction.values.length;
    });
    _syncWander();
    if (_canAnimate) {
      _clock.forward(from: 0);
    } else {
      _clock.stop();
    }
    _returnToIdle = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _reaction = null);
        _syncWander();
      }
    });
  }

  @override
  void dispose() {
    _returnToIdle?.cancel();
    _wanderPause?.cancel();
    _wander.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final idle = PixelVasily(
        size: widget.size,
        skin: widget.skin,
        animate: widget.animate,
        loop: widget.loop,
        motion: widget.motion);
    if (!widget.enabled) return idle;
    final reaction = _reaction;
    final caption =
        reaction == null ? widget.hint : widget.reactions[reaction.index];
    return Semantics(
        button: true,
        focusable: true,
        focused: _focused,
        liveRegion: reaction != null,
        label: widget.label,
        hint: widget.hint,
        value: reaction == null ? '' : caption,
        onTap: _sayHello,
        child: ExcludeSemantics(
            child: FocusableActionDetector(
                mouseCursor: SystemMouseCursors.click,
                onShowFocusHighlight: (value) =>
                    setState(() => _focused = value),
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) => _sayHello())
                },
                child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _sayHello,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            border: Border.all(
                                width: 2,
                                color: _focused
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.transparent)),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MouseRegion(
                                onEnter: (_) {
                                  _hovered = true;
                                  _syncWander();
                                },
                                onExit: (_) {
                                  _hovered = false;
                                  _syncWander();
                                },
                                child: SizedBox(
                                  width: widget.size,
                                  height: widget.size,
                                  child: AnimatedBuilder(
                                    animation:
                                        Listenable.merge([_wander, _clock]),
                                    builder: (context, _) {
                                      final roaming =
                                          _canAnimate && widget.loop;
                                      final t = _wander.value;
                                      final walking = roaming &&
                                          reaction == null &&
                                          !_hovered &&
                                          ((t > .15 && t < .4) ||
                                              (t > .6 && t < .9));
                                      final outward = Curves.easeInOut
                                          .transform(((t - .15) / .25)
                                              .clamp(0.0, 1.0));
                                      final homeward = Curves.easeInOut
                                          .transform(
                                              ((t - .6) / .3).clamp(0.0, 1.0));
                                      final x = roaming
                                          ? ((outward - homeward) *
                                                  widget.size *
                                                  .1)
                                              .roundToDouble()
                                          : 0.0;
                                      final spriteScale = (widget.size / 64)
                                          .floor()
                                          .clamp(1, 20);
                                      // Feet follow distance covered, so they cannot run in place.
                                      final gaitFrame =
                                          (x / spriteScale * 3).round();
                                      return Stack(
                                          clipBehavior: Clip.hardEdge,
                                          children: [
                                            if (reaction != null)
                                              Positioned(
                                                  top: 8,
                                                  right: widget.size * .2,
                                                  child: Text(
                                                      reaction ==
                                                              VasilyTouchReaction
                                                                  .purr
                                                          ? '♥'
                                                          : '✦',
                                                      style: const TextStyle(
                                                          fontFamily:
                                                              AppFonts.display,
                                                          fontSize: 26,
                                                          color: AppColors
                                                              .palaceGold))),
                                            Center(
                                                child: Transform.translate(
                                                    key: const ValueKey(
                                                        'vasily-roaming-offset'),
                                                    offset: Offset(x, 0),
                                                    child: SizedBox.square(
                                                        dimension: widget.size,
                                                        child: !roaming &&
                                                                reaction == null
                                                            ? idle
                                                            : CustomPaint(
                                                                painter: PixelCatPainter(
                                                                    reaction != null
                                                                        ? (_canAnimate ? (_clock.value * 47).floor() : 22)
                                                                        : walking
                                                                            ? gaitFrame
                                                                            : (t * 48).floor(),
                                                                    false,
                                                                    skin: widget.skin,
                                                                    touchReaction: reaction,
                                                                    motion: walking ? VasilyMotion.walking : widget.motion))))),
                                          ]);
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                  width: widget.size,
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.sm,
                                          vertical: AppSpacing.xs),
                                      child: Text(caption,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium))),
                            ]))))));
  }
}
