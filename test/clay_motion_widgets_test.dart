import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/layout/canvas_geometry.dart';
import 'package:mocuply/services/screen_renderer.dart';
import 'package:mocuply/services/storage_repository.dart';
import 'package:mocuply/viewmodels/app_navigation_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/viewmodels/library_viewmodel.dart';
import 'package:mocuply/viewmodels/motion_preferences_viewmodel.dart';
import 'package:mocuply/views/editor/shell/panel_flight.dart';
import 'package:mocuply/views/editor/widgets/editor_navbar.dart';
import 'package:mocuply/views/home/widgets/hero_render.dart';
import 'package:mocuply/views/home/widgets/home_navbar.dart';
import 'package:mocuply/viewmodels/export_viewmodel.dart';
import 'package:mocuply/widgets/canvas/canvas_actions.dart';
import 'package:mocuply/widgets/canvas/element/canvas_element.dart';
import 'package:mocuply/widgets/clay/clay.dart';
import 'package:provider/provider.dart';

class _FakeStringStorage implements StorageRepository {
  final Map<String, String> strings = {};

  @override
  Future<String?> getString(String key) async => strings[key];

  @override
  Future<void> setString(String key, String value) async => strings[key] = value;

  @override
  Future<void> removeString(String key) async => strings.remove(key);

  @override
  Future<Uint8List?> getBytes(String key) async => null;

  @override
  Future<void> setBytes(String key, Uint8List value) async {}

  @override
  Future<void> removeBytes(String key) async {}
}

Widget _wrapMotion({
  required ClayMotion motion,
  required Widget child,
  MotionPreferencesViewModel? prefs,
}) {
  Widget tree = MaterialApp(
    builder: (context, c) => ClayMotionScope(motion: motion, child: c ?? const SizedBox.shrink()),
    home: Scaffold(body: child),
  );
  if (prefs != null) {
    tree = ChangeNotifierProvider<MotionPreferencesViewModel>.value(value: prefs, child: tree);
  }
  return tree;
}

class _FlyingHarness extends StatefulWidget {
  final ClayMotion motion;
  final Widget child;
  final bool showOnMount;
  final void Function(PanelFlight flight)? onReady;

  const _FlyingHarness({
    required this.motion,
    required this.child,
    this.showOnMount = false,
    this.onReady,
  });

  @override
  State<_FlyingHarness> createState() => _FlyingHarnessState();
}

class _FlyingHarnessState extends State<_FlyingHarness> with SingleTickerProviderStateMixin {
  late final PanelFlight flight = PanelFlight(vsync: this, direction: const Offset(-1, 0));

  @override
  void initState() {
    super.initState();
    widget.onReady?.call(flight);
    if (widget.showOnMount) {
      flight.fly(show: true, travel: 120, fade: true, motion: widget.motion);
    }
  }

  @override
  void dispose() {
    flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FlyingPanel(flight: flight, child: widget.child);
  }
}

void main() {
  testWidgets('showClayDialog uses FadeTransition instead of Opacity and settles immediately in Instant motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.crisp(),
        child: Builder(
          builder: (context) => GestureDetector(
            onTap: () => showClayDialog<void>(
              context: context,
              builder: (_) => const ClayDialog(
                title: 'Test Dialog',
                child: Text('Dialog Body'),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Zero animated Opacity saveLayer wrappers inside dialog.
    final dialogOpacities = tester.widgetList<Opacity>(
      find.ancestor(of: find.text('Dialog Body'), matching: find.byType(Opacity)),
    );
    expect(dialogOpacities, isEmpty);
    expect(
      find.ancestor(of: find.text('Dialog Body'), matching: find.byType(FadeTransition)),
      findsWidgets,
    );

    // Crisp dialog settles within 160 ms (50 + 120 = 170 ms).
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.transientCallbackCount, 0);

    // Dismiss and verify Instant motion settles in zero duration.
    Navigator.of(tester.element(find.text('Dialog Body'))).pop();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.instant(),
        child: Builder(
          builder: (context) => GestureDetector(
            onTap: () => showClayDialog<void>(
              context: context,
              builder: (_) => const ClayDialog(
                title: 'Instant Dialog',
                child: Text('Instant Body'),
              ),
            ),
            child: const Text('Open Instant'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Instant'));
    await tester.pump();
    expect(find.text('Instant Body'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('showClayMenu uses FadeTransition instead of Opacity and settles immediately in Instant motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.crisp(),
        child: Builder(
          builder: (context) => GestureDetector(
            onTap: () => showClayMenu<String>(
              context: context,
              position: const Offset(100, 100),
              items: const [
                ClayMenuItem(value: 'a', label: 'Alpha'),
                ClayMenuItem(value: 'b', label: 'Beta'),
              ],
            ),
            child: const Text('Menu'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final menuOpacities = tester.widgetList<Opacity>(
      find.ancestor(of: find.text('Alpha'), matching: find.byType(Opacity)),
    );
    expect(menuOpacities, isEmpty);
    expect(
      find.ancestor(of: find.text('Alpha'), matching: find.byType(FadeTransition)),
      findsWidgets,
    );

    // Settles crisply within 160 ms (40 + 120 = 160 ms).
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.transientCallbackCount, 0);

    // Instant motion menu opens immediately.
    Navigator.of(tester.element(find.text('Alpha'))).pop();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.instant(),
        child: Builder(
          builder: (context) => GestureDetector(
            onTap: () => showClayMenu<String>(
              context: context,
              position: const Offset(100, 100),
              items: const [
                ClayMenuItem(value: 'a', label: 'Instant Alpha'),
              ],
            ),
            child: const Text('Menu Instant'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Menu Instant'));
    await tester.pump();
    expect(find.text('Instant Alpha'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('FlyingPanel uses FadeTransition, never blocks entrance clicks, and snaps in Instant motion', (
    tester,
  ) async {
    var tapped = false;
    late PanelFlight flight;

    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.crisp(),
        child: _FlyingHarness(
          motion: const ClayMotion.crisp(),
          showOnMount: true,
          onReady: (f) => flight = f,
          child: ElevatedButton(
            onPressed: () => tapped = true,
            child: const Text('Panel Action'),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    // Zero Opacity saveLayer wrapper during fade entrance.
    final opacities = tester.widgetList<Opacity>(
      find.ancestor(of: find.text('Panel Action'), matching: find.byType(Opacity)),
    );
    expect(opacities, isEmpty);
    expect(
      find.descendant(of: find.byType(FlyingPanel), matching: find.byType(FadeTransition)),
      findsOneWidget,
    );

    // Entrance does NOT block pointer input while t < 0.6.
    await tester.tap(find.text('Panel Action'), warnIfMissed: false);
    expect(tapped, isTrue);

    // Crisp panel flight settles within 160 ms.
    await tester.pump(const Duration(milliseconds: 140));
    expect(flight.progress.value, 1.0);

    // Instant motion snaps straight to target.
    flight.fly(show: false, travel: 120, fade: true, motion: const ClayMotion.instant());
    expect(flight.progress.value, 0.0);
    expect(flight.progress.isAnimating, isFalse);
  });

  testWidgets('HomeNavbar and EditorNavbar expose Instant-motion toggle that persists preference', (tester) async {
    // Wide viewport accommodates Flutter's 1em-square Ahem test font in EditorNavbar's wide layout.
    tester.view.physicalSize = const Size(1720, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = _FakeStringStorage();
    final prefs = MotionPreferencesViewModel(storage: storage);
    await prefs.load();
    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(editor: editor, workspace: workspace);
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace, library: library);
    final export = ExportViewModel(
      editor: editor,
      screenCapture: OverlayScreenCaptureService(() => null),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MotionPreferencesViewModel>.value(value: prefs),
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
          ChangeNotifierProvider<LibraryViewModel>.value(value: library),
          ChangeNotifierProvider<AppNavigationViewModel>.value(value: nav),
          ChangeNotifierProvider<ExportViewModel>.value(value: export),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: const [
                HomeNavbar(),
                EditorNavbar(),
              ],
            ),
          ),
        ),
      ),
    );

    final toggleButtons = find.byIcon(Icons.bolt_outlined);
    expect(toggleButtons, findsNWidgets(2));

    await tester.tap(toggleButtons.first);
    await tester.pump();
    expect(storage.strings[MotionPreferencesViewModel.storageKey], 'true');
    expect(prefs.instantFor(platformDisableAnimations: false), isTrue);
    expect(find.byIcon(Icons.bolt_rounded), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.bolt_rounded).last);
    await tester.pump();
    expect(storage.strings[MotionPreferencesViewModel.storageKey], 'false');
    expect(prefs.instantFor(platformDisableAnimations: false), isFalse);
    expect(find.byIcon(Icons.bolt_outlined), findsNWidgets(2));
  });

  testWidgets('HeroRender is static with a RepaintBoundary and zero looping tickers', (tester) async {
    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.crisp(),
        child: const HeroRender(),
      ),
    );
    await tester.pump();
    expect(find.descendant(of: find.byType(HeroRender), matching: find.byType(RepaintBoundary)), findsWidgets);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('CanvasElement creates no lift controller during build and drags cleanly', (tester) async {
    final geometry = CanvasGeometry(const Size(360, 780));
    Offset? movedTo;

    await tester.pumpWidget(
      _wrapMotion(
        motion: const ClayMotion.crisp(),
        child: SizedBox(
          width: geometry.canvasSize.width,
          height: geometry.canvasSize.height,
          child: Stack(
            children: [
              CanvasElement(
                elementId: 'device_0',
                geometry: geometry,
                anchorFraction: 0.5,
                offset: Offset.zero,
                resize: const ResizeSpec(1.0, 0.5, 2.0),
                actions: CanvasActions(
                  onSelect: (_) {},
                  onMove: (_, next) => movedTo = next,
                  onResize: (_, _) {},
                  onRotate: (_, _) {},
                  onDuplicate: (_) {},
                  onDelete: (_) {},
                  onEditText: (_) {},
                ),
                isSelected: false,
                borderRadius: 12,
                borderWidth: 2,
                child: const SizedBox(
                  key: ValueKey('drag_target'),
                  width: 80,
                  height: 120,
                  child: ColoredBox(color: Colors.blue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    // Drag element: lift controller lazily initializes and commits move on end.
    final center = tester.getCenter(find.byKey(const ValueKey('drag_target')));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(24, 16));
    await tester.pump();
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 200));

    expect(movedTo, isNotNull);
  });
}
