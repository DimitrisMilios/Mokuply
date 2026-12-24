import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';

/// Sunken track, raised round knob, filled portion in primary.
///
/// Grabbing scales the knob smoothly and shows a GPU-composited value bubble
/// above it (~100–120 ms ease-out, 0 ms in Instant motion).
class ClaySlider extends StatefulWidget {
  final String? label;
  final String? valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// Fill the track from the left (default) or show no fill.
  final bool filled;

  const ClaySlider({
    super.key,
    this.label,
    this.valueText,
    required this.value,
    required this.min,
    required this.max,
    this.onChanged,
    this.onChangeEnd,
    this.filled = true,
  });

  @override
  State<ClaySlider> createState() => _ClaySliderState();
}

class _ClaySliderState extends State<ClaySlider> with TickerProviderStateMixin {
  static const double _trackH = 12;
  static const double _knob = 22;
  static const double _hitH = 32;

  late final AnimationController _grab;
  late final AnimationController _fill;
  late final Listenable _merged;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _grab = AnimationController(vsync: this, value: 0);
    _fill = AnimationController(vsync: this, value: _t(widget.value));
    _merged = Listenable.merge([_grab, _fill]);
  }

  double _t(double v) {
    if (widget.max <= widget.min) return 0;
    return ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
  }

  @override
  void didUpdateWidget(ClaySlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && oldWidget.value != widget.value) {
      final motion = ClayMotion.of(context);
      _fill.motionTo(_t(widget.value), duration: motion.control, curve: motion.curve);
    } else if (_dragging) {
      _fill.value = _t(widget.value);
    }
  }

  @override
  void dispose() {
    _grab.dispose();
    _fill.dispose();
    super.dispose();
  }

  void _setFromDx(double dx, double width) {
    final t = ((dx - _knob / 2) / (width - _knob)).clamp(0.0, 1.0);
    final v = widget.min + t * (widget.max - widget.min);
    _fill.value = t;
    widget.onChanged?.call(v);
  }

  void _start(DragStartDetails d, double width) {
    final motion = ClayMotion.of(context);
    _dragging = true;
    _grab.motionTo(1, duration: motion.press, curve: motion.curve);
    _setFromDx(d.localPosition.dx, width);
  }

  void _update(DragUpdateDetails d, double width) {
    _setFromDx(d.localPosition.dx, width);
  }

  void _end() {
    final motion = ClayMotion.of(context);
    _dragging = false;
    _grab.motionTo(0, duration: motion.press, curve: motion.curve);
    widget.onChangeEnd?.call(widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;

    final slider = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: enabled ? (d) => _start(d, width) : null,
            onHorizontalDragUpdate: enabled ? (d) => _update(d, width) : null,
            onHorizontalDragEnd: enabled ? (_) => _end() : null,
            onHorizontalDragCancel: enabled ? _end : null,
            onTapDown: enabled
                ? (d) {
                    final motion = ClayMotion.of(context);
                    _grab.motionTo(1, duration: motion.press, curve: motion.curve);
                    _setFromDx(d.localPosition.dx, width);
                  }
                : null,
            onTapUp: enabled ? (_) => _end() : null,
            onTapCancel: enabled ? _end : null,
            child: SizedBox(
              height: _hitH,
              child: AnimatedBuilder(
                animation: _merged,
                builder: (context, _) {
                  final t = _fill.value.clamp(0.0, 1.0);
                  final g = _grab.value.clamp(0.0, 1.0);
                  final knobX = t * (width - _knob);
                  final scale = 1 + 0.2 * g;
                  Widget knob = const DecoratedBox(
                    decoration: ClayDecoration(
                      color: AppColors.clay,
                      radius: _knob / 2,
                      depth: 3,
                      lift: 5,
                      shadowOpacity: 0.26,
                      edgeOpacity: 0.14,
                    ),
                  );
                  if (!enabled) {
                    knob = Opacity(opacity: 0.5, child: knob);
                  }
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      // Track
                      Positioned(
                        left: 0,
                        right: 0,
                        top: (_hitH - _trackH) / 2,
                        height: _trackH,
                        child: DecoratedBox(
                          decoration: ClayDecoration.well(radius: _trackH / 2, depth: 3),
                          child: widget.filled
                              ? Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: ((knobX + _knob / 2) / width).clamp(0.0, 1.0),
                                    heightFactor: 1,
                                    child: Container(
                                      margin: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(_trackH / 2),
                                        gradient: const LinearGradient(
                                          colors: [AppColors.primaryLight, AppColors.primary],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      // Value bubble (GPU-composited FadeTransition, no Opacity saveLayer)
                      if (widget.valueText != null)
                        Positioned(
                          left: knobX + _knob / 2 - 28,
                          top: -26,
                          width: 56,
                          child: IgnorePointer(
                            child: FadeTransition(
                              opacity: _grab,
                              child: Transform.scale(
                                scale: 0.75 + 0.25 * g,
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: const ClayDecoration(
                                    color: AppColors.clay,
                                    radius: 12,
                                    depth: 3,
                                    lift: 6,
                                    shadowOpacity: 0.18,
                                  ),
                                  child: Text(
                                    widget.valueText!,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: AppDimensions.fontSm,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Knob
                      Positioned(
                        left: knobX,
                        top: (_hitH - _knob) / 2,
                        width: _knob,
                        height: _knob,
                        child: Transform.scale(
                          scale: scale,
                          child: knob,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );

    if (widget.label == null && widget.valueText == null) {
      return RepaintBoundary(child: slider);
    }

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.label != null)
                Text(
                  widget.label!,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppDimensions.fontBody,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (widget.valueText != null)
                Text(
                  widget.valueText!,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppDimensions.fontSm,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          slider,
        ],
      ),
    );
  }
}
