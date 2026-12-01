"""Gimnasio de Misty, version "la pista es la piscina": diseno, plan de graficos y mapa. Se usa desde montar_misty.ps1.

    python tools/gimnasios/misty_sala.py vista  <piezas>              escribe misty.scene (la sala entera, para verla)
    python tools/gimnasios/misty_sala.py montar <piezas> <plan.txt>   escribe suelo.scene y el plan de MontarGimnasio.cs
    python tools/gimnasios/misty_sala.py mapa [--apply]               pone la sala en el mapa (servidor cerrado)
    python tools/gimnasios/misty_sala.py retoque <mapa sin sala> [--apply | --copia <fichero>]
                                    solo el porche y la costa, en un mapa que ya tiene la sala (mapa ya los incluye)

La sala pasa de 12x13 a 16x13 (x 1086-1101, y 895-907), centrada con la entrada; el porche con el arco es el de antes.
La azotea (piso 6) se ensancha igual. La pista (12x7) y los puestos miden lo mismo que en el gimnasio de Brock.
Parte del mapa SIN esta sala: si ya esta montada, restaurar antes las copias.
"""
import os, shutil, struct, sys, time
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import questpath as q
import mapa_gimnasio as om

BOX = (1082, 890, 1110, 916)
ORIGIN = (1085, 894)                         # esquina del lienzo de 20x18 casillas
HALL = [(x, y) for x in range(1086, 1102) for y in range(895, 908)]
DOOR = [(1093, 908), (1094, 908)]            # el paso de la sala al porche
# el porche de la puerta, con su arco, como estaba (piso 7 y su trozo de azotea): se entra por (1093, 909) y
# (1094, 909), sin el poste 35003 que tapaba la segunda. Ademas cambian (1091, 908) y (1095, 908): subian hacia el cuartito interior que ya no esta y dejaban dos trozos de pared
PORCH = {(1091, 908): [406, 35000], (1092, 908): [406], (1095, 908): [406, 35003],
         (1091, 909): [4526, 892, 35001], (1092, 909): [406, 35000], (1093, 909): [406, 5771, 35007],
         (1094, 909): [406, 5771, 4772, 35009], (1095, 909): [406, 4543, 4542, 4544, 35002]}
PORCH_ROOF = {(1091, 908): [406, 1582], (1092, 908): [406], (1093, 908): [406], (1094, 908): [406],
              (1095, 908): [406, 1586], (1091, 909): [1584], (1092, 909): [406, 1582], (1093, 909): [406, 1582],
              (1094, 909): [406, 1582], (1095, 909): [406, 1588]}
FLOOR = HALL + DOOR
RING = (1087, 896, 14, 9)                    # esquina y tamano del borde de la piscina
COURT = (1088, 897, 12, 7)
SPOTS = (1089, 1098)                         # el nuestro y el de Misty, en la fila 900
SPOT_ROW = 900
GRASS, H_WALL, V_WALL, CORNER, POLE = 4526, 35000, 35001, 35002, 35003
DECK, DECK2, POOL, BALL, BUOY = 406, 9672, 493, 7711, 7575
CASILLAS = os.path.join(HERE, 'misty_casillas.txt')
FIRST_ID, LAST_ID = 47400, 47999
RAILING = (1582, 1584, 1586, 1588)
# los dos charcos de adorno de la sala vieja (objeto con tipo de liquido), tal cual estan en el mapa
SPLASHES = {(1089, 904, 7): 'fe05418809e700fe06e3070f01ffff', (1098, 905, 7): 'fe054a8909e700fe06e2070f01ffff'}


def decorations():
    """(x, y) -> objeto del juego. Todas las casillas con adorno se quedan sin paso."""
    d = {}
    for pos in ((1086, 895), (1101, 895), (1086, 907), (1101, 907)):
        d[pos] = 1515                                        # columnas
    for n, y in enumerate(range(897, 904)):
        d[1086, y] = (7713, 7714)[n % 2]                     # tumbonas
    for y, item in ((897, 7712), (898, 7716), (899, 7715), (901, 7718), (902, 7712), (903, 7715)):
        d[1101, y] = item                                    # tumbonas y sombrillas
    for x in (1089, 1094, 1099):
        d[x, 895] = 9747                                     # lamparas de la pared de arriba
    d[1091, 895] = d[1097, 895] = 4977                       # anclas
    for pos in ((1088, 897), (1099, 897), (1088, 903), (1099, 903)):
        d[pos] = BUOY
    for x, y, item in ((1087, 906, 7553), (1088, 907, 5417), (1099, 906, 7552), (1098, 907, 5681),
                       (1089, 907, 15158), (1099, 907, 15144), (1091, 906, 27721), (1095, 906, 27721)):
        d[x, y] = item
    d[1096, 902] = BALL                                      # la pelota del juego, flotando
    return d


def floors():
    """El suelo del juego que se pinta en cada casilla antes de ponerle el borde y las lineas."""
    out = {(x, y): DECK if (x + y) % 2 else DECK2 for x, y in FLOOR}
    rx, ry, rw, rh = RING
    cx, cy, cw, ch = COURT
    for x in range(rx, rx + rw):
        for y in range(ry, ry + rh):
            out[x, y] = POOL if cx <= x < cx + cw and cy <= y < cy + ch else DECK2
    for x in SPOTS:                                          # los entrenadores pisan piedra, no agua
        out[x, SPOT_ROW] = DECK
    return out


def walls():
    """Piso 7: lo que rodea la sala, y el porche."""
    s = {(x, 894): [GRASS, H_WALL] for x in range(1086, 1103)}
    s[1085, 894] = [GRASS, POLE]
    for y in range(895, 908):
        s[1085, y] = s[1102, y] = [GRASS, V_WALL]
    s[1085, 908] = [GRASS, V_WALL]
    for x in range(1086, 1102):
        if (x, 908) not in DOOR:
            s[x, 908] = [GRASS, H_WALL]
    s[1102, 908] = [GRASS, CORNER]
    s.update(PORCH)
    return s


def roof():
    """Piso 6: la azotea con su barandilla, como la que habia pero 2 casillas mas ancha por cada lado.
    Encima del porche, la de antes."""
    s = {(x, 894): [1582] for x in range(1086, 1103)}
    s[1085, 894] = [1586]
    for y in range(895, 908):
        s[1085, y] = [1584]
        for x in range(1086, 1102):
            s[x, y] = [DECK]
        s[1102, y] = [DECK, 1584]
    s[1085, 908] = [1584]
    for x in range(1086, 1102):
        s[x, 908] = [DECK, 1582]
    s[1102, 908] = [DECK, 1588]
    s.update(PORCH_ROOF)
    return s


def coast(src):
    """La costa de la derecha, 2 casillas mas alla (lo que ha crecido la sala), con sus matas y flores.
    src: piso 7 del mapa SIN la sala, (x, y) -> objetos."""
    out = {(1101, 893): src[1100, 893], (1102, 893): src[1100, 893], (1103, 893): src[1101, 893]}
    for y in range(894, 913):
        if y >= 909:                                         # por debajo del gimnasio, cesped hasta la costa
            out[1101, y] = out[1102, y] = [GRASS]
        for x in (1103, 1104, 1105):
            out[x, y] = src[x - 2, y]
    out[1101, 913] = out[1102, 913] = [GRASS]                # aqui enlaza con la costa de abajo
    out[1103, 913] = src[1101, 913]
    return out


def px(x, y, origin=BOX):
    return int((x - origin[0]) * 32), int((y - origin[1]) * 32)


def lines():
    """Las lineas de la pista, en pixeles del dibujo: igual que la de Brock."""
    left, top = px(SPOTS[0] + 1, COURT[1])
    right, bottom = px(SPOTS[1], COURT[1] + COURT[3])
    top += 14
    bottom -= 14
    middle, center = (left + right) // 2, (top + bottom) // 2
    out = ['line %d %d %d %d' % v for v in ((left, top, right, top), (left, bottom, right, bottom),
                                             (left, top, left, bottom), (right, top, right, bottom),
                                             (middle, top, middle, bottom))]
    for spot, edge in ((SPOTS[0], left), (SPOTS[1], right)):
        sx, sy = px(spot, SPOT_ROW)
        x0, y0, x1, y1 = sx - 6, sy - 6, sx + 32, sy + 32
        x0, x1 = (x0, edge) if spot == SPOTS[0] else (edge, x1)
        out += ['line %d %d %d %d' % v for v in ((x0, y0, x1, y0), (x0, y1, x1, y1), (x0, y0, x0, y1), (x1, y0, x1, y1))]
    return out + ['circle %d %d 36' % (middle, center), 'dot %d %d 6' % (middle, center)]


def scene(name, stacks, pieces, people=()):
    out = ['size %d %d' % (BOX[2] - BOX[0] + 1, BOX[3] - BOX[1] + 1),
           'img %.3f %.3f %s' % (RING[0] - BOX[0], RING[1] - BOX[1], os.path.join(pieces, 'borde.png'))]
    for (x, y), stack in sorted(stacks.items(), key=lambda a: (a[0][1], a[0][0])):
        if BOX[0] <= x <= BOX[2] + 1 and BOX[1] <= y <= BOX[3] + 1:
            out.append('t %d %d %s' % (x - BOX[0], y - BOX[1], ' '.join(map(str, stack))))
    out += lines()
    out += ['c %d %d %d %d %s' % (x - BOX[0], y - BOX[1], look, d, who) for x, y, look, d, who in people]
    open(os.path.join(HERE, name), 'w').write('\n'.join(out))


def ground_stacks():
    tiles, _ = q.read_map(BOX)
    return {(x, y): [i for i, _ in v] for (x, y, z), v in tiles.items() if z == 7}


def view(pieces):
    stacks = ground_stacks()
    stacks.update(walls())
    deco = decorations()
    for pos, floor in floors().items():
        stacks[pos] = [floor] + ([deco[pos]] if pos in deco else [])
    scene('misty.scene', stacks, pieces, ((SPOTS[1], SPOT_ROW, 2715, 3, 'Misty'), (SPOTS[0], SPOT_ROW, 2713, 1, 'Tu')))


def plan(pieces, plan_path):
    scene('suelo.scene', {pos: [floor] for pos, floor in floors().items()}, pieces)
    layer = os.path.join(os.path.dirname(plan_path), 'suelo.png')
    deco = decorations()
    out = ['layer %d %d %s' % (px(BOX[0], BOX[1], ORIGIN) + (layer,))]
    out += ['cell %d %d %d' % (x - ORIGIN[0], y - ORIGIN[1], (x, y) in deco) for x, y in FLOOR]
    out += ['decor %d %d %d' % (x - ORIGIN[0], y - ORIGIN[1], deco[x, y]) for x, y in sorted(deco)]
    open(plan_path, 'w').write('\n'.join(out))


def installed_stacks():
    """Piso 7 definitivo, con los objetos que ha creado MontarGimnasio (misty_casillas.txt)."""
    stacks = walls()
    ground, top = {}, {}
    for line in open(CASILLAS):
        x, y, kind, item = line.split()
        pos = (ORIGIN[0] + int(x), ORIGIN[1] + int(y))
        (ground if kind == 'suelo' else top).setdefault(pos, []).append(int(item))
    assert set(ground) == set(FLOOR), 'misty_casillas.txt no coincide con el diseno'
    for pos in FLOOR:
        stacks[pos] = ground[pos] + top.get(pos, [])
    return stacks


def check_paths():
    """Desde la calle se tiene que llegar a las dos casillas de los entrenadores."""
    floor = {p for p in FLOOR if p not in decorations()} | {(1092, 908), (1093, 909), (1094, 909), (1093, 910)}
    seen, todo = {(1093, 910)}, deque([(1093, 910)])
    while todo:
        x, y = todo.popleft()
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                n = (x + dx, y + dy)
                if n in floor and n not in seen:
                    seen.add(n)
                    todo.append(n)
    for x in SPOTS:
        assert (x, SPOT_ROW) in seen, 'no se llega a %s' % ((x, SPOT_ROW),)
    print('pisables: %d, sin acceso: %s' % (len(floor) - 1, sorted(floor - seen)))


def bare_node(pos, items, flags=b''):
    """Casilla sin suelo (las de la barandilla): todos los objetos van como hijos."""
    out = bytearray([om.START, 5]) + om.escape(bytes([pos[0] & 0xFF, pos[1] & 0xFF]) + flags)
    for item in items:
        out += bytes([om.START, 6]) + om.escape(struct.pack('<H', item)) + bytes([om.END])
    out.append(om.END)
    return bytes(out)


def make_node(pos, items, flags=b''):
    return (bare_node if items[0] in RAILING else om.tile_node)(pos, items, flags)


def area_node(base, tiles):
    """Zona de casillas nueva, para las que no existian en el mapa."""
    x0, y0, z = base
    out = bytearray([om.START, 4]) + om.escape(bytes([x0 & 0xFF, x0 >> 8, y0 & 0xFF, y0 >> 8, z]))
    for (x, y), items in sorted(tiles.items()):
        out += make_node((x - x0, y - y0), items)
    out.append(om.END)
    return bytes(out)


def install_map(apply):
    tiles, _ = q.read_map(BOX)
    original = {k: [i for i, _ in v] for k, v in tiles.items()}
    if any(FIRST_ID <= i <= LAST_ID for s in original.values() for i in s):
        raise SystemExit('el mapa ya tiene esta sala: restaurar antes la copia')
    wanted = {(x, y, 7): s for (x, y), s in installed_stacks().items()}
    wanted.update({(x, y, 6): s for (x, y), s in roof().items()})
    low = {k[:2]: v for k, v in original.items() if k[2] == 7}
    wanted.update({(x, y, 7): s for (x, y), s in coast(low).items()})
    check_paths()
    write_map(wanted, original, apply)


def install_touchup(source, apply, copy):
    tiles, _ = q.read_map(BOX)
    current = {k: [i for i, _ in v] for k, v in tiles.items()}
    if not any(FIRST_ID <= i <= LAST_ID for s in current.values() for i in s):
        raise SystemExit('este mapa no tiene la sala: usar "mapa"')
    low = {k[:2]: v for k, v in read_copy(q.read_map, source).items() if k[2] == 7}
    wanted = {(x, y, 7): s for (x, y), s in coast(low).items()}
    wanted.update({(x, y, 7): s for (x, y), s in PORCH.items()})
    wanted.update({(x, y, 6): s for (x, y), s in PORCH_ROOF.items()})
    write_map(wanted, current, apply, copy)


def write_map(wanted, original, apply, copy=None):
    """Cambia en el mapa las casillas de "wanted" (original: lo que hay ahora) y lo relee antes de guardar."""
    changed = {p: s for p, s in wanted.items() if s != original.get(p)}
    data = open(om.MAP, 'rb').read()
    where = om.scan(data, set(changed))
    added = {p: s for p, s in changed.items() if p not in where}
    assert all(p[2] == 6 and s for p, s in added.items()), 'faltan casillas en el piso 7: %s' % sorted(added)[:5]
    edits = []
    for pos, (start, end) in where.items():
        # seguridad: ninguna casilla que se reescribe puede llevar mas datos que la lista de objetos
        same = [f for f in om.FLAGS for node in (om.tile_node, bare_node) if data[start:end] == node(pos, original[pos], f)]
        if not same and data[start:end].hex() == SPLASHES.get(pos):
            same = [b'']                                     # se va con el suelo viejo
        assert same, 'la casilla %s lleva algo mas' % (pos,)
        edits.append((start, end, make_node(pos, changed[pos], same[0]) if changed[pos] else b''))
    if added:
        # la zona nueva va delante de la zona de la primera casilla que se cambia (hermana suya)
        first = min(start for start, _, _ in edits)
        spot = data.rfind(bytes([om.START, 4]), 0, first)
        assert spot > 0 and data[spot - 1] != om.ESC, 'no encuentro donde meter las casillas nuevas'
        base = (min(p[0] for p in added), min(p[1] for p in added), 6)
        edits.append((spot, spot, area_node(base, {p[:2]: s for p, s in added.items()})))
    out, last = [], 0
    for start, end, new in sorted(edits, key=lambda a: (a[0], a[1])):
        assert start >= last, 'cambios solapados'
        out += [data[last:start], new]
        last = end
    out.append(data[last:])
    result = b''.join(out)
    print('casillas cambiadas: %d (nuevas: %d, quitadas: %d)'
          % (len(changed), len(added), sum(1 for s in changed.values() if not s)))
    backup = om.MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
    target = om.MAP + '.prueba'
    with open(target, 'wb') as f:
        f.write(result)
    # releer el mapa entero de la zona antes de dar nada por bueno
    real_read = q.read_map
    check = read_copy(real_read, target)
    wrong = [p for p, s in changed.items() if check.get(p, []) != (s or [])]
    lost = [p for p, s in original.items() if p not in changed and check.get(p, []) != s]
    assert not wrong and not lost, 'mal escritas: %s; perdidas: %s' % (wrong[:5], lost[:5])
    if not apply:
        if copy:
            os.replace(target, copy)
            print('copia de prueba en', copy)
            return
        os.remove(target)
        print('prueba OK (no se ha modificado nada)')
        return
    shutil.copy2(om.MAP, backup)
    os.replace(target, om.MAP)
    print('guardado y releido; copia en', os.path.basename(backup))


def read_copy(read_map, path):
    """q.read_map sobre otro fichero (lee world/global_dash.otbm de q.SERVER)."""
    import tempfile
    folder = tempfile.mkdtemp()
    os.makedirs(os.path.join(folder, 'world'))
    shutil.copy2(path, os.path.join(folder, 'world', 'global_dash.otbm'))
    server, q.SERVER = q.SERVER, folder
    try:
        tiles, _ = read_map(BOX)
    finally:
        q.SERVER = server
        shutil.rmtree(folder)
    return {k: [i for i, _ in v] for k, v in tiles.items()}


if __name__ == '__main__':
    if sys.argv[1] == 'vista':
        view(os.path.abspath(sys.argv[2]))
    elif sys.argv[1] == 'montar':
        plan(os.path.abspath(sys.argv[2]), os.path.abspath(sys.argv[3]))
    elif sys.argv[1] == 'retoque':
        copy = os.path.abspath(sys.argv[sys.argv.index('--copia') + 1]) if '--copia' in sys.argv else None
        install_touchup(os.path.abspath(sys.argv[2]), '--apply' in sys.argv, copy)
    else:
        install_map('--apply' in sys.argv)
