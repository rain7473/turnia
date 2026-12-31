# Fase 3B
La preferencia de apariencia se guarda en ajustes SQLite y en las copias. Los modos Claro, Oscuro y Automático se seleccionan desde Ajustes, Apariencia y notificaciones. El fondo oscuro combina azul profundo y lavanda, con cristales oscuros y colores semánticos de jornadas.

Home Widget 0.11 integra un proveedor Android con tamaño mínimo compacto y redimensionamiento horizontal y vertical. Muestra el próximo adicional pendiente o una jornada regular si no hay adicionales dentro del horizonte de 90 días. Los datos se actualizan al reconciliar la agenda. JobScheduler solicita revisión cada 15 minutos y el proveedor actualiza su presentación cada 30 minutos. Android puede retrasar ambas tareas.

Los recordatorios se calculan durante 90 días y se limitan a 450 solicitudes próximas. Se configuran conjuntos independientes para jornadas normales, adicionales y pagos, con anticipaciones personalizadas de hasta siete días. Los nuevos ajustes conservan los avisos existentes al migrar. El asistente activa los avisos de adicionales con anticipaciones de 24 y 1 hora. El diagnóstico permite enviar una prueba inmediata y otra a un minuto.

Se mantienen las alarmas inexactas para este uso. Se informa de posibles retrasos y se consulta si Android permite alarmas exactas, sin solicitar permisos especiales. Los canales permiten configurar sonido y vibración desde los ajustes de Android. El receptor existente reconstruye alarmas después del reinicio. La reconciliación consulta la zona horaria al abrir, reanudar y ejecutar la tarea periódica. Detener forzadamente la app impide esta ejecución hasta abrirla de nuevo.

## Evidencias y límites
El análisis y las pruebas se ejecutaron tras los cambios. La integración Android comprobó la escritura y lectura de datos de Home Widget y la existencia de la notificación programada en la cola nativa. Estos resultados no verifican por sí solos la entrega visible, el montaje del widget en cada launcher, el reinicio o las políticas de fabricantes. No hay teléfono físico conectado.

El proveedor usa una única disposición adaptable para compacto y mediano. Se conserva el conjunto de feriados de fase 3A. No se implementaron integraciones externas.

Fuentes técnicas consultadas
- [Home Widget](https://pub.dev/packages/home_widget)
- [Flutter Local Notifications 23.2.0](https://pub.dev/packages/flutter_local_notifications/versions/23.2.0)

Home Widget emite una advertencia de compatibilidad futura con Built-in Kotlin en Flutter. La compilación actual admite el plugin. Antes de actualizar Flutter debe revisarse esa compatibilidad.

Resultados finales
- flutter analyze sin incidencias.
- flutter test con 33 pruebas superadas. Después del ajuste final del enlace de confirmación se repitieron las 10 pruebas de dominio y preferencias.
- Una integración Android superada para datos del widget y cola nativa.
- Notificación local recibida en Android 15 con Turnia en segundo plano, Wi-Fi y datos desactivados. NotificationManager registró el identificador 2147483646, el título y el cuerpo esperados. Se conserva captura en native/notificacion-offline.png. El intervalo inexacto añadió retraso.
- Se revisó Inicio en modo oscuro y se ajustó el contraste de botones. Captura en native/inicio-oscuro.png. La captura precede a la corrección final del botón principal.
- APK de depuración compilada. No se verificaron reinicio, entrega tras terminar el proceso, permiso denegado en dispositivo, montaje visual del widget, navegación desde el widget ni rendimiento en hardware físico. Esos casos quedan pendientes de validación.

La paleta de textos se aplica a través del sistema visual compartido. Los componentes heredados que pintan colores directamente necesitan una revisión visual adicional de contraste en las doce pantallas oscuras. La apariencia oscura está implementada, pero esa auditoría completa no se considera certificada.

