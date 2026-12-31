# Registro de la fase 2

## Auditoría de partida

- Estado inicial limpio en 41ab3a4. La vista previa usa Inter, tokens y SVG locales. La aplicación aún usa el tema verde y la barra Material.
- Se recuperaron las dimensiones de los doce marcos y las cuatro referencias de detalle. Estadísticas corresponde a 9:434. Sin llamadas nuevas a Figma.
- Contratos que se conservan: cinco ramas indexadas, formularios sobre el navegador raíz, controlador Riverpod, transacciones Drift y prueba de integración del flujo de cobro.

## A · Sistema visual

Se completaron el tema de producción, los colores semánticos, los iconos complementarios, los estados de los controles y la duración reducida para accesibilidad. Se conserva la base de cristal original. Las tres pruebas de la vista previa pasaron a 320, 390 y 480 puntos con escalas de 200 %, 100 % y 130 %. El lector SVG indica que omite feFlood y feBlend. El desenfoque de las auras lo aplica Flutter.

## B · Componentes compartidos

Se incorporaron el contenedor de página, la cabecera de detalle, la barra flotante sobre las mismas ramas, la cuadrícula mensual, los controles de hora y tipo, las acciones modales y las superficies comunes. Las tarjetas especializadas se integran con su pantalla en C. La primera pasada detectó que el fondo de cristal tapaba la respuesta táctil de ListTile. Se añadió Material transparente dentro de cada panel. Las seis pruebas de interfaz funcionales pasaron tras la corrección.

## C · Las doce pantallas

Se integraron Inicio, las dos vistas del calendario, detalle diario, registro, planificación, movimiento, historial, ingresos, período, ajustes y estadísticas. La agenda de revisión se construye en memoria desde test/visual/gallery.dart. Se capturaron dos series completas en el emulador de pruebas TurniaRegression, Android 15 a 390 × 844 lógicos. La carpeta validation conserva la versión revisada.

La primera comparación mostró que TableCalendar ajustaba el fondo al dígito. Se expandió la celda, se añadió la previsualización de doblaje en el destino y se adelantó la acción de guardar la semana. Se corrigieron alineaciones de los importes y estados, la anchura de la etiqueta de Inicio y el orden de los cobros abiertos. A 320 puntos con escala doble se detectó un desbordamiento en el selector de tipo. Se sustituyó la fila por una distribución en varias líneas. El fondo agrupa las tres elipses en una capa de dibujo con sus desenfoques nativos. La segunda pasada dejó de emitir avisos de filtros SVG.

Análisis sin incidencias y 20 pruebas correctas, incluidas las 12 vistas con desplazamiento en tres configuraciones y teclado simulado en registro y movimiento. La auditoría final revisará los flujos que atraviesan varias pantallas y el espacio junto a las barras Android.

## D · Auditoría y entrega

Se ajustaron la altura de la cuadrícula, los márgenes inferiores de los formularios y la posición del botón del planificador. Se volvieron a capturar ambas vistas del calendario, el registro, el planificador y el movimiento. Se recuperaron en references las cuatro imágenes detalladas y el tablero general para consultar sin conexión desde validation/index.html.

Se añadieron estados de carga y error recuperable al abrir la agenda. La primera prueba de reintento detectó que la función de actualización devolvía un Future. Se corrigió la actualización síncrona y se verificó la apertura en el segundo intento. Se revisaron el historial de movimiento, la cancelación, las ausencias y la navegación desde los detalles. No hay cambios de esquema ni de dominio.

El análisis terminó sin incidencias. Pasaron 24 pruebas de Flutter y la integración en Android 15 con avisos nativos habilitados. Se compiló e instaló la APK de depuración de lib/main.dart después de la integración. El arranque con la agenda vacía quedó documentado en validation/inicio-vacio.png. El informe VISUAL_AUDIT.md recoge las diferencias restantes y las condiciones de prueba.
