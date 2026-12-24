import 'package:flutter/widgets.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../widgets/clay/clay.dart';
import 'editor_shell_layout.dart';
import 'panel_flight.dart';

/// Choreography of the floating editor panels: crisp, synchronized ~140 ms
/// ease-out flights (0 ms in Instant motion) with zero stagger delays.
class EditorChromeMotion {
  EditorChromeMotion({required TickerProvider vsync})
    : navbar = PanelFlight(vsync: vsync, direction: const Offset(0, -1)),
      rail = PanelFlight(vsync: vsync, direction: const Offset(-1, 0)),
      inspector = PanelFlight(vsync: vsync, direction: const Offset(1, 0)),
      modeBar = PanelFlight(vsync: vsync, direction: const Offset(0, 1)),
      zoomBar = PanelFlight(vsync: vsync, direction: const Offset(0, 1)),
      modeShift = AnimationController(vsync: vsync, value: 0);

  final PanelFlight navbar;
  final PanelFlight rail;
  final PanelFlight inspector;
  final PanelFlight modeBar;
  final PanelFlight zoomBar;

  /// 0 = mode bar in its edit position, 1 = centred for preview.
  final AnimationController modeShift;

  static const double _navbarTravel = EditorShellLayout.navTop + AppDimensions.navbarHeight + 60;
  static const double _railTravel = EditorShellLayout.edge + AppDimensions.railWidth + 60;
  static const double _inspectorTravel = EditorShellLayout.edge + AppDimensions.sidebarWidth + 80;
  static const double _zoomBarTravel = EditorShellLayout.bottomBarInset + 56 + 60;

  /// App start: panels enter together with crisp ease-out motion.
  void assemble(ClayMotion m) {
    navbar.fly(show: true, travel: 16, fade: true, motion: m);
    rail.fly(show: true, travel: _railTravel, fade: true, motion: m);
    inspector.fly(show: true, travel: _inspectorTravel, fade: true, motion: m);
    modeBar.fly(show: true, travel: 24, fade: true, motion: m);
    zoomBar.fly(show: true, travel: 24, fade: true, motion: m);
  }

  /// Edit → Preview: rail left, inspector right, navbar up, zoom bar down.
  void flyPanels({required bool previewing, required ClayMotion motion}) {
    rail.fly(show: !previewing, travel: _railTravel, fade: false, motion: motion);
    inspector.fly(show: !previewing, travel: _inspectorTravel, fade: false, motion: motion);
    navbar.fly(show: !previewing, travel: _navbarTravel, fade: false, motion: motion);
    zoomBar.fly(show: !previewing, travel: _zoomBarTravel, fade: false, motion: motion);
    modeShift.motionTo(previewing ? 1 : 0, duration: motion.panel, curve: motion.curve);
  }

  void dispose() {
    for (final f in [navbar, rail, inspector, modeBar, zoomBar]) {
      f.dispose();
    }
    modeShift.dispose();
  }
}
