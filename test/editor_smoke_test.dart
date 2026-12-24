import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/theme/app_theme.dart';
import 'package:mocuply/data/templates/builtin_templates.dart';
import 'package:mocuply/viewmodels/app_navigation_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/viewmodels/library_viewmodel.dart';
import 'package:mocuply/views/editor/editor_entry.dart';
import 'package:mocuply/views/editor/export/export_modal_dialog.dart';
import 'package:mocuply/views/editor/workspace/multi_canvas_workspace.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('MultiCanvasWorkspace lays out without exceptions', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace);
    nav.openTemplate(BuiltInTemplates.all.first);
    final controller = TransformationController();
    addTearDown(() {
      controller.dispose();
      nav.dispose();
      workspace.dispose();
      editor.dispose();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EditorViewModel>.value(value: editor),
          ChangeNotifierProvider<EditorWorkspaceViewModel>.value(value: workspace),
          ChangeNotifierProvider<AppNavigationViewModel>.value(value: nav),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: MultiCanvasWorkspace(transformationController: controller, previewing: false),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Download button opens ExportModalDialog without ProviderNotFoundException', (tester) async {
    // Wide viewport accommodates Flutter's 1em-square Ahem test font in EditorNavbar's wide layout.
    tester.view.physicalSize = const Size(1720, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(editor: editor, workspace: workspace);
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace, library: library);
    nav.openTemplate(BuiltInTemplates.all.first);
    addTearDown(() {
      nav.dispose();
      library.dispose();
      workspace.dispose();
      editor.dispose();
    });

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
          home: buildEditor(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.textContaining('Download ('));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.byType(ExportModalDialog), findsOneWidget);
    expect(
      find.descendant(of: find.byType(ExportModalDialog), matching: find.text('Both stores')),
      findsOneWidget,
    );
  });
}
