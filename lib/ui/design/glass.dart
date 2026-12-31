import '../material.dart';
import 'tokens.dart';

class AtmosphericBackground extends StatelessWidget {
  final Widget child;
  const AtmosphericBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: CustomPaint(
          painter: _Atmosphere(Theme.of(context).brightness == Brightness.dark),
        ),
      ),
      BackdropGroup(child: child),
    ],
  );
}

// Draw the three original SVG ellipses in one static layer. This avoids
// decoding unsupported filter primitives and three separate ImageFilters.
class _Atmosphere extends CustomPainter {
  final bool dark;
  const _Atmosphere(this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader =
            (dark
                    ? const LinearGradient(
                        colors: [
                          Color(0xff171c35),
                          Color(0xff272043),
                          Color(0xff12283b),
                        ],
                      )
                    : AppGradients.atmosphere(size))
                .createShader(bounds),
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
          ..color = dark ? color.withValues(alpha: .09) : color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Atmosphere oldDelegate) => dark != oldDelegate.dark;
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final corners = BorderRadius.circular(radius);
    final surface = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xb32b3451)
            : gradient == null
            ? effect.fill
            : null,
        gradient: dark
            ? (gradient == null
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xdf393154), Color(0xdf283955)],
                    ))
            : gradient,
        borderRadius: corners,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          color: dark ? const Color(0x557e83ac) : AppColors.border,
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
