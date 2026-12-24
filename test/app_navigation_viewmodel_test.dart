import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/models/project_template.dart';
import 'package:mocuply/services/bridge_fetcher.dart';
import 'package:mocuply/services/draft_autosaver.dart';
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
  @override
  Future<Uint8List?> pickImageBytes() async => null;

  @override
  Future<Uint8List?> pickTemplateFileBytes() async => null;
}

class _FakeBridgeService implements BridgeService {
  final Map<String, Uint8List> responses = {};

  @override
  Future<Uint8List?> fetch(String url) async => responses[url];
}

class _NoopDownloadService implements DownloadService {
  @override
  Uint8List createZip(Map<String, Uint8List> files) => Uint8List(0);

  @override
  Future<void> download({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {}
}

void main() {
  test('AppNavigationViewModel routes Home <-> Editor and snapshots Draft without Library listening to Editor ticks',
      () async {
    final storage = _FakeStorageRepository();
    final editor = EditorViewModel(autosaver: DraftAutosaver(delay: const Duration(milliseconds: 5), storage: storage));
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(
      editor: editor,
      workspace: workspace,
      storage: storage,
      filePicker: _FakeFilePickerService(),
      bridge: _FakeBridgeService(),
      downloader: _NoopDownloadService(),
    );
    final nav = AppNavigationViewModel(
      editor: editor,
      workspace: workspace,
      library: library,
    );
    addTearDown(() {
      nav.dispose();
      library.dispose();
      workspace.dispose();
      editor.dispose();
    });

    int libraryNotifications = 0;
    library.addListener(() => libraryNotifications++);

    expect(nav.isHomeScreen, isTrue);

    nav.startNewProject();
    expect(nav.isHomeScreen, isFalse);
    expect(libraryNotifications, 0);

    // Editing Screens repeatedly must NEVER notify LibraryViewModel.
    editor.setTitleText(0, 'Edit 1');
    editor.setTitleText(0, 'Edit 2');
    editor.addScreen(sourceIndex: 0);
    editor.removeScreen(editor.screensCount - 1);
    expect(libraryNotifications, 0);

    // Leaving the editor flushes Draft to storage and notifies Library ONCE.
    await nav.goBackToHome();
    expect(nav.isHomeScreen, isTrue);
    expect(library.hasSavedDraft, isTrue);
    expect(libraryNotifications, 1);

    final persisted = await storage.loadActiveDraft();
    expect(persisted, isNotNull);
    expect(persisted!.first.titleText, 'Edit 2');

    // Resuming restores the Draft and resets workspace selection.
    workspace.selectScreen(1);
    nav.restoreSavedDraft();
    expect(nav.isHomeScreen, isFalse);
    expect(workspace.selectedIndex, 0);
    expect(editor.screenAt(0).titleText, 'Edit 2');
  });

  test('AppNavigationViewModel.initialize opens a Template fetched from BridgeService', () async {
    final storage = _FakeStorageRepository();
    final bridge = _FakeBridgeService();
    const url = 'http://127.0.0.1:4004/session.zip';
    final template = ProjectTemplate(
      id: 'bridge_1',
      title: 'Bridge Starter',
      category: 'Tools',
      description: 'Loaded from bridge',
      previewGradient: const [Colors.blue, Colors.indigo],
      platform: StoreTarget.googlePlay,
      initialScreenshots: const [MockupScreen(titleText: 'From Bridge')],
    );
    bridge.responses[url] = TemplatePackage.encode(template);

    final editor = EditorViewModel(autosaver: DraftAutosaver(storage: storage));
    final workspace = EditorWorkspaceViewModel();
    final library = LibraryViewModel(
      editor: editor,
      workspace: workspace,
      storage: storage,
      filePicker: _FakeFilePickerService(),
      bridge: bridge,
      downloader: _NoopDownloadService(),
    );
    final nav = AppNavigationViewModel(
      editor: editor,
      workspace: workspace,
      library: library,
    );
    addTearDown(() {
      nav.dispose();
      library.dispose();
      workspace.dispose();
      editor.dispose();
    });

    await nav.initialize(bridgeUrl: url);

    expect(nav.isHomeScreen, isFalse);
    expect(editor.screenAt(0).titleText, 'From Bridge');
    expect(workspace.activeStore, StoreTarget.googlePlay);
  });
}
