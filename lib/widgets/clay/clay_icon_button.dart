import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import 'clay_decoration.dart';
import 'clay_pressable.dart';

/// Square clay tile (40 or 44 px) with an icon. Replaces every `IconButton`
/// in the chrome.
///
/// [active] sinks the tile (used by the action rail and toggle-style tools).
class ClayIconButton extends StatelessWidget {
  final IconData? icon;
  final Widget? image;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final bool active;
  final Color? iconColor;
  final Color color;
  final double radius;

  /// Flat (no surface) until hovered. For dense rows.
  final bool flat;
  final bool danger;

  const ClayIconButton({
    super.key,
    this.icon,
    this.image,
    this.onPressed,
    this.tooltip,
    this.size = 40,
    this.iconSize = 20,
    this.active = false,
    this.iconColor,
    this.color = AppColors.clay,
    this.radius = AppDimensions.radiusClaySm,
    this.flat = false,
    this.danger = false,
  }) : assert(icon != null || image != null);

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final baseColor = iconColor ?? (danger ? AppColors.coralDeep : AppColors.textPrimary);

    Widget button = ClayPressable(
      onTap: onPressed,
      enabled: enabled,
      builder: (context, hover, press, _) {
        final h = hover.clamp(0.0, 1.0);
        final p = press.clamp(0.0, 1.0);

        final ClayDecoration deco;
        if (active) {
          deco = ClayDecoration.well(color: AppColors.clayDeep, radius: radius, depth: 4);
        } else {
          final raised = ClayDecoration(
            color: color,
            radius: radius,
            depth: 4,
            lift: ui.lerpDouble(8, 12, h)!,
            pressed: p,
            shadowOpacity: 0.16,
            edgeOpacity: 0.10,
          );
          deco = flat ? ClayDecoration.lerp(raised.hidden, raised, h)! : raised;
        }

        final resolvedIconColor = active
            ? AppColors.primary
            : Color.lerp(baseColor, danger ? AppColors.coral : AppColors.primary, h * 0.6)!;

        return Transform.scale(
          scale: 1 + 0.015 * h - 0.04 * p,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: deco,
            child: image ?? Icon(icon, size: iconSize, color: resolvedIconColor),
          ),
        );
      },
    );

    if (!enabled) {
      button = Opacity(opacity: 0.45, child: button);
    }

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return RepaintBoundary(child: button);
  }
}
