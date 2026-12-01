"""El gimnasio de Brock de siempre, agrandado para que quepa la pista de 14x7 (idea de Mario).

    python tools/gimnasios/gimnasio_ampliado.py <carpeta con las piezas de preparar_adornos> <carpeta_con_world/global_dash.otbm original>
Escribe ampliado.scene para render.ps1. La sala pasa de 12x8 a 16x11 (x 691-706, y 820-830); se queda como
las paredes y la entrada de fuera. Abajo se quita la caja de la puerta interior (queda un recibidor abierto,
con las estatuas de Golem y Onix a los lados del paso). El suelo son las baldosas de la imagen de Mario.
"""
import os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import questpath as q

BOX = (685, 816, 712, 837)
IN_X, IN_Y = range(691, 707), range(820, 831)        # interior nuevo
LEFT, RIGHT, TOP, BOTTOM = 690, 707, 819, 831
COURT = (693, 822)                                   # esquina de la pista
DOOR_X = 699
VERTICAL, HORIZONTAL, CORNER, POLE = 1049, 1050, 1053, 1051
ROCK = 919
CORNER_ROCKS = ((691, 820, 5621), (692, 820, 5620), (691, 821, 5623), (706, 820, 5621), (705, 820, 5623),
                (706, 821, 5620), (691, 830, 5623), (692, 830, 5620), (706, 830, 5621), (705, 830, 5623),
                (706, 829, 5620), (691, 829, 5621))
# adornos: (pieza, x, y de su esquina de arriba a la izquierda). Los dos primeros son los suelos
PIECES = (('suelo', 690, 820), ('antesala', 693, 831),
          ('golem', 694.6, 832.4), ('onix', 701.9, 832.35),
          # pared de arriba
          ('brasero', 696.35, 819.75), ('brasero', 701.65, 819.75), ('cristal', 692.3, 819.85), ('cristal', 704.6, 819.85),
          # laterales y recibidor
          ('mina', 706.35, 821.7), ('pico', 706.55, 824.5), ('vagoneta', 706.3, 827.0),
          ('cristales', 689.6, 821.85), ('cristales', 689.6, 827.5),
          ('pico', 693.05, 831.3), ('vagoneta', 702.9, 831.15))
# colgado de la pared de arriba. En el juego es UNA pieza de 4x2 casillas (698-701, 818-819) anclada en la de abajo
# a la derecha: asi se dibuja despues de las paredes que tiene debajo y no la tapan
BANNER = (698.0, 818.7)
# casillas que no se pisan por lo que tienen dibujado (ademas de las rocas)
BLOCKED = {(695, 832), (696, 832), (695, 833), (696, 833), (695, 834), (696, 834),         # Golem
           (702, 832), (703, 832), (702, 833), (703, 833), (702, 834), (703, 834),         # Onix
           (693, 820), (696, 820), (702, 820), (704, 820),                                 # cristales y braseros
           (706, 822), (706, 823), (706, 825), (706, 827),                                 # mina, pico y vagoneta
           (691, 822), (691, 823), (691, 828),                                             # cristales grandes
           (702, 831)}                                                                     # vagoneta de la via
FLOOR = [(x, y) for y in IN_Y for x in IN_X] + [(x, y) for y in range(831, 835) for x in range(693, 705)]
ORIGIN = (689, 818)                                  # esquina del lienzo con el que se crean las casillas


def blocked():
    return BLOCKED | {(x, y) for x, y, _ in CORNER_ROCKS}


def write_plan(pieces, path):
    """Lo que necesita montar_gimnasio.ps1 para crear las casillas."""
    def pixels(x, y):
        return int(round(x - ORIGIN[0], 3) * 32), int(round(y - ORIGIN[1], 3) * 32)
    lines = ['layer %d %d %s' % (pixels(x, y) + (os.path.join(pieces, name + '.png'),)) for name, x, y in PIECES]
    lines.append('over %d %d %s' % (pixels(*BANNER) + (os.path.join(pieces, 'estandarte.png'),)))
    lines += ['cell %d %d %d' % (x - ORIGIN[0], y - ORIGIN[1], (x, y) in blocked()) for x, y in FLOOR]
    open(path, 'w').write('\n'.join(lines))


def design(original):
    """(x, y) -> objetos del piso 7 de la sala ampliada, partiendo del mapa original."""
    random.seed(5)
    soil = range(4405, 4422)
    out = dict(original)
    for x in IN_X:
        for y in IN_Y:
            out[x, y] = [random.choice(soil)]
    for x in range(LEFT, RIGHT + 1):
        out[x, TOP] = [ROCK, POLE if x == LEFT else HORIZONTAL]
    for y in range(TOP + 1, BOTTOM):
        out[LEFT, y] = [ROCK, VERTICAL]
        out[RIGHT, y] = [random.choice(soil), VERTICAL]
    # cierre de abajo de la parte ensanchada, a los lados de la antesala
    out[LEFT, BOTTOM] = [ROCK, VERTICAL]
    for x in (691, 692, 705, 706):
        out[x, BOTTOM] = [random.choice(soil), HORIZONTAL]
    out[RIGHT, BOTTOM] = [random.choice(soil), CORNER]
    # las rocas de siempre, ahora en las esquinas para no tapar la pista
    for x, y, item in CORNER_ROCKS:
        out[x, y] = out[x, y] + [item]
    # fuera la caja de la puerta interior (y las rocas de sus lados): recibidor abierto de 12x4
    for x in range(693, 705):
        for y in range(831, 835):
            out[x, y] = [random.choice(soil)]
    for x in (695, 702, 703, 704):                  # las esquinas de la pared de la entrada donde llegaba la caja
        out[x, 835] = [HORIZONTAL if i == CORNER else i for i in out[x, 835]]
    return out


def main():
    pieces, original_dir = os.path.abspath(sys.argv[1]), sys.argv[2]
    q.SERVER = original_dir
    tiles, _ = q.read_map(BOX)
    original = {(x, y): [i for i, _ in v] for (x, y, z), v in tiles.items() if z == 7}
    new = design(original)
    out = ['size %d %d' % (BOX[2] - BOX[0] + 1, BOX[3] - BOX[1] + 1)]
    pieces_list = PIECES
    if 'sobrio' in sys.argv[3:]:
        # solo suelos, estatuas, braseros y las dos piezas de mina de la derecha
        keep = {(694.6, 832.4), (701.9, 832.35), (696.35, 819.75), (701.65, 819.75), (706.35, 821.7), (706.3, 827.0)}
        pieces_list = [p for p in PIECES if p[0] in ('suelo', 'antesala') or p[1:] in keep]
    for name, x, y in pieces_list:
        out.append('img %.3f %.3f %s' % (x - BOX[0], y - BOX[1], os.path.join(pieces, name + '.png')))
    out.append('over %.3f %.3f %s' % (BANNER[0] - BOX[0], BANNER[1] - BOX[1], os.path.join(pieces, 'estandarte.png')))
    for (x, y), stack in sorted(new.items(), key=lambda a: (a[0][1], a[0][0])):
        if BOX[0] <= x <= BOX[2] + 1 and BOX[1] <= y <= BOX[3] + 1:
            out.append('t %d %d %s' % (x - BOX[0], y - BOX[1], ' '.join(map(str, stack))))
    for x, y, look, d, name in ((705, 825, 2593, 3, 'Brock'), (692, 825, 2713, 1, 'Tu'),
                                (695, 825, 977, 1, 'Geodude'), (702, 825, 998, 3, 'Onix')):
        out.append('c %d %d %d %d %s' % (x - BOX[0], y - BOX[1], look, d, name))
    open(os.path.join(HERE, 'ampliado.scene'), 'w').write('\n'.join(out))


if __name__ == '__main__':
    main()
