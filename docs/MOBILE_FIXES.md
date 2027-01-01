# Correcciones de experiencia móvil

Se atendieron las cinco incidencias de las capturas del teléfono.

- El asistente inicial usa ahora el área segura inferior del contenedor compartido, incluida la barra Android de tres botones.
- Ajustes incorpora una separación de 20 puntos entre el bloque de copias y el de perfil.
- Cada semana del planificador conserva su propio borrador. Al guardar se crean excepciones con fecha para esa semana. La regla laboral recurrente permanece disponible desde el acceso Configurar horario regular recurrente. El asistente explica que su horario se repite desde la fecha indicada. Se corrigió también el contraste de las celdas del planificador oscuro.
- Los selectores de entrada, salida y jornada nocturna comienzan en modo de entrada numérica y conservan el botón para abrir el reloj.
- El cambio de apariencia interpolaba un estilo heredado del tema claro y otro no heredado del oscuro. Se reprodujo la excepción de interpolación de TextStyles y sus errores posteriores de Material. Los dos temas usan ahora la misma base de tipografía y controles. La construcción del tema claro conserva su paleta aunque el modo activo sea oscuro.

## Comprobaciones

flutter analyze terminó sin incidencias. La suite completa pasó con 50 pruebas. Las nuevas pruebas reproducen el cambio de apariencia y desplazamiento de avisos, la barra inferior de 48 puntos del teléfono, la separación de borradores semanales, una excepción semanal sin modificar la semana siguiente y el modo numérico de hora.

Se actualizaron pruebas antiguas para el contenido real de fase 3C y para encontrar controles mediante desplazamiento. Se conserva la validación del asistente y la persistencia. Los recordatorios predeterminados de adicionales producen tres solicitudes cuando la confirmación manual está activada, dos anticipaciones y una confirmación. Se actualizó ese resultado esperado en la integración Android.

La integración de agenda en Android 15 pasó con doblaje, confirmación, pago parcial, reapertura y restauración de SQLite, además de reprogramación y cancelación de notificaciones nativas. El permiso se concede desde el host en el emulador aislado durante una pausa de cinco segundos del test. La segunda integración también pasó y cubre los datos de Home Widget y la cola de una notificación nativa. Su primer intento falló al establecer la conexión de depuración con el emulador; el segundo completó la prueba.

La APK de depuración se encuentra en build/Turnia-mobile-corregida-debug.apk. Las pruebas de servicios externos usan transportes de prueba. No certifican autenticación real de Google, OCR de todas las fotografías ni políticas de batería de cada fabricante. La comprobación de las áreas seguras del teléfono se hizo reproduciendo sus márgenes en pruebas de interfaz.
