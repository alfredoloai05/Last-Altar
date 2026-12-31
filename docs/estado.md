# Estado de la campaña y criterios de salida

## Contenido implementado

La [validación del hito 03](validacion-hito-03.md) recoge las pruebas y decisiones pendientes. La distribución por TestFlight requiere autorización.

- Cuatro dificultades, exploración continua por regiones de 32 × 32, niebla de guerra, terreno inicial protegido, caminos, islas, aldeas, santuarios y mazmorras con rutas alternativas.
- Cinco grandes ambientes de lanzamiento. El paisaje boscoso combina claros y árboles. También hay mármol, ceniza, inframundo y Vacío. Cada terreno tiene recursos y encuentros propios. Los siete ambientes adicionales pertenecen a la expansión prevista.
- Ciclos de duración progresiva, velocidad de 1× a 3×, pausa del sistema, recompensa al amanecer, defensa durante la exploración y combate a velocidad normal con jefes.
- Cinco torres base, murallas y puertas, cuatro trampas, producción diurna con mantenimiento y prisma de cristales. Hay mejoras, fusiones, reparación, reubicación y desmontaje.
- Diez estilos de combate, seis rarezas de equipo, atributos manuales, especializaciones aleatorias, mochila, fabricación, comercio, sacrificios y compañeros con órdenes.
- [Aventura del hito 03](aventura.md) con técnicas combinables, preparados, runas, conjuntos, maestrías, refugio, profesiones, vínculos, clima, leyendas y objetivos opcionales.
- [Guardia nocturna](aventura.md#la-guardia-nocturna) con tres escuadras, patrullas, repliegue, tratamiento de heridos y un parte al amanecer. Volver herido al frente requiere confirmación individual.
- [Del campamento al reino](aventura.md#del-campamento-al-reino) con siete rangos, metas por campaña, mejoras acumulables de Talleres y Baluartes y avisos para recuperar servicios. [Barrios](aventura.md#barrios-y-oficios) reúne cinco grupos de edificios, sus avisos, puestos y ubicación. Los vecinos hacen recorridos diurnos entre vivienda y trabajo.
- [Memoria del altar](aventura.md#memoria-del-altar) guarda un plano por ascenso, hasta seis por campaña, y permite comparar los edificios cercanos al altar incluso después de un asedio. Los ascensos anteriores sin plano conservan sus beneficios.
- La llama celebra los ascensos al volver al mundo y las estructuras visibles muestran la reconstrucción al pagar una reparación. Ambos efectos respetan las opciones de partículas y movimiento reducido. Las animaciones no se guardan en la campaña.
- El mundo de generación 5 despeja la zona inicial y separa criptas y portales. Los mundos anteriores conservan su distribución. Se puede recuperar piedra de las ruinas una sola vez por lugar y campaña.
- Afinidad irreversible en los extremos. El diario conserva decisiones de 18 capítulos y el último desenlace modifica la campaña sin detener la supervivencia.
- Tres campañas locales. El guardado conserva el estado de la simulación en SQLite y las diferencias de las regiones en archivos comprimidos. Al caer el altar, una sola transacción archiva la crónica, consolida las estadísticas y libera el espacio. La pantalla de legado también contabiliza el último guardado de las campañas activas.
- [Duelo y forja](duelos-y-forja.md) con carga por familia, interrupciones, ocho reacciones y tres piezas de La Marea.
- [Regiones](regiones.md) con estaciones, incendios, viajeros, aldeas sitiadas y faros recuperables. Se guardan huellas recientes y cambios permanentes por separado.
- [Asedios](asedios.md) con campos temporales, señales, pactos y aperturas de contraataque.
- [Recuerdos y retos](aventura.md#fotos-retos-y-repeticiones) con pausa fotográfica, dos planos comparables, crónicas verticales, repetición opcional en memoria y códigos locales.

## Valores iniciales de balance

Las campañas nuevas empiezan con una espada común equipada. Cada ataque básico requiere una pulsación. Las torres y los compañeros conservan su autonomía. Las partidas antiguas mantienen su equipo y los niveles ya adquiridos. Consulta los [costes, desbloqueos y pruebas de supervivencia](equilibrio.md).

El minimapa orienta la flecha del héroe según su dirección. La bandera marca el destino, los escudos turquesa identifican a los aliados, los rombos rojos señalan amenazas y la corona identifica al jefe. Al alejarse, aparece una señal de regreso al altar. Los viajes sugeridos desde Compañeros y Comercio solo usan casillas conocidas y se pueden interrumpir con el joystick.

El primer día dura 150 segundos a velocidad normal. La primera invasión tiene una ventana de 53 segundos y termina tras la última aparición y la eliminación de los enemigos. La resurrección tarda 6 segundos, devuelve la mitad de la vida y concede 4 segundos de protección. El regreso mágico consume 5 cristales. El protagonista recibe tres puntos de atributo por nivel. Las afinidades cambian mediante decisiones y acciones. El prisma se habilita el día 3, la producción mejora el día 6 y el desgaste baja el día 11. Son parámetros ajustables de esta versión.

Los encuentros nocturnos especiales priorizan al jefe más poderoso cuando coinciden varios intervalos. Las primeras citas son el Minotauro en la noche 5, la Hidra en la 10, Medusa en la 25, Hades en la 50, Poseidón en la 75, Cronos en la 100, el eco de Zeus en la 150 y el Vacío en la 300. Las escenas de jefe son presentaciones y despedidas breves que se pueden omitir.

## Guardado y uso sin red

Hay puntos de guardado cada 20 segundos de juego activo, al cambiar de fase o de espacio exterior e interior, al pasar al fondo y al guardar y salir. El cierre forzado del proceso puede impedir recibir el último evento del sistema. Al volver se recupera el último guardado completo. Las regiones compartidas sin cambios se reutilizan y los archivos huérfanos se retiran después de publicar una instantánea.

## Pendiente de validación para distribución

- Probar en teléfonos y tabletas físicos. Revisar sesiones largas en modo avión, interrupciones de audio y llamadas, cierres abruptos, suspensión, espacio insuficiente y uso de batería.
- Medir tiempos de cuadro con gráficos, temperatura y memoria bajo asedios grandes. Las simulaciones automatizadas no miden el rendimiento gráfico del teléfono.
- Calibrar la economía y la dificultad durante campañas completas hasta la noche 100 y después. Revisar la legibilidad de los indicadores, variedad de eventos, transiciones de audio y animaciones con jugadores.
- Las visitas comerciales tienen un encargo de abastecimiento. Las presentaciones de jefes usan el motor de juego. La variedad de encargos, escenas y enemigos se puede ampliar.
- La versión personal funciona sin publicidad, compras internas, cuentas ni servidores. Los cosméticos actuales son gratuitos. Si se decide publicar, la [ruta de hito/03](ruta-hito-03.md) propone evaluar un pago único por descarga.
- Confirmar identificadores, firmas, distribución, fichas y revisión de las dos tiendas. Los identificadores provisionales son club.lastaltar.last_altar en Android y club.lastaltar.lastAltar en iOS.
