import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/models/project_template.dart';
import 'package:mocuply/services/bridge_fetcher.dart';
import 'package:mocuply/services/export_service.dart';
import 'package:mocuply/services/file_service.dart';
import 'package:mocuply/services/storage_service.dart';
import 'package:mocuply/services/template_package.dart';
import 'package:mocuply/viewmodels/app_navigation_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/viewmodels/library_viewmodel.dart';

class _FakeStorageRepository implements StorageRepository {
  final Map<String, String> strings = {};
  final Map<String, Uint8List> bytes = {};

  @override
  Future<String?> getString(String key) async => strings[key];

  @override
  Future<void> setString(String key, String value) async => strings[key] = value;

  @override
  Future<void> removeString(String key) async => strings.remove(key);

  @override
  Future<Uint8List?> getBytes(String key) async => bytes[key];

  @override
  Future<void> setBytes(String key, Uint8List value) async => bytes[key] = value;

  @override
  Future<void> removeBytes(String key) async => bytes.remove(key);
}

class _FakeFilePickerService implements FilePickerService {
  Uint8List? nextTemplateBytes;

  @override
  Future<Uint8List?> pickImageBytes() async => null;

  @override
  Future<Uint8List?> pickTemplateFileBytes() async => nextTemplateBytes;
}

class _FakeBridgeService implements BridgeService {
  final Map<String, Uint8List> responses = {};
  final List<String> fetchedUrls = [];

  @override
  Future<Uint8List?> fetch(String url) async {
    fetchedUrls.add(url);
    return responses[url];
  }
}

class _FakeDownloadService implements DownloadService {
  final List<({Uint8List bytes, String filename, String mimeType})> downloads = [];

  @override
  Uint8List createZip(Map<String, Uint8List> files) => Uint8List(0);

  @override
  Future<void> download({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    downloads.add((bytes: bytes, filename: filename, mimeType: mimeType));
  }
}

void main() {
  final samplePng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);

  ProjectTemplate makeTemplate({String id = 'tpl_1', String title = 'Bridge Template'}) => ProjectTemplate(
        id: id,
        title: title,
        category: 'Productivity',
        description: 'Fetched over bridge',
        previewGradient: const [Colors.blue, Colors.indigo],
        platform: StoreTarget.appStore,
        initialScreenshots: [
          MockupScreen(
            titleText: 'Hello Bridge',
            devices: [CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: samplePng)],
          ),
        ],
      );

  test('save, reload, and delete custom Templates use injected StorageRepository', () async {
    final storage = _FakeStorageRepository();
    final editor = EditorViewModel()..openProject(makeTemplate().initialScreenshots);
    final library = LibraryViewModel(
      editor: editor,
      storage: storage,
      filePicker: _FakeFilePickerService(),
      bridge: _FakeBridgeService(),
      downloader: _FakeDownloadService(),
    );

    await library.saveCurrentAsTemplate(
      title: 'Saved One',
      category: 'Tools',
      description: 'My description',
    );
    expect(storage.strings[StorageService.keyCustomTemplates], isNotNull);
    expect(storage.bytes, isNotEmpty);

    final reloaded = LibraryViewModel(
      editor: EditorViewModel(),
      storage: storage,
      filePicker: _FakeFilePickerService(),
      bridge: _FakeBridgeService(),
      downloader: _FakeDownloadService(),
    );
    await reloaded.load();

    final saved = reloaded.templates.firstWhere(reloaded.isCustomTemplate);
    expect(saved.title, 'Saved One');
    expect(saved.initialScreenshots.single.devices.single.iosScreenshotBytes, equals(samplePng));

    await reloaded.deleteCustomTemplate(saved);
    expect(storage.bytes, isEmpty);
  });

  test('load restores active Draft with images and discardSavedDraft clears both stores', () async {
    final storage = _FakeStorageRepository();
    final backdrop = Uint8List.fromList([0xFF, 0xD8, 0xFF, 7, 8, 9]);
    await storage.saveActiveDraft([
      MockupScreen(
        titleText: 'Draft Title',
        customBackgroundImageBytes: backdrop,
        devices: [CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: samplePng)],
      ),
    ]);

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(
      editor: editor,
      workspace: workspace,
      storage: storage,
      filePicker: _FakeFilePickerService(),
      bridge: _FakeBridgeService(),
      downloader: _FakeDownloadService(),
    );
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace, library: library);
    await library.load();

    expect(library.hasSavedDraft, isTrue);
    nav.restoreSavedDraft();
    expect(nav.isHomeScreen, isFalse);
    expect(editor.screenAt(0).titleText, 'Draft Title');
    expect(editor.screenAt(0).customBackgroundImageBytes, equals(backdrop));
    expect(editor.screenAt(0).devices.single.iosScreenshotBytes, equals(samplePng));

    library.discardSavedDraft();
    expect(library.hasSavedDraft, isFalse);
    // Allow async clear to complete.
    await Future<void>.delayed(Duration.zero);
    expect(storage.strings[StorageService.keyActiveDraft], isNull);
    expect(storage.bytes[StorageService.keyActiveDraftAssets], isNull);
  });

  test('load imports and opens a Template from injected BridgeService', () async {
    final bridge = _FakeBridgeService();
    const url = 'http://127.0.0.1:4004/session.zip';
    bridge.responses[url] = TemplatePackage.encode(makeTemplate());

    final editor = EditorViewModel();
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(
      editor: editor,
      workspace: workspace,
      storage: _FakeStorageRepository(),
      filePicker: _FakeFilePickerService(),
      bridge: bridge,
      downloader: _FakeDownloadService(),
    );
    final nav = AppNavigationViewModel(editor: editor, workspace: workspace, library: library);

    await nav.initialize(bridgeUrl: url);

    expect(bridge.fetchedUrls, equals([url]));
    expect(nav.isHomeScreen, isFalse);
    expect(editor.screenAt(0).titleText, 'Hello Bridge');
    expect(editor.screenAt(0).devices.single.iosScreenshotBytes, equals(samplePng));
  });

  test('importTemplateFile and exportTemplateFile use injected FilePickerService and DownloadService', () async {
    final storage = _FakeStorageRepository();
    final picker = _FakeFilePickerService()..nextTemplateBytes = TemplatePackage.encode(makeTemplate(title: 'Imported'));
    final downloader = _FakeDownloadService();
    final editor = EditorViewModel();
    final library = LibraryViewModel(
      editor: editor,
      storage: storage,
      filePicker: picker,
      bridge: _FakeBridgeService(),
      downloader: downloader,
    );

    final imported = await library.importTemplateFile();
    expect(imported?.title, 'Imported');
    expect(library.templates.any((t) => t.title == 'Imported'), isTrue);

    await library.exportTemplateFile(
      title: 'My Pack',
      category: 'Finance',
      description: 'Exported via fake downloader',
    );
    expect(downloader.downloads, hasLength(1));
    expect(downloader.downloads.single.filename, 'my_pack.zip');
    expect(downloader.downloads.single.mimeType, 'application/zip');
    final decoded = TemplatePackage.decode(downloader.downloads.single.bytes);
    expect(decoded.title, 'My Pack');
  });

  test('generateTemplateSnippet applies default fallbacks when fields are blank', () {
    final editor = EditorViewModel();
    final library = LibraryViewModel(
      editor: editor,
      storage: _FakeStorageRepository(),
      filePicker: _FakeFilePickerService(),
      bridge: _FakeBridgeService(),
      downloader: _FakeDownloadService(),
    );

    final snippet = library.generateTemplateSnippet(
      title: '   ',
      category: '',
      description: ' ',
    );

    expect(snippet, contains("title: 'Custom Template'"));
    expect(snippet, contains("category: 'Custom'"));
    expect(snippet, contains("description: 'User-created template'"));
    expect(snippet, contains('ProjectTemplate customTemplate()'));
  });
}
