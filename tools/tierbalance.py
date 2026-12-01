# Equilibrio por tier: sube a los Pokemon mas flojos que su tier y les anade los ataques que les faltan.
# Nunca quita ataques ni baja nada.
#
#   python tools/tierbalance.py            # solo ensena lo que cambiaria
#   python tools/tierbalance.py --moves-only [--apply]   # solo ataques, sin tocar estadisticas
#   python tools/tierbalance.py --rarity [--apply]       # minimo de ataques de Super Rare, Ultra Rare,
#                                                        # Legendary y Mythic (shiny y mega)
#   python tools/tierbalance.py --area [--apply]         # ataques de area: 3 en T1; 2 en T2 y las rarezas
#   python tools/tierbalance.py --apply    # escribe los XML y deja la lista en tools/tierbalance-report.txt
#
# Reglas:
# * Fuerza de una ficha = media de (vida, golpe y ataque especial a medias, defensa especial y defensa), cada una
#   comparada con la mediana de su tier. Por debajo de MIN_STRENGTH se suben las estadisticas que estan por
#   debajo de su mediana, solo lo necesario (cada Pokemon conserva su estilo). La vida de referencia de un tier
#   nunca es menor que la del tier inferior.
# * Cada tier tiene un minimo de ataques (MIN_MOVES); del T1 al T4 ademas al menos un ataque de area.
#   Los nuevos salen de los que ya usan otros Pokemon de sus tipos, copiando sus mismos tiempos.
# * El shiny sube en la misma proporcion y recibe los mismos ataques.
# * La fuerza de los salvajes (wildPowerLevels) no se toca aqui.
import collections, csv, math, os, re, statistics, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'bases', 'pokedashpota1.0', 'data')
TIERS = ['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7']
MIN_STRENGTH = 0.90
TOLERANCE = 0.015  # no se retoca a quien ya esta practicamente en el minimo
MIN_MOVES = {'T1': 7, 'T2': 6, 'T3': 5, 'T4': 5, 'T5': 4, 'T6': 3, 'T7': 3}
NEEDS_AREA = {'T1', 'T2', 'T3', 'T4'}
AREA = {'ultimate', 'frontarea', 'frontlinear', 'areawaves'}
# en los tiers bajos no se anaden los ataques mas potentes
LOW_TIER_BANNED = {'ultimate', 'frontlinear', 'frontarea', 'singletargetstrong'}
# rarezas de la tabla (casi todo shiny): solo ataques
RARITY_MIN_MOVES = {'super rare': 8, 'ultra rare': 9, 'legendary': 10, 'mythic': 10}
# T2 y mas fuertes: minimo de ataques que golpean una zona (tambien la de alrededor del objetivo)
AREA_MIN = 2
AREA_MIN_T1 = 3  # los T1 y sus shiny
AREA_TIERS = ['t2', 't1', 'super rare', 'ultra rare', 'legendary', 'mythic']
ANY_AREA = AREA | {'areatarget'}
# flojos a proposito: no se tocan
EXCLUDED = {'magikarp', 'ditto'}
MAX_MOVES = 12


def read(path):
    return open(os.path.join(ROOT, path), 'rb').read().decode('latin-1')


files = {n.lower(): f for n, f in re.findall(r'name="([^"]+)" file="([^"]+)"', read('monster/monsters.xml'))}
tiers = {r['name'].lower(): r['tier'] for r in csv.DictReader(open(os.path.join(ROOT, 'pokemon-tiers-review.csv'), encoding='utf-8-sig'))}
spawned = {n.lower() for n in re.findall(r'<monster name="([^"]+)"', read('world/map-spawn.xml'))}

# etiqueta y atributo de cada estadistica
STATS = {
    'vida': [r'(<health now=")(\d+)(")', r'(<health now="\d+" max=")(\d+)(")'],
    'golpe': [r'(<attack name="melee"[^>]*?min="-)(\d+)(")', r'(<attack name="melee"[^>]*?max="-)(\d+)(")'],
    'ataque': [r'(<flag moveMagicAttackBase=")(\d+)(")'],
    'def_esp': [r'(<flag moveMagicDefenseBase=")(\d+)(")'],
    'defensa': [r'(<defenses [^>]*?defense=")(\d+)(")'],
}


def strip_comments(text):
    return re.sub(r'<!--.*?-->', '', text, flags=re.S)


def load(name):
    text = read('monster/' + files[name])
    clean = strip_comments(text)
    stats = {}
    for key, patterns in STATS.items():
        found = re.search(patterns[-1], clean)
        stats[key] = int(found.group(2)) if found else 0
    race = re.search(r'<monster [^>]*?race="([^"]*)"', clean)
    race2 = re.search(r'<monster [^>]*?race2="([^"]*)"', clean)
    block = re.search(r'<moves>(.*?)</moves>', clean, re.S)
    moves = re.findall(r'<move name="([^"]+)"', block.group(1)) if block else []
    return {'text': text, 'stats': stats, 'moves': [m.lower() for m in moves],
            'types': [t for t in (race and race.group(1), race2 and race2.group(1)) if t and t != 'none']}


data = {n: load(n) for n in files if os.path.exists(os.path.join(ROOT, 'monster', files[n]))}
members = {t: [n for n in data if tiers.get(n) == t and not n.startswith('shiny ')] for t in TIERS}
reference = {t: [n for n in members[t] if n in spawned] or members[t] for t in TIERS}

# ---- catalogo de ataques que existen y hacen dano
spells = strip_comments(read('spells/spells.xml'))
catalog = {}
for attributes in re.findall(r'<instant ([^>]*)>', spells):
    name = re.search(r'\bname="([^"]+)"', attributes)
    script = re.search(r'script="(moves/([^/"]+)/[^"]+)"', attributes)
    if not name or not script or name.group(1).lower().startswith('passive'):
        continue
    path = 'spells/scripts/' + script.group(1)
    if not os.path.exists(os.path.join(ROOT, path)):
        continue
    source = read(path)
    category = re.search(r'damageMultiplierMoves\.(\w+)', source)
    if not category or re.search(r'COMBAT_HEALING|CONDITION_REGENERATION', source):
        continue
    catalog[name.group(1).lower()] = {'element': script.group(2), 'category': category.group(1)}

# como usan cada ataque los Pokemon que ya lo tienen: la linea mas repetida de <move> y la de <attack>
usage = collections.defaultdict(lambda: (collections.Counter(), collections.Counter()))
users = collections.defaultdict(set)
for name, info in data.items():
    clean = strip_comments(info['text'])
    for tag, index, block_name in (('move', 0, 'moves'), ('attack', 1, 'attacks')):
        block = re.search(r'<%s>(.*?)</%s>' % (block_name, block_name), clean, re.S)
        if not block:
            continue
        for line in re.findall(r'<%s name="[^"]+"[^>]*/>' % tag, block.group(1)):
            move = re.search(r'name="([^"]+)"', line).group(1).lower()
            if move in catalog:
                usage[move][index][line] += 1
                if index == 0 and not name.startswith('shiny '):
                    users[move].add(name)

# ---- referencias por tier
medians = {t: {k: statistics.median([data[n]['stats'][k] for n in reference[t]]) for k in STATS} for t in TIERS}
for upper, lower in zip(reversed(TIERS[:-1]), reversed(TIERS[1:])):
    medians[upper]['vida'] = max(medians[upper]['vida'], medians[lower]['vida'])


def strength(stats, tier):
    m = medians[tier]
    ratio = lambda k: stats[k] / m[k] if m[k] else 1
    return (ratio('vida') + (ratio('golpe') + ratio('ataque')) / 2 + ratio('def_esp') + ratio('defensa')) / 4


def boosted_stats(stats, tier):
    """sube hacia la mediana solo lo que esta por debajo, lo justo para llegar a MIN_STRENGTH"""
    if strength(stats, tier) >= MIN_STRENGTH - TOLERANCE:
        return dict(stats)
    m = medians[tier]

    def mix(k):
        return {key: (value + (m[key] - value) * k if value and value < m[key] else value) for key, value in stats.items()}
    low, high = 0.0, 1.0
    if strength(mix(1.0), tier) > MIN_STRENGTH:
        for _ in range(40):
            middle = (low + high) / 2
            low, high = (middle, high) if strength(mix(middle), tier) < MIN_STRENGTH else (low, middle)
    result = mix(high)
    # hacia arriba (de 5 en 5 salvo la vida): ninguna estadistica puede bajar
    return {k: max(stats[k], int(math.ceil(v / 5.0 - 1e-6) * 5) if k != 'vida' else int(math.ceil(v - 1e-6)))
            if v != stats[k] else stats[k] for k, v in result.items()}


def pick_moves(name, tier):
    info = data[name]
    have = list(info['moves'])
    added = []

    def candidates(area_only):
        found = []
        order = info['types'] + (['normal'] if 'normal' not in info['types'] else [])
        for position, element in enumerate(order):
            for move, entry in catalog.items():
                if entry['element'] != element or move in have or move in added or len(users[move]) < 3 or not usage[move][1]:
                    continue
                if area_only and entry['category'] not in AREA:
                    continue
                if tier not in NEEDS_AREA and entry['category'] in LOW_TIER_BANNED:
                    continue
                same_tier = sum(1 for u in users[move] if tiers.get(u) == tier)
                near = sum(1 for u in users[move] if tiers.get(u) in TIERS and abs(TIERS.index(tiers[u]) - TIERS.index(tier)) == 1)
                found.append((position, -(same_tier * 3 + near), -len(users[move]), move))
        return [c[-1] for c in sorted(found)]

    if tier in NEEDS_AREA and not any(catalog.get(m, {}).get('category') in AREA for m in have):
        options = candidates(True)
        if options:
            added.append(options[0])
    while len(have) + len(added) < MIN_MOVES[tier]:
        options = candidates(False)
        if not options:
            break
        # sin acumular ataques de area: el hueco se rellena primero con los normales
        plain = [m for m in options if catalog[m]['category'] not in AREA]
        added.append((plain or options)[0])
    return added[:max(0, MAX_MOVES - len(have))]


def pick_rarity_moves(name, rarity):
    """primero lo que tiene su forma normal y le falta; despues, lo mas usado de sus tipos y alguno normal"""
    info = data[name]
    have = list(info['moves'])
    need = RARITY_MIN_MOVES[rarity] - len(have)
    added = []
    if need <= 0:
        return added
    base = data.get(re.sub(r'^shiny ', '', name))
    if base and name.startswith('shiny '):
        added += [m for m in base['moves'] if m not in have and m in usage and usage[m][1]][:need]
    own = [t for t in info['types'] if t != 'normal']

    def pool(element, minimum_users):
        found = [m for m, e in catalog.items() if e['element'] == element and m not in have and m not in added
                 and usage[m][1] and len(users[m]) >= minimum_users]
        return sorted(found, key=lambda m: (-len(users[m]), m))
    # por turnos entre sus tipos (para que no sean todos del primero); los normales despues, y por ultimo
    # los menos usados de sus tipos
    for elements, minimum_users in ((own or ['normal'], 3), (['normal'], 3), (own or ['normal'], 1), (['normal'], 1)):
        queues = [pool(element, minimum_users) for element in elements]
        while len(added) < need and any(queues):
            for queue in queues:
                while queue and queue[0] in added:
                    queue.pop(0)
                if queue and len(added) < need:
                    added.append(queue.pop(0))
    return added


def area_targets():
    """los de esos tiers y el shiny de los T1 y T2 (su fila de la tabla puede decir otra cosa)"""
    names = {n for n in data if tiers.get(n, '').lower() in AREA_TIERS and n not in EXCLUDED}
    names |= {'shiny ' + n for n in names if tiers.get(n) in ('T1', 'T2') and 'shiny ' + n in data}
    return sorted(names)


def area_count(moves):
    return sum(1 for m in moves if catalog.get(m, {}).get('category') in ANY_AREA)


def area_minimum(name):
    base = re.sub(r'^shiny ', '', name)
    return AREA_MIN_T1 if 'T1' in (tiers.get(name), tiers.get(base)) else AREA_MIN


def pick_area_moves(name):
    info = data[name]
    have = list(info['moves'])
    need = min(area_minimum(name) - area_count(have), MAX_MOVES - len(have))
    added = []
    if need <= 0:
        return added
    # un shiny recibe primero los de area de su forma normal (incluidos los que se le acaban de anadir)
    base = re.sub(r'^shiny ', '', name)
    if base != name and base in data:
        wanted = data[base]['moves'] + planned.get(base, [])
        added += [m for m in wanted if m not in have and catalog.get(m, {}).get('category') in ANY_AREA][:need]
    own = [t for t in info['types'] if t != 'normal']
    for elements, minimum_users in ((own or ['normal'], 3), (['normal'], 3), (own or ['normal'], 1), (['normal'], 1)):
        queues = [sorted((m for m, e in catalog.items() if e['element'] == element and e['category'] in ANY_AREA
                          and m not in have and usage[m][1] and len(users[m]) >= minimum_users),
                         key=lambda m: (-len(users[m]), m)) for element in elements]
        while len(added) < need and any(queues):
            for queue in queues:
                while queue and queue[0] in added:
                    queue.pop(0)
                if queue and len(added) < need:
                    added.append(queue.pop(0))
    return added


planned = {}


def set_stats(text, changes):
    for key, value in changes.items():
        for pattern in STATS[key]:
            text, count = re.subn(pattern, lambda m: m.group(1) + str(value) + m.group(3), text, count=1)
            if count != 1:
                raise ValueError('no encuentro ' + key)
    return text


def add_moves(text, moves):
    newline = '\r\n' if '\r\n' in text else '\n'
    for move in moves:
        move_line = usage[move][0].most_common(1)[0][0]
        attack_line = usage[move][1].most_common(1)[0][0]
        for tag, line in (('moves', move_line), ('attacks', attack_line)):
            block = re.search(r'<%s>(.*?)</%s>' % (tag, tag), text, re.S)
            if not block:
                raise ValueError('sin bloque ' + tag)
            if re.search(r'<%s name="%s"' % (tag[:-1], re.escape(move)), strip_comments(block.group(1)), re.I):
                continue
            body = block.group(1)
            # antes de los pasivos, si los hay
            passive = re.search(r'[ \t]*<%s name="passive' % tag[:-1], body)
            if passive:
                at = block.start(1) + passive.start()
                text = text[:at] + '\t\t' + line + newline + text[at:]
            else:
                at = block.start(1) + len(body.rstrip())
                text = text[:at] + newline + '\t\t' + line + text[at:]
    return text


plan = []
if '--rarity' in sys.argv:
    for name in sorted(data):
        rarity = tiers.get(name, '').lower()
        if rarity in RARITY_MIN_MOVES:
            moves = pick_rarity_moves(name, rarity)
            if moves:
                plan.append((rarity, name, {}, moves))
if '--area' in sys.argv:
    # primero las formas normales, para que el shiny pueda copiar lo suyo
    for name in sorted(area_targets(), key=lambda n: (n.startswith('shiny '), n)):
        moves = pick_area_moves(name)
        if moves:
            planned[name] = moves
            plan.append(('area', name, {}, moves))
for tier in ([] if '--rarity' in sys.argv or '--area' in sys.argv else TIERS):
    for name in sorted(members[tier]):
        if name in EXCLUDED:
            continue
        before = data[name]['stats']
        after = dict(before) if '--moves-only' in sys.argv else boosted_stats(before, tier)
        changes = {k: after[k] for k in STATS if after[k] != before[k]}
        moves = pick_moves(name, tier)
        if changes or moves:
            plan.append((tier, name, changes, moves))

report = []
report.append('Referencia por tier (mediana): ' + ' | '.join(
    '%s vida %d golpe %d atq %d defesp %d def %d' % ((t,) + tuple(int(medians[t][k]) for k in STATS)) for t in TIERS))
if '--rarity' in sys.argv:
    members.update({r: [n for n in data if tiers.get(n, '').lower() == r] for r in RARITY_MIN_MOVES})
if '--area' in sys.argv:
    members['area'] = area_targets()
for tier in (['area'] if '--area' in sys.argv else list(RARITY_MIN_MOVES) if '--rarity' in sys.argv else TIERS):
    rows = [p for p in plan if p[0] == tier]
    report.append('')
    report.append('== %s: %d de %d cambian (%d con estadisticas, %d con ataques)' % (
        tier, len(rows), len(members[tier]), sum(1 for r in rows if r[2]), sum(1 for r in rows if r[3])))
    for _, name, changes, moves in rows:
        before = data[name]['stats']
        parts = []
        if changes:
            after = dict(before, **changes)
            parts.append('fuerza %.2f -> %.2f: ' % (strength(before, tier), strength(after, tier))
                         + ', '.join('%s %d->%d' % (k, before[k], v) for k, v in changes.items()))
        if moves:
            parts.append('ataques %d -> %d: +%s' % (len(data[name]['moves']), len(data[name]['moves']) + len(moves), ', +'.join(moves)))
        report.append('%s%s | %s' % (name, '' if name in spawned else ' (no sale en el mapa)', ' | '.join(parts)))
print('\n'.join(report))

if '--area' in sys.argv:
    left = [(n, area_count(data[n]['moves'] + planned.get(n, []))) for n in area_targets()]
    report.append('Siguen por debajo de su minimo de area: %s' % [x for x in left if x[1] < area_minimum(x[0])])
    print(report[-1])

if '--apply' in sys.argv:
    outputs = {}
    for tier, name, changes, moves in plan:
        targets = [(name, changes)]
        shiny = 'shiny ' + name
        if shiny in data and '--rarity' not in sys.argv and '--area' not in sys.argv:
            scaled = {}
            for key, value in changes.items():
                ratio = value / data[name]['stats'][key]
                if data[shiny]['stats'][key]:
                    scaled[key] = max(data[shiny]['stats'][key], int(round(data[shiny]['stats'][key] * ratio)))
            targets.append((shiny, scaled))
        for target, target_changes in targets:
            text = set_stats(data[target]['text'], target_changes)
            room = max(0, MAX_MOVES - len(data[target]['moves']))
            text = add_moves(text, [m for m in moves if m not in data[target]['moves']][:room])
            if text != data[target]['text']:
                outputs[files[target]] = text
    for path, text in outputs.items():
        open(os.path.join(ROOT, 'monster', path), 'wb').write(text.encode('latin-1'))
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tierbalance-report.txt'), 'a', encoding='utf-8').write('\n' + '\n'.join(report) + '\n')
    print('\n%d archivos escritos' % len(outputs))
