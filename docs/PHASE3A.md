# Fase 3A
Se implementaron configuración inicial, perfil, reglas por fecha de vigencia, excepciones y confirmación automática. SQLite migra de v1 a v2 mediante una tabla JSON adicional. Los usuarios con registros acceden directamente a la agenda y pueden configurar las nuevas preferencias en Ajustes.

La recurrencia se proyecta al consultar fechas y se materializa al editar o eliminar una jornada individual. Los cambios de horario se aplican desde hoy o una fecha futura. Las reversiones manuales quedan excluidas de nuevas confirmaciones automáticas. La tarea JobScheduler de Android intenta reconciliar cada 15 minutos, además del inicio, reanudación y temporizador de la app.

Feriados calculados offline mediante Pascua gregoriana. Martes de Carnaval y Viernes Santo son los días móviles nacionales. Se añade el lunes compensatorio al coincidir con domingo. Los cierres institucionales se introducen como excepciones. Fuentes consultadas el 31 de diciembre de 2026.
- [MITRADEL, Carnaval](https://www.mitradel.gob.pa/mitradel-reitera-pago-extraordinario-a-quienes-laboren-el-martes-de-carnaval/)
- [MITRADEL, noviembre y compensación dominical](https://www.mitradel.gob.pa/jornada-laboral-en-dias-nacionales-y-su-remuneracion-segun-el-codigo-de-trabajo/)
- [MITRADEL, eliminación de puentes automáticos](https://www.mitradel.gob.pa/comunicado-6/)
- [Ley 291 de 2022](https://www.gacetaoficial.gob.pa/storage/gacetas/2022/03/29507_B/90994.pdf)

Pasaron 31 pruebas y el análisis. Se compiló Android y se forzó JobScheduler en API 35, observando el arranque del motor Flutter secundario. No se verificaron restricciones de todos los fabricantes. Google Calendar permanece pendiente de fase 3C.
