import 'package:material_ui/material_ui.dart';
import 'package:hopline/ui/theme.dart';

/// Short slide for a line that just arrived or just left.
/// The child stays in the tree so tests can read it immediately.
class HopEntrance extends StatelessWidget {
  const HopEntrance({
    super.key,
    required this.child,
    this.incoming = true,
  });

  final Widget child;
  final bool incoming;

  @override
  Widget build(BuildContext context) {
    final duration = hopMotion(context, const Duration(milliseconds: 180));
    final begin = duration == Duration.zero ? 0.0 : (incoming ? -12.0 : 12.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: begin, end: 0),
      duration: duration,
      builder: (context, value, child) {
        return Transform.translate(offset: Offset(value, 0), child: child);
      },
      child: child,
    );
  }
}
