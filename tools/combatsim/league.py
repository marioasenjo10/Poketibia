# Compara los ultimos gimnasios y la Liga con el mismo equipo de referencia:
#   python tools/combatsim/league.py [equipo.de.referencia separado por comas]
# "Barras" = cuantas barras de vida de tus Pokemon gasta el combate si para cada rival sacas al mejor de tu
# equipo (cociente de gym.py sumado). Sirve para comparar combates entre si: el simulador suele pintarlos mas
# duros de lo que resultan jugando, y no cuenta pociones, medallas, runas ni profesiones.
import os, re, sys
from sim import P, D, dps_player, dps_ai


def curve(level):
    return 1.0 if level <= 0 else 1.3 + 0.06 * min(level, 30) + 0.015 * max(level - 30, 0)


SHINY = 1.25  # shinyStatMultiplier
# equipo corriente de quien llega a la Liga: finales fuertes de tipos variados
TEAM = ['blastoise', 'venusaur', 'charizard', 'jolteon', 'alakazam', 'machamp']
LEADERS = ['sabrina', 'koga', 'blaine', 'giovanni', 'lorelei', 'bruno', 'agatha', 'lance', 'blue']


def stats(name, factor):
    base = P[name.lower()]
    if name.lower().startswith('shiny '):
        factor *= SHINY
    return base, factor


def roster(leader):
    text = open(os.path.join(D, 'npc', 'scripts', leader + '.lua'), encoding='latin-1').read()
    return [(n, int(l), float(h), float(d)) for n, l, h, d in
            re.findall(r'name = "([^"]+)", level = (\d+), hp = ([\d.]+), damage = ([\d.]+)', text)]


def ratio(mine, my_level, rival, level, hp, damage):
    a, fa = stats(mine, curve(my_level))
    b, fb = stats(rival, curve(level))
    deals, _ = dps_player(a, fa, b, fb, 1)
    takes = dps_ai(b, fb, a, fa, damage / 3)
    if deals <= 0:
        return 99.0
    return (b['hp'] * fb * hp / deals) / (a['hp'] * fa / takes) if takes > 0 else 0.0


def fight(team_list, my_level, team=None):
    """[(rival, barras, tu mejor pokemon)]"""
    rows = []
    for name, level, hp, damage in team_list:
        best = min((ratio(m, my_level, name, level, hp, damage), m) for m in (team or TEAM))
        rows.append((name, best[0], best[1]))
    return rows


if __name__ == '__main__':
    team = sys.argv[1].lower().split(',') if len(sys.argv) > 1 else TEAM
    print('equipo de referencia: %s' % ', '.join(team))
    for leader in LEADERS:
        team_list = roster(leader)
        # cada gimnasio, con el nivel de su ultimo Pokemon; la Liga, con el 100 que pide para entrar
        my_level = 100 if leader in ('lorelei', 'bruno', 'agatha', 'lance', 'blue') else team_list[-1][1]
        rows = fight(team_list, my_level, team)
        print('%-9s nivel %3d | barras %5.1f | %s' % (leader, my_level, sum(r[1] for r in rows),
              ', '.join('%s %.1f (%s)' % r for r in rows)))
