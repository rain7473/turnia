import 'dart:async';

import '../../ui/shared.dart';
import '../planner/page.dart';
import '../shifts/cards.dart';
import '../shifts/list.dart';
import '../income/detail.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final now = DateTime.now(), today = date(DateTime.now());
    final week = monday(today);
    final current = a.shifts.where(
      (s) => s.active && s.kind.work && monday(s.day) == week,
    );
    final next = a.shifts.where(
      (s) => s.status == Status.pending && s.kind.work && s.start.isAfter(now),
    );
    final period = a.period(today);
    final due = a.periods.where((v) => v.balance > 0).toList();
    final pay =
        due.where((v) => !v.expected.isBefore(month(today))).firstOrNull ??
        due.firstOrNull;
    Widget upcoming(Shift? s, Kind kind) {
      final color = kind.color;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .09),
          child: Icon(kind.icon, color: color, size: 21),
        ),
        title: Text(
          kind == Kind.normal
              ? 'Próxima jornada normal'
              : 'Próximo turno adicional',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(
          s == null
              ? 'Sin programar'
              : '${fmt(s.day, 'EEE d MMM')} · ${range(s.slot, a.prefs.h24)}',
          style: label,
        ),
        trailing: Icon(
          s == null ? Icons.add : Icons.chevron_right,
          color: teal,
        ),
        onTap: () => open(
          context,
          s == null ? Editor(today, initial: kind) : DayPage(s.day),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: inset,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: teal,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: const EdgeInsets.all(7),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Turnia',
                  style: TextStyle(
                    fontSize: 28,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Ir a hoy',
                  onPressed: () => open(context, DayPage(today)),
                  icon: const Icon(Icons.today_outlined, color: teal),
                ),
              ],
            ),
            gap,
            Text(fmt(today, "EEEE d 'de' MMMM"), style: heading),
            gap,
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Esta semana',
                          style: TextStyle(
                            color: Color(0xffc4eee7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        '${fmt(week, 'd MMM')} – ${fmt(plus(week, 6), 'd MMM')}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  small,
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        hours(current.total((s) => s.minutes)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 32,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        '${current.length} jornadas',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                  gap,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (int i = 0; i < 7; i++)
                        _Day(
                          plus(week, i),
                          i == today.weekday - 1,
                          a.onDay(plus(week, i)),
                        ),
                    ],
                  ),
                ],
              ),
              color: const Color(0xff075b57),
              padding: const EdgeInsets.all(18),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => open(context, Editor(today)),
                    icon: const Icon(Icons.add),
                    label: const Text('Registrar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => open(context, Planner(today)),
                    icon: const Icon(Icons.date_range_outlined, size: 20),
                    label: const Text('Planificar'),
                  ),
                ),
              ],
            ),
            const Section('Hoy'),
            DayList(today),
            const Section('Próximas jornadas'),
            Panel(
              Column(
                children: [
                  upcoming(
                    next.where((s) => !s.extra).firstOrNull,
                    Kind.normal,
                  ),
                  const Divider(height: 1),
                  upcoming(next.where((s) => s.extra).firstOrNull, Kind.extra),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            ),
            Section(
              monthName(today),
              action: TextButton(
                onPressed: () => open(context, ShiftsPage(initial: today)),
                child: const Text('Ver turnos'),
              ),
            ),
            Panel(
              Column(
                children: [
                  DataLine('Turnos realizados', '${period.done.length}'),
                  DataLine('Pendientes', '${period.pending.length}'),
                  const Divider(),
                  DataLine(
                    'Ingresos generados',
                    money(period.generated, a.prefs),
                    bold: true,
                  ),
                ],
              ),
            ),
            const Section('Próximo pago estimado'),
            if (pay == null)
              const Empty(
                'Sin cobros pendientes.',
                icon: Icons.payments_outlined,
              )
            else
              Panel(
                Column(
                  children: [
                    DataLine(
                      monthName(pay.expected),
                      money(pay.balance, a.prefs),
                      bold: true,
                    ),
                    DataLine('Mes trabajado', monthName(pay.worked)),
                  ],
                ),
                onTap: () => open(context, PeriodDetails(pay.worked)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  final DateTime d;
  final bool today;
  final List<Shift> list;
  const _Day(this.d, this.today, this.list);
  @override
  Widget build(BuildContext context) {
    final color = today ? teal : Colors.white;
    return Expanded(
      child: InkWell(
        onTap: () => open(context, DayPage(d)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: today ? Colors.white : null,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            children: [
              Text(
                'LMXJVSD'[d.weekday - 1],
                style: TextStyle(
                  fontSize: 12,
                  color: color.withValues(alpha: .8),
                ),
              ),
              Text(
                '${d.day}',
                style: TextStyle(
                  fontSize: 17,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Dot(
                isDouble(list)
                    ? orange
                    : list.any((s) => s.active)
                    ? today
                          ? teal
                          : const Color(0xff80edce)
                    : Colors.transparent,
                size: 5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DayPage extends ConsumerWidget {
  final DateTime day;
  const DayPage(this.day, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Detalle del día')),
    body: ListView(
      padding: inset,
      children: [
        Text(fmt(day, 'EEEE d MMMM y'), style: heading),
        small,
        Text(
          '${hours(ref.watch(controllerProvider).onDay(day).total((s) => s.minutes))} programadas',
          style: label,
        ),
        gap,
        DayList(day),
        gap,
        FilledButton.icon(
          onPressed: () => open(context, Editor(day)),
          icon: const Icon(Icons.add),
          label: const Text('Registrar jornada'),
        ),
      ],
    ),
  );
}
