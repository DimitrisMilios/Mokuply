import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import '../../../widgets/clay/clay.dart';

/// One slot of the strip (a tab or a card). A new slot grows in from width 0
/// with crisp 140 ms ease-out motion (0 ms in Instant motion); a leaving slot
/// collapses smoothly.
class ScreenSlot extends StatefulWidget {
  final double width;
  final bool enter;
  final bool leaving;
  final Widget child;

  const ScreenSlot({super.key, required this.width, required this.enter, required this.leaving, required this.child});

  @override
  State<ScreenSlot> createState() => _ScreenSlotState();
}

class _ScreenSlotState extends State<ScreenSlot> with SingleTickerProviderStateMixin {
  late bool _grown = !widget.enter;
  late final AnimationController _opacity = AnimationController(
    vsync: this,
    value: (widget.enter || widget.leaving) ? 0.0 : 1.0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.enter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _grown = true);
        final motion = ClayMotion.of(context);
        _opacity.motionTo(widget.leaving ? 0.0 : 1.0, duration: motion.panel, curve: motion.curve);
      });
    }
  }

  @override
  void didUpdateWidget(ScreenSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.leaving != widget.leaving) {
      final motion = ClayMotion.of(context);
      final bool collapsed = widget.leaving || !_grown;
      _opacity.motionTo(collapsed ? 0.0 : 1.0, duration: motion.panel, curve: motion.curve);
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = ClayMotion.of(context);
    final bool collapsed = widget.leaving || !_grown;
    return AnimatedSize(
      duration: motion.panel,
      curve: motion.curve,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: collapsed ? 0 : widget.width,
        child: OverflowBox(
          minWidth: widget.width,
          maxWidth: widget.width,
          fit: OverflowBoxFit.deferToChild,
          alignment: Alignment.centerLeft,
          child: FadeTransition(
            opacity: _opacity,
            child: AnimatedScale(
              scale: widget.leaving ? 0.94 : 1,
              duration: motion.panel,
              curve: motion.curve,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
