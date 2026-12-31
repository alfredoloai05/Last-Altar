# LAST ALTAR · Validación de la campaña en hito/03

**Pasos 21 a 39 · Revisión técnica del juego en español**

Esta revisión se hizo con Flutter en Linux. La [ruta](ruta-hito-03.md) contiene el recorrido manual de los 39 pasos. El estado de las casillas depende de la aprobación del jugador. Los escenarios de captura y las pruebas automatizadas son independientes del guardado del teléfono.

## Comprobaciones

- Análisis estático de `lib`, `test` y `tool` sin incidencias.
- 481 pruebas superadas. La cobertura de líneas de lógica de juego fue del **97,91 %** (5.673 de 5.794 en `lib/game` y `lib/domain`). El cálculo excluye el renderizado, la plataforma y los controles de Flutter.
- Las pruebas incluyen campañas guardadas y migración, defensa dentro y fuera de la pantalla, pausa del exterior en mazmorras, reanudación de asedios, recompensas, ocupación de puestos y cierre del archivo al caer el altar.
- Se comprobó la señal de Laberinto al interrumpir un asedio guardado, la conducción de Rayo dentro y fuera de la marea y el aviso de ataque manual de la primera noche.
- La interfaz se ejercitó, entre otros tamaños, a 568 × 320 y 852 × 393. La prueba de cámara abre una campaña, entra en pausa, desplaza el encuadre, oculta controles, vuelve, reproduce y comprueba el reloj y la vista original.
- Se generaron tres PNG de 1080 × 1920 con la crónica de una simulación de 114 noches. Se verificaron los bytes y la cancelación del guardado con un canal de plataforma simulado. El selector nativo en Android e iOS sigue pendiente.

## Primeras diez noches

Se usaron seis semillas por combinación de estrategia y dificultad, para un total de 72 campañas. Cada celda indica cuántas superaron las diez noches. Las que llegaron al límite se detuvieron allí.

| Dificultad | Defensa activa | Sin intervención nocturna | Plan de movilización |
|---|---:|---:|---:|
| Aprendiz | 6 de 6 | 6 de 6 | 6 de 6 |
| Héroe | 6 de 6 | 0 de 6 | 5 de 6 |
| Pesadilla | 5 de 6 | 0 de 6 | 1 de 6 |
| Caos | 4 de 6 | 0 de 6 | 1 de 6 |

La defensa activa usa ataques manuales, habilidades y reparaciones. La pasiva mantiene la planificación diurna y responde las decisiones obligatorias, pero deja las noches a las defensas. En Pesadilla la estrategia pasiva superó exactamente una noche en las seis semillas. En Aprendiz la defensa pasiva aguantó las diez en todas ellas. Conviene comprobar con el jugador si ese margen de aprendizaje le resulta excesivo.

El plan de movilización dedica parte del presupuesto a viviendas, comida y cuarteles antes de seguir reforzando torres. Durante las primeras diez noches solo 3 de 24 campañas de este grupo registraron guardias disponibles de noche. El resultado mezcla el coste de preparar el ejército con su intervención. Con seis semillas las diferencias son orientativas.

## La misma noche con y sin guardia

`armyCheck` sigue el plan militar hasta el amanecer del día elegido, clona el mismo guardado dos veces, licencia a los soldados en una copia y adelanta la noche en ambas. Durante el asedio el héroe no ataca ni repara y se elige la primera opción en las decisiones obligatorias. Este ensayo aísla el despliegue de esa noche. El coste de haber construido las viviendas y los cuarteles es el mismo en ambas copias.

| Caso | Con guardia | Sin guardia |
|---|---|---|
| Aprendiz · 417 · Noche 25 | Dos arqueros. Sobreviven el altar y todas las estructuras. El parte registra un ataque de Doros, que termina herido. | También sobreviven el altar y todas las estructuras. Ambas copias registran 63 bajas y un mínimo de 1.566 de vida del altar. |
| Héroe · 240425 · Noche 10 | Un arquero. Cae el altar, 34 bajas y cuatro estructuras perdidas. | Cae el altar, 35 bajas y dos estructuras perdidas. |
| Pesadilla · 405 · Noche 7 | Sin guardias disponibles al amanecer. | Se omite la comparación. |

En estas dos parejas la guardia no cambió el desenlace. Es una muestra pequeña. Antes de cambiar el daño de los soldados, conviene observar la posición de los arqueros, el alcance de las torres y cuántos invasores llegan a su línea de tiro.

## Campaña prolongada

Semilla 417 en Aprendiz con plan de movilización y un objetivo de 125 noches. Se alcanzó la noche 115 y el altar cayó mientras el héroe resucitaba. El resultado se repitió al generar la crónica para las capturas. La estrategia automática no busca ascensos de ciudad ni completa todas las expediciones.

| Noches completas | Nivel | Enemigos abatidos | Jefes | Muertes del héroe | Máximo de guardias disponibles |
|---:|---:|---:|---:|---:|---:|
| 5 | 4 | 74 | 1 | 0 | 0 |
| 10 | 6 | 200 | 2 | 0 | 0 |
| 25 | 12 | 924 | 5 | 0 | 2 |
| 50 | 20 | 3.217 | 10 | 0 | 2 |
| 100 | 38 | 12.055 | 20 | 46 | 2 |
| 114 y parte de la 115 | 44 | 15.712 | 23 | 105 | 2 |

En Pesadilla y con objetivo de cien noches, la defensa activa en la semilla 417 superó diez y la estrategia militar en la 405 superó seis. Son mundos y estrategias diferentes. La comparación por pares está en la tabla de diez noches. Los encuentros de las noches 150 y 300 se probaron con escenarios específicos.

## Carga sin gráficos

Mediana de cinco muestras de 120 pasos de simulación por tamaño. El proceso de prueba mide el tiempo del paso en este entorno, sin dibujar, mezclar audio ni medir el consumo del teléfono.

| Enemigos | Milisegundos por paso |
|---:|---:|
| 100 | 0,545 |
| 500 | 0,755 |
| 1.000 | 0,818 |

Otro ensayo de primera noche empieza con una torre de arqueros y sin órdenes del héroe. Sobre doce semillas por dificultad sobrevivieron doce en Aprendiz, Héroe y Pesadilla, y diez en Caos. Es un ensayo corto con preparación distinta a la simulación de diez noches.

## Reproducción

Desde la raíz del proyecto con las dependencias instaladas, ejecuta estos comandos en Bash. Las simulaciones no requieren un dispositivo ni una cuenta.

```bash
dart analyze lib test tool
flutter test --no-pub --coverage --concurrency=3 -r expanded
dart tool/coverage.dart
dart test/game/headless.dart
for semilla in 417 405 240425 17 691 9876
do
  for plan in active passive army
  do
    dart tool/survival.dart "$semilla" 10 all "$plan"
  done
done
dart tool/survival.dart 417 125 Aprendiz army
dart tool/survival.dart 417 100 Pesadilla active
dart tool/survival.dart 405 100 Pesadilla army
dart tool/survival.dart 240425 10 Héroe armyCheck
dart tool/survival.dart 417 25 Aprendiz armyCheck
dart tool/survival.dart 405 7 Pesadilla armyCheck
```

## Revisión y distribución

1. Elegir las viviendas, las defensas y las siluetas pendientes de La Marea y de los jefes. Comparar las composiciones Ocaso, Llama y Reino. Se han reutilizado ilustraciones ya disponibles.
2. Revisar movimiento, carga, fijación del blanco y esquiva a dos dedos. Revisar el aviso de peligro con movimiento reducido. Comprobar los volúmenes y la vibración en un dispositivo real.
3. Tras autorizar la integración y la compilación, probar el selector de archivos, cancelación, modo avión, sesiones largas, temperatura, memoria, batería e interrupciones. Repetir con una campaña de la versión anterior y volver a entrar en la mazmorra.
4. Conservar el flujo manual de distribución. La validación local no inicia TestFlight ni publica el juego.
