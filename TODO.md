# TODO — PokeDash

Lo pendiente, por bloques. Lo que ya está hecho y falta probar está en [tools/pruebas-historia.md](tools/pruebas-historia.md).

## Lo primero: probar y guardar

- [ ] **Probar todo en el juego** (a 30/11 falta casi todo): idiomas (fases 0-4), mercado, PC nuevo, bici, guaridas,
  orbes, runas, semanales, ruta de gimnasios y quests. Listas en `tools/pruebas-historia.md`. Mirar en el registro del
  servidor que no salga «WARNING! Falta el texto» ni errores de Lua.
- [ ] **Hacer commit** después de probar: el trabajo del 30/11 está sin guardar en git.
- [ ] Antes del commit: no subir `Tibia.dat` hasta que el `Tibia.spr` nuevo esté en una Release de GitHub y
  `descargar.ps1` tenga su `$Tag` y `$Sha256`.
- [ ] Antes del commit: confirmar los cambios de velocidad de `houndour.xml` (160 → 200) y `houndoom.xml` (190 → 230)
  del 29/11, que no salen del trabajo con Claude.

## Primera prueba en el juego (30/11, Prueba Ruta, hasta Brock)

Arreglado y comprobado en el juego:

- [x] Título «Lista de personajes» (decía «Lista de carácter»).
- [x] Clic derecho en un NPC, de cerca y desde unas 5 casillas (probado con la Enfermera): el cliente avisa en el mismo
  clic y el NPC responde cuando llegas.
- [x] «No puedes usar este objeto», «Has subido del nivel…» y «Estuche de medallas» salen traducidos.
- [x] Vida en la barra de Pokémon: al subir de nivel se actualiza la de los guardados (al sacar a Squirtle, 2337/2337).
- [x] Clic en el suelo: el personaje anda.

Arreglado, falta comprobar:

- [ ] La ventana «misión completada» sola sale bien. Falta ver que no se monte con la de aspecto, la intro de Oak o un
  diálogo de NPC, y que vuelva al cerrarlas.
- [ ] «Mochila» como título (misma línea de código que el estuche; no se pudo reabrir en la prueba) y «Has ganado N
  puntos de experiencia».

Sigue pendiente:

- [ ] Clic en el minimapa para andar: confirmar a mano.
- [ ] Volar haciendo clic: un registro del 29/11 muestra `g_game.walk` bloqueado en `airWalk` (llamada desde un
  temporizador). Probar volando.
- [ ] Después de pelear con Brock y reiniciar el servidor, el aviso de «no puedes salir durante o justo después de un
  combate» duró más de 70 s: ver si se repite. En la prueba de Mario no vio el aviso, esperó unos 30 s y pudo salir.
- [ ] **Agente `tester`** (`.claude/agents/tester.md`, cuaderno en `tools/tester/cuaderno.md`): sin estrenar. En la
  primera prueba, ver si le llega el control del juego y completar en el cuaderno cómo elegir objetivo, curar, revivir
  y capturar.
- [x] **Brock, probado a mano por Mario (30/11)**: la dificultad está bien (fácil) para ser el primer gimnasio; se
  queda como está. Nivel 20 con Sunkern, Geodude, Oddish y Squirtle. Al acabar, la barra marcaba 91%, 75%, 86% y 43%.
  El simulador lo daba más difícil (con otro equipo: Squirtle y dos Bellsprout).
- [ ] Mirar si Water Gun falla cuando el rival está en diagonal.
- [x] Experiencia del tramo: se deja como está (decidido el 30/11). Solo con las tareas obligatorias se llega al 16;
  con los 15 Geodude, casi al 19; y capturando cinco especies más, al 20.

## Rediseño de gimnasios (idea de Mario, 30/11)

**Brock: Mario lo da por terminado (30/11: «lo habeis dejado super bien»).** Sus pruebas pendientes siguen abajo.

**Misty: montado en el juego (1/12), version A «la pista es la piscina», con el cesped de la derecha y la puerta en
arco de antes (aprobados por Mario en vista previa). Probado andando: se sale y se entra por el arco.** Sala 16x13
(x 1086-1101, y 895-907), pista de 12x7 y puestos como Brock (retador 1089, Misty 1098, y 900), azotea ensanchada y el
porche de la puerta como estaba (sin los dos brazos de pared hacia el cuartito interior, que ya no esta). Puesto, reloj de 6 minutos y escenas VS y
victoria con su dibujo. Objetos 47400-47627. `tools/gimnasios/montar_misty.ps1` y `misty_sala.py` (para rehacerlo,
restaurar antes las cuatro copias `.bak-20261201-0035/0036*`). Dibujos de la sala: solo del juego mas el borde de la piscina.

Comprobado en el juego: carga sin errores, se ve como la vista previa (dentro y desde la calle), manda al puesto, sale
la escena VS, empieza el combate y la escena de victoria (con `/progreso escena win misty`, no ganando).

- [ ] A la izquierda se perdieron dos arbustos grandes y las flores rojas (ahi esta la pared nueva): moverlos o no.
- [ ] Combate entero contra Misty con Pokemon vivos: reloj, sus cuatro Pokemon, ganar (medalla y escena) y perder.
  (La prueba acabo al momento: Prueba Ruta tiene todos debilitados.)
- [ ] Probar que bloquean las columnas, tumbonas, sombrillas, boyas, pelota y conchas, y que los Pokemon no se
  atascan con las boyas ni la pelota.
- [ ] Desde el puesto, Misty queda en el borde derecho, medio tapada por el panel Batalla (como Brock).
- [ ] No encontrado en el juego: el borde de piscina con olas de la foto.
- [ ] Reconstruir Brock desde cero ya no se puede con las copias (se podaron las de antes de montarlo): el mapa,
  items.otb y Tibia.dat de antes estan en el ultimo commit; el Tibia.spr, en la Release.

**Gimnasio de Brock nuevo, montado en el juego (30/11, version elegida: suelo negro)**: el de siempre agrandado a
18x11 (x 690-707, y 820-830), pista de 14x7 sobre una plataforma gris oscuro, suelo de abajo casi negro con baldosas
del juego, recibidor abierto, adornos del juego (braseros 9440, cristales 8635/17787/17788, vagonetas 7131, mineral
18429, picos 2553, como objetos fijos) y de la imagen de Mario la pista, las estatuas, el estandarte y la piedra.
Brock quieto en (705, 825). Objetos 47100-47353 (`tools/gimnasios/montar_gimnasio.ps1` y `mapa_gimnasio.py`). Las copias
`.bak` de antes de montarlo ya se podaron (ver Misty).

Comprobado en el juego: se carga sin errores, se anda por la pista, arriba y el recibidor, y se ve como el diseño.

- **Esta version es la base (Mario, 30/11)**: los cambios del gimnasio se hacen sobre ella.
- **Montado (30/11)**: via de mina de lado a lado (x 693-704, y 831) con vagoneta en (702, 831); sin pico ni mineral en
  el recibidor. **Puesto de combate** en (695, 825) y Brock en (702, 825), con los cuadros pintados en la pista. El
  combate empieza al pisar el puesto (60 s para llegar), cuenta 3-2-1, **reloj de 6 minutos** arriba (rojo el ultimo
  minuto); a cero o al salir del gimnasio se pierde. `data/lib/core/gymfight.lua` + `modules/game_gymfight`.
  Probado con el reloj a 75 s: aviso, efecto del puesto, cuenta, Geodude, reloj en rojo y fin por tiempo.
- **Montado (30/11): pista A y gimnasio estrechado**: sala x 691-706 (16x11), pista 12x7, cuadros cerrados pegados a
  los extremos, puesto en (694, 825) y Brock en (703, 825), 224 suelos, objetos 47100-47332. Comprobado: se ve como el
  diseno y el puesto arranca el combate.
- [ ] Brock queda cerca del borde derecho: el panel Batalla tapa parte de lo que dice. Ver si molesta.
- **Escenas del gimnasio (30/11)** con el dibujo de Brock que dio Mario (`modules/game_gymfight/images/brock.png`):
  "VS" de 6 s al pisar el puesto (antes de la cuenta atras) y victoria con la Medalla Roca (sin medalla en la
  revancha). `gymscene.lua`/`.otui`; cada lider nuevo se anade en su tabla LEADERS. Verlas sin combatir:
  `/progreso escena vs | win | revancha [misty]`. Vistas en el juego VS y victoria; falta la victoria tras un combate real y
  que "mision completada" espere a que se cierre.
- [ ] El dibujo es arte oficial de Pokemon: tenerlo en cuenta si el juego o el repositorio se publican.
- [ ] Probar en un combate entero: sacar Pokemon con el duelo empezado, ganar (medalla), perder, apartarse del puesto en
  la cuenta atras, salir del gimnasio y no llegar al puesto. Ver si 6 minutos es buena medida.
- [ ] Puesto y reloj en los otros 6 gimnasios (`GymFight.new` con el puesto y la zona de cada uno).
- [ ] **Probar un combate entero** (el personaje de prueba tenía los cuatro Pokémon debilitados) y ganar sin medalla.
- [ ] Probar que bloquean bien las estatuas, las rocas y los adornos, y salir y entrar por la puerta.
- [ ] Desde la casilla izquierda no se ve a Brock (13 casillas). Decidir: acortar la pista o dejarlo.
- [ ] Mirar el tejado desde fuera (es el de antes, no se ha tocado).
- [ ] El retador no se coloca solo en su casilla.
- [ ] **No commitear** el mapa, items.otb ni Tibia.dat sin el `Tibia.spr` nuevo en una Release: lleva estos dibujos.
- [ ] Después: presentación al aceptar el reto y efectos al sacar cada Pokémon.
- [ ] Si gusta, revisar los otros siete gimnasios con la misma idea.

- Puertas de Brock (699-700, 835) y Misty (1093-1094, 909): **de 2 casillas** desde el 1/12 (pedido por Mario). Solo
  se quito la pieza que bloqueaba; no cambia lo que se ve (0 pixeles en Misty, 4 en Brock). `tools/gimnasios/puertas.py`. Montado; **sin probar andando** por la segunda casilla.

- [ ] Antes de publicar el servidor: quitar `TEST_ACCOUNTS` de `progreso.lua` y `teleport_to_town.lua` (la cuenta de
  pruebas usa `/progreso` y `/town` sin ser GM).

## Aviso «En combate» (1/12)

- [x] Aviso encima del anillo de vida y bloqueo de salida en 30 s (`pzLocked`): **Mario: «ok funciona» (1/12)**.
- [ ] Ver que lo activo al ir al PC sin haber combatido (entonces aun no habia aviso). Fijarse si vuelve a pasar.

## Mapeador y Remere's (1/12)

- Creado el agente `mapeador` (`.claude/agents/mapeador.md`, cuaderno en `tools/mapeador/cuaderno.md`). Sin estrenar.
- [ ] Remere's (`bases/pack_mapper/rme-3.5`) no esta al dia: le faltan 803 objetos del servidor (461 de los
  gimnasios). **No guardar el mapa con el.** Ponerlo al dia y probar con una copia, si Mario quiere editar con el.

## Esperando datos del usuario

- [ ] **Mercado en la tienda**: la máquina (34295) abre el mercado y la taquilla (34296) abre «Recibidos»
  (`actions/scripts/poke/market.lua`). Falta probarlo en el juego y decidir si se quita el botón «Mercado» del menú
  de arriba.
- [ ] **Categoría de helds/objetos especiales en el mercado**: decir cómo se llaman esos objetos aquí (o sus ids).

- [ ] **Guaridas (aparcado el 30/11)**: probar en casa las 2 salas grandes de Gengar (`/gotopos 440, 177, 10`):
  portales, 12 Gengar, reaparición, salidas y un jugador por sala. Lista en `tools/pruebas-historia.md`.
  1/12: Mario la va a probar; con la cuenta de pruebas se llega con `/progreso guarida` (mapa y simulación bien).
  Subida a **60 Gengar por sala** (matar de 8 en 8) con reaparición individual de 30 s. Probar el ritmo y la experiencia.
- [ ] **Guaridas, antes de abrirlas**: volver a poner la espera (60 s) y el precio (Gengar $5.000) en
  `lib/core/guaridas.lua` (ahora a 0 para probar) y colocar el portal en el mundo.

## Idiomas (español, portugués, inglés)

Pokémon y ataques se quedan en inglés. Los nombres de los objetos siguen como están (sin decidir).

- [ ] **Fase 0** (hecha, falta probar en el juego): banderas en la entrada, envío y guardado del idioma, textos del
  PC, del Profesor Oak y de su bienvenida. Lista en `tools/pruebas-historia.md`.
- [ ] **Fase 1** (hecha, falta probar en el juego): tareas, equipo, ataques, mercado, Pokédex, mapa, atajos,
  combate, tienda, barras y ventanas generales del cliente. Los textos que manda el servidor dentro de esas
  ventanas son de las fases 2 y 3. Sin traducir a propósito: ventanas de Tibia que no se usan (mercado antiguo,
  denuncias, informe de errores) y textos de muerte con penalización reducida.
- [ ] **Fase 2** (hecha, falta probar en el juego): misiones y panel de tareas, medallas, tope de nivel, cofres,
  los 8 líderes, Alto Mando, campeón, portero, Simon y Julie. En español las misiones siguen sin tildes (su texto
  es el de `progression.lua`). Una misión nueva necesita su `i18nTask` en `data/lang/tasks.lua`.
- [ ] **Fase 3** (hecha, falta probar en el juego): mercado (ficha, avisos y «Recibidos»), runas, semanales,
  guaridas, bici, captura, pociones y revivir, evolución y boost, órdenes y ataques, mirar objetos y Pokémon,
  puertas y casillas, avisos de entrada y guardado del servidor, `!autoloot`, `!catch`, `!teleport`, volar.
  A propósito en inglés: lo que el jugador le dice a su Pokémon («use…!»), porque el cliente lo lee para la
  barra de ataques.
- [ ] **Fase 4** (hecha, falta probar en el juego): los demás personajes del mapa (banco, tiendas, tokens,
  profesiones, Red, anciano, comprador de Pokémon, sacerdote, Safari, inscripción a eventos, Ramón, Nate),
  mensajes comunes de cualquier NPC y sus frases al aire (también la de Julie), puertas y objetos sueltos, pesca,
  tren, entrenamiento sin conexión, canales de chat, comandos antiguos, `!tutorial` y ficha de texto de la Pokédex.
  Falta:
  - Anuncios de los **eventos** (bag, arena, pvp, fútbol): se traducen al revisar cada uno antes de activarlo.
  - Restos de Tibia sin traducir: pociones de profesiones, dados, petardos y comandos de GM.
  - Mensajes que van dentro del `.exe`: no se pueden cambiar sin las fuentes.
  - Nombres de objetos: sin decidir.
  - El texto de `!tutorial` está anticuado (botones ORDER y POKEDEX, Healer): decidir si se rehace o se quita.

Cómo añadir textos: servidor con `T(jugador, "zona.clave")` y la clave en `data/lang/`; cliente con `tr('English')`
y la traducción en `data/locales/zz_pokedash.lua` (cp1252). Después, `python tools/i18n_check.py` (al traducir un
módulo nuevo del cliente, añadirlo a `CLIENT_MODULES`).

## Revisión de contenido

- [ ] **Eventos** (desactivados el 30/11 en `globalevents/globalevents.xml`): revisar uno a uno antes de activarlos
  (fútbol, arena PvP, gold arena y bolsa premiada). Están en portugués; dan Premier Balls y dinero; revisar la
  invasión «Christmas Saffron» que lanzan al acabar y la variable local del script de fútbol.
- [ ] **Premier Ball**: objeto de prestigio que se comprará con **diamantes** (no en la tienda de las Ultra). Sin nivel
  mínimo. Captura igual que la Ultra.
- [ ] **Quests, una a una**: decidir en cada una si se queda, se cambia o se quita (`tools/questreview.txt`).
  **Se prueban en casa, en el juego, antes de decidir** (30/11): no quitar ninguna todavía; `punch` sigue activa.
  Recorrido y Pokémon de cada una: `python tools/questpath.py` (hecho el de Punch: mazmorra del piso 8, entrada en
  1732,2179,7; 49 Hitmontop y 48 Tyrogue). Si una se quita, quitarla también del mapa. Ver también `secretSaffron`
  (nivel 1 y da 50 Ultra Balls) y las de fuera de Kanto.
  Pendiente: premio semanal de los cofres (muy generoso en conjunto) y Premier del Token Collector (y de las quests
  `latiosLabyrinth` y `terrorQuest`).
- [ ] **Profesiones al ganar la Liga** (hecho el 30/11, falta probar en el juego; `lib/core/professions.lua`).
  Hunter +10 % de ataque (golpes básicos incluidos), Blocker +12 % de vida y -10 % de daño de salvajes y equipos de
  NPC, Catcher +20 % de captura y shiny 2 % → 2,5 % cerca, Healer pociones +25 % y curas ×2, Explorer +10 % de
  experiencia, +20 % de botín y guaridas gratis. El Job Manager se ha quitado. Por comprobar y decidir:
  - Que el +10 % del Hunter se nota en el golpe básico (depende de que el `.exe` lo marque como `ORIGIN_MELEE`).
  - Que al ganar la Liga la escena no queda tapada por las ventanas de medalla y de tarea.
  - El -10 % del Blocker no cubre el veneno ni otros daños por estado (llegan sin saber quién los hizo).
  - Las pociones y los revivir sobre la Poké Ball calculan la vida sin el extra del Blocker, runas ni vitaminas.
- [ ] **Healer, que sea atractivo**: ver qué se hace con la runa de curar (2273, casi no se consigue) y si se le da
  una función contra la parálisis y otros estados. Solo curando puede que no la elija nadie.
- [ ] **Quests que necesiten de verdad un Blocker** (y a las demás profesiones): diseñarlas.
- [ ] **Tienda de diamantes** (de pago, dentro del juego): vender ahí el Certificado de profesión (objeto 6499, ya
  funciona; para probar `/i 6499`) y las Premier Balls.
- [ ] **Mazmorras nuevas**: hoy la entrada gratis del Explorer solo vale en las guaridas; las que se hagan deben usar
  `hasProfession(jugador, "Explorer")`.
- [ ] **Tokens**: solo salen de Nate (1-4) y de Julie (2-8), una tarea cada 5 h cada uno (el código dice 24 h en un
  comentario). Revisar el ritmo: desde que no está el Job Manager solo sirven para las Premier Balls y las bags del
  Token Collector.
- [ ] **Después del nivel 100**: sin decidir qué hay para seguir jugando.
- [ ] `actions/scripts/poke/revive.lua`: revisar la vida que devuelve (usa la base del Pokémon).

## Contenido

- [ ] **Capítulo 2: Johto** (Mario, 1/12): tras la Liga, volver con Oak y de ahí a Johto. Propuesta en `propuestas/capitulo-2-johto.md`, por decidir.
- [ ] **Gimnasios de Johto** (medallas zephyr…rising ya existen, sin NPC enganchado): niveles y Pokémon fuertes, como
  preparación para Red. Mismo sistema que Kanto (topes de nivel, bono de medalla, tareas, marca en el mapa).
- [ ] **Capítulo 2 de la historia** (ya existe en portugués en Oak, Red y el Viejo): Mewtwo en la Cueva Celeste (nivel 150) →
  Red (175) → mazmorra de Mew (175) → piedra ancestral. Meterlo en el panel de Tareas, traducir y reequilibrar a Red
  (ahora nivel 250-400 con ×10 de vida). Revisar el salto de nivel 100 → 150 (los gimnasios de Johto pueden llenarlo).
- [ ] **Mazmorras individuales en Johto**: una por especie fuerte (ej. Luxray), ~10 instancias por especie, cuevas llenas
  para cazar solo sin pisarse. Para subir del 100 al 250-300. Hace falta diseñar las cuevas en el mapa y un gestor de
  instancias (entrada que te asigna una libre).
- [ ] **Versiones más fuertes de Pokémon en Kanto** (dan más experiencia), para subir más fácil.
- [ ] **Hoenn** a partir del nivel 250-300: mapa nuevo en otra isla (más adelante).
- [ ] **Tareas diarias** (aplazadas).
- [ ] **Mercado v2**: «Make Offer» (regatear) y «Create Request» (pedidos de compra).

## Equilibrio (tras probar)

- [ ] Experiencia: ajustar `expByTier` y `expRateStages` en `lib/core/experience.lua` (objetivo ~30 min
  entre gimnasios, pensado con el sistema anterior). Apuntar nivel y tiempo al llegar a cada gimnasio.
- [ ] Gimnasios, Alto Mando y campeón: niveles, vida y daño al principio de cada `npc/scripts/<lider>.lua`.
- [ ] Runas (`lib/core/runes.lua`) y premio semanal (`lib/core/weeklyquests.lua`).
- [ ] Sala de Agatha en la Liga: la posición a la que manda Bruno al ganar está calculada, comprobar que no es una pared.

- [ ] **Experiencia fija por tier** (cambiada el 30/11, falta probar en el juego; todo en
  `lib/core/experience.lua`, tabla por niveles con `python tools/expcheck.py`). Por derrota antes de multiplicar:
  T7 250, T6 500, T5 900, T4 1.500, T3 3.000, T2 5.000, T1 7.500, legendario 12.500; shiny el doble.
  Multiplicadores: hasta el 50 x2, 51-80 x1,5, 81-100 x1, y de ahí bajando hasta x0,5 en el 150. Capturas: la
  primera vale 10 derrotas y las repetidas 2, con tope de 2 niveles (5 si es shiny). Por revisar:
  - El ritmo jugando, sobre todo del 50 en adelante cazando T4-T7 (cientos de derrotas por nivel).
  - Especies sin tier (se asignan por su experiencia base): los Ancient, Elder y disfraces con 80 o más cuentan
    como T1 y hay muchos en el mapa.
  - Premios de tareas, cofres y semanales en experiencia: revisar contra los valores nuevos.
  - Las versiones fuertes (wild shark Gengar…) ponen su cantidad en `expBySpecies`.

- [ ] **Los tiers mandan en todo** (regla de Mario, 30/11; por hacer): los Pokémon de un mismo tier deben ser
  parecidos en vida, daño, ataques y fuerza, y el tier marca también la experiencia. Hoy no se cumple (medido en
  los normales que salen en el mapa): en T3 la vida va de 629 (Kricketot) a 2.771 (Vaporeon), el golpe de 25 a 130,
  el ataque especial de 25 a 135 y los ataques de 1 a 8; como salvajes, la vida va de ~470 a ~9.400 porque la
  fuerza del salvaje depende de la etapa evolutiva, no del tier. Pasos:
  - Hecho el 30/11 (falta probar): bajados de tier 17 flojos. A T5: Lileep, Drifloon, Croagunk, Clamperl, Togetic,
    Hippopotas, Sneasel, Snover, Makuhita, Carvanha, Gulpin, Cranidos; a T6: Riolu, Finneon; a T7: Kricketot,
    Nosepass, Azurill. Wailmer y Lickitung siguen en T4 y Misdreavus pasa de T3 a T4; como salvajes tienen fuerza 40
    (`wildPowerLevels`). Mario no quiere más cambios por ahora.
  - Probar las zonas de Lickitung (70 en el mapa), Misdreavus (66) y Wailmer (18): ahora son bastante más duras.
  - Vigilar: ahora son fáciles de capturar y varios evolucionan a T1 o T2 (Togekiss, Mismagius, Lickilicky,
    Rampardos, Probopass, Lucario, Cradily…): ver si evolucionar es un atajo demasiado barato.
  - Hecho el 30/11 (falta probar): `python tools/tierbalance.py --apply` subió las estadísticas de los flojos de
    cada tier (hasta el 90 % de la mediana) y añadió ataques hasta el mínimo del tier (T1 7, T2 6, T3-T4 5; de T1 a T4 uno de área,
    T5 4, T6-T7 3). Lista completa en `tools/tierbalance-report.txt`. Sin tocar: Magikarp y Ditto.
  - **Gimnasios y Liga a repasar**: Giovanni (Shiny Dugtrio más fuerte, Shiny Persian con Hyper Beam, Nidoking y
    Nidoqueen con Sand Attack), Lorelei (Jynx), Bruno (Hitmonlee y Hitmonchan con Dynamic Punch) y Agatha (Arbok).
  - Fuerza como salvaje subida el 30/11 a la habitual del tier: Bibarel y Lumineon 50; Furret, Onix, Tangela,
    Cherrim, Ledian y Seaking 40 (`wildPowerLevels`). Probar sus zonas, sobre todo **Onix** (167 en el mapa; antes se
    bajó para igualarlo con Graveler: si estorba al principio, volver a `onix = 20`) y **Tangela** (244, tarea
    antes de Erika).
  - No se ha bajado a nadie que esté por encima de su tier, ni se ha comparado la potencia de los ataques entre
    especies. Faltan por revisar las especies sin tier (legendarios, Ancient, Elder).
  - Ver en el juego los ataques nuevos (animación y que salgan en la barra).

- [ ] **Ataques de las rarezas** (30/11, falta probar en el juego): mínimo Super Rare 8, Ultra Rare 9, Legendary y
  Mythic 10 (`python tools/tierbalance.py --rarity`). Probar que los 10-12 ataques caben en la barra y funcionan.
  Mega Charizard X y Mega Venusaur no tenían ninguno y ahora tienen 10: repasar su equilibrio (Mega Venusaur sale en
  el mapa). Las especies marcadas «?» (Mewtwo, Lugia…) no llevan ninguna de esas rarezas y no se han tocado.

- [ ] **Ataques de área: 3 en T1; 2 en T2 y las rarezas** (30/11, falta probar; `python tools/tierbalance.py --area`).
  Cuentan también los que explotan alrededor del objetivo. T3-T7 no cambian. Algunos shiny con fila propia T1 o T2
  (Shiny Croagunk, Shiny Kricketot…) siguen con pocos ataques en total (3-6): decidir si se les aplica el mínimo de
  su fila. Repetir los combates de Agatha y Lorelei.

- [ ] **Alto Mando y campeón reforzados** (30/11, falta probar en el juego; comparar con
  `python tools/combatsim/league.py`). Con la media de dos equipos del simulador pasan de 3,1 / 3,1 / 4,1 / 6,2 / 10,6
  barras a unas 8,1 / 8,2 / 8,7 / 9,5 / 10,6 (Giovanni: 8,7). Antes los valores eran vida x3-4 y daño x1,6-1,9, por
  si hay que volver atrás. Varía mucho según tu equipo.
  **Lorelei: ok de fuerza** (Mario, 1/12). Faltan Bruno, Agatha, Lance y Blue.
- [ ] **Curación en la Liga**, por revisar: el revivir devuelve solo la vida base (~un cuarto a nivel 100), y comprobar
  si desde dentro se llega a la enfermera de 261,1066. Arreglado el 30/11 (falta probar): la poción y la runa de curar
  solo descuentan uno de los 25 usos cuando curan.
- [ ] Perder en la Liga obliga a esperar 7 días: decidir si sigue así ahora que es más dura.
- [ ] Arcanine con Inferno y Shiny Arcanine con Overheat (Mario, 1/12). Probar en el juego (barra y teclas). Tambien
  los usan el Arcanine de Blaine y el Shiny Arcanine de Blue: ver si cambia la dificultad.
- [ ] Charizard: Overheat cambiado por Inferno (Mario, 1/12). Probar. El Shiny Charizard no se ha tocado.
- [ ] **Todos los ataques de area, minimo 4,0** (Mario, 1/12): oleadas de 2,75 a 4 y alrededor del objetivo de 3 a 4
  (`damageMultiplierMoves`). Tambien pegan mas los salvajes, lideres y Liga que los usan: repetir esos combates.
- [ ] Comprobar los ataques que reparten su potencia en varias oleadas: solo llegan a 4 si alcanzan al rival todas.

## Botín y Estuche de Poké Balls (propuesta, 1/12)

- [ ] **Fase 1, Botin: hecha (1/12), sin probar en el juego.** `lib/core/lootbag.lua` y `modules/game_loot`. Nombre
  «Botin» y se conserva al morir (lo propuesto). Probada con un juego simulado (256 comprobaciones). Al arrancar,
  mirar que no salga ningun error en la consola del servidor ni en `otclient.log`.
- [ ] Fase 2, Estuche de Poke Balls: sin empezar.
- [ ] Despues, si se quiere: vender desde el Botin, elegir que recoge el autoloot, pasar al PC.

## Montones de 9.999 (investigado el 1/12)

- [ ] Preguntar a quien paso la base si tiene el codigo C++ del servidor. Sin el, no compensa. Ver
  `propuestas/stacks-9999.md`.
- [ ] **Mega eficaz (los dos tipos debiles) = x3** (antes x2,25; Mario, 1/12); una debilidad sigue en x1,5. Probar.
  Letreros «super eficaz» / «mega eficaz» en combate y en la Pokedex: ofrecidos, sin decidir.
- [ ] **Poco eficaz = 0,5** (antes 0,67; Mario, 1/12). Pokedex con la misma tabla que el servidor y las inmunidades
  (antes ensenaba resistencias equivocadas). Repetir gimnasios y Liga. Sin tocar: Sand Attack hace dano (en los
  juegos no) y es muy eficaz contra Roca; el golpe basico parece no restar la defensa (sin comprobar).
- [ ] Golem con Rock Slide y Shiny Golem con Ancient Power (Mario, 1/12). Probar barra y teclas; el Golem de
  Giovanni tendra Rock Slide: repetir su combate (el shiny queda con 3 ataques de gran area).
- [ ] Salvajes: reaparicion de 30 a 60 s en todo el mapa (Mario, 1/12). Las zonas de caza (guaridas) pueden ir a 30 s;
  la guarida de Gengar pasada de 6 a 30 s (12 a la vez, uno cada 30 s; `guaridas.lua`).
- [ ] Calle Victoria: **escalera de mano puesta en (322, 1117, 9)** (Mario, 1/12; `tools/escalera.py`). Probar subir.
  Otras bajadas de la zona sin vuelta en el mismo punto, sin revisar con Mario: (461,1082,7), (510,1074,7), (510,1107,7),
  (543,1095,7), (385,1080,8), (464,1087,8), (468,1150,9), (498,1139,9).
- [ ] Golbat bajado (Mario, 1/12) a lo normal de T5: vida 1598 -> 1071, golpe 80 -> 60, at. especial 65 -> 50, def.
  especial 75 -> 55, defensa 70 -> 50; salvaje con fuerza 25 (antes 30). Probar que Ember + Bite de Arcanine lo tumban.
  Afecta tambien al Golbat de Agatha y a los de los jugadores. Shiny Golbat sin tocar.
- [ ] Experiencia suavizada (Mario, 1/12): 81-100 x1,25; 101-130 x1,15; 131-200 x1 (del 131 al 149 no lo dijo:
  puesto x1); desde 201 x0,5. Hasta 80 como estaba. Probar el ritmo. (Cambia los multiplicadores citados arriba.)
- [ ] Calle Victoria: quitados los 6 teletransportes a Ciudad Azafran del piso 8 (Mario, 1/12; `tools/quitar_tps.py`).
  Debajo del de (356, 1081) habia un rope spot. Probar subir con la cuerda. El minimapa no marca los rope spots.

## La Liga en el mapa (1/12)
- [ ] «indigo plateau» ya es destino de teletransporte (se declara en `EXTRA_TOWNS`, `lib/core/pokedex.lua`).
  Tras reiniciar: entrar junto al Centro de la Liga (se descubre solo), irse y volver desde el mapa con Teleport.

## Pidgeot subido (1/12)
- [ ] Opción B: ataque 100 / especial 110, defensa especial 85, defensa 85 (antes 80/70/70/75). Tras reiniciar,
  probar contra los Machamp de la Liga; el salvaje también es más fuerte.

## Intentos de la Liga (1/12)
- [ ] Intentos sin límite; solo se espera una semana tras ganar. Probar perder y volver a entrar, y ganar y
  que el portero no deje repetir (`/progreso liga` quita la espera).

## Runas de las profesiones (1/12)
Healer pasa a **Druid** y Blocker a **Knight**. Montado y solo probado en simulación (`lib/core/profrunes.lua`).
Ya no son objetos (1/12): son casillas de la barra de abajo, tras Medallas (tecla N, se cambia en Ctrl+K).
- [ ] Probar en el juego las casillas: salen, N no se dispara al escribir en el chat, recarga visible,
  y la Paralysis y el ataque del Hunter sobre el salvaje marcado.
- [ ] Tras reiniciar servidor y juego: cada profesión tiene sus casillas y se ven los efectos.
- [ ] Knight: comprobar en el juego que en esos 3 s no baja nada de vida (golpes, ataques, veneno).
- [ ] Hunter: que el golpe quite el 15 % y, si remata, den experiencia y botín.
- [ ] Explorer: que la velocidad se note y vuelva a la normal; Teleport sin espera.
- [ ] La cura del Druid va centrada en su Pokémon, no donde se haga clic.
- [ ] En `spells.xml`, `weapons.xml` y `movements.xml`, «Druid» y «Knight» de Tibia pasaron a «Tibia ...» para
  que las profesiones no hereden hechizos ni equipo. Habrá avisos de vocación desconocida.
- [ ] Catcher: shiny cercano subido de 2,5 % a 3 % (sin Catcher, 2 %). Probar el texto de la ventana.

## Elegir profesión se quedaba en «...» (1/12)
- [ ] Arreglado: el Pokémon se guarda solo y cualquier rechazo sale en la ventana. Probar con un Pokémon fuera
  (hay que reiniciar servidor y juego).

## Premio de la Liga y su ventana (1/12)
- [ ] Primera victoria: trofeo + 500.000 de gold (sin crystal coins); cada victoria: materiales para 5 runas.
  Solo comprobado en simulación.
- [ ] Ventana de campeón montada según el boceto: verla en el juego (tamaños de letra y encaje).
- [ ] Siguen dando crystal coins en el código cofres antiguos, legendarios, eventos de arena y fútbol, y el
  banquero habla de ellas: decidir si se cambian por gold.

## Capítulo 2: Johto, parte 1 (1/12)
- [ ] Montado y solo probado en simulación: misiones `oak_league` y `elm_meet`, Profesor Elm en (3222, 1295),
  viaje con Oak («johto») y vuelta con Elm («kanto»), y Johto cerrado hasta tener la misión de Elm.
- [ ] Probar en el juego; el aspecto de Elm (2029) es provisional.
- [ ] Falta la primera misión de Elm (Violet, Falkner). Ver `propuestas/capitulo-2-johto.md`.
- [ ] Johto no se une andando a Kanto y las plataformas del Trade Center no llevan a las ciudades: decidir si
  más adelante se pone un barco o el tren magnético.
- [ ] Comprobar si !teleport deja volver a las ciudades de Johto (las de id mayor que 49 piden la quest de capturas).

## Iconos de profesión (1/12)
- [ ] Puestos los diseños de Mario en la barra; el Druid con una sola casilla (N), que cura y paraliza a la vez
  con una recarga (decisión A). Verlos en el juego.

## Trofeo y PC con brazo (1/12)
- [ ] Instalados: trofeo nuevo (30198) y PC con brazo 4 px a la derecha (47000). Verlos en el juego.
- [ ] Cambian Tibia.dat y Tibia.spr: antes de subir los cambios, publicar el Tibia.spr nuevo en una Release.

## Guarida de Gengar más grande (1/12, por decidir)
- [ ] Mario pidió la sala un poco más grande. Vista previa en `screenshots/guarida-sala-grande.png` (escala 1,35:
  de 1.018 a 1.843 casillas de suelo). Al montarla: las dos salas, entrada, salida, caja y 60 puntos nuevos.

## Banderas del selector de idioma (1/12)
- [ ] Rehechas a 192x128 (`tools/pokeassets/Banderas.ps1`, vista en `screenshots/banderas-idioma.png`). Verlas en el juego
  (borrando el idioma guardado para que salga el selector) y subirlas a git.

## Drops de los Pokémon

- [ ] **Revisar los drops** de todos los Pokémon (qué sueltan, cantidades y probabilidades).
- [x] **Objetos de evolución shiny → orbes** (hecho): 7 orbes por rareza (ids 46001-46007) con el holograma del shiny
  en la mochila. Probar en el juego: drop, uso, holograma, look y mercado. Ver «Orbes de evolución» en
  `tools/pruebas-historia.md`. Los objetos antiguos 46008+ ya no se sueltan (siguen sirviendo si alguien tiene uno).
- [ ] Orbes Mythic, Legendary, Ultra Rare y Super Rare: dibujados pero sin uso (ningún Pokémon de esas rarezas
  evoluciona de otro). Se pueden usar para megas, ancestrales u otros eventos.
- [ ] Borrar la copia `Tibia.spr.bak-20261124-222609` (y su `.dat`): no me dejaron borrarla; ya hay una más nueva.

## Runas: dibujos propios

- [ ] **Rediseñar las runas** para que no sean las de Tibia: ahora usan los dibujos de great fireball (Ataque),
  magic wall (Defensa), intense healing (Vida), holy missile (Experiencia) y sudden death (Crítica), además de la
  runa en blanco (2260) y la amatista pequeña como fragmento rúnico (2150). Un dibujo propio por tipo, que se
  distinga de un vistazo (y si se puede, que el tier se note). Ids en `lib/core/runes.lua`; se cambian con
  `tools/pokeassets/SpriteSwap.cs`.
- [ ] **Fragmentos de varios materiales** en lugar de uno solo (ahora: amatista pequeña, 2150). Idea: el diamante y
  otros materiales para construir runas. Propuesta a confirmar: cada material decide el tipo de runa en vez del azar
  (rubí → Ataque, zafiro → Defensa, esmeralda → Vida, topacio → Experiencia, amatista → Crítica) y el diamante sirve
  para subir de tier o para fabricar runas de tier alto. Las gemas pequeñas de Tibia (2145 diamante, 2146 zafiro,
  2147 rubí, 2149 esmeralda, 2150 amatista) son apilables y no se usan; también necesitarían dibujo propio.

## Mapa y spawns

- [ ] Kanto, pisos altos: siguen los Johto fuertes (≈90 Steelix, Tyranitar…). Decidir si se quitan.
- [ ] Subterráneos (pisos 8-11): muchos Hoenn y legendarios (Rayquaza, Latios…). Decidir cuando se diseñe esa zona.
- [ ] Zona Safari (Fucsia): 12 Tauros entre Carmín y Fucsia se cambiaron por Doduo; si eran de la Safari, devolverlos.
- [ ] Quests de cofre en regiones que aún no son de la historia (Outland, Eternia, Nostrus, Arcania, R'lyeh, Lunna, Snow,
  Johto): revisar niveles y premios cuando se integren. Ficha de todas: `python tools/questreview.py`.

## Limpieza y mantenimiento

- [ ] Textos en portugués que quedan: `XML/quests.xml` (registro antiguo, ya no se usa).
- [ ] Copia de `Tibia.spr` (≈490 MB) fuera del PC: no cabe en GitHub.
- [ ] Comprobar los Lua antes de cada commit (hook con `tools/luacheck_strings.py` + luaparser).
- [ ] Ordenar los `.txt` sueltos de la raíz (`contexto-claude.txt`, `paso*.txt`, `diag-calor.txt`, `revision-base.txt`).

## Antes de abrir el servidor a otros

- [ ] Contraseña de MySQL (ahora `root` sin contraseña) y revisar `passwordType = sha1`.
- [ ] Sistema de actualización del cliente (los cambios de sprites obligan a bajar el `.spr` entero).
- [ ] Quitar las cuentas de prueba de `/progreso` (`TEST_ACCOUNTS` en `talkactions/scripts/progreso.lua`).
