# Cuaderno del tester

Lo que el agente `tester` (`.claude/agents/tester.md`) lee antes de probar y actualiza al terminar.
«Sin confirmar» = sale del código o de una sola observación; confirmarlo jugando y quitar la marca.

## Qué mide Mario

- Si la experiencia es justa para el tramo y si se llega al nivel recomendado del gimnasio.
- Si el gimnasio está a la altura: muy fácil, bien o muy difícil.
- Todos los fallos del camino, incluidos textos sin traducir y ventanas mal puestas.
- Quiere que se juegue «como una persona normal»: rápido, atacando seguido con muchos ataques, cambiando de Pokémon,
  curando y reviviendo.

## Calibración (manda la opinión de Mario)

### Brock (primer gimnasio): bien, fácil

| Quién | Nivel y equipo | Resultado |
|---|---|---|
| Mario, 30/11, a mano | 20: Sunkern, Geodude, Oddish, Squirtle | Gana. «La dificultad está bien (fácil) para ser el primer gimnasio». Al acabar: Sunkern 91%, Geodude 75%, Oddish 86%, Squirtle 43% (no se sabe si usó objetos) |
| Claude, 30/11 | 19: Squirtle solo, atacando tarde y con AUTO | Pierde. **No vale**: atacó demasiado lento |
| Simulador | Squirtle solo / Squirtle y 2 Bellsprout | Pierde / gasta 2,4-2,8 de las 3 vidas. No es el mismo equipo que el de Mario |

- Aspecto (Mario, 30/11): el gimnasio «está un poco feo», «parece un trozo de cueva de piedras»; quiere un rediseño y
  un combate más vistoso. Al probar, opinar también del aspecto de cada sitio.
- Diseño de salas (Mario, 30/11): no le vale que una imagen quede como una foto pegada: nada cortado, y las paredes y
  el terreno tienen que encajar con lo de al lado. Prefiere partir de las paredes del juego y añadir adornos después.
- Gimnasio (Mario, 30/11): prefiere gráficos nítidos del propio juego para suelos y adornos antes que recortes de su
  imagen; de la suya, pista, estatuas, estandarte y piedra. Suelo elegido: negro abajo y gris oscuro la plataforma.
- Equipo «normal» para Mario en este tramo: el inicial más cosas como Oddish, Geodude y Sunkern.
- No decidir la dificultad solo con el simulador (`tools/combatsim/`): suele pintar los combates más duros de lo que
  resultan jugando y no cuenta pociones, medallas, runas ni profesiones.

### Experiencia hasta Brock: Mario decide dejarla (30/11)

Calculada con `lib/core/experience.lua`: solo tareas obligatorias, nivel 16; con los 15 Geodude, casi 19; y con cinco
especies nuevas capturadas, 20 (unas 48 derrotas). Comprobado en el juego: un Pidgey da 500 y la tarea de Julie
lleva del 1 al 4. La tarea `oak_counter` está desactivada.

## Preparar la sesión

- **Un solo servidor**: antes de arrancar y después de apagar, `Get-Process pokedashpota_win64`. El `.exe` puede
  escribir `Shutting down... done!` y seguir vivo con el mapa viejo; entonces cerrarlo con `Stop-Process`.
- **Servidor**: en una pestaña de terminal, desde `bases/pokedashpota1.0`, `.\pokedashpota_win64.exe`. MySQL (XAMPP)
  tiene que estar en marcha. Está listo al salir `Server Online`; mirar que no haya errores de Lua ni
  `WARNING! Falta el texto` (el aviso `Pokedex successfully built` es normal).
- Para apagarlo **guardando**: Ctrl-C en su pestaña y esperar a `Shutting down... done!`. Cerrar la pestaña sin eso
  pierde lo no guardado. Los cambios de Lua del servidor necesitan reiniciarlo; los del cliente, reiniciar el cliente.
- **Un solo cliente**: la herramienta de abrir aplicaciones del control del PC lanza otro cliente nuevo cada vez.
  Abrirlo una sola vez y, si hay varios, dejar el conectado (`Get-NetTCPConnection -RemotePort 7172`).
- **Cliente**: `bases/pokedashpota1.0_client/pokedash_OpenGL.exe`, con esa carpeta como directorio de trabajo. Conecta
  a 127.0.0.1 y recuerda la cuenta de pruebas.
- **Permiso de control**: pedirlo con el cliente ya abierto y con la ruta completa del `.exe`; si no, no sale la
  ventana. Mario tiene que aceptarla.
- **Base de datos**: `C:\xampp\mysql\bin\mysql.exe -uroot pokedashpota`. Cambiar un personaje solo desconectado.
- **Personaje de la ruta**: `Prueba Ruta` (cuenta `claudetest1`). Para gimnasios posteriores, clonar una plantilla
  sobre `Claude Tester Dos` con `tools/clonar-personaje.ps1` (ver `tools/cuentas-prueba.md`).

## Comandos de prueba (chat del juego)

| Comando | Qué hace |
|---|---|
| `/progreso` | Tarea activa y tope de nivel |
| `/progreso tareas` | Ids de las tareas |
| `/progreso ir brock` | Vuelve a esa tarea; quita las medallas desde ese gimnasio en adelante |
| `/progreso saltar` | Completa la tarea activa **con recompensa**. Si es un gimnasio, queda ganado: volver con `ir` |
| `/progreso nivel 20` | Sube de nivel (no baja; respeta el tope de la historia) |
| `/progreso liga` | Quita la espera de la Liga |
| `/cb Oddish` | Crea el Pokémon en una Ultra Ball (admite `, boost`). Solo GOD |

`/progreso` funciona en `claudetest1` sin ser GM. Para `/cb`: con el personaje desconectado, `accounts.type=5` y
`players.group_id=3`; al terminar, los dos a `1` y comprobarlo. El Pokémon va a la Pokébar si hay hueco; si no, al PC.
Más comandos de GM en `comandos-juego.md`.

## Controles

- Chat: modo WASD. `Enter` abre el chat, escribir, `Enter` envía; `Esc` lo cierra. Con el chat cerrado las letras son
  atajos y W, A, S, D andan: comprobar que el chat se ha abierto antes de escribir. Si el control dice que la ventana
  de Claude tiene el teclado, hacer antes un clic en el juego (ese clic puede mover al personaje).
- Andar: clic en el suelo (rodea obstáculos) o flechas / WASD. El clic en el minimapa no movió al personaje una vez
  (sin confirmar).
- Pokémon: clic en su fila de la Pokébar para sacarlo o guardarlo (o `!p N`); clic derecho en la fila para el menú.
- Ataques: `F1`-`F12` (`m1`-`m12`) o clic en la barra de ataques.
- Combo automático: clic derecho en la barra de ataques > Smart Combo, montar la secuencia y pulsar **AUTO**. La
  secuencia se guarda por Pokémon. Montarlo antes del combate (sin confirmar el detalle jugando).
- `Esc` deja de atacar. `E` Pokédex, `Q` órdenes, `V` bici, `R` cuerda, `Z` caña, `B` medallas. Casillas `1`-`0`: objetos
  de la barra de abajo; con clic derecho se elige cómo se usan (en tu Pokémon, con mira...).
- NPC: clic derecho justo en su casilla; si está lejos, el personaje anda y el NPC contesta al llegar. Algunos NPC
  (Brock) se mueven: hacer captura y clic seguidos. También se les habla escribiendo (`hi`, `si`, `revancha`).
- Salir: `Ctrl+Q`. Justo después de un combate puede no dejar.
- Elegir objetivo, curar, revivir y capturar: falta apuntar aquí los pasos exactos la próxima vez que se hagan.

## Trampas conocidas

- El cliente bloquea las acciones de juego (hablar, andar) lanzadas desde un temporizador; solo valen dentro de un
  clic o una tecla.
- La ventana «misión completada» coge el teclado: `Enter` la cierra.
- La Pokébar enseña la vida guardada en la bola; si no cuadra con el panel de combate, guardar y sacar el Pokémon.
- El servidor es un `.exe` ya compilado: sus mensajes propios van en inglés y solo se traducen en el cliente.
- No hay que fiarse de una sola observación: dos «fallos» de la primera prueba no lo eran del todo (la casilla TC de
  la entrada se dejó a propósito).

## Dudas abiertas para la próxima prueba

- ¿Water Gun falla cuando el rival está en diagonal?
- ¿«Misión completada» se aparta ante la ventana de aspecto, la intro de Oak o un diálogo de NPC, y vuelve después?
- ¿Salen traducidos el título «Mochila» y «Has ganado N puntos de experiencia»?
- ¿Se anda haciendo clic en el minimapa? ¿Y volando con clic? (`airWalk` salió bloqueado en un registro del 29/11).
- ¿Cuánto bloquea la salida un combate? Observado: más de 70 s con aviso (30/11, con reinicios de por medio) y, en la
  prueba de Mario, unos 30 s de espera y pudo salir, sin ver el aviso.

## Diario de pruebas

### 30/11 — Ruta 1 hasta Brock (Claude)

Jugado: intro de Oak, Squirtle, Julie, un Pidgey, un intento de captura y Brock (perdido, no vale). El resto, con
atajos y cálculo. Andar casilla a casilla a base de capturas es muy lento: la ruta entera costaría horas.
Se arreglaron: título de la lista de personajes, clic derecho en NPC, textos del motor sin traducir, ventanas
superpuestas y vida de la Pokébar al subir de nivel.

### 30/11 — Brock (Mario)

Preparado por Claude: Sunkern, Geodude, Oddish y Squirtle al 20. Mario gana y da la dificultad por buena (fácil).
Después del combate no vio el aviso de salida; esperó unos 30 s y pudo salir.

### 30/11 — Sala nueva de Brock (Claude)

Jugado: entrar y salir por el arco (699, 835), andar por la sala, `hi` y `revancha` desde media sala, sacar a Sunkern;
Brock saca a Geodude. Combate sin terminar. Desde la casilla izquierda no se ve a Brock. Un clic muy lejano no movió
al personaje; dos clics más cortos sí. `Ctrl+Q` no dejó salir en dos ocasiones (una sin combate en esa sesión) y sí
unos 40-45 s después.

### 30/11 — Gimnasio de Brock agrandado (Claude)

Jugado: andar por el recibidor y la pista, ver la pared de arriba y la casilla izquierda. Sin combate (equipo
debilitado). Brock está en (705, 825). Un clic a 7 casillas no movió al personaje; con W A S D y un clic más corto sí.

### 30/11 — Puesto de combate y reloj de Brock (Claude)

Jugado con el reloj puesto a 75 s para la prueba: `revancha`, ir al puesto (695, 825), cuenta atras, Brock saca a
Geodude, reloj en rojo y fin por tiempo. No se saco ningun Pokemon (el de prueba pedia nivel 70). Para probar combates
hace falta un Pokemon vivo que el nivel 20 pueda usar; los cuatro de Prueba Ruta estaban debilitados.

### 30/11 — Gimnasio estrecho, pista A (Claude)

Puesto del retador: (694, 825). Brock: (703, 825). `revancha` estando ya en el puesto: cuenta atras, «Tienes 6 minutos»,
Brock saca a Geodude y, con el equipo debilitado, pierdes al momento. Desde el puesto Brock se ve cerca del borde
derecho y el panel Batalla tapa parte de lo que dice.

**1/12, Misty nueva montada (versión piscina).** Probado con el equipo debilitado: puesto, escena VS, inicio y derrota inmediata; victoria solo con `/progreso escena win misty`. Falta un combate de verdad. Mario aún no la ha visto.

**1/12, opiniones de Mario sobre Misty (montada la version final).** Vio que al ensanchar la sala el cesped de la
derecha desaparecia; prefiere la puerta en arco original («quedaba mejor»); señalo dos trozos de pared sueltos junto
a la puerta, y pidio mover una bola de cristal para centrarlas. Al probar un cambio de sala: mirar por dentro y desde
la calle, por los cuatro lados, ampliando cada union de paredes; comparar con el original lo que habia alrededor y no
quitar nada suyo (puerta, cesped, plantas) sin enseñarselo.
Aviso: en la calle junto a Misty ataco un Mankey salvaje a Prueba Ruta, sin Pokemon en pie.

Ojo (1/12): `players_online` puede salir vacia con alguien jugando. Antes de reiniciar, mirar tambien la consola del servidor (`has logged in` sin su `logged out`) y la conexion al puerto 7172 (`Get-NetTCPConnection -RemotePort 7172`).

La Pokebar cuelga de la raiz de la interfaz (no de la pantalla del juego): lo que busque 'sobre que se ha hecho clic' dentro
del juego no la ve. El 1/12 las pociones sobre la Pokebar fallaron por eso aunque la simulacion pasaba.

**1/12, Liga.** Mario: «Lorelei está ok de fuerza» (jugando, con los números reforzados del 30/11: vida 6,75, daño 2,60; Shiny Lapras 5 / 2,55). No tocarla; sirve de referencia para comparar el resto del Alto Mando.

### 25/12 — Cuenta nueva: de Oak a la medalla de Brock (Claude)

Jugado con Claude Novato (nivel 1 a 20, 1 hora): Oak, Bulbasaur, Ruta, Bosque Verde, Ciudad Plateada y Brock, con el
combo en Espacio. Informe completo en el documento del proyecto `claude/prueba-inicio-hasta-brock.md`. No se toco codigo.
Tiempos: nivel 12 a los 15 min, 16 a los 27, llegada a Plateada a los 40, tope 20 antes de llegar.
Ojo al probar: la ventanita de iconos ocultos de Windows puede quedarse invisible sobre la esquina superior derecha y
robar los clics (cartas, premio diario, mapa, ajustes, salir, minimapa). Parece un fallo del juego y no lo es: reducir
la ventana del cliente y repetir el clic antes de apuntarlo.
Entrar con otra cuenta sin marcar "Recordar contraseña" borra el inicio de sesion guardado.

### 25/12 (madrugada) — Arreglos de la prueba, experiencia, captura y ventanas (Claude)

Jugado con Claude Novata (nivel 1 a 9) y Claude Novato (nivel 20). Visto en juego: "hola", botones de los NPC, aviso de
captura con carta, captura fallida, primer duelo de cartas, combo por defecto, ventana de derrota y vuelta al centro.
Sin ver: escena de victoria con "+1 sobre", inicial en la Pokedex y ritmo real hasta el nivel 20.
Instalar cambios de golpe: cerrar cliente y servidor y abrir `instalar-y-abrir.bat` (usa `backups/instalar.zip`).
Originales de todo lo cambiado: `backups/antes-25-12.zip`. Los salvajes tranquilos solo pegan si se les ataca antes.
