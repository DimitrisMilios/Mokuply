import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/motion/clay_motion.dart';
import 'jelly_transform.dart';

/// The pointer layer shared by every clay control: crisp hover and press
/// transitions (~100–120 ms ease-out, 0 ms in Instant motion), cursor, and
/// hit testing without Material splashes.
class ClayPressable extends StatefulWidget {
  final Widget Function(BuildContext context, double hover, double press, Widget? child) builder;
  final Widget? child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GestureTapDownCallback? onTapDown;
  final bool enabled;

  /// Legacy parameters kept for source compatibility; jelly physics are off.
  final double? squash;
  final bool surfaceRipple;
  final JellyController? jelly;

  final MouseCursor cursor;
  final HitTestBehavior behavior;

  const ClayPressable({
    super.key,
    required this.builder,
    this.child,
    this.onTap,
    this.onLongPress,
    this.onTapDown,
    this.enabled = true,
    this.squash,
    this.surfaceRipple = false,
    this.jelly,
    this.cursor = SystemMouseCursors.click,
    this.behavior = HitTestBehavior.opaque,
  });

  @override
  State<ClayPressable> createState() => _ClayPressableState();
}

class _ClayPressableState extends State<ClayPressable> with TickerProviderStateMixin {
  // Created lazily on first hover or press so untouched controls create zero tickers.
  final _Tick _tick = _Tick();
  AnimationController? _hoverController;
  AnimationController? _pressController;

  AnimationController get _hover =>
      _hoverController ??= AnimationController(vsync: this, value: 0)..addListener(_tick.ping);
  AnimationController get _press =>
      _pressController ??= AnimationController(vsync: this, value: 0)..addListener(_tick.ping);

  @override
  void dispose() {
    _hoverController?.dispose();
    _pressController?.dispose();
    _tick.dispose();
    super.dispose();
  }

  ClayMotion get _motion => ClayMotion.of(context);

  bool get _interactive => widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  void _onEnter(PointerEnterEvent _) {
    if (!_interactive) return;
    _hover.motionTo(1, duration: _motion.hover, curve: _motion.curve);
  }

  void _onExit(PointerExitEvent _) {
    if (_hoverController == null) return;
    _hover.motionTo(0, duration: _motion.hover, curve: _motion.curve);
  }

  void _down(TapDownDetails d) {
    if (!_interactive) return;
    _press.motionTo(1, duration: _motion.press, curve: _motion.curve);
    widget.onTapDown?.call(d);
  }

  void _up() {
    if (_pressController == null) return;
    _press.motionTo(0, duration: _motion.press, curve: _motion.curve);
  }

  @override
  Widget build(BuildContext context) {
    final content = AnimatedBuilder(
      animation: _tick,
      child: widget.child,
      builder: (context, child) =>
          widget.builder(context, _hoverController?.value ?? 0, _pressController?.value ?? 0, child),
    );

    return MouseRegion(
      cursor: _interactive ? widget.cursor : MouseCursor.defer,
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        behavior: widget.behavior,
        onTapDown: _down,
        onTapUp: (_) => _up(),
        onTapCancel: _up,
        onTap: _interactive ? widget.onTap : null,
        onLongPress: _interactive ? widget.onLongPress : null,
        child: content,
      ),
    );
  }
}

/// Relays lazily-created controller frames without allocating a new merged listenable.
class _Tick extends ChangeNotifier {
  void ping() => notifyListeners();
}
