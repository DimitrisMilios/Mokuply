import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/motion/clay_motion.dart';
import 'clay_decoration.dart';
import 'clay_icon_button.dart';

/// Shows a clay dialog: barrier is `sandDeep` at 0.6 instead of black, the
/// panel fades and scales crisply (0.96 → 1.0) in 150 ms (0 ms in Instant
/// motion) using GPU-composited transitions with no `Opacity` `saveLayer`.
Future<T?> showClayDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,

  /// Global position the dialog grows from. Defaults to centre.
  Offset? origin,
}) {
  final motion = ClayMotion.of(context);
  final size = MediaQuery.sizeOf(context);
  final alignment = origin == null
      ? Alignment.center
      : Alignment((origin.dx / size.width) * 2 - 1, (origin.dy / size.height) * 2 - 1);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss',
    barrierColor: AppColors.sandDeep.withValues(alpha: 0.6),
    transitionDuration: motion.dialog,
    pageBuilder: (context, animation, secondary) => Center(child: builder(context)),
    transitionBuilder: (context, animation, secondary, child) {
      if (motion.instant) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: motion.curve,
        reverseCurve: motion.reverseCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          alignment: alignment,
          child: child,
        ),
      );
    },
  );
}

/// `Dialog` wrapper: a clay panel with an optional header row (icon tile,
/// title, subtitle, close button) and content.
class ClayDialog extends StatelessWidget {
  final Widget child;
  final double width;
  final String? title;
  final String? subtitle;
  final Widget? headerIcon;
  final bool showClose;
  final EdgeInsetsGeometry padding;
  final List<Widget>? actions;

  /// Wrap the contents in a scroll view. Set false when the child owns its
  /// own scrolling (a lazy list).
  final bool scrollable;

  const ClayDialog({
    super.key,
    required this.child,
    this.width = 560,
    this.title,
    this.subtitle,
    this.headerIcon,
    this.showClose = true,
    this.padding = const EdgeInsets.all(28),
    this.actions,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (title != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (headerIcon != null) ...[
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const ClayDecoration.well(radius: AppDimensions.radiusClaySm, depth: 4),
                  child: headerIcon,
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title!,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppDimensions.fontXl,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: AppDimensions.fontMd,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (showClose) ...[
                const SizedBox(width: 12),
                ClayIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  size: 36,
                  iconSize: 18,
                  flat: true,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ],
          ),
        ),
      child,
      if (actions != null && actions!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (var i = 0; i < actions!.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                actions![i],
              ],
            ],
          ),
        ),
    ];

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: width,
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 32),
        padding: padding,
        decoration: const ClayDecoration(
          color: AppColors.clay,
          radius: AppDimensions.radiusClayLg,
          depth: AppDimensions.clayDepth,
          lift: 24,
          shadowOpacity: 0.26,
        ),
        child: _maybeScroll(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _maybeScroll(Widget child) => scrollable ? SingleChildScrollView(child: child) : child;
}

/// Zero-cost passthrough retained for API compatibility. Staggered entrances
/// were removed so dialogs, galleries, and panels render immediately.
class ClayStagger extends StatelessWidget {
  final Widget child;
  final int index;
  final Duration delay;
  final double rise;

  const ClayStagger({
    super.key,
    required this.child,
    required this.index,
    this.delay = ClayDurations.stagger,
    this.rise = 0,
  });

  @override
  Widget build(BuildContext context) => child;
}
