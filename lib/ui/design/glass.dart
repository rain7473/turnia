import '../material.dart';
import 'tokens.dart';

class AtmosphericBackground extends StatelessWidget {
  final Widget child;
  const AtmosphericBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _Atmosphere())),
      BackdropGroup(child: child),
    ],
  );
}

// Draw the three original SVG ellipses in one static layer. This avoids
// decoding unsupported filter primitives and three separate ImageFilters.
class _Atmosphere extends CustomPainter {
  const _Atmosphere();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()..shader = AppGradients.atmosphere(size).createShader(bounds),
    );
    canvas.save();
    canvas.clipRect(bounds);
    canvas.scale(
      size.width / AppSpacing.reference.width,
      size.height / AppSpacing.reference.height,
    );
    for (final (rect, color, sigma) in AppGradients.auras) {
      canvas.drawOval(
        rect,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Atmosphere oldDelegate) => false;
}

class GlassPanel extends StatelessWidget {
  final Widget child;
  final AppGlassEffects effect;
  final Gradient? gradient;
  final double radius, minHeight;
  final EdgeInsets padding;
  final bool grouped;
  const GlassPanel({
    super.key,
    required this.child,
    this.effect = AppGlassEffects.row,
    this.gradient,
    this.radius = AppRadius.panel,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.minHeight = 0,
    this.grouped = false,
  });
  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    final surface = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? effect.fill : null,
        gradient: gradient,
        borderRadius: corners,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          color: AppColors.border,
          width: AppGlassEffects.border,
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return ClipRRect(
      borderRadius: corners,
      child: grouped
          ? BackdropFilter.grouped(
              filter: AppGlassEffects.filter,
              child: surface,
            )
          : BackdropFilter(filter: AppGlassEffects.filter, child: surface),
    );
  }
}
