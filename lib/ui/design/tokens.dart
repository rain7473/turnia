import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

import '../material.dart';

abstract final class AppColors {
  static const primary = Color(0xff6650d9),
      accent = Color(0xff4933ac),
      ink = Color(0xff202334),
      muted = Color(0xff666a80),
      icon = Color(0xff1e1e1e),
      white = Colors.white;
  static const lavender = Color(0xffdad6fa),
      ice = Color(0xffeaf3f7),
      warm = Color(0xfff9f4ee);
  static const normal = Color(0xffd5f0e0),
      extra = Color(0xffdce7ff),
      doubleShift = Color(0xfffce6d1),
      off = Color(0xffe7e9f0),
      done = Color(0xff36795c),
      pending = Color(0xff4364a8);
  static const selected = Color(0xede3ddfb),
      grid = Color(0x8ccfd0e2),
      bar = Color(0xd4b5a9ef);
  static const border = Color(0xf2ffffff);
}

abstract final class AppTypography {
  static TextStyle style(
    double size,
    FontWeight weight, [
    Color color = AppColors.ink,
  ]) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    fontVariations: [ui.FontVariation('wght', weight.value.toDouble())],
    height: 1.2,
    letterSpacing: 0,
    color: color,
  );
  static final title = style(30, FontWeight.w700),
      hero = style(24, FontWeight.w700),
      section = style(18, FontWeight.w600),
      body = style(15, FontWeight.w600),
      subtitle = style(13, FontWeight.w500, AppColors.muted),
      caption = style(12, FontWeight.w500, AppColors.muted),
      tag = style(11, FontWeight.w600, AppColors.accent),
      highlight = style(16, FontWeight.w500, AppColors.accent),
      status = style(11, FontWeight.w600);
  static final sizes = {
    FontWeight.w500: [10, 11, 12, 13, 14, 16],
    FontWeight.w600: [10, 11, 12, 13, 14, 15, 18],
    FontWeight.w700: [12, 17, 18, 24, 30, 32],
  };
}

abstract final class AppSpacing {
  static const reference = Size(390, 844),
      margin = 22.0,
      navMargin = 20.0,
      heroInset = 16.0,
      rowInset = 12.0,
      action = 42.0,
      iconTile = 47.0,
      heroHeight = 146.0,
      rowHeight = 76.0;
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 20.0, xxl = 24.0;
}

abstract final class AppRadius {
  static const bar = 7.0,
      cell = 10.0,
      pill = 12.0,
      action = 14.0,
      segment = 15.0,
      tile = 16.0,
      row = 20.0,
      panel = 24.0,
      hero = 26.0,
      frame = 32.0;
}

abstract final class AppShadows {
  // Figma 5:34 and the other inspected glass cards have no drop shadow.
  static const glass = <BoxShadow>[];
}

abstract final class AppGradients {
  static const hero = LinearGradient(
        colors: [Color(0xd9f7f5ff), Color(0xd9d0c7fb)],
      ),
      income = LinearGradient(colors: [Color(0xf0f9f5ff), Color(0xccd2c9f8)]);
  // Convert the projected CSS gradient line into Flutter's box coordinates.
  static LinearGradient atmosphere(Size size) {
    const angle = 107.58124749437991 * math.pi / 180;
    final dx = math.sin(angle), dy = -math.cos(angle);
    final length = dx.abs() * size.width + dy.abs() * size.height;
    final end = Alignment(dx * length / size.width, dy * length / size.height);
    return LinearGradient(
      begin: -end,
      end: end,
      colors: const [AppColors.lavender, AppColors.ice, AppColors.warm],
      stops: const [0, .41525, .84746],
    );
  }
}

enum AppGlassEffects {
  segment(0x70),
  week(0x99),
  history(0x9e),
  period(0xa3),
  summary(0xa6),
  day(0xa8),
  chart(0xb0),
  action(0xba),
  row(0xbf),
  navigation(0xc9);

  const AppGlassEffects(this.alpha);
  final int alpha;
  Color get fill => AppColors.white.withAlpha(alpha);
  static const blur = 4.0, border = 1.0;
  static final filter = ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2);
}

enum AppIcons {
  bell,
  clock,
  sun,
  home,
  calendar,
  list,
  barChart('bar-chart'),
  settings,
  plus,
  left('chevron-left'),
  right('chevron-right'),
  repeat;

  const AppIcons([this.file]);
  final String? file;
  Widget draw({double size = 24, Color color = AppColors.icon}) =>
      SvgPicture.asset(
        'assets/icons/${file ?? name}.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        excludeFromSemantics: true,
      );
}

abstract final class AppMotion {
  // Static reference. No additional motion until a transition is specified.
  static const duration = Duration.zero;
}

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.accent,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
    ),
    textTheme: TextTheme(
      headlineLarge: AppTypography.title,
      titleLarge: AppTypography.hero,
      titleMedium: AppTypography.section,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.subtitle,
      bodySmall: AppTypography.caption,
    ),
  );
}
