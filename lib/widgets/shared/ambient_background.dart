import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Flat warm sand page background.
class AmbientBackground extends StatelessWidget {
  final Widget child;
  final Color color;

  const AmbientBackground({
    super.key,
    required this.child,
    this.color = AppColors.sand,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: child,
    );
  }
}
