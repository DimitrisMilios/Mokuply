import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../core/constants/store_specs.dart';
import '../models/mockup_screen.dart';
import '../widgets/canvas/canvas_mockup_widget.dart';
import 'export_service.dart';
import 'screen_capture_service.dart';

export 'screen_capture_service.dart';

/// Widget-layer [ScreenCaptureService] backed by [ScreenRenderer] and an
/// off-screen [Overlay] resolved at capture time via [contextProvider].
class OverlayScreenCaptureService implements ScreenCaptureService {
  final BuildContext? Function() contextProvider;

  const OverlayScreenCaptureService(this.contextProvider);

  @override
  Future<Uint8List> capturePng(MockupScreen screen, StoreTarget target) {
    final context = contextProvider();
    if (context == null || !context.mounted) {
      return Future.error(
        StateError('Cannot capture screen: host overlay context is not mounted.'),
      );
    }
    return ScreenRenderer.renderPng(screen, target, context);
  }
}

/// Renders screens to store-sized PNGs with the same widget tree the editor
/// previews, so the export always matches the canvas.
class ScreenRenderer {
  ScreenRenderer._();

  /// PNG bytes of [screen] for [target] at the store's export size.
  /// [context] must stay mounted until the render completes (it hosts the
  /// off-screen overlay).
  static Future<Uint8List> renderPng(MockupScreen screen, StoreTarget target, BuildContext context) {
    final size = target.targetSize;
    return ExportService.captureHighResWidget(
      widget: CanvasMockupWidget(
        data: screen.copyWith(platform: target),
        canvasSize: size,
        isExporting: true,
      ),
      targetSize: size,
      context: context,
    );
  }

  /// Path of screen [index] (0-based) inside a store zip.
  static String zipPath(StoreTarget target, int index) => '${target.exportFolderName}/Screen_${index + 1}.png';
}
