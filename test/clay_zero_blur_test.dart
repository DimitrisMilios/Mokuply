import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/widgets/clay/clay_decoration.dart';

class _DrawRRectCall {
  final RRect rrect;
  final PaintingStyle style;
  final MaskFilter? maskFilter;
  final Color color;

  const _DrawRRectCall({
    required this.rrect,
    required this.style,
    required this.maskFilter,
    required this.color,
  });
}

class _RecordingCanvas implements Canvas {
  final List<_DrawRRectCall> drawRRectCalls = [];
  int saveCount = 0;

  @override
  void drawRRect(RRect rrect, Paint paint) {
    drawRRectCalls.add(
      _DrawRRectCall(
        rrect: rrect,
        style: paint.style,
        maskFilter: paint.maskFilter,
        color: paint.color,
      ),
    );
  }

  @override
  void save() {
    saveCount++;
  }

  @override
  void restore() {}

  @override
  void clipRRect(RRect rrect, {bool doAntiAlias = true}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<_DrawRRectCall> _recordPaint(ClayDecoration decoration, Size size) {
  final canvas = _RecordingCanvas();
  final painter = decoration.createBoxPainter();
  painter.paint(canvas, Offset.zero, ImageConfiguration(size: size));
  painter.dispose();
  return canvas.drawRRectCalls;
}

void main() {
  const testSize = Size(160, 64);

  group('ClayDecoration zero-blur painting (ADR-0001)', () {
    test('raised clay has zero stroked blurs and a single filled outer shadow', () {
      final calls = _recordPaint(const ClayDecoration.primary(), testSize);

      final strokedBlurs = calls.where((c) => c.style == PaintingStyle.stroke && c.maskFilter != null).toList();
      final blurredFills = calls.where((c) => c.style == PaintingStyle.fill && c.maskFilter != null).toList();
      final unblurredStrokes = calls.where((c) => c.style == PaintingStyle.stroke && c.maskFilter == null).toList();

      expect(strokedBlurs, isEmpty, reason: 'Stroked MaskFilter.blur misses Skia fast path');
      expect(blurredFills.length, 1, reason: 'Raised clay must use at most one analytic outer shadow');
      expect(unblurredStrokes, isNotEmpty, reason: 'Clay thickness bevels must remain painted without blur');
    });

    test('outer shadow blur filter stays constant across lift and pressed states', () {
      final rest = _recordPaint(const ClayDecoration(lift: 14, pressed: 0), testSize);
      final hover = _recordPaint(const ClayDecoration(lift: 20, pressed: 0), testSize);
      final pressed = _recordPaint(const ClayDecoration(lift: 14, pressed: 1), testSize);

      final restBlur = rest.where((c) => c.maskFilter != null).single.maskFilter;
      final hoverBlur = hover.where((c) => c.maskFilter != null).single.maskFilter;
      final pressedBlur = pressed.where((c) => c.maskFilter != null).single.maskFilter;

      expect(hoverBlur, equals(restBlur));
      expect(pressedBlur, equals(restBlur));
    });

    test('sunken clay well paints zero MaskFilter.blur passes while keeping bevel strokes', () {
      final calls = _recordPaint(const ClayDecoration.well(), testSize);

      expect(calls.where((c) => c.maskFilter != null), isEmpty);
      expect(calls.where((c) => c.style == PaintingStyle.stroke && c.maskFilter == null), isNotEmpty);
    });

    test('rippleTime and rippleAmp do not deform the painted outline', () {
      final still = _recordPaint(const ClayDecoration(rippleTime: -1, rippleAmp: 0), testSize);
      final rippling = _recordPaint(const ClayDecoration(rippleTime: 0.12, rippleAmp: 6.0), testSize);

      expect(rippling.length, equals(still.length));
      for (var i = 0; i < still.length; i++) {
        expect(rippling[i].rrect, equals(still[i].rrect));
      }
    });

    test('raised highlight bevel paints on top-left and shade bevel on bottom-right', () {
      const d = ClayDecoration(
        color: Color(0xFFFBF6EA),
        highlightColor: Color(0xFFFFFFFF),
        highlightOpacity: 0.9,
        shadeColor: Color(0xFF1A4731),
        shadeOpacity: 0.2,
        depth: 5,
      );
      final calls = _recordPaint(d, testSize);
      final bevels = calls.where((c) => c.style == PaintingStyle.stroke).toList();
      final highlightBevels = bevels.where((c) => c.color.r > 0.9 && c.color.g > 0.9 && c.color.b > 0.9).toList();
      final shadeBevels = bevels.where((c) => c.color.r < 0.2).toList();

      expect(highlightBevels, isNotEmpty);
      expect(shadeBevels, isNotEmpty);
      // Shifted down-right inside clipRRect -> stroke stays visible on top-left edge.
      expect(highlightBevels.first.rrect.left, greaterThan(0));
      expect(highlightBevels.first.rrect.top, greaterThan(0));
      // Shifted up-left inside clipRRect -> stroke stays visible on bottom-right edge.
      expect(shadeBevels.first.rrect.left, lessThan(0));
      expect(shadeBevels.first.rrect.top, lessThan(0));
    });

    test('sunken well swaps highlight to bottom-right and shade to top-left', () {
      const d = ClayDecoration.well();
      final calls = _recordPaint(d, testSize);
      final bevels = calls.where((c) => c.style == PaintingStyle.stroke).toList();
      final highlightBevels = bevels.where((c) => c.color.r > 0.9 && c.color.g > 0.9 && c.color.b > 0.9).toList();
      final shadeBevels = bevels.where((c) => c.color.r < 0.2).toList();

      expect(highlightBevels.first.rrect.left, lessThan(0));
      expect(highlightBevels.first.rrect.top, lessThan(0));
      expect(shadeBevels.first.rrect.left, greaterThan(0));
      expect(shadeBevels.first.rrect.top, greaterThan(0));
    });

    test('zero-size and empty rects paint nothing', () {
      final calls = _recordPaint(const ClayDecoration.primary(), Size.zero);
      expect(calls, isEmpty);
    });
  });

  // Prevent unused import lint if dart:ui is referenced directly in future tests.
  test('sanity: MaskFilter value equality holds', () {
    expect(
      const ui.MaskFilter.blur(ui.BlurStyle.normal, 12.0),
      equals(const ui.MaskFilter.blur(ui.BlurStyle.normal, 12.0)),
    );
  });
}
