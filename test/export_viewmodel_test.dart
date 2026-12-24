import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/export_service.dart';
import 'package:mocuply/services/screen_capture_service.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/export_viewmodel.dart';

class _FakeScreenCaptureService implements ScreenCaptureService {
  final List<(String title, StoreTarget target)> calls = [];
  Object? errorToThrow;
  int failOnCall = -1;

  @override
  Future<Uint8List> capturePng(MockupScreen screen, StoreTarget target) async {
    calls.add((screen.titleText, target));
    if (errorToThrow != null && (failOnCall < 0 || calls.length == failOnCall)) {
      throw errorToThrow!;
    }
    return Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, calls.length]);
  }
}

class _FakeDownloadService implements DownloadService {
  final List<({Uint8List bytes, String filename, String mimeType})> downloads = [];
  int zipCalls = 0;

  @override
  Uint8List createZip(Map<String, Uint8List> files) {
    zipCalls++;
    return ExportService.createZipArchive(files);
  }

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
  List<MockupScreen> twoScreens() => const [
        MockupScreen(titleText: 'One'),
        MockupScreen(titleText: 'Two'),
      ];

  test('exportPlatformPack reports progress, succeeds, and downloads ZIP without BuildContext', () async {
    final editor = EditorViewModel()..openProject(twoScreens());
    final capture = _FakeScreenCaptureService();
    final downloader = _FakeDownloadService();
    final vm = ExportViewModel(
      editor: editor,
      screenCapture: capture,
      downloader: downloader,
      frameYieldDelay: Duration.zero,
    );

    final statuses = <ExportStatus>[];
    final labels = <String>[];
    vm.addListener(() {
      statuses.add(vm.status);
      if (vm.isExporting && vm.progressIndex > 0) {
        labels.add(vm.busyLabel);
      }
    });

    final ok = await vm.exportPlatformPack(StoreTarget.appStore);

    expect(ok, isTrue);
    expect(vm.status, ExportStatus.succeeded);
    expect(vm.activePack, ExportPack.appStore);
    expect(vm.lastError, isNull);
    expect(statuses, contains(ExportStatus.exporting));
    expect(statuses.last, ExportStatus.succeeded);
    expect(labels, containsAll(['1 of 2', '2 of 2']));
    expect(capture.calls, equals([
      ('One', StoreTarget.appStore),
      ('Two', StoreTarget.appStore),
    ]));

    expect(downloader.zipCalls, 1);
    expect(downloader.downloads, hasLength(1));
    final dl = downloader.downloads.single;
    expect(dl.filename, 'Mockuply_${StoreTarget.appStore.exportFolderName}.zip');
    expect(dl.mimeType, 'application/zip');
    final archive = ZipDecoder().decodeBytes(dl.bytes);
    expect(
      archive.files.map((f) => f.name).toSet(),
      equals({
        '${StoreTarget.appStore.exportFolderName}/Screen_1.png',
        '${StoreTarget.appStore.exportFolderName}/Screen_2.png',
      }),
    );

    vm.clearResult();
    expect(vm.status, ExportStatus.idle);
    expect(vm.activePack, isNull);
  });

  test('exportBothPlatformsPack renders both stores into one dual-store ZIP', () async {
    final editor = EditorViewModel()..openProject(twoScreens());
    final capture = _FakeScreenCaptureService();
    final downloader = _FakeDownloadService();
    final vm = ExportViewModel(
      editor: editor,
      screenCapture: capture,
      downloader: downloader,
      frameYieldDelay: Duration.zero,
    );

    final ok = await vm.exportBothPlatformsPack();

    expect(ok, isTrue);
    expect(vm.status, ExportStatus.succeeded);
    expect(vm.activePack, ExportPack.both);
    expect(vm.totalSteps, 4);
    expect(vm.progress, 1.0);
    expect(capture.calls, hasLength(4));
    expect(downloader.downloads.single.filename, 'Mockuply_StoreScreenshots_AllPlatforms.zip');
    final archive = ZipDecoder().decodeBytes(downloader.downloads.single.bytes);
    expect(archive.files, hasLength(4));
  });

  test('export captures errors into failed status and skips download', () async {
    final editor = EditorViewModel()..openProject(twoScreens());
    final capture = _FakeScreenCaptureService()
      ..errorToThrow = StateError('Overlay unmounted')
      ..failOnCall = 2;
    final downloader = _FakeDownloadService();
    final vm = ExportViewModel(
      editor: editor,
      screenCapture: capture,
      downloader: downloader,
      frameYieldDelay: Duration.zero,
    );

    final ok = await vm.exportPlatformPack(StoreTarget.googlePlay);

    expect(ok, isFalse);
    expect(vm.isExporting, isFalse);
    expect(vm.status, ExportStatus.failed);
    expect(vm.activePack, ExportPack.googlePlay);
    expect(vm.lastError, isA<StateError>());
    expect(downloader.downloads, isEmpty);
  });
}
