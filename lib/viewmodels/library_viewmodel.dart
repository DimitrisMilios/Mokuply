import 'dart:async';

import 'package:flutter/material.dart';
import '../data/templates/builtin_templates.dart';
import '../models/project_template.dart';
import '../models/template_data.dart';
import '../services/bridge_fetcher.dart';
import '../services/export_service.dart';
import '../services/file_service.dart';
import '../services/storage_service.dart';
import '../services/template_code_generator.dart';
import '../services/template_package.dart';
import 'editor/editor_viewmodel.dart';

/// The template gallery and the saved draft: what the home page shows, and
/// saving or importing templates from the editor.
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({
    required EditorViewModel editor,
    StorageRepository? storage,
    FilePickerService? filePicker,
    BridgeService? bridge,
    DownloadService? downloader,
  })  : _editor = editor,
        _storage = storage ?? const PlatformStorageRepository(),
        _filePicker = filePicker ?? const PlatformFilePickerService(),
        _bridge = bridge ?? const PlatformBridgeService(),
        _downloader = downloader ?? const PlatformDownloadService() {
    _wasHome = editor.isHomeScreen;
    editor.addListener(_onEditorChanged);
  }

  final EditorViewModel _editor;
  final StorageRepository _storage;
  final FilePickerService _filePicker;
  final BridgeService _bridge;
  final DownloadService _downloader;

  List<ProjectTemplate> _customTemplates = const [];
  List<ProjectTemplate>? _templates;
  List<TemplateData>? _savedDraft;
  bool _wasHome = true;

  /// User templates first, then the built-in starters.
  List<ProjectTemplate> get templates =>
      _templates ??= List.unmodifiable([..._customTemplates, ...BuiltInTemplates.all]);

  bool get hasSavedDraft => _savedDraft?.isNotEmpty ?? false;

  /// Loads user templates and the draft from browser storage.
  Future<void> load({String? bridgeUrl}) async {
    try {
      final custom = await _storage.loadCustomTemplates();
      _setCustomTemplates(custom);

      // Check if launched with a bridge URL or import URL: e.g. ?bridge=http://127.0.0.1:4004/session.mokuply
      final effectiveBridgeUrl =
          bridgeUrl ?? Uri.base.queryParameters['bridge'] ?? Uri.base.queryParameters['import_url'];
      if (effectiveBridgeUrl != null && effectiveBridgeUrl.isNotEmpty) {
        final bytes = await _bridge.fetch(effectiveBridgeUrl);
        if (bytes != null && bytes.isNotEmpty) {
          final template = TemplatePackage.decode(bytes);
          openTemplate(template);
          return;
        }
      }

      final draft = await _storage.loadActiveDraft();
      if (draft != null && draft.isNotEmpty) _savedDraft = draft;
      notifyListeners();
      await _restoreTemplateImages(custom);
    } catch (e) {
      debugPrint('LibraryViewModel.load error: $e');
    }
  }

  /// The gallery shows first; the images follow from binary storage.
  Future<void> _restoreTemplateImages(List<ProjectTemplate> templates) async {
    final loaded = await Future.wait(templates.map((t) => _storage.loadTemplateImages(t.id)));
    final restored = {for (final t in loaded.nonNulls) t.id: t};
    if (restored.isEmpty) return;
    // Templates added or deleted meanwhile are left as they are.
    _setCustomTemplates([for (final t in _customTemplates) restored[t.id] ?? t]);
    notifyListeners();
  }

  /// Coming back from the editor, the project just left is the one to resume.
  void _onEditorChanged() {
    final home = _editor.isHomeScreen;
    if (home && !_wasHome) {
      _savedDraft = _editor.screenshots;
      notifyListeners();
    }
    _wasHome = home;
  }

  void startNewProject() => _editor.openEditorWithNewProject();

  void openTemplate(ProjectTemplate template) => _editor.openEditorWithTemplate(template);

  void restoreSavedDraft() {
    final draft = _savedDraft;
    if (draft != null && draft.isNotEmpty) _editor.openProject(draft);
  }

  void discardSavedDraft() {
    _savedDraft = null;
    unawaited(_storage.clearActiveDraft());
    notifyListeners();
  }

  // --- Templates from the open project ---

  static String _fallback(String value, String fallback) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  /// Generates Dart source for a built-in [ProjectTemplate] matching the open
  /// project, applying default metadata fallbacks when fields are blank.
  String generateTemplateSnippet({
    required String title,
    required String category,
    required String description,
  }) {
    return TemplateCodeGenerator.generate(
      title: _fallback(title, 'Custom Template'),
      category: _fallback(category, 'Custom'),
      description: _fallback(description, 'User-created template'),
      platform: _editor.platform,
      screenshots: _editor.screenshots,
    );
  }

  ProjectTemplate _templateFromProject({required String title, required String category, required String description}) {
    return ProjectTemplate(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: _fallback(title, 'Custom Template'),
      category: _fallback(category, 'Custom'),
      description: _fallback(description, 'User-created template'),
      previewGradient: const [Color(0xFFEFF6FF), Color(0xFFDBEAFE), Color(0xFF3B82F6)],
      platform: _editor.platform,
      initialScreenshots: _editor.screenshots,
    );
  }

  /// Saves the open project as a gallery template in this browser.
  Future<void> saveCurrentAsTemplate({required String title, required String category, required String description}) {
    return _addCustomTemplate(_templateFromProject(title: title, category: category, description: description));
  }

  /// Downloads the open project as a template zip, screenshots included.
  Future<void> exportTemplateFile({required String title, required String category, required String description}) {
    final template = _templateFromProject(title: title, category: category, description: description);
    // Keep letters of any script, so a Greek title stays readable.
    final slug = template.title
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final filename = '${slug.isEmpty ? 'template' : slug}.zip';
    return _downloader.download(
      bytes: TemplatePackage.encode(template),
      filename: filename,
      mimeType: 'application/zip',
    );
  }

  /// Asks for a template zip (or an older `.mokuply`), adds it to the gallery
  /// and opens it. Returns null when cancelled; throws [FormatException] for
  /// a bad file.
  Future<ProjectTemplate?> importTemplateFile() async {
    final bytes = await _filePicker.pickTemplateFileBytes();
    if (bytes == null) return null;
    final template = TemplatePackage.decode(bytes);
    await _addCustomTemplate(template);
    openTemplate(template);
    return template;
  }

  /// True for templates the user saved or imported, which can be deleted.
  bool isCustomTemplate(ProjectTemplate template) => _customTemplates.any((t) => t.id == template.id);

  Future<void> deleteCustomTemplate(ProjectTemplate template) async {
    _setCustomTemplates(_customTemplates.where((t) => t.id != template.id).toList());
    notifyListeners();
    await _storage.saveCustomTemplates(_customTemplates);
    await _storage.deleteTemplateImages(template.id);
  }

  Future<void> _addCustomTemplate(ProjectTemplate template) async {
    _setCustomTemplates([template, ..._customTemplates.where((t) => t.id != template.id)]);
    notifyListeners();
    await _storage.saveCustomTemplates(_customTemplates);
    await _storage.saveTemplateImages(template);
  }

  void _setCustomTemplates(List<ProjectTemplate> templates) {
    _customTemplates = List.unmodifiable(templates);
    _templates = null;
  }

  @override
  void dispose() {
    _editor.removeListener(_onEditorChanged);
    super.dispose();
  }
}
