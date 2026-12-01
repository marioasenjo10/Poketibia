# Investigacion: montones de 9.999 (1/12/2026)

Pedido por Mario. Solo se ha leido; no se ha cambiado nada.

## Conclusion

Con los programas actuales no. Es factible si se consigue el codigo fuente del servidor de PokeDash; sin el, supone
rehacer el motor (proyecto grande). Alternativa inmediata: contadores (`botin-y-estuche.md`).

## Lo visto

- En el codigo de TFS que hay en la carpeta la cantidad de un objeto es de 1 byte (`item.h`, `uint8_t count`), con tope
  `ITEM_STACK_SIZE = 100` (`game.h`, 36 usos), y se guarda en 1 byte en los datos del objeto (`ATTR_COUNT`) y al
  enviarla al cliente. 1 byte llega a 255. La columna `count` de la base de datos (smallint) ya admite 9.999.
- `pokedashpota_win64.exe`: no hay codigo fuente en la carpeta. Se ha modificado una vez (reaparicion), pero ampliar
  la cantidad cambia el tamano de un dato en muchos sitios: no es un parche viable.
- `forgottenserver-1.6/`: es TFS 1.6 para el protocolo **13.10**, no 10.98. No lee lo propio de Pokemon de los
  monstruos (evolutions, moves, dexEntry, catchChance, portraitId, fly/ride/surf, ataques magicos base...) y faltan
  unas 14 funciones claramente de Pokemon que usan los scripts (getBoost, getEvolutionList, getMoveList,
  isFlyable...). Ademas, comportamientos del motor que no se ven en los scripts y no se han medido.
- Cliente actual (0.6.3): sin codigo fuente y sin la opcion `GameCountU16`.
- `otclient/` (OTClient Redemption): **si** trae `GameCountU16`. Habria que pasarle los modulos propios del juego y
  comprobar que funciona con este protocolo.
- Busqueda en internet: en TFS hace falta pasar la cantidad a 2 bytes en servidor y cliente (foros de OTLand, sin guia
  verificada). No se ha encontrado el codigo de PokeDash PotA.

## Caminos

1. Conseguir el codigo C++ del servidor de PokeDash (preguntar a quien paso la base). Con el: cambiar el tipo de la
   cantidad, guardado, protocolo, tiendas, intercambio, mercado; y cliente con `GameCountU16`.
2. Sin el: rehacer lo de Pokemon sobre TFS 10.98 y cambiar de cliente. Grande y con riesgo.
3. Contadores para bolas y botin (sin tocar ejecutables).

Comprobado (1/12): la descarga original `pokedashpota1.0_release.zip` (12.963 archivos) **no trae el codigo C++ del
servidor ni del cliente**; el unico codigo C++ es el de las bibliotecas de Remere's. Solo quedaria pedirselo al autor.
