import 'package:flutter/material.dart';

/// Lightweight no-op handle kept for public API compatibility.
///
/// The previous 6-controller multi-spring squash/skew/rotation/ripple engine
/// was removed so interactive controls stay crisp and fast on lightweight PCs.
class JellyController {
  void poke({double? squash}) {}

  void release() {}

  void tap({double? squash}) {}

  void velocity(double velocityX, {double velocityY = 0}) {}

  void settle() {}

  void wobble({double radians = 0.1}) {}

  bool get isAttached => false;
}

/// Zero-overhead passthrough replacement for the legacy multi-spring jelly
/// transform wrapper.
class JellyTransform extends StatelessWidget {
  final Widget child;
  final JellyController? controller;
  final double? squash;
  final Object? spring;
  final ValueChanged<double>? onRipple;
  final bool surfaceRipple;
  final Alignment alignment;

  const JellyTransform({
    super.key,
    required this.child,
    this.controller,
    this.squash,
    this.spring,
    this.onRipple,
    this.surfaceRipple = false,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) => child;
}

/// Surface ripples are disabled; always returns `-1`.
class JellyRipple extends InheritedWidget {
  final double time;

  const JellyRipple({super.key, required this.time, required super.child});

  static double of(BuildContext context) => -1;

  @override
  bool updateShouldNotify(JellyRipple oldWidget) => oldWidget.time != time;
}
