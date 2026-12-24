import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';

class ClaySegment<T> {
  final T value;
  final String? label;
  final IconData? icon;
  final String? tooltip;

  const ClaySegment({required this.value, this.label, this.icon, this.tooltip})
      : assert(label != null || icon != null);
}

/// A sunken track with a raised clay puck that slides crisply to the active
/// option (~120 ms ease-out, 0 ms in Instant motion).
class ClaySegmented<T> extends StatefulWidget {
  final List<ClaySegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final double height;
  final bool expand;

  /// Puck colour. Defaults to clay; pass `AppColors.primary` for a green puck.
  final Color puckColor;
  final Color? selectedForeground;
  final double? segmentWidth;

  const ClaySegmented({
    super.key,
    required this.segments,
    required this.selected,
    this.onChanged,
    this.height = 40,
    this.expand = false,
    this.puckColor = AppColors.clay,
    this.selectedForeground,
    this.segmentWidth,
  });

  @override
  State<ClaySegmented<T>> createState() => _ClaySegmentedState<T>();
}

class _ClaySegmentedState<T> extends State<ClaySegmented<T>> with SingleTickerProviderStateMixin {
  late final AnimationController _pos;
  int _index = 0;
  double? _cachedIntrinsicWidth;

  @override
  void initState() {
    super.initState();
    _index = _indexOf(widget.selected);
    _pos = AnimationController(
      vsync: this,
      lowerBound: 0,
      upperBound: widget.segments.isEmpty ? 1 : widget.segments.length.toDouble(),
      value: _index.toDouble(),
    );
  }

  int _indexOf(T value) {
    final i = widget.segments.indexWhere((s) => s.value == value);
    return i < 0 ? 0 : i;
  }

  @override
  void didUpdateWidget(ClaySegmented<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameSegmentLabels(oldWidget.segments, widget.segments)) {
      _cachedIntrinsicWidth = null;
    }
    final newIndex = _indexOf(widget.selected);
    if (newIndex != _index) {
      _moveTo(newIndex);
    }
  }

  static bool _sameSegmentLabels<T>(List<ClaySegment<T>> a, List<ClaySegment<T>> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].label != b[i].label || (a[i].icon != null) != (b[i].icon != null)) {
        return false;
      }
    }
    return true;
  }

  void _moveTo(int newIndex) {
    final motion = ClayMotion.of(context);
    _index = newIndex;
    _pos.motionTo(newIndex.toDouble(), duration: motion.control, curve: motion.curve);
  }

  void _tap(int i) {
    if (widget.onChanged == null || i == _index) return;
    widget.onChanged!(widget.segments[i].value);
    if (_indexOf(widget.selected) == _index) {
      _moveTo(i);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.segments.length;
    final selectedFg = widget.selectedForeground ??
        (widget.puckColor.computeLuminance() < 0.4 ? AppColors.textOnPrimary : AppColors.primaryDeep);
    const pad = 4.0;

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segW = widget.segmentWidth ??
              (widget.expand && constraints.hasBoundedWidth
                  ? (constraints.maxWidth - pad * 2) / n
                  : _intrinsicSegmentWidth());
          final trackW = segW * n + pad * 2;
          final puckH = widget.height - pad * 2;
          final puckDeco = ClayDecoration(
            color: widget.puckColor,
            radius: puckH / 2,
            depth: 4,
            lift: 6,
            shadowOpacity: 0.18,
            edgeOpacity: 0.10,
            highlightColor:
                widget.puckColor == AppColors.primary ? AppColors.primaryLight : AppColors.clayLight,
            shadeColor: widget.puckColor == AppColors.primary ? AppColors.primaryDeep : AppColors.clayShade,
            highlightOpacity: widget.puckColor == AppColors.primary ? 0.5 : 0.9,
            shadeOpacity: widget.puckColor == AppColors.primary ? 0.5 : 0.16,
          );

          return Container(
            width: trackW,
            height: widget.height,
            decoration: ClayDecoration.well(radius: widget.height / 2, depth: 4),
            child: AnimatedBuilder(
              animation: _pos,
              builder: (context, _) {
                final l = pad + _pos.value * segW;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: l,
                      top: pad,
                      width: segW,
                      height: puckH,
                      child: DecoratedBox(decoration: puckDeco),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: pad),
                        for (var i = 0; i < n; i++)
                          _SegmentLabel(
                            width: segW,
                            height: puckH,
                            segment: widget.segments[i],
                            t: (1.0 - (_pos.value - i).abs()).clamp(0.0, 1.0),
                            selectedColor: selectedFg,
                            onTap: widget.onChanged == null ? null : () => _tap(i),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  double _intrinsicSegmentWidth() {
    final cached = _cachedIntrinsicWidth;
    if (cached != null) return cached;
    var maxW = 0.0;
    for (final s in widget.segments) {
      var w = 24.0;
      if (s.icon != null) w += 18;
      if (s.label != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: s.label,
            style: const TextStyle(fontSize: AppDimensions.fontBody, fontWeight: FontWeight.w800),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        w += tp.width + (s.icon != null ? 6 : 0);
      }
      if (w > maxW) maxW = w;
    }
    _cachedIntrinsicWidth = maxW;
    return maxW;
  }
}

class _SegmentLabel extends StatelessWidget {
  final double width;
  final double height;
  final ClaySegment segment;
  final double t;
  final Color selectedColor;
  final VoidCallback? onTap;

  const _SegmentLabel({
    required this.width,
    required this.height,
    required this.segment,
    required this.t,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(AppColors.textMuted, selectedColor, t)!;
    Widget child = SizedBox(
      width: width,
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (segment.icon != null) Icon(segment.icon, size: 16, color: color),
          if (segment.icon != null && segment.label != null) const SizedBox(width: 6),
          if (segment.label != null)
            Text(
              segment.label!,
              style: TextStyle(color: color, fontSize: AppDimensions.fontBody, fontWeight: FontWeight.w800),
            ),
        ],
      ),
    );
    if (segment.tooltip != null) child = Tooltip(message: segment.tooltip!, child: child);
    return MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child),
    );
  }
}
