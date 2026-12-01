# Propuesta: Botín y Estuche de Poké Balls (1/12/2026)

Pedido por Mario. **Fase 1 (Botín) programada el 1/12, sin probar en el juego.** Boceto: `screenshots/propuesta-botin/boceto-botin-y-estuche.png`.

Las dos cosas usan lo mismo por debajo: el juego **guarda cantidades** en vez de montones de objetos. Así no importa el
límite de 100 por montón.

## 1. Botín (la bolsa del autoloot)

- Botón con el icono de la bolsa en la barra de abajo, con aviso de cosas nuevas.
- Con autoloot activado, lo que dan los Pokémon entra directamente ahí: ni ocupa mochila ni cae al suelo. Sin
  autoloot, se queda en el cadáver como ahora.
- Ventana: cuadrícula con cantidades, buscador, **Sacar** (cantidad) y **Sacar todo** a la mochila.
- Sin límite de objetos distintos; cantidades muy grandes (miles de millones).
- Los orbes shiny se guardan separados por el Pokémon al que sirven.
- Para usar, vender, comerciar o llevar al mercado, primero se saca a la mochila.
- Nombre: **Botín** (recomendado). Otros: «Zurrón», «Saco de botín». En portugués e inglés, «Loot».

## 2. Estuche de Poké Balls

- La mochila sigue llevando montones de hasta 100, y las bolas se lanzan igual que ahora (mismas teclas).
- El estuche guarda la **reserva**, hasta 10.000 de cada tipo.
- **Recarga automática:** al lanzar, la mochila se rellena desde la reserva.
- **Guardar** pasa bolas de la mochila a la reserva y **Sacar** al revés.
- No hay que cambiar la compra, el mercado ni el intercambio: siguen trabajando con la mochila.

## Seguridad

La cantidad se guarda con el personaje, a la vez que su mochila, para que un cierre del servidor no duplique ni
pierda objetos. Hay que probar a propósito: cerrar el servidor tras mover cosas, mochila llena, cantidades raras y
clics repetidos.

## Por fases

1. Botín: guardado, autoloot hacia la bolsa, ventana y botón.
2. Estuche: reserva, recarga al lanzar y ventana (reutiliza el guardado de la fase 1).
3. Más adelante, si se quiere: vender desde el Botín, filtros (qué se recoge), pasar al PC.

Se necesitan cambios en el servidor (Lua) y en el cliente (una ventana por cada cosa). No hace falta tocar los
ejecutables. Cada fase se enseña y se prueba antes de seguir. Textos en español, portugués e inglés.

## Por decidir

- Nombre de la bolsa.
- Al morir, ¿se conserva el Botín? Recomendado: sí.
- ¿El Estuche entra detrás del Botín o no hace falta?

## Orbes (aparte, 1/12)

Mario pidio un numero por orbe y arreglar que el autoloot creaba un objeto nuevo (perdia los datos). Ver TODO.md.

## Aviso

El icono sale de una captura de Mario; si es de otro juego, tenerlo en cuenta si el servidor se publica.
