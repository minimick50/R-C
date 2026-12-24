"""The great rocks of the flying levels: big enough to fly round, under, and through (assets/models/space/giant_*.glb).
Run:  python giants.py <out_dir> [preview_dir]

Each is a crowd of balls melted together and weathered. The same balls, written to scripts/flight/giant_shapes.gd, are what the
ship, the shots and the enemy pilots steer by, so what you see is what you can hit. Measures are metres; Godot axes.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import sculpt  # noqa: E402
from sculpt import V, noise, smin, solid, ahead  # noqa: E402
import numpy as np  # noqa: E402
from scipy.spatial import cKDTree  # noqa: E402
from scipy.sparse import coo_matrix  # noqa: E402
from scipy.sparse.csgraph import connected_components  # noqa: E402

OUT, PREV = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random(41)


def arch():
    out = []
    for k in range(20):
        a = math.tau * k / 20
        thick = 25 + 9 * math.sin(a * 2.0 + 0.6) + 5 * math.sin(a * 5.0)
        far = 82 + 7 * math.sin(a * 3.0 + 1.0)
        out.append((math.cos(a) * far * 1.08, math.sin(a) * far, 10 * math.sin(a * 2.0), thick))
    out += [(-52, -104, 8, 36), (20, -118, -6, 40), (74, -92, 4, 30), (110, 40, 0, 30)]
    return out, [[(0, 0, -95), (0, 0, 95)]]


HOLES = [(0.12, 0.05, 1.0), (-0.1, 0.12, -1.0), (0.95, 0.35, 0.1), (-0.5, 0.85, 0.2)]


def hollow():
    out = []
    n = 96
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - y * y)
        a = i * math.pi * (3 - math.sqrt(5))
        d = V(math.cos(a) * r, y, math.sin(a) * r)
        if any(math.acos(min(1, float(d @ V(*h)) / float(np.linalg.norm(V(*h))))) < w for h, w in zip(HOLES, (0.56, 0.56, 0.46, 0.42))):
            continue
        far = 104 + 5 * math.sin(i * 2.4)
        out.append((*(d * far), 25 + 4 * math.sin(i * 1.7)))
    way = [tuple(V(*h) / np.linalg.norm(V(*h)) * 170) for h in HOLES]
    return out, [[way[1], (0, 0, 0), way[0]], [way[2], (0, 0, 0), way[3]]]


def _bore(t):
    return V(40 * math.sin(t * math.tau * 0.75), 20 * math.sin(t * math.tau * 0.5 + 0.5) - 8, -190 + 380 * t)


def tunnel():
    out = []
    rows = 14
    for i in range(rows):
        t = i / (rows - 1)
        c = _bore(t)
        for k in range(11):
            a = math.tau * (k + 0.5 * (i % 2)) / 11
            # Windows: the roof has fallen in here and there
            if (3 < i < 7 and 1.0 < a < 2.4) or (9 < i < 12 and (a < 0.5 or a > 5.4)):
                continue
            far = 64 + 4 * math.sin(i * 2.0 + k)
            out.append((c[0] + math.cos(a) * far, c[1] + math.sin(a) * far, c[2] + 5 * math.sin(k * 3.0 + i), 23 + 4 * math.sin(i * 1.3 + k * 2.1)))
    return out, [[tuple(_bore(t)) for t in (-0.12, 0.0, 0.17, 0.33, 0.5, 0.67, 0.83, 1.0, 1.12)]]


def split():
    out = []
    for s in (-1, 1):
        for k in range(9):
            y = -70 + 70 * (k % 3)
            z = -72 + 72 * (k // 3)
            r = 40 + 8 * math.sin(k * 2.3 + s)
            out.append((s * (31 + r + 6 * math.sin(k * 1.1 + s)), y * (1.0 if s > 0 else 0.86), z, r))
        out.append((s * 118, 10 * s, 14, 46))
    out += [(0, -118, 10, 34), (4, -112, -46, 26), (-6, -122, 62, 28)]
    return out, [[(0, 10, -170), (0, -10, 0), (0, 14, 170)]]


def spindle():
    out = []
    for k in range(15):
        t = k / 14
        r = 7 + 40 * math.sin(math.pi * min(1.0, t * 1.06 + 0.02)) ** 1.3 * (0.8 + 0.2 * math.sin(k * 2.2))
        out.append((16 * math.sin(k * 0.8), -165 + 330 * t, 14 * math.cos(k * 1.1), max(6.0, r)))
    out += [(44, -20, 10, 26), (-40, 34, -12, 24), (20, 70, 36, 18)]
    return out, []


def crag():
    out = [(0, 0, 0, 74), (58, 22, 20, 50), (-62, -14, 10, 52), (10, 60, -24, 44), (-8, -58, 26, 46), (30, -30, -58, 44), (-34, 26, 60, 42), (92, -10, -6, 30)]
    return out, []


# name: (shape, how finely it is first skinned, triangles)
KINDS = {"arch": (arch, 3.4, 7000), "hollow": (hollow, 3.6, 9500), "tunnel": (tunnel, 4.0, 11000), "split": (split, 4.0, 7000),
    "spindle": (spindle, 3.4, 5000), "crag": (crag, 3.4, 5000)}


def field(balls, seed):
    B = np.array([(x, -z, y, r) for x, y, z, r in balls])
    rng = random.Random(seed)
    pits = []
    for k in range(int(5 + len(balls) * 0.12)):
        b = B[rng.randrange(len(B))]
        d = V(rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))
        d /= np.linalg.norm(d)
        r = rng.uniform(0.25, 0.5) * b[3] + 3.0
        pits.append((b[:3] + d * (b[3] + r * 0.5), r))
    melt = 24.0
    box = np.concatenate([B[:, :3] - 60, B[:, :3] + 60])
    lo, hi = box.min(axis=0), box.max(axis=0)
    marks = {}
    for size, lean in ((66.0, 0.30), (27.0, 0.13)):
        r2 = np.random.default_rng(seed * 100 + int(size))
        n = max(8, int(np.prod((hi - lo) / size)))
        marks[size] = (cKDTree(r2.uniform(lo, hi, (n, 3))), r2.normal(0, lean, (n, 3)), r2.normal(0, size * 0.04, n))

    def f(P):
        d = np.full(len(P), 1e9)
        for b in B:
            d = smin(d, np.linalg.norm(P - b[:3], axis=1) - b[3], melt)
        d += melt * 0.17
        near = np.abs(d) < 34.0
        p = P[near]
        e = d[near]
        w = p + 5.0 * np.stack([noise(p + 11.0, 0.03), noise(p + 57.0, 0.03), noise(p + 83.0, 0.03)], axis=1)
        for tree, tilt, lift in marks.values():
            _, k = tree.query(w)
            e = e + np.clip(np.einsum("ij,ij->i", p - tree.data[k], tilt[k]), -9.0, 9.0) + lift[k]
        e = e + 2.4 * noise(p, 0.05) + 0.5 * noise(p, 0.17)
        for c, r in pits:
            q = np.linalg.norm(p - c, axis=1)
            e = np.maximum(e, (r - q) * 0.9)
            e = e - 1.8 * np.exp(-((q - r * 1.06) / (0.2 * r + 0.8)) ** 2) * (np.abs(e) < 6.0)
        d[near] = e
        return d
    return f


reset()
paint(rock_cliff=((0.55, 0.53, 0.5), 0.95, 0))
made = {}
jobs = {}
for i, (name, (shape, cell, tris)) in enumerate(KINDS.items()):
    balls, ways = shape()
    made[name] = (balls, ways)
    B = np.array([(x, -z, y, r) for x, y, z, r in balls])
    lo = (B[:, :3] - B[:, 3:]).min(axis=0) - 16.0
    hi = (B[:, :3] + B[:, 3:]).max(axis=0) + 16.0
    jobs[name] = (field(balls, i + 1), tuple(lo), tuple(hi), cell)
ahead(jobs)


def whole(v, f):
    """Only the biggest piece: no chips left hanging in space."""
    n, part = connected_components(coo_matrix((np.ones(len(f) * 2), (np.concatenate([f[:, 0], f[:, 1]]), np.concatenate([f[:, 1], f[:, 2]]))), shape=(len(v),) * 2))
    keep = part == np.bincount(part).argmax()
    to = np.cumsum(keep) - 1
    return v[keep], to[f[keep[f[:, 0]]]]


for name in KINDS:
    sculpt._ready[name] = whole(*sculpt._ready[name])
for name, (shape, cell, tris) in KINDS.items():
    f, lo, hi, _ = jobs[name]
    ob = solid(name, f, lo, hi, cell, tris, "rock_cliff", settle_it=False)
    ob.data.set_sharp_from_angle(angle=math.radians(38))
    finish([ob], samples=20, distance=60.0)
    if PREV:
        os.makedirs(PREV, exist_ok=True)
        preview(os.path.join(PREV, f"giant_{name}.png"), target=G(0, 0, 0), dist=640, yaw=-32, height=0.3, res=(640, 480))
    export(f"{OUT}/giant_{name}.glb", [ob])
    print(name, "DONE", len(ob.data.polygons), "triangles", len(made[name][0]), "balls", flush=True)
    bpy.data.objects.remove(ob)

with open(os.path.join(HERE, "../../scripts/flight/giant_shapes.gd"), "w") as out:
    num = lambda v: ("%.1f" % v)
    out.write("class_name GiantShapes\nextends RefCounted\n## The balls each great rock is made of, [x, y, z, radius, …] in metres, and the ways through it. "
        "Written by tools/blender/giants.py.\n\n")
    for kind, name in ((0, "BALLS"), (1, "WAYS")):
        out.write("const %s := {\n" % name)
        for k, v in made.items():
            if kind == 0:
                row = ", ".join(num(c) for b in v[0] for c in b)
                out.write('\t"%s": [' % k)
                line = ""
                for part in row.split(" "):
                    if len(line) + len(part) > 140:
                        out.write(line.rstrip() + "\n\t\t")
                        line = ""
                    line += part + " "
                out.write(line.rstrip() + "],\n")
            else:
                out.write('\t"%s": [%s],\n' % (k, ", ".join("[" + ", ".join("Vector3(%s)" % ", ".join(num(c) for c in p) for p in w) + "]" for w in v[1])))
        out.write("}\n")
