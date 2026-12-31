import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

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
        child: LayoutBuilder(
          builder: (_, constraints) {
            final size = constraints.biggest;
            final sx = size.width / AppSpacing.reference.width,
                sy = size.height / AppSpacing.reference.height;
            // Bounds include the transparent filter padding exported in each SVG.
            Widget aura(String name, Rect bounds, double sigma) => Positioned(
              left: bounds.left * sx,
              top: bounds.top * sy,
              width: bounds.width * sx,
              height: bounds.height * sy,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: sigma * sx,
                  sigmaY: sigma * sy,
                  tileMode: ui.TileMode.decal,
                ),
                child: SvgPicture.asset(
                  'assets/figma/${name}Aura.svg',
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                ),
              ),
            );
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.atmosphere(size),
              ),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  aura('Lavender', const Rect.fromLTWH(48, -149, 498, 428), 32),
                  aura('Ice', const Rect.fromLTWH(-193, 154, 400, 500), 30),
                  aura('Peach', const Rect.fromLTWH(37, 491, 486, 396), 34),
                ],
              ),
            );
          },
        ),
      ),
      BackdropGroup(child: child),
    ],
  );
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
