import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/data/templates/builtin_templates.dart';
import 'package:mocuply/widgets/canvas/canvas_mockup_widget.dart';
import 'package:mocuply/widgets/canvas/device_frame/device_frame_widget.dart';
import 'package:mocuply/widgets/canvas/device_frame/realistic_phone_frame.dart';

/// Collects every non-empty BoxShadow list inside the widget subtree.
List<BoxShadow> _collectShadows(WidgetTester tester, Finder root) {
  final shadows = <BoxShadow>[];
  final containers = find.descendant(of: root, matching: find.byType(Container));
  for (final element in containers.evaluate()) {
    final container = element.widget as Container;
    final decoration = container.decoration;
    if (decoration is BoxDecoration && decoration.boxShadow != null) {
      shadows.addAll(decoration.boxShadow!);
    }
  }
  return shadows;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('RealisticPhoneFrame preview vs export shadow split (ADR-0001)', () {
    testWidgets('live preview (isExporting: false) uses a single lightweight shadow and omits button & island shadows',
        (tester) async {
      final baseScreen = BuiltInTemplates.starter.initialScreenshots.first.copyWith(
        platform: TargetPlatformType.appStore,
      );
      final screen = baseScreen.copyWith(
        devices: [baseScreen.effectiveDevices.first.copyWith(frameStyle: DeviceFrameStyle.realistic, hasShadow: true)],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CanvasMockupWidget(
              data: screen,
              store: StoreTarget.appStore,
              canvasSize: const Size(300, 620),
              isExporting: false,
            ),
          ),
        ),
      );
      await tester.pump();

      final frameFinder = find.byType(RealisticPhoneFrame);
      expect(frameFinder, findsOneWidget);

      final allShadows = _collectShadows(tester, frameFinder);
      expect(
        allShadows.length,
        1,
        reason: 'Live preview should render exactly one lightweight body shadow (no glow, side-button, or island shadows)',
      );
      expect(
        allShadows.single.blurRadius,
        lessThan(30),
        reason: 'Live preview shadow should be lightweight (not the wide export glow blur)',
      );

      // Every SideButton in preview must have no boxShadow.
      final sideButtons = find.descendant(of: frameFinder, matching: find.byType(SideButton));
      expect(sideButtons, findsWidgets);
      for (final btnElement in sideButtons.evaluate()) {
        final btnShadows = _collectShadows(tester, find.byWidget(btnElement.widget));
        expect(btnShadows, isEmpty, reason: 'SideButton should omit drop shadows in live preview');
      }
    });

    testWidgets('export (isExporting: true) preserves dual body shadows, side-button shadows, and Dynamic Island shadow',
        (tester) async {
      final baseScreen = BuiltInTemplates.starter.initialScreenshots.first.copyWith(
        platform: TargetPlatformType.appStore,
      );
      final screen = baseScreen.copyWith(
        devices: [baseScreen.effectiveDevices.first.copyWith(frameStyle: DeviceFrameStyle.realistic, hasShadow: true)],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CanvasMockupWidget(
              data: screen,
              store: StoreTarget.appStore,
              canvasSize: const Size(300, 620),
              isExporting: true,
            ),
          ),
        ),
      );
      await tester.pump();

      final frameFinder = find.byType(RealisticPhoneFrame);
      expect(frameFinder, findsOneWidget);

      final frame = tester.widget<RealisticPhoneFrame>(frameFinder);
      final allShadows = _collectShadows(tester, frameFinder);

      // 2 body shadows + 4 iPhone side-button shadows + 1 Dynamic Island shadow = 7 shadows total.
      expect(allShadows.length, 7);
      expect(
        allShadows.any((s) => (s.blurRadius - 80 * frame.scale).abs() < 0.01),
        isTrue,
        reason: 'Export must preserve the wide blurRadius: 80 * scale glow shadow',
      );
      expect(
        allShadows.any((s) => (s.blurRadius - 40 * frame.scale).abs() < 0.01),
        isTrue,
        reason: 'Export must preserve the blurRadius: 40 * scale primary shadow',
      );

      final sideButtons = find.descendant(of: frameFinder, matching: find.byType(SideButton));
      expect(sideButtons, findsNWidgets(4));
      for (final btnElement in sideButtons.evaluate()) {
        final btnShadows = _collectShadows(tester, find.byWidget(btnElement.widget));
        expect(btnShadows, hasLength(1), reason: 'Export must preserve SideButton drop shadow');
      }
    });

    testWidgets('galaxy preview (isExporting: false) vs export (isExporting: true) shadow split', (tester) async {
      final baseScreen = BuiltInTemplates.starter.initialScreenshots.first.copyWith(
        platform: TargetPlatformType.googlePlay,
      );
      final screen = baseScreen.copyWith(
        devices: [baseScreen.effectiveDevices.first.copyWith(frameStyle: DeviceFrameStyle.realistic, hasShadow: true)],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CanvasMockupWidget(
              data: screen,
              store: StoreTarget.googlePlay,
              canvasSize: const Size(300, 620),
              isExporting: false,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(_collectShadows(tester, find.byType(RealisticPhoneFrame)), hasLength(1));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CanvasMockupWidget(
              data: screen,
              store: StoreTarget.googlePlay,
              canvasSize: const Size(300, 620),
              isExporting: true,
            ),
          ),
        ),
      );
      await tester.pump();
      // 2 body shadows + 2 Galaxy side-button shadows = 4 shadows total.
      expect(_collectShadows(tester, find.byType(RealisticPhoneFrame)), hasLength(4));
    });

    testWidgets('hasShadow: false omits body shadows in both preview and export', (tester) async {
      for (final exporting in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DeviceFrameWidget(
                frameStyle: DeviceFrameStyle.realistic,
                hasShadow: false,
                platform: TargetPlatformType.appStore,
                scale: 0.25,
                isExporting: exporting,
              ),
            ),
          ),
        );
        await tester.pump();
        final frameFinder = find.byType(RealisticPhoneFrame);
        final frame = tester.widget<RealisticPhoneFrame>(frameFinder);
        final allShadows = _collectShadows(tester, frameFinder);
        expect(allShadows.any((s) => (s.blurRadius - 40 * frame.scale).abs() < 0.01), isFalse);
        expect(allShadows.any((s) => (s.blurRadius - 80 * frame.scale).abs() < 0.01), isFalse);
      }
    });
  });
}
