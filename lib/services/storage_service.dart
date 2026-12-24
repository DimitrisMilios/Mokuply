import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/constants/store_specs.dart';
import '../models/project_template.dart';
import '../models/mockup_screen.dart';
import 'template_package.dart';
import 'storage_repository.dart';
import 'storage_service_stub.dart'
    if (dart.library.js_interop) 'storage_service_web.dart';

export 'storage_repository.dart';

/// Default [StorageRepository] backed by [PlatformStorage] (localStorage +
/// IndexedDB on web, in-memory maps on non-web platforms).
class PlatformStorageRepository implements StorageRepository {
  const PlatformStorageRepository();

  @override
  Future<String?> getString(String key) => PlatformStorage.getString(key);

  @override
  Future<void> setString(String key, String value) => PlatformStorage.setString(key, value);

  @override
  Future<void> removeString(String key) => PlatformStorage.remove(key);

  @override
  Future<Uint8List?> getBytes(String key) => PlatformStorage.getBytes(key);

  @override
  Future<void> setBytes(String key, Uint8List value) => PlatformStorage.setBytes(key, value);

  @override
  Future<void> removeBytes(String key) => PlatformStorage.removeBytes(key);
}

/// High-level Draft and custom Template persistence built on any
/// [StorageRepository].
extension StorageRepositoryPersistence on StorageRepository {
  static bool _hasImages(List<MockupScreen> screens) => screens.any(
        (s) =>
            s.customBackgroundImageBytes != null ||
            s.customImageItems.isNotEmpty ||
            s.devices.any((d) => d.iosScreenshotBytes != null || d.androidScreenshotBytes != null),
      );

  /// Save the active Draft text metadata to key/value storage and all image
  /// bytes (App Screenshots, Backdrop images, custom image layers) to binary
  /// storage using the same asset-ref zip format as custom Templates.
  ///
  /// Writes (or removes) the binary bundle before updating JSON metadata so a
  /// failed binary write never leaves newer metadata paired with stale assets.
  Future<void> saveActiveDraft(List<MockupScreen> screens) async {
    try {
      final jsonList = screens.map((s) => s.toJson()).toList();
      final encodedJson = jsonEncode(jsonList);
      if (_hasImages(screens)) {
        final bundle = ProjectTemplate(
          id: 'active_draft',
          title: 'Active Draft',
          category: 'Draft',
          description: '',
          previewGradient: const [],
          platform: screens.isNotEmpty ? screens.first.platform : StoreTarget.appStore,
          initialScreenshots: screens,
        );
        await setBytes(StorageService.keyActiveDraftAssets, TemplatePackage.encode(bundle));
      } else {
        await removeBytes(StorageService.keyActiveDraftAssets);
      }
      await setString(StorageService.keyActiveDraft, encodedJson);
    } catch (e) {
      debugPrint('StorageService.saveActiveDraft error: $e');
    }
  }

  /// Load the active Draft, restoring binary images when present and falling
  /// back to legacy JSON-only drafts when no binary bundle exists.
  Future<List<MockupScreen>?> loadActiveDraft() async {
    try {
      final jsonString = await getString(StorageService.keyActiveDraft);
      if (jsonString == null || jsonString.isEmpty) return null;

      try {
        final bundleBytes = await getBytes(StorageService.keyActiveDraftAssets);
        if (bundleBytes != null) {
          final restored = TemplatePackage.decode(bundleBytes).initialScreenshots;
          if (restored.isNotEmpty) return restored;
        }
      } catch (e) {
        debugPrint('StorageService.loadActiveDraft bundle error: $e');
      }

      final decoded = jsonDecode(jsonString) as List;
      return decoded.map((item) => MockupScreen.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('StorageService.loadActiveDraft error: $e');
      return null;
    }
  }

  /// Clear both the Draft JSON metadata and its binary image bundle.
  Future<void> clearActiveDraft() async {
    await removeString(StorageService.keyActiveDraft);
    await removeBytes(StorageService.keyActiveDraftAssets);
  }

  /// Save user custom Templates metadata to key/value storage.
  Future<void> saveCustomTemplates(List<ProjectTemplate> templates) async {
    try {
      final jsonList = templates.map((t) => t.toJson()).toList();
      await setString(StorageService.keyCustomTemplates, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('StorageService.saveCustomTemplates error: $e');
    }
  }

  /// Keep [template] with its images (App Screenshots, Backdrops, image
  /// layers) in binary storage as a template zip.
  Future<void> saveTemplateImages(ProjectTemplate template) async {
    try {
      await setBytes(StorageService._templateFileKey(template.id), TemplatePackage.encode(template));
    } catch (e) {
      debugPrint('StorageService.saveTemplateImages error: $e');
    }
  }

  /// Load the template saved by [saveTemplateImages], or null when absent.
  Future<ProjectTemplate?> loadTemplateImages(String templateId) async {
    try {
      final bytes = await getBytes(StorageService._templateFileKey(templateId));
      return bytes == null ? null : TemplatePackage.decode(bytes);
    } catch (e) {
      debugPrint('StorageService.loadTemplateImages error: $e');
      return null;
    }
  }

  Future<void> deleteTemplateImages(String templateId) =>
      removeBytes(StorageService._templateFileKey(templateId));

  /// Load user custom Templates metadata from key/value storage.
  Future<List<ProjectTemplate>> loadCustomTemplates() async {
    try {
      final jsonString = await getString(StorageService.keyCustomTemplates);
      if (jsonString == null || jsonString.isEmpty) return [];

      final decoded = jsonDecode(jsonString) as List;
      return decoded.map((item) => ProjectTemplate.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('StorageService.loadCustomTemplates error: $e');
      return [];
    }
  }
}

/// Service providing client-side persistence (Web localStorage / IndexedDB / memory).
class StorageService {
  static const String keyActiveDraft = 'mokuply_active_draft_v1';
  static const String keyActiveDraftAssets = 'mokuply_active_draft_assets_v1';
  static const String keyCustomTemplates = 'mokuply_custom_templates_v1';

  static const StorageRepository _defaultRepository = PlatformStorageRepository();

  /// Save current active Project Screens to local storage
  static Future<void> saveActiveDraft(List<MockupScreen> screens) =>
      _defaultRepository.saveActiveDraft(screens);

  /// Load current active Project Screens from local storage
  static Future<List<MockupScreen>?> loadActiveDraft() =>
      _defaultRepository.loadActiveDraft();

  /// Clear active draft
  static Future<void> clearActiveDraft() =>
      _defaultRepository.clearActiveDraft();

  /// Save user custom templates to local storage
  static Future<void> saveCustomTemplates(List<ProjectTemplate> templates) =>
      _defaultRepository.saveCustomTemplates(templates);

  /// Keeps [template] with its images (App Screenshots, Backdrops, image
  /// layers) in the browser's binary storage, as a template zip.
  /// [saveCustomTemplates] keeps only the text, which fits in localStorage.
  static Future<void> saveTemplateImages(ProjectTemplate template) =>
      _defaultRepository.saveTemplateImages(template);

  /// The template saved by [saveTemplateImages], or null when there is none
  /// (templates saved before images were kept).
  static Future<ProjectTemplate?> loadTemplateImages(String templateId) =>
      _defaultRepository.loadTemplateImages(templateId);

  static Future<void> deleteTemplateImages(String templateId) =>
      _defaultRepository.deleteTemplateImages(templateId);

  static String _templateFileKey(String templateId) => 'template_$templateId';

  /// Load user custom templates from local storage
  static Future<List<ProjectTemplate>> loadCustomTemplates() =>
      _defaultRepository.loadCustomTemplates();

  /// Lightweight string read/write for simple preferences (e.g. Instant motion).
  static Future<String?> getString(String key) => _defaultRepository.getString(key);

  static Future<void> setString(String key, String value) =>
      _defaultRepository.setString(key, value);
}
