import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/canvas_image_item.dart';
import 'package:mocuply/models/canvas_text_item.dart';
import 'package:mocuply/models/element_kind.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/file_service.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';

class _FakeFilePickerService implements FilePickerService {
  Uint8List? nextImageBytes;
  int imagePickCalls = 0;

  @override
  Future<Uint8List?> pickImageBytes() async {
    imagePickCalls++;
    return nextImageBytes;
  }

  @override
  Future<Uint8List?> pickTemplateFileBytes() async => null;
}

void main() {
  group('EditorViewModel per-Screen isolation & DI', () {
    test('editing Screen 0 notifies only Screen 0 listenable and not Screen 1 or structure listeners', () {
      final vm = EditorViewModel();
      addTearDown(vm.dispose);
      vm.openProject(const [
        MockupScreen(name: 'First', titleText: 'One'),
        MockupScreen(name: 'Second', titleText: 'Two'),
      ]);

      int screen0Calls = 0;
      int screen1Calls = 0;
      int structureCalls = 0;
      vm.screenListenable(0).addListener(() => screen0Calls++);
      vm.screenListenable(1).addListener(() => screen1Calls++);
      vm.addListener(() => structureCalls++);

      vm.setTitleText(0, 'Updated One');

      expect(screen0Calls, 1);
      expect(screen1Calls, 0);
      expect(structureCalls, 0);
      expect(vm.screenAt(0).titleText, 'Updated One');
      expect(vm.screenAt(1).titleText, 'Two');
    });

    test('structural screen changes notify structure listeners', () {
      final vm = EditorViewModel();
      addTearDown(vm.dispose);
      int structureCalls = 0;
      vm.addListener(() => structureCalls++);

      final addedIdx = vm.addScreenshot(sourceIndex: 0);
      expect(addedIdx, vm.screenshotsCount - 1);
      expect(structureCalls, 1);

      final beforeRemove = vm.screenshotsCount;
      vm.removeScreenshot(addedIdx);
      expect(vm.screenshotsCount, beforeRemove - 1);
      expect(structureCalls, 2);

      vm.duplicateScreenshot(0);
      expect(structureCalls, 3);

      vm.moveScreenshot(1, 0);
      expect(structureCalls, 4);
    });

    test('pickDeviceScreenshot, pickAndAddCustomImageItem, and pickCustomBackgroundImage use injected FilePickerService',
        () async {
      final picker = _FakeFilePickerService();
      final vm = EditorViewModel(filePicker: picker);
      addTearDown(vm.dispose);

      final shot = Uint8List.fromList([1, 2, 3]);
      final img = Uint8List.fromList([4, 5, 6]);
      final bg = Uint8List.fromList([7, 8, 9]);

      final devId = vm.screenAt(0).effectiveDevices.first.id;

      picker.nextImageBytes = shot;
      await vm.pickDeviceScreenshot(0, devId, StoreTarget.appStore);
      expect(vm.deviceById(0, devId)?.iosScreenshotBytes, equals(shot));

      picker.nextImageBytes = img;
      final imgId = await vm.pickAndAddCustomImageItem(0);
      expect(imgId, isNotNull);
      expect(vm.imageById(0, imgId!)?.imageBytes, equals(img));

      picker.nextImageBytes = bg;
      await vm.pickCustomBackgroundImage(0);
      expect(vm.screenAt(0).customBackgroundImageBytes, equals(bg));

      expect(picker.imagePickCalls, 3);
    });
  });

  group('EditorWorkspaceViewModel', () {
    test('defaults to single active Store row (showBothStores == false)', () {
      final ws = EditorWorkspaceViewModel();
      addTearDown(ws.dispose);

      expect(ws.showBothStores, isFalse);
      expect(ws.activeStore, StoreTarget.appStore);
      expect(ws.visibleStores, [StoreTarget.appStore]);
      expect(ws.previewing, isFalse);
      expect(ws.inspectorCollapsed, isFalse);
      expect(ws.layersOpen, isTrue);
      expect(ws.screenSection, ScreenInspectorSection.layout);
    });

    test('switching activeStore emits 0 mutations and 0 notifications on EditorViewModel', () {
      final editor = EditorViewModel();
      final ws = EditorWorkspaceViewModel();
      addTearDown(() {
        editor.dispose();
        ws.dispose();
      });

      final initialScreens = List<MockupScreen>.of(editor.screenshots);
      int screen0Calls = 0;
      int screen1Calls = 0;
      int structureCalls = 0;
      editor.screenListenable(0).addListener(() => screen0Calls++);
      if (editor.screenshotsCount > 1) {
        editor.screenListenable(1).addListener(() => screen1Calls++);
      }
      editor.addListener(() => structureCalls++);

      ws.setActiveStore(StoreTarget.googlePlay);

      expect(ws.activeStore, StoreTarget.googlePlay);
      expect(ws.visibleStores, [StoreTarget.googlePlay]);
      expect(screen0Calls, 0);
      expect(screen1Calls, 0);
      expect(structureCalls, 0);
      for (int i = 0; i < initialScreens.length; i++) {
        expect(identical(editor.screenAt(i), initialScreens[i]), isTrue);
      }
    });

    test('activateScreenElement updates screen, store, and element atomically with exactly 1 notification', () {
      final ws = EditorWorkspaceViewModel();
      addTearDown(ws.dispose);

      int notifications = 0;
      ws.addListener(() => notifications++);

      ws.activateScreenElement(2, StoreTarget.googlePlay, 'dev_abc');

      expect(notifications, 1);
      expect(ws.selectedIndex, 2);
      expect(ws.activeStore, StoreTarget.googlePlay);
      expect(ws.selectedElementId, 'dev_abc');
      expect(ws.selectedDeviceId, 'dev_abc');

      // Calling again with identical values emits 0 notifications.
      ws.activateScreenElement(2, StoreTarget.googlePlay, 'dev_abc');
      expect(notifications, 1);
    });

    test('event-based text-focus signal is isolated per instance and consumable once', () {
      final wsA = EditorWorkspaceViewModel();
      final wsB = EditorWorkspaceViewModel();
      addTearDown(() {
        wsA.dispose();
        wsB.dispose();
      });

      int aEvents = 0;
      int bEvents = 0;
      int wsANotifications = 0;
      wsA.addListener(() => wsANotifications++);
      wsA.textFocusListenable.addListener(() => aEvents++);
      wsB.textFocusListenable.addListener(() => bEvents++);

      wsA.requestTextFocus();

      expect(aEvents, 1);
      expect(bEvents, 0);
      expect(wsANotifications, 0);
      expect(wsA.consumeTextFocus(), isTrue);
      expect(wsA.consumeTextFocus(), isFalse);
      expect(wsB.consumeTextFocus(), isFalse);
    });

    test('projects Layer entries and element-vs-screen duplicate target', () {
      final ws = EditorWorkspaceViewModel();
      addTearDown(ws.dispose);

      final screen = MockupScreen(
        titleText: 'Hello',
        subtitleText: '',
        devices: [
          CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: Uint8List.fromList([1])),
        ],
        customImageItems: [
          CanvasImageItem(id: 'img_1', imageBytes: Uint8List.fromList([2]), scale: 1.2, rotation: 15),
        ],
        customTextItems: const [
          CanvasTextItem(id: 'txt_1', text: 'Badge'),
        ],
      );

      final layers = ws.layerSpecsFor(screen, store: StoreTarget.appStore);
      expect(layers.map((l) => l.id), [ElementKind.titleId, ElementKind.subtitleId, 'dev_1', 'img_1', 'txt_1']);
      expect(layers[0].detail, 'Hello');
      expect(layers[0].muted, isFalse);
      expect(layers[1].detail, 'Empty');
      expect(layers[1].muted, isTrue);
      expect(layers[1].canDelete, isFalse);
      expect(layers[2].detail, 'iPhone 16 Pro Max');
      expect(layers[2].canDelete, isFalse);
      expect(layers[3].detail, '120% · 15°');
      expect(layers[3].thumbnail, isNotNull);
      expect(layers[4].detail, 'Badge');

      ws.selectElement(null);
      expect(ws.duplicateTarget, DuplicateTarget.screen);
      ws.selectElement(ElementKind.titleId);
      expect(ws.duplicateTarget, DuplicateTarget.screen);
      ws.selectElement('dev_1');
      expect(ws.duplicateTarget, DuplicateTarget.element);
      ws.selectElement('img_1');
      expect(ws.duplicateTarget, DuplicateTarget.element);
      ws.selectElement('txt_1');
      expect(ws.duplicateTarget, DuplicateTarget.element);
    });
  });
}
