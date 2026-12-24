import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/store_specs.dart';
import '../../../models/mockup_screen.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';
import '../../../widgets/canvas/canvas_actions.dart';
import '../../../widgets/canvas/canvas_mockup_widget.dart';
import 'workspace_layout.dart';

/// One screen of one store row on the workspace strip.
///
/// Subscribes directly to `EditorViewModel.screenListenable(index)` so editing
/// Screen `i` rebuilds only Screen `i`'s card, and keeps [CanvasActions]
/// stable across rebuilds instead of reallocating closures every build.
class ScreenCard extends StatefulWidget {
  final int index;
  final StoreTarget store;
  final bool previewing;

  const ScreenCard({super.key, required this.index, required this.store, required this.previewing});

  @override
  State<ScreenCard> createState() => _ScreenCardState();
}

class _ScreenCardState extends State<ScreenCard> {
  late CanvasActions _actions;
  late EditorViewModel _editor;
  late EditorWorkspaceViewModel _workspace;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final editor = context.read<EditorViewModel>();
    final workspace = context.read<EditorWorkspaceViewModel>();
    if (!_initialized || !identical(editor, _editor) || !identical(workspace, _workspace)) {
      _editor = editor;
      _workspace = workspace;
      _actions = _createActions();
      _initialized = true;
    }
  }

  @override
  void didUpdateWidget(ScreenCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index || oldWidget.store != widget.store) {
      _actions = _createActions();
    }
  }

  CanvasActions _createActions() {
    final index = widget.index;
    final store = widget.store;
    final editor = _editor;
    final workspace = _workspace;
    return CanvasActions(
      onSelect: (id) => workspace.activateScreenElement(index, store, id),
      onMove: (id, offset) => editor.moveElement(index, id, offset.dx, offset.dy),
      onResize: (id, value) => editor.resizeElement(index, id, value),
      onRotate: (id, degrees) => editor.rotateElement(index, id, degrees),
      onDuplicate: (id) {
        final newId = editor.duplicateElement(index, id);
        if (newId != null) workspace.selectElementOn(index, newId);
      },
      onDelete: (id) {
        if (editor.removeElement(index, id)) workspace.onElementRemoved(id);
      },
      onEditText: (id) {
        workspace.activateScreenElement(index, store, id);
        workspace.requestTextFocus();
      },
    );
  }

  void _activate() {
    if (_workspace.selectedIndex != widget.index || _workspace.activeStore != widget.store) {
      _workspace.activateScreenElement(widget.index, widget.store, _workspace.selectedElementOn(widget.index));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Only rebuild when this index enters or leaves bounds on structural edits.
    final inBounds = context.select<EditorViewModel, bool>((vm) => widget.index < vm.screenshotsCount);
    if (!inBounds) return const SizedBox.shrink();

    final (selectedId, isActive) = context.select<EditorWorkspaceViewModel, (String?, bool)>(
      (ws) => (ws.selectedElementOn(widget.index), ws.selectedIndex == widget.index),
    );

    final bool isSelected = isActive && !widget.previewing;
    final double width = WorkspaceLayout.cardWidthFor(widget.store);
    final canvasSize = Size(width, WorkspaceLayout.previewHeight);

    return Listener(
      onPointerDown: widget.previewing ? null : (_) => _activate(),
      // Each screen and its outer shadow repaint on their own, so selection
      // and edits never invalidate neighbouring cards or the workspace strip.
      child: RepaintBoundary(
        child: Container(
          // 2px per side = 4px between neighbouring screens, so the strip reads
          // as one continuous store listing.
          margin: const EdgeInsets.symmetric(horizontal: WorkspaceLayout.cardGap / 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            // No border and constant blurRadius (ADR-0001): selection changes
            // shadow opacity and offset only, never animating blurRadius.
            boxShadow: [
              BoxShadow(
                color: AppColors.clayShadow.withValues(alpha: isSelected ? 0.24 : 0.12),
                blurRadius: 24,
                offset: Offset(0, isSelected ? 18 : 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            child: ValueListenableBuilder<MockupScreen>(
              valueListenable: _editor.screenListenable(widget.index),
              builder: (context, screen, _) => CanvasMockupWidget(
                data: screen,
                store: widget.store,
                canvasSize: canvasSize,
                actions: widget.previewing ? null : _actions,
                selectedElementId: selectedId,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
