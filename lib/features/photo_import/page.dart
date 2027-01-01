import 'package:flutter/services.dart';

import '../../data/database.dart';
import '../../ui/shared.dart';
import '../google_calendar/service.dart';
import '../google_calendar/store.dart';
import 'domain.dart';

class PhotoImportPage extends ConsumerStatefulWidget {
  const PhotoImportPage({super.key});
  @override
  ConsumerState<PhotoImportPage> createState() => _PhotoImportPageState();
}

class _PhotoImportPageState extends ConsumerState<PhotoImportPage> {
  DateTime period = month(DateTime.now());
  final section = TextEditingController();
  Map<String, ImportAlias> aliases = {};
  List<String> lines = [];
  final selectedLines = <int>{};
  List<ImportRow> rows = [];
  bool busy = false, ready = false;
  TurniaDb? get db {
    final store = ref.read(controllerProvider.notifier).store;
    return store is TurniaDb ? store : null;
  }

  @override
  void initState() {
    super.initState();
    loadAliases();
  }

  Future<void> loadAliases() async {
    try {
      final saved = await db?.integration('ocr_aliases');
      if (mounted) {
        setState(() {
          aliases = {
            for (final e in (saved ?? <String, dynamic>{}).entries)
              e.key: ImportAlias.read(e.value as Json),
          };
          ready = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => ready = true);
        toast(
          context,
          'No se pudieron leer las equivalencias. Puedes configurarlas de nuevo.',
        );
      }
    }
  }

  @override
  void dispose() {
    section.dispose();
    super.dispose();
  }

  Future<void> photo(String source) async {
    if (busy) return;
    if ((rows.isNotEmpty || section.text.isNotEmpty) &&
        !await confirm(
          context,
          '¿Seleccionar otra imagen?',
          'Se descartará la revisión actual, todavía sin guardar.',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      final text = await integrationChannel.invokeMethod<String>('photo', {
        'source': source,
        'dark': Theme.of(context).brightness == Brightness.dark,
      });
      if (text != null && mounted) {
        setState(() {
          lines = text.split('\n').where((s) => s.trim().isNotEmpty).toList();
          selectedLines.clear();
          section.clear();
          rows = [];
          if (lines.isEmpty) {
            toast(
              context,
              'No se reconoció texto. Puedes escribir tu sección o agregar jornadas manualmente.',
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is PlatformException ? e.message ?? 'No se pudo leer la imagen.' : 'La importación de imágenes está disponible en Android. Puedes completar el horario manualmente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> alias() async {
    final value = await open<(String, ImportAlias)>(
      context,
      const _AliasEditor(),
    );
    if (value == null) return;
    final next = {...aliases, value.$1: value.$2};
    await persistAliases(next);
  }

  Future<void> persistAliases(Map<String, ImportAlias> next) async {
    try {
      await db?.putIntegration('ocr_aliases', {
        for (final e in next.entries) e.key: e.value.toJson(),
      });
      if (mounted) setState(() => aliases = next);
    } catch (_) {
      if (mounted) toast(context, 'No se pudieron guardar las equivalencias.');
    }
  }

  Future<void> detect() async {
    if (rows.isNotEmpty &&
        !await confirm(
          context,
          '¿Volver a reconocer el texto?',
          'Se reemplazarán las correcciones de la revisión actual.',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      rows = parseSchedule(section.text, period, aliases);
      final agenda = ref.read(controllerProvider);
      for (final row in rows) {
        if (row.day == null || row.slot == null) continue;
        final regular = agenda.automation.regular(row.day!);
        // Explicit alias types take precedence. Plain hour ranges matching the
        // recurrence can be identified without inventing institution codes.
        if (row.kind == Kind.extra &&
            regular != null &&
            regular.start == row.slot!.start &&
            regular.end == row.slot!.end &&
            !aliases.values.any(
              (a) =>
                  a.slot.start == row.slot!.start &&
                  a.slot.end == row.slot!.end,
            )) {
          row.kind = Kind.normal;
        }
      }
    });
  }

  Future<void> submit() async {
    if (busy) return;
    final selected = rows.where((r) => r.selected).toList();
    try {
      // Validate before requesting confirmation; nothing is written here.
      applyImport(ref.read(controllerProvider), rows, confirmed: true);
    } on Rule catch (e) {
      toast(context, e.message);
      return;
    }
    final warnings = selected
        .expand((r) => importWarnings(ref.read(controllerProvider), rows, r))
        .toSet();
    if (!await confirm(
      context,
      '¿Importar ${selected.length} jornadas revisadas?',
      'Se guardarán en tu agenda local y se actualizarán el calendario, las proyecciones y los avisos.${warnings.isEmpty ? '' : '\n\n${warnings.join('\n')}'}',
      ok: 'Importar',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    final saved = await save(
      context,
      ref,
      (a, confirmed) => applyImport(a, rows, confirmed: confirmed),
    );
    if (mounted) {
      setState(() => busy = false);
      if (saved) {
        toast(context, 'Horario importado.');
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final agenda = ref.watch(controllerProvider);
    return AppScaffold(
      back: true,
      title: 'Importar horario',
      subtitle: 'Fotografía · Reconocimiento local · Revisión',
      children: [
        const Panel(
          Text(
            'Recorta únicamente tu fila o sección. No incluyas información de pacientes. Las fotos y el texto reconocido no se guardan ni se envían a servidores.',
          ),
        ),
        gap,
        if (busy || !ready) const LinearProgressIndicator(),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: busy ? null : () => photo('camera'),
              child: const Text('Cámara'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => photo('gallery'),
              child: const Text('Galería'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => photo('file'),
              child: const Text('Archivo de imagen'),
            ),
          ],
        ),
        const Section('1. Mes y año del horario'),
        MonthPicker(period, (d) => setState(() => period = d)),
        const Text(
          'El mes se aplica a los días sin mes ni año. Las fechas completas se conservan. Cambiar el mes requiere volver a detectar antes de revisar.',
        ),
        const Section('Equivalencias de tu institución'),
        const Text(
          'No hay abreviaturas predefinidas. Configura cada código con su tipo y horas reales.',
        ),
        for (final e in aliases.entries)
          ListTile(
            title: Text('${e.key} · ${e.value.kind.title}'),
            subtitle: Text(range(e.value.slot, agenda.prefs.h24)),
            trailing: IconButton(
              tooltip: 'Eliminar equivalencia',
              icon: const Icon(Icons.delete_outline),
              onPressed: busy
                  ? null
                  : () => persistAliases({...aliases}..remove(e.key)),
            ),
          ),
        SecondaryButton(
          'Agregar o reemplazar equivalencia',
          busy || !ready ? null : alias,
        ),
        const Section('2. Selecciona únicamente tu sección'),
        if (lines.isNotEmpty) ...[
          const Text(
            'Marca tus líneas. No selecciones nombres ni datos de otros trabajadores. Las tablas sin fechas y horas en la misma línea requieren corrección manual.',
          ),
          for (var i = 0; i < lines.length; i++)
            CheckboxListTile(
              title: Text(lines[i]),
              value: selectedLines.contains(i),
              onChanged: busy
                  ? null
                  : (v) => setState(() {
                      if (v == true) {
                        selectedLines.add(i);
                      } else {
                        selectedLines.remove(i);
                      }
                    }),
            ),
          SecondaryButton(
            'Usar estas líneas y descartar el resto',
            busy || selectedLines.isEmpty
                ? null
                : () => setState(() {
                    section.text = [
                      for (var i = 0; i < lines.length; i++)
                        if (selectedLines.contains(i)) lines[i],
                    ].join('\n');
                    lines = [];
                    selectedLines.clear();
                  }),
          ),
        ],
        gap,
        TextField(
          controller: section,
          enabled: !busy,
          minLines: 3,
          maxLines: 12,
          maxLength: 50000,
          decoration: const InputDecoration(
            labelText: 'Tu sección, editable',
            hintText: '5 07:00-15:00\n6 N\n2027-01-07 23:00-07:00',
            helperText: 'Un día y un intervalo HH:mm-HH:mm o código por línea.',
          ),
        ),
        SecondaryButton(
          'Detectar jornadas en este texto',
          busy || !ready ? null : detect,
        ),
        const Section('3. Revisa antes de importar'),
        const Text(
          'Cada registro empieza sin seleccionar. Corrige los datos, marca Revisado y elige Importar. Los conflictos y duplicados deben corregirse o desmarcarse.',
        ),
        for (final row in rows) ...[
          gap,
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(row.warning, style: label),
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final day = await chooseDate(
                            context,
                            row.day ?? period,
                          );
                          if (day != null && mounted) {
                            setState(() {
                              row.day = day;
                              row.reviewed = false;
                            });
                          }
                        },
                  child: Text(
                    row.day == null ? 'Seleccionar fecha' : fmt(row.day!),
                  ),
                ),
                DropdownButtonFormField<Kind>(
                  initialValue: row.kind,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de jornada',
                  ),
                  items: [
                    for (final k in Kind.values)
                      DropdownMenuItem(value: k, child: Text(k.title)),
                  ],
                  onChanged: busy
                      ? null
                      : (k) => setState(() {
                          row.kind = k!;
                          row.reviewed = false;
                        }),
                ),
                gap,
                if (row.slot == null)
                  SecondaryButton(
                    'Completar entrada y salida',
                    busy
                        ? null
                        : () => setState(() {
                            row.slot = agenda.prefs.extra;
                            row.reviewed = false;
                          }),
                  )
                else
                  IgnorePointer(
                    ignoring: busy,
                    child: SlotEditor(
                      row.slot!,
                      agenda.prefs.h24,
                      (s) => setState(() {
                        row.slot = s;
                        row.reviewed = false;
                      }),
                    ),
                  ),
                for (final warning in importWarnings(agenda, rows, row))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(warning, style: label),
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Revisado con el horario original'),
                  value: row.reviewed,
                  onChanged: busy || row.day == null || row.slot == null
                      ? null
                      : (v) => setState(() => row.reviewed = v!),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Importar este registro'),
                  value: row.selected,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => row.selected = v!),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => rows.remove(row)),
                  child: const Text('Eliminar registro'),
                ),
              ],
            ),
            key: ValueKey(row.id),
          ),
        ],
        gap,
        SecondaryButton(
          'Agregar registro manual',
          busy
              ? null
              : () => setState(
                  () => rows.add(
                    ImportRow(
                      warning: 'Registro manual: completa y revisa los datos.',
                    ),
                  ),
                ),
        ),
        gap,
        PrimaryButton(
          'Confirmar importación (${rows.where((r) => r.selected).length})',
          busy ? null : submit,
        ),
      ],
    );
  }
}

class _AliasEditor extends StatefulWidget {
  const _AliasEditor();
  @override
  State<_AliasEditor> createState() => _AliasEditorState();
}

class _AliasEditorState extends State<_AliasEditor> {
  String code = '';
  Kind kind = Kind.extra;
  Slot slot = const Slot(420, 900);
  @override
  Widget build(BuildContext context) => AppScaffold(
    back: true,
    title: 'Equivalencia',
    children: [
      TextFormField(
        decoration: const InputDecoration(labelText: 'Código institucional'),
        maxLength: 16,
        onChanged: (v) => code = v.trim().toUpperCase(),
      ),
      gap,
      DropdownButtonFormField<Kind>(
        initialValue: kind,
        items: [
          for (final k in Kind.values)
            DropdownMenuItem(value: k, child: Text(k.title)),
        ],
        onChanged: (v) => setState(() => kind = v!),
      ),
      gap,
      SlotEditor(slot, true, (s) => setState(() => slot = s)),
      gap,
      PrimaryButton('Guardar equivalencia', () {
        try {
          check(
            RegExp(r'^[A-ZÁÉÍÓÚÑ0-9_+]{1,16}$').hasMatch(code),
            'Usa un código de 1 a 16 letras, números, + o _.',
          );
          slot.validate();
          Navigator.pop(context, (code, ImportAlias(kind, slot)));
        } on Rule catch (e) {
          toast(context, e.message);
        }
      }),
    ],
  );
}
