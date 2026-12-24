import 'package:flutter/widgets.dart';

/// Crisp, GPU-friendly duration presets for Mockuply's clay UI kit.
///
/// All interactive transitions stay within ~100–160 ms so clicks feel
/// immediate even on lightweight PCs. When Instant motion is active,
/// [ClayMotion] maps every preset (except [toast] auto-dismissal) to
/// [Duration.zero].
class ClayDurations {
  ClayDurations._();

  static const Duration press = Duration(milliseconds: 100);
  static const Duration hover = Duration(milliseconds: 120);
  static const Duration control = Duration(milliseconds: 120);
  static const Duration popover = Duration(milliseconds: 130);
  static const Duration panel = Duration(milliseconds: 140);
  static const Duration dialog = Duration(milliseconds: 150);
  static const Duration crossfade = Duration(milliseconds: 140);
  static const Duration stagger = Duration.zero;
  static const Duration toast = Duration(seconds: 3);
}

/// Drives an [AnimationController] with a crisp ease-out curve.
///
/// When [duration] is [Duration.zero] the controller snaps straight to [target]
/// without scheduling a ticker frame.
extension MotionTo on AnimationController {
  TickerFuture motionTo(
    double target, {
    required Duration duration,
    Curve curve = Curves.easeOutCubic,
  }) {
    if (duration == Duration.zero) {
      stop();
      value = target;
      return TickerFuture.complete();
    }
    return animateTo(target, duration: duration, curve: curve);
  }
}

/// Reduced-motion / Instant-motion aware settings for the clay kit.
class ClayMotion {
  /// True when crisp ~100–160 ms transitions are enabled; false in Instant
  /// motion mode (`Duration.zero`).
  final bool enabled;

  const ClayMotion({required this.enabled});

  /// Crisp default motion preset (~100–160 ms ease-out).
  const ClayMotion.crisp() : enabled = true;

  /// Instant motion preset (`Duration.zero` transitions).
  const ClayMotion.instant() : enabled = false;

  /// True when Instant motion (`Duration.zero`) is active.
  bool get instant => !enabled;

  /// Returns [base] when animations are enabled, or [Duration.zero] when
  /// Instant motion is active.
  Duration duration(Duration base) => enabled ? base : Duration.zero;

  Duration get press => duration(ClayDurations.press);
  Duration get hover => duration(ClayDurations.hover);
  Duration get control => duration(ClayDurations.control);
  Duration get popover => duration(ClayDurations.popover);
  Duration get panel => duration(ClayDurations.panel);
  Duration get dialog => duration(ClayDurations.dialog);
  Duration get crossfade => duration(ClayDurations.crossfade);

  /// Staggered entrances are disabled across the app for immediate UI.
  Duration get stagger => Duration.zero;
  Duration staggerFor(int index) => Duration.zero;

  Curve get curve => Curves.easeOutCubic;
  Curve get reverseCurve => Curves.easeInCubic;

  /// Heavy decorative jelly/skew/ripple physics are disabled globally.
  double get squash => 0.0;
  bool get skew => false;
  bool get ripple => false;

  static ClayMotion of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ClayMotionScope>();
    if (scope != null) return scope.motion;
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ClayMotion(enabled: !disabled);
  }
}

/// Exposes [ClayMotion] to descendants so every clay control honors both the
/// user's Instant-motion toggle and OS reduced-motion settings.
class ClayMotionScope extends InheritedWidget {
  final ClayMotion motion;

  const ClayMotionScope({super.key, required this.motion, required super.child});

  /// Builds the scope from the ambient [MediaQuery.disableAnimations].
  static Widget fromMediaQuery({required Widget child}) {
    return Builder(
      builder: (context) {
        final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return ClayMotionScope(motion: ClayMotion(enabled: !disabled), child: child);
      },
    );
  }

  @override
  bool updateShouldNotify(ClayMotionScope oldWidget) => oldWidget.motion.enabled != motion.enabled;
}
