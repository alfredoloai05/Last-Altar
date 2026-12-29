# Arte y sonido de LAST ALTAR

El APK y la aplicación de iOS incluyen todos los archivos utilizados en tiempo de ejecución. La cuadrícula de referencia del héroe es de 48 píxeles. Los jefes, torres y objetos grandes necesitan más espacio. La cámara usa una proyección 2:1.

| Recurso | Dónde se edita |
|---|---|
| Fondo con el héroe de espaldas y altar encendido | assets/horizon.webp y lib/ui/menu.dart |
| Logotipo de piedra, grietas y oro | assets/title.webp |
| Emblema de la aplicación | assets/altar.webp, android/app/src/main/res y ios/Runner/Assets.xcassets |
| Héroe, armas, marcas y transformaciones | lib/render/hero.dart |
| Enemigos, jefes y monturas | lib/render/creatures.dart |
| Altar, murallas, torres, trampas y producción | lib/render/buildings.dart |
| Paisaje, ruinas y objetos del mundo | lib/render/ground.dart y lib/render/ruins.dart |
| Ataques, indicadores y partículas | lib/render/effects.dart |
| Colores y emblemas de Olimpo, Bronce de Ares y Marea de Poseidón | lib/render/livery.dart |
| Música original del día y del asedio | assets/audio/dawn.mp3 y assets/audio/siege.mp3 |
| Ataque, construcción y recolección | assets/audio/cut.wav, build.wav y gain.wav |
| Tipografía de los títulos | Cormorant, subconjunto en assets/Title.ttf. Licencia SIL OFL incluida en assets/OFL.txt |

Las ilustraciones de portada, marca e ícono se generaron para el juego y se empaquetaron en formatos móviles. Las dos pistas instrumentales se generaron para el proyecto. Los efectos puntuales se sintetizaron por separado.

La escena genera sprites con primitivas de dibujo, conserva los cuadros reutilizables en un atlas de memoria y los escala sin suavizado. Los fotogramas y variantes del juego se definen en código. No hay que descargar paquetes de imágenes al iniciar la aplicación.

## Cambiar un aspecto

En **Ajustes → Aspectos** se eligen por separado la indumentaria y el acabado de la fortaleza. La aplicación conserva ambos en las preferencias locales y los aplica a la creación del héroe y al mundo. Las claves de aspecto afectan al dibujo. La prueba de renderizado compara los píxeles resultantes y verifica que las reglas se mantienen intactas.
