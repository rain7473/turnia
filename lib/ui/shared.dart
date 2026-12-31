import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/controller.dart';
import 'material.dart';
import 'style.dart';

export 'package:flutter_riverpod/flutter_riverpod.dart';

export '../core/controller.dart';
export 'material.dart';
export 'style.dart';

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  const Panel(
    this.child, {
    super.key,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: radius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class Section extends StatelessWidget {
  final String title;
  final Widget? action;
  const Section(this.title, {super.key, this.action});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 17, bottom: 10),
    child: Row(
      children: [
        Expanded(child: Text(title, style: heading)),
        ?action,
      ],
    ),
  );
}

class Empty extends StatelessWidget {
  final String message;
  final IconData icon;
  const Empty(
    this.message, {
    super.key,
    this.icon = Icons.event_available_outlined,
  });
  @override
  Widget build(BuildContext context) => Panel(
    Row(
      children: [
        Icon(icon, color: teal, size: 28),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: muted, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 7});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class DataLine extends StatelessWidget {
  final String name, value;
  final bool bold;
  const DataLine(this.name, this.value, {super.key, this.bold = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(name, style: label)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: bold ? 17 : 14,
              color: bold ? teal : ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class MonthPicker extends StatelessWidget {
  final DateTime current;
  final ValueChanged<DateTime> select;
  const MonthPicker(this.current, this.select, {super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Mes anterior',
        onPressed: current == DateTime(1900)
            ? null
            : () => select(month(current, -1)),
        icon: const Icon(Icons.chevron_left),
      ),
      Expanded(
        child: TextButton(
          onPressed: () async {
            final d = await showDialog<DateTime>(
              context: context,
              builder: (_) => _MonthDialog(current),
            );
            if (d != null && context.mounted) select(d);
          },
          child: Text(monthName(current), style: heading),
        ),
      ),
      IconButton(
        tooltip: 'Mes siguiente',
        onPressed: current == DateTime(2200, 12)
            ? null
            : () => select(month(current, 1)),
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}

class _MonthDialog extends StatefulWidget {
  final DateTime current;
  const _MonthDialog(this.current);
  @override
  State<_MonthDialog> createState() => _MonthDialogState();
}

class _MonthDialogState extends State<_MonthDialog> {
  late int year = widget.current.year;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Mes y año'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: year == 1900 ? null : () => setState(() => year--),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: DropdownButton<int>(
                  value: year,
                  items: [
                    for (int i = 2200; i >= 1900; i--)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (v) => setState(() => year = v!),
                ),
              ),
            ),
            IconButton(
              onPressed: year == 2200 ? null : () => setState(() => year++),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        small,
        for (var row = 0; row < 4; row++)
          Row(
            children: [
              for (int i = 1; i <= 3; i++)
                Expanded(
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pop(context, DateTime(year, 3 * row + i)),
                    child: Text(
                      fmt(
                        DateTime(year, 3 * row + i),
                        'MMM',
                      ).replaceAll('.', ''),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, month(DateTime.now())),
        child: const Text('Mes actual'),
      ),
    ],
  );
}

Future<DateTime?> chooseDate(
  BuildContext context,
  DateTime d, {
  DateTime? last,
}) => showDatePicker(
  context: context,
  initialDate: d,
  firstDate: DateTime(1900),
  lastDate: last ?? DateTime(2200, 12, 31),
);
Future<T?> open<T>(BuildContext context, Widget screen) => Navigator.of(
  context,
  rootNavigator: true,
).push<T>(MaterialPageRoute(builder: (_) => screen));
Future<bool> confirm(
  BuildContext context,
  String title,
  String details, {
  String ok = 'Confirmar',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(details)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(ok),
          ),
        ],
      ),
    ) ??
    false;
void toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
Future<bool> save(
  BuildContext context,
  WidgetRef ref,
  Agenda Function(Agenda a, bool confirmed) transform,
) async {
  final a = ref.read(controllerProvider);
  final controller = ref.read(controllerProvider.notifier);
  try {
    Agenda next;
    try {
      next = transform(a, false);
    } on PaidMonth catch (e) {
      if (!await confirm(
        context,
        'Hay pagos registrados',
        'Se recalculará el saldo de ${e.months.map(monthName).join(', ')}. Se conservarán todos los pagos.',
      )) {
        return false;
      }
      next = transform(a, true);
    }
    await controller.commit(a, next);
    return true;
  } on AlertFailure {
    if (context.mounted) {
      toast(
        context,
        'Datos guardados. Revisa los permisos de avisos en Ajustes.',
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      toast(context, e is Rule ? e.message : 'No se pudo guardar el cambio.');
    }
    return false;
  }
}

class SlotEditor extends StatelessWidget {
  final Slot slot;
  final bool h24;
  final ValueChanged<Slot> changed;
  const SlotEditor(this.slot, this.h24, this.changed, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget field(bool first) {
      final n = first ? slot.start : slot.end;
      return Expanded(
        child: InkWell(
          onTap: () async {
            final t = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: n ~/ 60, minute: n % 60),
              helpText: first ? 'Hora de entrada' : 'Hora de salida',
            );
            if (t == null) return;
            final v = t.hour * 60 + t.minute;
            changed(first ? Slot(v, slot.end) : Slot(slot.start, v));
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: first ? 'Entrada' : 'Salida',
            ),
            child: Text(clock(n, h24)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [field(true), const SizedBox(width: 12), field(false)]),
        small,
        Text(
          '${hours(slot.minutes)}${slot.overnight ? ' · Termina al día siguiente' : ''}',
          style: label,
        ),
      ],
    );
  }
}
