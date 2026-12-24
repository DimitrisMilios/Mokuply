import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/app_colors.dart';
import 'package:mocuply/core/theme/app_theme.dart';
import 'package:mocuply/viewmodels/app_navigation_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/viewmodels/library_viewmodel.dart';
import 'package:mocuply/views/home/home_view.dart';
import 'package:mocuply/views/home/widgets/template_card.dart';
import 'package:mocuply/widgets/shared/ambient_background.dart';
import 'package:mocuply/widgets/shared/brand_logo.dart';
import 'package:provider/provider.dart';

void main() {
  test('AppTheme uses local Nunito font family instead of google_fonts runtime family', () {
    final theme = AppTheme.light();
    final textTheme = AppTheme.textTheme();

    // google_fonts produces names like "Nunito_regular" / "Nunito_700";
    // the bundled local font family registered in pubspec.yaml is "Nunito".
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Nunito');
    expect(theme.textTheme.displayLarge?.fontFamily, 'Nunito');
    expect(theme.textTheme.labelLarge?.fontFamily, 'Nunito');
    expect(textTheme.bodyMedium?.fontFamily, 'Nunito');
    expect(textTheme.bodyMedium?.fontFamilyFallback, isNull);
    expect(theme.textTheme.headlineMedium?.fontWeight, FontWeight.w800);
    expect(theme.textTheme.displayLarge?.fontWeight, FontWeight.w900);
    expect(theme.textTheme.bodyMedium?.fontWeight, FontWeight.w500);
    expect(theme.textTheme.labelMedium?.fontWeight, FontWeight.w600);
    expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w700);
  });

  testWidgets('AmbientBackground paints plain warm sand ColoredBox with no grain Image', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AmbientBackground(child: Text('content')),
      ),
    );

    final coloredBox = tester.widget<ColoredBox>(
      find.descendant(of: find.byType(AmbientBackground), matching: find.byType(ColoredBox)),
    );
    expect(coloredBox.color, AppColors.sand);
    expect(find.descendant(of: find.byType(AmbientBackground), matching: find.byType(Image)), findsNothing);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('HomeView uses lazy CustomScrollView + SliverGrid and decodes images at display size', (tester) async {
    tester.view.physicalSize = const Size(2560, 1800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(editor: editor, workspace: workspace);
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace, library: library);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
          ChangeNotifierProvider<LibraryViewModel>.value(value: library),
          ChangeNotifierProvider<AppNavigationViewModel>.value(value: nav),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeView(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(find.text('Templates'), findsOneWidget);

    // No grain tile overlay anywhere under HomeView.
    final allImages = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(
      allImages.where((img) {
        final provider = img.image;
        final inner = provider is ResizeImage ? provider.imageProvider : provider;
        return inner is AssetImage && inner.assetName.contains('grain_tile');
      }),
      isEmpty,
    );

    // BrandLogo (40 logical px at DPR 2.0) decodes at 80x80 instead of raw 512x512.
    final logoImage = tester.widget<Image>(
      find.descendant(of: find.byType(BrandLogo), matching: find.byType(Image)),
    );
    expect(logoImage.image, isA<ResizeImage>());
    final logoResized = logoImage.image as ResizeImage;
    expect(logoResized.width, 80);
    expect(logoResized.height, 80);

    // TemplateCard preview strips decode below raw 2000px width.
    final cardImages = tester.widgetList<Image>(
      find.descendant(of: find.byType(TemplateCard), matching: find.byType(Image)),
    ).toList();
    expect(cardImages, isNotEmpty);
    for (final img in cardImages) {
      expect(img.image, isA<ResizeImage>());
      final resized = img.image as ResizeImage;
      expect(resized.width != null || resized.height != null, isTrue);
      if (resized.width != null) expect(resized.width!, lessThan(1500));
      if (resized.height != null) expect(resized.height!, lessThan(500));
    }

    // "Browse templates" scrolls the CustomScrollView down without errors.
    final scrollable = tester.state<ScrollableState>(find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    ));
    final offsetBefore = scrollable.position.pixels;
    await tester.tap(find.text('Browse templates'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    expect(scrollable.position.pixels, greaterThan(offsetBefore));
    expect(tester.takeException(), isNull);
  });
}
