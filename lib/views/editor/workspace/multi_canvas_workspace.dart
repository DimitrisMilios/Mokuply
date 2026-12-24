import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/store_specs.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';
import '../../../widgets/canvas/canvas_viewport_zoom.dart';
import '../../../widgets/clay/clay.dart';
import '../../../widgets/shared/canvas_grid_painter.dart';
import 'screen_card.dart';
import 'screen_slot.dart';
import 'screen_tabs_row.dart';
import 'store_row_header.dart';
import 'workspace_layout.dart';

/// Centre workspace: the screens of the project laid out as one continuous
/// store strip, with a named tab above each screen and one live row per
/// visible store (active store only by default, or both stacked). Pan and zoom
/// like Figma.
///
/// The strip itself only rebuilds when screens are added/removed/reordered or
/// the visible row set changes — never on selection changes or active-store
/// switches while both rows are shown.
class MultiCanvasWorkspace extends StatefulWidget {
  final TransformationController transformationController;

  /// Preview mode: no menus, no selection chrome, nothing draggable.
  final bool previewing;

  const MultiCanvasWorkspace({super.key, required this.transformationController, this.previewing = false});

  @override
  State<MultiCanvasWorkspace> createState() => _MultiCanvasWorkspaceState();
}

class _MultiCanvasWorkspaceState extends State<MultiCanvasWorkspace> {
  /// How long a deleted screen takes to fade and collapse before the view
  /// model actually removes it.
  static const Duration _leaveDuration = Duration(milliseconds: 420);

  int _lastCount = -1;

  /// Index of the screen that was just added (grows in, tab wobbles once).
  int? _enterIndex;

  /// Index of the screen that is fading out before removal.
  int? _leavingIndex;

  /// Per-index key generation. Bumped when a fresh slot must be created at an
  /// index (a new screen entering, or the neighbour shifting into a deleted
  /// slot) so slot state never leaks between screens.
  int _generation = 0;
  final Map<int, int> _slotGeneration = {};

  Key _slotKey(String kind, int index) => ValueKey('${kind}_${index}_${_slotGeneration[index] ?? 0}');

  void _trackCount(int count) {
    if (_lastCount >= 0 && count > _lastCount && _leavingIndex == null) {
      // Read without subscribing so selection changes never rebuild the strip.
      final selectedIndex = context.read<EditorWorkspaceViewModel>().selectedIndex;
      _enterIndex = selectedIndex;
      _slotGeneration[selectedIndex] = ++_generation;
    } else if (count < _lastCount) {
      _enterIndex = null;
    }
    _lastCount = count;
  }

  /// Fades and collapses the card and tab, then removes the screen.
  Future<void> _deleteScreen(int index) async {
    final editor = context.read<EditorViewModel>();
    final workspace = context.read<EditorWorkspaceViewModel>();
    if (_leavingIndex != null) return;
    if (!ClayMotion.of(context).enabled) {
      final prev = workspace.selectedIndex;
      final next = editor.removeScreenshot(index, currentSelectedIndex: prev);
      if (next != prev) {
        workspace.selectScreenshot(next, maxCount: editor.screenshotsCount);
      } else if (index == prev) {
        workspace.selectElement(null);
      }
      return;
    }
    setState(() {
      _leavingIndex = index;
      _enterIndex = null;
    });
    await Future<void>.delayed(_leaveDuration);
    if (!mounted) return;
    setState(() {
      _leavingIndex = null;
      // The screen that shifts into this index gets a fresh, full-width slot.
      _slotGeneration[index] = ++_generation;
    });
    final prev = workspace.selectedIndex;
    final next = editor.removeScreenshot(index, currentSelectedIndex: prev);
    if (next != prev) {
      workspace.selectScreenshot(next, maxCount: editor.screenshotsCount);
    } else if (index == prev) {
      workspace.selectElement(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = context.select<EditorViewModel, int>((vm) => vm.screenshotsCount);
    // When both rows are shown, ignore activeStore changes so switching the
    // active store never rebuilds the strip.
    final (showBoth, singleStore) = context.select<EditorWorkspaceViewModel, (bool, StoreTarget?)>(
      (ws) => (ws.showBothStores, ws.showBothStores ? null : ws.activeStore),
    );
    _trackCount(count);
    final rows = showBoth
        ? const [StoreTarget.appStore, StoreTarget.googlePlay]
        : [singleStore ?? StoreTarget.appStore];

    return ColoredBox(
      color: AppColors.sandDeep,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: CanvasGridPainter())),
          ),
          Positioned.fill(
            child: CanvasViewportZoom(
              controller: widget.transformationController,
              child: InteractiveViewer(
                transformationController: widget.transformationController,
                minScale: 0.15,
                maxScale: 4.0,
                boundaryMargin: const EdgeInsets.symmetric(horizontal: 900, vertical: 700),
                constrained: false,
                child: Padding(
                  padding: WorkspaceLayout.contentPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScreenTabsRow(
                        screenCount: count,
                        previewing: widget.previewing,
                        cardWidth: WorkspaceLayout.cardWidthFor(rows.first),
                        enterIndex: _enterIndex,
                        leavingIndex: _leavingIndex,
                        keyFor: _slotKey,
                        onDelete: _deleteScreen,
                      ),
                      const SizedBox(height: WorkspaceLayout.tabsGap),
                      for (final (r, store) in rows.indexed) ...[
                        if (r > 0) const SizedBox(height: WorkspaceLayout.rowSpacing),
                        _storeRow(store, showBoth: showBoth, count: count),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _storeRow(StoreTarget store, {required bool showBoth, required int count}) {
    final workspace = context.read<EditorWorkspaceViewModel>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Selector<EditorWorkspaceViewModel, bool>(
          selector: (_, ws) => ws.activeStore == store,
          builder: (context, active, _) => StoreRowHeader(
            store: store,
            active: active,
            showBoth: showBoth,
            previewing: widget.previewing,
            onTap: () => workspace.setActiveStore(store),
            onToggleBoth: () => workspace.setShowBothStores(!showBoth),
          ),
        ),
        const SizedBox(height: WorkspaceLayout.rowHeaderGap),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < count; i++)
              ScreenSlot(
                key: _slotKey('card_${store.name}', i),
                width: WorkspaceLayout.slotWidthFor(store),
                enter: i == _enterIndex,
                leaving: i == _leavingIndex,
                child: ScreenCard(index: i, store: store, previewing: widget.previewing),
              ),
          ],
        ),
      ],
    );
  }
}
