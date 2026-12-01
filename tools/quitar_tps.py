"""Quita teletransportes concretos del mapa (el objeto de la casilla; lo demas se queda).

    python tools/quitar_tps.py            # solo comprueba
    python tools/quitar_tps.py --apply    # deja copia .bak-<fecha>; el servidor lo carga al arrancar
Despues: python tools/stairs.py (esos teletransportes salian como marcas de subida en el minimapa).
"""
import os, shutil, struct, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, 'gimnasios'))
import questpath as q
import mapa_gimnasio as om

# Calle Victoria, piso 8: los seis mandaban al centro de Ciudad Azafran (Mario, 1/12)
TELEPORT = 1387
DEST = (1055, 1049, 7)
TILES = [(351, 1078, 8), (344, 1079, 8), (350, 1081, 8), (356, 1081, 8), (346, 1083, 8), (350, 1085, 8)]
BOX = (330, 1065, 372, 1098)


def children(node):
    """(inicio, fin) de cada hijo directo de un nodo del mapa."""
    out, depth, start, i = [], 0, 0, 0
    while i < len(node):
        c = node[i]
        if c == om.ESC:
            i += 2
            continue
        if c == om.START:
            depth += 1
            if depth == 2:
                start = i
        elif c == om.END:
            if depth == 2:
                out.append((start, i + 1))
            depth -= 1
        i += 1
    return out


def unescape(raw):
    out, i = bytearray(), 0
    while i < len(raw):
        if raw[i] == om.ESC:
            i += 1
        out.append(raw[i])
        i += 1
    return bytes(out)


def main():
    original = q.read_map(BOX)[0]
    data = open(om.MAP, 'rb').read()
    where = om.scan(data, set(TILES))
    assert len(where) == len(TILES), 'faltan casillas'
    expected_child = bytes([6]) + struct.pack('<H', TELEPORT) + bytes([8]) + struct.pack('<HHB', *DEST)
    edits = []
    for pos, (start, end) in where.items():
        node = data[start:end]
        found = [(a, b) for a, b in children(node) if unescape(node[a + 1:b - 1]) == expected_child]
        assert len(found) == 1, 'en %s no esta el teletransporte esperado' % (pos,)
        a, b = found[0]
        edits.append((start + a, start + b))
    out, last = [], 0
    for a, b in sorted(edits):
        out.append(data[last:a])
        last = b
    out.append(data[last:])
    folder = tempfile.mkdtemp()
    os.makedirs(os.path.join(folder, 'world'))
    target = os.path.join(folder, 'world', 'global_dash.otbm')
    with open(target, 'wb') as f:
        f.write(b''.join(out))
    # releer: de la zona solo faltan esos seis objetos
    server, q.SERVER = q.SERVER, folder
    check = q.read_map(BOX)[0]
    q.SERVER = server
    for key in set(original) | set(check):
        wanted = list(original.get(key, []))
        if key in TILES:
            wanted = [(i, a) for i, a in wanted if not (i == TELEPORT and a.get('dest') == DEST)]
        assert check.get(key, []) == wanted, 'mal escrita %s' % (key,)
    for pos in TILES:
        print(pos, [i for i, _ in original[pos]], '->', [i for i, _ in check.get(pos, [])])
    if '--apply' in sys.argv:
        backup = om.MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
        shutil.copy2(om.MAP, backup)
        shutil.copy2(target, om.MAP)
        print('guardado; copia en', os.path.basename(backup))
    else:
        print('prueba OK (no se ha modificado nada)')
    shutil.rmtree(folder)


if __name__ == '__main__':
    main()
