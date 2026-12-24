import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';

/// The clay surface. Paints, inside a rounded rect:
///
/// 1. a single analytic outer floating shadow (object floats), skipped when [sunken];
/// 2. the fill with subtle directional volume shading;
/// 3. zero-blur inner highlight (top-left) and inner shade (bottom-right)
///    bevels (object is thick). When [pressed] or [sunken] the pair swaps sides.
///
/// Every parameter lerps, so it works with `DecorationTween`,
/// `AnimatedContainer`, and the spring-driven controls in the kit.
///
/// Performance (ADR-0001): blur radius is constant on the single filled outer
/// shadow, inner bevels use zero-blur clipped strokes, and outline-wobble
/// ripple deformation is disabled.
class ClayDecoration extends Decoration {
  final Color color;
  final double radius;

  /// Inner shadow offset. Larger reads as thicker clay.
  final double depth;

  /// Outer shadow y offset. Larger reads as floating higher.
  final double lift;

  /// 0..1. At 1 the lift collapses to 2, inner shadows swap, fill darkens 6 %.
  final double pressed;

  /// Inset well: no outer shadow, shade on top-left, highlight bottom-right.
  final bool sunken;

  final double shadowOpacity;
  final double highlightOpacity;
  final double shadeOpacity;

  /// Opacity of the tight second shadow (blur 8, offset 4) that makes the
  /// bottom edge of raised buttons read. 0 disables it.
  final double edgeOpacity;

  final Color highlightColor;
  final Color shadeColor;
  final Color shadowColor;

  /// Retained for API compatibility with existing callers; ignored by the
  /// zero-blur painter (outline wobble is disabled per ADR-0001).
  final double rippleTime;
  final double rippleAmp;

  const ClayDecoration({
    this.color = AppColors.clay,
    this.radius = AppDimensions.radiusClay,
    this.depth = AppDimensions.clayDepth,
    this.lift = AppDimensions.clayLift,
    this.pressed = 0.0,
    this.sunken = false,
    this.shadowOpacity = 0.20,
    this.highlightOpacity = 0.9,
    this.shadeOpacity = 0.16,
    this.edgeOpacity = 0.0,
    this.highlightColor = AppColors.clayLight,
    this.shadeColor = AppColors.clayShade,
    this.shadowColor = AppColors.clayShadow,
    this.rippleTime = -1,
    this.rippleAmp = 3.0,
  });

  /// A raised surface in brand green with lighter highlight / darker shade.
  const ClayDecoration.primary({
    this.radius = AppDimensions.radiusClay,
    this.depth = 5,
    this.lift = 14,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 3.0,
    this.edgeOpacity = 0.25,
  })  : color = AppColors.primary,
        sunken = false,
        shadowOpacity = 0.28,
        highlightOpacity = 0.55,
        shadeOpacity = 0.55,
        highlightColor = AppColors.primaryLight,
        shadeColor = AppColors.primaryDeep,
        shadowColor = AppColors.primaryDeep;

  /// A raised surface in gold.
  const ClayDecoration.gold({
    this.radius = AppDimensions.radiusClay,
    this.depth = 5,
    this.lift = 14,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 3.0,
    this.edgeOpacity = 0.25,
  })  : color = AppColors.gold,
        sunken = false,
        shadowOpacity = 0.30,
        highlightOpacity = 0.75,
        shadeOpacity = 0.6,
        highlightColor = AppColors.goldLight,
        shadeColor = AppColors.goldDeep,
        shadowColor = AppColors.goldDeep;

  /// A raised surface in coral (danger).
  const ClayDecoration.danger({
    this.radius = AppDimensions.radiusClay,
    this.depth = 5,
    this.lift = 14,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 3.0,
    this.edgeOpacity = 0.25,
  })  : color = AppColors.coral,
        sunken = false,
        shadowOpacity = 0.30,
        highlightOpacity = 0.6,
        shadeOpacity = 0.6,
        highlightColor = const Color(0xFFFFC2B8),
        shadeColor = AppColors.coralDeep,
        shadowColor = AppColors.coralDeep;

  /// A sunken well.
  const ClayDecoration.well({
    this.color = AppColors.clayDeep,
    this.radius = AppDimensions.radiusClaySm,
    this.depth = 5,
    this.shadeOpacity = 0.14,
    this.highlightOpacity = 0.8,
  })  : lift = 0,
        pressed = 0,
        sunken = true,
        shadowOpacity = 0,
        edgeOpacity = 0,
        highlightColor = AppColors.clayLight,
        shadeColor = AppColors.clayShade,
        shadowColor = AppColors.clayShadow,
        rippleTime = -1,
        rippleAmp = 0;

  /// An invisible decoration with the same shape, for lerping a surface
  /// in and out (idle tiles, hover fills).
  ClayDecoration get hidden => copyWith(
        color: color.withValues(alpha: 0),
        lift: 0,
        shadowOpacity: 0,
        highlightOpacity: 0,
        shadeOpacity: 0,
        edgeOpacity: 0,
      );

  ClayDecoration copyWith({
    Color? color,
    double? radius,
    double? depth,
    double? lift,
    double? pressed,
    bool? sunken,
    double? shadowOpacity,
    double? highlightOpacity,
    double? shadeOpacity,
    double? edgeOpacity,
    Color? highlightColor,
    Color? shadeColor,
    Color? shadowColor,
    double? rippleTime,
    double? rippleAmp,
  }) {
    return ClayDecoration(
      color: color ?? this.color,
      radius: radius ?? this.radius,
      depth: depth ?? this.depth,
      lift: lift ?? this.lift,
      pressed: pressed ?? this.pressed,
      sunken: sunken ?? this.sunken,
      shadowOpacity: shadowOpacity ?? this.shadowOpacity,
      highlightOpacity: highlightOpacity ?? this.highlightOpacity,
      shadeOpacity: shadeOpacity ?? this.shadeOpacity,
      edgeOpacity: edgeOpacity ?? this.edgeOpacity,
      highlightColor: highlightColor ?? this.highlightColor,
      shadeColor: shadeColor ?? this.shadeColor,
      shadowColor: shadowColor ?? this.shadowColor,
      rippleTime: rippleTime ?? this.rippleTime,
      rippleAmp: rippleAmp ?? this.rippleAmp,
    );
  }

  static ClayDecoration? lerp(ClayDecoration? a, ClayDecoration? b, double t) {
    if (a == null && b == null) return null;
    if (a == null) return b!.hidden._lerpTo(b, t);
    if (b == null) return a._lerpTo(a.hidden, t);
    return a._lerpTo(b, t);
  }

  ClayDecoration _lerpTo(ClayDecoration b, double t) {
    return ClayDecoration(
      color: Color.lerp(color, b.color, t)!,
      radius: ui.lerpDouble(radius, b.radius, t)!,
      depth: ui.lerpDouble(depth, b.depth, t)!,
      lift: ui.lerpDouble(lift, b.lift, t)!,
      pressed: ui.lerpDouble(pressed, b.pressed, t)!,
      sunken: t < 0.5 ? sunken : b.sunken,
      shadowOpacity: ui.lerpDouble(shadowOpacity, b.shadowOpacity, t)!,
      highlightOpacity: ui.lerpDouble(highlightOpacity, b.highlightOpacity, t)!,
      shadeOpacity: ui.lerpDouble(shadeOpacity, b.shadeOpacity, t)!,
      edgeOpacity: ui.lerpDouble(edgeOpacity, b.edgeOpacity, t)!,
      highlightColor: Color.lerp(highlightColor, b.highlightColor, t)!,
      shadeColor: Color.lerp(shadeColor, b.shadeColor, t)!,
      shadowColor: Color.lerp(shadowColor, b.shadowColor, t)!,
      rippleTime: t < 0.5 ? rippleTime : b.rippleTime,
      rippleAmp: ui.lerpDouble(rippleAmp, b.rippleAmp, t)!,
    );
  }

  @override
  ClayDecoration? lerpFrom(Decoration? a, double t) {
    if (a is ClayDecoration?) return ClayDecoration.lerp(a, this, t);
    return super.lerpFrom(a, t) as ClayDecoration?;
  }

  @override
  ClayDecoration? lerpTo(Decoration? b, double t) {
    if (b is ClayDecoration?) return ClayDecoration.lerp(this, b, t);
    return super.lerpTo(b, t) as ClayDecoration?;
  }

  @override
  EdgeInsetsGeometry get padding => EdgeInsets.zero;

  @override
  bool get isComplex => true;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) => Path()..addRRect(_rrect(rect));

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) {
    return _rrect(Offset.zero & size).contains(position);
  }

  RRect _rrect(Rect rect) {
    final r = math.min(radius, math.min(rect.width, rect.height) / 2);
    return RRect.fromRectAndRadius(rect, Radius.circular(r));
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _ClayBoxPainter(this, onChanged);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ClayDecoration &&
        other.color == color &&
        other.radius == radius &&
        other.depth == depth &&
        other.lift == lift &&
        other.pressed == pressed &&
        other.sunken == sunken &&
        other.shadowOpacity == shadowOpacity &&
        other.highlightOpacity == highlightOpacity &&
        other.shadeOpacity == shadeOpacity &&
        other.edgeOpacity == edgeOpacity &&
        other.highlightColor == highlightColor &&
        other.shadeColor == shadeColor &&
        other.shadowColor == shadowColor &&
        other.rippleTime == rippleTime &&
        other.rippleAmp == rippleAmp;
  }

  @override
  int get hashCode => Object.hash(color, radius, depth, lift, pressed, sunken, shadowOpacity, highlightOpacity,
      shadeOpacity, edgeOpacity, highlightColor, shadeColor, shadowColor, rippleTime, rippleAmp);
}

/// Paints with rounded-rect primitives only (never generic paths), zero
/// stroked `MaskFilter.blur` passes, and at most a single analytic filled
/// outer shadow with constant blur radius (ADR-0001).
class _ClayBoxPainter extends BoxPainter {
  final ClayDecoration d;

  _ClayBoxPainter(this.d, VoidCallback? onChanged) : super(onChanged);

  static const double _outerSigma = 12.0; // constant analytic outer shadow
  static const MaskFilter _outerBlur = MaskFilter.blur(BlurStyle.normal, _outerSigma);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final rect = offset & size;
    final shape = _shape(rect);

    final press = d.pressed.clamp(0.0, 1.0);
    // 0 = raised lighting, 1 = inverted lighting.
    final invert = d.sunken ? 1.0 : press;
    // +1 raised (highlight top-left, shade bottom-right), -1 inverted.
    final sign = 1.0 - 2.0 * invert;

    // 1. Single analytic filled outer shadow (object floats). Skipped on wells.
    if (!d.sunken && d.shadowOpacity > 0.001) {
      final lift = ui.lerpDouble(d.lift, 2.0, press)!;
      final opacity = d.shadowOpacity * (1 - 0.6 * press);
      canvas.drawRRect(
        shape.shift(Offset(0, lift)),
        Paint()
          ..color = d.shadowColor.withValues(alpha: opacity.clamp(0, 1))
          ..maskFilter = _outerBlur,
      );
    }

    // 2. Fill. Darkens 6 % when pressed, with subtle volume shading so the
    //    surface reads as tactile clay without blurred inner strokes.
    final fill = press > 0 ? Color.lerp(d.color, _darken(d.color, 0.06), press)! : d.color;
    final depth = d.depth;
    final bool hasHighlight = d.highlightOpacity > 0.001;
    final bool hasShade = d.shadeOpacity > 0.001;
    final fillPaint = Paint()..color = fill;
    if (fill.a > 0.001 && depth > 0.01 && (hasHighlight || hasShade)) {
      final hiAmt = (d.highlightOpacity * 0.14 * fill.a).clamp(0.0, 0.25);
      final shAmt = (d.shadeOpacity * 0.10 * fill.a).clamp(0.0, 0.20);
      final topLeft = d.sunken || press > 0.5
          ? Color.lerp(fill, d.shadeColor, shAmt)!
          : Color.lerp(fill, d.highlightColor, hiAmt)!;
      final bottomRight = d.sunken || press > 0.5
          ? Color.lerp(fill, d.highlightColor, hiAmt)!
          : Color.lerp(fill, d.shadeColor, shAmt)!;
      fillPaint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          topLeft.withValues(alpha: fill.a),
          fill,
          bottomRight.withValues(alpha: fill.a),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    }
    canvas.drawRRect(shape, fillPaint);

    // 3. Zero-blur inner bevels. Clip to the shape and stroke two layered
    //    offset bands (a soft wider cushion and a crisp narrow crest).
    //    Shifting (+delta, +delta) keeps the stroke inside the top-left edge;
    //    shifting (-delta, -delta) keeps it inside the bottom-right edge.
    if (depth <= 0.01 || (!hasHighlight && !hasShade)) return;

    final cushionWidth = depth * 1.4;
    final crestWidth = math.min(depth * 0.6, 2.5);
    final cushionShift = cushionWidth * 0.5 * sign;
    final crestShift = crestWidth * 0.5 * sign;

    canvas.save();
    canvas.clipRRect(shape);
    if (hasHighlight) {
      final hiCushion = d.highlightColor.withValues(alpha: (d.highlightOpacity * 0.24).clamp(0, 1));
      final hiCrest = d.highlightColor.withValues(alpha: (d.highlightOpacity * 0.58).clamp(0, 1));
      canvas.drawRRect(shape.shift(Offset(cushionShift, cushionShift)), _stroke(cushionWidth, hiCushion));
      canvas.drawRRect(shape.shift(Offset(crestShift, crestShift)), _stroke(crestWidth, hiCrest));
    }
    if (hasShade) {
      final shCushion = d.shadeColor.withValues(alpha: (d.shadeOpacity * 0.24).clamp(0, 1));
      final shCrest = d.shadeColor.withValues(alpha: (d.shadeOpacity * 0.58).clamp(0, 1));
      canvas.drawRRect(shape.shift(Offset(-cushionShift, -cushionShift)), _stroke(cushionWidth, shCushion));
      canvas.drawRRect(shape.shift(Offset(-crestShift, -crestShift)), _stroke(crestWidth, shCrest));
    }
    canvas.restore();
  }

  static Paint _stroke(double width, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;

  RRect _shape(Rect rect) {
    final r = math.min(d.radius, math.min(rect.width, rect.height) / 2);
    return RRect.fromRectAndRadius(rect, Radius.circular(r));
  }

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}
