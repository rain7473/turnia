# Turnia · Sistema visual de desarrollo

[Tablero de Figma 4:2](https://www.figma.com/design/4IRmLOPQxigoCWJDOUl8Je?node-id=4-2). Se revisaron la captura general, el árbol de doce marcos y las variables. MCP entregó las propiedades y capturas individuales de Inicio (4:6), Calendario semanal (4:20), Mis turnos (4:55) e Ingresos (4:62). Los otros ocho marcos quedaron fuera de la consulta detallada por el límite de llamadas del plan Starter. Esta cobertura parcial no certifica todos los estados.

## Uso

```sh
flutter pub get
flutter run --debug -t lib/design_preview.dart
```

El punto de entrada independiente solo funciona en depuración. No inicia Drift ni Riverpod, no crea registros y no añade rutas. Usa un emulador de desarrollo. La instalación de esta variante comparte el identificador de la aplicación. Para volver a Turnia usa `flutter run -t lib/main.dart`. El tema y los componentes de producción se conservan hasta la siguiente fase.

## Auditoría inicial

Las 14 pruebas previas pasaron. La aplicación conserva las ramas de GoRouter /, /calendario, /turnos, /ingresos y /ajustes. Los detalles y formularios se abren sobre esas ramas. La presentación actual utiliza ThemeData Material 3, Scaffold opaco, componentes Panel, Section, Empty, Dot, DataLine, MonthPicker y SlotEditor y estilos de jornada en lib/ui/style.dart. Aplicar el tema nuevo a todas las ramas de inmediato ocultaría el fondo bajo superficies opacas y mezclaría la paleta anterior con los nuevos colores. Por eso se prueban las bases por separado en lib/ui/design.

## Valores de Figma

Colores en formato CSS #RRGGBB o #RRGGBBAA. Flutter recibe el canal alfa en primer lugar.

| Uso | Valor |
| --- | --- |
| Principal, acento | #6650D9, #4933AC |
| Texto, texto secundario, iconos SDS | #202334, #666A80, #1E1E1E |
| Jornada normal, adicional, doblaje, libre | #D5F0E0, #DCE7FF, #FCE6D1, #E7E9F0 |
| Realizado, pendiente | #36795C, #4364A8 |
| Selección de navegación, cuadrícula, barra secundaria | #E3DDFBED, #CFD0E28C, #B5A9EFD4 |
| Tarjeta principal horizontal | #F7F5FFD9 a #D0C7FBD9 |
| Resumen de ingresos horizontal | #F9F5FFF0 a #D2C9F8CC |
| Borde interior | 1 px #FFFFFFF2 |

La variable de desenfoque SDS vale 4 px. El efecto Blur/Glass se convierte en sigma 2 según el contexto generado. El relleno de cristal usa blanco y los siguientes canales alfa hexadecimales.

| Superficie | Alfa | Radio | Referencia |
| --- | --- | --- | --- |
| Selector | 70 | 15 | 346 × 42 |
| Semana de Inicio | 99 | 24 | 346 × 91 |
| Resumen de historial | 9E | 24 | 346 × 73 |
| Período | A3 | 24 | 346 × 67 |
| Registro de historial | A6 | 24 | 346 × 59 |
| Fila semanal | A8 | 24 | 346 × 61 |
| Gráfico, selector mensual | B0 | 24 | 346 × 246 y 346 × 49 |
| Acción superior | BA | 14 | 42 × 42 |
| Jornada de Inicio | BF | 20 | 346 × 76 |
| Navegación | C9 | 24 | 350 × 68 |

Las tarjetas consultadas no incluyen sombra proyectada. AppShadows.glass está vacío. Las sombras de botones de otros marcos, los colores de vacaciones, incapacidad y cancelación y las transiciones quedan pendientes de propiedades verificables. AppMotion evita añadir movimiento al espécimen estático.

## Fondo y medidas

Referencia de 390 × 844, radio exterior del marco 32. Se emplea el área completa del teléfono para el fondo y SafeArea para el contenido. El degradado de Figma tiene ángulo CSS 107.58124749437991° con paradas #DAD6FA en 0 %, #EAF3F7 en 41.525 % y #F9F4EE en 84.746 %. El fondo escala las coordenadas horizontal y verticalmente.

| Aura | x, y | Ancho × alto | Relleno | Opacidad | Sigma SVG |
| --- | --- | --- | --- | --- | --- |
| Lavender 4:7 | 112, −85 | 370 × 300 | #BEB1F2 | 43 % | 32 |
| Ice 4:8 | −133, 214 | 280 × 380 | #D0E9F6 | 54 % | 30 |
| Peach 4:9 | 105, 559 | 350 × 260 | #F6DBD2 | 35 % | 34 |

Los SVG originales incluyen márgenes de 64, 60 y 68. ImageFiltered aplica el desenfoque de las elipses. RepaintBoundary aísla el fondo del desplazamiento. Las tarjetas hermanas sin solapamiento comparten BackdropGroup. Para cristales superpuestos se usa GlassPanel con grouped desactivado.

El margen de contenido es 22, el de navegación 20. La tarjeta principal mide 346 × 146, radio 26 e interior de 16. La de ingresos mide 346 × 108 con radio 24. Las filas de Inicio tienen separación de 8 e interior de 12. Contenedores de icono de 47 × 47 con radio 16, celdas de 40 × 42 con radio 12 y paso horizontal de 45. Otros radios presentes son 7 y 10. Las alturas de los ejemplos se permiten crecer con el contenido.

## Recursos locales

Inter variable con altura de línea de 120 %. Pesos y tamaños observados en píxeles de referencia.

| Peso | Tamaños |
| --- | --- |
| Medium 500 | 10, 11, 12, 13, 14, 16 |
| Semi Bold 600 | 10, 11, 12, 13, 14, 15, 18 |
| Bold 700 | 12, 17, 18, 24, 30, 32 |

[Inter](https://github.com/google/fonts/tree/main/ofl/inter) se incluye con OFL en assets/fonts. Los componentes SDS de Figma están conectados a React. Sus equivalentes vectoriales locales proceden de [Feather 4.29.2](https://github.com/feathericons/feather/tree/v4.29.2) con licencia MIT en assets/icons. Se utiliza la cuadrícula de 24, trazo de 2 y extremos redondeados. La marca circular del doblaje de 6 × 6 procede del SVG de Figma. flutter_svg permite pintar estos recursos sin conexión. Ninguna captura forma parte de los recursos de la aplicación.


## Comparación visual

Se compararon muestras de la vista previa en Android 15 a 390 × 844 lógicos con los cuatro marcos de referencia. Se revisaron el fondo, la tarjeta principal, sus bordes, la acción de la campana, las filas, los iconos y los estilos tipográficos. Se corrigieron la alineación del estado, los tamaños y posiciones de campana y reloj, el ancho de la etiqueta y el espaciado de la tarjeta. La pantalla es un muestrario, con contenido diferente de las pantallas funcionales. La comparación fue visual, sin certificación de igualdad píxel a píxel. Los vectores equivalentes presentan pequeñas diferencias de trazo respecto a SDS.

Las capturas de [vista general](preview.png), [paleta](palette.png), [tipografía](type.png) y [cristal](glass.png) se guardan solo como documentación. El muestrario presenta los hexadecimales en el orden ARGB de Flutter. Las pruebas de widgets recorren el contenido a 320 × 640 con texto al 200 %, 390 × 844 al 100 % y 480 × 900 al 130 %.

El lector SVG avisa de que no procesa feFlood y feBlend en las auras exportadas. En estos recursos preparan un fondo transparente para el desenfoque. El filtro nativo de Flutter aplica el sigma del SVG sobre la elipse transparente. No se ha medido el rendimiento en un teléfono físico de gama media.
