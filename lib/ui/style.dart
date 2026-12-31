import 'package:intl/intl.dart';

import 'material.dart';
import '../core/agenda.dart';

import 'design/tokens.dart';

const teal = AppColors.primary,
    ink = AppColors.ink,
    muted = AppColors.muted,
    paper = AppColors.modal,
    line = AppColors.grid,
    orange = AppColors.orange,
    blue = AppColors.pending;
const inset = EdgeInsets.fromLTRB(22, 16, 22, 32),
    gap = SizedBox(height: 14),
    small = SizedBox(height: 8);
const heading = TextStyle(
  fontFamily: 'Inter',
  fontSize: 18,
  fontWeight: FontWeight.w600,
  height: 1.2,
  color: ink,
  letterSpacing: 0,
);
const label = TextStyle(
  fontFamily: 'Inter',
  fontSize: 13,
  fontWeight: FontWeight.w500,
  height: 1.2,
  color: muted,
  letterSpacing: 0,
);
const radius = BorderRadius.all(Radius.circular(AppRadius.panel));
ThemeData get turniaTheme => AppTheme.light;

extension KindStyle on Kind {
  String get title => [
    'Jornada normal',
    'Turno adicional',
    'Vacaciones',
    'Incapacidad',
    'Día libre',
  ][index];
  Color get color => const [
    AppColors.normalMark,
    AppColors.extraMark,
    AppColors.vacationText,
    AppColors.danger,
    AppColors.offMark,
  ][index];
  Color get tint => const [
    AppColors.normal,
    AppColors.extra,
    AppColors.purple,
    AppColors.red,
    AppColors.off,
  ][index];
  AppIcons get glyph => const [
    AppIcons.sun,
    AppIcons.clock,
    AppIcons.umbrella,
    AppIcons.heart,
    AppIcons.moon,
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
  locale: 'en_US',
  symbol: prefs.currency == 'USD' ? r'$' : '${prefs.currency} ',
  decimalDigits: 2,
).format(v / 100);
String compactMoney(int v, Preferences prefs) {
  final formatted = money(v, prefs);
  return formatted.endsWith('.00')
      ? formatted.substring(0, formatted.length - 3)
      : formatted;
}
