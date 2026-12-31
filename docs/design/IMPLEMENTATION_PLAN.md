# Turnia · Plan de implementación

La entrega se limita a la presentación Flutter. Se conservan la base Drift, los cálculos, los avisos y las cinco ramas de GoRouter. Cada etapa termina con comprobación, registro en PROGRESS.md y commit local. No se publica el trabajo.

1. **A · Sistema visual.** Recuperar el árbol de los doce marcos, las referencias gráficas y los valores ya documentados. Completar paleta, Inter, vectoriales locales, fondo, sombras y movimiento accesible. Validar con la vista previa.
2. **B · Componentes.** Unificar el contenedor adaptable, el encabezado, la navegación flotante, los controles, las tarjetas, los calendarios y la presentación de errores. Probar en tamaños compactos y con texto ampliado.
3. **C · Pantallas.** Aplicar los componentes a Inicio, calendario mensual y semanal, detalle del día, registro, planificación, reprogramación, historial, ingresos, período de pago, ajustes y estadísticas. Verificar los doce estados en un emulador Android exclusivo de pruebas. Comparar y corregir las diferencias.
4. **D · Auditoría.** Revisar accesibilidad, tamaños, desplazamiento, teclado, avisos y persistencia. Ejecutar análisis, pruebas, integración Android y APK de depuración. Documentar capturas y limitaciones.

## Referencias y aislamiento

El archivo reference-layout.xml conserva las coordenadas recuperadas del tablero 4:2. Se utiliza el material local de las consultas anteriores. Las propiedades desconocidas se estiman a partir de los componentes documentados. Los ejemplos de validación viven fuera de lib y se ejecutan con proveedores aislados. Las capturas son evidencia y no se empaquetan como fondos.
