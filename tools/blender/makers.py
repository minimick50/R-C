"""The Makers' architecture for Seren (assets/models/makers/*.glb), sculpted: porcelain that grew rather than being built, with
gold inlay and teal light. Sizes are in metres and match the colliders in scripts/world/garden.gd.

Run:  python makers.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import sculpt  # noqa: E402
from sculpt import V, ball, blade, cap, chain, disc, ell, hoop, mirror, noise, points, smax, smin, solid, step  # noqa: E402

OUT = sys.argv[1]
PREV = sys.argv[2] if len(sys.argv) > 2 else ""
reset()
material("enamel_porcelain", (0.83, 0.81, 0.76), 0.35, 0.05)
material("stone_pale", (0.60, 0.57, 0.50), 0.7, 0.0)
material("brass_gold", (0.75, 0.50, 0.18), 0.3, 0.85)
material("glow_teal", (0.35, 1.0, 0.85), 0.2, 0.0, 2.4)
material("bark_pale", (0.52, 0.46, 0.40), 0.85, 0.0)


def polar(P):
    return np.arctan2(P[:, 1], P[:, 0]), np.hypot(P[:, 0], P[:, 1])


def save(name, parts, dist, target, ao=0.6):
    obs = [solid("%s_%d" % (name, i), *p) for i, p in enumerate(parts)]
    ob = join(obs, name)
    bake_ao([ob], samples=24, distance=ao)
    p = points(ob)
    sculpt.colour(ob, sculpt.read_ao(ob), np.array(edge_mask(ob.data)) * 0.5, np.zeros(len(p)))
    sculpt.rest_uv(ob)
    if PREV:
        os.makedirs(PREV, exist_ok=True)
        preview(os.path.join(PREV, "mk_%s.png" % name), target=Vector(target), dist=dist, yaw=-28, height=dist * 0.12, res=(420, 480))
    export(os.path.join(OUT, name + ".glb"), [ob])
    print(name, len(ob.data.polygons))
    bpy.data.objects.remove(ob)


# ------------------------------------------------------------ arch: two horns that lean together, 6 m apart and 7.8 m high
A = (V(-4.2, -1.0, -0.2), V(4.2, 1.0, 9.2))


def horn(m):
    pts = [(3.0, 0, -0.1), (3.02, 0, 2.0), (2.95, 0, 4.4), (2.45, 0, 6.3), (1.35, 0, 7.45), (0.0, 0, 7.85)]
    r = [0.62, 0.46, 0.38, 0.36, 0.34, 0.36]
    d = chain(m, pts, r, 0.5)
    tip = chain(m, [(2.55, 0, 6.2), (2.95, 0, 7.4), (2.75, 0, 8.5)], [0.30, 0.19, 0.03], 0.2)
    return smin(d, tip, 0.35)


def arch(P):
    m = mirror(P)
    a = np.arctan2(m[:, 1], m[:, 0] - 3.0 + 0.9 * step(4.5, 7.8, m[:, 2]))
    d = horn(m) + 0.035 * np.cos(a * 6 + m[:, 2] * 0.9) * step(0.4, 1.4, m[:, 2])
    foot = ell(m, (3.0, 0, 0.0), (0.98, 0.98, 0.55))
    petals = 0.10 * np.abs(np.sin(np.arctan2(m[:, 1], m[:, 0] - 3.0) * 4))
    return smin(d, foot + petals, 0.18)


def arch_gold(P):
    m = mirror(P)
    a = np.arctan2(m[:, 1], m[:, 0] - 3.0)
    vine = smax(np.abs(horn(m) - 0.03) - 0.035, np.abs(np.sin(a * 0.5 + m[:, 2] * 0.95)) * 0.42 - 0.055, 0.03)
    vine = smax(vine, np.maximum(0.9 - m[:, 2], m[:, 2] - 6.4), 0.05)
    d = np.minimum(vine, hoop(m, (3.02, 0, 0.72), (0, 0, 1), 0.57, 0.07, 0.10))
    d = np.minimum(d, hoop(m, (2.62, 0, 5.95), (-0.45, 0, 1), 0.42, 0.06, 0.10))
    frame = hoop(P, (0, 0, 8.05), (0, 1, 0), 0.50, 0.075, 0.12)
    fin, _ = blade(P, [(0, 0, 8.5), (0, 0, 8.85), (0, 0, 9.15)], [0.10, 0.07, 0.01], [0.05, 0.04, 0.01], (1, 0, 0))
    return np.minimum(d, np.minimum(frame, fin))


save("arch", [(arch, *A, 0.075, 6500, "enamel_porcelain"), (arch_gold, *A, 0.045, 4200, "brass_gold"), (lambda P: ell(P, (0, 0, 8.05), (0.42, 0.24, 0.42)), V(-0.6, -0.4, 7.4), V(0.6, 0.4, 8.7), 0.05, 400, "glow_teal")], 15.0, (0, 0, 4.2), 1.2)

# ------------------------------------------------------------ fountain, 3.4 m across its rim
F = (V(-3.9, -3.9, -0.1), V(3.9, 3.9, 4.4))


def basin(P):
    a, r = polar(P)
    z = P[:, 2]
    lobes = 0.13 * np.abs(np.cos(a * 6))
    out = 2.75 + 0.62 * step(0.0, 0.78, z) - lobes * step(0.1, 0.7, z)
    d = smax((r - out) * 0.85, np.maximum(-z, z - 0.80 - 0.09 * np.abs(np.cos(a * 6))), 0.09)
    d = smax(d, -smax(r - 2.85 + lobes, 0.42 - z, 0.12), 0.08)
    stem = chain(P, [(0, 0, 0.1), (0, 0, 0.9), (0, 0, 1.7), (0, 0, 2.3)], [0.72, 0.34, 0.24, 0.34], 0.4) + 0.03 * np.cos(a * 8 + z * 2.4)
    bowl = smax(np.abs(ell(P, (0, 0, 2.62), (1.22 - 0.08 * 1, 1.14, 0.62)) + 0.05 * np.abs(np.cos(a * 4))) - 0.055, z - 2.50, 0.05)
    bud = np.full(len(P), 1e9)
    for k in range(5):
        t = k * 2 * math.pi / 5
        c, s = math.cos(t), math.sin(t)
        bud = np.minimum(bud, blade(P, [(0.12 * c, 0.12 * s, 2.35), (0.42 * c, 0.42 * s, 2.85), (0.50 * c, 0.50 * s, 3.35), (0.34 * c, 0.34 * s, 3.85)], [0.16, 0.27, 0.22, 0.02], [0.085, 0.08, 0.07, 0.05], (-s, c, 0))[0])
    return np.minimum(smin(smin(d, stem, 0.25), bowl, 0.12), bud)


def basin_gold(P):
    a, r = polar(P)
    z = P[:, 2]
    top = 0.83 + 0.09 * np.abs(np.cos(a * 6))
    rim = np.sqrt((r - 3.18 + 0.13 * np.abs(np.cos(a * 6))) ** 2 + (z - top) ** 2) - 0.075
    d = np.minimum(rim, hoop(P, (0, 0, 1.62), (0, 0, 1), 0.27, 0.05, 0.08))
    lip = np.sqrt((r - 1.17 + 0.05 * np.abs(np.cos(a * 4))) ** 2 + (z - 2.52) ** 2) - 0.05
    return np.minimum(d, lip)


save("fountain", [(basin, *F, 0.062, 9500, "enamel_porcelain"), (basin_gold, *F, 0.05, 4200, "brass_gold"), (lambda P: ell(P, (0, 0, 3.15), (0.33, 0.33, 0.42)), V(-0.5, -0.5, 2.6), V(0.5, 0.5, 3.7), 0.05, 400, "glow_teal")], 11.0, (0, 0, 1.6), 1.0)

# ------------------------------------------------------------ lamp post, 3 m
Lp = (V(-0.7, -0.7, -0.05), V(0.7, 0.7, 3.5))


def lamp(P):
    a, r = polar(P)
    d = chain(P, [(0, 0, 0.0), (0, 0, 0.5), (0.02, 0, 1.5), (0.06, 0, 2.3), (0.20, 0, 2.75), (0.36, 0, 2.86)], [0.17, 0.085, 0.06, 0.05, 0.045, 0.03], 0.1) + 0.008 * np.cos(a * 6 + P[:, 2] * 5)
    foot = ell(P, (0, 0, 0.0), (0.32, 0.32, 0.14)) + 0.03 * np.abs(np.sin(a * 3))
    hood = np.full(len(P), 1e9)
    for k in range(5):
        t = k * 2 * math.pi / 5
        c, s = math.cos(t), math.sin(t)
        hood = np.minimum(hood, blade(P, [(0.36, 0, 2.86), (0.36 + 0.15 * c, 0.15 * s, 2.78), (0.36 + 0.21 * c, 0.21 * s, 2.58), (0.36 + 0.24 * c, 0.24 * s, 2.40)], [0.03, 0.085, 0.075, 0.008], [0.028, 0.026, 0.024, 0.018], (-s, c, 0))[0])
    return smin(smin(d, foot, 0.08), hood, 0.03)


save("lamp", [(lamp, *Lp, 0.019, 3600, "enamel_porcelain"), (lambda P: np.minimum(hoop(P, (0, 0, 0.42), (0, 0, 1), 0.10, 0.02, 0.03), np.minimum(hoop(P, (0.045, 0, 2.05), (0, 0, 1), 0.06, 0.016, 0.025), ball(P, (0.36, 0, 2.90), 0.045))), *Lp, 0.02, 700, "brass_gold"),
              (lambda P: ell(P, (0.36, 0, 2.58), (0.115, 0.115, 0.15)), V(0.1, -0.3, 2.3), V(0.6, 0.3, 2.9), 0.02, 300, "glow_teal")], 5.2, (0.1, 0, 1.6), 0.3)

# ------------------------------------------------------------ bloom spire: the stalk (13 m), and one petal hinged at its foot
Sp = (V(-3.9, -3.9, -0.1), V(3.9, 3.9, 13.9))


def spire(P):
    a, r = polar(P)
    z = P[:, 2]
    d = chain(P, [(0, 0, 0.2), (0, 0, 2.2), (0, 0, 7.0), (0, 0, 11.4), (0, 0, 13.1)], [2.0, 1.25, 0.86, 0.82, 1.25], 1.0) + 0.10 * np.cos(a * 6 + z * 0.42)
    base = smax((r - 3.25 + 0.26 * np.abs(np.sin(a * 5))) * 0.9, np.maximum(-z, z - 0.95), 0.12)
    leaf = np.full(len(P), 1e9)
    for k in range(6):
        t = k * 2 * math.pi / 6
        c, s = math.cos(t), math.sin(t)
        leaf = np.minimum(leaf, blade(P, [(2.1 * c, 2.1 * s, 0.6), (2.3 * c, 2.3 * s, 1.6), (1.75 * c, 1.75 * s, 2.9), (1.45 * c, 1.45 * s, 4.1)], [0.75, 0.82, 0.55, 0.05], [0.22, 0.21, 0.18, 0.12], (-s, c, 0))[0])
    return smin(smin(d, base, 0.5), leaf, 0.12)


def spire_gold(P):
    a, r = polar(P)
    z = P[:, 2]
    core = chain(P, [(0, 0, 0.2), (0, 0, 2.2), (0, 0, 7.0), (0, 0, 11.4), (0, 0, 13.1)], [2.0, 1.25, 0.86, 0.82, 1.25], 1.0) + 0.10 * np.cos(a * 6 + z * 0.42)
    vine = smax(np.abs(core - 0.04) - 0.06, np.abs(np.sin(a * 1.0 + z * 0.55)) * 0.9 - 0.075, 0.05)
    vine = smax(vine, np.maximum(3.6 - z, z - 12.0), 0.1)
    d = np.minimum(vine, np.sqrt((r - 3.26 + 0.26 * np.abs(np.sin(a * 5))) ** 2 + (z - 0.93) ** 2) - 0.085)
    return np.minimum(d, hoop(P, (0, 0, 12.5), (0, 0, 1), 1.12, 0.10, 0.16))


save("spire", [(spire, *Sp, 0.115, 9000, "enamel_porcelain"), (spire_gold, *Sp, 0.075, 6000, "brass_gold")], 26.0, (0, 0, 6.5), 2.0)

PB = (V(-1.1, -1.4, -0.4), V(1.1, 0.7, 4.0))


def petal_path(k):
    return [(0, 0, -0.2), (0, -0.42 * k, 0.9), (0, -0.38 * k, 2.1), (0, 0.02, 3.1), (0, 0.42, 3.75)]


def petal(P):
    d, u = blade(P, petal_path(1.0), [0.34, 0.80, 0.86, 0.52, 0.03], [0.13, 0.12, 0.10, 0.07, 0.03], (1, 0, 0))
    return d + 0.022 * np.cos(P[:, 0] * 16) * step(0.1, 0.3, u)


def petal_gold(P):
    d, u = blade(P, petal_path(1.0), [0.34, 0.80, 0.86, 0.52, 0.03], [0.13, 0.12, 0.10, 0.07, 0.03], (1, 0, 0))
    w = np.interp(u, np.linspace(0, 1, 5), [0.34, 0.80, 0.86, 0.52, 0.03])
    edge = smax(d - 0.03, np.abs(np.abs(P[:, 0]) - w * 0.93) - 0.055, 0.02)
    rib = smax(d - 0.035, np.abs(P[:, 0]) - 0.045, 0.02)
    return np.minimum(edge, smax(rib, u - 0.8, 0.05))


save("petal", [(petal, *PB, 0.045, 1800, "enamel_porcelain"), (petal_gold, *PB, 0.034, 1500, "brass_gold")], 7.0, (0, 0, 1.8), 0.6)

# ------------------------------------------------------------ the Heartseed's trunk: 30 m of twisted roots that open into boughs
H = (V(-9.5, -9.5, -1.2), V(9.5, 9.5, 33.5))


def heart(P):
    d = np.full(len(P), 1e9)
    for k in range(7):
        t0 = k * 2 * math.pi / 7
        pts, rad = [], []
        for i in range(11):
            u = i / 10
            z = -0.8 + 33.0 * u
            tw = t0 + 2.1 * u
            if u < 0.2:
                r = 7.4 * (1 - u / 0.2) ** 1.7 + 2.15
            elif u < 0.72:
                r = 2.15 - 0.55 * math.sin((u - 0.2) / 0.52 * math.pi)
            else:
                r = 2.15 + 6.2 * ((u - 0.72) / 0.28) ** 1.35
            pts.append((math.cos(tw) * r, math.sin(tw) * r, z if u < 0.72 else -0.8 + 33.0 * (0.72 + (u - 0.72) * 0.92)))
            rad.append(max(0.34, 1.32 - 0.25 * u - (0.75 * max(0.0, 1 - u / 0.16)) - 1.0 * max(0.0, (u - 0.72) / 0.28)))
        d = smin(d, chain(P, pts, rad, 0.7), 0.75)
    # a hollow at the front where the seed hangs
    d = smax(d, -ell(P, (0, -2.2, 6.6), (1.6, 2.6, 2.5)), 0.7)
    a, r = polar(P)
    return d + 0.10 * np.sin(a * 13 - P[:, 2] * 0.85 + 2.5 * noise(P, 0.35)) + 0.10 * noise(P, 1.3)


save("heart", [(heart, *H, 0.24, 15000, "bark_pale")], 66.0, (0, 0, 16.0), 4.0)
