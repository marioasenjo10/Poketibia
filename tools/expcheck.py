# Experiencia por nivel con los valores de data/lib/core/experience.lua:
#   python tools/expcheck.py [derrotas_por_minuto]
# Imprime, para cada tier, lo que da una derrota y cuantas hacen falta para subir un nivel. Con las derrotas
# por minuto, tambien las horas de cada tramo cazando solo ese tier.
import os, re, sys

path = os.path.join(os.path.dirname(__file__), '..', 'bases', 'pokedashpota1.0', 'data', 'lib', 'core', 'experience.lua')
text = '\n'.join(l.split('--')[0] for l in open(path, encoding='utf-8').read().split('\n'))
tiers = {k: int(v) for k, v in re.findall(r'(\w+) = (\d+)', re.search(r'expByTier = \{(.*?)\}', text, re.S).group(1))}
block = re.search(r'expRateStages = \{(.*?)\n\}', text, re.S).group(1)
stages = [(None if a == 'nil' else int(a), float(b)) for a, b in re.findall(r'\{(\w+), ([\d.]+)\}', block)]
event = float(re.search(r'expEventRate = ([\d.]+)', text).group(1))


def rate(level):
    return next(m for top, m in stages if top is None or level <= top) * event


def needed(level):
    total = lambda l: 50 * (l ** 3 - 6 * l ** 2 + 17 * l - 12) / 3
    return total(level + 1) - total(level)


levels = [10, 20, 30, 40, 60, 80, 100, 125, 150]
print('derrotas para subir un nivel (entre parentesis, la experiencia por derrota)')
print('nivel   ' + ''.join('%16d' % l for l in levels))
for tier, value in tiers.items():
    print('%-10s' % tier + ''.join('%8.1f (%5d)' % (needed(l) / (value * rate(l)), value * rate(l)) for l in levels))
if len(sys.argv) > 1:
    per_minute = float(sys.argv[1])
    print('\nhoras por tramo con %.1f derrotas por minuto' % per_minute)
    for a, b in ((1, 20), (20, 40), (40, 60), (60, 80), (80, 100), (100, 125), (125, 150)):
        print('%3d-%-4d' % (a, b) + '  '.join('%s %.1f' % (t, sum(needed(l) / (v * rate(l)) for l in range(a, b)) / per_minute / 60)
                                              for t, v in tiers.items()))
