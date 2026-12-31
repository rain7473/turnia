import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'ui/material.dart';
import 'ui/design/tokens.dart';
import 'ui/design/glass.dart';

void main() {
  if (!kDebugMode) throw UnsupportedError('Solo para desarrollo');
  runApp(
    MaterialApp(
      title: 'Design System Preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const DesignPreview(),
    ),
  );
}

class DesignPreview extends StatelessWidget {
  const DesignPreview({super.key});
  static const surfaces = {
    AppGlassEffects.segment: 'Selector',
    AppGlassEffects.week: 'Semana',
    AppGlassEffects.history: 'Historial',
    AppGlassEffects.period: 'Período',
    AppGlassEffects.summary: 'Resumen',
    AppGlassEffects.day: 'Día',
    AppGlassEffects.chart: 'Gráfico',
    AppGlassEffects.action: 'Acción',
    AppGlassEffects.row: 'Jornada',
    AppGlassEffects.navigation: 'Navegación',
  };
  static const palette = {
    'Primario': AppColors.primary,
    'Acento': AppColors.accent,
    'Texto': AppColors.ink,
    'Secundario': AppColors.muted,
    'Lavanda': AppColors.lavender,
    'Hielo': AppColors.ice,
    'Cálido': AppColors.warm,
    'Normal': AppColors.normal,
    'Adicional': AppColors.extra,
    'Doblaje': AppColors.doubleShift,
    'Libre': AppColors.off,
    'Realizado': AppColors.done,
    'Pendiente': AppColors.pending,
    'Selección': AppColors.selected,
    'Barra': AppColors.bar,
    'Línea': AppColors.grid,
  };
  Widget section(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
    child: Text(text, style: AppTypography.section),
  );
  Widget row(
    AppIcons icon,
    Color tile,
    String title,
    String subtitle,
    String status,
    Color color,
  ) => GlassPanel(
    grouped: true,
    radius: AppRadius.row,
    minHeight: AppSpacing.rowHeight,
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Row(
      children: [
        Container(
          width: AppSpacing.iconTile,
          height: AppSpacing.iconTile,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tile,
            borderRadius: BorderRadius.circular(AppRadius.tile),
          ),
          child: icon.draw(),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(title, style: AppTypography.body),
                  Text(
                    status,
                    style: AppTypography.status.copyWith(color: color),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(subtitle, style: AppTypography.subtitle),
            ],
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: AtmosphericBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.xxl,
            AppSpacing.margin,
            AppSpacing.xxl,
          ),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sistema visual', style: AppTypography.title),
                      const SizedBox(height: 6),
                      Text(
                        'Design System Preview',
                        style: AppTypography.subtitle,
                      ),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -6),
                  child: GlassPanel(
                    grouped: true,
                    radius: AppRadius.action,
                    effect: AppGlassEffects.action,
                    padding: EdgeInsets.zero,
                    child: SizedBox.square(
                      dimension: AppSpacing.action,
                      child: Center(child: AppIcons.bell.draw(size: 20)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            GlassPanel(
              grouped: true,
              gradient: AppGradients.hero,
              radius: AppRadius.hero,
              minHeight: AppSpacing.heroHeight,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 135),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            'PRÓXIMA JORNADA',
                            style: AppTypography.tag,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Transform.translate(
                        offset: const Offset(-7, 2),
                        child: AppIcons.clock.draw(size: 29),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Turno adicional', style: AppTypography.hero),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Inter Medium · 16 px', style: AppTypography.highlight),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Cristal · Radio 26 · Borde 1 px',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            section('Jornadas y estados'),
            row(
              AppIcons.sun,
              AppColors.normal,
              'Jornada normal',
              'Verde · #D5F0E0',
              'Realizado',
              AppColors.done,
            ),
            const SizedBox(height: AppSpacing.sm),
            row(
              AppIcons.clock,
              AppColors.extra,
              'Turno adicional',
              'Azul · #DCE7FF',
              'Pendiente',
              AppColors.pending,
            ),
            const SizedBox(height: AppSpacing.sm),
            GlassPanel(
              grouped: true,
              effect: AppGlassEffects.week,
              child: Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/figma/Doblaje.svg',
                    width: 6,
                    height: 6,
                  ),
                  Text('Doblaje', style: AppTypography.body),
                  const CircleAvatar(radius: 6, backgroundColor: AppColors.off),
                  Text('Día libre', style: AppTypography.body),
                ],
              ),
            ),
            section('Iconografía'),
            GlassPanel(
              grouped: true,
              effect: AppGlassEffects.navigation,
              child: Wrap(
                spacing: AppSpacing.xxl,
                runSpacing: AppSpacing.lg,
                alignment: WrapAlignment.spaceEvenly,
                children: [for (final icon in AppIcons.values) icon.draw()],
              ),
            ),
            section('Paleta · ARGB'),
            GlassPanel(
              grouped: true,
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final e in palette.entries)
                    SizedBox(
                      width: 92,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 36,
                            decoration: BoxDecoration(
                              color: e.value,
                              borderRadius: BorderRadius.circular(
                                AppRadius.cell,
                              ),
                            ),
                          ),
                          Text(e.key, style: AppTypography.caption),
                          Text(
                            '#${e.value.toARGB32().toRadixString(16).toUpperCase()}',
                            style: AppTypography.tag,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            section('Inter · Altura 120 %'),
            GlassPanel(
              grouped: true,
              gradient: AppGradients.income,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in AppTypography.sizes.entries)
                    for (final size in entry.value)
                      Text(
                        'Turnia · $size / ${entry.key.value}',
                        style: AppTypography.style(size.toDouble(), entry.key),
                      ),
                ],
              ),
            ),
            section('Cristal y transparencias'),
            Text(
              'Borde blanco 95 % · Desenfoque 4 px · Sin sombra en las tarjetas verificadas',
              style: AppTypography.subtitle,
            ),
            for (final effect in AppGlassEffects.values) ...[
              const SizedBox(height: AppSpacing.sm),
              GlassPanel(
                grouped: true,
                effect: effect,
                child: Text(
                  '${surfaces[effect]} · ${(effect.alpha * 100 / 255).round()} %',
                  style: AppTypography.body,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
