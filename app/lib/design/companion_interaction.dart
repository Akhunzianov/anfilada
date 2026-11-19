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
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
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
  }

  void _sayHello() {
    if (!widget.enabled) return;
    _returnToIdle?.cancel();
    setState(() {
      _reaction = VasilyTouchReaction.values[_nextReaction];
      _nextReaction = (_nextReaction + 1) % VasilyTouchReaction.values.length;
    });
    if (_canAnimate) {
      _clock.forward(from: 0);
    } else {
      _clock.stop();
    }
    _returnToIdle = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _reaction = null);
    });
  }

  @override
  void dispose() {
    _returnToIdle?.cancel();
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
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          SizedBox.square(
                              dimension: widget.size,
                              child: reaction == null
                                  ? idle
                                  : AnimatedBuilder(
                                      animation: _clock,
                                      builder: (context, _) => CustomPaint(
                                          painter: PixelCatPainter(
                                              _canAnimate
                                                  ? (_clock.value * 47).floor()
                                                  : 22,
                                              false,
                                              skin: widget.skin,
                                              touchReaction: reaction)))),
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
