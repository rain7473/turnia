# Turnia · Auditoría visual de la fase 2

[Comparar las 12 pantallas](validation/index.html) · [Tablero original](references/tablero.png) · [Árbol de capas](reference-layout.xml) · [Sistema visual](../design-system.md)

## Evidencia disponible

Se utilizaron las consultas anteriores y sus archivos locales. No se consultó Figma MCP durante esta implementación. Los doce marcos tienen geometría recuperada del nodo 4:2. Las posiciones, medidas y textos de las capas se pueden revisar en el XML. Las imágenes se usan únicamente como documentación.

- **Detalle** indica que se dispuso de propiedades y captura individual de Figma a 390 × 844. La paleta base, tipografía Inter, gradientes, radios, opacidades, borde, desenfoque y medidas compartidas constan en la guía. Para los cuatro marcos se compararon visualmente proporciones, jerarquía y alineaciones sobre las capturas originales.
- **Tablero** indica una comparación con el marco correspondiente del tablero general de 649 × 1024 y el XML. El recorte ampliado tiene menos detalle. Los colores y estilos internos sin propiedades propias se tomaron de componentes similares de los cuatro marcos detallados.

## Revisión por pantalla

| Captura Android | Nodo y fuente | Resultado de la comparación y diferencias |
| --- | --- | --- |
| [01 · Inicio](validation/01-inicio.png) | 4:6 · [Detalle](references/01-inicio.png) | Se alinearon la tarjeta principal, la etiqueta, el reloj y los estados. El saludo depende de la hora. Con jornadas, las acciones rápidas siguen al resumen de ingresos. Sin jornadas aparecen antes de la semana. |
| [02 · Calendario mensual](validation/02-calendario-mensual.png) | 4:13 · Tablero | Corregidos el relleno de las celdas y la separación del detalle diario. La leyenda crece cuando hay ausencias. El calendario admite meses de seis filas. |
| [03 · Calendario semanal](validation/03-calendario-semanal.png) | 4:20 · [Detalle](references/03-calendario-semanal.png) | Siete filas y totales de 32, 16 y 48 horas en la muestra. Los horarios largos se apilan. La acción de planificación reserva más altura táctil. Se puede deslizar o usar las flechas inferiores. |
| [04 · Detalle del día](validation/04-detalle-dia.png) | 4:27 · Tablero | Insignia de doblaje, totales, observaciones y acciones. Si hay varias coincidencias se pide elegir la jornada. El espaciado de las métricas es aproximado. |
| [05 · Registrar](validation/05-registrar-jornada.png) | 4:34 · Tablero | Se conservan los accesos Doblaje y Más, el estado Cancelado y la tarifa. El aviso depende de los registros activos. Sombras, interruptor y campos adaptados al tema. |
| [06 · Planificador](validation/06-planificador.png) | 4:41 · Tablero | La acción principal vuelve a estar visible tras el resumen. Indica la duración y se muestra cuántas jornadas existen antes de aplicar la semana. Las acciones de plantilla siguen disponibles. |
| [07 · Mover turno](validation/07-mover-turno.png) | 4:48 · Tablero | Vista previa del destino con indicador de doblaje, calendario compacto y fecha original. La observación existente y el año se conservan. El intercambio se abre desde las flechas. |
| [08 · Historial](validation/08-mis-turnos.png) | 4:55 · [Detalle](references/08-mis-turnos.png) | Se verificó Realizados con seis tarjetas y 600 USD. El acceso general empieza en Todos para permitir confirmar o revertir. Cancelados aparece cuando procede. |
| [09 · Ingresos](validation/09-ingresos.png) | 4:62 · [Detalle](references/09-ingresos.png) | Los períodos abiertos se ordenan por fecha de cobro. Se mantienen meses completos, el rótulo Turnos realizados y los filtros de 3, 6 y 12 meses. Tocar el título alterna ingresos generados y cobrados. Las barras dependen de los datos. |
| [10 · Período](validation/10-periodo.png) | 4:69 · Tablero | Se muestran mes trabajado y estimado, tarifa, pagos, saldo y proyección. El registro parcial y el historial continúan bajo la acción de cobro. Los colores de las bandas se aproximaron. |
| [11 · Ajustes](validation/11-ajustes.png) | 4:76 · Tablero | Agrupación de tarifas, horarios, notificaciones y copias. Se preservaron la restauración, el formato horario, las plantillas y los avisos avanzados. Etiquetas y controles adaptados. |
| [12 · Estadísticas](validation/12-estadisticas.png) | 9:434 · Tablero | La serie de seis meses muestra 37 adicionales realizados y 296 horas. Comparte escala dinámica y controles de intervalo con Ingresos. Las alturas dependen del máximo y del intervalo. |

## Validación

El emulador de pruebas TurniaRegression ejecutó Android 15, API 35, a 780 × 1688 píxeles con densidad 320, equivalentes a 390 × 844 puntos. Se hicieron dos pasadas de captura completa y una adicional para las vistas 2, 3, 5, 6 y 7. La comparación fue visual. El visor HTML permite repetirla por pares o con divisor. No se usó un umbral de igualdad de píxeles ni se adoptaron las capturas del emulador como pruebas golden.

La galería usa proveedores en memoria y fecha fija del 30 de diciembre de 2026. Las combinaciones de jornadas cambian según el estado que se quiere revisar. Para reproducirla en un emulador de pruebas, ejecutar `flutter run -t test/visual/gallery.dart`. Las teclas 1 a 9, 0, A y B seleccionan las doce vistas. Para la séptima, seleccionar el día 31. La galería comparte identificador Android con Turnia. La APK entregada usa `lib/main.dart` y abre la [agenda local del emulador sin ejemplos](validation/inicio-vacio.png).

| Comprobación | Resultado |
| --- | --- |
| `flutter analyze` | Sin incidencias |
| `flutter test -r expanded` | 24 pruebas superadas. Se conservaron las pruebas anteriores |
| `flutter test --no-pub integration_test/agenda_test.dart -d emulator-5584 --dart-define=TEST_ANDROID_ALERTS=true -r expanded` | Una prueba superada. Doblaje, confirmación, pago parcial, cierre y reapertura de SQLite, copia y restauración. Comprobada la cola de avisos al crear, mover y cancelar |
| `flutter build apk --debug` | Compilación e instalación correctas. Arranque verificado en Android |
| Aplicación y muestra de componentes | Pruebas de desplazamiento, áreas seguras y escalado. Las doce vistas se recorrieron a 320 × 640 al 200 %, 390 × 844 al 100 % y 480 × 960 al 130 %. Teclado simulado en registro y movimiento |

## Límites de la comparación

Los SVG Feather equivalentes a SDS tienen diferencias de grosor y contorno. Las barras del sistema son nativas. En el emulador el margen inferior seguro desplaza la navegación unos cuatro puntos respecto al tablero. La línea fina en el contorno de algunas capturas corresponde al entorno de captura y no se dibuja en la interfaz. Los estados de vacaciones, incapacidad, cancelación, error, carga, diálogos y texto ampliado, así como las sombras de acciones y transiciones, se resolvieron por coherencia visual. Quedan pendientes los valores exactos de esas propiedades y los estilos internos de los ocho marcos sin captura individual.

El fondo se pinta en una capa aislada y los cristales hermanos comparten BackdropGroup. La validación cubre el desplazamiento en pruebas y en el emulador. No se midió el rendimiento en un teléfono físico de gama media ni la entrega de alarmas bajo restricciones de batería de fabricantes. La restauración se probó con una base aislada. No se usaron archivos personales ni se probó cada proveedor del selector de archivos Android.
