"""Pone en el mapa el gimnasio de Brock agrandado (gimnasio_ampliado.py + las casillas de montar_gimnasio.ps1).

    python tools/gimnasios/mapa_gimnasio.py           # solo comprueba
    python tools/gimnasios/mapa_gimnasio.py --apply   # con el servidor cerrado; deja copia .bak-<fecha>

Parte del mapa ORIGINAL (el de antes de cualquier sala nueva): si ya esta montado, restaurar antes la copia.
Solo cambia el piso 7.
Despues: python tools/gimnasios/puertas.py mapa --apply (puerta de 2 casillas; misty_sala.py ya la lleva).
"""
import os, re, shutil, struct, sys, time
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
sys.path.insert(0, HERE)
import questpath as q
import gimnasio_ampliado as gym

MAP = os.path.join(q.SERVER, 'world', 'global_dash.otbm')
START, END, ESC = 0xFE, 0xFF, 0xFD
BOX = (684, 814, 714, 840)


def scan(data, wanted):
    """(x,y,z) -> (inicio, fin) del nodo de cada casilla pedida."""
    tiles = {}
    stack, skip, area = [], -1, None
    for m in re.compile(b'[\xfd\xfe\xff]').finditer(data, 4):
        p = m.start()
        if p <= skip:
            continue
        c = data[p]
        if c == ESC:
            skip = p + 1
        elif c == START:
            kind = data[p + 1]
            node = {'start': p, 'kind': kind, 'pos': None}
            if kind in (4, 5, 14):
                raw, i = bytearray(), p + 1
                while len(raw) < (6 if kind == 4 else 3):
                    if data[i] == ESC:
                        i += 1
                    raw.append(data[i])
                    i += 1
                if kind == 4:
                    area = struct.unpack_from('<HHB', raw, 1)
                else:
                    node['pos'] = (area[0] + raw[1], area[1] + raw[2], area[2])
            stack.append(node)
        else:
            node = stack.pop()
            if node['pos'] in wanted:
                if node['kind'] == 14:
                    raise SystemExit('hay una casilla de casa en %s' % (node['pos'],))
                tiles[node['pos']] = (node['start'], p + 1)
    return tiles


def escape(raw):
    out = bytearray()
    for b in raw:
        if b in (START, END, ESC):
            out.append(ESC)
        out.append(b)
    return out


# marcas de casilla que ya habia en el mapa (atributo 3): ninguna, o zona protegida
FLAGS = (b'', bytes([3, 1, 0, 0, 0]))


def tile_node(pos, items, flags=b''):
    out = bytearray([START, 5])
    out += escape(bytes([pos[0] & 0xFF, pos[1] & 0xFF]) + flags + bytes([9]) + struct.pack('<H', items[0]))
    for item in items[1:]:
        out += bytes([START, 6]) + escape(struct.pack('<H', item)) + bytes([END])
    out.append(END)
    return bytes(out)


def new_stacks(original):
    stacks = gym.design(original)
    for line in open(os.path.join(HERE, 'gimnasio_casillas.txt')):
        x, y, kind, item = line.split()
        pos = (gym.ORIGIN[0] + int(x), gym.ORIGIN[1] + int(y))
        if kind == 'suelo':
            assert 4405 <= stacks[pos][0] <= 4421, (pos, stacks[pos])
            stacks[pos] = [int(item)] + stacks[pos][1:]
        else:
            stacks[pos] = stacks[pos] + [int(item)]
    return stacks


def check_paths(stacks):
    """Desde la calle se tiene que llegar a las dos casillas de los entrenadores."""
    blocked = gym.blocked()
    floor = {p for p in gym.FLOOR if p not in blocked} | {(gym.DOOR_X, 835), (gym.DOOR_X, 836)}
    seen, todo = {(gym.DOOR_X, 836)}, deque([(gym.DOOR_X, 836)])
    while todo:
        x, y = todo.popleft()
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                n = (x + dx, y + dy)
                if n in floor and n not in seen:
                    seen.add(n)
                    todo.append(n)
    for target in ((694, 825), (703, 825)):
        assert target in seen, 'no se llega a %s' % (target,)
    print('pisables: %d, sin acceso: %s' % (len(floor) - 1, sorted(floor - seen)))


def main():
    tiles, _ = q.read_map(BOX)
    original = {(x, y): [i for i, _ in v] for (x, y, z), v in tiles.items() if z == 7}
    if any(47100 <= i < 47600 for stack in original.values() for i in stack):
        raise SystemExit('el mapa ya tiene una sala nueva: restaurar antes la copia original')
    stacks = new_stacks(original)
    changed = {(x, y, 7): s for (x, y), s in stacks.items() if s != original.get((x, y))}
    check_paths(stacks)
    data = open(MAP, 'rb').read()
    where = scan(data, set(changed))
    missing = set(changed) - set(where)
    assert not missing, 'casillas que no existen: %s' % sorted(missing)[:5]
    # seguridad: ninguna casilla que se va a reescribir puede llevar mas datos que la lista de objetos
    flags = {}
    for pos, (start, end) in where.items():
        same = [f for f in FLAGS if data[start:end] == tile_node(pos, original[pos[:2]], f)]
        assert same, 'la casilla %s lleva algo mas' % (pos,)
        flags[pos] = same[0]
    out, last = [], 0
    for pos, (start, end) in sorted(where.items(), key=lambda a: a[1]):
        out += [data[last:start], tile_node(pos, changed[pos], flags[pos])]
        last = end
    out.append(data[last:])
    result = b''.join(out)
    print('casillas cambiadas: %d' % len(changed))
    if '--apply' not in sys.argv:
        print('prueba OK (no se ha modificado nada)')
        return
    backup = MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
    shutil.copy2(MAP, backup)
    with open(MAP, 'wb') as f:
        f.write(result)
    check, _ = q.read_map(BOX)
    wrong = [p for p, s in changed.items() if [i for i, _ in check.get(p, [])] != s]
    assert not wrong, 'mal escritas: %s' % wrong[:5]
    print('guardado y releido; copia en', os.path.basename(backup))


if __name__ == '__main__':
    main()
