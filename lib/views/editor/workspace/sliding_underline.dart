import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../widgets/clay/clay.dart';
import 'workspace_layout.dart';

/// The one gold bar under the selected tab. Slides crisply (~120 ms ease-out,
/// 0 ms in Instant motion) with cached merged listenables.
class SlidingUnderline extends StatefulWidget {
  final double left;
  final double right;
  final bool visible;

  const SlidingUnderline({super.key, required this.left, required this.right, required this.visible});

  @override
  State<SlidingUnderline> createState() => _SlidingUnderlineState();
}

class _SlidingUnderlineState extends State<SlidingUnderline> with TickerProviderStateMixin {
  late final AnimationController _l = AnimationController.unbounded(vsync: this, value: widget.left);
  late final AnimationController _r = AnimationController.unbounded(vsync: this, value: widget.right);
  late final AnimationController _opacity = AnimationController(vsync: this, value: widget.visible ? 1.0 : 0.0);
  late final Listenable _merged = Listenable.merge([_l, _r]);

  @override
  void didUpdateWidget(SlidingUnderline oldWidget) {
    super.didUpdateWidget(oldWidget);
    final motion = ClayMotion.of(context);
    if (oldWidget.visible != widget.visible) {
      _opacity.motionTo(widget.visible ? 1.0 : 0.0, duration: motion.crossfade, curve: motion.curve);
    }
    if (oldWidget.left == widget.left && oldWidget.right == widget.right) return;
    _l.motionTo(widget.left, duration: motion.control, curve: motion.curve);
    _r.motionTo(widget.right, duration: motion.control, curve: motion.curve);
  }

  @override
  void dispose() {
    _l.dispose();
    _r.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      bottom: 0,
      child: RepaintBoundary(
        child: IgnorePointer(
          child: FadeTransition(
            opacity: _opacity,
            child: AnimatedBuilder(
              animation: _merged,
              builder: (context, _) {
                final double left = _l.value;
                final double width = math.max(0.0, _r.value - left);
                return Transform.translate(
                  offset: Offset(left, 0),
                  child: SizedBox(
                    width: width,
                    height: WorkspaceLayout.underlineHeight,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
