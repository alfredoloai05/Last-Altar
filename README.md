# LAST ALTAR · El último altar

Una llama, una fortaleza y un universo que solo sobrevive mientras el altar siga en pie. Juego isométrico para Android e iOS con Flutter y Flame. Las campañas se ejecutan y guardan en el dispositivo, sin cuentas, anuncios ni ventajas de pago.

## Primeros pasos

1. Elige uno de los tres espacios, crea el personaje y selecciona la dificultad con las flechas bajo el retrato. El diario guarda cada decisión.
2. Durante el día, toca árboles, rocas y vetas. Puedes mover al héroe con el joystick y ajustar el zoom con dos dedos. Los recursos llegan al almacén sin viajes de regreso.
3. Abre **Construir** y levanta una torre cerca de la llama. Toca una construcción para repararla, mejorarla, trasladarla o desmontarla. Después de resistir dos noches, podrás subir torres a nivel 2 o fusionar dos iguales. El juego muestra qué torre se consumirá antes de confirmar.
4. Pulsa la espada o **J** una vez por golpe. Toca a un rival para marcarlo. Mantén **Cargar** o **K** y suelta cuando brille. Pulsa el escudo para bloquear o desliza desde él para esquivar. Las torres y los compañeros actúan por su cuenta.
5. Junto al joystick tienes **Equipo**, **Compañeros**, **Alquimia** y **Comercio**. El frasco de la izquierda abre el taller. El de la derecha consume la mezcla que llevas en el cinto. En **Objetivos** puedes consultar doce retos opcionales y cobrar sus recompensas en cualquier orden.
6. Toca el minimapa para planificar tu ruta. Busca el Jardín de Perséfone en **Menú → Leyendas**. Si exploras de noche, la fortaleza sigue luchando. Dentro de una mazmorra o grieta, el exterior se congela.
7. Usa **Pausa → Guardar y salir** para volver al título. Si el altar se destruye, la campaña termina y sus estadísticas se incorporan al legado. Ninguna mejora de combate se transfiere a otro universo.

Consulta la [guía del hito 03](docs/aventura.md) para preparar combinaciones de hechizos, levantar el refugio y ajustar el riesgo de la invasión.

## Entorno

Versión de referencia de Flutter 3.50.4 y Dart 3.14.4. Para Android se usaron JDK 21, plataformas SDK 35 y 36 y NDK 28.2.13676358. Para iOS se necesita un equipo macOS con Xcode. Las pruebas de SQLite en Linux utilizan la biblioteca del sistema, disponible en Debian y Ubuntu con el paquete libsqlite3-dev. La descarga de dependencias durante el desarrollo necesita conexión. El juego instalado incluye sus recursos locales.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --coverage
dart tool/coverage.dart
dart test/game/headless.dart
dart tool/survival.dart 240425 10
flutter run
```

La prueba estadística recorre 12 semillas por dificultad con una torre y el héroe quieto en la primera noche. La prueba de carga mide la mediana de cinco muestras de simulación de 120 pasos con 100, 500 y 1.000 enemigos. Los tiempos excluyen dibujo, audio y pantalla táctil. La simulación de supervivencia permite elegir semilla, objetivo de 1 a 100 noches, dificultad y estrategia. Distingue la derrota del límite de ejecución.

Consulta el [análisis de Pesadilla](docs/equilibrio.md) para comparar sacrificios, resurrecciones y defensa pasiva.

### Compilar

```sh
flutter build apk --release
flutter build ios --release --no-codesign
```

La configuración de Android usa la firma local de desarrollo. El comando de iOS comprueba la compilación sin firma. Para distribuir hacen falta las identidades definitivas de aplicación y firma del propietario. No se incluyen secretos ni claves en el repositorio.

Para instalar la versión de prueba con firma de distribución, sigue la [guía de Codemagic y TestFlight interno](docs/testflight.md).

## Organización

| Carpeta | Contenido |
|---|---|
| lib/game | Simulación determinista, navegación, economía, oleadas, IA y regiones del mundo |
| lib/domain | Historia ramificada, fabricación, equipo y sacrificios |
| lib/render | Escena isométrica, cámara y sprites de pixel art |
| lib/ui | Menús, diario, bestiario, controles y paneles táctiles |
| lib/data | Persistencia con Drift, SQLite y regiones comprimidas. Reproducción de audio local |
| lib/main.dart | Arranque, Riverpod, ciclo de vida, paso fijo y coordinación de pantallas |
| test | Pruebas de reglas, guardado, presentación, renderizado y simulaciones |

## Próxima versión para TestFlight

La [ruta de hito/03 · Del altar a la civilización](docs/ruta-hito-03.md) organiza las próximas mejoras en 13 etapas con entregas pequeñas, decisiones visuales y pruebas de aceptación.

Trabajamos en `hito/03` con pruebas locales centradas en cada cambio. Los envíos a esta rama no inician las compilaciones móviles de GitHub Actions. Al cerrar la versión, validamos el conjunto de mejoras y esperamos la aprobación de Alfredo antes de integrarlo en `hito/02`. Alfredo inicia manualmente el build de Codemagic desde `hito/02` para TestFlight interno.

La rama `main` se reserva para versiones estables. El flujo de GitHub Actions incluye análisis, pruebas, comprobación del 80 % de cobertura en juego y dominio y compilaciones móviles. El flujo no publica en tiendas.

- [Estado y validación para lanzamiento](docs/estado.md)
- [Arte, sonido y personalización](docs/recursos.md)
