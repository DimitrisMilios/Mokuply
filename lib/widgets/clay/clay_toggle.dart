import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';

/// Sunken pill track, raised clay knob. Crisp 120 ms ease-out slide
/// (0 ms in Instant motion) with a single bounded controller.
class ClayToggle extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Optional label row: label on the left, toggle on the right.
  final String? label;
  final String? subtitle;

  const ClayToggle({super.key, required this.value, this.onChanged, this.label, this.subtitle});

  @override
  State<ClayToggle> createState() => _ClayToggleState();
}

class _ClayToggleState extends State<ClayToggle> with SingleTickerProviderStateMixin {
  static const double _w = 52;
  static const double _h = 30;
  static const double _knob = 22;
  static const double _pad = 4;

  late final AnimationController _pos;

  @override
  void initState() {
    super.initState();
    _pos = AnimationController(vsync: this, value: widget.value ? 1.0 : 0.0);
  }

  @override
  void didUpdateWidget(ClayToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final motion = ClayMotion.of(context);
      _pos.motionTo(widget.value ? 1.0 : 0.0, duration: motion.control, curve: motion.curve);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;

    Widget toggle = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
        child: AnimatedBuilder(
          animation: _pos,
          builder: (context, _) {
            final t = _pos.value;
            final left = _pad + t * (_w - _pad * 2 - _knob);
            final trackColor = Color.lerp(AppColors.clayDeep, AppColors.primary, t)!;
            return Container(
              width: _w,
              height: _h,
              decoration: ClayDecoration.well(
                color: trackColor,
                radius: _h / 2,
                depth: 4,
                shadeOpacity: 0.14 + 0.3 * t,
                highlightOpacity: 0.8 - 0.5 * t,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: left,
                    top: _pad,
                    width: _knob,
                    height: _knob,
                    child: const DecoratedBox(
                      decoration: ClayDecoration(
                        color: AppColors.clay,
                        radius: _knob / 2,
                        depth: 3,
                        lift: 4,
                        shadowOpacity: 0.22,
                        edgeOpacity: 0.12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    if (!enabled) {
      toggle = Opacity(opacity: 0.5, child: toggle);
    }

    if (widget.label == null) return RepaintBoundary(child: toggle);

    return RepaintBoundary(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label!,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppDimensions.fontBody,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (widget.subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      widget.subtitle!,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: AppDimensions.fontSm),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          toggle,
        ],
      ),
    );
  }
}
