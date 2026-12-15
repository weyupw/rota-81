"""Builds game/edirne_layout.json: the real Edirne plan, squeezed to game size.

python tools/make_edirne_layout.py [--fetch]

Streets and rivers: (c) OpenStreetMap contributors, ODbL 1.0. The old town keeps
its true proportions; districts farther out are pulled closer so the whole city
stays drivable. Heights are a gentle, representative model, not survey data.
"""
import json
import math
import struct
import sys
import urllib.parse
import urllib.request
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "work" / "edirne-osm.json"
OUT = ROOT / "game" / "edirne_layout.json"
QUERY = ('[out:json][timeout:90];(way["waterway"="river"](41.64,26.51,41.70,26.58);'
         'way["highway"~"^(primary|secondary|tertiary|pedestrian|residential|unclassified)$"]'
         '(41.648,26.528,41.693,26.572););out geom;')

ORIGIN = (41.6725, 26.5533)   # Southern Saraçlar Caddesi, where the walk begins.
CENTER = (41.6766, 26.5558)   # Old town centre between Eski Cami and Selimiye.
SCALE, CORE, OUTER = 0.45, 850.0, 0.26
DETAIL = 900.0  # Beyond this real distance only main roads are kept.
LAT_M = 110540.0
LON_M = 111320.0 * math.cos(math.radians(ORIGIN[0]))
DISTRICT = (100.0, 114.0)     # Half size of the hand-built street around the origin.
WIDTH = {"primary": 12, "secondary": 10, "tertiary": 8, "unclassified": 7, "pedestrian": 7, "residential": 6}
RIVERS = {"Tunca": 30.0, "Meriç": 62.0}

# id: latitude, longitude, local footprint (x0, x1, z0, z1) and the stop sign's local position.
LANDMARKS = {
    "selimiye": (41.67809, 26.55920, (-26, 26, -22, 64), (0, 68)),
    "eskicami": (41.67664, 26.55585, (-25, 25, -22, 29), (0, 53)),
    "ucserefeli": (41.67796, 26.55352, (-27, 27, -13, 53), (0, 67)),
    "bayezid": (41.68568, 26.54434, (-38, 37, -30, 45), (0, 74)),
    "adalet": (41.68992, 26.55660, (-7, 7, -7, 12), (0, 57)),
    "kirkpinar": (41.68951, 26.55800, (-48, 48, -27, 29), (0, 36)),
    "bedesten": (41.67650, 26.55482, (-18, 18, -41, 42), (0, 48)),
    "alipasa": (41.67557, 26.55270, (-12, 12, -47, 47), (0, 61)),
    "rustem": (41.67562, 26.55504, (-36, 36, -39, 40), (0, 55)),
    "sinagog": (41.67158, 26.55163, (-15, 15, -23, 25), (0, 50)),
    "karaagac": (41.65240, 26.52100, (-58, 58, -24, 12), (0, 46)),
}
# Bridges keep the direction of the real road: (way name, game length, arches, stop).
BRIDGES = {"tunca": ("Tunca Köprüsü", 60.0, 10, (8, -37)), "meric": ("Meriç Köprüsü", 100.0, 12, (8, -57))}


def real(lat, lon):
    return ((lon - ORIGIN[1]) * LON_M, -(lat - ORIGIN[0]) * LAT_M)


C = real(*CENTER)


def project(lat, lon):
    x, z = real(lat, lon)
    dx, dz = x - C[0], z - C[1]
    r = math.hypot(dx, dz) or 1e-9
    f = SCALE * r if r < CORE else SCALE * CORE + OUTER * (r - CORE)
    return (C[0] * SCALE + dx * f / r, C[1] * SCALE + dz * f / r)


def sub(a, b): return (a[0] - b[0], a[1] - b[1])
def add(a, b): return (a[0] + b[0], a[1] + b[1])
def mul(a, s): return (a[0] * s, a[1] * s)
def length(a): return math.hypot(a[0], a[1])
def dot(a, b): return a[0] * b[0] + a[1] * b[1]


def closest(p, a, b):
    ab = sub(b, a)
    t = max(0.0, min(1.0, dot(sub(p, a), ab) / (dot(ab, ab) or 1e-9)))
    return add(a, mul(ab, t))


def rotate(p, angle):  # Godot: local +z turns toward (sin, cos).
    s, c = math.sin(angle), math.cos(angle)
    return (p[0] * c + p[1] * s, -p[0] * s + p[1] * c)


def crossing(a, b, c, d):
    r, s = sub(b, a), sub(d, c)
    den = r[0] * s[1] - r[1] * s[0]
    if abs(den) < 1e-9:
        return None
    t = ((c[0] - a[0]) * s[1] - (c[1] - a[1]) * s[0]) / den
    u = ((c[0] - a[0]) * r[1] - (c[1] - a[1]) * r[0]) / den
    return (t, u) if 0 <= t <= 1 and 0 <= u <= 1 else None


if "--fetch" in sys.argv or not CACHE.exists():
    data = urllib.parse.urlencode({"data": QUERY}).encode()
    req = urllib.request.Request("https://overpass-api.de/api/interpreter", data, {"User-Agent": "rota81-layout"})
    CACHE.write_bytes(urllib.request.urlopen(req, timeout=120).read())
osm = json.loads(CACHE.read_text(encoding="utf-8"))["elements"]

rivers = []
for e in osm:
    t = e.get("tags", {})
    if t.get("waterway") == "river" and t.get("name") in RIVERS:
        north_arm = t["name"] == "Tunca" and min(g["lat"] for g in e["geometry"]) > 41.685 and len(e["geometry"]) < 100
        rivers.append({"name": t["name"], "width": 16.0 if north_arm else RIVERS[t["name"]], "points": [project(g["lat"], g["lon"]) for g in e["geometry"]]})
river_segments = [(r["width"], a, b) for r in rivers for a, b in zip(r["points"], r["points"][1:])]


def river_distance(p):
    return min((length(sub(p, closest(p, a, b))) - w / 2 for w, a, b in river_segments), default=1e9)


# Streets become a graph; shared OSM nodes are the junctions.
points, edges, kinds, bridgey, names = {}, set(), {}, set(), {}
for e in osm:
    t = e.get("tags", {})
    kind = t.get("highway")
    if kind not in WIDTH or "geometry" not in e:
        continue
    ids = e["nodes"]
    far = all(length(sub(real(g["lat"], g["lon"]), C)) > DETAIL for g in e["geometry"])
    if far and kind not in ("primary", "secondary") and "Köprü" not in t.get("name", ""):
        continue
    for nid, g in zip(ids, e["geometry"]):
        points[nid] = project(g["lat"], g["lon"])
    for a, b in zip(ids, ids[1:]):
        key = (min(a, b), max(a, b))
        edges.add(key)
        if t.get("bridge") in ("yes", "viaduct") or "Köprü" in t.get("name", ""):
            bridgey.add(key)
            names[key] = t.get("name", "")
        if WIDTH[kind] > WIDTH.get(kinds.get(key, "residential"), 0) or key not in kinds:
            kinds[key] = kind
    if t.get("name") in [v[0] for v in BRIDGES.values()]:
        kinds.setdefault(("bridge", t["name"]), []).extend(points[n] for n in ids)


def in_district(p, margin=0.0):
    return abs(p[0]) < DISTRICT[0] + margin and abs(p[1]) < DISTRICT[1] + margin


# Place the landmarks, face each entrance toward its nearest street, then ease overlaps apart.
street_points = [points[a] for a, b in edges if WIDTH[kinds[(a, b)]] >= 7] + [points[b] for a, b in edges if WIDTH[kinds[(a, b)]] >= 7]
# Mosques face the qibla of Edirne (bearing about 147°): the mihrab (local -z) points there,
# so the courtyard entrance opens to the north-west as at Selimiye.
QIBLA = -math.radians(147.0)
MOSQUES = {"selimiye", "eskicami", "ucserefeli", "bayezid"}
sites = {}
for key, (lat, lon, box, stop) in LANDMARKS.items():
    sites[key] = {"key": key, "home": project(lat, lon), "pos": project(lat, lon), "box": box, "stop": stop, "angle": 0.0}


def footprint_circle(s):
    x0, x1, z0, z1 = s["box"]
    z1 = max(z1, s["stop"][1] + 4)
    centre = add(s["pos"], rotate(((x0 + x1) / 2, (z0 + z1) / 2), s["angle"]))
    return centre, max(x1 - x0, z1 - z0) / 2 + 20  # Room for the forecourt, its slope and a few houses.


for step in range(400):
    for s in sites.values():
        near = min(street_points, key=lambda q: length(sub(q, s["pos"])) if length(sub(q, s["pos"])) > 25 else 1e9)
        d = sub(near, s["pos"])
        s["angle"] = QIBLA if s["key"] in MOSQUES else math.atan2(d[0], d[1])
    moved = 0.0
    items = list(sites.values())
    for i, a in enumerate(items):
        ca, ra = footprint_circle(a)
        push = mul(sub(a["home"], a["pos"]), 0.02)
        for b in items[i + 1:] + items[:i]:
            cb, rb = footprint_circle(b)
            gap = length(sub(ca, cb)) - ra - rb
            if gap < 0:
                push = add(push, mul(sub(ca, cb), -gap / (length(sub(ca, cb)) or 1) * 0.5))
        dx = abs(ca[0]) - DISTRICT[0] - ra
        dz = abs(ca[1]) - DISTRICT[1] - ra
        if dx < 0 and dz < 0:
            push = add(push, (0, -dz * math.copysign(1, ca[1]))) if dz > dx else add(push, (-dx * math.copysign(1, ca[0]), 0))
        rd = river_distance(ca) - ra - 6
        if rd < 0:
            seg = min(river_segments, key=lambda s: length(sub(ca, closest(ca, s[1], s[2]))))
            foot = closest(ca, seg[1], seg[2])
            away = sub(a["home"], closest(a["home"], seg[1], seg[2]))  # Stay on the real bank.
            push = add(push, mul(away, -rd / (length(away) or 1)))
        a["pos"] = add(a["pos"], push)
        moved = max(moved, length(push))
    if step > 50 and moved < 0.05:
        break


def rect_contains(s, p, margin):
    q = rotate(sub(p, s["pos"]), -s["angle"])
    x0, x1, z0, z1 = s["box"]
    return x0 - margin < q[0] < x1 + margin and z0 - margin < q[1] < max(z1, s["stop"][1] - 6) + margin


# Bridges: the named road's river crossing, with the deck along the road.
bridges = []
for key, (name, span, arches, stop) in BRIDGES.items():
    road = kinds[("bridge", name)]
    a, b = max(((p, q) for p in road for q in road), key=lambda pq: length(sub(pq[0], pq[1])))
    u = mul(sub(b, a), 1 / length(sub(b, a)))
    far_a, far_b = add(a, mul(u, -150)), add(b, mul(u, 150))
    best = None
    for w, c, d in river_segments:
        hit = crossing(far_a, far_b, c, d)
        if hit:
            p = add(far_a, mul(sub(far_b, far_a), hit[0]))
            if best is None or length(sub(p, a)) < length(sub(best, a)):
                best = p
    direction = sub(b, a) if b[1] > a[1] else sub(a, b)  # Local +z points south, toward Karaağaç.
    bridges.append({"id": key, "pos": best, "angle": math.atan2(direction[0], direction[1]), "length": span, "arches": arches, "stop": stop})

# Drop street pieces that run through landmarks, the hand-built district or a river without a bridge.
def blocked(p):
    if in_district(p, 6):
        return True
    return any(rect_contains(s, p, 5) for s in sites.values())


graph = {}
for a, b in edges:
    pa, pb = points[a], points[b]
    n = max(1, int(length(sub(pa, pb)) / 4))
    if any(blocked(add(pa, mul(sub(pb, pa), i / n))) for i in range(n + 1)):
        continue
    wet = [river_distance(add(pa, mul(sub(pb, pa), i / n))) < 2 for i in range(n + 1)]
    if any(wet) and (a, b) not in bridgey:
        continue
    graph.setdefault(a, set()).add(b)
    graph.setdefault(b, set()).add(a)

def dry(p, q):
    return not any(crossing(p, q, c, d) for w, c, d in river_segments) and river_distance(p) > 0


def attach(p, candidates, name):
    """Joins a point to its nearest street node, preferring one on the same river bank."""
    near = min(candidates, key=lambda m: length(sub(points[m], p)) + (0 if dry(p, points[m]) else 400))
    points[name] = p
    graph.setdefault(name, set()).add(near)
    graph[near].add(name)
    return near


# The hand-built street joins the surrounding streets at six points and links them inside.
district_ports = [(0, -DISTRICT[1] + 12), (0, DISTRICT[1] - 12), (-91, -62), (91, -62), (-91, 54), (91, 54)]
for i, p in enumerate(district_ports):
    attach(p, [m for m in graph if not isinstance(m, tuple)], ("port", i))
    if i:
        graph[("port", i)].add(("port", 0))
        graph[("port", 0)].add(("port", i))


# Keep the network that reaches the old town; stray fragments are removed.
def component(start):
    seen, todo = {start}, [start]
    while todo:
        for m in graph[todo.pop()]:
            if m not in seen:
                seen.add(m)
                todo.append(m)
    return seen


main = component(("port", 0))
graph = {m: graph[m] & main for m in main}
real_nodes = [m for m in main if not isinstance(m, tuple)]
for key, s in sites.items():
    attach(add(s["pos"], rotate((0, s["stop"][1] + 5), s["angle"])), real_nodes, ("site", key))
main = set(graph)


def kind_of(u, v):
    return kinds.get((min(u, v), max(u, v))) if not isinstance(u, tuple) and not isinstance(v, tuple) else "secondary"



# Simplify chains between junctions into polylines.
roads = []
done = set()
for start in main:
    if len(graph[start]) == 2:
        continue
    for nxt in graph[start]:
        if (start, nxt) in done:
            continue
        chain = [start, nxt]
        while len(graph[chain[-1]]) == 2:
            following = [m for m in graph[chain[-1]] if m != chain[-2]][0]
            chain.append(following)
            if following == start:
                break
        for u, v in zip(chain, chain[1:]):
            done.add((u, v))
            done.add((v, u))
        if any(u[0] == v[0] == "port" for u, v in zip(chain, chain[1:]) if isinstance(u, tuple) and isinstance(v, tuple)):
            continue  # The district draws its own streets.
        kind = max((kind_of(u, v) for u, v in zip(chain, chain[1:])), key=lambda k: WIDTH[k])
        roads.append({"kind": kind, "width": WIDTH[kind], "points": [points[i] for i in chain]})


def simplify(line, tolerance=1.5):
    if len(line) < 3:
        return line
    a, b = line[0], line[-1]
    i, d = max(((i, length(sub(p, closest(p, a, b)))) for i, p in enumerate(line[1:-1], 1)), key=lambda x: x[1])
    return simplify(line[:i + 1], tolerance)[:-1] + simplify(line[i:], tolerance) if d > tolerance else [a, b]


for r in roads:
    r["points"] = simplify(r["points"])


def snap_to_bridge(line, b):
    """Runs a street exactly along a bridge deck so both ends meet the road."""
    axis = (math.sin(b["angle"]), math.cos(b["angle"]))
    half = b["length"] / 2
    if not any(length(sub(b["pos"], closest(b["pos"], p, q))) < 10 for p, q in zip(line, line[1:])):
        return line
    ends = [sub(b["pos"], mul(axis, half)), add(b["pos"], mul(axis, half))]
    on_deck = [i for i, p in enumerate(line) if abs(dot(sub(p, b["pos"]), axis)) <= half + 1
               and abs(sub(p, b["pos"])[0] * axis[1] - sub(p, b["pos"])[1] * axis[0]) < 25]
    if on_deck:
        i0, i1 = min(on_deck), max(on_deck)
    else:
        k = min(range(len(line) - 1), key=lambda k: length(sub(b["pos"], closest(b["pos"], line[k], line[k + 1]))))
        i0, i1 = k + 1, k
    before = line[i0 - 1] if i0 > 0 else line[i0]
    if length(sub(ends[1], before)) < length(sub(ends[0], before)):
        ends.reverse()
    return line[:i0] + ends + line[i1 + 1:]


for r in roads:
    for b in bridges:
        r["points"] = snap_to_bridge(r["points"], b)

# Every kept street that crosses a river gets a stone bridge along its own direction.
for u in main:
    for v in graph[u]:
        if str(u) >= str(v) or (isinstance(u, tuple) and isinstance(v, tuple)):
            continue
        pa, pb = points[u], points[v]
        for w, c, d in river_segments:
            hit = crossing(pa, pb, c, d)
            if not hit:
                continue
            p = add(pa, mul(sub(pb, pa), hit[0]))
            if any(length(sub(p, b["pos"])) < 30 for b in bridges):
                continue
            direction = sub(pb, pa) if pb[1] > pa[1] else sub(pa, pb)
            flow = sub(d, c)
            sine = abs(direction[0] * flow[1] - direction[1] * flow[0]) / (length(direction) * length(flow))
            span = round(w / max(sine, 0.5) + 14)
            bridges.append({"id": "kopru%d" % len(bridges), "name": names.get((min(u, v), max(u, v)) if not isinstance(u, tuple) and not isinstance(v, tuple) else (0, 0), ""), "pos": p,
                            "angle": math.atan2(direction[0], direction[1]), "length": span,
                            "arches": max(3, round(span / 9)), "stop": None})

# Houses line the streets wherever they do not touch a landmark, a river or another street.
segments = [(r["width"], a, b) for r in roads for a, b in zip(r["points"], r["points"][1:])]
def street_distance(p):
    return min(length(sub(p, closest(p, a, b))) - w / 2 for w, a, b in segments)


houses, trees, taken = [], [], []
for r in roads:
    for a, b in zip(r["points"], r["points"][1:]):
        d = sub(b, a)
        run = length(d)
        if run < 20:
            continue
        u = mul(d, 1 / run)
        normal = (u[1], -u[0])
        for side in (-1, 1):
            t = 12.0
            while t < run - 12:
                width = 14 + (int(t * 7 + a[0]) % 3) * 2.5
                depth = 13.0
                centre = add(add(a, mul(u, t)), mul(normal, side * (r["width"] / 2 + 3 + depth / 2)))
                corners = [add(centre, add(mul(u, x * (width / 2 + 1)), mul(normal, y * (depth / 2 + 1)))) for x in (-1, 1) for y in (-1, 1)] + [centre]
                if all(street_distance(c) > 1.5 for c in corners) and all(river_distance(c) > 10 for c in corners) \
                        and not any(blocked(c) for c in corners) and all(length(sub(centre, o)) > 17 for o in taken) \
                        and abs(centre[0]) < 820 and abs(centre[1]) < 820:
                    angle = math.atan2(-normal[0] * side, -normal[1] * side)
                    # Avenues carry taller blocks; lanes keep two- and three-storey houses.
                    tall = r["kind"] in ("primary", "secondary")
                    floors = 4 + int(t + a[1]) % 3 if tall and int(t * 3 + a[0]) % 3 else 1 + int(t + a[1]) % 3 + (int(t) % 4 == 0)
                    houses.append([round(centre[0], 2), round(centre[1], 2), round(angle, 4), width, depth, floors])
                    taken.append(centre)
                    # A second, smaller row behind fills the block so neighbourhoods read as dense.
                    back = add(centre, mul(normal, side * (depth + 4)))
                    bw = width - 3
                    back_corners = [add(back, add(mul(u, x * (bw / 2 + 1)), mul(normal, y * 6.5))) for x in (-1, 1) for y in (-1, 1)] + [back]
                    if all(street_distance(c) > 2 for c in back_corners) and all(river_distance(c) > 14 for c in back_corners) \
                            and not any(blocked(c) for c in back_corners) and all(length(sub(back, o)) > 15 for o in taken) \
                            and abs(back[0]) < 820 and abs(back[1]) < 820:
                        houses.append([round(back[0], 2), round(back[1], 2), round(angle, 4), bw, 11.0, 2 + int(t) % 2])
                        taken.append(back)
                    t += width + 3
                else:
                    tree = add(add(a, mul(u, t)), mul(normal, side * (r["width"] / 2 + 3)))
                    if len(trees) < 1500 and street_distance(tree) > 1.5 and river_distance(tree) > 3 and not blocked(tree) and all(length(sub(tree, o)) > 6 for o in trees[-60:]):
                        trees.append(tree)
                    t += 6
# Small neighbourhood parks on open ground: lawn, a ring path, benches and trees.
parks = []
for gz in range(-760, 780, 20):
    for gx in range(-780, 780, 20):
        p = (float(gx), float(gz))
        if length(p) > 760 or abs(p[0]) < DISTRICT[0] + 40 and abs(p[1]) < DISTRICT[1] + 40:
            continue
        if street_distance(p) < 26 or street_distance(p) > 70 or river_distance(p) < 30 or blocked(p):
            continue
        if any(length(sub(p, o)) < 30 for o in taken) or any(length(sub(p, q)) < 180 for q, _ in parks):
            continue
        parks.append((p, 20.0))
        if len(parks) >= 14:
            break
    if len(parks) >= 14:
        break
trees = [t for t in trees if all(length(sub(t, q)) > r + 2 for q, r in parks)]
print("parks", len(parks))
# Riverside trees, as along the real Tunca and Meriç banks.
for w, a, b in river_segments:
    d = sub(b, a)
    run = length(d)
    if run < 1:
        continue
    u = mul(d, 1 / run)
    for side in (-1, 1):
        t = 0.0
        while t < run and len(trees) < 2200:
            p = add(add(a, mul(u, t)), mul((u[1], -u[0]), side * (w / 2 + 7)))
            if abs(p[0]) < 820 and abs(p[1]) < 820 and river_distance(p) > 4 and not blocked(p) and street_distance(p) > 2 \
                    and all(length(sub(p, o)) > 8 for o in trees[-40:]):
                trees.append(p)
            t += 11

# Height grid: a gentle hill under Selimiye, flat river plains and real river channels.
STEP, HALF = 5.0, 900.0
N = int(2 * HALF / STEP) + 1
HILLS = [(*sites["selimiye"]["pos"], 15.0, 185.0), (sites["selimiye"]["pos"][0] + 260, sites["selimiye"]["pos"][1] - 40, 9.0, 260.0)]
wet = [1e9] * (N * N)
for w, a, b in river_segments:
    lo = [min(a[k], b[k]) - w / 2 - 100 for k in (0, 1)]
    hi = [max(a[k], b[k]) + w / 2 + 100 for k in (0, 1)]
    i0, i1 = max(0, int((lo[0] + HALF) / STEP)), min(N - 1, int((hi[0] + HALF) / STEP) + 1)
    j0, j1 = max(0, int((lo[1] + HALF) / STEP)), min(N - 1, int((hi[1] + HALF) / STEP) + 1)
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1):
            p = (-HALF + i * STEP, -HALF + j * STEP)
            d = length(sub(p, closest(p, a, b))) - w / 2
            if d < wet[j * N + i]:
                wet[j * N + i] = d


def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def ground(p, river):
    hill = sum(amp * math.exp(-length(sub(p, (hx, hz))) ** 2 / (2 * sd * sd)) for hx, hz, amp, sd in HILLS)
    # The slope starts north of Saraçlar, so the walk from the start climbs gradually.
    return hill * smooth(8, 90, river) * smooth(-70, -270, p[1])


def nearest_wet(p):
    i = min(N - 1, max(0, round((p[0] + HALF) / STEP)))
    j = min(N - 1, max(0, round((p[1] + HALF) / STEP)))
    return wet[j * N + i]


pads = [((0.0, 0.0), 0.0, (-DISTRICT[0], DISTRICT[0], -DISTRICT[1], DISTRICT[1]), 0.0, 50.0)]
for s in sites.values():
    x0, x1, z0, z1 = s["box"]
    pads.append((s["pos"], s["angle"], (x0 - 6, x1 + 6, z0 - 6, max(z1, s["stop"][1]) + 8), ground(s["pos"], nearest_wet(s["pos"])), 30.0))
# Neighbouring flat sites may differ in level only as much as a gentle street can climb.
def pad_radius(p):
    x0, x1, z0, z1 = p[2]
    return max(-x0, x1, -z0, z1)


for _ in range(200):
    moved = False
    for a in range(len(pads)):
        for b in range(a + 1, len(pads)):
            pa, pb = pads[a], pads[b]
            gap = length(sub(pa[0], pb[0])) - pad_radius(pa) - pad_radius(pb) + 60
            allowed = 0.12 * max(gap, 0.0)
            diff = pa[3] - pb[3]
            if abs(diff) > allowed + 0.01:
                shift = (abs(diff) - allowed) / 2 * (1 if diff > 0 else -1)
                if a == 0:  # The starting district stays at street level.
                    pads[b] = pb[:3] + (pb[3] + 2 * shift,) + pb[4:]
                else:
                    pads[a] = pa[:3] + (pa[3] - shift,) + pa[4:]
                    pads[b] = pb[:3] + (pb[3] + shift,) + pb[4:]
                moved = True
    if not moved:
        break
heights, fixed = [], []
for j in range(N):
    for i in range(N):
        p = (-HALF + i * STEP, -HALF + j * STEP)
        river = wet[j * N + i]
        h = ground(p, river)
        # The nearest flat site wins, so neighbouring forecourts never tilt each other.
        best = None
        for centre, angle, (x0, x1, z0, z1), level, blend in pads:
            q = rotate(sub(p, centre), -angle)
            weight = 1 - smooth(0, blend, max(x0 - q[0], q[0] - x1, z0 - q[1], q[1] - z1, 0.0))
            if weight > 0 and (best is None or weight > best[0]):
                best = (weight, level)
        if best:
            h += (best[1] - h) * best[0]
        heights.append(h)
        fixed.append(river < 0 or (best is not None and best[0] >= 0.999))
# Relax the ground between flat sites so slopes stay drivable.
for _ in range(70):
    nxt = heights[:]
    for j in range(1, N - 1):
        row = j * N
        for i in range(1, N - 1):
            k = row + i
            if not fixed[k]:
                nxt[k] = (heights[k - 1] + heights[k + 1] + heights[k - N] + heights[k + N]) * 0.25
    heights = nxt
# Cap the grade at 18 % so a car never meets a step it cannot climb.
rise = 0.18 * STEP
for sweep in range(300):
    changed = 0
    rows = range(1, N - 1) if sweep % 2 == 0 else range(N - 2, 0, -1)
    for j in rows:
        row = j * N
        for i in (range(1, N - 1) if sweep % 2 == 0 else range(N - 2, 0, -1)):
            k = row + i
            if fixed[k] and wet[k] >= 0:
                continue
            around = (heights[k - 1], heights[k + 1], heights[k - N], heights[k + N])
            h = min(max(heights[k], max(around) - rise), min(around) + rise)
            if abs(h - heights[k]) > 0.005:
                heights[k] = h
                changed += 1
    if not changed:
        break
print("grade limit sweeps:", sweep + 1, "still changing:", changed)
for k in range(N * N):
    j, i = divmod(k, N)
    if wet[k] < 0:
        heights[k] = min(heights[k], -6.5 * min(1.0, -wet[k] / 6))
    elif wet[k] < 6:
        heights[k] = min(heights[k], 0.0)  # River banks stay level with the bridge decks.
steep = 0
for j in range(N - 1):
    for i in range(N - 1):
        k = j * N + i
        if wet[k] > 2 and max(abs(heights[k + 1] - heights[k]), abs(heights[k + N] - heights[k])) / STEP > 0.15:
            steep += 1
print("cells steeper than 15%:", steep)
(ROOT / "game" / "edirne_height.bin").write_bytes(struct.pack("<%dH" % len(heights), *(round((h + 10) * 1000) for h in heights)))
for s in sites.values():
    s["height"] = round(next(p[3] for p in pads if p[0] is s["pos"]), 2)
print("height", round(min(heights), 1), "to", round(max(heights), 1), "m")

layout = {
    "grid": {"step": STEP, "half": HALF, "n": N, "encoding": "uint16 little endian, (height + 10) * 1000"},
    "source": "OpenStreetMap contributors, ODbL 1.0; see tools/make_edirne_layout.py",
    "origin": ORIGIN, "district": DISTRICT,
    "landmarks": {k: {"pos": [round(s["pos"][0], 2), round(s["pos"][1], 2)], "angle": round(s["angle"], 4), "height": s["height"],
                      "box": s["box"], "stop": s["stop"]} for k, s in sites.items()},
    "bridges": [{**b, "pos": [round(b["pos"][0], 2), round(b["pos"][1], 2)], "angle": round(b["angle"], 4)} for b in bridges],
    "rivers": [{"name": r["name"], "width": r["width"], "points": [[round(x, 1), round(z, 1)] for x, z in simplify(r["points"], 1.0)]} for r in rivers],
    "roads": [{"width": r["width"], "kind": r["kind"], "points": [[round(x, 1), round(z, 1)] for x, z in r["points"]]} for r in roads],
    "houses": houses,
    "trees": [[round(x, 1), round(z, 1)] for x, z in trees],
    "parks": [[round(p[0], 1), round(p[1], 1), r] for p, r in parks],
}
OUT.write_text(json.dumps(layout, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(len(layout["roads"]), "roads", len(houses), "houses", len(trees), "trees", OUT.stat().st_size, "bytes")
for k, s in sites.items():
    print(f"{k:11s} {s['pos'][0]:7.1f} {s['pos'][1]:7.1f}  moved {length(sub(s['pos'], s['home'])):5.1f}")
for b in bridges:
    print(b["id"], [round(v, 1) for v in b["pos"]], round(math.degrees(b["angle"])))

# A top-down preview for checking the plan by eye.
if "--preview" in sys.argv:
    size, span = 1100, 1900.0
    img = bytearray(b"\x2a\x3a\x2c" * size * size)

    def px(p):
        return int((p[0] + span / 2) / span * size), int((p[1] + span / 2) / span * size)

    def dotp(p, color, r=1):
        x, y = px(p)
        for i in range(-r, r + 1):
            for j in range(-r, r + 1):
                if 0 <= x + i < size and 0 <= y + j < size:
                    img[((y + j) * size + x + i) * 3:((y + j) * size + x + i) * 3 + 3] = bytes(color)

    def line(a, b, color, r=1):
        n = int(length(sub(b, a)) / span * size) + 1
        for i in range(n + 1):
            dotp(add(a, mul(sub(b, a), i / n)), color, r)

    for rv in rivers:
        for a, b in zip(rv["points"], rv["points"][1:]):
            line(a, b, (70, 120, 150), int(rv["width"] / span * size / 2))
    for r in roads:
        for a, b in zip(r["points"], r["points"][1:]):
            line(a, b, (200, 200, 190), 1 if r["width"] < 8 else 2)
    for h in houses:
        dotp((h[0], h[1]), (170, 110, 80), 3)
    for t in trees:
        dotp(t, (60, 140, 60), 1)
    for s in sites.values():
        x0, x1, z0, z1 = s["box"]
        corners = [add(s["pos"], rotate(c, s["angle"])) for c in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
        for a, b in zip(corners, corners[1:] + corners[:1]):
            line(a, b, (250, 220, 90), 1)
        line(s["pos"], add(s["pos"], rotate(s["stop"], s["angle"])), (250, 120, 90), 0)
    for b in bridges:
        line(add(b["pos"], rotate((0, -b["length"] / 2), b["angle"])), add(b["pos"], rotate((0, b["length"] / 2), b["angle"])), (250, 90, 200), 2)
    for c in ((-DISTRICT[0], -DISTRICT[1]), (DISTRICT[0], -DISTRICT[1]), (DISTRICT[0], DISTRICT[1]), (-DISTRICT[0], DISTRICT[1]), (-DISTRICT[0], -DISTRICT[1])):
        pass
    line((-DISTRICT[0], -DISTRICT[1]), (DISTRICT[0], DISTRICT[1]), (120, 200, 250), 0)
    raw = b"".join(b"\x00" + bytes(img[y * size * 3:(y + 1) * size * 3]) for y in range(size))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    (ROOT / "work" / "layout-preview.png").write_bytes(png)
