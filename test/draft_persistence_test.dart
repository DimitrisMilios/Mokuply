import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/canvas_image_item.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/draft_autosaver.dart';
import 'package:mocuply/services/storage_service.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';

class _FakeStorageRepository implements StorageRepository {
  final Map<String, String> strings = {};
  final Map<String, Uint8List> bytes = {};
  final List<String> ops = [];
  bool throwOnSetBytes = false;
  bool throwOnRemoveBytes = false;

  @override
  Future<String?> getString(String key) async => strings[key];

  @override
  Future<void> setString(String key, String value) async {
    ops.add('setString:$key');
    strings[key] = value;
  }

  @override
  Future<void> removeString(String key) async {
    ops.add('removeString:$key');
    strings.remove(key);
  }

  @override
  Future<Uint8List?> getBytes(String key) async => bytes[key];

  @override
  Future<void> setBytes(String key, Uint8List value) async {
    ops.add('setBytes:$key');
    if (throwOnSetBytes) throw StateError('IndexedDB quota exceeded');
    bytes[key] = value;
  }

  @override
  Future<void> removeBytes(String key) async {
    ops.add('removeBytes:$key');
    if (throwOnRemoveBytes) throw StateError('IndexedDB delete failed');
    bytes.remove(key);
  }
}

void main() {
  final iosPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
  final androidJpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 5, 6, 7, 8]);
  final backdropPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 9, 10, 11]);
  final layerPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 12, 13, 14]);

  List<MockupScreen> sampleScreens() => [
        MockupScreen(
          name: 'Hero',
          titleText: 'Save Every Pixel',
          subtitleText: 'Even after reload',
          platform: StoreTarget.appStore,
          customBackgroundImageBytes: backdropPng,
          devices: [
            CanvasDeviceItem(
              id: 'dev_1',
              iosScreenshotBytes: iosPng,
              androidScreenshotBytes: androidJpg,
            ),
          ],
          customImageItems: [
            CanvasImageItem(id: 'img_1', imageBytes: layerPng, opacity: 0.75),
          ],
        ),
      ];

  test('saveActiveDraft persists App Screenshots, Backdrop image, and layers in binary store', () async {
    final repo = _FakeStorageRepository();
    await repo.saveActiveDraft(sampleScreens());

    // Text store stays JSON-only (no embedded image payloads).
    final jsonText = repo.strings[StorageService.keyActiveDraft];
    expect(jsonText, isNotNull);
    expect(jsonText, isNot(contains('iosScreenshot')));
    expect(jsonText, isNot(contains('customBackgroundImage')));
    expect(repo.bytes, isNotEmpty);

    // Reload through a fresh repository reading the same underlying maps.
    final reloaded = await repo.loadActiveDraft();
    expect(reloaded, isNotNull);
    final screen = reloaded!.single;
    expect(screen.name, 'Hero');
    expect(screen.titleText, 'Save Every Pixel');
    expect(screen.customBackgroundImageBytes, equals(backdropPng));
    expect(screen.devices.single.iosScreenshotBytes, equals(iosPng));
    expect(screen.devices.single.androidScreenshotBytes, equals(androidJpg));
    expect(screen.customImageItems.single.imageBytes, equals(layerPng));
    expect(screen.customImageItems.single.opacity, 0.75);
  });

  test('loadActiveDraft stays backward-compatible with legacy JSON-only drafts', () async {
    final repo = _FakeStorageRepository();
    final legacy = sampleScreens();
    repo.strings[StorageService.keyActiveDraft] = jsonEncode(legacy.map((s) => s.toJson()).toList());

    final loaded = await repo.loadActiveDraft();
    expect(loaded, isNotNull);
    expect(loaded!.single.titleText, 'Save Every Pixel');
    expect(loaded.single.customBackgroundImageBytes, isNull);
    expect(loaded.single.devices.single.iosScreenshotBytes, isNull);
  });

  test('clearActiveDraft removes both text JSON and binary image bundle', () async {
    final repo = _FakeStorageRepository();
    await repo.saveActiveDraft(sampleScreens());
    expect(repo.strings, isNotEmpty);
    expect(repo.bytes, isNotEmpty);

    await repo.clearActiveDraft();
    expect(repo.strings, isEmpty);
    expect(repo.bytes, isEmpty);
    expect(await repo.loadActiveDraft(), isNull);
  });

  test('DraftAutosaver persists images via injected StorageRepository', () async {
    final repo = _FakeStorageRepository();
    final autosaver = DraftAutosaver(
      delay: const Duration(milliseconds: 5),
      storage: repo,
    );
    addTearDown(autosaver.dispose);

    autosaver.schedule(sampleScreens);
    await autosaver.flush();

    final loaded = await repo.loadActiveDraft();
    expect(loaded, isNotNull);
    expect(loaded!.single.customBackgroundImageBytes, equals(backdropPng));
    expect(loaded.single.devices.single.iosScreenshotBytes, equals(iosPng));
  });

  test('EditorViewModel triggers DraftAutosaver on edits and resetToDefaults', () async {
    final repo = _FakeStorageRepository();
    final autosaver = DraftAutosaver(
      delay: const Duration(milliseconds: 10),
      storage: repo,
    );
    final vm = EditorViewModel(autosaver: autosaver);
    addTearDown(vm.dispose);

    vm.setTitleText(0, 'Autosaved Title');
    await autosaver.flush();
    var loaded = await repo.loadActiveDraft();
    expect(loaded, isNotNull);
    expect(loaded!.first.titleText, 'Autosaved Title');

    vm.resetToDefaults();
    await autosaver.flush();
    loaded = await repo.loadActiveDraft();
    expect(loaded, isNotNull);
    expect(loaded!.first.platform, StoreTarget.appStore);
    expect(loaded.first.titleText, isNotEmpty);
  });

  test('saveActiveDraft does not overwrite metadata when binary asset write fails', () async {
    final repo = _FakeStorageRepository();
    await repo.saveActiveDraft(sampleScreens());
    final originalJson = repo.strings[StorageService.keyActiveDraft];
    final originalBytes = repo.bytes[StorageService.keyActiveDraftAssets];
    repo.ops.clear();
    repo.throwOnSetBytes = true;

    final updatedScreens = [
      MockupScreen(
        name: 'Updated',
        titleText: 'New Title That Must Not Leak',
        platform: StoreTarget.appStore,
        devices: [CanvasDeviceItem(id: 'dev_2', iosScreenshotBytes: androidJpg)],
      ),
    ];
    await repo.saveActiveDraft(updatedScreens);

    expect(repo.strings[StorageService.keyActiveDraft], equals(originalJson));
    expect(repo.bytes[StorageService.keyActiveDraftAssets], equals(originalBytes));
    expect(repo.ops, equals(['setBytes:${StorageService.keyActiveDraftAssets}']));

    final reloaded = await repo.loadActiveDraft();
    expect(reloaded, isNotNull);
    expect(reloaded!.single.titleText, 'Save Every Pixel');
    expect(reloaded.single.devices.single.iosScreenshotBytes, equals(iosPng));
  });

  test('saveActiveDraft removes stale binary assets when draft has no images', () async {
    final repo = _FakeStorageRepository();
    await repo.saveActiveDraft(sampleScreens());
    expect(repo.bytes.containsKey(StorageService.keyActiveDraftAssets), isTrue);
    repo.ops.clear();

    const textOnlyScreens = [
      MockupScreen(
        name: 'Text Only',
        titleText: 'No Images Here',
        subtitleText: 'Clean draft',
        platform: StoreTarget.appStore,
      ),
    ];
    await repo.saveActiveDraft(textOnlyScreens);

    expect(repo.bytes.containsKey(StorageService.keyActiveDraftAssets), isFalse);
    expect(
      repo.ops,
      equals([
        'removeBytes:${StorageService.keyActiveDraftAssets}',
        'setString:${StorageService.keyActiveDraft}',
      ]),
    );

    final reloaded = await repo.loadActiveDraft();
    expect(reloaded, isNotNull);
    expect(reloaded!.single.titleText, 'No Images Here');
    expect(reloaded.single.customBackgroundImageBytes, isNull);
    expect(reloaded.single.customImageItems, isEmpty);
  });
}
