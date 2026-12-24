import 'package:flutter/material.dart';
import '../../../widgets/clay/clay.dart';

/// One floating panel's entrance / exit state: a crisp 140 ms ease-out slide
/// (0 ms in Instant motion) from 0 (hidden, off along [direction] by [travel])
/// to 1 (in place). Zero velocity skew, zero stagger delays.
class PanelFlight {
  final AnimationController progress;

  /// Unit vector pointing to where the panel hides.
  final Offset direction;

  double travel = 0;
  bool fade = true;
  bool showing = false;
  bool _disposed = false;

  PanelFlight({required TickerProvider vsync, required this.direction})
    : progress = AnimationController(vsync: vsync, value: 0);

  void fly({
    required bool show,
    required double travel,
    required bool fade,
    required ClayMotion motion,
    Duration delay = Duration.zero,
  }) {
    if (_disposed) return;
    this.travel = travel;
    this.fade = fade;
    showing = show;
    progress.motionTo(show ? 1.0 : 0.0, duration: motion.panel, curve: motion.curve);
  }

  void dispose() {
    _disposed = true;
    progress.dispose();
  }
}

/// Paints a panel at its flight offset using GPU-composited [FadeTransition]
/// (never an `Opacity` `saveLayer`). Input is never blocked during entrance;
/// only hidden/exiting panels ignore pointers. Fully hidden panels are taken
/// offstage with their tickers stopped.
class FlyingPanel extends StatelessWidget {
  final PanelFlight flight;
  final Widget child;

  const FlyingPanel({super.key, required this.flight, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flight.progress,
      child: child,
      builder: (context, child) {
        final t = flight.progress.value;
        final hidden = !flight.progress.isAnimating && t < 0.01;
        if (hidden) {
          return Offstage(offstage: true, child: TickerMode(enabled: false, child: child!));
        }

        final remaining = 1 - t;
        final offset = Offset(
          flight.direction.dx * flight.travel * remaining,
          flight.direction.dy * flight.travel * remaining,
        );

        Widget w = child!;
        if (offset != Offset.zero) {
          w = Transform.translate(offset: offset, child: w);
        }
        if (flight.fade) {
          w = FadeTransition(opacity: flight.progress, child: w);
        }
        return IgnorePointer(ignoring: !flight.showing, child: w);
      },
    );
  }
}
