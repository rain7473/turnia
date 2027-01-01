# Turnia

Agenda Android en español para jornadas, turnos adicionales y cobros. Funciona localmente sin cuenta ni servidor y ofrece sincronización opcional con Google Calendar. El proyecto se centra en Android. Las pantallas comparten el tema de cristal esmerilado, Inter y la navegación flotante de cinco secciones.

## Primer uso

1. En **Ajustes → Tarifa y cobros** introduce el importe de cada adicional. La tarifa inicial es cero porque todavía no se ha definido un importe. La moneda inicial es USD y el plazo es de dos meses.
2. En **Horarios habituales** revisa las franjas propuestas de 07:00 a 15:00 y de 15:00 a 23:00. Elige formato de 12 o 24 horas.
3. Desde **Inicio** registra una jornada o planifica una semana. Al elegir ambos horarios en un día se forma un doblaje. Pulsa Horario habitual para aplicar plantillas. También puedes guardar la semana como plantilla debajo del resumen.
4. Desde **Calendario** pulsa la cabecera para saltar a una fecha, desliza para cambiar de período o alterna Mes y Semana. El detalle del día aparece debajo del calendario. También se abre desde los días de Inicio.
5. En **Turnos** pulsa el mes para elegir mes y año. Confirma los turnos realizados. Tocar una tarjeta abre un menú que permite editar, mover, cancelar, volver a pendiente, ver el historial o eliminar. Un turno activo puede intercambiar su fecha con otro.
6. En **Ingresos** pulsa una barra para consultar el mes. En los períodos por mes trabajado, abre el detalle para registrar el importe y la fecha de un pago parcial o completar el saldo. Pulsa el título del gráfico para alternar entre lo generado y lo cobrado por fecha de recepción. El selector Turnos realizados abre las estadísticas.
7. En **Ajustes** activa los recordatorios que necesites. Android solicitará permiso cuando corresponda. Exporta una copia antes de desinstalar o cambiar de teléfono.

## Entorno y ejecución

Desarrollo con Flutter 3.50.4 estable, Dart 3.14.4, JDK 21, Android SDK Platform 37 y Gradle Wrapper. Las versiones resueltas están en `pubspec.lock`. Se necesita acceso a los repositorios de dependencias durante la primera compilación. La aplicación instalada puede usarse sin conexión.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter test integration_test/agenda_test.dart -d emulator-5572
flutter build apk --debug
flutter run -d emulator-5572
```

Sustituye el identificador por el de tu emulador. En el equipo de desarrollo, Flutter está en `%LOCALAPPDATA%\PCRemoteSDK\flutter\bin`, Android en `%LOCALAPPDATA%\Android\Sdk` y Java en el JBR de Android Studio. Si Flutter no está en el PATH, en PowerShell se puede preparar la sesión con estos comandos.

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:Path = "$env:LOCALAPPDATA\PCRemoteSDK\flutter\bin;$env:ANDROID_HOME\platform-tools;$env:JAVA_HOME\bin;$env:Path"
```

La salida es `build/app/outputs/flutter-apk/app-debug.apk`. Compila la APK de la app después de ejecutar las pruebas Android, ya que la herramienta de integración reutiliza esa ruta. La firma es de depuración. La publicación comercial requiere una clave de distribución.

## Arquitectura

- `lib/main.dart` abre la base privada e inicializa la localización y el contenedor Riverpod. `lib/app.dart` define las cinco ramas persistentes de GoRouter. Los formularios se abren sobre las ramas para conservar su posición.
- `lib/core/agenda.dart` coordina las operaciones de dominio. La agenda agrupa jornadas, historial, pagos, preferencias y plantillas. El controlador Riverpod comprueba el estado de partida, persiste el cambio, publica el resultado y sincroniza los avisos en serie. Un fallo de permisos se comunica sin perder lo guardado.
- `lib/features` separa inicio, calendario, jornadas, planificación, ingresos, notificaciones y ajustes. Los modelos, cálculos y validaciones de dominio son Dart independiente de los widgets.
- `lib/data/database.dart` implementa el contrato Store con Drift y SQLite nativo en otro isolate. Usa SQL explícito con parámetros, esquema versionado y transacciones. Actualiza las filas modificadas y compara identificadores al restaurar una copia. No requiere generación de código.
- `lib/ui/design` concentra el tema, los valores visuales y la composición del cristal. `lib/ui/style.dart` reúne formatos y estados. `lib/ui/components.dart`, `calendar_grid.dart` y `shared.dart` reúnen la navegación y los controles reutilizables.

## Modelo local, versión 1

| Tabla | Contenido |
| --- | --- |
| jornadas | UUID, día local de inicio, tipo, minutos de entrada y salida, estado, nota, tarifa propia en centavos y marcas UTC de creación y edición. Índice por día y entrada. |
| cambios | UUID del evento, referencia de jornada y contenido con las instantáneas anterior y posterior, motivo y fecha UTC. Se conserva al eliminar. |
| pagos | UUID, mes trabajado, día de recepción e importe en centavos. La combinación de mes, fecha e importe es única. |
| plantillas | Nombre único y lista de días relativos al lunes con tipo y horario. |
| ajustes | Fila única con tarifa, moneda, plazo, horarios habituales, formato y preferencias de avisos. |

El doblaje y los períodos se derivan de los registros existentes. No se almacenan como jornadas o saldos adicionales. Los cambios de fecha, intercambios y ajustes de horario conservan el UUID y la tarifa. Cambiar la tarifa general solo afecta a nuevos adicionales. Es posible corregir manualmente el importe de un turno concreto desde Editar. La moneda es una unidad global de presentación, sin conversión de importes.

## Reglas

- Los intervalos incluyen la entrada y excluyen la salida. Una salida anterior a la entrada corresponde al día siguiente. Dos horas iguales son inválidas. La duración se calcula en minutos de reloj local y se asigna al día de entrada, también al cruzar de mes. Los horarios contiguos son válidos.
- Las ausencias ocupan el horario registrado y aportan cero horas de trabajo. Las jornadas canceladas quedan en el historial, liberan su intervalo y se excluyen de las proyecciones. El planificador copia solo horarios de trabajo activos, sin observaciones, estados ni importes históricos. Pide confirmación al reemplazar coincidencias y conserva las demás jornadas.
- Los ingresos generados suman adicionales realizados. Los proyectados añaden pendientes. El saldo del período descuenta los pagos imputados a ese mes trabajado. El retraso se suma en meses naturales. Con dos meses, enero corresponde a marzo, incluso si el turno fue el día 31.
- Un período sin pagos queda en curso hasta cerrar el mes y pendiente de cobro si existe deuda después del cierre. Al registrar cobros pasa a parcial o cobrado. Se rechazan pagos futuros, duplicados, no positivos o superiores al saldo. Modificar turnos de un período con pagos exige confirmación. Si la corrección reduce lo generado por debajo de lo recibido, se muestra el exceso y se conserva el historial.
- Las notificaciones se programan en hora local con Flutter Local Notifications. Los avisos de inicio, confirmación y cobro son independientes. La confirmación se programa cinco minutos después de terminar y el aviso de pago toma como referencia el primer día del mes previsto a las 09:00. Esa referencia no implica una fecha contractual de cobro.
- Se sincronizan los próximos 450 avisos al abrir, reanudar y guardar, con receptores de Android para reinicio y actualización. Se usan alarmas no exactas para evitar permisos especiales. El ahorro de batería puede demorar la entrega. La zona del dispositivo se vuelve a consultar al sincronizar. Si Android devuelve un identificador fuera del catálogo, se conserva el instante calculado mediante UTC.

## Copias y privacidad

La base está en el directorio privado de la app. Android Auto Backup está desactivado. El CSV UTF-8 incluye jornadas y cobros. El respaldo JSON completo contiene también historial, preferencias y plantillas. Los dos archivos se guardan mediante el selector del sistema y están en texto legible. Elige una carpeta local privada.

Al restaurar se comprueban versión, suma SHA-256, tipos, fechas, importes, duplicados, intervalos y coherencia del historial. La suma detecta daños accidentales y no acredita la identidad del autor. Tras la validación se muestra el contenido resumido, se solicita confirmación y se reemplazan los datos en una transacción. Los recordatorios se reconstruyen con los permisos disponibles en el dispositivo.

## Verificación

- `test/domain_test.dart` cubre cálculos, cruces de día y año, cambios de tarifa, cancelaciones, intercambios, plantillas, pagos, avisos, persistencia con un archivo SQLite real y restauración.
- `test/widget_test.dart` ejercita las vistas vacías, el calendario, las estadísticas, los filtros, la validación, la confirmación y reversión y la protección de datos existentes.
- `integration_test/agenda_test.dart` ejecuta en Android un doblaje, un turno realizado, un pago parcial y una reapertura y restauración de SQLite en un archivo de prueba. Usa un emulador desechable, ya que Flutter puede sustituir o desinstalar la app de prueba.
- Para verificar también la cola nativa de avisos, añade `--dart-define=TEST_ANDROID_ALERTS=true` al comando de integración y concede el permiso POST_NOTIFICATIONS al paquete `dev.turnia.turnia` en el emulador de prueba al instalarse. Esta variante compara las solicitudes antes y después de mover y cancelar un turno. La prueba no simula la entrega bajo todas las políticas de batería de fabricantes.
- `test/visual_layout_test.dart` recorre las doce pantallas en tres resoluciones. `test/phase_two_test.dart` cubre el reintento de arranque, el movimiento de turnos, el historial, cancelaciones, navegación y ausencias.

## Fase 2

Consulta la [guía del sistema visual](docs/design-system.md), el [informe de validación](docs/design/VISUAL_AUDIT.md) y el [comparador local de las 12 pantallas](docs/design/validation/index.html). Abre el HTML en un navegador conservando las carpetas de referencias y capturas. El punto de entrada de la aplicación es `lib/main.dart`. Los datos de la galería de validación viven en `test/visual/gallery.dart` y se mantienen en memoria.

## Funciones nativas y automatización

Las preferencias de perfil, horario regular, feriados, días libres y confirmación automática se encuentran en Ajustes, Perfil y planificación automática. El asistente se muestra en el primer inicio sin datos. Consulta [fase 3A](docs/PHASE3A.md) para reglas de recurrencia y migración.

En Ajustes, Apariencia y notificaciones puedes elegir Claro, Oscuro o Automático, configurar anticipaciones independientes y enviar notificaciones de prueba. Android ofrece el widget Turnia en su selector de widgets y permite redimensionarlo. Consulta las [evidencias y límites de fase 3B](docs/PHASE3B.md).

## Importación de horarios y Google Calendar (fase 3C)

Desde Calendario o Ajustes puedes importar una fotografía tomada con la cámara o elegida desde la galería o un archivo. El OCR latino está incluido en Android y procesa únicamente el recorte en el dispositivo. Selecciona tu sección, configura las abreviaturas de tu institución, corrige las jornadas y confirma cada registro antes de importar. Las tablas ambiguas permiten entrada manual y nunca se guardan automáticamente.

Google Calendar se configura voluntariamente desde el onboarding o Ajustes. SQLite conserva la agenda principal y una cola persistente de cambios; los fallos de red no impiden guardar jornadas. La conexión requiere un cliente OAuth Android real. **La autenticación y sincronización con una cuenta real están pendientes de validación**. Consulta [configuración, alcance y comprobaciones de fase 3C](docs/PHASE3C.md).

La validación de esta fase se limitó al código modificado, siguiendo el archivo local `reglasprueba.md`, sin ejecutar la suite completa ni compilar la aplicación entera. La comprobación específica es `flutter test --no-pub test/phase_three_c_test.dart`.

