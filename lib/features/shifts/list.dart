import '../../ui/shared.dart';
import 'cards.dart';

class ShiftsPage extends ConsumerStatefulWidget {
  final DateTime? initial;
  const ShiftsPage({super.key, this.initial});
  @override
  ConsumerState<ShiftsPage> createState() => _ShiftsPageState();
}

class _ShiftsPageState extends ConsumerState<ShiftsPage> {
  late DateTime current = month(widget.initial ?? DateTime.now());
  Status? filter;
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(controllerProvider);
    final period = a.period(current);
    final list = period.shifts
        .where((s) => filter == null || s.status == filter)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis turnos'),
        actions: [
          IconButton(
            tooltip: 'Registrar turno',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () async {
              final today = date(DateTime.now());
              final d = await open<DateTime>(
                context,
                Editor(
                  month(today) == current ? today : current,
                  initial: Kind.extra,
                ),
              );
              if (d != null && mounted) {
                setState(() {
                  current = month(d);
                  filter = null;
                });
              }
            },
          ),
        ],
      ),
      body: ListView.builder(
        padding: inset,
        itemCount: list.length + 1,
        itemBuilder: (context, i) {
          if (i > 0) return ShiftCard(list[i - 1], showDay: true);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonthPicker(current, (d) => setState(() => current = d)),
              Panel(
                Column(
                  children: [
                    DataLine('Realizados', '${period.done.length}'),
                    DataLine('Pendientes', '${period.pending.length}'),
                    DataLine('Cancelados', '${period.cancelled}'),
                    DataLine(
                      'Horas realizadas',
                      hours(period.done.total((s) => s.minutes)),
                    ),
                    const Divider(),
                    DataLine(
                      'Generado',
                      money(period.generated, a.prefs),
                      bold: true,
                    ),
                  ],
                ),
              ),
              gap,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final v in [null, ...Status.values])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(v == null ? 'Todos' : '${v.title}s'),
                          selected: filter == v,
                          onSelected: (_) => setState(() => filter = v),
                        ),
                      ),
                  ],
                ),
              ),
              gap,
              if (list.isEmpty)
                const Empty('No hay turnos adicionales para esta selección.'),
            ],
          );
        },
      ),
    );
  }
}
