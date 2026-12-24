import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/viewmodels/app_navigation_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';

void main() {
  test('AppNavigationViewModel and EditorViewModel smoke test', () {
    final editor = EditorViewModel();
    final nav = AppNavigationViewModel(editor: editor);
    addTearDown(() {
      nav.dispose();
      editor.dispose();
    });
    expect(nav.isHomeScreen, isTrue);
    expect(editor.screenshots.length, greaterThan(0));
  });
}
