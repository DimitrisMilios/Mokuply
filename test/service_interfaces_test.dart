import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/bridge_fetcher.dart';
import 'package:mocuply/services/export_service.dart';
import 'package:mocuply/services/file_service.dart';
import 'package:mocuply/services/link_opener.dart';
import 'package:mocuply/services/screen_renderer.dart';
import 'package:mocuply/services/storage_service.dart';
import 'package:mocuply/widgets/shared/smooth_spinner_widget.dart';

void main() {
  group('Default concrete service implementations satisfy their interfaces', () {
    test('PlatformStorageRepository persists and deletes text and binary entries', () async {
      const StorageRepository repo = PlatformStorageRepository();
      const textKey = 'mokuply_test_text_key';
      const bytesKey = 'mokuply_test_bytes_key';
      final sampleBytes = Uint8List.fromList([1, 2, 3, 4]);

      expect(await repo.getString(textKey), isNull);
      await repo.setString(textKey, 'hello');
      expect(await repo.getString(textKey), 'hello');
      await repo.removeString(textKey);
      expect(await repo.getString(textKey), isNull);

      expect(await repo.getBytes(bytesKey), isNull);
      await repo.setBytes(bytesKey, sampleBytes);
      expect(await repo.getBytes(bytesKey), equals(sampleBytes));
      await repo.removeBytes(bytesKey);
      expect(await repo.getBytes(bytesKey), isNull);
    });

    test('PlatformFilePickerService, BridgeService, ExternalLinkService, DownloadService construct cleanly', () {
      const FilePickerService filePicker = PlatformFilePickerService();
      const BridgeService bridge = PlatformBridgeService();
      const ExternalLinkService link = PlatformExternalLinkService();
      const DownloadService download = PlatformDownloadService();

      expect(filePicker, isA<FilePickerService>());
      expect(bridge, isA<BridgeService>());
      expect(link, isA<ExternalLinkService>());
      expect(download, isA<DownloadService>());
    });

    test('PlatformBridgeService and PlatformExternalLinkService execute safely on VM stub', () async {
      const BridgeService bridge = PlatformBridgeService();
      expect(await bridge.fetch('http://127.0.0.1:0/unused'), isNull);

      const ExternalLinkService link = PlatformExternalLinkService();
      expect(() => link.open('https://example.com'), returnsNormally);
    });

    test('OverlayScreenCaptureService reports a StateError when no mounted context is available', () async {
      final ScreenCaptureService capture = OverlayScreenCaptureService(() => null);
      await expectLater(
        capture.capturePng(const MockupScreen(), StoreTarget.appStore),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('SmoothSpinnerWidget moved to shared UI widgets', () {
    testWidgets('renders fallback CircularProgressIndicator on non-web platforms', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: SmoothSpinnerWidget())),
        ),
      );
      expect(find.byKey(const ValueKey('export_fallback_spinner')), findsOneWidget);
    });
  });
}
