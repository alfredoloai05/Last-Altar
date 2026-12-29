# Arte y sonido de LAST ALTAR

El APK y la aplicación de iOS incluyen todos los archivos utilizados en tiempo de ejecución. La cuadrícula de referencia del héroe es de 48 píxeles. Los jefes, torres y objetos grandes necesitan más espacio. La cámara usa una proyección 2:1.

| Recurso | Dónde se edita |
|---|---|
| Fondo con el héroe de espaldas y altar encendido | assets/horizon.webp y lib/ui/menu.dart |
| Logotipo de piedra, grietas y oro | assets/title.webp |
| Emblema de la aplicación | assets/altar.webp, android/app/src/main/res y ios/Runner/Assets.xcassets |
| Héroe, poses, retratos y herramientas | lib/render/hero.dart |
| Paleta, rostros, cabello y marcas | lib/render/hero_pixels.dart |
| Túnica, coraza, brazos, sandalias y capa | lib/render/hero_costume.dart |
| Armas y escudos | lib/render/hero_gear.dart |
| Alas, halo y partículas de afinidad | lib/render/hero_evolution.dart |
| Pedestal del editor | assets/hero_dais.webp y lib/ui/menu.dart |
| Enemigos, jefes y monturas | lib/render/creatures.dart |
| Altar, murallas, torres, trampas y producción | lib/render/buildings.dart |
| Paisaje, ruinas y objetos del mundo | lib/render/ground.dart y lib/render/ruins.dart |
| Ataques, indicadores y partículas | lib/render/effects.dart |
| Colores y emblemas de Olimpo, Bronce de Ares y Marea de Poseidón | lib/render/livery.dart |
| Música original del día y del asedio | assets/audio/dawn.mp3 y assets/audio/siege.mp3 |
| Ataque, construcción y recolección | assets/audio/cut.wav, build.wav y gain.wav |
| Tipografía de los títulos | Cormorant, subconjunto en assets/Title.ttf. Licencia SIL OFL incluida en assets/OFL.txt |

Las ilustraciones de portada, marca, pedestal e ícono se generaron para el juego y se empaquetaron en formatos móviles. Las dos pistas instrumentales se generaron para el proyecto. Los efectos puntuales se sintetizaron por separado.

La escena genera sprites con primitivas de dibujo, conserva los cuadros reutilizables en un atlas de memoria y los escala sin suavizado. Los fotogramas y variantes del juego se definen en código. No hay que descargar paquetes de imágenes al iniciar la aplicación.

## Cambiar un aspecto

En **Ajustes → Aspectos** se eligen por separado la indumentaria y el acabado de la fortaleza. La aplicación conserva ambos en las preferencias locales y los aplica a la creación del héroe y al mundo. Las claves de aspecto afectan al dibujo. La prueba de renderizado compara los píxeles resultantes y verifica que las reglas se mantienen intactas.


## Revisión visual por familias

| Orden | Familia | Alcance |
|---|---|---|
| 1 | Héroe | Personaje, equipo, acciones, retratos y evolución de la afinidad |
| 2 | Entorno y objetos | Terrenos, vegetación, ruinas, recursos, cofres y portales |
| 3 | Construcciones | Altar, torres, edificios productivos, murallas, puertas y trampas |
| 4 | Compañeros y monturas | Criaturas domesticables, marcha y vínculo con el héroe |
| 5 | Enemigos | Siluetas, familias y especializaciones de las invasiones |
| 6 | Jefes y titanes | Escala, puntos débiles, fases y anticipación de ataques |
| 7 | Dioses y entidades | Deidades, Custodios, Devastadores y Vacío |

Para cada familia, comparar el dibujo anterior y el nuevo con la misma escala, revisar en el juego de día y de noche, probar zoom y movimiento, y retirar los recursos que ya no tengan consumidores. Las familias siguientes conservan sus dibujos hasta su revisión.

### Héroe · hito/02

La base usa capas de píxeles de paleta indexada. Un punto representa transparencia. Cada fila de texto en las máscaras corresponde a una fila del sprite. La referencia es de 48 px de alto. Los píxeles del equipo y las transformaciones pueden superar ese límite. El atlas conserva el ancla de los pies y deja espacio para alas, cuernos y montura.

El editor, la ficha y la escena comparten el retrato. El indicador de vida usa la cabeza y el cuello del mismo personaje. La coraza se lee del equipo existente y el color de su gema refleja la rareza. El render toma la fase de ataque de la duración del proyectil y reconoce la recolección para mostrar un hacha o un pico. Estas decisiones visuales no escriben en el inventario ni cambian el daño, los tiempos o el formato de guardado.

Para comprobar diferencias entre aspectos, afinidades y equipo, ejecutar `flutter test --no-pub test/render`. El conjunto incluye pruebas de bordes, actualización de los retratos y estabilidad de la simulación.
