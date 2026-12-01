# Cuaderno del mapeador

Lo aprendido editando el mapa. Se actualiza al acabar cada trabajo.

## Ficheros

- Mapa: `bases/pokedashpota1.0/data/world/global_dash.otbm` (en git, no se puede fusionar). Apariciones y NPC:
  `map-spawn.xml`. Objetos: `data/items/items.otb` e `items.xml`. Dibujos: `Tibia.dat` y `Tibia.spr` del cliente.
- El mapa se cambia con el servidor cerrado; los dibujos, con el cliente y el servidor cerrados.
- Cerrar: parar la pestaña del servidor y **comprobar que el proceso ha desaparecido** (a veces sigue vivo con el mapa
  viejo aunque diga «done»). Arrancar tarda 1-2 minutos, hasta «Server Online».

Ojo (1/12): `players_online` puede salir vacia con alguien jugando. Antes de reiniciar, mirar tambien la consola del servidor (`has logged in` sin su `logged out`) y la conexion al puerto 7172 (`Get-NetTCPConnection -RemotePort 7172`).

Antes de arrancar el servidor, contar los procesos `pokedashpota_win64`: el 1/12 habia un segundo abierto (10:05) que dejo `players_online` vacia con Mario jugando (al arrancar, el servidor la vacia; causa probable, sin confirmar). Si un paso de comprobacion falla, no lanzar el arranque en el mismo lote.

## Herramientas

- Leer el mapa: `tools/questpath.py` (`read_map((x0, y0, x1, y1))`).
- Vistas previas: `tools/gimnasios/render.ps1` y `Scene.cs`. Muestrario de objetos: `render.ps1 -SheetIds ... -SheetOut`.
- Escribir casillas: `misty_sala.py` (`write_map`: prueba, relectura y copia) sobre `mapa_gimnasio.py` (`scan`,
  `tile_node`). Usarlo como base para otra zona.
- Gráficos nuevos: `MontarGimnasio.cs`. Usados: 47100-47332 (Brock) y 47400-47627 (Misty).
- Ejemplos completos: `montar_gimnasio.ps1` (Brock) y `montar_misty.ps1` (Misty). Parten de los ficheros **sin** la
  sala: para rehacerla hay que restaurar antes las copias de ese momento.

## Formato del mapa (trampas)

- Casillas con marca (zona protegida, atributo 3): conservarla.
- Casillas sin suelo (barandillas de azotea): todos los objetos van como hijos (`bare_node`).
- Objetos con datos propios (charcos 2018/2019, puertas con acción): no reescribir sin mirar los bytes.
- Casillas de casa (nodo 14): no tocarlas.
- Para añadir casillas que no existían: zona nueva (`area_node`). Para quitar una: nodo vacío.

## Reglas de dibujo

- Las paredes ocupan 2x2 dibujadas hacia arriba y a la izquierda: tapan a las casillas vecinas.
- Pared de mármol (Misty): la pieza depende de si hay pared al norte y al oeste: las dos, esquina 35002; solo norte,
  vertical 35001; solo oeste, horizontal 35000; ninguna, poste 35003. Si se quita una pared, **revisar las piezas
  que enlazaban con ella** (quedan brazos sueltos). Al cambiar una pieza puede asomar un borde que tapaba.
- Arco de la puerta: 35007 y 35009 se pisan; el poste 35003 de la derecha no.
- El piso 6 se ve una casilla arriba y a la izquierda. Con azotea encima, el cliente oculta los pisos de arriba.
- Si un edificio crece, crecen también la azotea, y hay que mover césped, costa y plantas lo mismo.
- Algo dibujado encima de una pared tiene que ser una sola pieza grande.
- Un adorno junto a un muro puede quedar medio tapado: mirarlo ampliado.

## Objetos nuevos

- Al clonar un objeto animado, conservar en `items.otb` la marca 1<<24 o el cliente no puede leer el mapa.
- Los adornos clonados quedan fijos; el paso lo bloquea el suelo de debajo. Mover un adorno bloqueado obliga a rehacer
  los dibujos.
- Mirar si un objeto bloquea: marca 1 en `items.otb`.
- Si por nombre no aparece un objeto, buscarlo por sus colores en los dibujos (así salió la pelota 7711).

Las copias de `items.otb` y `Tibia.dat` de antes de montar Brock y Misty ya no existen (cada cambio de objetos deja
solo la ultima; el 1/12 la ultima es la de antes de los orbes): rehacer una sala obliga a partir de otra base.

## Remere's Map Editor

`bases/pack_mapper/rme-3.5/RME.exe` (fuera de git). Medido el 1/12: su `data/1098/items.otb` tiene 38.679 objetos y
le faltan **803** de los del servidor, **461 de ellos de los gimnasios nuevos**. Abrir y guardar así el mapa puede
borrar esas casillas (no se ha probado). Para usarlo habría que ponerle copias al día de `items.otb`, `items.xml`,
`Tibia.dat` y `Tibia.spr`, probar con una copia del mapa y comparar casilla a casilla antes de usar lo guardado.

## Lo que quiere Mario

- Partir de las paredes, la entrada y el entorno que ya hay; agrandar y adornar. No pegar una imagen entera.
- Objetos y suelos del propio juego (se ven nítidos); de sus imágenes, solo lo que no exista.
- Ver la vista previa antes de montar. Nombrar cada versión por lo que lleva.
- Nada cortado, nada suelto, y que encaje con lo de al lado.
- Brock: terminado («lo habeis dejado super bien»). Pista del juego, misma medida en todos los gimnasios (12x7).
- Misty: eligió «la pista es la piscina». Luego pidió el césped de la derecha, la puerta en arco original
  («quedaba mejor»), quitar dos trozos de pared sueltos y centrar las bolas de cristal.

## Puertas

En el mapa original las entradas de Brock (699, 835) y Misty (1093, 909) ya dejaban pasar por una sola casilla: la
pieza de pared de la casilla de al lado bloquea (1051 en Brock, 35003 en Misty). Comprobado el 1/12 contra el ultimo
commit con las marcas de `items.otb`.
Mario pidio que se pasara por las dos, "solo hacer la baldosa caminable" (no tirar pared ni agrandar el arco). Se
quito la pieza que bloqueaba, tras comparar pixel a pixel que su dibujo quedaba tapado: `puertas.py`. Antes de quitar
una pieza para abrir paso, medir asi si cambia lo que se ve.

## Diario

- **30/11, Brock.** Sala agrandada, pista, adornos del juego, estatuas, estandarte y vía de mina.
- **1/12, Misty.** Sala 16x13 con piscina. Fallos que vio Mario y no se vieron antes de enseñarla: la costa de la
  derecha quedó bajo la pared, y al recuperar el porche quedaron dos brazos de pared hacia un cuartito ya quitado.
  En la izquierda faltan dos arbustos grandes y las flores rojas del original.

**1/12, Guaridas: como estan hechas las salas (piso 10).** Suelo 407, tierra 9026-9042 alrededor y pared de piedra
(56xx) sobre un suelo 407 en TODAS las casillas que rodean el suelo (8 vecinas; coinciden 326 de 326). La pieza
depende de por que lados toca suelo (34 formas distintas): se aprende de la sala actual. Para agrandar, escalar
la forma y repetir la regla. Guion de la vista previa: tools/gimnasios/guarida_sala.py.
