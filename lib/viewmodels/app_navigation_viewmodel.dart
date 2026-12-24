import 'package:flutter/foundation.dart';

import '../data/templates/builtin_templates.dart';
import '../models/mockup_screen.dart';
import '../models/project_template.dart';
import 'editor/editor_viewmodel.dart';
import 'editor/editor_workspace_viewmodel.dart';
import 'library_viewmodel.dart';

/// Owns Home vs. Editor routing and Project handoff (ADR-0003).
///
/// Coordinates leaving the editor by flushing the Draft and snapshotting it
/// onto [LibraryViewModel], so [LibraryViewModel] never listens to every
/// edit tick on [EditorViewModel].
class AppNavigationViewModel extends ChangeNotifier {
  AppNavigationViewModel({
    required EditorViewModel editor,
    EditorWorkspaceViewModel? workspace,
    LibraryViewModel? library,
  })  : _editor = editor,
        _workspace = workspace,
        _library = library;

  final EditorViewModel _editor;
  final EditorWorkspaceViewModel? _workspace;
  final LibraryViewModel? _library;

  bool _isHomeScreen = true;

  /// True while the Template gallery is shown instead of the editor.
  bool get isHomeScreen => _isHomeScreen;

  /// Loads Library data and opens any Template supplied via a bridge URL.
  Future<void> initialize({String? bridgeUrl}) async {
    final imported = await _library?.load(bridgeUrl: bridgeUrl);
    if (imported != null) openTemplate(imported);
  }

  /// Opens [screens] in the editor (a Template, a restored Draft…).
  void openProject(List<MockupScreen> screens) {
    _editor.openProject(screens);
    _workspace?.resetForProject();
    _isHomeScreen = false;
    notifyListeners();
  }

  void openTemplate(ProjectTemplate template) {
    _editor.openProject(template.initialScreenshots);
    _workspace?.resetForProject(initialStore: template.platform);
    _isHomeScreen = false;
    notifyListeners();
  }

  void startNewProject() => openTemplate(BuiltInTemplates.starter);

  void restoreSavedDraft() {
    final draft = _library?.savedDraft;
    if (draft != null && draft.isNotEmpty) openProject(draft);
  }

  /// Leaves the editor: flushes the active Draft and notifies Library once.
  Future<void> goBackToHome() async {
    await _editor.flushDraft();
    _library?.recordSavedDraft(_editor.screenshots);
    _isHomeScreen = true;
    notifyListeners();
  }
}
