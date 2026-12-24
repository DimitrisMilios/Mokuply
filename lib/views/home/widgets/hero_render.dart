import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../widgets/clay/clay.dart';

/// The Blender hero render (`assets/clay/hero_phone_stack.webp`, 720×560 at
/// 2x), scaled down with the available width.
///
/// Rendered statically inside a [RepaintBoundary] so the home page stays
/// completely idle with zero looping animations or continuous 3D tilt overhead.
class HeroRender extends StatelessWidget {
  const HeroRender({super.key});

  static const String assetPath = 'assets/clay/hero_phone_stack.webp';
  static const double renderWidth = 720;
  static const double renderHeight = 560;

  @override
  Widget build(BuildContext context) {
    final int decodeWidth = (renderWidth * MediaQuery.devicePixelRatioOf(context)).round();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: renderWidth),
      child: AspectRatio(
        aspectRatio: renderWidth / renderHeight,
        child: RepaintBoundary(
          child: FittedBox(
            fit: BoxFit.contain,
            child: Image.asset(
              assetPath,
              width: renderWidth,
              height: renderHeight,
              // The file is 2x; decode only what the screen can show.
              cacheWidth: math.min(decodeWidth, renderWidth.toInt() * 2),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              semanticLabel: 'A stack of phones showing store screenshots',
              errorBuilder: (_, _, _) => const _HeroRenderPlaceholder(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown if the render cannot load: a clay panel of the same aspect.
class _HeroRenderPlaceholder extends StatelessWidget {
  const _HeroRenderPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ClayPanel(
      width: HeroRender.renderWidth,
      height: HeroRender.renderHeight,
      radius: AppDimensions.radiusClayXl,
      alignment: Alignment.center,
      child: Text(
        'hero render',
        style: TextStyle(color: AppColors.textMuted, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
    );
  }
}
