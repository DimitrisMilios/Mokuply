import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/core/layout/canvas_geometry.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/canvas_image_item.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/views/editor/panels/text_inspector.dart';
import 'package:mocuply/views/editor/workspace/multi_canvas_workspace.dart';
import 'package:mocuply/views/editor/workspace/screen_card.dart';
import 'package:mocuply/widgets/canvas/canvas_actions.dart';
import 'package:mocuply/widgets/canvas/canvas_mockup_widget.dart';
import 'package:mocuply/widgets/canvas/canvas_viewport_zoom.dart';
import 'package:mocuply/widgets/canvas/device_frame/device_frame_widget.dart';
import 'package:mocuply/widgets/canvas/device_frame/phone_skin.dart';
import 'package:mocuply/widgets/canvas/device_frame/realistic_phone_frame.dart';
import 'package:mocuply/widgets/canvas/element/canvas_element.dart';
import 'package:provider/provider.dart';

// Valid 1x1 transparent PNG bytes.
final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _ZoomProbe extends StatelessWidget {
  final VoidCallback onBuild;
  const _ZoomProbe({required this.onBuild});

  @override
  Widget build(BuildContext context) {
    onBuild();
    final zoom = CanvasViewportZoom.of(context);
    return Text('zoom:$zoom', textDirection: TextDirection.ltr);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('CanvasViewportZoom does not rebuild dependents on pure pan, only on scale change', (tester) async {
    final controller = TransformationController();
    addTearDown(controller.dispose);
    int probeBuilds = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CanvasViewportZoom(
            controller: controller,
            child: _ZoomProbe(onBuild: () => probeBuilds++),
          ),
        ),
      ),
    );
    expect(probeBuilds, 1);

    // Pure pan translations (scale stays 1.0).
    controller.value = Matrix4.translationValues(120, 45, 0);
    await tester.pump();
    controller.value = Matrix4.translationValues(-300, 210, 0);
    await tester.pump();
    expect(probeBuilds, 1, reason: 'Pure pan translation must not trigger CanvasViewportZoom rebuilds');

    // Actual zoom scale change.
    controller.value = Matrix4.identity()
      ..translateByDouble(10, 20, 0, 1)
      ..scaleByDouble(1.75, 1.75, 1.0, 1.0);
    await tester.pump();
    expect(probeBuilds, 2);
    expect(find.text('zoom:1.75'), findsOneWidget);
  });

  testWidgets('selected CanvasElement does not rebuild on pure pan translation', (tester) async {
    final controller = TransformationController();
    addTearDown(controller.dispose);
    final geometry = CanvasGeometry(const Size(300, 620));
    int elementBuilds = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CanvasViewportZoom(
            controller: controller,
            child: Stack(
              children: [
                CanvasElement(
                  elementId: 'dev_1',
                  geometry: geometry,
                  anchorFraction: 0.5,
                  offset: Offset.zero,
                  resize: const ResizeSpec(1.0, 0.5, 2.0),
                  actions: CanvasActions(
                    onSelect: (_) {},
                    onMove: (_, _) {},
                    onResize: (_, _) {},
                    onRotate: (_, _) {},
                    onDuplicate: (_) {},
                    onDelete: (_) {},
                    onEditText: (_) {},
                  ),
                  isSelected: true,
                  borderRadius: 12,
                  borderWidth: 2,
                  child: const SizedBox(width: 80, height: 120),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final prev = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is CanvasElement) elementBuilds++;
      prev?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = prev);

    // Pure pan translation.
    controller.value = Matrix4.translationValues(80, -40, 0);
    await tester.pump();
    controller.value = Matrix4.translationValues(-20, 90, 0);
    await tester.pump();

    expect(elementBuilds, 0);
  });

  testWidgets('live Image.memory cacheWidth stays constant across scale changes and bounded by screenWidth * dpr',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const canvasSize = Size(300, 620);
    final maxExpectedWidth = (canvasSize.width * 2.0).round();

    MockupScreen buildScreen({required double deviceScale, required double imageScale}) {
      return MockupScreen(
        titleText: 'Scale Test',
        customBackgroundImageBytes: _samplePng,
        devices: [CanvasDeviceItem(id: 'dev_1', scale: deviceScale, iosScreenshotBytes: _samplePng)],
        customImageItems: [CanvasImageItem(id: 'img_1', imageBytes: _samplePng, scale: imageScale, opacity: 0.65)],
      );
    }

    Future<List<int?>> pumpAndReadCacheWidths(double deviceScale, double imageScale) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CanvasMockupWidget(
              data: buildScreen(deviceScale: deviceScale, imageScale: imageScale),
              store: StoreTarget.appStore,
              canvasSize: canvasSize,
              isExporting: false,
            ),
          ),
        ),
      );
      await tester.pump();

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images.length, 3, reason: 'Expected backdrop, screenshot, and custom image');
      return [
        for (final img in images) (img.image is ResizeImage ? (img.image as ResizeImage).width : null),
      ];
    }

    final smallWidths = await pumpAndReadCacheWidths(0.5, 0.4);
    final largeWidths = await pumpAndReadCacheWidths(1.8, 2.2);

    for (final w in [...smallWidths, ...largeWidths]) {
      expect(w, isNotNull);
      expect(w!, lessThanOrEqualTo(maxExpectedWidth));
    }
    expect(largeWidths, equals(smallWidths),
        reason: 'Changing device.scale / image.scale must never change live cacheWidth');
  });

  testWidgets('custom image uses Image.memory opacity instead of wrapping Opacity widget', (tester) async {
    final screen = MockupScreen(
      titleText: '',
      subtitleText: '',
      customImageItems: [CanvasImageItem(id: 'img_1', imageBytes: _samplePng, opacity: 0.42)],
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

    final customImg = tester.widget<Image>(
      find.byWidgetPredicate((w) => w is Image && w.opacity != null),
    );
    expect(customImg.opacity!.value, closeTo(0.42, 1e-6));
    expect(
      find.ancestor(of: find.byWidget(customImg), matching: find.byType(Opacity)),
      findsNothing,
      reason: 'Custom image must not wrap Image.memory in an Opacity saveLayer widget',
    );
  });

  testWidgets('CanvasMockupWidget honors explicit store parameter without cloning MockupScreen', (tester) async {
    const screen = MockupScreen(
      platform: StoreTarget.appStore,
      titleText: 'Explicit Store',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CanvasMockupWidget(
            data: screen,
            store: StoreTarget.googlePlay,
            canvasSize: Size(300, 620),
            isExporting: false,
          ),
        ),
      ),
    );
    await tester.pump();

    final frame = tester.widget<RealisticPhoneFrame>(find.byType(RealisticPhoneFrame));
    expect(frame.skin, same(PhoneSkin.galaxyS26Ultra));
    final deviceWidget = tester.widget<DeviceFrameWidget>(find.byType(DeviceFrameWidget));
    expect(deviceWidget.platform, StoreTarget.googlePlay);
  });

  testWidgets('editing Screen 0 causes 0 rebuilds on Screen 1 ScreenCard', (tester) async {
    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    addTearDown(() {
      editor.dispose();
      workspace.dispose();
    });
    editor.openProject(const [
      MockupScreen(name: 'S0', titleText: 'Zero'),
      MockupScreen(name: 'S1', titleText: 'One'),
    ]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ScreenCard(index: 0, store: StoreTarget.appStore, previewing: false),
                  ScreenCard(index: 1, store: StoreTarget.appStore, previewing: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    int screen0CanvasBuilds = 0;
    int screen1CanvasBuilds = 0;
    final prev = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is CanvasMockupWidget) {
        final w = element.widget as CanvasMockupWidget;
        if (w.data.name == 'S0') screen0CanvasBuilds++;
        if (w.data.name == 'S1') screen1CanvasBuilds++;
      }
      prev?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = prev);

    editor.setTitleText(0, 'Zero Updated');
    await tester.pump();

    expect(screen0CanvasBuilds, 1);
    expect(screen1CanvasBuilds, 0);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('MultiCanvasWorkspace does not rebuild strip on selection or active-store changes when both rows shown',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel(showBothStores: true);
    final controller = TransformationController();
    addTearDown(() {
      controller.dispose();
      workspace.dispose();
      editor.dispose();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: MultiCanvasWorkspace(transformationController: controller),
          ),
        ),
      ),
    );
    await tester.pump();

    int stripBuilds = 0;
    final prev = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is MultiCanvasWorkspace) stripBuilds++;
      prev?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = prev);

    workspace.selectScreenshot(1, maxCount: editor.screenshotsCount);
    await tester.pump();
    workspace.selectElement('title');
    await tester.pump();
    workspace.setActiveStore(StoreTarget.googlePlay);
    await tester.pump();

    expect(stripBuilds, 0);
  });

  testWidgets('ScreenCard keeps CanvasActions stable across rebuilds', (tester) async {
    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    addTearDown(() {
      workspace.dispose();
      editor.dispose();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ScreenCard(index: 0, store: StoreTarget.appStore, previewing: false),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final firstActions = tester.widget<CanvasMockupWidget>(find.byType(CanvasMockupWidget)).actions;
    expect(firstActions, isNotNull);

    editor.setTitleText(0, 'Changed');
    await tester.pump();
    final afterEditActions = tester.widget<CanvasMockupWidget>(find.byType(CanvasMockupWidget)).actions;
    expect(identical(firstActions, afterEditActions), isTrue);

    workspace.selectElement('title');
    await tester.pump();
    final afterSelectActions = tester.widget<CanvasMockupWidget>(find.byType(CanvasMockupWidget)).actions;
    expect(identical(firstActions, afterSelectActions), isTrue);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('TextInspector consumes text focus signal on mount and while mounted', (tester) async {
    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    addTearDown(() {
      workspace.dispose();
      editor.dispose();
    });

    // Signal fired before mounting TextInspector (double-clicking unselected text).
    workspace.requestTextFocus();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextInspector(elementId: 'title'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(workspace.consumeTextFocus(), isFalse, reason: 'Signal must be consumed on mount');
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);

    // Unfocus and signal again while already mounted.
    field.focusNode.unfocus();
    await tester.pump();
    expect(field.focusNode.hasFocus, isFalse);

    workspace.requestTextFocus();
    await tester.pump();
    await tester.pump();
    expect(field.focusNode.hasFocus, isTrue);
  });
}
