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
| Hoplita, arquero e infiltrado | assets/images/legion.webp |
| Sacerdote, cultista e invocador | assets/images/oracles.webp |
| Guardián, demoledor y explosivo | assets/images/siege.webp |
| Sabueso y arpía | assets/images/beasts.webp |
| Poses y anclajes de los invasores | lib/render/invaders.dart |
| Retratos del bestiario | lib/render/creatures.dart |
| Minotauro, Hidra y Medusa | assets/images/minotaur.webp, hydra.webp y medusa.webp |
| Hades, Cronos y Vacío Primordial | assets/images/hades.webp, titan.webp y abyss.webp |
| Poses, puntos vulnerables y zonas de peligro de los jefes | lib/render/bosses.dart |
| Presentación, barra de vida y derrota de los jefes | lib/ui/hud.dart |
| Zeus, Atenea y Perséfone | assets/images/thunder.webp y olympus.webp |
| Melia, Tirón, Calístrato e Ión | assets/images/pilgrims.webp |
| Custodio, Ión revelado y dios incompleto | assets/images/primordial.webp |
| Cámara, santuario, Vacío y última vigilia | assets/images/visions.webp |
| Retratos, destellos y composición del diario | lib/ui/visions.dart y lib/ui/journal.dart |
| Lobo, león y Cerbero | assets/images/wolf.webp, lion.webp y cerberus.webp |
| Águila y fénix | assets/images/eagle.webp y phoenix.webp |
| Caballo y jinete | assets/images/horse.webp, lib/render/hero_costume.dart y lib/render/scene.dart |
| Posturas, desplazamiento y retratos de los animales | lib/render/familiars.dart |
| Santuario, órdenes y botón de montura | lib/ui/companions.dart y lib/ui/hud.dart |
| Altar y variantes de afinidad | assets/images/altars.webp |
| Torres y catapultas | assets/images/towers.webp |
| Murallas y puertas abiertas y cerradas | assets/images/ramparts.webp |
| Trampas y edificios de producción | assets/images/workshops.webp |
| Recortes, niveles, iluminación y miniaturas de construcciones | lib/render/buildings.dart |
| Selector, fichas y traslado de construcciones | lib/ui/hud_panels.dart |
| Suelos y niebla de guerra | lib/render/terrain.dart |
| Costas, calzadas y transiciones entre suelos | lib/render/ground.dart |
| Vegetación, minerales y acantilados | assets/images/wilds.webp |
| Ruinas, cofres, santuarios, aldeas y portales | assets/images/relics.webp |
| Recortes, anclajes, luz y posición de los objetos | lib/render/ruins.dart y lib/render/scene.dart |
| Ataques, indicadores y partículas | lib/render/effects.dart |
| Colores y emblemas de Olimpo, Bronce de Ares y Marea de Poseidón | lib/render/livery.dart |
| Música original del día y del asedio | assets/audio/dawn.mp3 y assets/audio/siege.mp3 |
| Ataque, construcción y recolección | assets/audio/cut.wav, build.wav y gain.wav |
| Tipografía de los títulos | Cormorant, subconjunto en assets/Title.ttf. Licencia SIL OFL incluida en assets/OFL.txt |

Las ilustraciones de portada, marca, pedestal e ícono se generaron para el juego y se empaquetaron en formatos móviles. Las dos pistas instrumentales se generaron para el proyecto. Los efectos puntuales se sintetizaron por separado.

La escena combina dibujos en código con veintidós láminas de ilustraciones originales. Flame carga las láminas desde la aplicación y conserva los sprites en memoria. Los jefes se dibujan directamente desde sus láminas con filtrado suave al cambiar el zoom. El juego funciona sin descargar imágenes.

El diario carga otras cinco láminas a medida que se consultan los capítulos. Las comparte entre la lectura, la ampliación y las miniaturas del historial.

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
| 8 | Interfaz | Equipo, habilidades, navegación, recursos y comercio |

Para cada familia, comparar el dibujo anterior y el nuevo con la misma escala, revisar en el juego de día y de noche, probar zoom y movimiento, y retirar los recursos que ya no tengan consumidores. Las familias siguientes conservan sus dibujos hasta su revisión.

### Héroe · hito/02

La base usa capas de píxeles de paleta indexada. Un punto representa transparencia. Cada fila de texto en las máscaras corresponde a una fila del sprite. La referencia es de 48 px de alto. Los píxeles del equipo y las transformaciones pueden superar ese límite. El atlas conserva el ancla de los pies y deja espacio para alas, cuernos y montura.

El editor, la ficha y la escena comparten el retrato. El indicador de vida usa la cabeza y el cuello del mismo personaje. La coraza se lee del equipo existente y el color de su gema refleja la rareza. El render toma la fase de ataque de la duración del proyectil y reconoce la recolección para mostrar un hacha o un pico. Estas decisiones visuales no escriben en el inventario ni cambian el daño, los tiempos o el formato de guardado.

Para comprobar diferencias entre aspectos, afinidades y equipo, ejecutar `flutter test --no-pub test/render`. El conjunto incluye pruebas de bordes, actualización de los retratos y estabilidad de la simulación.

### Ambiente y objetos · hito/02

Cada uno de los diez suelos y la niebla tienen ocho variantes. La semilla y las coordenadas de la casilla determinan cuál se muestra. La orilla solo se dibuja si el jugador ya descubrió las dos casillas contiguas. Al construir, la cuadrícula sustituye a los adornos y las transiciones para que se vea el terreno disponible.

Las láminas WebP transparentes miden 1448 × 1086 px y contienen doce piezas cada una. Para cambiar un dibujo, ajusta su recorte en `_Prop`, su ancho y alto en el mundo y la distancia desde la base hasta el punto de apoyo. En árboles inclinados, `dx` alinea el tronco con la casilla. Si una copa tapa al héroe se vuelve translúcida. El toque sobre la copa apunta al recurso. Las ánforas, los restos de columnas y los matorrales decorativos dejan pasar el toque.

El entorno usa luz de día, de noche o de eclipse. Los braseros y portales conservan su luz y las chispas respetan la opción de partículas. La partida espera a que Flame cargue la escena antes de avanzar. Los recursos, el terreno transitable y las recompensas siguen definidos por la simulación.

### Construcciones · hito/02

Las cuatro láminas contienen 39 dibujos para 17 tipos de construcción. El mapa, la vista previa, la ficha y los botones usan los mismos recortes de `_Facade`. La base se alinea con la casilla mediante `foot`. Los valores `focus` y `dx` sitúan la luz y el origen visual de los proyectiles.

| Construcción | Cambios visibles |
|---|---|
| Altar | Tres formas desde los niveles 1, 4 y 8, cada una con variantes mortal, divina y corrupta |
| Arqueros y catapulta | Tres diseños desde los niveles 1, 3 y 5 |
| Torres divina, venenosa y del Vacío | Segunda forma desde el nivel 4 |
| Muralla y puerta | Madera, piedra y mármol desde los niveles 1, 3 y 5. Cada puerta tiene dos posiciones |
| Aserradero, mina, cantera, huerto y prisma | Una silueta por edificio. El prisma se ilumina mientras está en producción |
| Pinchos, explosivos, gas y escarcha | Una silueta por trampa. Las trampas pierden color durante la recarga |

La orientación de muros y puertas considera las piezas contiguas. Al trasladar una pieza se omite su posición anterior para orientar la vista previa. Los aspectos de Olimpo, Ares y Poseidón son independientes de la afinidad. Las brasas, los vapores y las partículas del prisma respetan la configuración gráfica.

### Compañeros y monturas · hito/02

Cada especie usa una lámina WebP transparente de 810 × 486 píxeles con tres filas y cinco poses. Las seis láminas suman 90 dibujos. Los valores de afinidad definen qué fila se dibuja.

| Fila | Apariencia | Afinidad |
|---|---|---|
| 0 | Natural | De −49 a +49 y criaturas sin domesticar |
| 1 | Divina | De +50 a +100 |
| 2 | Corrupta | De −50 a −100 |

El mapa, el santuario, el bestiario y los botones comparten los recortes de `_Familiar`. El bestiario muestra la forma natural. Cada postura tiene su propio punto de anclaje. Para cambiar una lámina, revisar las divisiones y pivotes en `familiars.dart` y comprobar que al invertir el sentido de marcha se mantenga el apoyo.

- El lobo, el león, Cerbero y el caballo usan la primera postura al detenerse. La distancia recorrida marca la cadencia de las otras cuatro.
- La posición de la silla cambia con cada postura del caballo. El jinete conserva la indumentaria, el arma y la afinidad del personaje.
- Las aves baten las alas con el pecho como referencia. El fénix emite brasas si las partículas están activadas.
- Si varios aliados ocupan el mismo punto al reclutarlos, la escena separa las figuras. Las coordenadas de la simulación, las órdenes y el alcance de los ataques se conservan.

### Enemigos · hito/02

Los once tipos de invasores tienen cinco poses cada uno. Las láminas de infantería, magia y asedio miden 810 × 486 píxeles. La de bestias mide 992 × 397 píxeles para acomodar el salto del sabueso y la envergadura de la arpía. La primera pose de cada fila sirve también para el bestiario.

- Para cambiar un dibujo, ajustar los cortes laterales, la altura de la fila, el eje horizontal de cada pose y la línea de apoyo en `_Invader`. La arpía se alinea por el pecho y tiene un recorte adicional entre las alas de dos fotogramas contiguos.
- La marcha avanza con la distancia recorrida. El ciclo de vuelo es independiente de la marcha y se ralentiza con el hielo. La posición del héroe se mantiene visible mediante transparencia cuando un atacante lo tapa.
- `Shot.fromUnit` identifica al atacante mientras el disparo esté en pantalla. La escena lo usa para orientar las armas, iniciar los destellos y mostrar la detonación aunque el explosivo ya haya desaparecido. El origen del proyectil queda fijado en el instante del disparo.
- La identidad del atacante es temporal. Si se carga una campaña en mitad de un ataque, los proyectiles guardados terminan su recorrido con la animación genérica. El siguiente ataque usa de nuevo la animación del enemigo.

### Jefes y titanes · hito/02

Los seis jefes usan una lámina WebP transparente de 888 × 444 píxeles cada uno. La primera fila contiene la pose de reposo, dos pasos y el ataque normal. La segunda contiene el inicio de la carga, la carga completa, el impacto y la furia. Al sustituir una lámina, ajustar los cortes, los puntos de apoyo y las dos posiciones del punto vulnerable en `_Boss`. La ilustración de reposo aparece también en el bestiario.

- Durante la carga, un rombo dorado marca el punto vulnerable. El multiplicador de ×2,1 se aplica a los ataques del protagonista. No hace falta tocar el rombo. Con menos de un cuarto de la vida del jefe, el retrato y la barra indican furia.
- El borde rojo delimita un radio de dos casillas. El arco dorado avanza hasta el impacto. Cronos y el Vacío Primordial también golpean en torno a su posición, por lo que se muestran ambas áreas. Al reanudar una carga, la escena identifica al jefe por el origen y el destino del aviso guardado.
- Los avisos de aparición y derrota se pueden omitir. El campo opcional `announcedBoss` permite recuperar el retrato al reanudar una partida durante el aviso. Las partidas antiguas conservan el texto aunque el jefe ya no esté presente.

### Dioses y entidades · hito/02

Los 18 capítulos tienen 20 ilustraciones. Cada WebP de 640 × 640 px contiene cuatro imágenes, numeradas de 0 a 3 por filas. En `Vision`, cada entrada indica la lámina, el cuadrante, el color y la posición relativa del destello. El efecto termina en 1,75 segundos y se omite si el dispositivo pide reducir las animaciones.

- Zeus entrega la chispa, reaparece como espíritu y ofrece regresar. Solo se muestra su cuerpo restaurado si el jugador acepta. Las tres apariciones de Ión siguen el orden del relato.
- La primera audiencia de Atenea y sus dos posibles regresos tienen retratos distintos. El registro opcional `athenaAllied` fija la actitud que tenía al llegar, antes de que la elección cambie la afinidad. Para campañas antiguas se reconoce la escena por el relato guardado.
- El jugador puede tocar una ilustración para ampliarla. Cerrarla mantiene pendiente la decisión. En pantallas pequeñas el retrato comparte la cabecera con el texto y las respuestas aprovechan todo el ancho. El contenido admite desplazamiento cuando hace falta.

Las pruebas de `test/ui/visions_test.dart` cubren el empaquetado, los capítulos, los resultados de Zeus, ambas ramas de Atenea, el historial de campañas antiguas y la interacción en pantalla compacta.

### Interfaz · hito/02

Los paneles y los controles comparten el marco de `lib/ui/bronze.dart`. Los recortes se definen en `lib/ui/relics.dart`. En `assets/images`, los atlas de 512 × 512 usan 4 filas de 4 iconos cada una. El orden de las primeras 13 celdas de `armory.webp` corresponde a las clases de equipo del taller. `treasury.webp` reúne recursos e insignias, `talents.webp` contiene habilidades y acciones de combate y `regalia.webp` identifica acciones del menú y categorías de construcción. `caravan.webp` usa cuatro celdas de 320 × 320 para mercaderes, sacerdote y puesto vacío.

Las líneas del árbol agrupan las especializaciones. Consultar un nodo muestra su rango y efecto. El jugador sigue obteniendo habilidades al elegir una de tres ofertas cuando sube de nivel. La ruta del mapa se calcula sobre terreno descubierto y puede cambiar durante el viaje.

### Efectos del hito 03

La iluminación de la aldea, las auras, el clima, los animales del terreno y las trayectorias de combate se dibujan a partir del estado de la escena. Los retratos y objetos reutilizan los atlas del proyecto. Los frascos cambian de color según la fórmula equipada. Las marcas y los avisos de daño se dibujan incluso si se reducen las partículas.

Se añadieron cinco efectos de sonido originales, sintetizados con ruido filtrado, caídas de frecuencia y transitorios breves. Son WAV PCM mono a 22 050 Hz. El código de la interfaz solo reproduce el sonido si la simulación acepta la acción. La opción de efectos permite silenciarlos y la vibración del combate tiene un interruptor propio.

| Archivo | Acción |
|---|---|
| `sip.wav` | Beber una mezcla o usar hierbas |
| `frost.wav` | Escarcha |
| `flame.wav` | Pira |
| `bolt.wav` | Rayo, Cadena o Tempestad |
| `rift.wav` | Laberinto, Sangría o Cataclismo |
