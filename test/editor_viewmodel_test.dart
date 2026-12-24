import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/core/layout/canvas_geometry.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/template_data.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/editor/editor_workspace_viewmodel.dart';
import 'package:mocuply/widgets/canvas/device_frame/device_frame_widget.dart';

void main() {
  _canvasUxTests();
  group('EditorViewModel elements', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('initial state contains at least one device frame', () {
      final screen = vm.screenAt(ws.selectedIndex);
      expect(screen.effectiveDevices.length, greaterThanOrEqualTo(1));
      expect(screen.customImageItems.isEmpty, isTrue);
      expect(ws.resolveSelectedDevice(screen), isNotNull);
    });

    test('addDeviceFrame adds a frame with the given style', () {
      final before = vm.screenAt(0).effectiveDevices.length;
      final id = vm.addDeviceFrame(0, DeviceFrameStyle.minimalOutline);
      ws.selectElementOn(0, id);
      final screen = vm.screenAt(0);
      expect(screen.effectiveDevices.length, equals(before + 1));
      expect(ws.resolveSelectedDevice(screen)?.frameStyle, equals(DeviceFrameStyle.minimalOutline));
      expect(ws.selectedDeviceId, startsWith('dev_'));
    });

    test('removeDeviceFrame removes the targeted frame but keeps at least one', () {
      final before = vm.screenAt(0).effectiveDevices.length;
      final addedId = vm.addDeviceFrame(0);
      ws.selectElementOn(0, addedId);
      final afterRemove = vm.removeDeviceFrame(0, addedId);
      ws.onDeviceRemoved(addedId, afterRemove);
      expect(vm.screenAt(0).effectiveDevices.length, equals(before));
      expect(vm.screenAt(0).effectiveDevices.any((d) => d.id == addedId), isFalse);

      while (vm.screenAt(0).effectiveDevices.length > 1) {
        vm.removeDeviceFrame(0, vm.screenAt(0).effectiveDevices.last.id);
      }
      vm.removeDeviceFrame(0, vm.screenAt(0).effectiveDevices.first.id);
      expect(vm.screenAt(0).effectiveDevices.length, equals(1));
    });

    test('setDeviceFrameScale updates the selected device', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      vm.setDeviceFrameScale(0, devId, 0.95);
      expect(vm.deviceById(0, devId)?.scale, equals(0.95));
    });

    test('addCustomImageItem adds an image that can be selected', () {
      final dummyBytes = Uint8List.fromList([0, 1, 2, 3]);
      final id = vm.addCustomImageItem(0, dummyBytes);
      ws.selectElementOn(0, id);

      final screen = vm.screenAt(0);
      expect(screen.customImageItems.length, equals(1));
      expect(ws.resolveSelectedImage(screen)?.imageBytes, equals(dummyBytes));
      expect(ws.selectedImageId, startsWith('img_'));
    });

    test('custom image scale and rotation update the selected image', () {
      final imgId = vm.addCustomImageItem(0, Uint8List.fromList([0, 1, 2, 3]));
      ws.selectElementOn(0, imgId);

      vm.setCustomImageScale(0, imgId, 1.5);
      vm.setCustomImageRotation(0, imgId, 45.0);

      expect(vm.imageById(0, imgId)?.scale, equals(1.5));
      expect(vm.imageById(0, imgId)?.rotation, equals(45.0));
    });

    test('removeCustomImageItem deletes the target image', () {
      final imgId = vm.addCustomImageItem(0, Uint8List.fromList([0, 1, 2, 3]));
      ws.selectElementOn(0, imgId);
      final updated = vm.removeCustomImageItem(0, imgId);
      ws.onImageRemoved(imgId, updated);
      expect(vm.screenAt(0).customImageItems.isEmpty, isTrue);
    });
  });

  group('Shared layout across stores', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('moving a device on one store moves it on the other store too', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;

      ws.setActiveStore(TargetPlatformType.appStore);
      vm.moveElement(0, devId, 150.0, 250.0);

      ws.setActiveStore(TargetPlatformType.googlePlay);
      expect(vm.screenAt(0).effectiveDevices.first.offsetX, equals(150.0));
      expect(vm.screenAt(0).effectiveDevices.first.offsetY, equals(250.0));

      vm.moveElement(0, devId, -80.0, 90.0);
      ws.setActiveStore(TargetPlatformType.appStore);
      expect(vm.screenAt(0).effectiveDevices.first.offsetX, equals(-80.0));
      expect(vm.screenAt(0).effectiveDevices.first.offsetY, equals(90.0));
    });

    test('moveElement positions title, subtitle, images and extra text', () {
      vm.moveElement(0, 'title', 10, 20);
      vm.moveElement(0, 'subtitle', 30, 40);
      expect(vm.screenAt(0).textOffsetX, 10);
      expect(vm.screenAt(0).textOffsetY, 20);
      expect(vm.screenAt(0).subtitleOffsetX, 30);
      expect(vm.screenAt(0).subtitleOffsetY, 40);

      final imgId = vm.addCustomImageItem(0, Uint8List.fromList([1]));
      vm.moveElement(0, imgId, 5, 6);
      expect(vm.imageById(0, imgId)!.offsetX, 5);
      expect(vm.imageById(0, imgId)!.offsetY, 6);

      final txtId = vm.addCustomTextElement(0);
      vm.moveElement(0, txtId, 7, 8);
      expect(vm.screenAt(0).customTextItems.first.offsetX, 7);
      expect(vm.screenAt(0).customTextItems.first.offsetY, 8);
    });

    test('setActiveStore only switches workspace store without mutating any MockupScreen', () {
      final before = List<TemplateData>.of(vm.screenshots);
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      expect(vm.deviceById(0, devId)?.frameStyle, equals(DeviceFrameStyle.realistic));

      ws.setActiveStore(TargetPlatformType.googlePlay);
      expect(ws.activeStore, equals(TargetPlatformType.googlePlay));
      for (int i = 0; i < before.length; i++) {
        expect(identical(vm.screenAt(i), before[i]), isTrue);
      }
      expect(vm.deviceById(0, devId)?.frameStyle, equals(DeviceFrameStyle.realistic));

      ws.setActiveStore(TargetPlatformType.appStore);
      expect(vm.deviceById(0, devId)?.frameStyle, equals(DeviceFrameStyle.realistic));
    });

    test('realistic frame resolves to the store device name', () {
      expect(DeviceFrameStyle.realistic.labelFor(TargetPlatformType.appStore), 'iPhone 16 Pro Max');
      expect(DeviceFrameStyle.realistic.labelFor(TargetPlatformType.googlePlay), 'Galaxy S26 Ultra');
      expect(DeviceFrameStyle.minimalOutline.labelFor(TargetPlatformType.googlePlay), 'Minimal Dark Frame');
    });

    test('legacy per-device frame names and labels map onto the new styles', () {
      expect(DeviceFrameStyle.fromName('iphone16ProMax'), DeviceFrameStyle.realistic);
      expect(DeviceFrameStyle.fromName('samsungS26Ultra'), DeviceFrameStyle.realistic);
      expect(DeviceFrameStyle.fromName('iPhone 16 Pro Max'), DeviceFrameStyle.realistic);
      expect(DeviceFrameStyle.fromName('Samsung S26 Ultra'), DeviceFrameStyle.realistic);
      expect(DeviceFrameStyle.fromName('minimalOutline'), DeviceFrameStyle.minimalOutline);
      expect(DeviceFrameStyle.fromName('Minimal Dark Frame'), DeviceFrameStyle.minimalOutline);
      expect(DeviceFrameStyle.fromName('none'), DeviceFrameStyle.none);
      expect(DeviceFrameStyle.fromName('Raw Screenshot'), DeviceFrameStyle.none);
      expect(DeviceFrameStyle.fromName(null), DeviceFrameStyle.realistic);
    });

    test('frame style serializes as the enum identifier, not the display label', () {
      for (final style in DeviceFrameStyle.values) {
        expect(DeviceFrameStyle.fromName(style.name), style);
      }
      expect(DeviceFrameStyle.none.name, 'none');
    });
  });

  group('Inspector selection', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('selecting newly added elements tracks their id', () {
      ws.selectElementOn(0, vm.addCustomTextElement(0));
      expect(ws.selectedElementId, startsWith('txt_'));
      ws.selectElementOn(0, vm.addDeviceFrame(0));
      expect(ws.selectedElementId, startsWith('dev_'));
      ws.selectElementOn(0, vm.addCustomImageItem(0, Uint8List.fromList([1])));
      expect(ws.selectedElementId, startsWith('img_'));
    });

    test('showScreenSection clears the selection and remembers the section', () {
      ws.selectElementOn(0, vm.addCustomTextElement(0));
      ws.showScreenSection(ScreenInspectorSection.background);
      expect(ws.selectedElementId, isNull);
      expect(ws.selectedTextId, isNull);
      expect(ws.screenSection, ScreenInspectorSection.background);
    });

    test('headline and subtitle are selectable by id', () {
      ws.selectElement('title');
      expect(ws.selectedElementId, 'title');
      ws.selectElement('subtitle');
      expect(ws.selectedElementId, 'subtitle');
      ws.selectElement(null);
      expect(ws.selectedElementId, isNull);
    });
  });

  group('Per-store screenshots', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('each frame keeps an iPhone and an Android screenshot with fallback', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      final ios = Uint8List.fromList([1, 1, 1]);
      final android = Uint8List.fromList([2, 2, 2]);

      vm.setDeviceScreenshot(0, devId, TargetPlatformType.appStore, ios);
      var dev = vm.deviceById(0, devId)!;
      expect(dev.screenshotFor(TargetPlatformType.appStore), same(ios));
      expect(dev.screenshotFor(TargetPlatformType.googlePlay), same(ios), reason: 'falls back to iPhone image');
      expect(dev.hasOwnScreenshotFor(TargetPlatformType.googlePlay), isFalse);

      vm.setDeviceScreenshot(0, devId, TargetPlatformType.googlePlay, android);
      dev = vm.deviceById(0, devId)!;
      expect(dev.screenshotFor(TargetPlatformType.appStore), same(ios));
      expect(dev.screenshotFor(TargetPlatformType.googlePlay), same(android));

      vm.setDeviceScreenshot(0, devId, TargetPlatformType.appStore, null);
      dev = vm.deviceById(0, devId)!;
      expect(dev.screenshotFor(TargetPlatformType.appStore), same(android), reason: 'falls back to Android image');
    });
  });

  group('CanvasGeometry', () {
    test('Apple export renders the design 1:1', () {
      final g = CanvasGeometry(TargetPlatformType.appStore.targetSize);
      expect(g.scale, closeTo(1.0, 1e-9));
      expect(g.textScale, closeTo(DesignSpace.textScale, 1e-9));
      expect(g.elementCenter(anchorFraction: 0.5, offsetX: 0, offsetY: 0), const Offset(660, 1434));
    });

    test('Google Play shares the Apple canvas, so it also renders 1:1', () {
      final g = CanvasGeometry(TargetPlatformType.googlePlay.targetSize);
      expect(TargetPlatformType.googlePlay.targetSize, TargetPlatformType.appStore.targetSize);
      expect(g.scale, closeTo(1.0, 1e-9));
      expect(g.elementCenter(anchorFraction: 0.5, offsetX: 0, offsetY: 0), const Offset(660, 1434));
    });

    test('a smaller canvas still fits the whole design and centres it', () {
      final g = CanvasGeometry(const Size(1440, 2560));
      expect(g.scale, closeTo(2560 / 2868, 1e-9));
      expect(g.designAreaSize.height, closeTo(2560, 1e-6));
      expect(g.designAreaSize.width, lessThan(1440));
      expect(g.elementCenter(anchorFraction: 0.5, offsetX: 0, offsetY: 0), const Offset(720, 1280));
    });

    test('font sizes are export pixels', () {
      final g = CanvasGeometry(TargetPlatformType.appStore.targetSize);
      expect(g.textScale, closeTo(1.0, 1e-9));
    });

    test('preview cards of equal height show both stores at the same scale', () {
      const height = 620.0;
      final apple = CanvasGeometry(Size(height * TargetPlatformType.appStore.aspectRatio, height));
      final google = CanvasGeometry(Size(height * TargetPlatformType.googlePlay.aspectRatio, height));
      expect(apple.scale, closeTo(google.scale, 1e-9));
    });

    test('an element keeps the same relative position on canvases of different size', () {
      final apple = CanvasGeometry(TargetPlatformType.appStore.targetSize);
      final google = CanvasGeometry(const Size(1440, 2560));

      final a = apple.elementCenter(anchorFraction: 0.62, offsetX: 120, offsetY: -60);
      final b = google.elementCenter(anchorFraction: 0.62, offsetX: 120, offsetY: -60);

      // Same displacement from the centre, scaled by the store's uniform factor.
      final aFromCenter = a - apple.canvasCenter;
      final bFromCenter = b - google.canvasCenter;
      expect(bFromCenter.dx / aFromCenter.dx, closeTo(google.scale / apple.scale, 1e-9));
      expect(bFromCenter.dy / aFromCenter.dy, closeTo(google.scale / apple.scale, 1e-9));
    });

    test('drag deltas round-trip through offset units', () {
      final g = CanvasGeometry(const Size(285.3, 620));
      const dragged = Offset(12.5, -7.25);
      final units = g.deltaToOffsetUnits(dragged);
      final moved = g.elementCenter(anchorFraction: 0.5, offsetX: units.dx, offsetY: units.dy) -
          g.elementCenter(anchorFraction: 0.5, offsetX: 0, offsetY: 0);
      expect(moved.dx, closeTo(dragged.dx, 1e-9));
      expect(moved.dy, closeTo(dragged.dy, 1e-9));
    });
  });

  group('Device frame footprint', () {
    test('outer frame size depends only on scale, never on the store', () {
      final apple = CanvasGeometry(TargetPlatformType.appStore.targetSize);
      final google = CanvasGeometry(const Size(1440, 2560));
      expect(DeviceFrameWidget.outerWidthFor(apple.scale), closeTo(1320 * 0.72 + 20, 1e-9));
      expect(
        DeviceFrameWidget.outerWidthFor(google.scale) / DeviceFrameWidget.outerWidthFor(apple.scale),
        closeTo(google.scale, 1e-9),
      );
      expect(DeviceFrameWidget.bodyHeightFor(1.0) / DeviceFrameWidget.bodyWidthFor(1.0), closeTo(19.5 / 9, 1e-9));
    });
  });

  group('Serialization', () {
    test('legacy drafts with per-store offsets and device names still load', () {
      final legacy = <String, dynamic>{
        'platform': 'googlePlay',
        'frameStyle': 'samsungS26Ultra',
        'textOffsetX': -140.0,
        'textOffsetY': -60.0,
        'appStoreTextOffsetX': -140.0,
        'googlePlayTextOffsetX': -999.0,
        'devices': [
          {
            'id': 'dev_1',
            'frameStyle': 'iphone16ProMax',
            'scale': 0.92,
            'offsetX': -120.0,
            'offsetY': 280.0,
            'rotation': -22.0,
            'hasShadow': true,
            'appStoreOffsetX': -120.0,
            'googlePlayOffsetX': 50.0,
          }
        ],
      };

      final data = TemplateData.fromJson(legacy);
      expect(data.platform, TargetPlatformType.googlePlay);
      expect(data.frameStyle, DeviceFrameStyle.realistic);
      expect(data.textOffsetX, -140.0);
      expect(data.devices.single.frameStyle, DeviceFrameStyle.realistic);
      expect(data.devices.single.offsetX, -120.0);
      expect(data.devices.single.rotation, -22.0);
    });

    test('legacy drafts without a font unit are converted to export pixels', () {
      final legacy = TemplateData.fromJson({
        'titleSize': 70.0,
        'subtitleSize': 32.0,
        'customTextItems': [
          {'id': 'txt_1', 'text': 'Hi', 'fontSize': 28.0},
        ],
      });
      expect(legacy.titleSize, closeTo(70.0 * DesignSpace.legacyTextScale, 1e-9));
      expect(legacy.subtitleSize, closeTo(32.0 * DesignSpace.legacyTextScale, 1e-9));
      expect(legacy.customTextItems.single.fontSize, closeTo(28.0 * DesignSpace.legacyTextScale, 1e-9));
    });

    test('current drafts keep font sizes as written', () {
      const data = TemplateData(titleSize: 120.0, subtitleSize: 48.0);
      final reloaded = TemplateData.fromJson(data.toJson());
      expect(reloaded.titleSize, 120.0);
      expect(reloaded.subtitleSize, 48.0);
    });

    test('device items round-trip through JSON', () {
      const item = CanvasDeviceItem(
        id: 'dev_x',
        frameStyle: DeviceFrameStyle.none,
        scale: 1.1,
        offsetX: 3,
        offsetY: 4,
        rotation: 5,
        hasShadow: false,
      );
      expect(CanvasDeviceItem.fromJson(item.toJson()), equals(item));
    });
  });
}

void _canvasUxTests() {
  group('Canvas UX: screens strip', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('only the active store row is shown by default and can expand to both', () {
      expect(ws.showBothStores, isFalse);
      expect(ws.visibleStores, [TargetPlatformType.appStore]);
      ws.setActiveStore(TargetPlatformType.googlePlay);
      expect(ws.visibleStores, [TargetPlatformType.googlePlay]);
      ws.setShowBothStores(true);
      expect(ws.visibleStores, [TargetPlatformType.appStore, TargetPlatformType.googlePlay]);
    });

    test('screens can be named, and unnamed screens fall back to their number', () {
      expect(vm.screenNameAt(0), 'Screen 1');
      vm.setScreenName(0, '  Onboarding  ');
      expect(vm.screenNameAt(0), 'Onboarding');
      expect(vm.screenAt(0).name, 'Onboarding');
      final reloaded = TemplateData.fromJson(vm.screenAt(0).toJson());
      expect(reloaded.name, 'Onboarding');
    });

    test('moveScreenshot reorders screens cleanly', () {
      final n = vm.screenshotsCount;
      vm.setScreenName(0, 'A');
      vm.setScreenName(1, 'B');
      vm.setScreenName(n - 1, 'C');

      vm.moveScreenshot(n - 1, 0);
      expect(vm.screenshots.take(3).map((s) => s.name).toList(), ['C', 'A', 'B']);

      vm.moveScreenshot(0, n + 5); // out of range: ignored
      expect(vm.screenshots.first.name, 'C');
    });

    test('addScreenshot inherits the look of the source screen but not its content', () {
      vm.setCustomBackgroundColor(0, const Color(0xFF123456));
      vm.setTitleFont(0, 'Sora');
      vm.setTitleText(0, 'Hello');
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      vm.setDeviceScreenshot(0, devId, TargetPlatformType.appStore, Uint8List.fromList([1, 2, 3]));

      final addedIdx = vm.addScreenshot(sourceIndex: 0);
      final added = vm.screenAt(addedIdx);
      expect(added.customBackgroundColor, const Color(0xFF123456));
      expect(added.titleFont, 'Sora');
      expect(added.titleText, isNot('Hello'));
      expect(added.effectiveDevices.any((d) => d.hasAnyScreenshot), isFalse);
      expect(added.effectiveDevices.any((d) => d.id == devId), isFalse);
    });

    test('applyStyleToAllScreens copies the look and keeps each screen\'s words and screenshots', () {
      vm.setTitleText(0, 'First');
      vm.setTitleText(1, 'Second');
      final secondDev = ws.resolveSelectedDevice(vm.screenAt(1))!.id;
      final shot = Uint8List.fromList([9, 9]);
      vm.setDeviceScreenshot(1, secondDev, TargetPlatformType.googlePlay, shot);

      final firstDev = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      vm.setTitleFont(0, 'Fraunces');
      vm.setTitleSize(0, 150);
      vm.setLayoutMode(0, LayoutMode.angledLeftHero);
      vm.setGradientIndex(0, 3);
      vm.setDeviceFrameStyle(0, firstDev, DeviceFrameStyle.minimalOutline);

      vm.applyStyleToAllScreens(0);

      final second = vm.screenshots[1];
      expect(second.titleText, 'Second');
      expect(second.titleFont, 'Fraunces');
      expect(second.titleSize, 150);
      expect(second.layoutMode, LayoutMode.angledLeftHero);
      expect(second.selectedGradientIndex, 3);
      expect(second.effectiveDevices.first.frameStyle, DeviceFrameStyle.minimalOutline);
      expect(second.effectiveDevices.first.rotation, -15.0);
      expect(second.effectiveDevices.first.screenshotFor(TargetPlatformType.googlePlay), same(shot));
    });
  });

  group('Canvas UX: element handles and shortcuts', () {
    late EditorViewModel vm;
    late EditorWorkspaceViewModel ws;

    setUp(() {
      vm = EditorViewModel();
      ws = EditorWorkspaceViewModel();
    });

    tearDown(() {
      ws.dispose();
      vm.dispose();
    });

    test('resizeElement scales frames and images and sizes text, within limits', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      vm.resizeElement(0, devId, 1.2);
      expect(vm.deviceById(0, devId)!.scale, 1.2);
      vm.resizeElement(0, devId, 99);
      expect(vm.deviceById(0, devId)!.scale, ScaleLimits.deviceMax);

      vm.resizeElement(0, 'title', 120);
      expect(vm.screenAt(0).titleSize, 120);
      vm.resizeElement(0, 'title', 1);
      expect(vm.screenAt(0).titleSize, TextSizeLimits.titleMin);

      final txtId = vm.addCustomTextElement(0);
      vm.resizeElement(0, txtId, 64);
      expect(vm.screenAt(0).customTextItems.single.fontSize, 64);

      final imgId = vm.addCustomImageItem(0, Uint8List.fromList([1]));
      vm.resizeElement(0, imgId, 0.01);
      expect(vm.imageById(0, imgId)!.scale, ScaleLimits.imageMin);
    });

    test('rotateElement normalises to -180..180 and ignores the headline', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      vm.rotateElement(0, devId, 200);
      expect(vm.deviceById(0, devId)!.rotation, -160);
      vm.rotateElement(0, devId, -190);
      expect(vm.deviceById(0, devId)!.rotation, 170);
      vm.rotateElement(0, 'title', 45);
      expect(vm.deviceById(0, devId)!.rotation, 170);
    });

    test('nudgeElement moves the element by offset units', () {
      ws.selectElement('title');
      final start = vm.elementOffsetAt(0, 'title')!;
      vm.nudgeElement(0, 'title', 3, -2);
      vm.nudgeElement(0, 'title', 1, 0);
      expect(vm.screenAt(0).textOffsetX, start.dx + 4);
      expect(vm.screenAt(0).textOffsetY, start.dy - 2);
      expect(vm.elementOffsetAt(0, 'title'), start + const Offset(4, -2));
    });

    test('removeElement clears headlines, deletes extras and keeps the last frame', () {
      expect(vm.removeElement(0, 'title'), isFalse);
      expect(vm.screenAt(0).titleText, isEmpty);

      final txtId = vm.addCustomTextElement(0);
      expect(vm.removeElement(0, txtId), isTrue);
      expect(vm.screenAt(0).customTextItems, isEmpty);

      // Starter screen 0 may have more than one frame; remove down to the last.
      while (vm.screenAt(0).effectiveDevices.length > 1) {
        expect(vm.removeElement(0, vm.screenAt(0).effectiveDevices.last.id), isTrue);
      }
      final lastDevId = vm.screenAt(0).effectiveDevices.single.id;
      expect(vm.removeElement(0, lastDevId), isFalse);
      expect(vm.screenAt(0).effectiveDevices.length, 1);
    });

    test('duplicateElement copies frames, images and text next to the original', () {
      final devId = ws.resolveSelectedDevice(vm.screenAt(0))!.id;
      final devCount = vm.screenAt(0).effectiveDevices.length;
      final devOffsetX = vm.deviceById(0, devId)!.offsetX;
      final copyDevId = vm.duplicateElement(0, devId);
      expect(copyDevId, isNotNull);
      expect(copyDevId, isNot(devId));
      expect(vm.screenAt(0).effectiveDevices.length, devCount + 1);
      expect(vm.screenAt(0).effectiveDevices.last.offsetX, devOffsetX + 40);

      final txtId = vm.addCustomTextElement(0);
      final copyTxtId = vm.duplicateElement(0, txtId);
      expect(copyTxtId, isNotNull);
      expect(vm.screenAt(0).customTextItems.length, 2);
      expect(vm.screenAt(0).customTextItems.last.text, vm.screenAt(0).customTextItems.first.text);

      expect(vm.duplicateElement(0, 'title'), isNull); // headline is unique: no-op
    });

    test('requestTextFocus fires the isolated consumable signal', () {
      int events = 0;
      ws.textFocusListenable.addListener(() => events++);
      ws.requestTextFocus();
      expect(events, 1);
      expect(ws.consumeTextFocus(), isTrue);
      expect(ws.consumeTextFocus(), isFalse);
    });
  });
}
