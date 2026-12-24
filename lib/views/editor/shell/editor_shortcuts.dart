import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';

/// View-level actions the keyboard can trigger.
class EditorShortcutActions {
  final VoidCallback exitPreview;
  final VoidCallback releaseTextFocus;
  final VoidCallback zoomIn;
  final VoidCallback zoomOut;
  final VoidCallback fit;
  final VoidCallback actualSize;

  const EditorShortcutActions({
    required this.exitPreview,
    required this.releaseTextFocus,
    required this.zoomIn,
    required this.zoomOut,
    required this.fit,
    required this.actualSize,
  });
}

/// Editor keyboard shortcuts: arrows nudge the selection (Shift = ×10),
/// Delete removes it, Esc deselects / leaves preview / leaves a text field,
/// Ctrl+D duplicates the selection (or the screen), + / − zoom, 0 fits the
/// strip, 1 is 100%.
KeyEventResult handleEditorKey(
  KeyEvent event, {
  required EditorViewModel editor,
  required EditorWorkspaceViewModel workspace,
  required EditorShortcutActions actions,
  required bool previewing,
  required bool typing,
}) {
  if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
  final key = event.logicalKey;
  final keyboard = HardwareKeyboard.instance;

  if (key == LogicalKeyboardKey.escape) {
    if (previewing) {
      actions.exitPreview();
    } else if (typing) {
      actions.releaseTextFocus();
    } else {
      workspace.selectElement(null);
    }
    return KeyEventResult.handled;
  }
  if (typing || previewing) return KeyEventResult.ignored;

  final double step = keyboard.isShiftPressed ? 10 : 1;
  final bool ctrl = keyboard.isControlPressed || keyboard.isMetaPressed;
  final int index = workspace.selectedIndex;
  final String? selectedId = workspace.selectedElementId;

  final VoidCallback? action = switch (key) {
    LogicalKeyboardKey.delete || LogicalKeyboardKey.backspace => () {
        if (selectedId != null && editor.removeElement(index, selectedId)) {
          workspace.onElementRemoved(selectedId);
        }
      },
    LogicalKeyboardKey.arrowLeft => () {
        if (selectedId != null) editor.nudgeElement(index, selectedId, -step, 0);
      },
    LogicalKeyboardKey.arrowRight => () {
        if (selectedId != null) editor.nudgeElement(index, selectedId, step, 0);
      },
    LogicalKeyboardKey.arrowUp => () {
        if (selectedId != null) editor.nudgeElement(index, selectedId, 0, -step);
      },
    LogicalKeyboardKey.arrowDown => () {
        if (selectedId != null) editor.nudgeElement(index, selectedId, 0, step);
      },
    LogicalKeyboardKey.keyD when ctrl => () => _duplicate(editor, workspace),
    LogicalKeyboardKey.equal || LogicalKeyboardKey.add || LogicalKeyboardKey.numpadAdd => actions.zoomIn,
    LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract => actions.zoomOut,
    LogicalKeyboardKey.digit0 || LogicalKeyboardKey.numpad0 => actions.fit,
    LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 => actions.actualSize,
    _ => null,
  };
  if (action == null) return KeyEventResult.ignored;
  action();
  return KeyEventResult.handled;
}

/// Ctrl+D: duplicates the selected freeform element, or else the whole screen.
void _duplicate(EditorViewModel editor, EditorWorkspaceViewModel workspace) {
  final index = workspace.selectedIndex;
  switch (workspace.duplicateTarget) {
    case DuplicateTarget.element:
      final id = workspace.selectedElementId;
      if (id == null) return;
      final newId = editor.duplicateElement(index, id);
      if (newId != null) workspace.selectElementOn(index, newId);
    case DuplicateTarget.screen:
      final newIdx = editor.duplicateScreenshot(index);
      workspace.selectScreenshot(newIdx, maxCount: editor.screenshotsCount);
  }
}

/// True while a text field (not the editor itself) has keyboard focus.
bool isTypingInTextField(FocusNode editorFocus) {
  final focused = FocusManager.instance.primaryFocus;
  if (focused == null || focused == editorFocus) return false;
  final ctx = focused.context;
  return ctx != null && ctx.findAncestorStateOfType<EditableTextState>() != null;
}
