import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';

/// Replaces every `SnackBar`. Clay surface, icon tile, one line of text.
///
/// ```dart
/// ClayToast.show(context, 'Saved');
/// ClayToast.show(context, 'Export failed', error: true);
/// ```
class ClayToast {
  ClayToast._();

  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    bool error = false,
    IconData? icon,
    Duration duration = ClayDurations.toast,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    dismiss();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        error: error,
        icon: icon,
        duration: duration,
        onDone: () {
          if (_current == entry) _current = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    final e = _current;
    _current = null;
    if (e != null && e.mounted) e.remove();
  }
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final bool error;
  final IconData? icon;
  final Duration duration;
  final VoidCallback onDone;

  const _ToastWidget({
    required this.message,
    required this.error,
    required this.icon,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _closing = false;
  double _dragDy = 0;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, value: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final motion = ClayMotion.of(context);
      _c.motionTo(1, duration: motion.panel, curve: motion.curve);
      Future<void>.delayed(widget.duration, _close);
    });
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    final motion = ClayMotion.of(context);
    _c.motionTo(0, duration: motion.control, curve: motion.reverseCurve).then((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconData = widget.icon ?? (widget.error ? Icons.close_rounded : Icons.check_rounded);
    final tileColor = widget.error ? AppColors.coral : AppColors.sage;
    final bottom = MediaQuery.paddingOf(context).bottom + 24;

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: IgnorePointer(
        ignoring: _closing,
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, (1 - _c.value) * 32.0 + _dragDy),
                  child: child,
                );
              },
              child: GestureDetector(
                onTap: _close,
                onVerticalDragUpdate: (d) {
                  if (d.delta.dy > 0 || _dragDy > 0) setState(() => _dragDy = (_dragDy + d.delta.dy).clamp(0, 200));
                },
                onVerticalDragEnd: (d) {
                  if (_dragDy > 24 || (d.primaryVelocity ?? 0) > 300) {
                    _close();
                  } else {
                    setState(() => _dragDy = 0);
                  }
                },
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 440),
                    padding: const EdgeInsets.fromLTRB(10, 10, 20, 10),
                    decoration: const ClayDecoration(
                      color: AppColors.clay,
                      radius: AppDimensions.radiusClay,
                      depth: 5,
                      lift: 14,
                      shadowOpacity: 0.24,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: ClayDecoration(
                            color: tileColor,
                            radius: 12,
                            depth: 3,
                            lift: 4,
                            shadowOpacity: 0.2,
                            highlightOpacity: 0.6,
                            shadeOpacity: 0.3,
                            shadeColor: widget.error ? AppColors.coralDeep : AppColors.primaryDeep,
                          ),
                          child: Icon(iconData, size: 20, color: Colors.white),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: AppDimensions.fontMd,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
