# Un objeto distinto por cada orbe de evolucion shiny (un numero por Pokemon destino).
#   python tools/orbids.py            -> comprueba el reparto y escribe tools/pokeassets/orb_ids.txt
#   python tools/orbids.py --apply    -> ademas pone en items.xml el nombre "orbe de Shiny X" de cada uno
# Cada shiny conserva su numero antiguo (46008+, tabla shinyEvoItems); los que no tenian usan SHINY_ORB_EXTRA.
# Los dibujos se ponen con tools/pokeassets/OrbIds.ps1: el orbe de la rareza de cada destino (46001-46007).
# Si aparece un shiny destino nuevo: anadirlo a SHINY_ORB_EXTRA y volver a pasar los dos pasos.
import os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, '..', 'bases', 'pokedashpota1.0', 'data')
KEYS = ['mythic', 'legendary', 'ultra', 'super', 't1', 't2', 'bronze']      # 46001..46007, como SHINY_ORB_IDS
DESCRIPTION = 'Lo suelta a veces un %s salvaje. Usalo con tu Pokemon fuera para evolucionarlo a %s.'

lua = open(os.path.join(DATA, 'lib', 'core', 'shinyevolution.lua'), encoding='latin-1').read()
ids = {}
for item, target in re.findall(r'\[(46\d{3})\] = \{target = "([^"]+)"', lua):
    if int(item) > 46007:
        ids[target] = int(item)
extra = re.search(r'SHINY_ORB_EXTRA = \{(.*?)\n\}', lua, re.S)
for item, target in re.findall(r'\[(46\d{3})\] = "([^"]+)"', extra.group(1) if extra else ''):
    assert target not in ids, target
    ids[target] = int(item)

rows = subprocess.check_output([sys.executable, '-I', os.path.join(HERE, 'shinyorbs.py'), '--keys']).decode().split('\n')
targets = [r.strip().split('|') for r in rows if r.strip()]
missing = [t for t, _ in targets if t not in ids]
if missing:
    first = max(ids.values()) + 1
    first = max(first, 46225)
    print('Sin numero. Anadir a SHINY_ORB_EXTRA en shinyevolution.lua:')
    for n, target in enumerate(sorted(missing)):
        print('\t[%d] = "%s",' % (first + n, target))
    sys.exit(1)
assert len(set(ids[t] for t, _ in targets)) == len(targets), 'hay numeros repetidos'

plan = sorted((ids[t], KEYS.index(key) + 46001, t) for t, key in targets)
with open(os.path.join(HERE, 'pokeassets', 'orb_ids.txt'), 'w', newline='\n') as f:
    f.write(''.join('%d %d %s\n' % p for p in plan))
print('orbes: %d (del %d al %d)' % (len(plan), plan[0][0], plan[-1][0]))

path = os.path.join(DATA, 'items', 'items.xml')
text = open(path, 'rb').read().decode('latin-1')
nl = '\r\n' if '\r\n' in text else '\n'
changed = added = 0
for item, _, target in plan:
    block = ('<item id="%d" article="an" name="orbe de %s">' % (item, target) + nl +
             '\t\t<attribute key="description" value="%s" />' % (DESCRIPTION % (target, target)) + nl + '\t</item>')
    found = re.search(r'<item id="%d"[^>]*?(?:/>|>.*?</item>)' % item, text, re.S)
    if found:
        changed += found.group(0) != block
        text = text[:found.start()] + block + text[found.end():]
    else:
        # los nuevos, detras del anterior
        previous = re.search(r'<item id="%d"[^>]*?(?:/>|>.*?</item>)' % (item - 1), text, re.S)
        text = text[:previous.end()] + nl + '\t' + block + text[previous.end():]
        added += 1
print('items.xml: %d nombres cambiados, %d anadidos' % (changed, added))
if '--apply' in sys.argv:
    open(path, 'wb').write(text.encode('latin-1'))
    print('items.xml guardado')
