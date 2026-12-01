"""Puertas de Brock y Misty de 2 casillas: se quita la pieza de pared que bloqueaba la segunda.

    python tools/gimnasios/puertas.py vista <carpeta>   escenas de antes y despues (dentro y desde la calle) para render.ps1
    python tools/gimnasios/puertas.py mapa [--apply]    con el servidor cerrado; sin --apply solo comprueba
"""
import os, shutil, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import questpath as q
import mapa_gimnasio as om

# casilla -> pieza que se quita
DOORS = {'brock': ((700, 835, 7), 1051), 'misty': ((1094, 909, 7), 35003)}
# zona que se ensena: esquina y tamano en casillas
VIEWS = {'brock': (693, 830, 13, 9), 'misty': (1087, 904, 13, 9)}
MARGIN = 3


def box_of(name):
    x, y, w, h = VIEWS[name]
    return (x - MARGIN, y - MARGIN, x + w + MARGIN, y + h + MARGIN)


def stacks(tiles):
    return {k: [i for i, _ in v] for k, v in tiles.items()}


def without(items, item):
    assert items.count(item) == 1, 'la puerta no esta como se esperaba: %s' % items
    return [i for i in items if i != item]


def view(folder):
    for name, (pos, item) in DOORS.items():
        box = box_of(name)
        now = stacks(q.read_map(box)[0])
        for label in ('antes', 'despues'):
            if label == 'despues':
                now = dict(now)
                now[pos] = without(now[pos], item)
            low = {k[:2]: v for k, v in now.items() if k[2] == 7}
            # el piso de arriba se ve una casilla mas arriba y a la izquierda
            high = {(k[0] - 1, k[1] - 1): v for k, v in now.items() if k[2] == 6}
            for floor, layer in (('abajo', low), ('arriba', high)):
                out = ['size %d %d' % (box[2] - box[0] + 1, box[3] - box[1] + 1)]
                for (x, y), items in sorted(layer.items(), key=lambda a: (a[0][1], a[0][0])):
                    if box[0] <= x <= box[2] and box[1] <= y <= box[3]:
                        out.append('t %d %d %s' % (x - box[0], y - box[1], ' '.join(map(str, items))))
                open(os.path.join(HERE, '%s_%s_%s.scene' % (name, label, floor)), 'w').write('\n'.join(out))


def install(apply):
    data = open(om.MAP, 'rb').read()
    edits, wanted, originals = [], {}, {}
    for name, (pos, item) in DOORS.items():
        original = stacks(q.read_map(box_of(name))[0])
        originals[name] = original
        start, end = om.scan(data, {pos})[pos]
        flags = [f for f in om.FLAGS if data[start:end] == om.tile_node(pos, original[pos], f)]
        assert flags, 'la casilla %s lleva algo mas' % (pos,)
        wanted[name] = without(original[pos], item)
        edits.append((start, end, om.tile_node(pos, wanted[name], flags[0])))
    out, last = [], 0
    for start, end, new in sorted(edits):
        out += [data[last:start], new]
        last = end
    out.append(data[last:])
    folder = tempfile.mkdtemp()
    os.makedirs(os.path.join(folder, 'world'))
    target = os.path.join(folder, 'world', 'global_dash.otbm')
    with open(target, 'wb') as f:
        f.write(b''.join(out))
    # releer: cambia esa casilla de cada puerta y nada mas
    server, q.SERVER = q.SERVER, folder
    check = {name: stacks(q.read_map(box_of(name))[0]) for name in DOORS}
    q.SERVER = server
    for name, (pos, _) in DOORS.items():
        expected = dict(originals[name])
        expected[pos] = wanted[name]
        assert check[name] == expected, 'mal escrita la puerta de ' + name
        print(name, pos, originals[name][pos], '->', wanted[name])
    if apply:
        backup = om.MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
        shutil.copy2(om.MAP, backup)
        shutil.copy2(target, om.MAP)
        print('guardado; copia en', os.path.basename(backup))
    else:
        print('prueba OK (no se ha modificado nada)')
    shutil.rmtree(folder)


if __name__ == '__main__':
    if sys.argv[1] == 'vista':
        view(sys.argv[2])
    else:
        install('--apply' in sys.argv)
