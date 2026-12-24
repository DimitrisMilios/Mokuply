import 'dart:async';

import 'package:flutter/material.dart';

import '../core/constants/store_specs.dart';
import '../data/templates/builtin_templates.dart';
import '../models/mockup_screen.dart';
import '../models/project_template.dart';
import '../services/bridge_fetcher.dart';
import '../services/export_service.dart';
import '../services/file_service.dart';
import '../services/storage_service.dart';
import '../services/template_code_generator.dart';
import '../services/template_package.dart';
import 'editor/editor_viewmodel.dart';
import 'editor/editor_workspace_viewmodel.dart';

/// The Template gallery and saved Draft: what the Home page shows, plus
/// saving/exporting/importing Templates.
///
/// Never listens to [EditorViewModel] edit ticks; `AppNavigationViewModel`
/// calls [recordSavedDraft] once when leaving the editor (ADR-0003).
class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({
    required EditorViewModel editor,
    EditorWorkspaceViewModel? workspace,
    StorageRepository? storage,
    FilePickerService? filePicker,
    BridgeService? bridge,
    DownloadService? downloader,
  })  : _editor = editor,
        _workspace = workspace,
        _storage = storage ?? const PlatformStorageRepository(),
        _filePicker = filePicker ?? const PlatformFilePickerService(),
        _bridge = bridge ?? const PlatformBridgeService(),
        _downloader = downloader ?? const PlatformDownloadService();

  final EditorViewModel _editor;
  final EditorWorkspaceViewModel? _workspace;
  final StorageRepository _storage;
  final FilePickerService _filePicker;
  final BridgeService _bridge;
  final DownloadService _downloader;

  List<ProjectTemplate> _customTemplates = const [];
  List<ProjectTemplate>? _templates;
  List<MockupScreen>? _savedDraft;

  /// User Templates first, then the built-in starters.
  List<ProjectTemplate> get templates =>
      _templates ??= List.unmodifiable([..._customTemplates, ...BuiltInTemplates.all]);

  bool get hasSavedDraft => _savedDraft?.isNotEmpty ?? false;

  /// Current saved Draft snapshot, if any.
  List<MockupScreen>? get savedDraft => _savedDraft == null ? null : List.unmodifiable(_savedDraft!);

  StoreTarget get _activeStore => _workspace?.activeStore ?? StoreTarget.appStore;

  /// Loads user Templates and the Draft from storage.
  ///
  /// If a bridge URL is supplied (or present in `Uri.base`), decodes and
  /// returns that [ProjectTemplate] so navigation can open it.
  Future<ProjectTemplate?> load({String? bridgeUrl}) async {
    try {
      final custom = await _storage.loadCustomTemplates();
      _setCustomTemplates(custom);

      final effectiveBridgeUrl =
          bridgeUrl ?? Uri.base.queryParameters['bridge'] ?? Uri.base.queryParameters['import_url'];
      if (effectiveBridgeUrl != null && effectiveBridgeUrl.isNotEmpty) {
        final bytes = await _bridge.fetch(effectiveBridgeUrl);
        if (bytes != null && bytes.isNotEmpty) {
          return TemplatePackage.decode(bytes);
        }
      }

      final draft = await _storage.loadActiveDraft();
      if (draft != null && draft.isNotEmpty) _savedDraft = draft;
      notifyListeners();
      await _restoreTemplateImages(custom);
    } catch (e) {
      debugPrint('LibraryViewModel.load error: $e');
    }
    return null;
  }

  /// The gallery shows first; the images follow from binary storage.
  Future<void> _restoreTemplateImages(List<ProjectTemplate> templates) async {
    final loaded = await Future.wait(templates.map((t) => _storage.loadTemplateImages(t.id)));
    final restored = {for (final t in loaded.nonNulls) t.id: t};
    if (restored.isEmpty) return;
    _setCustomTemplates([for (final t in _customTemplates) restored[t.id] ?? t]);
    notifyListeners();
  }

  /// Records the Draft snapshot when leaving the editor.
  void recordSavedDraft(List<MockupScreen> screens) {
    _savedDraft = List.unmodifiable(screens);
    notifyListeners();
  }

  void discardSavedDraft() {
    _savedDraft = null;
    unawaited(_storage.clearActiveDraft());
    notifyListeners();
  }

  // --- Templates from the open Project ---

  static String _fallback(String value, String fallback) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  /// Generates Dart source for a built-in [ProjectTemplate] matching the open
  /// Project, applying default metadata fallbacks when fields are blank.
  String generateTemplateSnippet({
    required String title,
    required String category,
    required String description,
  }) {
    return TemplateCodeGenerator.generate(
      title: _fallback(title, 'Custom Template'),
      category: _fallback(category, 'Custom'),
      description: _fallback(description, 'User-created template'),
      platform: _activeStore,
      screenshots: _editor.screenshots,
    );
  }

  ProjectTemplate _templateFromProject({
    required String title,
    required String category,
    required String description,
  }) {
    return ProjectTemplate(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: _fallback(title, 'Custom Template'),
      category: _fallback(category, 'Custom'),
      description: _fallback(description, 'User-created template'),
      previewGradient: const [Color(0xFFEFF6FF), Color(0xFFDBEAFE), Color(0xFF3B82F6)],
      platform: _activeStore,
      initialScreenshots: _editor.screenshots,
    );
  }

  /// Saves the open Project as a gallery Template in this browser.
  Future<void> saveCurrentAsTemplate({
    required String title,
    required String category,
    required String description,
  }) {
    return _addCustomTemplate(_templateFromProject(title: title, category: category, description: description));
  }

  /// Downloads the open Project as a Template zip, App Screenshots included.
  Future<void> exportTemplateFile({
    required String title,
    required String category,
    required String description,
  }) {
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

  /// Picks a Template zip (or legacy `.mokuply`) and adds it to the gallery.
  /// Returns null when cancelled; throws [FormatException] for a bad file.
  Future<ProjectTemplate?> importTemplateFile() async {
    final bytes = await _filePicker.pickTemplateFileBytes();
    if (bytes == null) return null;
    final template = TemplatePackage.decode(bytes);
    await _addCustomTemplate(template);
    return template;
  }

  /// True for Templates the user saved or imported, which can be deleted.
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
}
