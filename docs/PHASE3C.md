# Fase 3C: importación local y Google Calendar opcional

## Estado

Implementación Android de fotografía, recorte y OCR local; revisión Flutter; cola SQLite y cliente real de Google Calendar mediante OAuth móvil. No se añadieron credenciales, cuentas de muestra, servidor ni conexiones simuladas en la aplicación. No se consultó Figma MCP.

**Pendiente: autenticación y sincronización con una cuenta Google real.** También falta la validación física de cámara, selectores y OCR con fotografías reales. La compilación Kotlin y las pruebas con transporte simulado no acreditan esas funciones en un dispositivo.

## Importación

Entradas en Calendario y Ajustes → Importar horario. Cámara mediante la aplicación del dispositivo, galería mediante el selector de contenido y archivos mediante Storage Access Framework; no se pide acceso completo al almacenamiento. Una cámara ausente o un selector cancelado no modifica la agenda.

`SchedulePhotoActivity` ofrece recorte libre, ampliación con dos dedos, rotación y ajuste de contraste del recorte, con colores según el modo claro u oscuro elegido en Turnia. ML Kit usa `com.google.mlkit:text-recognition:16.0.1`, cuyo modelo latino se incluye en la aplicación: no requiere descargar el modelo para el primer uso ni enviar fotografías a un servidor. Se limita el recorte procesado a 3200 × 3200 píxeles.

La captura de cámara se guarda temporalmente en la caché privada `schedule_import`, expuesta solo mediante un FileProvider restringido. Se borra al terminar o cancelar la actividad; la siguiente captura limpia restos de una interrupción del proceso. Los archivos elegidos por la usuaria no se borran ni se copian a la base. No se persisten imágenes, texto OCR, nombres de otras personas ni coordenadas de reconocimiento. La selección de líneas y la sección editable viven solo en memoria.

El flujo permite seleccionar mes y año, elegir las líneas propias, descartar el resto y corregir el texto. El lector admite:

- `5 07:00-15:00`: día del mes y año seleccionados.
- `05/01/2027 07:00-15:00`, `05/01 07:00-15:00` y `2027-01-05 07:00-15:00`.
- `5 N`, cuando la usuaria haya configurado previamente N con tipo, entrada y salida.

No existen abreviaturas institucionales universales ni asignaciones automáticas de columnas. Formatos con AM/PM, columnas separadas, varios códigos o fechas ambiguas quedan incompletos para revisión manual. Las fechas inválidas no se convierten silenciosamente a otro mes. No se infieren horarios faltantes. Los códigos se guardan localmente en SQLite y se pueden reemplazar o eliminar.

Cada jornada empieza sin seleccionar y sin revisar. La pantalla permite corregir fecha, horas y tipo; añadir registros; eliminar errores y elegir qué importar. Tras editar un dato se desmarca su revisión. Antes de guardar se exige revisión individual y una confirmación del lote. Las jornadas repetidas se señalan, incluyendo recurrencias virtuales y duplicados dentro del lote. Los solapamientos, también entre días por turnos nocturnos, se rechazan; la usuaria debe corregirlos o desmarcarlos. Los adicionales contiguos a una jornada normal se señalan como posible doblaje. El horario regular, los días libres y los feriados conservan las reglas de fase 3A: no se permite una normal en día libre, pero sí un adicional.

La importación confirmada usa `Agenda.update` y `Controller.commit`: historial, cambios y cola se guardan en una transacción SQLite. Las proyecciones y el calendario leen esa agenda, y el controlador actualiza widget y notificaciones por el mecanismo existente. Los avisos sin permiso se comunican sin perder los datos guardados.

## Google Cloud Console

1. Crea o selecciona un proyecto real y habilita **Google Calendar API**.
2. Configura Google Auth Platform: nombre Turnia, soporte, política de privacidad, audiencia y usuarios de prueba si la aplicación está en Testing. Completa la verificación exigida por Google antes de distribuir públicamente.
3. Crea un cliente OAuth de tipo **Android**, con paquete **`dev.turnia.turnia`** y la huella SHA-1 del certificado que firma la instalación. Registra cada firma utilizada: desarrollo, distribución y, si corresponde, certificado de firma de aplicaciones de Play App Signing.
4. La firma de depuración presente en este equipo tiene estas huellas, obtenidas con keytool, no generadas para esta fase:

   - SHA-1: `08:2A:97:B0:3B:FC:E9:B7:B3:C8:D7:7F:13:22:9C:37:48:CA:39:CF`
   - SHA-256: `C6:B9:C5:FB:DA:CE:DF:E5:D5:C9:63:07:71:BE:4F:DD:61:94:63:D5:44:05:B1:DE:B9:C3:CD:3A:AE:56:A0:9E`

   La SHA-1 identifica el cliente OAuth Android. La SHA-256 se documenta para identificar también el certificado. No reutilices estas huellas como las de producción. La configuración release existente todavía utiliza la firma debug; preparar una firma de distribución queda pendiente y no se alteró en esta fase.

5. Configura estos permisos en Data Access:

   | Scope | Uso |
   | --- | --- |
   | `https://www.googleapis.com/auth/calendar.app.created` | Crear calendarios secundarios y gestionar sus eventos. |
   | `https://www.googleapis.com/auth/calendar.calendarlist.readonly` | Encontrar el calendario propio por sus metadatos y evitar duplicarlo al reconectar. No otorga lectura del contenido de los eventos personales. |
   | `https://www.googleapis.com/auth/userinfo.email` | Mostrar la cuenta autorizada y asociar los vínculos remotos a ella. |

6. Instala en Android con Google Play Services disponible y una cuenta autorizada. Conecta desde onboarding o Ajustes. Debe completarse el consentimiento real; rechazarlo o una configuración inválida deja la agenda local disponible.

La app usa `Identity.getAuthorizationClient` de Google Identity Services, con resolución nativa del consentimiento y cuenta fijada para posteriores autorizaciones. No usa WebView, secreto de cliente, contraseña, API key, código de servidor ni refresh token embebido. El cliente Android se resuelve por paquete y firma; no hace falta pegar un client secret, un cliente web ni un `google-services.json`. Play Services gestiona la renovación de autorización; los access tokens solo viven en memoria del proceso y su caché administrada por Google. Un HTTP 401 invalida el access token y permite una renovación y un único reintento. Si hace falta consentimiento, la tarea automática pide reconectar desde Ajustes sin abrir ventanas de autenticación en segundo plano.

## Calendario y sincronización

La dirección inicial es únicamente **Turnia → Google Calendar**. La app crea Turnia o reutiliza el calendario secundario marcado en su descripción con `Turnia / dev.turnia.turnia / v1`, conservando la asociación por cuenta. Un calendario personal llamado Turnia sin esa marca no se modifica. Si aparecen varios calendarios marcados, se comunica el problema en vez de crear otro.

Se puede elegir normales, adicionales, doblajes, días libres, feriados y vacaciones. En un día con doblaje ambos horarios siguen la selección Doblajes. Las ausencias por incapacidad no forman parte de estas categorías. Días libres y feriados derivados son eventos de día completo; las jornadas explícitas conservan sus horas. Los títulos son genéricos y no contienen notas, importes, perfil ni texto OCR.

El horizonte de recurrencias es configurable entre 7 y 366 días; el selector ofrece 7, 30, 90, 180 y 366. Se incluye el día anterior para cubrir noches en curso. No se materializan recurrencias en la tabla de jornadas. Los eventos históricos ya sincronizados se conservan y se pueden corregir o retirar al cambiar su fuente local o su categoría. Las jornadas explícitas no quedan limitadas por el horizonte de recurrencias.

La zona IANA del horario se guarda de manera explícita, inicialmente `America/Panama`, y se puede cambiar. Convertir fechas y horas a instantes usa la base timezone, también al atravesar medianoche, año o cambios de horario de verano. Viajar con el teléfono no cambia automáticamente la zona laboral elegida.

El esquema SQLite pasa de 2 a 3 y añade:

| Tabla | Contenido |
| --- | --- |
| `integraciones` | Equivalencias OCR, estado y opciones de Calendar, asociación por cuenta y reintento global. Sin tokens. |
| `calendar_events` | Identificador local, cuenta, calendario, identificador remoto, generación, ETag, contenido deseado y último confirmado, estado, intentos, próximo reintento y error. |
| `calendar_lock` | Exclusión temporal entre la interfaz y la tarea Android, renovada durante la sincronización. |

Cada cambio local recalcula el contenido deseado en la misma transacción que las jornadas. La red se procesa después. Crear usa un ID remoto determinista compatible con Google; mover o editar conserva el vínculo. Cancelar o quitar un elemento de las categorías elimina exclusivamente su evento propio. Reactivar después de eliminar usa una generación de ID nueva para no reutilizar una lápida remota de Google. Una respuesta perdida se puede reconocer sin volver a insertar. La confirmación de una operación en vuelo no borra una edición local posterior.

Antes de actualizar o eliminar un evento se comprueban sus propiedades privadas de pertenencia, el identificador local y su ETag. PATCH y DELETE usan `If-Match`. Los cambios externos incompatibles y las eliminaciones remotas pasan a Conflicto y no se sobrescriben. Ajustes muestra esos registros y exige confirmación individual para aplicar la versión local o recrear el evento. No se importan cambios de Google a SQLite; para conservarlos hay que reflejarlos manualmente en la agenda. Los cambios externos se detectan al intentar modificar ese evento, no mediante una lectura continua de todos los eventos.

La cola permanece pendiente ante falta de red, cuotas, errores y autorización expirada. Los reintentos automáticos usan una espera creciente persistida, hasta seis horas. Sincronizar ahora permite un intento explícito. Se intenta al abrir, reanudar, guardar, cada minuto con la app activa y mediante el trabajo Android de automatización aproximadamente cada 15 minutos cuando el sistema lo permite. Doze y políticas de batería pueden retrasarlo; no se promete sincronización inmediata al recuperar internet.

La creación de un calendario no dispone de ID idempotente elegido por el cliente. Antes del POST se guarda un marcador de creación: si se pierde la respuesta, el siguiente intento busca primero el calendario marcado. Si Google no permite confirmar si se creó, la aplicación comunica el estado y bloquea otra creación automática. No se adivina un resultado exitoso ni se crea otro calendario a ciegas; un estado ambiguo persistente necesita revisión de los calendarios de la cuenta antes de recuperar ese marcador.

La desconexión ofrece conservar eventos o, tras confirmación adicional, eliminar solo los de Turnia. Recorre las páginas de eventos propios, respeta cambios externos con ETag y nunca borra el calendario ni eventos personales. Si eliminar requiere red o hay conflictos, no declara completada esa eliminación. Conservar permite desactivar localmente incluso offline; si Google no puede revocar el consentimiento se muestra el aviso para revocarlo en la cuenta Google. Se preservan los vínculos para reconectar sin duplicar.

Las copias JSON y CSV existentes incluyen las jornadas importadas y su historial. No incluyen fotos, OCR, conexiones, tokens, equivalencias ni cola remota. Restaurar una copia reconcilia los cambios con la conexión local existente; una conexión de otro dispositivo debe autorizarse nuevamente.

## Validación acotada

Se respetó `reglasprueba.md`: sin suite completa, recorrido general, ejecución de la aplicación, capturas ni build de APK. Se añadió exclusivamente `test/phase_three_c_test.dart` por la validación solicitada en la especificación de esta fase.

Comprobaciones de esta fase:

- `flutter analyze --no-pub` con las rutas explícitas de los archivos y carpetas modificados de fase 3C.
- `flutter test --no-pub test/phase_three_c_test.dart`.
- `android/gradlew.bat :app:compileDebugKotlin -x :app:compileFlutterBuildDebug --console=plain`: comprobación del puente nativo y sus dependencias, sin compilar Flutter ni empaquetar la aplicación. Los avisos de obsolescencia del proyecto Gradle existente no se modificaron.

Resultado: 13 pruebas específicas aprobadas y compilación Kotlin correcta. El análisis se limitó a las rutas modificadas; las observaciones de estilo detectadas se corrigieron.

El archivo específico cubre el lector conservador, abreviaturas configuradas, corrección y revisión, duplicados locales y recurrentes, feriados, adicionales en días libres, cruces nocturnos, doblajes y categorías, zonas IANA con DST, migración v2, cola durable, respuesta de inserción perdida, reintentos, movimiento, cancelación/reactivación, edición externa con resolución explícita, cambios en vuelo, bloqueo entre trabajadores, reutilización del calendario y desconexión con conservación o eliminación selectiva. El transporte de Calendar se sustituye únicamente en las pruebas. No se sustituye la autorización real en producción.

Pendiente en dispositivo y Google Cloud: cámara, galería y archivos con imágenes reales de impresos y tablas; calidad del recorte y contraste; funcionamiento del modelo en modo avión; revisión en pantalla en ambos temas; consentimiento OAuth, revocación, renovación real y sincronización contra Google; recuperación de red con el sistema Android en segundo plano. No se declara Google Calendar completamente funcional hasta completar esas comprobaciones con una cuenta real.

## Referencias de configuración

- [ML Kit: modelo incluido y reconocimiento local](https://developers.google.com/ml-kit/vision/text-recognition/v2/android).
- [Google Identity: autorización Android, cliente por paquete y SHA-1](https://developer.android.com/identity/authorization).
- [Calendar: permisos OAuth](https://developers.google.com/workspace/calendar/api/auth).
- [CalendarList.list: permisos específicos para listar calendarios](https://developers.google.com/workspace/calendar/api/v3/reference/calendarList/list).
- [Calendars.insert: creación de calendarios secundarios](https://developers.google.com/workspace/calendar/api/v3/reference/calendars/insert).
- [Android Image Cropper: componente de recorte](https://github.com/CanHub/Android-Image-Cropper).
