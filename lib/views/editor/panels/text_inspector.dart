import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/store_specs.dart';
import '../../../models/mockup_screen.dart';
import '../../../models/screen_element_edits.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';
import '../../../widgets/clay/clay.dart';
import '../../../widgets/shared/font_picker_field.dart';
import '../workspace/workspace_layout.dart';
import 'text_style_row.dart';

/// Edits the headline, the subtitle, or an extra text element, depending on [elementId].
class TextInspector extends StatefulWidget {
  final String elementId;

  const TextInspector({super.key, required this.elementId});

  @override
  State<TextInspector> createState() => _TextInspectorState();
}

class _TextInspectorState extends State<TextInspector> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _textFocus = FocusNode(debugLabel: 'inspector-text');
  EditorWorkspaceViewModel? _workspace;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final workspace = context.read<EditorWorkspaceViewModel>();
    if (!identical(_workspace, workspace)) {
      _workspace?.textFocusListenable.removeListener(_onFocusSignal);
      _workspace = workspace;
      workspace.textFocusListenable.addListener(_onFocusSignal);
      // Consume any focus request emitted right before this inspector mounted
      // (e.g. double-clicking an unselected text element).
      if (workspace.consumeTextFocus()) _scheduleFocus();
    }
  }

  @override
  void dispose() {
    _workspace?.textFocusListenable.removeListener(_onFocusSignal);
    _controller.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  void _onFocusSignal() {
    if (_workspace?.consumeTextFocus() ?? false) _scheduleFocus();
  }

  void _scheduleFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _textFocus.requestFocus();
      _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    });
  }

  /// Keeps the field in sync when the text changes elsewhere, without
  /// fighting the caret while typing.
  void _syncField(String text) {
    if (_controller.text == text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenIndex = context.select<EditorWorkspaceViewModel, int>((ws) => ws.selectedIndex);
    final editor = context.read<EditorViewModel>();
    final workspace = context.read<EditorWorkspaceViewModel>();
    final id = widget.elementId;

    return ValueListenableBuilder<MockupScreen>(
      valueListenable: editor.screenListenable(screenIndex),
      builder: (context, screen, _) {
        final element = screen.textElement(id);
        if (element == null) {
          return const Text('This text element no longer exists.', style: TextStyle(color: AppColors.textMuted));
        }
        _syncField(element.text);

        // Sizes are real pixels on the 1320×2868 export; the preview card is much
        // smaller, which is why the canvas text looks tiny next to the number.
        final int previewPx = (element.fontSize * WorkspaceLayout.previewHeight / DesignSpace.height).round();
        final String hint = element.supportsRotation
            ? 'Drag to move, corners to resize, top handle to rotate. Double-click to edit.'
            : 'Drag to move, corners to resize. Double-click to edit.';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClayField(
              controller: _controller,
              focusNode: _textFocus,
              label: 'Text',
              hint: element.isHeadline ? 'Leave empty to hide' : null,
              onChanged: (v) => editor.editText(screenIndex, id, text: v),
              maxLines: 3,
              minLines: 1,
            ),
            const SizedBox(height: 14),
            FontPickerField(
              value: element.font,
              onChanged: (v) => editor.editText(screenIndex, id, font: v),
            ),
            const SizedBox(height: 14),
            ClaySlider(
              label: 'Size on export',
              valueText: '${element.fontSize.toInt()}px',
              value: element.fontSize.clamp(element.minSize, element.maxSize),
              min: element.minSize,
              max: element.maxSize,
              onChanged: (v) => editor.editText(screenIndex, id, fontSize: v),
            ),
            Text(
              'Px on the ${DesignSpace.width.toInt()}×${DesignSpace.height.toInt()} export (≈ ${previewPx}px on the card).',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5, height: 1.3),
            ),
            const SizedBox(height: 14),
            const ClayLabel('Style', padding: EdgeInsets.only(left: 4, bottom: 6)),
            TextStyleRow(
              weight: element.weight,
              alignment: element.alignment,
              color: element.color,
              onWeight: (v) => editor.editText(screenIndex, id, weight: v),
              onAlignment: (v) => editor.editText(screenIndex, id, alignment: v),
              onColor: (v) => editor.editText(screenIndex, id, color: v),
            ),
            if (element.supportsRotation) ...[
              const SizedBox(height: 14),
              ClaySlider(
                label: 'Rotation',
                valueText: '${element.rotation.toInt()}°',
                value: element.rotation,
                min: -180.0,
                max: 180.0,
                onChanged: (v) => editor.editText(screenIndex, id, rotation: v),
              ),
            ],
            const SizedBox(height: 14),
            Text(hint, style: const TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.3)),
            const SizedBox(height: 10),
            ClayButton.text(
              label: element.isHeadline ? 'Clear text' : 'Delete text element',
              icon: Icons.delete_outline_rounded,
              danger: true,
              expand: true,
              onPressed: () {
                if (element.isHeadline) {
                  editor.editText(screenIndex, id, text: '');
                } else {
                  final updated = editor.removeCustomTextElement(screenIndex, id);
                  workspace.onTextRemoved(id, updated);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
