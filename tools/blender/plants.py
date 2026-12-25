"""Builds the plants and rocks that Foliage scatters (assets/models/plants/*.glb). Vertex colour holds the finished colour with
shading baked in; its alpha is 1 for leaf, 0.5 for bark and 0 for stone or petals. Run: python plants.py <out_dir> [preview] [name ...]"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from mathutils import noise  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
material("plant", (0.6, 0.6, 0.6), 0.8)
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(7)
LEAF, BARK, STONE = 1.0, 0.5, 0.0


class Plant:
    def __init__(s):
        s.v, s.f, s.c, s.uv, s.n = [], [], [], {}, {}

    def add(s, piece, col, kind, tip=None, axis=None, vary=0.08):
        """col at the bottom fading to tip at the top (or along axis: fn(p) -> 0..1)."""
        v, f = piece[0], piece[1]
        b = len(s.v)
        zs = [p.z for p in v]
        lo, hi = min(zs), max(zs)
        for p in v:
            k = axis(p) if axis else (p.z - lo) / max(hi - lo, 1e-6)
            c = [a + (t - a) * k for a, t in zip(col, tip or col)]
            n = 1 + noise.noise(p * 1.7 + Vector((b, 0, 0))) * vary * 2
            s.c.append((c[0] * n, c[1] * n, c[2] * n, kind))
        s.v += v
        s.f += [tuple(i + b for i in q) for q in f]
        return s

    def fluff(s, c, r, col, tip, size=1.0, count=46, seed=0, flat=0.45):
        """Real leaves over a clump: small cards, each a sprig of leaves (the shader cuts them out), all shaded as if they were
        the round clump underneath, which keeps the tree soft instead of noisy."""
        R = random.Random(seed * 13 + 5)
        for k in range(count):
            z = 1 - 2 * (k + 0.5) / count
            a = k * 2.39996 + R.uniform(-0.3, 0.3)
            q = math.sqrt(max(0, 1 - z * z))
            d = Vector((q * math.cos(a), q * math.sin(a), z))
            if d.z < 0:
                d.z *= flat
            at = Vector((d.x * r[0], d.y * r[2], d.z * r[1])) * R.uniform(0.86, 1.1) + G(*c)
            n = Vector((d.x / r[0], d.y / r[2], d.z / r[1] + 0.12)).normalized()
            t = n.orthogonal().normalized()
            t = Quaternion(n, R.uniform(0, math.tau)) @ t
            b = n.cross(t)
            tilt = Quaternion(t, R.uniform(-0.75, 0.75)) @ Quaternion(b, R.uniform(-0.6, 0.6))
            t, b = tilt @ t, tilt @ b
            h = size * R.uniform(0.75, 1.25) * 0.5
            i0 = len(s.v)
            f = 0.5 + 0.5 * d.z
            shade = R.uniform(0.82, 1.18) * (0.62 + 0.5 * f)
            cc = [(x + (y - x) * f) * shade for x, y in zip(col, tip)]
            for (x, y) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                s.uv[len(s.v)] = ((x + 1) / 2, (y + 1) / 2)
                s.n[len(s.v)] = n
                s.v.append(at + t * h * x + b * h * y)
                s.c.append((*cc, LEAF))
            s.f.append((i0, i0 + 1, i0 + 2, i0 + 3))
        return s

    def save(s, name, ao=0.75, dist=1.2, view=None, samples=24, floor=True):
        if ONLY and name not in ONLY:
            return
        ob = make_obj(name, s.v, s.f, "plant")
        gnd = make_obj("gnd", [Vector((x, y, -0.02)) for x, y in ((-9, -9), (9, -9), (9, 9), (-9, 9))], [(0, 1, 2, 3)], "plant") if floor else None
        bake_ao([ob], samples=samples, distance=dist)
        a = ob.data.color_attributes["ao"]
        vals = [a.data[i].color[0] for i in range(len(ob.data.vertices))]
        ob.data.color_attributes.remove(a)
        col = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i in range(len(vals)):
            k = 1 - ao + ao * vals[i] if i not in s.uv else 1.0
            r, g, b, kind = s.c[i]
            col.data[i].color = (r * k, g * k, b * (k * 0.9 + 0.1), kind)
        ob.data.color_attributes.active_color = col
        ob.data.color_attributes.render_color_index = ob.data.color_attributes.active_color_index
        rest_uvs(ob)
        if True:
            # Leaf cards carry real picture coordinates; everything else is marked as having none
            layer = ob.data.uv_layers["rest_xy"].data
            for loop in ob.data.loops:
                layer[loop.index].uv = s.uv.get(loop.vertex_index, (-1.0, -1.0))
            ob.data.normals_split_custom_set_from_vertices([s.n.get(i, Vector(v.normal)) for i, v in enumerate(ob.data.vertices)])
        if gnd:
            bpy.data.objects.remove(gnd)
        export(f"{OUT}/{name}.glb", [ob])
        print(name, "DONE", len(ob.data.polygons))
        if PREV:
            os.makedirs(PREV, exist_ok=True)
            m = bpy.data.materials.new("show")
            m.use_nodes = True
            n = m.node_tree.nodes.new("ShaderNodeVertexColor")
            n.layer_name = "Col"
            m.node_tree.links.new(n.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
            ob.data.materials[0] = m
            t, d = view or ((0, 7, 0), 26)
            preview(f"{PREV}/{name}.png", target=G(*t), dist=d, yaw=-30, height=0.25, res=(300, 300))
        bpy.data.objects.remove(ob)


def leaves(c, r, seed=0.0, nu=20, nv=13, lump=0.3, freq=2.2, flat=0.45):
    """A clump of foliage: a rounded top made of many bulges, with a flatter, ragged underside."""
    v, f = ellipsoid(Vector(), (1, 1, 1), nu, nv)
    out = []
    for p in v:
        q = p.copy()
        n = noise.multi_fractal(p * freq + Vector((seed, 1.7, 0.4)), 0.9, 2.1, 3) - 1.0
        k = 1 + lump * max(-0.9, min(1.2, n))
        if q.z < 0:
            q.z *= flat
        out.append(Vector((q.x * r[0], q.y * r[2], q.z * r[1])) * k + G(*c))
    return out, f


def frond(base, d, length, width, droop, up=0.5, seg=7, fold=0.35, notch=True):
    """A long leaf that arches out and droops, folded along its spine, with a notched edge."""
    d = Vector(d).normalized()
    side = d.cross(Vector((0, 0, 1))).normalized()
    v, f = [], []
    p = Vector(base)
    ang = up
    for i in range(seg + 1):
        t = i / seg
        w = width * math.sin(math.pi * min(1, 0.12 + t * 0.9)) ** 0.8 * (1 - 0.15 * t)
        if notch and i % 2:
            w *= 0.62
        if i == seg:
            w = 0.01
        fw = d * math.cos(ang) + Vector((0, 0, 1)) * math.sin(ang)
        nrm = side.cross(fw).normalized()
        v += [p + side * w - nrm * -w * fold, p.copy(), p - side * w - nrm * -w * fold]
        p = p + fw * (length / seg)
        ang -= droop / seg
    for i in range(seg):
        a = i * 3
        f += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
    n = len(v)
    v += [q - Vector((0, 0, 0.012)) for q in v]
    f += [tuple(i + n for i in reversed(q)) for q in f]
    return v, f


def trunk(pts, radii, n=12, flare=0.0, seed=0.0):
    v, f = tube([G(*q) for q in pts], [(r, r) for r in radii], n, up_hint=Vector((0, 1, 0)))
    out = []
    base = G(*pts[0])
    for p in v:
        h = p.z - base.z
        d = Vector((p.x - base.x, p.y - base.y, 0))
        if flare and h < flare * 2.2:
            a = math.atan2(d.y, d.x)
            k = (1 - h / (flare * 2.2)) ** 2.2
            p = p + d * k * (0.7 + 0.9 * max(0, math.cos(a * 5 + seed)) ** 1.5)
        p = p + d * 0.06 * noise.noise(Vector((d.x * 6, d.y * 6, h * 0.8 + seed)))
        out.append(p)
    return out, f


# ------------------------------------------------------------ Verdance and Haven
g1, g2, g3 = (0.10, 0.30, 0.12), (0.27, 0.6, 0.2), (0.42, 0.74, 0.24)
t = Plant()
t.add(trunk([(0, -0.3, 0), (0.05, 1.5, 0), (-0.15, 4.5, 0.1), (0.15, 8.5, 0), (0, 12.0, 0.1), (0, 14.2, 0)], [0.72, 0.62, 0.52, 0.46, 0.42, 0.25], 16, 1.3), (0.3, 0.2, 0.14), BARK, (0.46, 0.33, 0.22))
for i in range(6):
    a = i * math.tau / 6 + 0.4
    L = 3.0 + (i % 3) * 0.5
    y0 = 9.6 + (i % 3) * 1.0
    t.add(trunk([(0, y0, 0), (math.cos(a) * L * 0.5, y0 + 1.3, math.sin(a) * L * 0.5), (math.cos(a) * L, y0 + 2.6, math.sin(a) * L)], [0.24, 0.18, 0.1], 7), (0.36, 0.25, 0.17), BARK)
    t.add(leaves((math.cos(a) * L * 1.05, y0 + 3.1, math.sin(a) * L * 1.05), (2.2, 1.15, 2.2), i * 3.1), [x * 0.6 for x in g1], LEAF, [x * 0.7 for x in g2])
    t.fluff((math.cos(a) * L * 1.05, y0 + 3.1, math.sin(a) * L * 1.05), (2.6, 1.4, 2.6), g1, g3, 1.5, 64, i)
    for k in range(2):
        b = a + (k - 0.5) * 0.5
        t.add(trunk([(math.cos(b) * L * 1.2, y0 + 2.6, math.sin(b) * L * 1.2), (math.cos(b) * L * 1.22, y0 + 0.9, math.sin(b) * L * 1.2), (math.cos(b) * L * 1.2, y0 - 0.8 - k, math.sin(b) * L * 1.22)], [0.035, 0.03, 0.015], 4), (0.2, 0.42, 0.14), LEAF)
t.add(leaves((0, 14.6, 0), (2.9, 1.6, 2.9), 20.0, 24, 15), (0.09, 0.24, 0.09), LEAF, [x * 0.7 for x in g3])
t.fluff((0, 14.6, 0), (3.4, 2.0, 3.4), (0.14, 0.38, 0.14), g3, 1.6, 90, 21)
t.add(leaves((1.2, 15.6, -0.8), (1.6, 1.1, 1.6), 31.0), (0.13, 0.3, 0.1), LEAF, (0.35, 0.56, 0.2))
t.fluff((1.2, 15.6, -0.8), (2.0, 1.4, 2.0), (0.2, 0.48, 0.16), (0.5, 0.8, 0.28), 1.4, 46, 22)
t.save("canopy", view=((0, 9, 0), 30), dist=3.0)

t = Plant()
pts = [(0.018 * (i * 1.4) ** 2 * 0.72, i * 1.4 - 0.2, 0) for i in range(7)]
t.add(trunk(pts, [0.4, 0.3, 0.27, 0.25, 0.23, 0.22, 0.26], 12, 0.4), (0.4, 0.3, 0.2), BARK, (0.62, 0.5, 0.34))
top = pts[-1]
for i in range(6):
    t.add(rg("plant", (0.018 * (i * 1.4 + 0.9) ** 2 * 0.72, i * 1.4 + 0.7, 0), (0.12, 1, 0), 0.27 - i * 0.008, 0.035, 12, 4), (0.36, 0.26, 0.17), BARK)
for i in range(13):
    a = i * math.tau / 13 * 2 + (0.24 if i > 6 else 0)
    t.add(frond(G(*top), G(math.cos(a), 0, math.sin(a)), 4.4 if i < 7 else 3.4, 0.62, 2.0 if i < 7 else 1.3, 0.55 if i < 7 else 1.05, 8), (0.12, 0.4, 0.2), LEAF, (0.36, 0.74, 0.34), axis=lambda p, tp=G(*top): min(1, (p - tp).length / 3.6))
for i in range(4):
    a = i * 1.57 + 0.5
    t.add(ellipsoid(G(top[0] + math.cos(a) * 0.3, top[1] - 0.25, math.sin(a) * 0.3), (0.2, 0.2, 0.24), 10, 8), (0.9, 0.42, 0.12), STONE, (1.0, 0.68, 0.24))
t.save("palm", view=((1, 5, 0), 17), dist=1.5)

t = Plant()
for i in range(15):
    a = i * 2.399
    r = i / 15
    t.add(frond((0, 0, 0.1), (math.cos(a), math.sin(a), 0), 1.9 - r * 0.7, 0.3 - r * 0.08, 1.9 - r * 0.6, 0.95 + r * 0.35, 6, 0.4), (0.08, 0.27, 0.1), LEAF, (0.38, 0.72, 0.24), axis=lambda p: min(1, p.length / 1.7))
t.save("fern", view=((0, 0.6, 0), 5.5), dist=0.7)

t = Plant()
for c, r, sd in [((0, 0.55, 0), (1.15, 0.8, 1.1), 1), ((0.75, 0.6, 0.3), (0.75, 0.62, 0.72), 5), ((-0.62, 0.55, -0.4), (0.7, 0.58, 0.72), 9), ((0.1, 0.5, 0.8), (0.62, 0.5, 0.6), 13), ((-0.2, 1.05, 0.1), (0.62, 0.45, 0.62), 17)]:
    t.add(leaves(c, [x * 0.86 for x in r], sd, 16, 10, 0.34, 2.6, 0.7), (0.06, 0.18, 0.07), LEAF, (0.24, 0.44, 0.16))
    t.fluff(c, [x * 1.02 for x in r], (0.1, 0.3, 0.12), (0.4, 0.7, 0.26), 0.62, 38, sd, 0.7)
t.save("bush", view=((0, 0.6, 0), 5.5), dist=0.7)


def blades(n, spread, h, lean, base, tip, w=0.028, seed=1, seg=3):
    p = Plant()
    r = random.Random(seed)
    for i in range(n):
        a, d = r.random() * math.tau, spread * math.sqrt(r.random())
        c = Vector((math.cos(a) * d, math.sin(a) * d, 0))
        b = r.random() * math.tau
        fw, sd = Vector((math.cos(b), math.sin(b), 0)), Vector((-math.sin(b), math.cos(b), 0))
        hh, ln = h * r.uniform(0.6, 1.15), lean * r.uniform(0.4, 1.3)
        v, f = [], []
        for k in range(seg + 1):
            q = k / seg
            pt = c + Vector((0, 0, hh * q * (1 - 0.18 * q * ln * 2))) + fw * hh * ln * q * q
            ww = w * (1 - q) ** 0.7
            if k == seg:
                v.append(pt)
            else:
                v += [pt - sd * ww, pt + sd * ww]
        for k in range(seg - 1):
            f.append((k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2))
        f.append((seg * 2 - 2, seg * 2 - 1, seg * 2))
        k = r.uniform(0.88, 1.12)
        p.add((v, f), [x * k for x in base], LEAF, [x * k for x in tip], vary=0.0)
    return p


blades(24, 0.42, 0.52, 0.55, (0.13, 0.34, 0.1), (0.46, 0.74, 0.24)).save("grass", 0.35, 0.3, ((0, 0.25, 0), 2.4))
blades(16, 0.34, 0.6, 0.8, (0.5, 0.38, 0.2), (0.9, 0.76, 0.42), 0.02, 3).save("grass_dry", 0.35, 0.3, ((0, 0.25, 0), 2.4))
blades(20, 0.36, 0.62, 0.45, (0.12, 0.4, 0.4), (0.62, 0.95, 0.78), 0.026, 5).save("grass_mint", 0.35, 0.3, ((0, 0.25, 0), 2.4))
blades(14, 0.3, 0.5, 0.6, (0.24, 0.14, 0.34), (0.66, 0.46, 0.86), 0.024, 9).save("grass_dusk", 0.35, 0.3, ((0, 0.25, 0), 2.4))


p = blades(9, 0.3, 0.62, 0.5, (0.46, 0.36, 0.14), (0.8, 0.64, 0.28), 0.02, 21)     # Haven: a clump of ripe wheat
r = random.Random(22)
for i in range(17):
    d, a, b = 0.32 * math.sqrt(r.random()), r.random() * math.tau, r.random() * math.tau
    h, l = r.uniform(0.86, 1.08), r.uniform(0.06, 0.2)
    foot, fw = Vector((math.cos(a) * d, math.sin(a) * d, 0)), Vector((math.cos(b), math.sin(b), 0))
    pts = [foot, foot + fw * l * 0.25 + Vector((0, 0, h * 0.55)), foot + fw * l + Vector((0, 0, h)), foot + fw * (l + 0.06) + Vector((0, 0, h + 0.1)), foot + fw * (l + 0.16) + Vector((0, 0, h + 0.18))]
    v, f = tube(pts[:3], [(q, q) for q in (0.011, 0.01, 0.008)], 3, up_hint=Vector((-fw.y, fw.x, 0.1)))
    k = r.uniform(0.9, 1.12)
    p.add((v, f), (0.44 * k, 0.36 * k, 0.13 * k), LEAF, (0.84 * k, 0.66 * k, 0.3 * k), vary=0.0)
    v, f = tube(pts[2:], [(0.016, 0.016), (0.034, 0.03), (0.008, 0.008)], 5, up_hint=Vector((-fw.y, fw.x, 0.1)))
    p.add((v, f), (0.78 * k, 0.55 * k, 0.2 * k), LEAF, (1.0 * k, 0.8 * k, 0.4 * k), vary=0.0)
p.save("wheat", 0.4, 0.4, ((0, 0.55, 0), 3.2))

p = blades(20, 0.34, 1.5, 0.3, (0.12, 0.27, 0.12), (0.46, 0.66, 0.28), 0.035, 31, 4)     # The water's edge: cattails
r = random.Random(32)
for i in range(6):
    d, a, h, l = 0.26 * math.sqrt(r.random()), r.random() * math.tau, r.uniform(1.35, 1.85), r.uniform(0.02, 0.16)
    b = r.random() * math.tau
    foot, fw = Vector((math.cos(a) * d, math.sin(a) * d, 0)), Vector((math.cos(b), math.sin(b), 0))
    top = foot + fw * l + Vector((0, 0, h))
    v, f = tube([foot, foot + fw * l * 0.3 + Vector((0, 0, h * 0.55)), top], [(0.016, 0.016), (0.013, 0.013), (0.01, 0.01)], 5, up_hint=Vector((-fw.y, fw.x, 0.1)))
    p.add((v, f), (0.2, 0.34, 0.14), LEAF, (0.5, 0.6, 0.28), vary=0.0)
    up = (fw * l * 0.5 + Vector((0, 0, h * 0.5))).normalized()
    v, f = tube([top - up * 0.02, top + up * 0.03, top + up * 0.24, top + up * 0.28], [(0.014, 0.014), (0.046, 0.046), (0.044, 0.044), (0.012, 0.012)], 9, up_hint=Vector((-fw.y, fw.x, 0.1)))
    p.add((v, f), (0.3, 0.15, 0.07), LEAF, (0.44, 0.25, 0.12), vary=0.0)
    v, f = tube([top + up * 0.27, top + up * 0.42], [(0.01, 0.01), (0.003, 0.003)], 4, up_hint=Vector((-fw.y, fw.x, 0.1)))
    p.add((v, f), (0.6, 0.55, 0.3), LEAF, (0.75, 0.68, 0.4), vary=0.0)
p.save("cattail", 0.35, 0.4, ((0, 0.9, 0), 4.6))

p = Plant()     # Haven: a cabbage, its outer leaves lying open
for ring_, (n, l, w, up, droop, y) in enumerate([(7, 0.5, 0.2, 0.55, 0.9, 0.05), (6, 0.42, 0.19, 0.95, 0.5, 0.08), (5, 0.32, 0.17, 1.25, 0.1, 0.1)]):
    for i in range(n):
        a = i * math.tau / n + ring_ * 0.5
        p.add(frond(G(0, y, 0), (math.cos(a), math.sin(a), 0), l, w, droop, up, 6, -0.25, True), (0.16, 0.36, 0.2), LEAF, (0.44, 0.7, 0.4), axis=lambda q: min(1, math.hypot(q.x, q.y) / 0.42))
p.add(leaves((0, 0.24, 0), (0.19, 0.18, 0.19), 3, 16, 11, 0.12, 2.5, 0.9), (0.4, 0.62, 0.34), LEAF, (0.72, 0.88, 0.58))
p.save("cabbage", 0.7, 0.3, ((0, 0.2, 0), 2.2))

p = Plant()     # Haven: two pumpkins on a vine
for (x, z, s, sd) in ((0, 0, 0.4, 0), (0.62, 0.34, 0.26, 2)):
    v, f = ellipsoid(Vector(), (1, 1, 1), 40, 14)
    out = []
    for q in v:
        a = math.atan2(q.y, q.x)
        k = 0.88 + 0.12 * abs(math.cos(a * 5 + sd))
        dip = 1 - 0.28 * math.exp(-(math.hypot(q.x, q.y) / 0.3) ** 2)
        out.append(Vector((q.x * k * s, q.y * k * s, q.z * 0.74 * s * dip)) + G(x, s * 0.62, z))
    p.add((out, f), (0.72, 0.26, 0.06), STONE, (0.98, 0.55, 0.14))
    p.add(trunk([(x, s * 1.12, z), (x + 0.03, s * 1.3 + 0.04, z), (x + 0.1, s * 1.35 + 0.1, z + 0.03)], [0.045, 0.032, 0.036], 7), (0.3, 0.36, 0.14), LEAF)
p.add(trunk([(-0.7, 0.05, 0.5), (-0.35, 0.09, 0.55), (0.1, 0.05, 0.62), (0.5, 0.09, 0.8), (0.95, 0.04, 0.5)], [0.02, 0.026, 0.026, 0.024, 0.015], 6), (0.24, 0.4, 0.14), LEAF)
for i, (x, z) in enumerate([(-0.62, 0.5), (-0.4, -0.3), (0.2, 0.75), (0.45, -0.2), (0.95, 0.6), (-0.1, 0.55)]):
    for k in range(4):
        a = k * 1.5 + i
        p.add(frond(G(x, 0.16, z), (math.cos(a), math.sin(a), 0), 0.26, 0.13, 0.9, 0.5, 4, 0.2, True), (0.12, 0.32, 0.12), LEAF, (0.34, 0.6, 0.22), axis=lambda q, x=x, z=z: min(1, math.hypot(q.x - x, q.y + z) / 0.24))
p.save("pumpkin", 0.7, 0.4, ((0.1, 0.3, 0), 3.2))


def petals(n, y, r_, w, up, base, tip, p, rot=0.0):
    for i in range(n):
        a = i * math.tau / n + rot
        p.add(frond(G(0, y, 0), (math.cos(a), math.sin(a), 0), r_, w, 0.9, up, 4, 0.3, False), base, STONE, tip, axis=lambda q: min(1, (q - G(0, y, 0)).length / r_), vary=0.02)


p = Plant()
p.add(trunk([(0, 0, 0), (0.04, 0.6, 0.02), (0, 1.22, 0)], [0.04, 0.03, 0.035], 6), (0.16, 0.4, 0.18), LEAF)
for i in range(3):
    a = i * 2.1
    p.add(frond(G(0, 0.1 + i * 0.12, 0), (math.cos(a), math.sin(a), 0), 0.55, 0.09, 1.2, 0.9, 4, 0.3, False), (0.14, 0.4, 0.16), LEAF, (0.3, 0.62, 0.24))
petals(6, 1.22, 0.42, 0.13, 0.75, (0.7, 0.7, 0.75), (1, 1, 1), p)
petals(6, 1.24, 0.28, 0.1, 1.15, (0.85, 0.85, 0.88), (1, 1, 1), p, 0.5)
p.add(ellipsoid(G(0, 1.32, 0), (0.09, 0.09, 0.07), 8, 6), (1.0, 0.85, 0.4), STONE, (1.0, 0.97, 0.7))
p.save("flower", 0.3, 0.3, ((0, 0.8, 0), 3.4))

p = Plant()     # Calm water: lily pads round a flower
r = random.Random(41)
for i, (x, z, s_) in enumerate([(0.0, 0.0, 0.42), (0.72, 0.2, 0.34), (-0.5, 0.52, 0.3), (0.25, -0.66, 0.36), (-0.72, -0.3, 0.26), (0.62, 0.86, 0.24)]):
    turn, c = r.random() * math.tau, G(x, 0.02 + 0.006 * i, z)
    v, f = [c + Vector((0, 0, 0.006))], []
    n = 22
    for ring_, (q, lift) in enumerate(((0.55, 0.004), (0.93, 0.0), (1.0, 0.028))):
        for k in range(n + 1):
            a = turn + 0.22 + (math.tau - 0.44) * k / n
            w = q * s_ * (1 + 0.03 * math.sin(a * 5 + i))
            v.append(c + Vector((math.cos(a) * w, math.sin(a) * w, lift)))
    for k in range(n):
        f.append((0, 1 + k, 2 + k))
        for ring_ in range(2):
            b = 1 + ring_ * (n + 1) + k
            f.append((b, b + n + 1, b + n + 2, b + 1))
    k = r.uniform(0.9, 1.1)
    p.add((v, f), (0.16 * k, 0.4 * k, 0.17 * k), LEAF, (0.3 * k, 0.58 * k, 0.24 * k), axis=lambda q, c=c, s_=s_: min(1, (q - c).length / s_) ** 3, vary=0.03)
petals(9, 0.05, 0.24, 0.07, 0.55, (0.86, 0.5, 0.66), (1.0, 0.9, 0.95), p)
petals(7, 0.07, 0.17, 0.06, 0.95, (0.92, 0.6, 0.74), (1.0, 0.95, 0.98), p, 0.4)
p.add(ellipsoid(G(0, 0.12, 0), (0.05, 0.05, 0.04), 9, 6), (1.0, 0.75, 0.25), STONE, (1.0, 0.9, 0.5))
p.save("lily", 0.4, 0.2, ((0, 0.05, 0), 3.4), floor=False)

p = Plant()
for x, z, s, l in [(0, 0, 1.0, 0.06), (0.42, 0.2, 0.55, -0.12), (-0.3, 0.3, 0.4, 0.15)]:
    top = (x + l, 0.9 * s, z)
    p.add(trunk([(x, -0.05, z), (x + l * 0.3, 0.45 * s, z), top], [0.17 * s, 0.11 * s, 0.13 * s], 10), (0.78, 0.74, 0.64), STONE, (0.95, 0.93, 0.86))
    v, f = ellipsoid(Vector(), (0.52 * s, 0.52 * s, 0.4 * s), 18, 12)
    p.add(([G(*top) + Vector((q.x, q.y, q.z if q.z > 0 else q.z * 0.25)) for q in v], f), (0.12, 0.42, 0.72), STONE, (0.42, 0.85, 1.0))
    for k in range(6):
        a = k * 2.4
        e = 0.5 + 0.12 * (k % 3)
        p.add(ellipsoid(G(top[0] + math.cos(a) * math.cos(e) * 0.5 * s, top[1] + math.sin(e) * 0.4 * s, top[2] + math.sin(a) * math.cos(e) * 0.5 * s), (0.07 * s, 0.07 * s, 0.045 * s), 6, 4), (0.8, 0.96, 1.0), STONE)
p.save("mushroom", 0.6, 0.4, ((0, 0.5, 0), 3.0))


# ------------------------------------------------------------ rocks: chipped boulders
def boulder(c, r, sd, cuts=9, nu=22, nv=14, rough=0.12):
    v, f = ellipsoid(Vector(), (1, 1, 1), nu, nv)
    rr = random.Random(sd)
    planes = [(Vector((rr.gauss(0, 1), rr.gauss(0, 1), rr.gauss(0, 1))).normalized(), rr.uniform(0.62, 0.86)) for _ in range(cuts)]
    out = []
    for q in v:
        for n, d in planes:
            e = q.dot(n) - d
            if e > 0:
                q = q - n * e
        q = q * (1 + noise.noise(q * 2.6 + Vector((sd, 0, 0))) * rough)
        out.append(Vector((q.x * r[0], q.y * r[2], q.z * r[1])) + G(*c))
    return out, f


def rocks(name, lo, hi, moss=None, shapes=None):
    p = Plant()
    for i, (c, r) in enumerate(shapes or [((0, 0.3, 0), (1.35, 0.85, 1.05)), ((0.95, 0.12, 0.45), (0.65, 0.5, 0.6)), ((-0.8, 0.05, 0.6), (0.42, 0.32, 0.4))]):
        p.add(boulder(c, r, i * 7 + 3), lo, STONE, hi, vary=0.12)
    if moss:
        for i, (x, y, z, col) in enumerate(p.c):
            q = p.v[i]
            k = smoothstep(0.35, 0.75, q.z / 1.1 + noise.noise(q * 2.2) * 0.35)
            p.c[i] = tuple(a + (b - a) * k for a, b in zip((x, y, z), moss)) + (LEAF if k > 0.5 else STONE,)
    p.save(name, 0.8, 0.7, ((0, 0.4, 0), 5.0))


rocks("rock", (0.3, 0.3, 0.29), (0.6, 0.6, 0.56), (0.3, 0.54, 0.2))
rocks("rock_bare", (0.55, 0.55, 0.55), (1.0, 1.0, 1.0))
peb = [((math.cos(i * 2.4) * (0.1 + i * 0.075), 0.02, math.sin(i * 2.4) * (0.1 + i * 0.075)), (0.1 + 0.05 * ((i * 7) % 3), 0.06 + 0.02 * (i % 3), 0.09 + 0.04 * ((i * 5) % 3))) for i in range(9)]
p = Plant()
for i, (c, r) in enumerate(peb):
    p.add(boulder(c, r, i + 40, 5, 9, 6), (0.6, 0.6, 0.6), STONE, (1, 1, 1), vary=0.15)
p.save("pebbles", 0.6, 0.2, ((0, 0.1, 0), 2.4))


# ------------------------------------------------------------ other worlds
p = Plant()     # Tessaly: a snow-laden pine
p.add(trunk([(0, -0.2, 0), (0, 3, 0), (0.05, 7.6, 0)], [0.34, 0.24, 0.05], 9, 0.4), (0.26, 0.18, 0.15), BARK, (0.4, 0.3, 0.24))
for k in range(7):
    y = 1.5 + k * 0.92
    R = 2.35 * (1 - k / 7.6)
    n = 9
    v, f = [], []
    rows = [(0.08, 0.95), (0.55, 0.42), (1.0, -0.18), (0.86, -0.24), (0.1, 0.2)]
    N = n * 4
    for rr, dy in rows:
        for i in range(N):
            a = i * math.tau / N + k * 0.7
            tooth = 1.0 + 0.2 * (1 if i % 4 == 0 else (-0.1 if i % 2 else -0.6)) * rr
            v.append(G(math.cos(a) * R * rr * tooth, y + dy * (0.55 + 0.1 * R) - (0.16 if i % 4 == 0 else 0) * rr, math.sin(a) * R * rr * tooth))
    for j in range(len(rows) - 1):
        for i in range(N):
            f.append((j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i))
    b0 = len(p.v)
    p.add((v, f), (0.1, 0.26, 0.25), LEAF, (0.16, 0.38, 0.34))
    for i in range(len(v)):
        q = p.v[b0 + i]
        if i < N * 2 or (i < N * 3 and noise.noise(q * 1.6) > 0.05):
            p.c[b0 + i] = (0.86, 0.93, 1.0, STONE)
p.save("pine", 0.7, 1.2, ((0, 4, 0), 14))

p = Plant()     # Solenne: an armed, ribbed cactus in flower
for pts, r in [([(0, -0.1, 0), (0, 1.6, 0), (0.05, 3.1, 0), (0.05, 3.5, 0)], [0.34, 0.4, 0.33, 0.06]), ([(0.25, 1.3, 0), (0.85, 1.4, 0), (1.0, 1.9, 0), (1.0, 2.5, 0), (1.0, 2.75, 0)], [0.18, 0.22, 0.23, 0.2, 0.04]), ([(-0.25, 1.7, 0.05), (-0.75, 1.75, 0.1), (-0.88, 2.2, 0.1), (-0.88, 2.9, 0.1), (-0.88, 3.15, 0.1)], [0.17, 0.2, 0.21, 0.19, 0.04])]:
    P_ = [G(*q) for q in pts]
    v, f = tube(P_, [(q, q) for q in r], 28, up_hint=Vector((0, 1, 0)))
    v = [q if i >= len(P_) * 28 else (P_[i // 28] + (q - P_[i // 28]) * (1.08 if i % 4 == 0 else (0.86 if i % 4 == 2 else 0.97))) for i, q in enumerate(v)]
    p.add((v, f), (0.2, 0.42, 0.24), LEAF, (0.42, 0.68, 0.36))
    for k in range(3):
        a = k * 2.1
        p.add(ellipsoid(G(pts[-1][0] + math.cos(a) * 0.1, pts[-1][1] - 0.02, pts[-1][2] + math.sin(a) * 0.1), (0.1, 0.1, 0.11), 7, 5), (0.95, 0.35, 0.45), STONE, (1.0, 0.7, 0.55))
p.save("cactus", 0.7, 0.6, ((0, 1.7, 0), 8))

p = Plant()     # Kaldra: a wind-bent copper-leaf tree
p.add(trunk([(0, -0.2, 0), (0.15, 1.4, 0), (0.1, 2.8, 0.1), (0.7, 4.2, 0)], [0.34, 0.25, 0.2, 0.14], 10, 0.5), (0.24, 0.15, 0.13), BARK, (0.42, 0.27, 0.2))
p.add(trunk([(0.12, 2.5, 0.05), (-0.8, 3.5, 0.3), (-1.4, 4.1, 0.3)], [0.15, 0.11, 0.06], 7), (0.36, 0.23, 0.18), BARK)
for c, r, sd in [((0.9, 4.5, 0), (1.7, 0.75, 1.5), 2), ((-1.4, 4.4, 0.3), (1.2, 0.6, 1.1), 6), ((0.2, 5.1, -0.4), (1.15, 0.6, 1.1), 11), ((2.0, 4.2, 0.4), (0.85, 0.45, 0.8), 15)]:
    p.add(leaves(c, [x * 0.84 for x in r], sd, 18, 11, 0.32, 2.5), (0.3, 0.09, 0.04), LEAF, (0.66, 0.32, 0.1))
    p.fluff(c, [x * 1.05 for x in r], (0.55, 0.17, 0.07), (1.0, 0.54, 0.18), 0.95, 54, sd)
p.save("copperleaf", 0.7, 1.2, ((0.2, 3, 0), 11))

p = Plant()     # Seren: a porcelain-barked blossom tree
p.add(trunk([(0, -0.2, 0), (-0.2, 1.8, 0.1), (0.2, 3.6, 0), (0, 5.2, 0)], [0.4, 0.28, 0.24, 0.12], 12, 0.6), (0.7, 0.68, 0.72), BARK, (0.95, 0.94, 0.95))
for i in range(5):
    a = i * 1.257
    L = 1.9
    p.add(trunk([(0.1, 3.4 + (i % 2) * 0.5, 0), (math.cos(a) * L * 0.6, 4.6, math.sin(a) * L * 0.6), (math.cos(a) * L, 5.3, math.sin(a) * L)], [0.15, 0.1, 0.05], 6), (0.88, 0.86, 0.9), BARK)
    p.add(leaves((math.cos(a) * L * 1.1, 5.6, math.sin(a) * L * 1.1), (1.3, 0.76, 1.3), i * 4 + 1, 17, 11, 0.32, 2.6), (0.16, 0.36, 0.33) if i % 2 else (0.58, 0.28, 0.4), LEAF, (0.42, 0.68, 0.55) if i % 2 else (0.75, 0.56, 0.62))
    p.fluff((math.cos(a) * L * 1.1, 5.6, math.sin(a) * L * 1.1), (1.55, 0.95, 1.55), (0.24, 0.55, 0.5) if i % 2 else (0.85, 0.42, 0.58), (0.6, 0.95, 0.78) if i % 2 else (1.0, 0.78, 0.84), 0.85, 56, i)
p.add(leaves((0, 6.5, 0), (1.55, 0.9, 1.55), 40, 18, 11, 0.32, 2.6), (0.58, 0.3, 0.42), LEAF, (0.76, 0.62, 0.66))
p.fluff((0, 6.5, 0), (1.85, 1.1, 1.85), (0.85, 0.45, 0.6), (1.0, 0.84, 0.88), 0.9, 70, 9)
p.save("blossom", 0.6, 1.5, ((0, 3.8, 0), 14))

p = Plant()     # Oriel: branching coral
rr = random.Random(4)
for i in range(7):
    a = i * 0.9
    d = Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)).normalized()
    base = Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, -0.05))
    m = base + d * 0.8
    p.add(tube([base, base + d * 0.45, m], [(0.12, 0.12), (0.1, 0.1), (0.08, 0.08)], 8), (0.85, 0.3, 0.4), STONE, (1.0, 0.55, 0.5))
    for k in range(3):
        e = (d + Vector((rr.uniform(-0.7, 0.7), rr.uniform(-0.7, 0.7), 0.4))).normalized()
        p.add(tube([m, m + e * 0.35, m + e * 0.6], [(0.075, 0.075), (0.065, 0.065), (0.05, 0.05)], 7), (1.0, 0.5, 0.48), STONE, (1.0, 0.82, 0.72))
        p.add(ellipsoid(m + e * 0.6, (0.062, 0.062, 0.062), 7, 5), (1.0, 0.86, 0.78), STONE)
p.save("coral", 0.65, 0.5, ((0, 0.7, 0), 4.2))

p = Plant()     # Embrys: basalt columns
for i, (x, z, h) in enumerate([(0, 0, 2.6), (0.62, 0.1, 1.9), (0.28, 0.58, 1.5), (-0.55, 0.3, 2.1), (-0.35, -0.5, 1.2), (0.4, -0.55, 2.2), (0.95, -0.45, 0.9), (-1.0, -0.2, 0.7)]):
    v, f = tube([G(x, -0.3, z), G(x, h - 0.05, z), G(x, h, z)], [(0.34, 0.34), (0.33, 0.33), (0.29, 0.29)], 6)
    p.add((v, f), (0.17, 0.13, 0.14), STONE, (0.42, 0.34, 0.35), vary=0.1)
p.save("basalt", 0.8, 0.8, ((0, 1, 0), 6.5))

p = Plant()     # Meridian: a twilight bulb plant with a lit heart
for i in range(9):
    a = i * 2.399
    p.add(frond((0, 0, 0.05), (math.cos(a), math.sin(a), 0), 0.95, 0.13, 1.0, 1.15, 5, 0.35, False), (0.16, 0.1, 0.24), LEAF, (0.55, 0.4, 0.75), axis=lambda q: min(1, q.length / 0.9))
p.add(ellipsoid(G(0, 0.42, 0), (0.17, 0.17, 0.24), 12, 9), (0.75, 0.45, 1.0), STONE, (1.0, 0.85, 1.0))
p.save("duskbulb", 0.5, 0.4, ((0, 0.4, 0), 3.4))
