import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/motion_preferences_viewmodel.dart';
import '../clay/clay_icon_button.dart';

/// Compact navbar toggle for Instant motion (`Duration.zero` transitions).
class InstantMotionToggleButton extends StatelessWidget {
  final double size;
  final bool flat;

  const InstantMotionToggleButton({
    super.key,
    this.size = 40,
    this.flat = true,
  });

  @override
  Widget build(BuildContext context) {
    final vm = Provider.of<MotionPreferencesViewModel?>(context);
    if (vm == null) return const SizedBox.shrink();

    final osDisable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final instant = vm.instantFor(platformDisableAnimations: osDisable);

    return ClayIconButton(
      icon: instant ? Icons.bolt_rounded : Icons.bolt_outlined,
      tooltip: instant
          ? 'Instant motion: On (click to enable crisp animations)'
          : 'Instant motion: Off (click for zero-duration UI)',
      size: size,
      iconSize: 20,
      active: instant,
      flat: flat && !instant,
      iconColor: instant ? AppColors.primary : AppColors.textSecondary,
      onPressed: () => vm.toggle(platformDisableAnimations: osDisable),
    );
  }
}
