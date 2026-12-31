import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../data/backup.dart';
import '../../ui/shared.dart';
import '../planner/page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  Future<void> export(BuildContext context, Agenda a, bool csv) async {
    try {
      final path = await FilePicker.saveFile(
        fileName: 'Turnia-${keyDate(DateTime.now())}.${csv ? 'csv' : 'json'}',
        bytes: utf8.encode(csv ? Backup.csv(a) : Backup.encode(a)),
        mimeType: csv ? 'text/csv' : 'application/json',
      );
      if (context.mounted && path != null) toast(context, 'Archivo guardado.');
    } catch (_) {
      if (context.mounted) toast(context, 'No se pudo guardar el archivo.');
    }
  }

  Future<void> restore(BuildContext context, WidgetRef ref) async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final a = Backup.decode(utf8.decode(await file.readAsBytes()));
      if (!context.mounted ||
          !await confirm(
            context,
            '¿Restaurar esta copia?',
            'Se reemplazarán todos los datos locales por ${a.shifts.length} jornadas, ${a.payments.length} pagos, ${a.plans.length} plantillas y los ajustes de la copia.',
            ok: 'Restaurar',
          )) {
        return;
      }
      if (context.mounted &&
          await save(context, ref, (_, _) => a) &&
          context.mounted) {
        toast(context, 'Copia restaurada.');
      }
    } catch (e) {
      if (context.mounted) {
        toast(context, e is Rule ? e.message : 'No se pudo leer la copia.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(controllerProvider);
    final p = a.prefs;
    Widget option(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback tap,
    ) => ListTile(
      leading: Icon(icon, color: teal),
      title: Text(title),
      subtitle: Text(subtitle, style: label),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: inset,
        children: [
          Panel(
            Column(
              children: [
                option(
                  Icons.payments_outlined,
                  'Tarifa y cobros',
                  '${money(p.rate, p)} · ${p.delay} meses de retraso',
                  () => open(context, const PrefsPage(0)),
                ),
                option(
                  Icons.schedule_outlined,
                  'Horarios habituales',
                  p.h24 ? 'Formato de 24 horas' : 'Formato de 12 horas',
                  () => open(context, const PrefsPage(1)),
                ),
                option(
                  Icons.notifications_none_rounded,
                  'Recordatorios',
                  p.notifications ? 'Activados' : 'Desactivados',
                  () => open(context, const PrefsPage(2)),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
          ),
          Section(
            'Plantillas semanales',
            action: IconButton(
              tooltip: 'Nueva plantilla',
              onPressed: () => open(context, Planner(DateTime.now())),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ),
          if (a.plans.isEmpty)
            const Empty(
              'Guarda un horario desde el planificador para volver a usarlo.',
              icon: Icons.bookmark_border,
            ),
          for (final v in a.plans) ...[
            Panel(
              ListTile(
                title: Text(v.name),
                subtitle: Text(
                  '${v.days.length} jornadas · ${hours(v.minutes)}',
                ),
                onTap: () => open(context, Planner(DateTime.now(), plan: v)),
                trailing: IconButton(
                  tooltip: 'Eliminar plantilla',
                  onPressed: () async {
                    if (await confirm(
                          context,
                          '¿Eliminar plantilla?',
                          v.name,
                        ) &&
                        context.mounted) {
                      await save(
                        context,
                        ref,
                        (a, c) => a.copy(
                          plans: a.plans.where((item) => item != v).toList(),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
              padding: EdgeInsets.zero,
            ),
            small,
          ],
          const Section('Datos locales'),
          Panel(
            Column(
              children: [
                option(
                  Icons.table_view_outlined,
                  'Exportar datos',
                  'Jornadas y pagos en CSV',
                  () => export(context, a, true),
                ),
                option(
                  Icons.save_alt_outlined,
                  'Crear copia de seguridad',
                  'Respaldo completo en JSON',
                  () => export(context, a, false),
                ),
                option(
                  Icons.restore_outlined,
                  'Restaurar copia',
                  'Reemplaza los datos de este dispositivo',
                  () => restore(context, ref),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
          ),
          gap,
          const Text(
            'Los archivos incluyen tus observaciones y no están cifrados. Guárdalos en una ubicación privada.',
            style: label,
          ),
        ],
      ),
    );
  }
}

class PrefsPage extends ConsumerStatefulWidget {
  final int section;
  const PrefsPage(this.section, {super.key});
  @override
  ConsumerState<PrefsPage> createState() => _PrefsPageState();
}

class _PrefsPageState extends ConsumerState<PrefsPage> {
  late final p = ref.read(controllerProvider).prefs;
  late String rate = decimal(p.rate),
      currency = p.currency,
      delay = p.delay.toString(),
      lead = p.lead.toString(),
      payLead = p.payLead.toString();
  late bool h24 = p.h24,
      normalAlert = p.normalAlert,
      extraAlert = p.extraAlert,
      confirmAlert = p.confirmAlert,
      payAlert = p.payAlert;
  late Slot normal = p.normal, extra = p.extra;
  Future<void> submit() async {
    try {
      final next = Preferences(
        rate: cents(rate),
        currency: currency.trim().toUpperCase(),
        delay: int.tryParse(delay) ?? -1,
        h24: h24,
        normal: normal,
        extra: extra,
        lead: int.tryParse(lead) ?? -1,
        payLead: int.tryParse(payLead) ?? -1,
        normalAlert: normalAlert,
        extraAlert: extraAlert,
        confirmAlert: confirmAlert,
        payAlert: payAlert,
      );
      next.validate();
      if (next.currency != p.currency &&
          !await confirm(
            context,
            '¿Cambiar moneda?',
            'Se mostrará ${next.currency} en toda la agenda sin convertir los importes guardados.',
          )) {
        return;
      }
      if (!mounted) return;
      if (widget.section == 2 &&
          next.notifications &&
          !await ref.read(controllerProvider.notifier).alerts.request()) {
        throw const Rule(
          'Android no ha autorizado los avisos. Revisa el permiso en Ajustes del sistema.',
        );
      }
      if (mounted &&
          await save(context, ref, (a, c) => a.copy(prefs: next)) &&
          mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is Rule ? e.message : 'No se pudo activar el recordatorio.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      String title,
      String value,
      ValueChanged<String> update, {
      bool text = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        initialValue: value,
        onChanged: update,
        keyboardType: text
            ? TextInputType.text
            : const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: title),
      ),
    );
    Widget toggle(String title, bool v, ValueChanged<bool> update) =>
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          value: v,
          onChanged: (x) => setState(() => update(x)),
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          [
            'Tarifa y cobros',
            'Horarios habituales',
            'Recordatorios',
          ][widget.section],
        ),
      ),
      body: ListView(
        padding: inset,
        children: [
          if (widget.section == 0) ...[
            field('Importe por turno', rate, (v) => rate = v),
            field(
              'Moneda (3 letras)',
              currency,
              (v) => currency = v,
              text: true,
            ),
            field('Retraso en meses (0 a 120)', delay, (v) => delay = v),
            const Text(
              'Los cambios de tarifa solo afectan a los turnos nuevos. El plazo se cuenta desde el mes trabajado.',
              style: label,
            ),
          ] else if (widget.section == 1) ...[
            toggle('Formato de 24 horas', h24, (v) => h24 = v),
            const Section('Jornada normal'),
            SlotEditor(normal, h24, (v) => setState(() => normal = v)),
            const Section('Turno adicional'),
            SlotEditor(extra, h24, (v) => setState(() => extra = v)),
          ] else ...[
            toggle('Jornada normal', normalAlert, (v) => normalAlert = v),
            toggle('Turno adicional', extraAlert, (v) => extraAlert = v),
            small,
            field('Minutos de anticipación (0 a 10080)', lead, (v) => lead = v),
            toggle(
              'Confirmar al terminar el turno',
              confirmAlert,
              (v) => confirmAlert = v,
            ),
            toggle('Mes de cobro próximo', payAlert, (v) => payAlert = v),
            small,
            field(
              'Días antes del mes de cobro (0 a 31)',
              payLead,
              (v) => payLead = v,
            ),
            const Text(
              'La confirmación se programa cinco minutos después de la salida. Los avisos de cobro toman como referencia el día 1 a las 09:00. Android puede retrasarlos para ahorrar batería.',
              style: label,
            ),
          ],
          gap,
          FilledButton(onPressed: submit, child: const Text('Guardar ajustes')),
        ],
      ),
    );
  }
}
