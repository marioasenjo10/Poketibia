"""Camino a pie desde un templo hasta el cofre de una quest, leido del mapa, con los Pokemon de alrededor.

    python tools/questpath.py <ciudad> <x> <y> <z> <fichero_walk> [carpeta_salida]

fichero_walk: "id es_suelo bloquea" por objeto (sale del Tibia.dat y el items.otb).
Escribe <salida>/path.json con el camino. No cuenta surf ni vuelo: el agua no se pisa.
"""
import collections
import heapq
import json
import os
import re
import struct
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SERVER = os.path.join(ROOT, "bases", "pokedashpota1.0", "data")
USE_UP = {1386, 3678, 5543}
USE_DOWN = {430, 1369}
ROPE = {384, 418, 8278, 8592, 13189, 14435, 14436, 15635, 19518}
LEVEL_DOOR_BASE = 1000


def read_map(box):
    data = open(os.path.join(SERVER, "world", "global_dash.otbm"), "rb").read()
    pos, n = 4, len(data)
    area = tile = None
    tiles = collections.defaultdict(list)
    towns = {}
    while pos < n:
        m = data[pos]
        pos += 1
        if m == 0xFF:
            continue
        node = bytearray()
        while data[pos] not in (0xFE, 0xFF):
            if data[pos] == 0xFD:
                pos += 1
            node.append(data[pos])
            pos += 1
        t = node[0]
        if t == 4:
            area = struct.unpack_from("<HHB", node, 1)
        elif t in (5, 14):
            tile = (area[0] + node[1], area[1] + node[2], area[2])
            if box[0] <= tile[0] <= box[2] and box[1] <= tile[1] <= box[3]:
                q = 3 + (4 if t == 14 else 0)
                while q < len(node):
                    if node[q] == 3:
                        q += 5
                    elif node[q] == 9:
                        tiles[tile].append((struct.unpack_from("<H", node, q + 1)[0], {}))
                        q += 3
                    else:
                        break
        elif t == 6 and box[0] <= tile[0] <= box[2] and box[1] <= tile[1] <= box[3]:
            item = struct.unpack_from("<H", node, 1)[0]
            q, attrs = 3, {}
            while q < len(node):
                a = node[q]
                q += 1
                if a in (4, 5):
                    attrs["aid" if a == 4 else "uid"] = struct.unpack_from("<H", node, q)[0]
                    q += 2
                elif a == 8:
                    attrs["dest"] = struct.unpack_from("<HHB", node, q)
                    q += 5
                else:
                    break
            tiles[tile].append((item, attrs))
        elif t == 13:
            tid = struct.unpack_from("<I", node, 1)[0]
            length = struct.unpack_from("<H", node, 5)[0]
            name = node[7:7 + length].decode("latin-1")
            towns[name.lower()] = struct.unpack_from("<HHB", node, 7 + length)
    return tiles, towns


def item_info():
    change, doors, names = {}, set(), {}
    tree = ET.parse(os.path.join(SERVER, "items", "items.xml"), ET.XMLParser(encoding="iso-8859-1"))
    for item in tree.getroot().iter("item"):
        first = int(item.get("id") or item.get("fromid"))
        last = int(item.get("id") or item.get("toid"))
        for i in range(first, last + 1):
            names[i] = item.get("name") or ""
        for attr in item.findall("attribute"):
            key = (attr.get("key") or "").lower()
            if key == "floorchange":
                for i in range(first, last + 1):
                    change.setdefault(i, set()).add(attr.get("value").lower())
            if key == "type" and attr.get("value").lower() == "door":
                doors.update(range(first, last + 1))
    return change, doors, names


class World:
    def __init__(self, tiles, walk_file, names_info):
        self.tiles = tiles
        self.change, self.doors, self.names = names_info
        self.flags = {int(a): (int(g), int(b)) for a, g, b in (l.split() for l in open(walk_file))}

    def blocks(self, item):
        return self.flags.get(item, (0, 0))[1] and item not in self.doors and item not in self.change

    def walkable(self, p):
        stack = self.tiles.get(p)
        if not stack or not any(self.flags.get(i, (0, 0))[0] for i, _ in stack):
            return False
        return not any(self.blocks(i) for i, _ in stack)

    def changes(self, p):
        out = set()
        for i, _ in self.tiles.get(p, ()):
            out |= self.change.get(i, set())
        return out

    def arrive_down(self, x, y, z):
        """Donde se cae al pisar una bajada: el piso de abajo, corrido segun la escalera que haya alli."""
        z += 1
        under = self.changes((x, y, z))
        if "south" in under or "northalt" in under:
            y -= 1
        if "north" in under:
            y += 1
        if "east" in under:
            x -= 1
        if "west" in under:
            x += 1
        if "southalt" in under:
            y -= 2
        if "eastalt" in under:
            x -= 2
        return (x, y, z)

    def arrive_up(self, x, y, z, directions):
        z -= 1
        if "north" in directions:
            y -= 1
        if "south" in directions:
            y += 1
        if "east" in directions:
            x += 1
        if "west" in directions:
            x -= 1
        if "southalt" in directions:
            y += 2
        if "eastalt" in directions:
            x += 2
        return (x, y, z)

    def moves(self, p):
        """(destino, coste, tipo de paso)"""
        x, y, z = p
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            q = (x + dx, y + dy, z)
            if not self.walkable(q):
                continue
            cost = 1.0 if not (dx and dy) else 1.5
            teleport = next((a["dest"] for _, a in self.tiles[q] if "dest" in a and a["dest"][0]), None)
            change = self.changes(q)
            if teleport:
                yield tuple(teleport), cost, "teletransporte"
            elif "down" in change:
                yield self.arrive_down(*q), cost, "bajada"
            elif change & {"north", "south", "east", "west", "southalt", "eastalt"}:
                yield self.arrive_up(q[0], q[1], q[2], change), cost, "subida"
            else:
                yield q, cost, ""
        # escaleras de mano, agujeros con clic y puntos de cuerda: se usan desde al lado
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                ids = [i for i, _ in self.tiles.get((x + dx, y + dy, z), ())]
                if any(i in USE_UP for i in ids):
                    yield (x + dx, y + dy + 1, z - 1), 1.5, "escalera de mano (subir)"
                if any(i in USE_DOWN for i in ids):
                    yield (x + dx, y + dy, z + 1), 1.5, "agujero o trampilla (bajar)"
                if any(i in ROPE for i in ids):
                    yield (x + dx, y + dy + 1, z - 1), 2.0, "cuerda (subir)"


def search(world, start, goal):
    """Dijkstra hasta quedar al lado del cofre."""
    best = {start: 0.0}
    came = {}
    queue = [(0.0, start)]
    closest = (10 ** 9, start)
    while queue:
        cost, p = heapq.heappop(queue)
        if cost > best[p]:
            continue
        if p[2] == goal[2]:
            d = max(abs(p[0] - goal[0]), abs(p[1] - goal[1]))
            if d < closest[0]:
                closest = (d, p)
            if d <= 1:
                break
        for q, step, kind in world.moves(p):
            if not world.walkable(q) and kind != "teletransporte":
                continue
            new = cost + step
            if new < best.get(q, 10 ** 9):
                best[q] = new
                came[q] = (p, kind)
                heapq.heappush(queue, (new, q))
    reached = closest[0] <= 1
    node = closest[1]
    path = [(node, "")]
    while node in came:
        node, kind = came[node]
        path.append((node, kind))
    path.reverse()
    return reached, path, closest[0], best


def spawns_near(path, radius=7):
    """Pokemon y NPC cuyo punto de aparicion queda a la vista del camino (mismo piso)."""
    cells = collections.defaultdict(set)
    for (x, y, z), _ in path:
        cells[z].add((x, y))
    found, npcs = [], []
    for spawn in ET.parse(os.path.join(SERVER, "world", "map-spawn.xml")).getroot():
        cx, cy, cz = int(spawn.get("centerx")), int(spawn.get("centery")), int(spawn.get("centerz"))
        for m in spawn:
            x, y = cx + int(m.get("x")), cy + int(m.get("y"))
            near = [max(abs(x - a), abs(y - b)) for a, b in cells.get(cz, ())]
            if near and min(near) <= radius:
                (npcs if m.tag == "npc" else found).append((m.get("name"), x, y, cz, min(near)))
    return found, npcs


def main():
    town, gx, gy, gz, walk = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    out = sys.argv[6] if len(sys.argv) > 6 else "."
    box = (gx - 220, gy - 220, gx + 220, gy + 220)
    tiles, towns = read_map(box)
    world = World(tiles, walk, item_info())
    start = tuple(towns[town.lower()])
    reached, path, distance, visited = search(world, start, (gx, gy, gz))
    chest = [(i, world.names.get(i, ""), a) for i, a in tiles.get((gx, gy, gz), [])]
    print("templo", start, "cofre", (gx, gy, gz), chest)
    print("llega" if reached else "NO LLEGA a pie (lo mas cerca: %d casillas)" % distance,
          "| pasos", len(path) - 1, "| casillas alcanzables", len(visited))
    changes = [(i, path[i][0], path[i][1]) for i in range(len(path)) if path[i][1]]
    for i, p, kind in changes:
        print("  paso %d: en %s, %s -> %s" % (i, p, kind, path[i + 1][0]))
    doors = []
    for p, _ in path:
        for i, a in tiles.get(p, ()):
            if i in world.doors:
                doors.append((p, i, world.names.get(i), a.get("aid")))
    print("puertas en el camino:", doors)
    mons, npcs = spawns_near(path)
    print("pokemon a la vista del camino:", len(mons), collections.Counter(m[0] for m in mons).most_common(30))
    print("npc cerca:", sorted(set(n[0] for n in npcs)))
    json.dump({"reached": reached, "path": [list(p) for p, _ in path], "goal": [gx, gy, gz], "mons": mons},
              open(os.path.join(out, "path.json"), "w"))


if __name__ == "__main__":
    main()
