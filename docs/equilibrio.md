# Supervivencia en Pesadilla

El bot activo completó 100 noches en cinco mundos. Antes de contar una muerte, el juego ofrece perder una habilidad y resistir. La política habitual elige esa opción siempre que puede. Las 24 veces que la utilizó había un jefe vivo. El registro identifica la coincidencia con el jefe, sin atribuirle necesariamente el golpe.

| Semilla | Habilidades sacrificadas | Mínimo de vida del altar | Muertes al optar por resucitar | Noches completas con defensa pasiva |
|---|---:|---:|---:|---:|
| 42 | 5 | 51 % | 3 | 100 |
| 405 | 4 | 69 % | 3 | 100 |
| 2026 | 4 | 49 % | 10 | 99 |
| 123456 | 5 | 57 % | 6 | 59 |
| 240425 | 6 | 63 % | 7 | 100 |

Las dos primeras columnas de rendimiento corresponden al bot activo. Las otras dos cambian una política cada vez. Si el bot opta por resucitar, acumula 29 muertes y las cinco fortalezas sobreviven. Si se retiran las acciones manuales de combate y las reparaciones de noche, manteniendo la progresión, el ataque básico y los sacrificios, caen dos altares en las noches 60 y 100.

## Reproducción

Desde la raíz del proyecto, con Dart instalado, sustituye la semilla por cualquiera de las anteriores.

```sh
dart tool/survival.dart 240425 100 Pesadilla active
dart tool/survival.dart 240425 100 Pesadilla revive
dart tool/survival.dart 240425 100 Pesadilla passive
```

Sin dificultad ni estrategia se mantienen los cuatro modos y el comportamiento original. El informe distingue muertes, sacrificios, caídas totales, vida mínima del altar, noches de sacrificio, jefes presentes y torres de arqueros de nivel 5 al amanecer del día 5.

## Qué conviene medir a continuación

En las cinco partidas activas ya hay seis torres de arqueros al máximo al amanecer del día 5. Ingeniería y Bastión siguen aumentando el daño después. En una variante experimental se aumentó gradualmente la salud de los enemigos comunes de Pesadilla entre las noches 26 y 100 hasta un 20 %. El bot activo gastó 38 habilidades en vez de 24 y volvió a superar las cinco partidas. La defensa pasiva volvió a superar tres. La variante quedó fuera del juego.

La siguiente comparación debería aislar el coste de las últimas mejoras de las torres y el efecto de acumular Ingeniería y Bastión. Cinco semillas con la misma estrategia sirven para comparar versiones, pero no estiman la dificultad que encontrará una persona al jugar por primera vez. Conviene contrastarlas con partidas en el teléfono antes de cambiar las reglas.
