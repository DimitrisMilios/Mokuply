import 'package:flutter/foundation.dart';
import '../core/constants/store_specs.dart';
import '../services/export_service.dart';
import '../services/screen_capture_service.dart';
import 'editor/editor_viewmodel.dart';

/// Lifecycle state of an export run owned by [ExportViewModel].
enum ExportStatus { idle, exporting, succeeded, failed }

/// Which Store bundle an export targets.
enum ExportPack { both, appStore, googlePlay }

/// Renders the open project to store PNGs and zips them, reporting progress.
///
/// Kept apart from [EditorViewModel] so progress updates only rebuild the
/// widgets that show them, not the canvas. Takes zero `BuildContext`
/// parameters (see ADR-0003).
class ExportViewModel extends ChangeNotifier {
  ExportViewModel({
    required EditorViewModel editor,
    required ScreenCaptureService screenCapture,
    DownloadService? downloader,
    Duration frameYieldDelay = const Duration(milliseconds: 16),
  })  : _editor = editor,
        _screenCapture = screenCapture,
        _downloader = downloader ?? const PlatformDownloadService(),
        _frameYieldDelay = frameYieldDelay;

  final EditorViewModel _editor;
  final ScreenCaptureService _screenCapture;
  final DownloadService _downloader;
  final Duration _frameYieldDelay;

  ExportStatus _status = ExportStatus.idle;
  ExportPack? _activePack;
  Object? _lastError;
  int _progressIndex = 0;
  int _totalSteps = 1;
  String _statusText = '';
  bool _disposed = false;

  ExportStatus get status => _status;
  ExportPack? get activePack => _activePack;
  Object? get lastError => _lastError;
  bool get isExporting => _status == ExportStatus.exporting;
  int get progressIndex => _progressIndex;
  int get totalSteps => _totalSteps;
  String get statusText => _statusText;

  /// Compact progress label for the active export button.
  String get busyLabel => _totalSteps > 0 ? '$_progressIndex of $_totalSteps' : 'Working';

  /// 0..1 share of screens rendered.
  double get progress => _totalSteps > 0 ? (_progressIndex / _totalSteps).clamp(0.0, 1.0) : 0.0;

  /// Resets completed/failed feedback back to idle without interrupting an active export.
  void clearResult() {
    if (_disposed || _status == ExportStatus.exporting || _status == ExportStatus.idle) return;
    _status = ExportStatus.idle;
    _activePack = null;
    _lastError = null;
    _progressIndex = 0;
    _statusText = '';
    notifyListeners();
  }

  /// Exports one store as a ZIP bundle (both stores share the 1320×2868 canvas).
  Future<bool> exportPlatformPack(StoreTarget target) {
    final pack = target == StoreTarget.appStore ? ExportPack.appStore : ExportPack.googlePlay;
    return _run(pack, _editor.screenshotsCount, 'Preparing screenshots...', () async {
      final files = await _renderStore(target, progressOffset: 0);
      await _downloadZip(files, 'Mockuply_${target.exportFolderName}.zip', 'Packaging 100% lossless ZIP archive...');
    });
  }

  /// Exports both stores in one ZIP bundle.
  Future<bool> exportBothPlatformsPack() {
    final count = _editor.screenshotsCount;
    return _run(ExportPack.both, count * 2, 'Preparing store bundles...', () async {
      final files = await _renderStore(StoreTarget.appStore, progressOffset: 0);
      files.addAll(await _renderStore(StoreTarget.googlePlay, progressOffset: count));
      await _downloadZip(
        files,
        'Mockuply_StoreScreenshots_AllPlatforms.zip',
        'Packaging complete dual-store ZIP bundle...',
      );
    });
  }

  Future<Map<String, Uint8List>> _renderStore(
    StoreTarget target, {
    required int progressOffset,
  }) async {
    final screens = _editor.screenshots;
    final files = <String, Uint8List>{};
    for (int i = 0; i < screens.length; i++) {
      _report(progressOffset + i + 1, 'Rendering ${target.shortName} screen #${i + 1} of ${screens.length}...');
      // Let the progress frame paint before the render blocks the thread.
      await _yieldFrame();
      files['${target.exportFolderName}/Screen_${i + 1}.png'] =
          await _screenCapture.capturePng(screens[i], target);
      await _yieldFrame();
    }
    return files;
  }

  Future<void> _downloadZip(Map<String, Uint8List> files, String filename, String status) async {
    _report(_progressIndex, status);
    await _yieldFrame(multiplier: 2);
    await _downloader.download(
      bytes: ExportService.createZipArchive(files),
      filename: filename,
      mimeType: 'application/zip',
    );
  }

  Future<bool> _run(
    ExportPack pack,
    int totalSteps,
    String preparingText,
    Future<void> Function() body,
  ) async {
    _status = ExportStatus.exporting;
    _activePack = pack;
    _lastError = null;
    _totalSteps = totalSteps;
    _report(0, preparingText);
    await _yieldFrame();
    try {
      await body();
      if (!_disposed) {
        _status = ExportStatus.succeeded;
        _progressIndex = _totalSteps;
        _statusText = '';
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('ExportViewModel export error: $e');
      if (!_disposed) {
        _status = ExportStatus.failed;
        _lastError = e;
        _statusText = '';
        notifyListeners();
      }
      return false;
    }
  }

  Future<void> _yieldFrame({int multiplier = 1}) {
    if (_frameYieldDelay == Duration.zero) return Future<void>.value();
    return Future<void>.delayed(_frameYieldDelay * multiplier);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _report(int index, String status) {
    // Leaving the editor mid-export disposes this view model.
    if (_disposed) return;
    _progressIndex = index;
    _statusText = status;
    notifyListeners();
  }
}
