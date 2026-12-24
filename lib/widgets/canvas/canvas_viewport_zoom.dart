import 'package:flutter/widgets.dart';

/// Publishes the workspace zoom factor to the canvas, so selection chrome
/// (handles, borders) can keep a constant on-screen size whatever the zoom
/// level. Notifies dependents only when the zoom scale actually changes,
/// never on pure pan translation.
class CanvasViewportZoom extends StatefulWidget {
  final TransformationController controller;
  final Widget child;

  const CanvasViewportZoom({super.key, required this.controller, required this.child});

  /// Current zoom factor, or 1.0 outside a zoomable workspace. Registers a
  /// dependency, so call it only from widgets that need the live zoom.
  static double of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<_CanvasViewportZoomScope>();
    return w?.notifier?.value ?? 1.0;
  }

  @override
  State<CanvasViewportZoom> createState() => _CanvasViewportZoomState();
}

class _CanvasViewportZoomState extends State<CanvasViewportZoom> {
  late final ValueNotifier<double> _scale = ValueNotifier<double>(widget.controller.value.getMaxScaleOnAxis());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTransformChanged);
  }

  @override
  void didUpdateWidget(CanvasViewportZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTransformChanged);
      widget.controller.addListener(_onTransformChanged);
      _onTransformChanged();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTransformChanged);
    _scale.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final next = widget.controller.value.getMaxScaleOnAxis();
    if ((next - _scale.value).abs() > 1e-9) {
      _scale.value = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _CanvasViewportZoomScope(notifier: _scale, child: widget.child);
  }
}

class _CanvasViewportZoomScope extends InheritedNotifier<ValueNotifier<double>> {
  const _CanvasViewportZoomScope({required ValueNotifier<double> super.notifier, required super.child});
}
