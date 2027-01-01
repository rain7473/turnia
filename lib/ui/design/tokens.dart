import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

import '../material.dart';

abstract final class AppColors {
  static bool dark = false;
  static Color fill(Color c) {
    if (!dark) return c;
    if (c == normal) return const Color(0xff214b3d);
    if (c == extra) return const Color(0xff283e68);
    if (c == doubleShift) return const Color(0xff67492e);
    if (c == purple) return const Color(0xff503869);
    if (c == red) return const Color(0xff653447);
    if (c == off || c == selected || c == white || c == field) {
      return const Color(0xff303a55);
    }
    return c;
  }

  static Color text(Color c) {
    if (!dark) return c;
    if (c == ink || c == icon) return const Color(0xfff0efff);
    if (c == muted) return const Color(0xffbbc2d9);
    if (c == done || c == normalMark) return const Color(0xff88d4aa);
    if (c == pending || c == extraMark) return const Color(0xff9cbfff);
    if (c == orange || c == doubleMark) return const Color(0xfff8bb82);
    if (c == danger) return const Color(0xffffa6bc);
    if (c == accent || c == primary) return const Color(0xffb9a8ff);
    return c;
  }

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
  static const orange = Color(0xff9b4a0c),
      danger = Color(0xffa52842),
      purple = Color(0xffe9dffd),
      red = Color(0xffffdde4),
      success = done,
      vacationText = Color(0xff7543a5),
      normalMark = Color(0xff478565),
      extraMark = Color(0xff3f61ac),
      doubleMark = Color(0xffc66619),
      offMark = Color(0xff8d92a6),
      field = Color(0xbfffffff),
      modal = Color(0xfff9f8ff),
      overlay = Color(0x30202334);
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
    color: AppColors.text(color),
  );
  static TextStyle get title => style(30, FontWeight.w700);
  static TextStyle get hero => style(24, FontWeight.w700);
  static TextStyle get section => style(18, FontWeight.w600);
  static TextStyle get body => style(15, FontWeight.w600);
  static TextStyle get subtitle => style(13, FontWeight.w500, AppColors.muted);
  static TextStyle get caption => style(12, FontWeight.w500, AppColors.muted);
  static TextStyle get tag => style(11, FontWeight.w600, AppColors.accent);
  static TextStyle get highlight =>
      style(16, FontWeight.w500, AppColors.accent);
  static TextStyle get status => style(11, FontWeight.w600);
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
  static const primary = [
    BoxShadow(color: Color(0x386650d9), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

abstract final class AppGradients {
  // The exported ellipses, without the SVG filter margins.
  static const auras = [
    (Rect.fromLTWH(112, -85, 370, 300), Color(0x6ebeb1f2), 32.0),
    (Rect.fromLTWH(-133, 214, 280, 380), Color(0x8ad0e9f6), 30.0),
    (Rect.fromLTWH(105, 559, 350, 260), Color(0x59f6dbd2), 34.0),
  ];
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
  history(0xa6),
  period(0xa3),
  summary(0x9e),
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
  repeat,
  check,
  edit,
  trash,
  more,
  copy,
  bookmark,
  x,
  chevronDown('chevron-down'),
  move,
  moon,
  alert,
  heart,
  umbrella;

  const AppIcons([this.file]);
  final String? file;
  Widget draw({double size = 24, Color color = AppColors.icon}) =>
      SvgPicture.asset(
        'assets/icons/${file ?? name}.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(AppColors.text(color), BlendMode.srcIn),
        excludeFromSemantics: true,
      );
}

abstract final class AppMotion {
  static const duration = Duration(milliseconds: 180);
  static const curve = Curves.easeOutCubic;
  static Duration of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

abstract final class AppTheme {
  static ThemeData get dark => light.copyWith(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.transparent,
    filledButtonTheme: light.filledButtonTheme,
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xffc5baff),
        backgroundColor: const Color(0xff303a55),
      ),
    ),
    colorScheme: const ColorScheme.dark(
      primary: Color(0xffb9a8ff),
      surface: Color(0xff242d46),
    ),
    inputDecorationTheme: light.inputDecorationTheme.copyWith(
      fillColor: const Color(0xb32b3451),
    ),
    textTheme: light.textTheme.apply(
      bodyColor: const Color(0xfff0efff),
      displayColor: const Color(0xfff0efff),
    ),
    dialogTheme: light.dialogTheme.copyWith(
      backgroundColor: const Color(0xff242d46),
    ),
    bottomSheetTheme: light.bottomSheetTheme.copyWith(
      backgroundColor: const Color(0xff242d46),
    ),
    switchTheme: light.switchTheme,
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: Color(0xff242d46),
    ),
  );
  static ThemeData get light {
    final previous = AppColors.dark;
    AppColors.dark = false;
    try {
      return _light;
    } finally {
      AppColors.dark = previous;
    }
  }

  static ThemeData get _light => ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: InkSparkle.splashFactory,
    dividerColor: AppColors.grid,
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => AppIcons.left.draw(),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppTypography.hero,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.modal,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.hero),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.modal,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: AppTypography.section,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.action),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.grid,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.field,
      labelStyle: AppTypography.subtitle,
      hintStyle: AppTypography.subtitle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 49),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        side: BorderSide.none,
        minimumSize: const Size(44, 49),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: AppTypography.style(13, FontWeight.w600),
        foregroundColor: AppColors.accent,
      ),
    ),
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.accent,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      error: AppColors.danger,
      outlineVariant: AppColors.grid,
      surface: AppColors.modal,
      primaryContainer: AppColors.selected,
      onPrimaryContainer: AppColors.accent,
    ),
    textTheme: TextTheme(
      headlineLarge: AppTypography.title,
      titleLarge: AppTypography.hero,
      titleMedium: AppTypography.section,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.style(14, FontWeight.w500),
      bodySmall: AppTypography.caption,
    ),
  );
}
