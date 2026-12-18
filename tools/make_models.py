"""Builds the game's Blender models.

blender --background --factory-startup --python tools/make_models.py
"""
import math
import random
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "models"
OUT.mkdir(parents=True, exist_ok=True)


def material(name, color, rough, double=False, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = not double
    return m


def add(name, verts, faces, mat, smooth=40, normals=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    if normals:
        for p in me.polygons:
            p.use_smooth = True
        me.normals_split_custom_set_from_vertices(normals)
    else:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.shade_auto_smooth(angle=math.radians(smooth))
    return ob


def lathe(name, profile, mat, sides=48, shape=None, offset=(0, 0, 0), smooth=40):
    v, f = [], []
    for i, (r, z) in enumerate(profile):
        for k in range(sides):
            a = k * math.tau / sides
            q = r * (shape(i, a) if shape else 1)
            v.append((q * math.cos(a) + offset[0], q * math.sin(a) + offset[1], z + offset[2]))
    for i in range(len(profile) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            f.append((i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k))
    return add(name, v, f, mat, smooth)


def save(name):
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    obs[0].name = name
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_yup=True)
    print("MODEL", name, len(obs[0].data.polygons), "faces")
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tube(points, radii, sides=8):
    v, f = [], []
    for i, p in enumerate(points):
        d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        x = d.orthogonal().normalized()
        y = d.cross(x)
        for k in range(sides):
            a = k * math.tau / sides
            v.append(p + (x * math.cos(a) + y * math.sin(a)) * radii[i])
    for i in range(len(points) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            f.append((i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k))
    return v, f


def tree(name, seed, height, spread, green):
    rnd = random.Random(seed)
    bark = material("Bark", (0.16, 0.11, 0.075), 0.95)
    leaves = [material(f"Leaf{i}", tuple(c * s for c in green), 0.75, True) for i, s in enumerate((0.72, 1.0, 1.3))]
    verts, faces, tips = [], [], []

    def branch(start, direction, length, radius, level):
        pts, rad, p, d = [start], [radius], start.copy(), direction.normalized()
        for s in range(5):
            d = (d + Vector((rnd.uniform(-.16, .16), rnd.uniform(-.16, .16), 0.1))).normalized()
            p = p + d * length / 5
            pts.append(p.copy())
            rad.append(radius * (1 - 0.72 * (s + 1) / 5))
        v, f = tube(pts, rad, 10 if level == 0 else 6)
        base = len(verts)
        verts.extend(v)
        faces.extend(tuple(i + base for i in q) for q in f)
        if level == 2:
            # Leaves line the outer half of each twig instead of one ball at its tip,
            # so the crown reads as an open, ragged canopy rather than green spheres.
            tips.extend(pts[2:])
            return
        count = 9 if level == 0 else 4
        turn = rnd.uniform(0, math.tau)
        for k in range(count):
            a = turn + k * 2.4
            at = pts[3 + k % 3] if level == 0 else pts[2 + k % 4]
            out = Vector((math.cos(a), math.sin(a), rnd.uniform(.35, .95)))
            if level == 1 and rnd.random() < .2:
                continue  # a few missing twigs leave gaps in the crown
            branch(at, out * 0.8 + d * 0.35, spread * (1 if level == 0 else 0.62) * rnd.uniform(.7, 1.25), radius * 0.36, level + 1)

    # Root flare, then the trunk.
    v, f = tube([Vector((0, 0, -.15)), Vector((0, 0, .15)), Vector((0, 0, .6))], [.46, .34, .25], 10)
    verts.extend(v)
    faces.extend(f)
    branch(Vector((0, 0, .5)), Vector((0, 0, 1)), height * .5, .26, 0)
    add("Wood", verts, faces, bark, 80)
    mid = sum(tips, Vector()) / len(tips)
    sets = [([], [], []) for _ in leaves]
    for tip in tips:
        for _ in range(rnd.randint(14, 30)):
            o = Vector([rnd.gauss(0, 1) for _ in range(3)]).normalized() * rnd.uniform(.15, 1) ** .5
            c = tip + Vector((o.x * .75, o.y * .75, o.z * .45 - .12))
            out = (c - mid).normalized()
            q = Matrix.Rotation(rnd.uniform(0, math.tau), 3, Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized())
            s = rnd.uniform(.12, .2)
            shade = 0 if o.z < -.25 else (2 if o.z > .45 and rnd.random() < .7 else 1)
            lv, lf, ln = sets[shade]
            base = len(lv)
            # A pointed leaf spray: four corners, folded along its length.
            for x, y, z in ((-1.3, 0, 0), (0, -.75, .18), (1.3, 0, 0), (0, .75, .18)):
                lv.append(c + q @ Vector((x * s, y * s, z * s)))
                ln.append(tuple((out * .75 + o * .5 + Vector((0, 0, .35))).normalized()))
            lf.append((base, base + 1, base + 2, base + 3))
    for m, (lv, lf, ln) in zip(leaves, sets):
        add(m.name, lv, lf, m, normals=ln)
    save(name)


def column():
    marble = material("Marble", (0.45, 0.41, 0.34), 0.45)
    bronze = material("Bronze", (0.3, 0.19, 0.08), 0.4, metal=0.8)
    lathe("Base", [(0, 0), (.33, 0), (.33, .14), (.3, .16), (.31, .2), (.29, .25), (.25, .28), (.235, .33)], marble)
    lathe("Shaft", [(.21, .33), (.212, 1.2), (.205, 2.4), (.19, 3.42)], marble)
    for z in (.33, 3.36):
        lathe("Ring", [(.2, z), (.235, z + .01), (.235, z + .06), (.19, z + .07)], bronze, 40)
    # Stepped muqarnas capital: each tier doubles the facets and leans outward.
    tiers = [(.2, 3.44, 8), (.26, 3.56, 8), (.25, 3.57, 16), (.32, 3.7, 16), (.31, 3.71, 16), (.39, 3.86, 16)]
    lathe("Capital", [(r, z) for r, z, _ in tiers], marble, 96,
          lambda i, a: 1 - .11 * abs(math.sin(a * tiers[i][2] / 2 + (math.pi / 2 if i in (2, 3) else 0))), smooth=25)
    v = [(x * .4, y * .4, z) for z in (3.86, 4.0) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    add("Abacus", v, [(0, 1, 2, 3)[::-1], (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], marble)
    save("column")


def fountain():
    marble = material("Marble", (0.4, 0.37, 0.31), 0.5)
    water = material("Water", (0.05, 0.17, 0.2), 0.08)
    bronze = material("Bronze", (0.42, 0.27, 0.1), 0.35, metal=0.9)
    n = 16

    def flat(i, a):  # Sixteen straight sides rather than a circle.
        s = math.tau / n
        return math.cos(s / 2) / math.cos((a % s) - s / 2)

    lathe("Step", [(0, 0), (3.9, 0), (3.9, .16), (3.3, .18)], marble, 96, flat, smooth=15)
    lathe("Basin", [(2.9, .16), (2.9, .3), (2.78, .36), (2.78, 1.2), (2.86, 1.26), (2.98, 1.3), (2.98, 1.42), (2.6, 1.42), (2.6, .9), (0, .9)], marble, 96, flat, smooth=15)
    lathe("Water", [(2.6, 1.24), (0, 1.24)], water, 96, flat)
    lathe("Pedestal", [(.5, .9), (.36, 1.2), (.2, 1.5), (.16, 1.9), (.24, 2.02), (.95, 2.2), (1.02, 2.3), (.9, 2.3), (.2, 2.16), (0, 2.16)], marble)
    lathe("TopWater", [(.88, 2.27), (0, 2.27)], water)
    lathe("Finial", [(.13, 2.16), (.09, 2.5), (.17, 2.64), (.15, 2.78), (.05, 2.92), (0, 3.06)], marble, 24)
    for i in range(n):
        a = (i + .5) * math.tau / n
        r = 2.78 * math.cos(math.pi / n)
        rot = Matrix.Rotation(a, 4, "Z")
        # Carved arch panel with a raised frame on every side.
        outline = [(-.36, .45), (-.36, .82)] + [(-.36 * math.cos(t), .82 + .28 * math.sin(t)) for t in (math.pi * k / 10 for k in range(1, 10))] + [(.36, .82), (.36, .45)]
        v, f = [], []
        for scale, depth in ((1.0, .0), (1.0, .05), (.82, .05), (.82, .0)):
            for y, z in outline:
                v.append(rot @ Vector((r + depth, y * scale, .72 + (z - .72) * scale)))
        m = len(outline)
        for b in range(3):
            for k in range(m):
                q = (k + 1) % m
                f.append((b * m + k, b * m + q, (b + 1) * m + q, (b + 1) * m + k))
        add("Panel", v, f, marble, 25)
        pts = [rot @ Vector(p) for p in ((r, 0, .78), (r + .13, 0, .78), (r + .18, 0, .72))]
        tv, tf = tube(pts, [.03, .028, .022], 8)
        add("Tap", tv, tf, bronze)
        sx = rot @ Vector((3.45, 0, 0))
        lathe("Seat", [(0, .52), (.2, .52), (.21, .46), (.15, .4), (.14, .24), (.2, .17)][::-1], marble, 20, offset=sx)
    save("fountain")


bpy.ops.wm.read_factory_settings(use_empty=True)
def cypress():
    # Mediterranean cypress: a narrow flame of upturned sprays around a straight stem.
    rnd = random.Random(7)
    bark = material("Bark", (0.17, 0.12, 0.08), 0.95)
    leaves = [material(f"Leaf{i}", c, 0.8, True) for i, c in enumerate(((0.035, 0.06, 0.025), (0.05, 0.085, 0.032), (0.075, 0.11, 0.04)))]
    v, f = tube([Vector((0, 0, -.1)), Vector((0, 0, 1.2)), Vector((0, 0, 9.5))], [.24, .18, .04], 8)
    add("Wood", v, f, bark, 80)
    sets = [([], [], []) for _ in leaves]
    for _ in range(2600):
        z = rnd.uniform(.9, 10.6)
        t = (z - .9) / 9.7
        width = 1.05 * math.sin(math.pi * min(1, t * 1.25 + .08)) ** .8 * (1 - .55 * t) + .08
        a = rnd.uniform(0, math.tau)
        rr = width * rnd.uniform(.35, 1) ** .4
        c = Vector((math.cos(a) * rr, math.sin(a) * rr, z))
        out = Vector((math.cos(a), math.sin(a), .5)).normalized()
        q = Matrix.Rotation(rnd.uniform(-.4, .4), 3, 'X') @ Matrix.Rotation(a, 3, 'Z') @ Matrix.Rotation(-1.2, 3, 'Y')
        s = rnd.uniform(.16, .26)
        shade = 0 if rr < width * .6 else (2 if rnd.random() < .35 else 1)
        lv, lf, ln = sets[shade]
        base = len(lv)
        for x, y, zz in ((-1.4, 0, 0), (0, -.5, .12), (1.4, 0, 0), (0, .5, .12)):
            lv.append(c + q @ Vector((x * s, y * s, zz * s)))
            ln.append(tuple(out))
        lf.append((base, base + 1, base + 2, base + 3))
    for m, (lv, lf, ln) in zip(leaves, sets):
        add(m.name, lv, lf, m, normals=ln)
    save("cypress")


class House:
    """Collects geometry per material and emits one mesh per material.
    Blender axes: x along the street, -y is the street front, z up."""

    MATS = {
        "Plaster": ((0.85, 0.80, 0.70), 0.9),
        "Wood": ((0.30, 0.19, 0.11), 0.7),
        "Trim": ((0.88, 0.86, 0.80), 0.8),
        "Glass": ((0.10, 0.16, 0.20), 0.15),
        "Stone": ((0.62, 0.56, 0.46), 0.9),
        "Roof": ((0.55, 0.27, 0.18), 0.8),
        "Iron": ((0.12, 0.13, 0.14), 0.5),
        "Brick": ((0.45, 0.22, 0.15), 0.9),
    }

    def __init__(self):
        self.parts = {k: ([], []) for k in self.MATS}

    def poly(self, mat, verts, faces):
        v, f = self.parts[mat]
        base = len(v)
        v.extend(Vector(p) for p in verts)
        f.extend(tuple(i + base for i in q) for q in faces)

    def box(self, mat, cx, cy, cz, sx, sy, sz, rot=None):
        corners = [Vector((x * sx / 2, y * sy / 2, z * sz / 2)) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
        if rot is not None:
            corners = [rot @ c for c in corners]
        verts = [c + Vector((cx, cy, cz)) for c in corners]
        faces = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
        self.poly(mat, verts, faces)

    def hip_roof(self, x0, x1, y0, y1, z, rise, thick=0.16):
        # Hipped clay roof up to a ridge along the longer side, wooden soffit and
        # fascia under the wide eaves.
        w, d = x1 - x0, y1 - y0
        inset = min(w, d) / 2
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        if w >= d:
            r0, r1 = Vector((x0 + inset, cy, z + rise)), Vector((x1 - inset, cy, z + rise))
        else:
            r0, r1 = Vector((cx, y0 + inset, z + rise)), Vector((cx, y1 - inset, z + rise))
        a, b, c, e = Vector((x0, y0, z)), Vector((x1, y0, z)), Vector((x1, y1, z)), Vector((x0, y1, z))
        up = Vector((0, 0, thick))
        if w >= d:
            slopes = [(a, b, r1, r0), (b, c, r1), (c, e, r0, r1), (e, a, r0)]
        else:
            slopes = [(a, b, r0), (b, c, r1, r0), (c, e, r1), (e, a, r0, r1)]
        for s in slopes:
            self.poly("Roof", [p + up for p in s], [tuple(range(len(s)))])
        self.poly("Wood", [a, e, c, b], [(0, 1, 2, 3)])
        for p, q in ((a, b), (b, c), (c, e), (e, a)):
            self.poly("Wood", [p, q, q + up, p + up], [(0, 1, 2, 3)])
        # Ridge and hip caps.
        self.box("Roof", (r0.x + r1.x) / 2, (r0.y + r1.y) / 2, r0.z + thick + 0.05, max(abs(r1.x - r0.x), 0.2) + 0.1, max(abs(r1.y - r0.y), 0.2) + 0.1, 0.12)

    def plate(self, mat, x, y, z, u, v, o, facing):
        # A slab of width u, height v, thickness o on a wall facing +-x or +-y.
        if abs(facing.x) > 0.5:
            self.box(mat, x, y, z, o, u, v)
        else:
            self.box(mat, x, y, z, u, o, v)

    def window(self, x, y, z, w, h, facing, shutters=False, grille=False):
        out = facing
        side = Vector((-out.y, out.x, 0))
        def p(mat, du, dv, do, su, sv, so):
            c = Vector((x, y, z)) + side * du + Vector((0, 0, dv)) + out * do
            self.plate(mat, c.x, c.y, c.z, su, sv, so, out)
        p("Glass", 0, 0, 0.02, w, h, 0.04)
        p("Trim", 0, h / 2 + 0.06, 0.06, w + 0.24, 0.12, 0.1)
        p("Trim", 0, -h / 2 - 0.07, 0.1, w + 0.34, 0.1, 0.2)
        for du in (-w / 2 - 0.06, w / 2 + 0.06):
            p("Trim", du, 0, 0.06, 0.12, h + 0.1, 0.1)
        p("Wood", 0, 0, 0.06, 0.05, h, 0.04)
        p("Wood", 0, h * 0.2, 0.06, w, 0.05, 0.04)
        if shutters:
            for du in (-w * 0.8, w * 0.8):
                p("Wood", du, 0, 0.08, w * 0.52, h, 0.04)
                for k in range(5):
                    p("Wood", du, -h / 2 + (k + 0.5) * h / 5, 0.11, w * 0.46, 0.03, 0.02)
        if grille:
            for k in range(5):
                p("Iron", -w / 2 + (k + 0.5) * w / 5, 0, 0.12, 0.025, h, 0.025)

    def door(self, x, y, w=1.3, h=2.35):
        self.box("Wood", x, y - 0.03, h / 2 + 0.55, w, 0.1, h)
        self.box("Trim", x, y - 0.07, h + 0.65, w + 0.34, 0.14, 0.2)
        for u in (-w / 2 - 0.09, w / 2 + 0.09):
            self.box("Trim", x + u, y - 0.07, h / 2 + 0.55, 0.16, 0.14, h)
        self.box("Wood", x, y - 0.1, h / 2 + 0.55, 0.04, 0.04, h - 0.1)
        self.box("Iron", x + 0.18, y - 0.13, h * 0.45 + 0.55, 0.06, 0.06, 0.06)
        for k, (dw, dz) in enumerate(((0.9, 0.09), (0.6, 0.28), (0.3, 0.46))):
            self.box("Stone", x, y - dw / 2 - 0.02, dz, w + 0.6, dw, 0.18)

    def emit(self, name):
        for mat_name, (v, f) in self.parts.items():
            if v:
                color, rough = self.MATS[mat_name]
                add(mat_name, v, f, material(mat_name, color, rough), 10)
        save(name)


def edirne_house(name, w, d, floors, style):
    """Traditional Edirne house. style: 'cumba' closed bay window on the upper
    floors, 'cikma' whole upper floor overhangs on timber brackets, 'konak'
    stone ground floor with an exposed timber-framed upper storey and a bay."""
    h = House()
    g = 3.1
    plinth = 0.55
    y0 = -d / 2
    top = plinth + g * floors
    over = 0.8 if style == "cikma" and floors >= 2 else 0.0
    h.box("Stone", 0, 0, plinth / 2 - 0.5, w + 0.12, d + 0.12, plinth + 1.0)
    h.box("Stone" if style == "konak" else "Plaster", 0, 0, plinth + g / 2, w, d, g)
    for f in range(1, floors):
        z = plinth + g * f + g / 2
        h.box("Plaster", 0, -over / 2, z, w, d + over, g)
        h.box("Wood", 0, y0 - over - 0.03, plinth + g * f + 0.08, w + 0.08, 0.14, 0.24)
        if style == "konak":
            # Hımış: exposed timber posts and braces on the upper front.
            n = int(w / 1.6)
            for k in range(n + 1):
                h.box("Wood", -w / 2 + k * w / n, y0 - 0.04, z, 0.13, 0.08, g)
            for k in range(n):
                xa = -w / 2 + (k + 0.5) * w / n
                rot = Matrix.Rotation(math.radians(30 if k % 2 else -30), 3, 'Y')
                h.box("Wood", xa, y0 - 0.05, z - 0.55, 0.1, 0.07, 1.6, rot)
    if over:
        n = int(w / 1.8)
        for k in range(n + 1):
            x = -w / 2 + 0.3 + k * (w - 0.6) / n
            rot = Matrix.Rotation(math.radians(-42), 3, 'X')
            h.box("Wood", x, y0 - over / 2, plinth + g - 0.42, 0.15, 0.15, 1.15, rot)
    bay_w = 0.0
    if style in ("cumba", "konak") and floors >= 2:
        bay_w = min(w * 0.42, 4.6)
        for f in range(1, floors):
            z = plinth + g * f + g / 2
            h.box("Plaster", 0, y0 - 0.5, z, bay_w, 1.0, g - 0.1)
            h.box("Wood", 0, y0 - 0.5, plinth + g * f + 0.06, bay_w + 0.24, 1.14, 0.16)
            h.box("Wood", 0, y0 - 0.5, plinth + g * (f + 1) - 0.12, bay_w + 0.3, 1.2, 0.14)
            for k in range(3):
                h.window(-bay_w / 2 + (k + 0.5) * bay_w / 3, y0 - 1.0, z + 0.15, bay_w / 3 - 0.4, 1.55, Vector((0, -1, 0)))
            for sx in (-1, 1):
                h.window(sx * bay_w / 2, y0 - 0.5, z + 0.15, 0.45, 1.45, Vector((sx, 0, 0)))
            for sx in (-0.36, 0.36):
                rot = Matrix.Rotation(math.radians(-40), 3, 'X')
                h.box("Wood", sx * bay_w, y0 - 0.45, plinth + g * f - 0.4, 0.15, 0.15, 1.1, rot)
    door_x = -w * 0.3 if style != "cikma" else 0.0
    h.door(door_x, y0)
    n = max(2, int(w / 2.4))
    for k in range(n):
        x = -w / 2 + (k + 0.5) * w / n
        if abs(x - door_x) < 1.4:
            continue
        h.window(x, y0, plinth + 1.65, 0.95, 1.4, Vector((0, -1, 0)), shutters=True, grille=True)
    for f in range(1, floors):
        z = plinth + g * f + g / 2 + 0.15
        m = max(2, int(w / 2.1))
        for k in range(m):
            x = -w / 2 + (k + 0.5) * w / m
            if bay_w and abs(x) < bay_w / 2 + 0.45:
                continue
            h.window(x, y0 - over, z, 0.85, 1.65, Vector((0, -1, 0)), shutters=(style == "cikma"))
    for f in range(floors):
        z = plinth + g * f + g / 2 + 0.15
        sy0 = y0 - (over if f else 0)
        m = max(1, int(d / 3.4))
        for k in range(m):
            yy = sy0 + 0.6 + (k + 0.5) * (d / 2 - sy0 - 1.2) / m
            for sx in (-1, 1):
                h.window(sx * w / 2, yy, z, 0.8, 1.35, Vector((sx, 0, 0)))
        m = max(1, int(w / 3.0))
        for k in range(m):
            h.window(-w / 2 + (k + 0.5) * w / m, d / 2, z, 0.8, 1.35, Vector((0, 1, 0)))
    for sx in (-1, 1):
        h.box("Trim", sx * (w / 2 + 0.03), y0 + 0.1, plinth + g / 2, 0.2, 0.2, g)
        h.box("Trim", sx * (w / 2 + 0.03), d / 2 - 0.1, plinth + g * floors / 2, 0.2, 0.2, g * floors)
    h.box("Trim", 0, -over / 2, top - 0.1, w + 0.3, d + over + 0.3, 0.2)
    eave = 1.0
    h.hip_roof(-w / 2 - eave, w / 2 + eave, y0 - over - eave - (0.5 if bay_w else 0), d / 2 + eave, top, min(w, d) * 0.27)
    h.box("Brick", w * 0.22, d * 0.12, top + 1.7, 0.6, 0.6, 2.6)
    h.box("Trim", w * 0.22, d * 0.12, top + 3.05, 0.8, 0.8, 0.12)
    h.emit(name)



tree("tree_a", 4, 6.4, 2.3, (0.10, 0.155, 0.022))
tree("tree_b", 11, 7.4, 2.0, (0.13, 0.165, 0.025))
column()
fountain()
cypress()
edirne_house("house_tek", 12.0, 12.0, 1, "cikma")
edirne_house("house_cumba", 12.0, 12.0, 2, "cumba")
edirne_house("house_cikma", 12.0, 12.0, 2, "cikma")
edirne_house("house_konak", 16.0, 12.0, 2, "konak")
edirne_house("house_cumba3", 16.0, 12.0, 3, "cumba")
edirne_house("house_konak3", 12.0, 12.0, 3, "konak")
