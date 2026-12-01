# Pruebas de la historia de Kanto

Lista de lo que falta probar en el juego. Todo con **Claude Tester Dos** (cuenta `claudetest1`).

## Preparar

Con el servidor cerrado (o el tester desconectado), dejar al tester recién salido de Brock:

```powershell
.\tools\clonar-personaje.ps1 -Origen "Plantilla Brock" -Destino "Claude Tester Dos" -Reemplazar
```

Comandos de prueba (el tester puede usarlos aunque no sea GM):

| Comando | Qué hace |
|---|---|
| `/progreso` | Tarea activa y tope de nivel |
| `/progreso tareas` | Lista de ids de las tareas |
| `/progreso ir misty` | Salta a esa tarea: las anteriores quedan hechas y se ponen las medallas previas |
| `/progreso saltar` | Completa la tarea activa (con recompensa) |
| `/progreso nivel 40` | Sube al nivel indicado (no baja) |
| `/progreso liga` | Quita la espera de 20 horas para repetir la Liga |

Para probar un gimnasio suelto: `/progreso ir <id del gimnasio>` + `/progreso nivel <recomendado>`.

## Lo de toda la historia

- [ ] Al entrar con la plantilla se cierra la tarea de Brock (+3.000 $) y empieza «La leyenda de Mt. Moon».
- [ ] Botón **Ver en el mapa** en la tarea activa: marca Pokémon, ciudades y gimnasios.
- [ ] Icono dorado del **siguiente gimnasio** en el mapa, con cualquier zoom; cambia al ganar la medalla.
- [ ] Ventana al ganar una medalla y `!medallas` con la lista.
- [ ] El bono de medalla se nota (+5% de daño de tus Pokémon de ese tipo).
- [ ] Retar a un líder sin la tarea de entrenamiento: al ganar se completan las dos.
- [ ] Ningún Pokémon de Hoenn ni evoluciones fuertes en la superficie de Kanto.

## Gimnasio por gimnasio

| Líder | Ciudad | Tareas antes | Equipo | Tope hasta ganar | Probar |
|---|---|---|---|---|---|
| Brock | Plateada | 15 Geodude | Geodude 20, Onix 22 | 20 | Onix más fuerte que antes |
| Misty | Celeste | Clefairy (al este de Plateada), llegar, 15 Psyduck (opcional) | Shiny Staryu 28, Golduck 29, Quagsire 29, Starmie 32 (vida x4,5) | 30 | Clefairy se encuentra y se captura |
| Lt. Surge | Carmín | Diglett/Sandshrew (este de Celeste), llegar + 15 eléctricos en la Central de Energía (opcional, a la vez) | Magneton 38, Electrode 39, Shiny Electrode 41, Raichu 44 (vida x4,5-6) | 40 | Con Tierra no basta un solo Pokémon; cambio de Spearow por Farfetch'd (Ramon, Centro Pokémon de Carmín) |
| Erika | Azulona | 25 voladores al norte de Carmín (Noctowl), llegar, 15 de tipo Planta | Tangela 46, Victreebel 48, Vileplume 49, Bellossom 50 | 50 | |
| Sabrina | Azafrán | Gastly (Torre de Lavanda), 15 de tipo Psíquico | Kadabra 56, Mr. Mime 58, Alakazam 60 | 60 | Los Gengar de la torre no son demasiado |
| Koga | Fucsia | Psíquico/Tierra, llegar, 15 de tipo Veneno | Venomoth 66, Crobat 67, Muk 68, Weezing 70 | 70 | El camino a Fucsia |
| Blaine | Canela | Llegar volando o surfeando; 50 en los alrededores de la isla (opcional) | Shiny Ninetales 76, Magmar 77, Shiny Rapidash 78, Arcanine 80 | 80 | Surfear hasta la isla funciona |
| Giovanni | Verde | 15 de tipo Tierra | Shiny Dugtrio 86, Shiny Persian 86, Nidoqueen 87, Golem 88, Nidoking 89, Shiny Rhydon 90 | 90 | Tras ganar, sin tope de nivel |

## Liga Pokémon

Tras Giovanni: derrotar 25 Pokémon de la Calle Victoria (oeste de Ciudad Verde, subterráneos -1 y -2)
y llegar a nivel 100. El portero de la Meseta Añil pide las 8 medallas y nivel 100. Dentro, uno tras
otro, con 25 pociones y 5 revivir en total. El último de cada uno es shiny (+25% a todo); Blue lleva dos:

| Combate | Equipo |
|---|---|
| Lorelei (Hielo) | Dewgong 92, Cloyster 92, Slowbro 93, Jynx 93, **Shiny Lapras** 94 |
| Bruno (Lucha) | Onix 93, Hitmonchan 94, Hitmonlee 94, Onix 95, **Shiny Machamp** 96 |
| Agatha (Fantasma) | Gengar 95, Golbat 95, Arbok 96, **Shiny Gengar** 97 |
| Lance (Dragón) | Gyarados 97, Dragonair 97, Dragonair 98, Aerodactyl 98, **Shiny Dragonite** 100 |
| Blue (campeón) | Pidgeot 98, Alakazam 99, Rhydon 99, Exeggutor 100, **Shiny Gyarados** 100, **Shiny Arcanine** 102 |

- [ ] Al ganar a cada uno se pasa a la sala del siguiente (la de Agatha la he calculado; mírala).
- [ ] Al perder o al decir {rendirme}, fuera de la Liga y 20 horas de espera (`/progreso liga` la quita).
- [ ] Al ganar a Blue: premio de la quest, mensaje a todo el servidor y tarea completada.
- [ ] Antes, Bruno era un pescadero de Tibia y la Liga se cortaba en el segundo combate.

## Experiencia

Objetivo: unos 30 minutos entre gimnasios. Para ver el reparto por tramo:

```powershell
python tools/expcheck.py 2     # 2 derrotas por minuto
```

- [ ] Apunta el nivel y el tiempo de juego al llegar a cada gimnasio.
- [ ] Si subes demasiado rápido o lento, cambia `expByTier` o `expRateStages` en `lib/core/experience.lua`.

Los valores de cada gimnasio (nivel, vida ×, daño ×) están al principio de su script en
`bases/pokedashpota1.0/data/npc/scripts/<lider>.lua`. Las tareas y recompensas, en
`bases/pokedashpota1.0/data/lib/core/progression.lua`.

## Mercado global

Botón **Mercado** (bolsa azul) en el menú de arriba. Solo se abre cerca de un tendero (icono de la
bolsa en el mapa); los GM pueden abrirlo en cualquier sitio. Para probar compra y venta hacen falta
dos personajes (no se puede comprar lo propio): por ejemplo Claude Tester Dos y GOD Pota.

- [ ] **Vender** un objeto apilable (pociones, balls) indicando cantidad y precio: desaparece de la mochila.
- [ ] **Vender** un Pokémon: el que tienes fuera no sale en la lista.
- [ ] **Comprar** con otro personaje: cobra del banco y va a **Recibidos**; al vendedor le llega el dinero
  (menos el 5 %) aunque esté desconectado, y un aviso en sus Recibidos.
- [ ] **Recoger** en Recibidos: el Pokémon conserva boost, vida y cariño.
- [ ] **Mis ofertas → Cancelar**: vuelve a Recibidos. Las ofertas caducan a los 7 días.
- [ ] Categorías, búsqueda y páginas.
- [ ] **Arrastrar** a la ventana del mercado un objeto de la mochila o un Pokémon del cinturón: pasa a Vender
  con ello elegido; solo falta el precio.
- [ ] **Pasar el ratón** por un Pokémon (Comprar, Vender, Mis ofertas y Recibidos) muestra su ficha: tipo, ball,
  nivel, boost, cariño, vida, runas y ataques.
- [ ] **Recoger un Pokémon** lo pone en el cinturón, nunca en la mochila. Con el cinturón lleno se queda en
  Recibidos y sale un aviso (los demás objetos sí se recogen con «Recoger todo»).
- [ ] **Bici para todos**: al entrar (también un personaje nuevo) está en la casilla BICI y funciona. No se puede
  sacar de ahí ni perder al morir. El contador de monedas que ocupaba la casilla pasa a la mochila.
- [ ] **Premios nuevos**: las primeras capturas dan Poké Balls y revives; no sale ninguna Ultra Ball antes de
  ganar a Koga. Revisar en la lista de tareas que el texto del premio y lo recibido coinciden.
- [ ] **Ultra Ball en tiendas**: por debajo del nivel 40 no deja comprarla (sale un aviso y no cobra); desde el 40, sí.
- [ ] **Puertas de nivel** en acero y neón (con el cliente reiniciado): se ven bien cerradas y abiertas, en vertical y
  en horizontal; la de la Calle Victoria al mirarla dice nivel 100.
- [ ] **PCs nuevos** (cliente y servidor reiniciados): todos abren la ventana del PC. Los pegados a una pared
  salen sin brazo y con los dos pies visibles (probar Ciudad Azafran).
- [ ] **Charmander nuevo** (cliente reiniciado): se ve bien quieto y al andar en las cuatro direcciones, tanto
  salvaje como el propio.
- [ ] **Houndour nuevo** (cliente reiniciado): quieto y al andar en las cuatro direcciones; mirar que los pies no
  queden demasiado bajos en la casilla.
- [ ] **Shiny Houndour** (cliente reiniciado): mismo dibujo que Houndour en azul, quieto y al andar.
- [ ] **Shiny Charmander** (cliente reiniciado): mismo dibujo que Charmander con sus colores shiny, quieto y al andar.
- [ ] **PC centrado** (cliente reiniciado): en el equipo, la caja y al arrastrar, cada Pokémon sale centrado
  (probar Onix, Vulpix y Victreebel).
- [ ] **Guaridas** (servidor reiniciado). Con el GOD: `/gotopos 440, 177, 10` y pisar el portal azul. Comprobar:
  salen 12 Gengar y al dar la vuelta al circuito han reaparecido en el otro lado; el portal de la sala devuelve a la sala de espera; hay que esperar 1 minuto para
  volver; con dos personajes cada uno va a una sala y un tercero no entra; al desconectarse o morir la sala queda
  libre. Con un personaje normal: pide nivel y cobra $5.000.
- [ ] **Premio de nivel 100**: al llegar (o al entrar si ya se tiene) un personaje normal recibe 30 Premier Balls,
  solo una vez. El GOD no.
- [ ] La tecla **V** sube y baja de la bici (se cambia en la ventana de atajos, Ctrl+K).
- [ ] **Vida al sacar**: un Pokémon que sale al 100 % en la Pokébar o el PC sale con la vida completa, también
  si el entrenador ha subido de nivel desde que se guardó. Uno herido conserva el mismo %.
- [ ] Usar la **máquina** (34295) abre el mercado y se puede comprar y vender a su lado.
- [ ] Usar la **taquilla** (34296) abre **Recibidos** (no se abre como contenedor).

Ajustes al principio de `bases/pokedashpota1.0/data/lib/core/pokemarket.lua` (comisión, duración, máximo de
ofertas, distancia a la tienda). Tablas en la base de datos: `pkd_market_offers` y `pkd_market_locker`.

## Runas

Se consiguen con las quests semanales y la Liga (runas en blanco y fragmentos rúnicos). Con `/i 2260`
y `/i 2150` (GM) se pueden crear para probar.

- [ ] `!runas` → **Fabricar**: 1 runa en blanco + 10 fragmentos = runa de tier I al azar.
- [ ] Usar la runa sobre una Pokéball con Pokémon: al mirarla sale «Runas: ...». Máximo 3, de tipos distintos.
- [ ] Guardar y sacar el Pokémon: la de Vida sube su vida máxima; Ataque y Defensa se notan en combate.
- [ ] `!runas` → **Fusionar** 3 iguales → una del tier siguiente. **Quitar** devuelve la runa a la mochila.
- [ ] Las runas de Tibia usadas (great fireball, magic wall, intense healing, holy missile, sudden death)
  ya no lanzan hechizos.

## Quests semanales

- [ ] Un cofre de quest (por ejemplo el de Mt. Moon, nivel 25): premio semanal (banco, experiencia,
  fragmentos y una runa en blanco) y como mucho 3 piedras. Al repetirlo, «Vuelve dentro de X».
- [ ] La Liga: si pierdes, el portero te deja entrar otra vez al momento (25 pociones y 5 revivir de nuevo).
- [ ] La Liga: tras ganar, el portero te pide esperar una semana; cada victoria da el premio de nivel 100.
- [ ] Moltres con 1 jugador; Annihilator con 2 (con 1 debe avisar).
- [ ] Simon deja pasar a la Calle Victoria con las 8 medallas y sin límite diario.

Ajustes: `lib/core/runes.lua` (tiers, coste de fabricar) y `lib/core/weeklyquests.lua` (premio semanal).

## Orbes de evolución shiny

Desde el 1/12 cada Pokémon tiene su propio orbe (objeto distinto, «orbe de Shiny X»), con el dibujo de su rareza.
Para probar sin cazar: `/progreso orbe shiny charmeleon`.

- [ ] Un shiny que es evolución suelta a veces su orbe, con el color de su rareza: bronce (T3-T7), verde (T2), plata (T1) y superiores.
- [ ] Recogido con **autoloot** conserva el nombre y el holograma. Con la mochila llena cae al suelo.
- [ ] El autoloot sigue recogiendo bien el resto del botín (también montones y piedras).
- [ ] En la mochila se ve el holograma del shiny; al pasar el ratón, «Orbe de evolución: Shiny X». Al mirarlo: «Evoluciona a: Shiny X».
- [ ] Usarlo con la fase anterior fuera (Shiny Charmander para el de Shiny Charmeleon): evoluciona. Con otro Pokémon no.
- [ ] Dos orbes iguales se juntan en un montón; dos distintos no.
- [ ] Pokédex: el orbe en el botín y bajo la evolución con su nombre. En el PC sale en «orbes» y en el mercado con su nombre.

## Idiomas (fase 0)

Hay que reiniciar el **servidor** y el **cliente**.

- [ ] En la ventana de la cuenta, debajo de «Auto ingresar», sale «Idioma» con 3 banderas. Todo cabe en la ventana.
- [ ] Al pulsar una bandera cambia el idioma y no se borra lo que ya habías escrito (cuenta, contraseña, casillas).
- [ ] Se recuerda el idioma al cerrar y volver a abrir el cliente.
- [ ] Con un personaje nuevo, la bienvenida de Oak (elegir inicial) sale en el idioma elegido.
- [ ] Tras entrar, al primer clic en el mapa, mensaje en el chat o atajo de teclado, sale «Idioma: …» si ha cambiado.
  Solo andando con las teclas no se envía.
- [ ] Profesor Oak (hi) y el PC (ventana y avisos) salen en el idioma elegido, con tildes y eñes bien.
- [ ] Probar los tres: español, portugués e inglés. Nombres de Pokémon y ataques, siempre en inglés.
- [ ] Si el idioma no cambia en el servidor: `!idioma es`, `!idioma pt` o `!idioma en` (y apuntar que falló el envío).

El resto del juego aún no está traducido.

## Idiomas (fase 1: interfaz del cliente)

Reiniciar el cliente. Probar en inglés o portugués, que es donde más se nota lo que falte.

- [ ] Pokédex: lista, ficha, pestañas, evoluciones, ataques, botín y botón de mapa.
- [ ] Mercado: las 4 pestañas, categorías, columnas, vender (arrastrando) y recibidos. La columna del icono no muestra texto.
- [ ] Barra del equipo y barra de ataques: ayudas al pasar el ratón, menús y Smart Combo.
- [ ] Tareas: panel, recuadro sobre el mapa y aviso de misión completada (el texto de la misión sigue en español).
- [ ] Mapa grande: ciudades, teletransporte, escaleras, pisos y siguiente gimnasio.
- [ ] Atajos, barra de objetos, combate, tienda de NPC y salir del juego.
- [ ] Textos que no quepan en su botón o columna (apuntar cuál).

## Idiomas (fase 2: historia, gimnasios y Liga)

Reiniciar el servidor. Probar en inglés o portugués con `/progreso ir <id>`.

- [ ] Panel de tareas: título, texto, premio, quién la da, tope de nivel y marcas del mapa.
- [ ] Al cambiar de idioma (primer clic al entrar o `!idioma en`), el panel y el siguiente gimnasio cambian solos.
- [ ] Un gimnasio entero: saludo, aceptar pulsando la palabra entre llaves, combate, perder, ganar y revancha.
- [ ] Responder «no» en portugués («não») e inglés a un líder.
- [ ] Julie: primera charla, recordatorio y una tarea diaria (fácil, media o difícil).
- [ ] Ventana de medalla ganada y `!medallas`.
- [ ] Simon, portero de la Liga, Alto Mando (incluido rendirse) y campeón.
- [ ] Cofre vacío y cofre sin nivel suficiente.

## Idiomas (fase 3: sistemas)

Reiniciar el servidor. Probar en inglés o portugués.

- [ ] Mercado: poner a la venta, comprar con otro personaje, cancelar y «Recibidos» (motivo y aviso de venta).
  El vendedor ve el aviso de venta en su idioma. Lo guardado antes de este cambio sigue en español.
- [ ] Ficha de un Pokémon al pasar el ratón por el mercado.
- [ ] `!runas`: fabricar, fusionar, aplicar y quitar.
- [ ] Cofre semanal: premio y «vuelve dentro de».
- [ ] Capturar, usar poción y revivir (también con avisos de error), evolucionar y subir boost.
- [ ] Órdenes, volar, montar, surfear y `!teleport`.
- [ ] Barra de ataques y Smart Combo siguen funcionando; el motivo de un ataque que no sale está traducido.
- [ ] Mirar un Pokémon, una Poké Ball, una runa y un orbe.
- [ ] En el registro del servidor no sale «WARNING! Falta el texto» ni errores de Lua.

## Idiomas (fase 4: personajes y comandos)

Reiniciar el servidor. Probar en inglés o portugués. Las palabras entre {llaves} valen en cualquiera de los tres.

- [ ] Tienda (Mark o Henry): saludo, comprar, vender, sin dinero y despedida; aviso de nivel de la Ultra Ball.
- [ ] Enfermera: la ventana «Centro Pokémon».
- [ ] Banco (Eva): saldo, ingresar, retirar y transferir.
- [ ] Coleccionista de tokens: cambiar por Premier Balls y por una bag. Job Manager: elegir profesión.
- [ ] Nate y Julie: pedir una tarea fácil; sus frases al aire salen en tu idioma.
- [ ] Ramón (cambio del Spearow), Pokemon Collector (vender un Pokémon), sacerdote y viaje al Safari.
- [ ] Red y el anciano (si llegas).
- [ ] Dos jugadores con idiomas distintos hablando con el mismo NPC: cada uno lee lo suyo.
- [ ] Puerta cerrada, pesca, `!online`, `!uptime`, `!serverinfo`, `!tutorial` y Pokédex sobre tu Pokémon.
- [ ] En el registro del servidor no sale «WARNING! Falta el texto» ni errores de Lua.

## Profesiones y campeón de la Liga

Reiniciar servidor y cliente. Con el GOD, `/campeon` enseña las escenas sin ganar la Liga.

- [ ] `/campeon`: escena con el equipo (aparecen uno a uno), explicación, las 5 tarjetas (que el texto quepa
  en los tres idiomas), confirmación y despedida.
- [ ] Ganar la Liga por primera vez: la escena sale sola y no queda tapada. Cerrarla y reabrir con `!profesion`.
- [ ] Un campeón sin profesión la ve al entrar. No se puede elegir sin haber ganado la Liga.
- [ ] `/i 6499`: el certificado abre la elección, solo se gasta al confirmar y pide guardar el Pokémon.
- [ ] Hunter: daño del golpe básico con y sin la profesión (varios golpes, mismo rival).
- [ ] Blocker: vida del Pokémon al sacarlo (+12 %) y daño que recibe de un salvaje y de un líder.
- [ ] Catcher: capturar; no hay errores al reaparecer salvajes. Healer: poción sobre el Pokémon y su Poké Ball.
- [ ] Explorer: matar varios salvajes (botín sin errores en el registro) y entrar gratis a una guarida.
- [ ] Ya no está el Job Manager en el mapa.

## Experiencia fija por tier

- [ ] Sin runa ni Explorer, un Gengar (T2) da: hasta el nivel 50, 10.000; del 51 al 80, 7.500; del 81 al 100,
  5.000; en el 150, 2.500. Un Vaporeon (T3), el 60 % de eso.
- [ ] Capturas a nivel 100: un Gengar da 50.000 la primera vez y 10.000 las siguientes. A niveles bajos no pasa de
  2 niveles por captura.
- [ ] `!serverinfo` muestra el multiplicador de tu nivel.

## Tiers bajados

- [ ] Pokédex: Kricketot sale T7, Riolu T6 y Croagunk T5. Capturar uno (T5: 20 % por Ultra Ball) y usarlo sin el
  nivel mínimo de antes. Dan la experiencia de su tier nuevo.
- [ ] Wailmer, Lickitung y Misdreavus salen T4; como salvajes aguantan y pegan como otros T4. Revisar sus zonas.

## Equilibrio por tier

- [ ] El servidor arranca sin errores de monstruos. Pokédex: Kricketot tiene 3 ataques, Wailmer 5 y Unown 4.
- [ ] Sacar varios con ataques nuevos (Wailmer, Clefable con Hyper Beam, Luxray) y usarlos todos.
- [ ] Rutas de principio de juego (Pidgey, Weedle, Caterpie, Abra, Diglett): que no se hayan puesto duras.
- [ ] Repetir Giovanni, Lorelei, Bruno y Agatha.
- [ ] Todos los T1 tienen al menos 7 ataques y los T2 al menos 6; probar los nuevos (Togekiss, Torterra, Wobbuffet).
- [ ] Onix y Tangela salvajes (ahora ~30 % más fuertes): probar con el nivel con el que se llega a sus zonas.
- [ ] Un Shiny Gengar tiene 10 ataques y un Shiny Dragonite al menos 10: la barra se ve bien y se pueden usar todos.
- [ ] Usar los ataques de área nuevos (Gengar, Machamp, Zangoose) y ver que golpean a varios.
- [ ] Los T1 (y sus shiny) tienen 3 ataques de área: probar Dusknoir, Gallade y Lickilicky.

## Liga reforzada

- [ ] Los cinco combates seguidos con un equipo de nivel 100, apuntando cuántas pociones y revivir gastas en cada uno.
- [ ] Ningún golpe tumba de una vez a un Pokémon sano sin ventaja de tipo (el daño de Lorelei a Agatha es x2,6).
- [ ] Entre combates deja curar; en combate no. Para repetir sin esperar la semana: `/progreso liga`.
- [ ] En la Liga, usar una poción con la vida llena o en pleno combate no sube el contador «Usando poción X de 25».

## Gimnasio de Brock nuevo: puesto y reloj

- [ ] Aceptar el reto (`si` o `revancha`): sale el aviso, se ilumina el puesto y Brock no saca nada.
- [ ] Pisar el puesto: 3, 2, 1, sale Geodude y aparece el reloj en 6:00.
- [ ] Sacar tu Pokemon con el combate empezado y ganar: medalla y el reloj desaparece.
- [ ] Salir del gimnasio en mitad del combate: se pierde.
- [ ] Aceptar y no ir al puesto en 60 segundos: se cancela con su aviso.

- [ ] Al pisar el puesto sale la escena "VS" con tu equipo vivo; al acabar empieza la cuenta atras.
- [ ] Al ganar a Brock sale la escena de victoria con la medalla y despues la ventana de "mision completada".

## Gimnasio de Misty nuevo (la pista es la piscina)

Prueba Ruta está dentro, junto a la puerta; antes de combatir hay que curar sus Pokémon.

- [ ] Retarla: manda al puesto, escena VS, 3-2-1, reloj en 6:00 y saca a Shiny Staryu.
- [ ] Salen los cuatro en orden; al ganar, escena de victoria con la Medalla Cascada y luego «misión completada».
- [ ] Revancha: igual, sin medalla ni premio.
- [ ] Perder, no ir al puesto en 60 segundos, salir del gimnasio y agotar el reloj.
- [ ] No se atraviesan columnas, tumbonas, sombrillas, boyas, pelota ni conchas; los Pokémon no se atascan.
- [ ] Entrar y salir por la puerta; mirar la azotea desde los lados.
- [ ] Escenas en portugués e inglés.

## Aviso «En combate»

- [ ] Sale encima del anillo de vida al atacar o ser atacado y desaparece cuando ya se puede salir (¿unos 60 s?).
- [ ] No tapa nada; no sale al entrar si no hay combate; se oculta con el botón «Estado del entrenador».
- [ ] Apuntar si se enciende sin haber combatido (por ejemplo, yendo al PC).

## Botín (bolsa del autoloot)

- [ ] El botón de la bolsa sale arriba, junto a la mochila, y su aviso «+N» se lee.
- [ ] Con autoloot, lo que sueltan entra en el Botín (no en la mochila) y sale el aviso «+N» en el botón.
- [ ] La ventana: dibujos y cantidades, buscador (Enter y botón), páginas, **Sacar** (cantidad), **Sacar todo**, doble clic (100).
- [ ] Mochila llena: avisa y solo se descuenta lo que sale. No se pierde ni se duplica nada.
- [ ] Salir y entrar, reiniciar el servidor y morir: el Botín sigue igual.
- [ ] Autoloot apagado desde la ventana: el botín se queda en el cadáver.
- [ ] No deja sacar durante un combate de gimnasio ni en la Liga.
- [ ] Orbes: en el Botín se ven con el holograma de su shiny; al sacarlos siguen sirviendo.
- [ ] Orbes en el PC y en el mercado: ahí aún se ven sin holograma (decidir si se pone).
- [ ] En portugués e inglés.

## Pociones y revivir sobre la Pokébar (1/12)

- [ ] Poción sobre una fila guardada: cura poco a poco y gasta una. Sobre el que está fuera: cura al Pokémon.
- [ ] Revivir sobre un debilitado: revive y gasta uno. Con tecla de acceso rápido y desde la mochila.
- [ ] Los avisos de siempre: vida llena, debilitado, nivel, combate de gimnasio, Liga.
- [ ] Pokédex (tecla E) sobre una fila: abre la ficha de ese Pokémon, también del que está fuera.
- [ ] El cinturón sigue funcionando igual. Otro objeto sobre la Pokébar avisa de que no sirve.

## La poción sigue al guardar (1/12)

- [ ] Poción al que está fuera y guardarlo a mitad: sigue curando en la Pokébar. Volver a sacarlo: sigue.
- [ ] Al revés: poción a uno guardado (cinturón y mochila) y sacarlo.
- [ ] Cambiar a otro Pokémon mientras cura: solo se cura el que la tomó.
- [ ] No se pueden juntar dos pociones en el mismo. Si se debilita, la cura se corta.
- [ ] Con runas de vida o Blocker la barra no se queda corta ni pasa del máximo.
- [ ] Guarida de Gengar: uno nuevo cada 30 s.

## La Liga en el mapa (1/12)

- [ ] Antes de llegar, «indigo plateau» sale en el mapa con candado.
- [ ] Al llegar al Centro Pokémon de la Liga avisa y la pastilla se desbloquea.
- [ ] Desde otra ciudad, con un Pokémon con Teleport, el clic te deja delante de las enfermeras.

## Elegir profesión (1/12)

- [ ] Elegir profesión con un Pokémon fuera: se guarda solo y sale «¡Enhorabuena!».
- [ ] La ventana nunca se queda en «...».

## Pidgeot subido (1/12)

- [ ] Hurricane a un Machamp salvaje de la Liga: entre los 4 golpes, más o menos media barra.
- [ ] Un Pidgeot salvaje no se ha vuelto pesado de matar.

## Runas del Druid (1/12)

- [ ] Al elegir Druid (o al entrar siéndolo) llegan las dos runas.
- [ ] Cura en área: cura un 25 % a tu Pokémon y al de otro jugador cercano; no a salvajes.
- [ ] Paralysis: el salvaje va muy lento unos 6 s.
- [ ] Recarga de 30 s en cada una; no funcionan en gimnasios ni en la Liga, ni con otra profesión.

## Runas de Knight, Hunter, Explorer y Catcher (1/12)

- [ ] Knight: con la runa, tu Pokémon no pierde vida durante 3 s.
- [ ] Hunter: quita el 15 % a un salvaje; si lo remata, hay experiencia y botín.
- [ ] Explorer: tú y tu Pokémon corréis más 10 s; Teleport dos veces seguidas sin esperar.
- [ ] Catcher: el elixir se activa, no se gasta y luego pide esperar.

## Capítulo 2: Johto, parte 1 (1/12)

- [ ] Al entrar como campeón sale la misión «Vuelve con el Profesor Oak».
- [ ] Oak (hi): ventana que habla de Elm, 50 Ultra Balls y misión nueva.
- [ ] Oak (hi, johto): apareces en Pueblo Primavera. Elm está en el Centro Pokémon y no atraviesa paredes ni estorba.
- [ ] Elm (hi): ventana, 100.000 de gold y experiencia. Elm (hi, kanto): vuelves a Paleta.
- [ ] Con un personaje sin la misión, Johto te devuelve a Paleta.

## Casillas de profesión (1/12)

Sustituyen a las runas como objeto en las pruebas de arriba.

- [ ] Con profesión, salen sus casillas tras Medallas; sin profesión, no.
- [ ] N la usa; escribiendo en el chat no se dispara.
- [ ] Druid: con N cura a los heridos y frena al marcado a la vez.
- [ ] La casilla se oscurece y cuenta los segundos.
- [ ] Paralysis y ataque del Hunter van sobre el salvaje marcado; sin marcar, avisa.
- [ ] Ya no quedan las runas ni el elixir en la mochila.
