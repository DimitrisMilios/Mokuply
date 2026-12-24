import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/store_specs.dart';
import 'package:mocuply/models/mockup_screen.dart';
import 'package:mocuply/services/export_service.dart';
import 'package:mocuply/services/screen_capture_service.dart';
import 'package:mocuply/viewmodels/editor/editor_viewmodel.dart';
import 'package:mocuply/viewmodels/export_viewmodel.dart';
import 'package:mocuply/views/editor/export/export_modal_dialog.dart';
import 'package:mocuply/views/editor/export/export_option_card.dart';
import 'package:mocuply/views/editor/export/export_progress_well.dart';
import 'package:provider/provider.dart';

class _ControlledCaptureService implements ScreenCaptureService {
  final List<Completer<Uint8List>> pending = [];

  @override
  Future<Uint8List> capturePng(MockupScreen screen, StoreTarget target) {
    final completer = Completer<Uint8List>();
    pending.add(completer);
    return completer.future;
  }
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
  testWidgets('ExportOptionCard widgets do not rebuild on export progress ticks', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final editor = EditorViewModel()
      ..openProject(const [
        MockupScreen(titleText: 'One'),
        MockupScreen(titleText: 'Two'),
        MockupScreen(titleText: 'Three'),
      ]);
    final capture = _ControlledCaptureService();
    final export = ExportViewModel(
      editor: editor,
      screenCapture: capture,
      downloader: _NoopDownloadService(),
      frameYieldDelay: Duration.zero,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ExportViewModel>.value(
        value: export,
        child: const MaterialApp(
          home: Scaffold(body: Center(child: ExportModalDialog())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    var optionCardRebuilds = 0;
    var progressWellRebuilds = 0;
    final previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is ExportOptionCard) optionCardRebuilds++;
      if (element.widget is ExportProgressWell) progressWellRebuilds++;
      previous?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = previous);

    // Start single-store export (3 screens).
    final future = export.exportPlatformPack(StoreTarget.appStore);
    await tester.pump();
    expect(capture.pending, hasLength(1));

    // Reset counters after initial transition into exporting state.
    optionCardRebuilds = 0;
    progressWellRebuilds = 0;

    // Advance progress tick 1 -> 2.
    capture.pending[0].complete(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1]));
    await tester.pump();
    await tester.pump();
    expect(capture.pending, hasLength(2));
    expect(progressWellRebuilds, greaterThan(0));
    expect(optionCardRebuilds, equals(0));

    // Advance progress tick 2 -> 3.
    capture.pending[1].complete(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 2]));
    await tester.pump();
    await tester.pump();
    expect(capture.pending, hasLength(3));
    expect(progressWellRebuilds, greaterThan(1));
    expect(optionCardRebuilds, equals(0));

    // Finish export cleanly.
    capture.pending[2].complete(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 3]));
    await future;
    await tester.pump();
    editor.dispose();
  });
}
