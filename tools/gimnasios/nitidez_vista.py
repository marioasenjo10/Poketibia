"""Vista previa de la version nitida: suelos y adornos sencillos del juego; de Mario solo pista, estatuas y estandarte.

    python tools/gimnasios/nitidez_vista.py <carpeta de piezas nitidas> <carpeta con world/global_dash.otbm original> [mezcla]
Con "mezcla": suelos del juego y TODOS los adornos de Mario afilados.
Escribe nitido.scene para render.ps1. No toca el juego.

    python tools/gimnasios/nitidez_vista.py <piezas> <carpeta data> montar <plan.txt>
es lo que usa montar_gimnasio.ps1: escribe suelo.scene (solo el suelo, con la pista y las estatuas) y el plan.
"""
import os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..'))
import questpath as q
import gimnasio_ampliado as gym

PLAIN = (3190, 3191, 3192, 3193)
CARVED = (3154, 3155, 3157)
# adornos del juego, uno por casilla (los mas parecidos a los de la imagen; no hay cristales naranjas)
DECOR = {(696, 820): 9440, (702, 820): 9440, (693, 820): 8635, (704, 820): 8635,
         (691, 822): 17787, (691, 823): 8635, (691, 828): 17788,
         (706, 822): 7131, (706, 823): 18429, (706, 825): 2553, (706, 827): 7131}
# via de mina de lado a lado del recibidor (7122 = rail horizontal) con una vagoneta encima (7131); el rail va primero
for x in range(693, 705):
    DECOR[x, 831] = 7122
CART = {(702, 831): 7131}


def decor_at(pos):
    return [item for item in (DECOR.get(pos), CART.get(pos)) if item]


def floors():
    """El suelo del juego que le toca a cada casilla (siempre el mismo reparto)."""
    random.seed(12)
    return {pos: random.choice(CARVED) if random.random() < 0.2 else random.choice(PLAIN) for pos in gym.FLOOR}


def prepare(pieces, plan_path):
    box = gym.BOX
    out = ['size %d %d' % (box[2] - box[0] + 1, box[3] - box[1] + 1)]
    for name, x, y in (('plataforma', 691, 820), ('sombra_recibidor', 693, 831), ('golem', 694.6, 832.35), ('onix', 701.9, 832.3)):
        out.append('img %.3f %.3f %s' % (x - box[0], y - box[1], os.path.join(pieces, name + '.png')))
    out += ['t %d %d %d' % (x - box[0], y - box[1], item) for (x, y), item in floors().items()]
    open(os.path.join(HERE, 'suelo.scene'), 'w').write('\n'.join(out))

    def pixels(x, y):
        return int(round(x - gym.ORIGIN[0], 3) * 32), int(round(y - gym.ORIGIN[1], 3) * 32)
    plan = ['layer %d %d %s' % (pixels(box[0], box[1]) + (os.path.join(os.path.dirname(plan_path), 'suelo.png'),)),
            'over %d %d %s' % (pixels(*gym.BANNER) + (os.path.join(pieces, 'estandarte.png'),))]
    plan += ['cell %d %d %d' % (x - gym.ORIGIN[0], y - gym.ORIGIN[1], (x, y) in gym.blocked()) for x, y in gym.FLOOR]
    plan += ['decor %d %d %d' % (x - gym.ORIGIN[0], y - gym.ORIGIN[1], item)
             for x, y in sorted(set(DECOR) | set(CART)) for item in decor_at((x, y))]
    open(plan_path, 'w').write('\n'.join(plan))


def main():
    pieces, q.SERVER = os.path.abspath(sys.argv[1]), sys.argv[2]
    if sys.argv[3:4] == ['montar']:
        return prepare(pieces, os.path.abspath(sys.argv[4]))
    box = gym.BOX
    tiles, _ = q.read_map(box)
    stacks = gym.design({(x, y): [i for i, _ in v] for (x, y, z), v in tiles.items() if z == 7})
    mix = 'mezcla' in sys.argv[3:]
    for pos, floor in floors().items():
        stacks[pos] = [floor] + stacks[pos][1:] + ([] if mix else decor_at(pos))
    out = ['size %d %d' % (box[2] - box[0] + 1, box[3] - box[1] + 1)]

    def picture(word, name, x, y):
        out.append('%s %.3f %.3f %s' % (word, x - box[0], y - box[1], os.path.join(pieces, name + '.png')))
    picture('img', 'plataforma', 691, 820)
    picture('img', 'sombra_recibidor', 693, 831)
    if mix:
        for name, x, y in gym.PIECES[2:]:
            picture('img', name, x, y)
    else:
        picture('img', 'golem', 694.6, 832.35)
        picture('img', 'onix', 701.9, 832.3)
    picture('over', 'estandarte', *gym.BANNER)
    for (x, y), stack in sorted(stacks.items(), key=lambda a: (a[0][1], a[0][0])):
        if box[0] <= x <= box[2] + 1 and box[1] <= y <= box[3] + 1:
            out.append('t %d %d %s' % (x - box[0], y - box[1], ' '.join(map(str, stack))))
    # 'puestos-a': los de la opcion A (columnas 694 y 703)
    mine, theirs = 694, 703
    for x, y, look, d, name in ((theirs, 825, 2593, 3, 'Brock'), (mine, 825, 2713, 1, 'Tu'),
                                (mine + 2, 825, 977, 1, 'Geodude'), (theirs - 2, 825, 998, 3, 'Onix')):
        out.append('c %d %d %d %d %s' % (x - box[0], y - box[1], look, d, name))
    open(os.path.join(HERE, 'nitido.scene'), 'w').write('\n'.join(out))


if __name__ == '__main__':
    main()
