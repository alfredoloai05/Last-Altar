# Equilibrio de campaña · Hito 03

En Héroe, una partida nueva empieza con una espada común de +2 de daño, 30 de madera, 16 de piedra y 2 de hierro. Alcanza para una torre de arqueros. Una segunda torre del mismo tipo exige más madera y piedra. El primer cofre cercano aporta provisiones y los edificios productivos deben completar un ciclo diurno antes de entregar recursos.

La primera mejora de una torre y la primera fusión de dos torres iguales se habilitan al amanecer del día 3, después de defender el altar dos noches. Sigue haciendo falta pagar la mejora o entregar la otra torre. Se pueden reforzar murallas, puertas y trampas desde el primer día. Las partidas guardadas conservan el equipo y los niveles que ya tenían.

| Progreso | Primer día disponible |
|---|---:|
| Torres de nivel 2, 3, 4 y 5 | 3, 6, 11 y 21 |
| Fusiones secretas y legendarias | 6 y 11 |
| Mejoras de equipo desde el segundo rango hasta el mítico | 3, 6, 11, 21 y 31 |

## Primera salida · Ritmo B

El reloj usa el día de campaña. Subir de nivel no adelanta el anochecer. Los primeros cinco ciclos conservan sus tiempos. A partir del sexto, cada minuto de luz corresponde a veinte segundos de noche ordinaria. Los eclipses duran un 60 % más. Las cifras de noche describen la ventana de invasión. El amanecer llega al agotar las apariciones y eliminar a los invasores, incluso si quedan segundos o el reloj llegó a cero.

| Días | Luz a 1× | Noche ordinaria a 1× |
|---|---|---|
| 1 a 5 | De 2:30 a 3:00 | De 0:53 a 1:05 |
| 6 a 10 | 4:00 | 1:20 |
| 11 a 15 | 5:00 | 1:40 |
| 16 a 20 | 6:00 | 2:00 |
| 21 a 39 | 7:00 | 2:20 |
| 40 a 54 | 7:30 | 2:30 |
| 55 a 69 | 8:00 | 2:40 |
| 70 a 84 | 8:30 | 2:50 |
| 85 a 99 | 9:00 | 3:00 |
| 100 a 124 | 9:30 | 3:10 |
| 125 en adelante | 10:00 | 3:20 |

La ampliación después del día 25 aplica treinta segundos cada quince días completos hasta el 105. Veinte días después llega el último aumento. El día 100, por ejemplo, el eclipse extiende los 190 segundos nocturnos a 304. Una partida anterior mantiene aproximadamente el porcentaje de experiencia y de luz al reanudar. Si ya era de noche mantiene su contador y su oleada.

Desde el día 2, las patrullas tienen un presupuesto aproximado del 5 % de los enemigos de una noche ordinaria, redondeado al entero más cercano y limitado a tres oportunidades por minuto de luz. En Héroe con llama en Equilibrio hay una oportunidad el día 2 y cinco el día 25. Solo aparecen fuera de las ocho casillas que rodean el altar por eje. No se acumulan mientras recoges, luchas o estás en casa. El exterior se congela al entrar en una mazmorra. La producción automática se reparte a lo largo del nuevo día con el mismo tiempo de trabajo total de la curva anterior. Se conservan los bonos de la llama, los trabajadores y la tecnología.

Para subir de nivel hacen falta 80 + 30 × nivel de experiencia. Una baja personal da 5, una indirecta da 1 y un jefe da 36. Se mantienen las recompensas por explorar, recolectar, construir y fabricar.

### Comparación con la versión anterior al paso 01.1

Cinco semillas en Héroe con estrategia activa y llama en Equilibrio. La referencia es `9af6ac0`. Ambas versiones superaron diez noches en las cinco partidas. En la nueva curva, el nivel al completar la noche diez fue 7 en cuatro partidas y 8 en una. El ritmo de las noches avanzadas y los controles táctiles quedan pendientes de probar en el teléfono.

| Noches superadas | Nivel anterior | Nivel con ritmo B |
|---|---|---|
| 1 | 2 | 1 |
| 2 | 3 | 2 |
| 10 | 9 | 7 a 8 |

```bash
for seed in 240425 144 473 78 9; do
  for nights in 1 2 10; do
    dart tool/survival.dart "$seed" "$nights" Héroe active
  done
done
```

## Comparaciones históricas previas al paso 01.1

### Al terminar la segunda noche

Promedio de cinco semillas con defensa activa. La referencia es la revisión `81d8618`. La producción en reposo solo cuenta recursos recibidos de día, sin movimiento ni enemigos. La vida mínima es la media del valor más bajo registrado en cada partida.

| Indicador | Héroe antes | Héroe ahora | Pesadilla antes | Pesadilla ahora |
|---|---:|---:|---:|---:|
| Construcciones realizadas | 13,8 | 3,6 | 13 | 2,8 |
| Mejoras de torres | 13,8 | 0 | 14,4 | 0 |
| Nivel del héroe | 5 | 3 | 5 | 3 |
| Producción en reposo | 634,4 | 45,6 | 645 | 42,6 |
| Oro en el almacén | 144,6 | 40,6 | 181,8 | 48,4 |
| Vida mínima del héroe | 100 % | 56,6 % | 100 % | 30,6 % |

## Supervivencia del altar

Cada celda indica cuántas de las cinco fortalezas superaron la noche indicada. La muerte del héroe permite resucitar si el altar sigue en pie. En Héroe, por ejemplo, las cinco fortalezas activas superaron la noche 5 con una media de dos caídas del personaje, contando también los sacrificios.

| Modo | Activa N2 | Pasiva N2 | Activa N5 | Pasiva N5 | Activa N10 | Pasiva N10 |
|---|---:|---:|---:|---:|---:|---:|
| Aprendiz | 5 | 5 | 5 | 5 | 5 | 5 |
| Héroe | 5 | 5 | 5 | 1 | 5 | 0 |
| Pesadilla | 5 | 0 | 5 | 0 | 5 | 0 |
| Caos | 5 | 2 | 5 | 0 | 3 | 0 |

En Aprendiz, al finalizar la quinta noche, la media de vida mínima del héroe fue del 71 % con defensa activa y del 23,8 % con defensa pasiva. Conviene comprobar en el teléfono si la transición desde Aprendiz a Héroe resulta demasiado brusca.

### Héroe en 50 mundos adicionales

Probamos la revisión `27e8992` con las semillas `109 × n + 7` para n de 1 a 50. En cada mundo repetimos las dos estrategias con dos límites de noches. Fueron 200 ejecuciones en total. Las cifras de vida mínima, caídas y construcciones son promedios por partida.

| Objetivo y estrategia | Altares en pie | Vida mínima del héroe | Salud mínima del altar | Caídas del héroe | Construcciones |
|---|---:|---:|---:|---:|---:|
| Noche 2 con defensa activa | 50/50 | 54,18 % | 98,14 % | 0 | 3,20 |
| Noche 2 con defensa pasiva | 48/50 | 14,90 % | 53,88 % | 1,72 | 3,16 |
| Noche 5 con defensa activa | 50/50 | 26,56 % | 90,28 % | 0,18 | 8,22 |
| Noche 5 con defensa pasiva | 21/50 | 1,20 % | 8,76 % | 6,44 | 7,50 |

La primera defensa da margen para aprender. Sin intervención nocturna, 48 de los 50 altares aún resistieron la segunda noche, aunque su salud mínima media cayó al 53,88 %. La diferencia entre las dos estrategias fue mayor en la quinta noche. Ninguna partida con límite de dos noches registró mejoras de torre. La defensa activa usó una media de 19,1 ataques manuales en las dos primeras noches. La pasiva registró cero.

Para contrastarlo en el teléfono, conviene empezar en un espacio nuevo de Héroe, practicar el desplazamiento mientras se golpea y comprobar si se pueden distinguir los ataques de los dos flancos en la segunda noche. Una campaña anterior retiene su equipo y recursos, de modo que su primera hora puede resultar distinta.

### Pesadilla con objetivo de 100 noches

| Semilla | Noches activas antes | Noches activas ahora | Muertes ahora | Sacrificios de habilidad ahora | Noches pasivas ahora |
|---|---:|---:|---:|---:|---:|
| 42 | 100 | 19 | 36 | 17 | 1 |
| 405 | 100 | 14 | 16 | 13 | 1 |
| 2026 | 100 | 39 | 92 | 31 | 1 |
| 123456 | 100 | 11 | 15 | 11 | 1 |
| 240425 | 100 | 49 | 14 | 40 | 1 |

Las cinco partidas activas anteriores también utilizaban sacrificios para evitar morir. Las cifras de muertes y sacrificios son de la versión actual. Una muerte del héroe deja el altar sin su ayuda durante seis segundos.

### Exploración, arco y compañeros

Para separar el valor de la exploración del de los sacrificios, repetimos la ruta ampliada eligiendo siempre la resurrección cuando el héroe recibía un golpe mortal.

| Semilla | Noches con sacrificios | Habilidades entregadas | Noches sin sacrificios | Resurrecciones sin sacrificar |
|---|---:|---:|---:|---:|
| 42 | 69 | 58 | 100 | 49 |
| 405 | 100 | 79 | 89 | 17 |
| 2026 | 94 | 83 | 89 | 22 |
| 123456 | 99 | 85 | 89 | 28 |
| 240425 | 100 | 82 | 69 | 23 |

Dos de las cinco partidas con sacrificios y una sin ellos llegaron a la noche 100. Las tres sufrieron decenas de caídas del personaje. Conservar las habilidades puede compensar dejar la fortaleza sin el héroe durante la resurrección. Conviene probar esta decisión en el teléfono antes de cambiar su coste. Las existencias de materiales en las campañas largas todavía pueden crecer mucho.

## Reproducción y límites

Desde la raíz del proyecto, cambia la semilla, el límite de noches (1 a 100), el modo y la estrategia. Los informes salen en JSON.

```sh
dart tool/survival.dart 240425 2 Héroe active
dart tool/survival.dart 240425 5 Aprendiz passive
dart tool/survival.dart 240425 100 Pesadilla active
dart tool/survival.dart 240425 100 Pesadilla passive
dart tool/survival.dart 240425 100 Pesadilla revive
dart tool/survival.dart 240425 100 Pesadilla ranger
dart tool/survival.dart 240425 100 Pesadilla rangerRevive
```

- `active` recolecta de día y prioriza arqueros e Ingeniería. Por la noche persigue enemigos cerca del altar, pulsa el ataque cuando puede alcanzar a un blanco, usa poderes, se cura y repara estructuras.
- `passive` sigue el mismo plan diurno. De noche solo resuelve elecciones obligatorias y omite las presentaciones. Las torres siguen atacando. El campo `ataquesManuales` debe valer cero.
- `revive` juega como `active` y elige la resurrección en vez de perder una habilidad.
- `ranger` añade aldea y santuario al recorrido, elige la primera opción de los capítulos disponibles, intenta forjar un arco, domestica cuando puede y compra materiales. Un arma puede romperse y los compañeros pueden morir durante una invasión.
- `rangerRevive` sigue la ruta ampliada y elige resucitar en el altar.

Todas las estrategias parten del inventario inicial. Las tres primeras siguen un recorrido fijo de nueve puntos y omiten las recompensas del diario, el comercio y los compañeros. Ninguna aprovecha las mazmorras ni las fusiones. El ataque anterior era automático y el plan de construcción cambió para priorizar la primera torre. La comparación mide el efecto conjunto del nuevo balance y los controles. Cinco semillas por estrategia sirven para detectar regresiones, pero no predicen las probabilidades de victoria de una persona.

Las pruebas de [progresión](../test/game/progression_test.dart) cubren la espada, el prólogo, los cofres, los plazos, los costes y la persistencia. [La simulación de la primera noche](../test/game/headless.dart) comprueba por separado una torre de arqueros y un héroe quieto en doce semillas por dificultad.

## Hito 03 · Llama y exploración

En diez mundos probamos el horizonte de diez noches con el jugador automatizado de `tool/survival.dart`. En la estrategia activa, el jugador recolecta, construye y combate. En la pasiva prepara la fortaleza de día y deja las defensas actuar por la noche. El objetivo se alcanza si sobrevive el altar. El héroe puede morir y resucitar varias veces. Una partida termina antes de la décima noche si cae el altar.

| Estrategia | Dificultad | Altares que llegaron a diez noches | Media de noches superadas, máximo diez | Muertes del héroe por campaña |
|---|---|---:|---:|---:|
| Activa | Aprendiz | 10/10 | 10,0 | 0,0 |
| Activa | Héroe | 10/10 | 10,0 | 0,8 |
| Pasiva | Héroe | 0/10 | 4,0 | 4,3 |
| Activa | Pesadilla | 8/10 | 9,3 | 3,4 |
| Activa | Caos | 7/10 | 9,4 | 2,0 |

Al ampliar Pesadilla activa a cien noches con las mismas semillas se superaron 4, 9, 11, 14, 15, 19, 20, 24, 24 y 59 noches, ordenadas de menor a mayor. La mediana fue de 17. El resultado puede variar con la estrategia. El jugador simulado usa la llama en Equilibrio y sus habilidades habituales. Los datos no miden el dominio de las esquivas, los nuevos hechizos ni los tiempos de reacción de una persona en pantalla táctil.

Para reproducir las campañas desde la raíz del proyecto con Flutter 3.50.4, tras instalar dependencias, ejecuta los siguientes comandos en Bash.

```bash
for seed in 143 7281 1307 240425 66492 65 127711 45576 673 12445; do
  dart tool/survival.dart "$seed" 10
  dart tool/survival.dart "$seed" 10 Héroe passive
  dart tool/survival.dart "$seed" 100 Pesadilla active
done
```

Para afinar la dificultad, interesa comparar estas estrategias con la de una persona que aprovecha los sellos, ataques cargados y la intensidad de la llama. También conviene registrar qué hizo perder cada campaña, especialmente ante los grupos de saboteadores.
