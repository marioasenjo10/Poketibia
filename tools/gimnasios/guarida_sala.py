"""Agranda las dos salas de la guarida oscura (piso 10): la misma forma escalada, con las mismas piezas.

    python tools/gimnasios/guarida_sala.py            # solo comprueba
    python tools/gimnasios/guarida_sala.py --apply    # deja copia .bak-<fecha>; el servidor lo carga al arrancar

Actualiza tambien las cajas, las entradas y los puntos de aparicion en data/lib/core/guaridas.lua.
Como estan hechas las salas (tools/mapeador/cuaderno.md): suelo 407, tierra alrededor y pared de piedra sobre un
suelo 407 en todas las casillas que rodean el suelo; la pieza depende de por que lados toca suelo.
"""
import collections
import os
import random
import re
import shutil
import struct
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
sys.path.insert(0, HERE)
import questpath as q
import mapa_gimnasio as om

SCALE = 1.35
Z = 10
MARGIN = 10                       # tierra alrededor para que no se vea el borde
FLOOR, PORTAL, EXIT_AID = 407, 1387, 47101
SPAWNS = 60
LUA = os.path.join(q.SERVER, 'lib', 'core', 'guaridas.lua')
READ = (440, 120, 700, 250)


def is_earth(stack):
    return len(stack) == 1 and 9026 <= stack[0] <= 9045


def is_wall(stack):
    return len(stack) == 2 and stack[0] == FLOOR and 5630 <= stack[1] <= 5670


def ring(floor):
    return {(x + a, y + b) for x, y in floor for a in (-1, 0, 1) for b in (-1, 0, 1)} - floor


def shape(cell, floor):
    around = [(a, b) for b in (-1, 0, 1) for a in (-1, 0, 1) if a or b]
    return sum(1 << i for i, (a, b) in enumerate(around) if (cell[0] + a, cell[1] + b) in floor)


def reach(start, floor):
    seen, todo = {start}, [start]
    while todo:
        x, y = todo.pop()
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (x + dx, y + dy)
                if p in floor and p not in seen:
                    seen.add(p)
                    todo.append(p)
    return seen


def spawn_points(floor, arrive, portal):
    spots = [(x, y) for x, y in floor
             if sum((x + a, y + b) in floor for a in (-1, 0, 1) for b in (-1, 0, 1)) - 1 >= 6
             and max(abs(x - arrive[0]), abs(y - arrive[1])) >= 9 and max(abs(x - portal[0]), abs(y - portal[1])) >= 6]
    spots.sort()
    chosen = [max(spots, key=lambda p: (p[0] - arrive[0]) ** 2 + (p[1] - arrive[1]) ** 2)]
    while len(chosen) < SPAWNS:
        chosen.append(max(spots, key=lambda p: min((p[0] - a) ** 2 + (p[1] - b) ** 2 for a, b in chosen)))
    assert len(set(chosen)) == SPAWNS
    return chosen


def tile_area(base, nodes):
    """nodo de zona nuevo para casillas que no existian"""
    return bytes([om.START, 4]) + bytes(om.escape(struct.pack('<HHB', *base))) + b''.join(nodes) + bytes([om.END])


def portal_child(node):
    """los bytes del objeto portal (con su actionid) tal cual estan en el mapa"""
    needle = bytes([om.START, 6]) + bytes(om.escape(struct.pack('<H', PORTAL)))
    at = node.index(needle)
    i = at + 2
    while node[i] != om.END:
        i += 2 if node[i] == om.ESC else 1
    return node[at:i + 1]


def main():
    lua = open(LUA, 'rb').read().decode('latin-1')
    entries = list(re.finditer(r'\{z = 10, box = \{(\d+), (\d+), (\d+), (\d+)\}, arrive = \{(\d+), (\d+)\}, spawns = \{.*?\}\}\}+', lua, re.S))
    assert len(entries) == 2, len(entries)
    tiles, _ = q.read_map(READ)
    current = {(x, y): [i for i, _ in v] for (x, y, z), v in tiles.items() if z == Z}
    attrs = {(x, y): [a for _, a in v] for (x, y, z), v in tiles.items() if z == Z}

    rooms = []
    for match in entries:
        x1, y1, x2, y2, ax, ay = map(int, match.groups())
        own = {p: s for p, s in current.items() if x1 - 3 <= p[0] <= x2 + 3 and y1 - 3 <= p[1] <= y2 + 3}
        exits = [p for p, a in attrs.items() if p in own and any(d.get('aid') == EXIT_AID for d in a)]
        assert len(exits) == 1, exits
        floor = {p for p, s in own.items() if s == [FLOOR] or p == exits[0]}
        if len(floor) > 1500:
            raise SystemExit('las salas ya estan agrandadas')
        rooms.append({'floor': floor, 'walls': {p: s for p, s in own.items() if is_wall(s)}, 'exit': exits[0]})

    # que pieza de pared va segun la forma: se aprende de las dos salas
    learned = collections.defaultdict(list)
    for room in rooms:
        for p, stack in room['walls'].items():
            learned[shape(p, room['floor'])].append(stack[1])
    earth = [s[0] for s in current.values() if is_earth(s)]
    random.seed(7)

    def piece(cell, floor):
        mask = shape(cell, floor)
        if mask not in learned:
            mask = min(learned, key=lambda other: sum((3 if i in (1, 3, 4, 6) else 1) for i in range(8) if (mask ^ other) >> i & 1))
        return random.choice(learned[mask])

    wanted, portals, old_cells = {}, {}, set()
    for room in rooms:
        old_cells |= room['floor'] | set(room['walls'])
    for room in rooms:
        floor = room['floor']
        xs, ys = [p[0] for p in floor], [p[1] for p in floor]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        nw, nh = int(round((max(xs) - min(xs) + 1) * SCALE)), int(round((max(ys) - min(ys) + 1) * SCALE))
        left, top = int(round(cx - (nw - 1) / 2)), int(round(cy - (nh - 1) / 2))
        new = set()
        for v in range(nh):
            for u in range(nw):
                source = (round(cx + (u - (nw - 1) / 2) / SCALE), round(cy + (v - (nh - 1) / 2) / SCALE))
                if source in floor:
                    new.add((left + u, top + v))
        bottom = max(p[1] for p in new)
        portal = min((p for p in new if p[1] == bottom), key=lambda p: abs(p[0] - cx))
        arrive = (portal[0], portal[1] - 2)
        assert arrive in new and reach(arrive, new) == new, 'la sala no queda unida'
        room.update(new=new, new_walls=ring(new), portal=portal, arrive=arrive,
                    box=(min(p[0] for p in new), min(p[1] for p in new), max(p[0] for p in new), bottom))
    first, second = rooms[0]['box'], rooms[1]['box']
    gap = second[0] - first[2] - 1
    assert gap >= 20, 'las salas quedan demasiado juntas: %d' % gap

    # casillas a cambiar: las salas nuevas, la tierra que falte alrededor y los restos de las antiguas
    area = set()
    for room in rooms:
        x1, y1, x2, y2 = room['box']
        area |= {(x, y) for x in range(x1 - MARGIN, x2 + MARGIN + 1) for y in range(y1 - MARGIN, y2 + MARGIN + 1)}
    floors = set().union(*(r['new'] for r in rooms))
    walls = {}
    for room in rooms:
        for p in room['new_walls']:
            walls[p] = room
    for p in sorted(area, key=lambda a: (a[1], a[0])):
        stack = current.get(p)
        if stack is not None and p not in old_cells and not is_earth(stack):
            raise SystemExit('en la zona hay algo que no es de las salas: %s %s' % (p, stack))
        if p in floors:
            target = [FLOOR]
        elif p in walls:
            target = [FLOOR, piece(p, walls[p]['new'])]
        elif stack is not None and is_earth(stack):
            continue
        else:
            target = [random.choice(earth)]
        wanted[p] = target
    for room in rooms:
        portals[room['portal']] = room['exit']
        wanted[room['portal']] = [FLOOR]

    data = open(om.MAP, 'rb').read()
    where = om.scan(data, {(x, y, Z) for x, y in set(wanted) | set(portals.values())})
    exit_nodes = {old: data[where[(old[0], old[1], Z)][0]:where[(old[0], old[1], Z)][1]] for old in portals.values()}
    flags = {}
    for (x, y, z), (start, end) in where.items():
        node = data[start:end]
        if (x, y) in exit_nodes:
            flags[(x, y)] = b''
            continue
        same = [f for f in om.FLAGS if node == om.tile_node((x, y, z), current[(x, y)], f)]
        assert same, 'la casilla %s lleva algo mas' % ((x, y),)
        flags[(x, y)] = same[0]

    def node_for(p):
        node = om.tile_node((p[0], p[1], Z), wanted[p], flags.get(p, b''))
        if p in portals:
            node = node[:-1] + portal_child(exit_nodes[portals[p]]) + node[-1:]
        return node

    edits = [(start, end, node_for((x, y))) for (x, y, z), (start, end) in where.items() if (x, y) in wanted]
    missing = collections.defaultdict(list)
    for p in sorted(wanted, key=lambda a: (a[1], a[0])):
        if (p[0], p[1], Z) not in where:
            missing[(p[0] // 256 * 256, p[1] // 256 * 256, Z)].append(node_for(p))
    if missing:
        # las zonas nuevas van justo antes de una zona que ya existe (mismo nivel del arbol)
        anchor = min(start for start, _ in where.values())
        marker = bytes([om.START, 4])
        at = data.rfind(marker, 0, anchor)
        assert at > 0
        edits.append((at, at, b''.join(tile_area(base, nodes) for base, nodes in sorted(missing.items()))))
    out, last = [], 0
    for start, end, node in sorted(edits, key=lambda e: (e[0], e[1])):
        out += [data[last:start], node]
        last = end
    out.append(data[last:])
    result = b''.join(out)

    print('salas: %s' % [(r['box'], 'suelo %d (antes %d)' % (len(r['new']), len(r['floor']))) for r in rooms])
    print('separacion %d | casillas cambiadas %d | nuevas %d' % (gap, len(edits) - bool(missing), sum(map(len, missing.values()))))

    # releer una copia antes de tocar el mapa de verdad
    import tempfile
    folder = tempfile.mkdtemp()
    os.makedirs(os.path.join(folder, 'world'))
    target = os.path.join(folder, 'world', 'global_dash.otbm')
    with open(target, 'wb') as f:
        f.write(result)
    box = (READ[0], READ[1], READ[2], READ[3])
    server, q.SERVER = q.SERVER, folder
    check, check_towns = q.read_map(box)
    q.SERVER = server
    _, towns = q.read_map(box)
    assert check_towns == towns, 'se han perdido ciudades'
    everything = set(current) | set(wanted)
    for p in everything:
        got = [i for i, _ in check.get((p[0], p[1], Z), [])]
        expected = wanted.get(p, current.get(p))
        if p in portals:
            expected = [FLOOR, PORTAL]
            assert any(a.get('aid') == EXIT_AID for _, a in check[(p[0], p[1], Z)]), 'portal sin clave %s' % (p,)
        assert got == expected, 'mal escrita %s: %s en vez de %s' % (p, got, expected)
    for key, value in tiles.items():
        if key[2] != Z:
            assert check.get(key) == value, 'cambiado otro piso %s' % (key,)
    print('copia releida: bien')

    # guaridas.lua: caja, entrada y puntos de cada sala
    text, offset = lua, 0
    for match, room in zip(entries, rooms):
        points = spawn_points(room['new'], room['arrive'], room['portal'])
        rows = [points[i:i + 6] for i in range(0, len(points), 6)]
        block = ('{z = 10, box = {%d, %d, %d, %d}, arrive = {%d, %d}, spawns = {\r\n' % (room['box'] + room['arrive'])
                 + ',\r\n'.join('\t\t\t' + ', '.join('{%d, %d}' % p for p in row) for row in rows) + '}}')
        if '\r\n' not in lua:
            block = block.replace('\r\n', '\n')
        text = text[:match.start() + offset] + block + text[match.end() + offset:]
        offset += len(block) - (match.end() - match.start())
        print('entrada %s, salida %s, %d puntos de aparicion' % (room['arrive'], room['portal'], len(points)))

    if '--apply' not in sys.argv:
        print('prueba OK (no se ha modificado nada)')
        shutil.rmtree(folder)
        return
    backup = om.MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
    shutil.copy2(om.MAP, backup)
    shutil.copy2(target, om.MAP)
    shutil.rmtree(folder)
    for attempt in range(10):
        try:
            open(LUA, 'wb').write(text.encode('latin-1'))
            break
        except OSError:
            time.sleep(2)
    else:
        raise SystemExit('el mapa esta guardado pero no se pudo escribir guaridas.lua')
    print('guardado; copia en', os.path.basename(backup))


if __name__ == '__main__':
    main()
