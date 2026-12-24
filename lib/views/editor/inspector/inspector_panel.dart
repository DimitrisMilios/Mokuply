import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../models/mockup_screen.dart';
import '../../../viewmodels/editor/editor_viewmodel.dart';
import '../../../viewmodels/editor/editor_workspace_viewmodel.dart';
import '../../../widgets/clay/clay.dart';
import 'inspector_parts.dart';
import 'inspector_target.dart';
import 'layers_list.dart';

/// Right-hand inspector: the active screen's layers on top (always visible),
/// then the properties of whatever is selected — a text element, a phone
/// frame, an image, or (nothing selected) the screen itself.
class InspectorPanel extends StatelessWidget {
  static const double _collapsedWidth = 56.0;

  const InspectorPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final (screenIndex, elementId, section, isCollapsed, layersOpen) =
        context.select<EditorWorkspaceViewModel, (int, String?, ScreenInspectorSection, bool, bool)>(
      (ws) => (ws.selectedIndex, ws.selectedElementId, ws.screenSection, ws.inspectorCollapsed, ws.layersOpen),
    );
    final screenCount = context.select<EditorViewModel, int>((vm) => vm.screenshotsCount);
    final editor = context.read<EditorViewModel>();
    final workspace = context.read<EditorWorkspaceViewModel>();
    final motion = ClayMotion.of(context);
    final double expandedWidth = (MediaQuery.sizeOf(context).width - 220).clamp(240.0, AppDimensions.sidebarWidth);

    return ValueListenableBuilder<MockupScreen>(
      valueListenable: editor.screenListenable(screenIndex),
      builder: (context, screen, _) {
        final selection = InspectorFocus.of(
          screen: screen,
          screenIndex: screenIndex,
          screenCount: screenCount,
          elementId: elementId,
          section: section,
        );
        final target = InspectorTarget.resolve(selection);

        return AnimatedContainer(
          duration: motion.panel,
          curve: motion.curve,
          width: isCollapsed ? _collapsedWidth : expandedWidth,
          child: ClayPanel(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.hardEdge,
            child: isCollapsed
                ? _collapsed(target, workspace)
                // Laid out at the full width and clipped while the width animates,
                // so rows never try to fit a half-collapsed panel.
                : OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: expandedWidth,
                    maxWidth: expandedWidth,
                    child: _expanded(selection, target, motion, workspace, layersOpen),
                  ),
          ),
        );
      },
    );
  }

  Widget _collapsed(InspectorTarget target, EditorWorkspaceViewModel workspace) {
    return Column(
      children: [
        const SizedBox(height: 10),
        ClayIconButton(
          icon: Icons.keyboard_double_arrow_left_rounded,
          tooltip: 'Expand inspector',
          size: 36,
          iconSize: 18,
          iconColor: AppColors.primary,
          onPressed: () => workspace.setInspectorCollapsed(false),
        ),
        const SizedBox(height: 10),
        ClayIconButton(
          icon: target.icon,
          tooltip: target.title,
          size: 36,
          iconSize: 20,
          flat: true,
          iconColor: AppColors.primary,
          onPressed: () => workspace.setInspectorCollapsed(false),
        ),
      ],
    );
  }

  Widget _expanded(
    InspectorFocus selection,
    InspectorTarget target,
    ClayMotion motion,
    EditorWorkspaceViewModel workspace,
    bool layersOpen,
  ) {
    return Column(
      children: [
        InspectorHeader(
          selection: selection,
          onCollapse: () => workspace.setInspectorCollapsed(true),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, AppDimensions.spacingLg),
            children: [
              InspectorSectionHeader(
                label: 'Layers',
                trailing: ClayIconButton(
                  icon: layersOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  tooltip: layersOpen ? 'Hide layers' : 'Show layers',
                  size: 26,
                  iconSize: 18,
                  radius: 9,
                  flat: true,
                  iconColor: AppColors.textMuted,
                  onPressed: workspace.toggleLayersOpen,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedSize(
                duration: motion.panel,
                curve: motion.curve,
                alignment: Alignment.topCenter,
                child: layersOpen ? const LayersList() : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: AppDimensions.spacingXl),
              // The whole body (target row + panel) crossfades crisply.
              AnimatedSwitcher(
                duration: motion.crossfade,
                switchInCurve: motion.curve,
                switchOutCurve: motion.reverseCurve,
                transitionBuilder: _bodyTransition,
                layoutBuilder: (current, previous) =>
                    Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                child: KeyedSubtree(
                  key: ValueKey(selection.bodyKey),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InspectorTargetRow(target: target, elementSelected: selection.elementId != null),
                      const SizedBox(height: AppDimensions.spacingMd),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: InspectorSafeBody(elementId: target.elementId, child: target.body),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _bodyTransition(Widget child, Animation<double> animation) {
    // Incoming rises from +8 px; outgoing runs the same animation in reverse.
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform.translate(offset: Offset(0, 8 * (1 - animation.value)), child: child),
      ),
    );
  }
}
