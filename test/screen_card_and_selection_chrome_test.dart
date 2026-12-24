import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/views/editor/workspace/screen_card.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/widgets/canvas/canvas_mockup_widget.dart';
import 'package:mocuply/widgets/canvas/element/selection_chrome.dart';
import 'package:mocuply/widgets/clay/clay.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('ScreenCard shadow & repaint isolation (ADR-0001)', () {
    testWidgets('does not use AnimatedContainer and wraps RepaintBoundary outside outer shadow', (tester) async {
      final vm = EditorViewModel();
      final ws = EditorWorkspaceViewModel();
      addTearDown(() {
        ws.dispose();
        vm.dispose();
      });
      ws.selectScreenshot(0);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<EditorViewModel>.value(value: vm),
            ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: ws),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ScreenCard(index: 0, store: TargetPlatformType.appStore, previewing: false),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final cardFinder = find.byType(ScreenCard);
      expect(find.descendant(of: cardFinder, matching: find.byType(AnimatedContainer)), findsNothing);

      // Find the card's outer shadowed Container (ancestor of CanvasMockupWidget inside ScreenCard).
      final cardContainerFinder = find.descendant(
        of: cardFinder,
        matching: find.ancestor(
          of: find.descendant(of: cardFinder, matching: find.byType(CanvasMockupWidget)),
          matching: find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final d = w.decoration;
            return d is BoxDecoration && d.boxShadow != null && d.boxShadow!.isNotEmpty;
          }),
        ),
      );
      expect(cardContainerFinder, findsOneWidget);

      final selectedShadow =
          ((tester.widget<Container>(cardContainerFinder).decoration as BoxDecoration).boxShadow!).single;

      // RepaintBoundary must wrap OUTSIDE the shadowed Container (not only inside).
      final ancestorBoundary = find.ancestor(of: cardContainerFinder, matching: find.byType(RepaintBoundary));
      expect(
        find.descendant(of: cardFinder, matching: find.byType(RepaintBoundary)).evaluate().any(
              (boundaryElement) => ancestorBoundary.evaluate().contains(boundaryElement),
            ),
        isTrue,
        reason: 'RepaintBoundary must wrap outside the ScreenCard outer shadow',
      );

      // Deselecting screen 0 must NOT change the shadow blurRadius.
      if (vm.screenshotsCount > 1) {
        ws.selectScreenshot(1);
        await tester.pump();
        final unselectedShadow =
            ((tester.widget<Container>(cardContainerFinder).decoration as BoxDecoration).boxShadow!).single;
        expect(unselectedShadow.blurRadius, equals(selectedShadow.blurRadius));
      }
    });
  });

  group('SelectionOutline drag shadow (ADR-0001)', () {
    testWidgets('keeps shadow blurRadius constant as lift animates', (tester) async {
      final lift = ValueNotifier<double>(0.0);
      final jelly = JellyController();
      addTearDown(lift.dispose);

      Widget buildFor(double value) {
        lift.value = value;
        return MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              height: 200,
              child: SelectionOutline(
                jelly: jelly,
                lift: lift.toAnimation(),
                highlighted: true,
                borderWidth: 2,
                borderRadius: 12,
                unit: 1.0,
              ),
            ),
          ),
        );
      }

      final radii = <double>[];
      for (final t in [0.25, 0.5, 1.0, 1.25]) {
        await tester.pumpWidget(buildFor(t));
        final box = tester.widget<DecoratedBox>(
          find.descendant(of: find.byType(SelectionOutline), matching: find.byType(DecoratedBox)),
        );
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.boxShadow, isNotNull);
        expect(decoration.boxShadow, isNotEmpty);
        radii.add(decoration.boxShadow!.single.blurRadius);
      }

      expect(radii.toSet().length, 1, reason: 'blurRadius must stay constant across lift values: $radii');
    });
  });
}

extension on ValueNotifier<double> {
  Animation<double> toAnimation() => _ValueNotifierAnimation(this);
}

class _ValueNotifierAnimation extends Animation<double> {
  final ValueNotifier<double> _notifier;
  _ValueNotifierAnimation(this._notifier);

  @override
  void addListener(VoidCallback listener) => _notifier.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _notifier.removeListener(listener);

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  double get value => _notifier.value;
}
