import 'package:flutter/material.dart';
import '../../../widgets/clay/clay.dart';

/// Slides the navbar down crisply and fades it in via [FadeTransition]
/// (0 ms in Instant motion).
class NavbarEntrance extends StatefulWidget {
  final Widget child;

  const NavbarEntrance({super.key, required this.child});

  @override
  State<NavbarEntrance> createState() => _NavbarEntranceState();
}

class _NavbarEntranceState extends State<NavbarEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _curved;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, value: 0);
    _curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = ClayMotion.of(context);
    _c.motionTo(1, duration: motion.panel, curve: motion.curve);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, -0.15), end: Offset.zero).animate(_curved),
        child: widget.child,
      ),
    );
  }
}
