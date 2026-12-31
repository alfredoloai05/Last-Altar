# El mundo después del primer viaje

Hito 03 · Pasos 28 a 30

## 28 · Leer el territorio

En **Mapa**, toca el nombre de la estación justo debajo del clima. Aparece una pista para conseguir el don del día y, más abajo, el historial **Huellas del viaje**. El año dura veinte días y se repite indefinidamente. El mapa conserva los ambientes originales. Bosque y pradera forman la región verde.

| Días del ciclo | Estación | Busca a más de 18 casillas del altar | Don diario |
|---|---|---|---|
| 1 a 5 | Primavera | Madera del bosque o hierbas de la pradera | Rocío sagrado |
| 6 a 10 | Verano | Hierro de Ceniza | Brasa |
| 11 a 15 | Otoño | Piedra de Mármol | Polvo astral |
| 16 a 20 | Invierno | Hierro del Inframundo o cristal del Vacío | Icor |

Recibes una unidad extra en la primera recolección válida del día. Las bonificaciones normales del bioma y la lluvia siguen aplicándose. Cambiar de zona o volver a cargar la partida conserva el límite.

El verano trae más intervalos despejados, el otoño trae viento y el invierno favorece la niebla y las lluvias. En los claros puedes ver un águila que persigue a una liebre. Es fauna ambiental y su presencia no ocupa una plaza de compañero.

En verano pueden arder árboles lejanos de Ceniza, bosque y pradera. Toca uno para salvar cinco maderas a cambio de una hierba, recoger una brasa o alejarte. Bajo la lluvia puedes apagarlo gratis. Si sigues de largo, verás los brotes durante dos días. Al tercer amanecer vuelve la madera. El fuego se limita al propio árbol y no afecta las viviendas.

## 29 · Lugares que recuerdan

- **Aldea sitiada.** Desde el día 3, busca aldeas con señal roja fuera del área inicial. De día puedes combatir a dos saqueadores, gastar seis maderas y dos hierbas en evacuar a los vecinos, o pasar al mercado y regresar más tarde. Vencer a ambos entrega seis de oro. Huir deja el rescate pendiente.
- **Refugio.** Tras la liberación, un habitante puede presentarse si quedan candidatos y espacio en la lista. Si la lista está llena, regresa de día. Una aldea que ya recibió ayuda mantiene su señal turquesa.
- **Peregrino.** En algunas aldeas libres un viajero se acerca por el camino. Toca al viajero o visita la aldea. Puedes ofrecerle dos hierbas por polvo astral, escuchar una pista de una leyenda pendiente o aplazar el encuentro. Solo se acepta una oferta por día. La pista no descubre la niebla.
- **Faro caído.** Más allá de 22 casillas, algunos monumentos conservan vestigios de la civilización anterior al Olimpo. Desmontarlos entrega cuatro hierros y libera la casilla. Restaurarlos cuesta seis piedras y un cristal. La primera recolección diaria de una especialidad regional a siete casillas o menos de un faro encendido otorga un cristal. El límite se comparte entre todos los faros. Extrae el material apropiado a más de 18 casillas del altar.

Estas opciones son voluntarias. El acceso al mercado y las aldeas cercanas al altar siguen disponibles.

## 30 · Persistencia y rendimiento

**Huellas del viaje** conserva los últimos doce lugares, uno por coordenada. Seleccionar uno centra el mapa. El personaje solo se mueve al confirmar el viaje. Aunque una entrada salga del historial, la liberación de la aldea o la transformación del faro se conserva en el archivo de su región.

La caché de terreno mantiene como máximo 25 regiones de 32 × 32 casillas. La exploración usa una máscara de 128 bytes de datos por región descubierta, además del índice y las estructuras del programa. Los guardados conservan las coordenadas del formato anterior. Los materiales que ya volvieron a crecer dejan de ocupar una entrada de consumo al amanecer. La memoria total de una campaña puede seguir creciendo con el territorio explorado y las construcciones permanentes.

Los cambios estacionales se calculan desde el día y la semilla de cada casilla. Las regiones lejanas no necesitan actores ni relojes propios. En una cripta o dimensión se detienen los ciclos exteriores.

## Recorrido de comprobación

Mundo 417 de la generación 5, dificultad Héroe, día 6. Usa el mapa para localizar la aldea sitiada en (19, 15), el incendio en (16, 19) y el faro en (36, 21). Guarda en la cripta y vuelve a cargar. El faro y la aldea conservan tus decisiones. La lluvia puede variar con la hora de la partida.

Las pruebas automatizadas cubren el rescate por combate, la evacuación, la retirada, el rebrote, el peregrino, la exploración con coordenadas negativas, la rotación del historial y la reapertura de la base de datos. También se comprueba que el mapa y el renderizado con movimiento reducido no modifican la campaña.

Quedan pendientes la revisión visual de los nuevos biomas por familias y las pruebas de consumo de memoria y batería en el teléfono físico.
