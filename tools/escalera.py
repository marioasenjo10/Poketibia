"""Pone una escalera de mano (5543, se sube con clic) en una casilla, encima de lo que haya.

    python tools/escalera.py <x> <y> <z>             # solo comprueba
    python tools/escalera.py <x> <y> <z> --apply     # deja copia .bak-<fecha>; el servidor lo carga al arrancar
Despues: python tools/stairs.py (marca de subida en el minimapa; el cliente la carga al arrancar).
Solo vale si la casilla no tiene datos propios (atributos o marcas distintas de zona protegida).
"""
import os, shutil, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, 'gimnasios'))
import questpath as q
import mapa_gimnasio as om

LADDER = 5543


def stacks(box):
    return {k: [i for i, _ in v] for k, v in q.read_map(box)[0].items()}


def main():
    pos = tuple(int(a) for a in sys.argv[1:4])
    box = (pos[0] - 8, pos[1] - 8, pos[0] + 8, pos[1] + 8)
    original = stacks(box)
    items = original[pos]
    assert LADDER not in items, 'ya hay una escalera'
    wanted = items + [LADDER]
    data = open(om.MAP, 'rb').read()
    start, end = om.scan(data, {pos})[pos]
    flags = [f for f in om.FLAGS if data[start:end] == om.tile_node(pos, items, f)]
    assert flags, 'la casilla lleva datos propios'
    result = data[:start] + om.tile_node(pos, wanted, flags[0]) + data[end:]
    folder = tempfile.mkdtemp()
    os.makedirs(os.path.join(folder, 'world'))
    target = os.path.join(folder, 'world', 'global_dash.otbm')
    with open(target, 'wb') as f:
        f.write(result)
    # releer: cambia esa casilla y nada mas
    server, q.SERVER = q.SERVER, folder
    check = stacks(box)
    q.SERVER = server
    expected = dict(original)
    expected[pos] = wanted
    assert check == expected, 'mal escrita'
    print(pos, items, '->', wanted)
    if '--apply' in sys.argv:
        backup = om.MAP + '.bak-' + time.strftime('%Y%m%d-%H%M%S')
        shutil.copy2(om.MAP, backup)
        shutil.copy2(target, om.MAP)
        print('guardado; copia en', os.path.basename(backup))
    elif '--copia' in sys.argv:
        shutil.copy2(target, sys.argv[sys.argv.index('--copia') + 1])
        print('copia de prueba escrita')
    else:
        print('prueba OK (no se ha modificado nada)')
    shutil.rmtree(folder)


if __name__ == '__main__':
    main()
