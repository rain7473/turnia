import 'package:intl/intl.dart';

import 'material.dart';
import '../core/agenda.dart';

const teal = Color(0xff006d67),
    ink = Color(0xff142f39),
    muted = Color(0xff516970),
    paper = Color(0xfff4f7f8),
    line = Color(0xffdde7e8),
    orange = Color(0xffc75b03),
    blue = Color(0xff2266cd);
const inset = EdgeInsets.fromLTRB(18, 12, 18, 32),
    gap = SizedBox(height: 14),
    small = SizedBox(height: 8);
const heading = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w700,
  color: ink,
  letterSpacing: -.35,
);
const label = TextStyle(
  fontSize: 13,
  color: muted,
  fontWeight: FontWeight.w500,
);
const radius = BorderRadius.all(Radius.circular(20));
ThemeData get turniaTheme {
  final colors = ColorScheme.fromSeed(seedColor: teal).copyWith(
    primary: teal,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: line,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 25,
        color: ink,
        fontWeight: FontWeight.w700,
        letterSpacing: -.8,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xffcef1e8),
      height: 72,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 50),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 50),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  );
}

extension KindStyle on Kind {
  String get title => [
    'Jornada normal',
    'Turno adicional',
    'Vacaciones',
    'Incapacidad',
    'Día libre',
  ][index];
  Color get color => [
    const Color(0xff168451),
    blue,
    const Color(0xff8345c6),
    const Color(0xffc33142),
    const Color(0xff687384),
  ][index];
  IconData get icon => [
    Icons.work_outline_rounded,
    Icons.more_time_rounded,
    Icons.beach_access_outlined,
    Icons.medical_services_outlined,
    Icons.weekend_outlined,
  ][index];
}

extension StatusLabel on Status {
  String get title => ['Pendiente', 'Realizado', 'Cancelado'][index];
}

extension PayLabel on PayState {
  String get title => [
    'En curso',
    'Pendiente de cobro',
    'Cobrado parcialmente',
    'Cobrado',
  ][index];
}

String cap(String s) => s[0].toUpperCase() + s.substring(1);
String fmt(DateTime d, [String pattern = 'EEE d MMM y']) =>
    cap(DateFormat(pattern, 'es').format(d));
String monthName(DateTime d) => fmt(d, 'MMMM y');
String hours(int m) => '${m ~/ 60} h${m % 60 == 0 ? '' : ' ${m % 60} min'}';
String clock(int v, bool h24) => DateFormat(
  h24 ? 'HH:mm' : 'h:mm a',
  'es',
).format(DateTime(2020, 1, 1, v ~/ 60, v % 60));
String range(Slot s, bool h24) =>
    '${clock(s.start, h24)} – ${clock(s.end, h24)}${s.overnight ? ' (+1 día)' : ''}';
String money(int v, Preferences prefs) => NumberFormat.currency(
  locale: 'es_PA',
  symbol: '${prefs.currency} ',
  decimalDigits: 2,
).format(v / 100);
