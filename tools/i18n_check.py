"""Comprueba las traducciones (es, pt, en). Termina con error si falta algo.

    python tools/i18n_check.py

Servidor: cada i18nAdd de data/lang tiene los tres textos, con los mismos huecos (%s, %d), y cada
T(jugador, "clave") del codigo existe.
Cliente: cada tr('...') de cualquier modulo tiene texto en español y portugues, en data/locales/zz_pokedash.lua
o en es.lua / pt.lua (la clave es el ingles), con los mismos huecos. No detecta textos sin tr().
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SERVER = os.path.join(ROOT, "bases", "pokedashpota1.0", "data")
CLIENT = os.path.join(ROOT, "bases", "pokedashpota1.0_client")

LUA_STRING = r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\''


def read(path, encoding="utf-8"):
    with open(path, "rb") as f:
        data = f.read()
    try:
        return data.decode(encoding)
    except UnicodeDecodeError:
        return data.decode("cp1252")


def specs(text):
    return re.findall(r"%[sdi]", text.replace("%%", ""))


def unescape(text):
    return re.sub(r"\\(\d{1,3}|.)", lambda m: chr(int(m.group(1))) if m.group(1).isdigit()
                  else {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), text)


def lua_values(text):
    return [a or b for a, b in re.findall(LUA_STRING, text)]


def check_story(progression, translations):
    """cada mision activa y cada nombre en español de la historia tienen portugues e ingles"""
    problems = []
    translations = "\n".join(l for l in translations.split("\n") if not l.lstrip().startswith("--"))
    tasks = {}
    for call in re.split(r"\bi18nTask\(", translations)[1:]:
        call = call.split("i18nPhrase(")[0]
        ident = lua_values(call)[0]
        tables = re.findall(r"\{((?:\s*\"(?:[^\"\\\n]|\\.)*\"\s*,?)+)\}", call)
        tasks[ident] = [lua_values(t) for t in tables]
    phrases = set()
    for line in translations.split("\n"):
        if line.startswith("i18nPhrase("):
            values = lua_values(line)
            if len(values) != 3 or not all(v.strip() for v in values):
                problems.append("tasks.lua: i18nPhrase incompleta: %s" % values[:1])
            else:
                phrases.add(values[0])

    start = progression.index("progressionTasks = {")
    end = progression.index("-- ===================== Bono de las medallas")
    names = set()
    for block in re.split(r"\n\t\{\n", progression[start:end])[1:]:
        ident = re.search(r'\bid = "(\w+)"', block).group(1)
        names.update(re.findall(r'\bgiver = "([^"]+)"', block))
        names.update(re.findall(r'\{\d+, \d+, \d+, "([^"]+)"', block))
        if re.search(r"\bdisabled = true", block):
            continue
        wanted = 3 if "rewardText =" in block else 2
        found = tasks.get(ident)
        if not found or len(found) != 2 or any(len(t) != wanted or not all(v.strip() for v in t) for t in found):
            problems.append("mision %s: falta la traduccion (portugues e ingles, %d textos cada uno)" % (ident, wanted))
    for line in progression.split("\n"):
        if re.match(r'\s*\{(?:prefix|badge) = ', line):
            for field in ("medal", "leader", "city", "type", "typeName"):
                names.update(v for v in re.findall(r'\b%s = "([^"]*)"' % field, line) if v)
    # los tipos en minuscula (rock, water...) son identificadores internos, no textos
    for name in sorted(n for n in names - phrases if not n.islower()):
        problems.append("historia: falta i18nPhrase de \"%s\"" % name)
    return problems


def main():
    problems = []

    # --- servidor
    keys = {}
    lang_dir = os.path.join(SERVER, "lang")
    for name in sorted(os.listdir(lang_dir)):
        text = read(os.path.join(lang_dir, name))
        text = "\n".join(l for l in text.split("\n") if not l.lstrip().startswith("--"))
        for call in re.split(r"\bi18nAdd\(", text)[1:]:
            values = [a or b for a, b in re.findall(LUA_STRING, call)]
            if len(values) != 4:
                problems.append("%s: i18nAdd con %d textos: %s" % (name, len(values) - 1, values[:1]))
                continue
            key, es, pt, en = values
            if key in keys:
                problems.append("%s: clave repetida %s" % (name, key))
            keys[key] = (es, pt, en)
            if not (es.strip() and pt.strip() and en.strip()):
                problems.append("%s: %s tiene un idioma vacio" % (name, key))
            if not specs(es) == specs(pt) == specs(en):
                problems.append("%s: %s no tiene los mismos huecos en los tres idiomas" % (name, key))
    used = set()
    areas = {key.split(".")[0] for key in keys}
    for folder, _, files in os.walk(SERVER):
        for name in files:
            if not name.endswith(".lua") or os.path.basename(folder) == "lang":
                continue
            text = read(os.path.join(folder, name))
            for line in text.split("\n"):
                if line.lstrip().startswith("--"):
                    continue
                found = re.findall(r"""["']([a-z_]+(?:\.[a-z0-9_]+)+)["']""", line)
                # claves guardadas en tablas (runas, motivos del combo): tambien cuentan como usadas
                used.update(k for k in found if k in keys)
                if not re.search(r"\bT\(|\bi18nBroadcast\(", line):
                    continue
                for key in found:
                    if key.split(".")[0] in areas and key not in keys:
                        used.add(key)
                        problems.append("%s: usa la clave %s, que no existe" % (name, key))

    problems += check_story(read(os.path.join(SERVER, "lib", "core", "progression.lua")),
                            read(os.path.join(lang_dir, "tasks.lua")))

    # --- cliente: todos los modulos
    table = read(os.path.join(CLIENT, "data", "locales", "zz_pokedash.lua"), "cp1252")
    client = {}
    for block in re.split(r"installLocale\(", table)[1:]:
        code = re.search(r"name = '(\w\w)'", block).group(1)
        client[code] = {}
        for m in re.finditer(r"^\s*\['((?:\\.|[^'\\])*)'\]\s*=\s*'((?:\\.|[^'\\])*)',", block, re.M):
            client[code][unescape(m.group(1))] = unescape(m.group(2))
    wanted = {}
    modules = os.path.join(CLIENT, "modules")
    for module in sorted(os.listdir(modules)):
        folder = os.path.join(modules, module)
        if not os.path.isdir(folder):
            continue
        for name in os.listdir(folder):
            if not name.endswith((".lua", ".otui")):
                continue
            text = read(os.path.join(folder, name), "cp1252")
            for m in re.finditer(r"""\btr\(\s*(["'])((?:\\.|(?!\1)[^\\\n])*)\1(\s*\))?""", text):
                key = unescape(m.group(2))
                wanted.setdefault(key, module)
                # tr() aplica string.format: un texto con huecos necesita sus valores
                if m.group(3) and specs(key):
                    problems.append("cliente %s: tr('%s') sin los valores de sus huecos" % (module, m.group(2)))
            # textos que se traducen a traves de una tabla (iniciales y tipos de la intro)
            if name == "intro.lua":
                for block in re.findall(r"local (?:TYPE_LABELS|STARTER_TEXTS) = \{(.*?)\}", text, re.S):
                    for m in re.finditer(r"=\s*'((?:[^'\\]|\\.)*)'", block):
                        wanted.setdefault(unescape(m.group(1)), module)
    for code in ("es", "pt"):
        base = {}
        for m in re.finditer(r"""\[(["'])((?:\\.|(?!\1)[^\\\n])*)\1\]\s*=\s*(["'])((?:\\.|(?!\3)[^\\\n])*)\3""",
                             read(os.path.join(CLIENT, "data", "locales", code + ".lua"), "cp1252")):
            base[unescape(m.group(2))] = unescape(m.group(4))
        for key, module in sorted(wanted.items()):
            value = client.get(code, {}).get(key, base.get(key))
            if value is None:
                problems.append("cliente %s (%s): falta \"%s\"" % (code, module, key))
            elif specs(key) != specs(value):
                problems.append("cliente %s: huecos distintos en \"%s\"" % (code, key))
            elif key in client.get(code, {}) and re.search(r"%(?![sdi])", value.replace("%%", "")):
                problems.append("cliente %s: un %% suelto (escribir %%%%) en \"%s\"" % (code, key))

    print("servidor: %d claves, %d usadas | cliente: %d textos con tr()" % (len(keys), len(used), len(wanted)))
    unused = sorted(set(keys) - used)
    if unused:
        print("sin usar en el codigo (revisar):", ", ".join(unused))
    for p in problems:
        print("FALTA/ERROR:", p)
    print("problemas:", len(problems))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
