import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/store_specs.dart';
import '../../../models/element_kind.dart';
import '../../../models/mockup_screen.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';
import '../../../widgets/clay/clay.dart';
import '../../../widgets/shared/thumbnail_image.dart';

/// Compact, always-visible list of everything on the active screen, sitting
/// in a sunken well. Click a row to select it on the canvas; hover for
/// delete.
class LayersList extends StatelessWidget {
  const LayersList({super.key});

  static IconData _iconFor(ElementKind kind) => switch (kind) {
        ElementKind.title => Icons.title_rounded,
        ElementKind.subtitle => Icons.notes_rounded,
        ElementKind.device => Icons.smartphone_rounded,
        ElementKind.image => Icons.image_rounded,
        ElementKind.text => Icons.text_fields_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final (screenIndex, selected, activeStore) = context.select<EditorWorkspaceViewModel, (int, String?, StoreTarget)>(
      (ws) => (ws.selectedIndex, ws.selectedElementId, ws.activeStore),
    );
    final editor = context.read<EditorViewModel>();
    final workspace = context.read<EditorWorkspaceViewModel>();

    return ValueListenableBuilder<MockupScreen>(
      valueListenable: editor.screenListenable(screenIndex),
      builder: (context, screen, _) {
        final entries = workspace.layerSpecsFor(screen, store: activeStore);
        return ClayWell(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, entry) in entries.indexed)
                Padding(
                  key: ValueKey('layers-$screenIndex-${entry.id}'),
                  padding: EdgeInsets.only(bottom: i == entries.length - 1 ? 0 : 2),
                  child: _LayerRow(
                    entry: entry,
                    icon: _iconFor(entry.kind),
                    selected: selected == entry.id,
                    onTap: () => workspace.selectElement(entry.id),
                    onDelete: entry.canDelete
                        ? () {
                            if (editor.removeElement(screenIndex, entry.id)) {
                              workspace.onElementRemoved(entry.id);
                            }
                          }
                        : null,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LayerRow extends StatefulWidget {
  final LayerItemSpec entry;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _LayerRow({
    required this.entry,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  @override
  State<_LayerRow> createState() => _LayerRowState();
}

class _LayerRowState extends State<_LayerRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final bool sel = widget.selected;
    final Color fg = sel ? AppColors.primaryDeep : AppColors.textPrimary;
    final Color sub = sel ? AppColors.textSecondary : AppColors.textMuted;
    final bool showDelete = widget.onDelete != null && (_hover || sel);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: ClayTile(
        selected: sel,
        onTap: widget.onTap,
        radius: 12,
        height: 34,
        padding: const EdgeInsets.only(left: 8, right: 4),
        child: Row(
          children: [
            if (entry.thumbnail != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: ThumbnailImage(bytes: entry.thumbnail!, width: 18, height: 18),
              )
            else
              Icon(widget.icon, size: 16, color: entry.muted && !sel ? AppColors.textMuted : fg),
            const SizedBox(width: 8),
            Text(
              entry.name,
              style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: sub,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontStyle: entry.muted ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ),
            SizedBox(
              width: 26,
              height: 26,
              child: showDelete
                  ? ClayIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: entry.deleteTooltip,
                      size: 26,
                      iconSize: 15,
                      radius: 9,
                      flat: true,
                      danger: true,
                      onPressed: widget.onDelete,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
