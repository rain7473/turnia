import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../data/backup.dart';
import '../../ui/shared.dart';
import '../automation/page.dart';
import '../notifications/settings.dart';
import '../planner/page.dart';
import '../photo_import/page.dart';
import '../google_calendar/page.dart';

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

  Future<void> _setReminder(
    BuildContext context,
    WidgetRef ref,
    bool enabled, {
    required bool before,
  }) async {
    if (enabled) {
      try {
        final allowed = await ref
            .read(controllerProvider.notifier)
            .alerts
            .request();
        if (!context.mounted) return;
        if (!allowed) {
          toast(
            context,
            'Activa las notificaciones de Turnia en los ajustes de Android.',
          );
          return;
        }
      } catch (_) {
        if (context.mounted) {
          toast(context, 'No se pudo activar el recordatorio.');
        }
        return;
      }
    }

    if (!context.mounted) return;
    await save(context, ref, (agenda, _) {
      final p = agenda.prefs;
      return agenda.copy(
        prefs: Preferences(
          appearance: p.appearance,
          normalLeadsOverride: p.normalLeads,
          extraLeadsOverride: p.extraLeads,
          paymentLeadsOverride: p.paymentLeads,
          rate: p.rate,
          delay: p.delay,
          currency: p.currency,
          normal: p.normal,
          extra: p.extra,
          h24: p.h24,
          lead: p.lead,
          payLead: p.payLead,
          normalAlert: p.normalAlert,
          payAlert: p.payAlert,
          extraAlert: before ? enabled : p.extraAlert,
          confirmAlert: before ? p.confirmAlert : enabled,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.watch(controllerProvider);
    final p = agenda.prefs;
    void edit(int section) => open(context, PrefsPage(section));
    final delayText = switch (p.delay) {
      0 => 'Durante el mismo mes',
      1 => '1 mes después del período',
      _ => '${p.delay} meses después del período',
    };

    Widget price(String title, String value, TextStyle style) => _SettingsRow(
      onTap: () => edit(0),
      height: 64,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.subtitle),
          const SizedBox(height: 6),
          Text(value, style: style),
        ],
      ),
    );

    Widget schedule(String title, Color color, Slot slot) => _SettingsRow(
      onTap: () => edit(1),
      height: 50,
      trailing: const SizedBox(width: AppSpacing.xs),
      child: Row(
        children: [
          Dot(color, size: AppSpacing.sm),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title, style: AppTypography.style(13, FontWeight.w500)),
                Text(range(slot, p.h24), style: _itemStyle),
              ],
            ),
          ),
        ],
      ),
    );

    return AppScaffold(
      title: 'Ajustes',
      subtitle: 'Personaliza tu calendario',
      children: [
        Panel(
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Importar horario desde una fotografía'),
            subtitle: const Text('OCR local con revisión antes de guardar'),
            trailing: AppIcons.right.draw(),
            onTap: () => open(context, const PhotoImportPage()),
          ),
        ),
        gap,
        SecondaryButton(
          'Google Calendar',
          () => open(context, const GoogleCalendarPage()),
        ),
        gap,
        Text('Pagos por turno', style: AppTypography.section),
        small,
        _SettingsGroup([
          price(
            'Tarifa y cobros',
            money(p.rate, p),
            AppTypography.style(19, FontWeight.w700),
          ),
          price('Plazo estimado de pago', delayText, _itemStyle),
        ]),
        const SizedBox(height: AppSpacing.margin),
        Text('Horarios habituales', style: AppTypography.section),
        small,
        _SettingsGroup([
          schedule('Normal', Kind.normal.color, p.normal),
          schedule('Turno', Kind.extra.color, p.extra),
        ]),
        const SizedBox(height: AppSpacing.margin),
        Text('Notificaciones', style: AppTypography.section),
        small,
        _SettingsGroup([
          _PreferenceSwitch(
            'Recordar antes del turno',
            p.extraAlert,
            (value) => _setReminder(context, ref, value, before: true),
          ),
          _PreferenceSwitch(
            'Confirmar turnos realizados',
            p.confirmAlert,
            (value) => _setReminder(context, ref, value, before: false),
          ),
        ]),
        const SizedBox(height: AppSpacing.xl),
        _SettingsGroup([
          _SettingsRow(
            onTap: () => export(context, agenda, true),
            child: Text('Exportar calendario e ingresos', style: _itemStyle),
          ),
          _SettingsRow(
            onTap: () => export(context, agenda, false),
            child: Text('Crear copia de seguridad', style: _itemStyle),
          ),
        ]),
        const SizedBox(height: AppSpacing.xl),
        Panel(
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Perfil y planificación automática'),
            subtitle: Text(
              agenda.automation.completed
                  ? 'Horario, días libres, feriados y confirmación'
                  : 'Completa tus nuevas preferencias',
            ),
            trailing: AppIcons.right.draw(),
            onTap: () => open(context, const SetupPage()),
          ),
        ),
        gap,
        SecondaryButton(
          'Apariencia y notificaciones',
          () => open(context, const NativeSettings()),
        ),
        const Section('Más opciones'),
        _SettingsGroup([
          _SettingsRow(
            onTap: () => edit(2),
            child: Text('Recordatorios y anticipación', style: _itemStyle),
          ),
          _SettingsRow(
            onTap: () => restore(context, ref),
            child: Text('Restaurar copia', style: _itemStyle),
          ),
        ]),
        small,
        Text(
          'Los archivos incluyen tus observaciones y no están cifrados. Guárdalos en una ubicación privada.',
          style: AppTypography.caption,
        ),
        Section(
          'Plantillas semanales',
          action: GlassIconButton(
            AppIcons.plus,
            'Nueva plantilla',
            () => open(context, Planner(DateTime.now())),
          ),
        ),
        if (agenda.plans.isEmpty)
          Panel(
            Text(
              'Guarda un horario desde el planificador para volver a usarlo.',
              style: AppTypography.subtitle,
            ),
            onTap: () => open(context, Planner(DateTime.now())),
          )
        else
          _SettingsGroup([
            for (final plan in agenda.plans)
              _SettingsRow(
                onTap: () => open(context, Planner(DateTime.now(), plan: plan)),
                trailing: IconButton(
                  tooltip: 'Eliminar plantilla',
                  icon: AppIcons.trash.draw(size: 20, color: AppColors.danger),
                  onPressed: () async {
                    if (await confirm(
                          context,
                          '¿Eliminar plantilla?',
                          plan.name,
                        ) &&
                        context.mounted) {
                      await save(
                        context,
                        ref,
                        (a, _) => a.copy(
                          plans: a.plans.where((item) => item != plan).toList(),
                        ),
                      );
                    }
                  },
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.name, style: _itemStyle),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${plan.days.length} jornadas · ${hours(plan.minutes)}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
          ]),
      ],
    );
  }
}

final _itemStyle = AppTypography.style(14, FontWeight.w600);

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => GlassPanel(
    grouped: true,
    padding: EdgeInsets.zero,
    effect: AppGlassEffects.chart,
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.grid,
                indent: AppSpacing.lg,
                endIndent: AppSpacing.lg,
              ),
            rows[i],
          ],
        ],
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.child,
    required this.onTap,
    this.trailing,
    this.height = 51,
  });
  final Widget child;
  final VoidCallback onTap;
  final Widget? trailing;
  final double height;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(child: child),
            const SizedBox(width: AppSpacing.sm),
            trailing ?? AppIcons.right.draw(size: 18),
          ],
        ),
      ),
    ),
  );
}

class _PreferenceSwitch extends StatelessWidget {
  const _PreferenceSwitch(this.label, this.value, this.onChanged);
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 51),
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    label,
                    style: AppTypography.style(14, FontWeight.w500),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Transform.scale(
                scale: .82,
                child: Switch(value: value, onChanged: onChanged),
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
  bool submitting = false;

  Future<void> submit() async {
    if (submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => submitting = true);
    try {
      final next = Preferences(
        appearance: p.appearance,
        normalLeadsOverride: p.normalLeads,
        extraLeadsOverride: p.extraLeads,
        paymentLeadsOverride: p.paymentLeads,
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
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      String title,
      String value,
      ValueChanged<String> update, {
      TextInputType keyboard = TextInputType.number,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.subtitle),
          small,
          Semantics(
            label: title,
            child: TextFormField(
              initialValue: value,
              onChanged: update,
              keyboardType: keyboard,
              style: _itemStyle,
              textCapitalization: keyboard == TextInputType.text
                  ? TextCapitalization.characters
                  : TextCapitalization.none,
              autocorrect: false,
            ),
          ),
        ],
      ),
    );

    Widget toggle(String title, bool current, ValueChanged<bool> update) =>
        _PreferenceSwitch(
          title,
          current,
          (value) => setState(() => update(value)),
        );

    return AppScaffold(
      back: true,
      title: const [
        'Tarifa y cobros',
        'Horarios habituales',
        'Recordatorios',
      ][widget.section],
      children: [
        if (widget.section == 0) ...[
          field(
            'Importe por turno',
            rate,
            (v) => rate = v,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          field(
            'Moneda (3 letras)',
            currency,
            (v) => currency = v,
            keyboard: TextInputType.text,
          ),
          field('Retraso en meses (0 a 120)', delay, (v) => delay = v),
          Panel(
            Text(
              'Los cambios de tarifa solo afectan a los turnos nuevos. El plazo se cuenta desde el mes trabajado.',
              style: AppTypography.subtitle,
            ),
          ),
        ] else if (widget.section == 1) ...[
          _SettingsGroup([toggle('Formato de 24 horas', h24, (v) => h24 = v)]),
          const Section('Jornada normal'),
          SlotEditor(normal, h24, (v) => setState(() => normal = v)),
          const Section('Turno adicional'),
          SlotEditor(extra, h24, (v) => setState(() => extra = v)),
        ] else ...[
          _SettingsGroup([
            toggle('Jornada normal', normalAlert, (v) => normalAlert = v),
            toggle('Turno adicional', extraAlert, (v) => extraAlert = v),
            toggle(
              'Confirmar al terminar el turno',
              confirmAlert,
              (v) => confirmAlert = v,
            ),
          ]),
          gap,
          field('Minutos de anticipación (0 a 10080)', lead, (v) => lead = v),
          _SettingsGroup([
            toggle('Mes de cobro próximo', payAlert, (v) => payAlert = v),
          ]),
          gap,
          field(
            'Días antes del mes de cobro (0 a 31)',
            payLead,
            (v) => payLead = v,
          ),
          Panel(
            Text(
              'La confirmación se programa cinco minutos después de la salida. Los avisos de cobro toman como referencia el día 1 a las 09:00. Android puede retrasarlos para ahorrar batería.',
              style: AppTypography.subtitle,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton('Guardar ajustes', submitting ? null : submit),
      ],
    );
  }
}
