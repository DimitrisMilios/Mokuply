import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/canvas_device_item.dart';
import 'package:mocuply/models/canvas_image_item.dart';
import 'package:mocuply/models/canvas_text_item.dart';
import 'package:mocuply/models/project_template.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/storage_service.dart';
import 'package:mocuply/services/template_package.dart';
import 'package:mocuply/viewmodels/motion_preferences_viewmodel.dart';

void main() {
  Uint8List sampleBytes(int length, int seed) =>
      Uint8List.fromList(List<int>.generate(length, (i) => (i * 31 + seed) & 0xFF));

  group('Canonical domain & storage contract', () {
    test('storage key constants preserve backward-compatible mokuply_* keys', () {
      expect(StorageService.keyActiveDraft, 'mokuply_active_draft_v1');
      expect(StorageService.keyActiveDraftAssets, 'mokuply_active_draft_assets_v1');
      expect(StorageService.keyCustomTemplates, 'mokuply_custom_templates_v1');
      expect(MotionPreferencesViewModel.storageKey, 'mokuply_instant_motion');
    });

    test('MockupScreen and StoreTarget preserve exact JSON wire keys', () {
      final bgBytes = sampleBytes(16, 3);
      final screen = MockupScreen(
        platform: StoreTarget.googlePlay,
        name: 'Intro',
        customBackgroundColor: const Color(0xFF112233),
        customGradientColors: const [Color(0xFF000000), Color(0xFFFFFFFF)],
        customBackgroundImageBytes: bgBytes,
        backgroundBandColor: const Color(0xFF445566),
        backgroundBandTop: 0.42,
      );

      final wire = screen.toJson();
      expect(wire['platform'], 'googlePlay');
      expect(wire[DesignSpace.textUnitKey], DesignSpace.textUnitPixels);
      expect(wire['customBackgroundColor'], const Color(0xFF112233).toARGB32());
      expect(wire['customGradientColors'], isA<List>());
      expect(wire['backgroundBandColor'], const Color(0xFF445566).toARGB32());
      expect(wire['backgroundBandTop'], 0.42);
      // Image bytes remain excluded from JSON metadata.
      expect(wire.containsKey('customBackgroundImageBytes'), isFalse);

      final reloaded = MockupScreen.fromJson(wire);
      expect(reloaded.platform, StoreTarget.googlePlay);
      expect(reloaded.customBackgroundColor, const Color(0xFF112233));
      expect(reloaded.customGradientColors, const [Color(0xFF000000), Color(0xFFFFFFFF)]);
      expect(reloaded.backgroundBandColor, const Color(0xFF445566));
      expect(reloaded.backgroundBandTop, 0.42);
      expect(reloaded.customBackgroundImageBytes, isNull);
    });
  });

  group('Value equality', () {
    test('CanvasTextItem compares by value and hashes consistently', () {
      const a = CanvasTextItem(
        id: 'txt_1',
        text: 'Hello',
        font: 'Outfit',
        fontSize: 48,
        color: Color(0xFF112233),
        weight: FontWeight.w700,
        alignment: TextAlign.left,
        offsetX: 10,
        offsetY: -20,
        rotation: 5,
      );
      const b = CanvasTextItem(
        id: 'txt_1',
        text: 'Hello',
        font: 'Outfit',
        fontSize: 48,
        color: Color(0xFF112233),
        weight: FontWeight.w700,
        alignment: TextAlign.left,
        offsetX: 10,
        offsetY: -20,
        rotation: 5,
      );
      final c = a.copyWith(rotation: 6);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });

    test('CanvasDeviceItem and CanvasImageItem compare byte buffers by content', () {
      final pngA = sampleBytes(64, 7);
      final pngB = Uint8List.fromList(pngA);
      final other = sampleBytes(64, 9);

      final devA = CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: pngA);
      final devB = CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: pngB);
      final devC = CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: other);

      expect(identical(pngA, pngB), isFalse);
      expect(devA, equals(devB));
      expect(devA.hashCode, equals(devB.hashCode));
      expect(devA, isNot(equals(devC)));

      final imgA = CanvasImageItem(id: 'img_1', imageBytes: pngA);
      final imgB = CanvasImageItem(id: 'img_1', imageBytes: pngB);
      final imgC = CanvasImageItem(id: 'img_1', imageBytes: other);

      expect(imgA, equals(imgB));
      expect(imgA.hashCode, equals(imgB.hashCode));
      expect(imgA, isNot(equals(imgC)));
    });

    test('MockupScreen compares all fields and collections by value', () {
      MockupScreen buildScreen({double subtitleOffsetY = 0, int byteSeed = 1}) => MockupScreen(
            platform: StoreTarget.appStore,
            name: 'Hero',
            titleText: 'Track Habits',
            subtitleText: 'Every day',
            customGradientColors: const [Color(0xFF000000), Color(0xFFFFFFFF)],
            customBackgroundImageBytes: sampleBytes(48, byteSeed),
            backgroundBandColor: const Color(0xFF123456),
            subtitleOffsetY: subtitleOffsetY,
            devices: [
              CanvasDeviceItem(
                id: 'dev_1',
                iosScreenshotBytes: sampleBytes(12, 3),
              ),
            ],
            customImageItems: [
              CanvasImageItem(id: 'img_1', imageBytes: sampleBytes(16, 4)),
            ],
            customTextItems: const [
              CanvasTextItem(id: 'txt_1', text: 'Badge'),
            ],
          );

      final a = buildScreen();
      final b = buildScreen();
      final diffOffset = buildScreen(subtitleOffsetY: 12);
      final diffBg = buildScreen(byteSeed: 99);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(diffOffset)));
      expect(a, isNot(equals(diffBg)));
    });

    test('ProjectTemplate compares by value across nested screens', () {
      ProjectTemplate buildTemplate({String title = 'Starter'}) => ProjectTemplate(
            id: 'tpl_1',
            title: title,
            category: 'Finance',
            description: 'Clean deck',
            previewGradient: const [Color(0xFF001122), Color(0xFF334455)],
            platform: StoreTarget.googlePlay,
            initialScreenshots: [
              MockupScreen(
                titleText: 'Save More',
                devices: [CanvasDeviceItem(id: 'dev_1', androidScreenshotBytes: sampleBytes(10, 2))],
              ),
            ],
          );

      final a = buildTemplate();
      final b = buildTemplate();
      final c = buildTemplate(title: 'Other');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('effectiveDevices caching', () {
    test('default empty-devices screen reuses identical synthesized list', () {
      const screen = MockupScreen();
      final first = screen.effectiveDevices;
      final second = screen.effectiveDevices;

      expect(identical(first, second), isTrue);
      expect(first.single.id, 'dev_primary');
      expect(() => first.add(const CanvasDeviceItem(id: 'dev_x')), throwsUnsupportedError);
    });

    test('custom defaults reuse cached list without reallocating on repeated reads', () {
      final a = const MockupScreen(
        frameStyle: DeviceFrameStyle.minimalOutline,
        deviceScale: 0.77,
        deviceOffsetX: 15,
        deviceOffsetY: -22,
        deviceRotation: -8,
        hasShadow: false,
      );
      final b = MockupScreen(
        name: 'Different name, same device defaults',
        frameStyle: DeviceFrameStyle.minimalOutline,
        deviceScale: 0.77,
        deviceOffsetX: 15,
        deviceOffsetY: -22,
        deviceRotation: -8,
        hasShadow: false,
      );

      final first = a.effectiveDevices;
      final second = a.effectiveDevices;
      final fromB = b.effectiveDevices;

      expect(identical(first, second), isTrue);
      expect(identical(first, fromB), isTrue);
      expect(first.single.scale, 0.77);
      expect(first.single.frameStyle, DeviceFrameStyle.minimalOutline);
      expect(first.single.hasShadow, isFalse);
      expect(() => first.add(const CanvasDeviceItem(id: 'dev_x')), throwsUnsupportedError);
    });

    test('explicit devices list is returned directly', () {
      const devices = [CanvasDeviceItem(id: 'dev_custom')];
      const screen = MockupScreen(devices: devices);
      expect(identical(screen.effectiveDevices, devices), isTrue);
    });
  });

  group('Backward-compatible serialization round-trips', () {
    test('legacy JSON without textUnit scales fonts and ignores old per-store keys', () {
      final legacyJson = <String, dynamic>{
        'platform': 'googlePlay',
        'frameStyle': 'iphone16ProMax',
        'titleText': 'Legacy Title',
        'subtitleText': 'Legacy Sub',
        'titleSize': 50.0,
        'subtitleSize': 25.0,
        'appStoreTextOffsetX': 999.0,
        'textOffsetX': 12.0,
        'customTextItems': [
          {
            'id': 'txt_legacy',
            'text': 'Pill',
            'fontSize': 20.0,
            'appStoreOffsetX': 555.0,
            'offsetX': 4.0,
          }
        ],
      };

      final screen = MockupScreen.fromJson(legacyJson);
      expect(screen.platform, StoreTarget.googlePlay);
      expect(screen.frameStyle, DeviceFrameStyle.realistic);
      expect(screen.titleSize, closeTo(50.0 * DesignSpace.legacyTextScale, 1e-6));
      expect(screen.subtitleSize, closeTo(25.0 * DesignSpace.legacyTextScale, 1e-6));
      expect(screen.textOffsetX, 12.0);
      expect(screen.customTextItems.single.fontSize, closeTo(20.0 * DesignSpace.legacyTextScale, 1e-6));
      expect(screen.customTextItems.single.offsetX, 4.0);
    });

    test('TemplatePackage zip round-trip preserves full value equality including image bytes', () {
      final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, ...sampleBytes(48, 5)]);
      final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, ...sampleBytes(48, 11)]);
      final original = ProjectTemplate(
        id: 'custom_roundtrip',
        title: 'Round Trip',
        category: 'Productivity',
        description: 'Full equality test',
        previewGradient: const [Color(0xFF102030), Color(0xFF405060)],
        platform: StoreTarget.appStore,
        initialScreenshots: [
          MockupScreen(
            name: 'Slide 1',
            titleText: 'Hello World',
            customBackgroundImageBytes: jpg,
            devices: [
              CanvasDeviceItem(id: 'dev_1', iosScreenshotBytes: png, androidScreenshotBytes: jpg),
            ],
            customImageItems: [
              CanvasImageItem(id: 'img_1', imageBytes: png, opacity: 0.8),
            ],
            customTextItems: const [
              CanvasTextItem(id: 'txt_1', text: 'Note', rotation: 10),
            ],
          ),
        ],
      );

      final decoded = TemplatePackage.decode(TemplatePackage.encode(original));
      expect(decoded, equals(original));
      expect(decoded.hashCode, equals(original.hashCode));
    });

    test('legacy .mokuply JSON round-trip preserves exact JSON field names and text fields', () {
      final original = ProjectTemplate(
        id: 'legacy_mokuply',
        title: 'Legacy File',
        category: 'Custom',
        description: 'Plain JSON',
        previewGradient: const [Color(0xFF000000), Color(0xFF111111)],
        platform: StoreTarget.appStore,
        initialScreenshots: const [
          MockupScreen(
            name: 'S1',
            titleText: 'Title',
            subtitleText: 'Sub',
          ),
        ],
      );

      final wireMap = original.toJson();
      expect(wireMap.containsKey('initialScreenshots'), isTrue);
      expect(wireMap.containsKey('previewGradient'), isTrue);
      final screenWire = (wireMap['initialScreenshots'] as List).single as Map<String, dynamic>;
      expect(screenWire[DesignSpace.textUnitKey], DesignSpace.textUnitPixels);
      expect(screenWire.containsKey('selectedGradientIndex'), isTrue);

      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(wireMap)));
      final decoded = TemplatePackage.decode(bytes);
      expect(decoded, equals(original));
    });
  });
}
