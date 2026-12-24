import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';
import 'clay_pressable.dart';

/// One row in a clay menu.
class ClayMenuItem<T> {
  final T? value;
  final String label;
  final IconData? icon;
  final bool danger;
  final bool enabled;
  final Widget? leading;
  final bool selected;

  /// A non-interactive divider row.
  final bool divider;

  const ClayMenuItem({
    this.value,
    required this.label,
    this.icon,
    this.leading,
    this.danger = false,
    this.enabled = true,
    this.selected = false,
  }) : divider = false;

  const ClayMenuItem.divider()
      : value = null,
        label = '',
        icon = null,
        leading = null,
        danger = false,
        enabled = false,
        selected = false,
        divider = true;
}

/// Shows a clay popover menu anchored at [position] (global coordinates) or
/// below [anchorRect]. Replaces `showMenu`.
///
/// Opens with a crisp fade and scale from the anchor corner (0 ms in Instant
/// motion) using GPU-composited transitions with no staggered row animations
/// and no `Opacity` `saveLayer`.
Future<T?> showClayMenu<T>({
  required BuildContext context,
  required List<ClayMenuItem<T>> items,
  Offset? position,
  Rect? anchorRect,
  double width = 220,
}) {
  assert(position != null || anchorRect != null);
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final anchor = anchorRect ?? Rect.fromLTWH(position!.dx, position.dy, 0, 0);
  final motion = ClayMotion.of(context);
  return Navigator.of(context, rootNavigator: true).push<T>(
    _ClayPopoverRoute<T>(
      anchor: anchor,
      overlaySize: overlay.size,
      width: width,
      motion: motion,
      builder: (context) => ClayMenuList<T>(items: items, motion: motion),
    ),
  );
}

/// Shows an arbitrary clay popover (used by `ClayDropdown`).
Future<T?> showClayPopover<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required Rect anchorRect,
  double width = 240,
}) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  final motion = ClayMotion.of(context);
  return Navigator.of(context, rootNavigator: true).push<T>(
    _ClayPopoverRoute<T>(
      anchor: anchorRect,
      overlaySize: overlay.size,
      width: width,
      motion: motion,
      builder: builder,
    ),
  );
}

class _ClayPopoverRoute<T> extends PopupRoute<T> {
  final Rect anchor;
  final Size overlaySize;
  final double width;
  final WidgetBuilder builder;
  final ClayMotion motion;

  _ClayPopoverRoute({
    required this.anchor,
    required this.overlaySize,
    required this.width,
    required this.builder,
    required this.motion,
  });

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => motion.popover;

  @override
  Duration get reverseTransitionDuration => motion.duration(const Duration(milliseconds: 110));

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    // Place below the anchor, flip above if it would overflow, keep inside.
    const margin = 8.0;
    var left = anchor.left;
    if (left + width > overlaySize.width - margin) left = overlaySize.width - margin - width;
    if (left < margin) left = margin;
    var top = anchor.bottom + 6;
    final flip = top + 320 > overlaySize.height && anchor.top > overlaySize.height / 2;
    final alignment = Alignment(
      left + width / 2 < anchor.center.dx ? 1 : -1,
      flip ? 1 : -1,
    );

    Widget child = Material(
      type: MaterialType.transparency,
      child: Container(
        width: width,
        constraints: BoxConstraints(maxHeight: overlaySize.height - margin * 2),
        decoration: const ClayDecoration(
          color: AppColors.clay,
          radius: AppDimensions.radiusClay,
          depth: 5,
          lift: 14,
          shadowOpacity: 0.22,
        ),
        padding: const EdgeInsets.all(6),
        child: builder(context),
      ),
    );

    if (!motion.instant) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: motion.curve,
        reverseCurve: motion.reverseCurve,
      );
      child = FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          alignment: alignment,
          child: child,
        ),
      );
    }

    return Stack(
      children: [
        if (flip)
          Positioned(left: left, bottom: overlaySize.height - anchor.top + 6, child: child)
        else
          Positioned(left: left, top: top, child: child),
      ],
    );
  }
}

/// The list of rows inside a clay menu.
class ClayMenuList<T> extends StatelessWidget {
  final List<ClayMenuItem<T>> items;
  final ClayMotion motion;

  const ClayMenuList({super.key, required this.items, required this.motion});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            item.divider
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                    child: SizedBox(height: 1, child: ColoredBox(color: Color(0x141A4731))),
                  )
                : ClayMenuRow<T>(item: item),
        ],
      ),
    );
  }
}

class ClayMenuRow<T> extends StatelessWidget {
  final ClayMenuItem<T> item;
  final VoidCallback? onTap;

  const ClayMenuRow({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = item.danger ? AppColors.coralDeep : AppColors.textPrimary;
    Widget row = ClayPressable(
      onTap: item.enabled ? (onTap ?? () => Navigator.of(context).pop<T>(item.value)) : null,
      builder: (context, hover, press, _) {
        final h = hover.clamp(0.0, 1.0);
        return Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusClaySm - 2),
            color: (item.danger ? AppColors.coral : AppColors.mint)
                .withValues(alpha: 0.55 * h + (item.selected ? 0.35 : 0)),
          ),
          child: Row(
            children: [
              if (item.leading != null) ...[item.leading!, const SizedBox(width: 10)]
              else if (item.icon != null) ...[Icon(item.icon, size: 17, color: color), const SizedBox(width: 10)],
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: AppDimensions.fontMd, fontWeight: FontWeight.w700),
                ),
              ),
              if (item.selected) const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
            ],
          ),
        );
      },
    );
    if (!item.enabled) {
      row = Opacity(opacity: 0.45, child: row);
    }
    return row;
  }
}
