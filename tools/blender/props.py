"""Builds the everyday props that every world shares: crates, lamps, stalls, tents, benches, domes (assets/models/props/*.glb).
Sizes match the collision that the level code already gives them.  Run:  python props.py <out_dir> [preview_dir] [name ...]
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
os.makedirs(OUT, exist_ok=True)
reset()
paint(paint_body=((0.95, 0.72, 0.15), 0.45, 0.2), paint_cloth2=((0.94, 0.9, 0.8), 0.6, 0), metal_frame=((0.36, 0.38, 0.42), 0.4, 0.8), dark_trim=((0.1, 0.1, 0.12), 0.55, 0.2), steel_edge=((0.62, 0.64, 0.68), 0.35, 0.85),
      wood_plank=((0.56, 0.38, 0.22), 0.8, 0), planks_dark=((0.34, 0.22, 0.13), 0.85, 0), brass_band=((0.84, 0.62, 0.28), 0.3, 0.9), canvas_main=((0.82, 0.72, 0.5), 0.92, 0), canvas_white=((0.94, 0.9, 0.8), 0.92, 0),
      cloth_rope=((0.86, 0.76, 0.54), 0.9, 0), glow_lamp=((1.0, 0.8, 0.5), 0.2, 0, 3.0), glow_pad=((0.3, 0.95, 1.0), 0.2, 0, 2.5), bone_coral=((0.96, 0.94, 0.9), 0.55, 0), bone_shell=((0.95, 0.78, 0.76), 0.5, 0),
      enamel_shell=((0.95, 0.94, 0.96), 0.3, 0), stone_base=((0.6, 0.58, 0.54), 0.9, 0), glow_window=((1.0, 0.85, 0.6), 0.2, 0, 1.2), plain_red=((0.85, 0.2, 0.16), 0.5, 0), plain_orange=((0.95, 0.55, 0.15), 0.5, 0), plain_green=((0.45, 0.68, 0.22), 0.5, 0), plain_purple=((0.5, 0.25, 0.55), 0.5, 0),
      plain_char=((0.08, 0.07, 0.07), 0.95, 0), glow_ember=((1.0, 0.4, 0.12), 0.2, 0, 3.0), paint_stripe=((0.12, 0.12, 0.14), 0.5, 0.1))
R = random.Random(5)


def thing(name, pieces, view, dist=0.3, samples=22):
    if ONLY and name not in ONLY:
        return
    t = Thing(name)
    t.part(name, (0, 0, 0), pieces)
    t.save(OUT, PREV, samples=samples, distance=dist, view=view)


def many(fn, n):
    return [p for k in range(n) for p in fn(k)]


# ------------------------------------------------------------ crates and barrels
p = [bx("paint_body", (0, 0.6, 0), (1.32, 1.1, 1.32), 0.08, n=7), bx("dark_trim", (0, 0.09, 0), (1.4, 0.16, 1.4), 0.2), bx("dark_trim", (0, 0.88, 0), (1.37, 0.07, 1.37), 0.3), bx("paint_body", (0, 1.12, 0), (1.38, 0.14, 1.38), 0.35)]
for sx in (1, -1):
    for sz in (1, -1):
        p += [bx("steel_edge", (0.62 * sx, 0.6, 0.62 * sz), (0.16, 1.16, 0.16), 0.3), bx("steel_edge", (0.62 * sx, 1.13, 0.62 * sz), (0.2, 0.14, 0.2), 0.4)]
for a in range(4):
    c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2)
    q = lambda x, y, z: (x * c + z * s, y, -x * s + z * c)
    p += [bx("dark_trim", q(0, 0.5, 0.665), (0.8, 0.44, 0.03), 0.2, (0, a * 90, 0)), bx("steel_edge", q(0.0, 0.88, 0.7), (0.2, 0.16, 0.07), 0.4, (0, a * 90, 0))]
    p += [bx("paint_body", q(-0.24 + k * 0.24, 0.5, 0.682), (0.1, 0.36, 0.02), 0.2, (0, a * 90, -28), 3) for k in range(3)]
thing("prop_crate", p, ((0, 0.6, 0), 3.4, -30))

p = [bx("planks_dark", (0, 0.6, 0), (1.24, 1.1, 1.24), 0.03, n=4)]
for a in range(4):
    c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2)
    q = lambda x, y, z: (x * c + z * s, y, -x * s + z * c)
    p += [bx("wood_plank", q(0, 0.2 + k * 0.265, 0.64), (1.34, 0.235, 0.07), 0.2, (0, a * 90, R.uniform(-0.6, 0.6)), 4) for k in range(4)]
    p += [bx("planks_dark", q(0.6 * e, 0.6, 0.68), (0.17, 1.16, 0.07), 0.2, (0, a * 90, 0), 4) for e in (1, -1)] + [bx("planks_dark", q(0, 0.6, 0.675), (0.15, 1.32, 0.06), 0.2, (0, a * 90, 45), 4)]
    p += [el("steel_edge", q(0.6 * e, y, 0.722), (0.022, 0.022, 0.022), 6, 4) for e in (1, -1) for y in (0.18, 1.0)]
p += [bx("wood_plank", (-0.5 + k * 0.25, 1.17, 0), (0.235, 0.07, 1.36), 0.2, (0, R.uniform(-1, 1), 0), 4) for k in range(5)] + [bx("cloth_rope", (0, 1.215, 0), (0.07, 0.03, 1.4), 0.4)]
thing("prop_crate_wood", p, ((0, 0.6, 0), 3.4, -30))

p = [tb("wood_plank", [(0, 0.03, 0), (0, 0.3, 0), (0, 0.55, 0), (0, 0.8, 0), (0, 1.07, 0)], [0.36, 0.43, 0.46, 0.43, 0.36], 24), cy("planks_dark", (0, 1.03, 0), (0, 1.05, 0), 0.33, 0.33, 24)]
p += [rg("steel_edge", (0, y, 0), (0, 1, 0), r, 0.022, 32, 6, 1.8) for y, r in ((0.14, 0.4), (0.36, 0.45), (0.74, 0.45), (0.96, 0.4))] + [cy("planks_dark", (0.12, 1.05, 0.1), (0.12, 1.1, 0.1), 0.06)]
thing("prop_barrel", p, ((0, 0.55, 0), 2.8, -30))

# a cargo container, 2.4 x 2.2 x 5
p = [bx("paint_body", (0, 1.12, 0), (2.26, 2.0, 4.84), 0.03, n=4)]
for sx in (1, -1):
    p += [bx("paint_body", (1.13 * sx, 1.12, -2.18 + k * 0.3965), (0.12, 1.8, 0.2), 0.3) for k in range(12)]
    p += [bx("metal_frame", (1.12 * sx, 2.13, 0), (0.18, 0.18, 5.0), 0.25), bx("metal_frame", (1.12 * sx, 0.1, 0), (0.18, 0.2, 5.0), 0.25)]
    p += [bx("metal_frame", (1.12 * sx, 1.1, 2.41 * e), (0.2, 2.2, 0.2), 0.25) for e in (1, -1)]
    p += [cy("steel_edge", (0.18 * sx, 0.2, 2.5), (0.18 * sx, 2.02, 2.5), 0.03), cy("steel_edge", (0.75 * sx, 0.2, 2.5), (0.75 * sx, 2.02, 2.5), 0.03), bx("steel_edge", (0.36 * sx, 1.0, 2.54), (0.4, 0.07, 0.05), 0.3)]
p += [bx("metal_frame", (0, y, 2.41 * e), (2.4, 0.18, 0.18), 0.25) for y in (0.1, 2.12) for e in (1, -1)] + [bx("dark_trim", (0, 1.12, 2.44), (0.05, 1.9, 0.06), 0.2), bx("paint_cloth2", (-0.62, 1.62, 2.47), (0.6, 0.3, 0.03), 0.1)]
thing("prop_container", p, ((0, 1.1, 0), 8.5, -35), 0.4)

# ------------------------------------------------------------ lamps: the light sits where the level code puts it
p = [cy("metal_frame", (0, 0, 0), (0, 0.16, 0), 0.26, 0.22, 24), tb("metal_frame", [(0, 0.16, 0), (0, 0.5, 0), (0, 0.62, 0), (0, 2.6, 0)], [0.15, 0.1, 0.075, 0.055], 14), rg("brass_band", (0, 0.62, 0), (0, 1, 0), 0.09, 0.025), rg("brass_band", (0, 2.55, 0), (0, 1, 0), 0.07, 0.025),
     tb("metal_frame", [(0, 2.6, 0), (0, 2.72, 0)], [0.06, 0.16], 14), el("glow_lamp", (0, 3.0, 0), (0.16, 0.2, 0.16), 18, 12), tb("metal_frame", [(0, 3.24, 0), (0, 3.3, 0), (0, 3.42, 0), (0, 3.5, 0)], [0.3, 0.26, 0.1, 0.02], 6), el("brass_band", (0, 3.52, 0), (0.045, 0.06, 0.045), 10, 8)]
p += [cy("metal_frame", (math.cos(a) * 0.15, 2.72, math.sin(a) * 0.15), (math.cos(a) * 0.21, 3.25, math.sin(a) * 0.21), 0.014, n=6) for a in [k * math.tau / 6 for k in range(6)]]
thing("lamp_street", p, ((0, 1.8, 0), 6.5, -30))

p = [bx("dark_trim", (0, 0.1, 0), (0.6, 0.2, 0.6), 0.25), cy("metal_frame", (0, 0.2, 0), (0, 3.5, 0), 0.07, 0.055, 14), bx("paint_body", (0, 1.15, 0.09), (0.24, 0.36, 0.14), 0.3), tb("dark_trim", [(0.05, 1.3, 0.08), (0.09, 2.2, 0.02), (0.05, 3.2, 0)], [0.018] * 3, 8),
     bx("dark_trim", (0, 3.52, 0), (0.56, 0.12, 0.56), 0.5, n=7), rg("steel_edge", (0, 3.12, 0), (0, 1, 0), 0.23, 0.015, 24, 6), el("glow_lamp", (0, 3.26, 0), (0.17, 0.2, 0.17), 16, 10)]
p += [cy("steel_edge", (math.cos(a) * 0.23, 3.1, math.sin(a) * 0.23), (math.cos(a) * 0.23, 3.48, math.sin(a) * 0.23), 0.013, n=6) for a in [k * math.tau / 4 + 0.78 for k in range(4)]]
thing("lamp_pole", p, ((0, 1.8, 0), 6.5, -30))

p = [cy("stone_base", (0, 0, 0), (0, 0.22, 0), 0.28, 0.22, 12), tb("planks_dark", [(0, 0.1, 0), (0.03, 1.2, 0), (-0.02, 2.3, 0), (0, 3.0, 0)], [0.085, 0.075, 0.07, 0.06], 9), rg("cloth_rope", (-0.01, 2.2, 0), (0, 1, 0), 0.08, 0.03), rg("cloth_rope", (-0.01, 2.27, 0), (0, 1, 0), 0.08, 0.03),
     bx("brass_band", (0, 3.05, 0), (0.44, 0.07, 0.44), 0.2), bx("brass_band", (0, 3.55, 0), (0.44, 0.07, 0.44), 0.2), tb("brass_band", [(0, 3.58, 0), (0, 3.68, 0), (0, 3.86, 0)], [0.26, 0.15, 0.02], 4), el("glow_lamp", (0, 3.3, 0), (0.13, 0.18, 0.13), 14, 10)]
p += [bx("brass_band", (0.18 * a, 3.3, 0.18 * b), (0.045, 0.5, 0.045), 0.2, n=3) for a in (1, -1) for b in (1, -1)]
p += [bx("brass_band", (x, 3.3, z), s_, 0.2, r_, 3) for x, z, s_ in ((0, 0.185, (0.02, 0.5, 0.015)), (0, -0.185, (0.02, 0.5, 0.015)), (0.185, 0, (0.015, 0.5, 0.02)), (-0.185, 0, (0.015, 0.5, 0.02))) for r_ in ((0, 0, 32) if x == 0 else (32, 0, 0), (0, 0, -32) if x == 0 else (-32, 0, 0))]
thing("lamp_lantern", p, ((0, 1.9, 0), 6.5, -30))

p = [tb("brass_band", [(0, 0, 0), (0, 0.12, 0), (0, 0.2, 0), (0, 0.5, 0), (0, 0.6, 0), (0, 1.7, 0), (0, 3.2, 0)], [0.28, 0.26, 0.14, 0.1, 0.13, 0.065, 0.055], 20)] + [rg("brass_band", (0, y, 0), (0, 1, 0), 0.075, 0.022, 20, 6) for y in (1.2, 2.2)]
p += [tb("brass_band", [(0, 3.05, 0), (math.cos(a) * 0.2, 3.12, math.sin(a) * 0.2), (math.cos(a) * 0.34, 3.4, math.sin(a) * 0.34), (math.cos(a) * 0.3, 3.62, math.sin(a) * 0.3)], [0.028, 0.026, 0.022, 0.01], 8) for a in [k * math.tau / 5 for k in range(5)]]
p += [el("glow_lamp", (0, 3.5, 0), (0.27, 0.27, 0.27), 22, 14), rg("brass_band", (0, 3.42, 0), (0, 1, 0), 0.34, 0.025, 30, 6)]
thing("lamp_gold", p, ((0, 1.9, 0), 6.5, -30))

p = [tb("bone_coral", [(0, 0, 0), (0.05, 0.6, 0), (-0.04, 1.5, 0.03), (0.02, 2.4, 0), (0, 3.0, 0)], [0.2, 0.1, 0.08, 0.065, 0.06], 12), tb("bone_coral", [(0.03, 0.9, 0), (0.22, 1.2, 0.05), (0.26, 1.5, 0.06)], [0.05, 0.04, 0.025], 8), tb("bone_coral", [(-0.02, 1.8, 0), (-0.2, 2.05, -0.05), (-0.22, 2.3, -0.05)], [0.045, 0.035, 0.02], 8),
     el("glow_lamp", (0, 3.3, 0), (0.21, 0.21, 0.21), 20, 12), rg("brass_band", (0, 3.06, 0), (0, 1, 0), 0.15, 0.035, 24, 8)]
for e in (1, -1):
    v, f = ellipsoid(Vector((0, 0, 0)), (0.4, 0.36, 0.12), 22, 12)
    p.append(([G(q.x, 3.12 + abs(q.x) * 0.5 + (q.z if e > 0 else q.z), q.y) for q in v], f, "bone_shell")) if e > 0 else None
thing("lamp_coral", p, ((0, 1.8, 0), 6.5, -30))

p = [tb("planks_dark", [(0, 0, 0), (0.04, 1.2, 0), (0.0, 2.4, 0), (0.12, 3.1, 0), (0.45, 3.3, 0), (0.72, 3.2, 0)], [0.09, 0.07, 0.06, 0.055, 0.045, 0.03], 9), cy("cloth_rope", (0.7, 3.2, 0), (0.7, 2.98, 0), 0.012, n=6), cy("planks_dark", (0.7, 2.98, 0), (0.7, 2.94, 0), 0.13), cy("planks_dark", (0.7, 2.42, 0), (0.7, 2.46, 0), 0.13),
     tb("glow_lamp", [(0.7, 2.46, 0), (0.7, 2.56, 0), (0.7, 2.7, 0), (0.7, 2.84, 0), (0.7, 2.94, 0)], [0.12, 0.2, 0.235, 0.2, 0.12], 14), cy("cloth_rope", (0.7, 2.42, 0), (0.7, 2.2, 0), 0.02, 0.035, 8)]
p += [rg("planks_dark", (0.7, y, 0), (0, 1, 0), r, 0.01, 24, 5) for y, r in ((2.56, 0.203), (2.7, 0.238), (2.84, 0.203))] + [cy("stone_base", (math.cos(a) * 0.17, 0.02, math.sin(a) * 0.17), (math.cos(a) * 0.15, 0.12, math.sin(a) * 0.15), 0.1, 0.06, 7) for a in [k * 1.25 for k in range(5)]]
thing("lamp_paper", p, ((0.2, 1.8, 0), 6.5, -30))

# ------------------------------------------------------------ market stall: 3.2 x 0.9 x 1.4 counter, goods on top
p = [bx("planks_dark", (0, 0.44, 0), (3.06, 0.8, 1.2), 0.03, n=3)] + [bx("wood_plank", (-1.4 + k * 0.4, 0.42, 0.63), (0.37, 0.8, 0.07), 0.2, (0, 0, R.uniform(-0.8, 0.8)), 4) for k in range(8)] + [bx("wood_plank", (0, 0.89, 0), (3.3, 0.09, 1.5), 0.3), bx("planks_dark", (0, 0.72, 0.68), (3.2, 0.1, 0.06), 0.2)]
for sx in (1, -1):
    for sz in (1, -1):
        h = 2.78 if sz < 0 else 2.42
        p += [cy("planks_dark", (1.52 * sx, 0, 0.66 * sz), (1.52 * sx, h, 0.66 * sz), 0.06, 0.05, 10)]
    p += [cy("planks_dark", (1.52 * sx, 2.76, -0.7), (1.52 * sx, 2.26, 1.12), 0.04, n=8)]
for k in range(9):          # striped awning, scalloped along the front
    x = -1.68 + k * 0.42
    m = "canvas_main" if k % 2 == 0 else "canvas_white"
    p += [bx(m, (x, 2.6, 0.16), (0.425, 0.05, 2.0), 0.3, (15.5, 0, 0), 4), bx(m, (x, 2.21, 1.14), (0.425, 0.24, 0.04), 0.3, n=4), cy(m, (x, 2.1, 1.12), (x, 2.1, 1.16), 0.21, 0.21, 16)]
for k, (m, s_) in enumerate((("plain_red", 0.085), ("plain_orange", 0.095), ("plain_green", 0.085), ("plain_purple", 0.075))):
    x = -1.17 + k * 0.78
    p += [bx("planks_dark", (x, 1.0, 0.12), (0.66, 0.06, 0.8), 0.2, (12, 0, 0)), bx("wood_plank", (x, 1.02, 0.54), (0.7, 0.18, 0.05), 0.2), bx("wood_plank", (x, 1.14, -0.3), (0.7, 0.22, 0.05), 0.2)] + [bx("wood_plank", (x + 0.33 * e, 1.07, 0.12), (0.05, 0.18, 0.86), 0.2, (12, 0, 0)) for e in (1, -1)]
    p += [el(m, (x - 0.22 + (i % 4) * 0.147 + 0.03 * (i // 4 % 2), 1.045 + s_ * 0.8 + (0.38 - (i // 4) * 0.17) * 0.0 + (3 - i // 4) * -0.036 + 0.1, -0.16 + (i // 4) * 0.18), (s_, s_ * 0.95, s_), 10, 7) for i in range(16)]
thing("prop_stall", p, ((0, 1.3, 0), 6.5, -28))

# ------------------------------------------------------------ camp things
# An explorer's tent: a ridge between two poles, canvas hanging between them in curves, low walls laced to it under a scalloped edge.
W, H, L, EAVE = 1.42, 2.25, 1.8, 0.98


def cloth(mat, fn, nu, nv, thick=0.022):
    """A sheet given by fn(u, v) for u, v in 0..1, with a back to it."""
    v0 = [fn(i / nu, k / nv) for i in range(nu + 1) for k in range(nv + 1)]
    f = [(i * (nv + 1) + k, i * (nv + 1) + k + 1, (i + 1) * (nv + 1) + k + 1, (i + 1) * (nv + 1) + k) for i in range(nu) for k in range(nv)]
    n = len(v0)
    back = []
    for i in range(nu + 1):
        for k in range(nv + 1):
            a, b = v0[min(i + 1, nu) * (nv + 1) + k] - v0[max(i - 1, 0) * (nv + 1) + k], v0[i * (nv + 1) + min(k + 1, nv)] - v0[i * (nv + 1) + max(k - 1, 0)]
            m = a.cross(b)
            back.append(v0[i * (nv + 1) + k] + (m.normalized() if m.length > 1e-9 else m) * thick)
    edge = []
    for i in range(nu):
        for k in (0, nv):
            a, b = i * (nv + 1) + k, (i + 1) * (nv + 1) + k
            edge.append((a, b, b + n, a + n) if k == 0 else (b, a, a + n, b + n))
    for k in range(nv):
        for i in (0, nu):
            a, b = i * (nv + 1) + k, i * (nv + 1) + k + 1
            edge.append((b, a, a + n, b + n) if i == 0 else (a, b, b + n, a + n))
    return (v0 + back, [tuple(reversed(q)) for q in f] + [tuple(k + n for k in q) for q in f] + edge, mat)


def roof_at(s, u, v, out=0.0):
    z = -L - 0.12 + u * (2 * L + 0.24)
    dip = 0.10 * math.sin(math.pi * v) + 0.05 * v * (0.5 - 0.5 * math.cos(4 * math.pi * u))      # between the poles, and the ropes
    ridge = 0.05 * math.sin(math.pi * u)
    return s * (W * v * 1.06 + out - 0.35 * dip), H - ridge * (1 - v) - (H - EAVE) * v - dip, z


p = []
for s in (1, -1):
    p.append(cloth("canvas_main", lambda u, v, s=s: G(*roof_at(s, u if s > 0 else 1 - u, v)), 30, 9))
    # The scalloped edge, in the lighter cloth
    p.append(cloth("canvas_white", lambda u, v, s=s: G(*(lambda q: (q[0] + s * 0.03 * v, q[1] + 0.01 - v * (0.12 + 0.09 * abs(math.sin(math.pi * 9 * u))), q[2]))(roof_at(s, u if s > 0 else 1 - u, 1.0, 0.02))), 54, 2, 0.012))
    # The wall under it, in folds
    p.append(cloth("canvas_main", lambda u, v, s=s: G(s * (W - 0.03 + 0.10 * v + 0.025 * math.sin(23 * u) * (0.3 + v)), (EAVE - 0.05) * (1 - v) + 0.01, (-L + 2 * L * u) * (1 if s > 0 else -1)), 34, 5))
    # Seams, and patches where it has been mended
    p += [tb("cloth_rope", [tuple(a + b for a, b in zip(roof_at(s, u, v), (s * 0.02, 0.016, 0))) for v in (0.04, 0.3, 0.55, 0.8, 0.98)], [0.013] * 5, 6) for u in (0.045, 0.34, 0.66, 0.955)]
    for e in (-1, 0, 1):
        top, foot = roof_at(s, 0.5 + e * 0.455, 1.0), (s * (W + 1.0), 0.03, e * (L + 0.35))
        p += [tb("cloth_rope", [top, tuple((a + b) * 0.5 - (0.03 if k == 1 else 0) for k, (a, b) in enumerate(zip(top, foot))), foot], [0.012] * 3, 6), cy("planks_dark", (s * (W + 1.05), 0.2, e * (L + 0.37)), (s * (W + 0.93), -0.1, e * (L + 0.33)), 0.034, 0.02, 7),
              el("steel_edge", (s * W * 1.05, EAVE - 0.03, e * (L * 0.93)), (0.028, 0.028, 0.028), 8, 6)]
p.append(cloth("canvas_white", lambda u, v: G(*(lambda q: (q[0], q[1] + 0.028, q[2]))(roof_at(1, 0.40 + 0.12 * u, 0.42 + 0.2 * v))), 5, 4, 0.01))
p.append(cloth("paint_cloth2", lambda u, v: G(*(lambda q: (q[0], q[1] + 0.028, q[2]))(roof_at(-1, 0.32 - 0.1 * u, 0.6 + 0.2 * v))), 5, 4, 0.01))


def gable(u, v, z, puff):
    """The end wall: u across, v up."""
    x = (u * 2 - 1) * W
    top = H - 0.06 - (H - EAVE) * abs(u * 2 - 1) - 0.10 * math.sin(math.pi * abs(u * 2 - 1))
    y = 0.01 + (top - 0.01) * v
    return G(x * (1.05 - 0.05 * v), y, z + puff * (0.055 * math.sin(math.pi * v) * math.cos(math.pi * (u - 0.5)) + 0.022 * math.sin(17 * u) * (1 - v)))


p.append(cloth("canvas_main", lambda u, v: gable(1 - u, v, -L, -1), 26, 12))
p += [tb("cloth_rope", [(0.0, 0.25, -L - 0.03), (0.0, 1.0, -L - 0.085), (0.0, 1.75, -L - 0.05)], [0.012] * 3, 6)]
p += [tb("cloth_rope", [(-0.09, 0.4 + k * 0.2, -L - 0.05 - 0.035 * math.sin(k * 0.5)), (0.09, 0.5 + k * 0.2, -L - 0.055 - 0.035 * math.sin(k * 0.5))], [0.009] * 2, 5) for k in range(6)]
# The front: a piece at either side, and the flaps drawn back and tied
for s in (1, -1):
    def flap(u, v, s=s):
        t = 1 - v
        inner = 0.10 + 0.62 * math.sin(math.pi * 0.5 * v) ** 1.3 * (1 - 0.35 * math.sin(math.pi * min(1.0, v * 1.25)))
        x = lerp(inner, W * (1.0 if v > 0.52 else lerp(0.06, 1.0, v / 0.52)), u)
        top = H - 0.08 - (H - EAVE) * (x / W) - 0.05
        y = lerp(top, 0.02, max(0.0, v - 0.02))
        return G(s * x, min(y, top), L + 0.02 + 0.05 * math.sin(u * 19) * v * (1 - u * 0.4))
    p.append(cloth("canvas_main", (lambda u, v, f=flap: f(u, v)) if s > 0 else (lambda u, v, f=flap: f(1 - u, v)), 16, 14))
    p += [tb("cloth_rope", [(s * 0.60, 1.0, L + 0.10), (s * 0.92, 1.03, L + 0.12), (s * 1.25, 0.94, L + 0.05)], [0.02] * 3, 7), cy("planks_dark", (0, 0, 0.0 + s * (L + 0.06)), (0, H + 0.24, s * (L + 0.06)), 0.045, 0.036, 9),
          el("brass_band", (0, H + 0.27, s * (L + 0.06)), (0.05, 0.055, 0.05), 10, 8)]
p += [cy("planks_dark", (0, H + 0.0, -L - 0.2), (0, H + 0.0, L + 0.2), 0.04, n=8)]
# A pennant, and what is inside: a groundsheet, a bedroll, a chest and a lantern left burning
p.append(cloth("plain_orange", lambda u, v: G(0.0 + 0.05 * math.sin(u * 5) * u, H + 0.20 - v * 0.2 * (1 - u) - 0.1 * u, L + 0.08 + u * 0.55), 8, 3, 0.01))
p += [bx("dark_trim", (0, 0.025, 0), (2.7, 0.03, 3.5), 0.2), tb("paint_cloth2", [(-0.62, 0.13, 1.1), (-0.62, 0.15, 0.2), (-0.62, 0.13, -0.95)], [0.33, 0.35, 0.33], 16, 0.36), bx("canvas_white", (-0.62, 0.27, -1.0), (0.52, 0.15, 0.32), 0.8),
      tb("plain_red", [(-0.62, 0.17, 0.9), (-0.62, 0.185, 0.25)], [0.36, 0.365], 16, 0.38), bx("planks_dark", (0.72, 0.24, -1.0), (0.8, 0.42, 0.5), 0.12, n=5), bx("brass_band", (0.72, 0.3, -0.74), (0.12, 0.14, 0.03), 0.3),
      cy("steel_edge", (0.72, 0.45, -1.0), (0.72, 0.49, -1.0), 0.09, 0.09, 14), cy("glow_lamp", (0.72, 0.49, -1.0), (0.72, 0.64, -1.0), 0.065, 0.065, 14), cy("steel_edge", (0.72, 0.64, -1.0), (0.72, 0.70, -1.0), 0.085, 0.04, 14),
      rg("steel_edge", (0.72, 0.76, -1.0), (0, 0, 1), 0.06, 0.008, 18, 5)]
thing("prop_tent", p, ((0, 1.0, 0), 6.5, -32), 0.5)

p = [el("stone_base", (math.cos(k * math.tau / 9) * 0.72, 0.1, math.sin(k * math.tau / 9) * 0.72), (0.2 + 0.03 * (k % 3), 0.14, 0.17), 9, 6, 0.12, 4, (0, k * 40, 0), k) for k in range(9)] + [cy("plain_char", (0, 0, 0), (0, 0.05, 0), 0.62, 0.55, 20)]
p += [cy("planks_dark", (math.cos(a) * 0.5, 0.05, math.sin(a) * 0.5), (-math.cos(a) * 0.06, 0.52, -math.sin(a) * 0.06), 0.075, 0.05, 8) for a in [k * math.tau / 6 + 0.2 for k in range(6)]] + [el("glow_ember", (math.cos(k * 2.1) * 0.22, 0.09, math.sin(k * 2.1) * 0.22), (0.09, 0.05, 0.08), 7, 5) for k in range(6)]
p += [cy("wood_plank", (math.cos(a) * 1.5 - math.sin(a) * 0.6, 0.18, math.sin(a) * 1.5 + math.cos(a) * 0.6), (math.cos(a) * 1.5 + math.sin(a) * 0.6, 0.18, math.sin(a) * 1.5 - math.cos(a) * 0.6), 0.19, 0.17, 10) for a in (0.4, 2.5, 4.4)]
thing("prop_campfire", p, ((0, 0.3, 0), 4.5, -30))

p = [bx("wood_plank", (0, 0.5, -0.12 + k * 0.17), (2.1, 0.06, 0.15), 0.3) for k in range(3)] + [bx("wood_plank", (0, 0.72 + k * 0.17, -0.3 - k * 0.04), (2.1, 0.14, 0.05), 0.3, (12, 0, 0)) for k in range(2)]
for s in (1, -1):
    p += [tb("metal_frame", [(0.82 * s, 0, 0.26), (0.82 * s, 0.25, 0.16), (0.82 * s, 0.45, 0.2)], [0.035, 0.03, 0.03], 8), tb("metal_frame", [(0.82 * s, 0, -0.32), (0.82 * s, 0.45, -0.2), (0.82 * s, 1.0, -0.4)], [0.035, 0.03, 0.02], 8), cy("metal_frame", (0.82 * s, 0.45, 0.24), (0.82 * s, 0.45, -0.24), 0.028)]
thing("prop_bench", p, ((0, 0.5, 0), 3.6, -30))

p = [cy("metal_frame", (math.cos(a) * 1.05, 0, math.sin(a) * 1.05), (math.cos(a) * 0.12, 4.2, math.sin(a) * 0.12), 0.055, 0.045, 10) for a in [k * math.tau / 3 for k in range(3)]] + [rg("metal_frame", (0, 1.6, 0), (0, 1, 0), 0.68, 0.03, 24, 6), cy("dark_trim", (0, 4.1, 0), (0, 4.4, 0), 0.13)]
p += [bx("dark_trim", (math.cos(a) * 1.05, 0.05, math.sin(a) * 1.05), (0.34, 0.1, 0.34), 0.3) for a in [k * math.tau / 3 for k in range(3)]]
p += [bx("paint_body", (0, 4.72, 0), (1.7, 0.92, 0.42), 0.22, (-20, 0, 0), 7), bx("dark_trim", (0, 4.65, 0.2), (1.56, 0.78, 0.1), 0.2, (-20, 0, 0))] + [bx("glow_lamp", (-0.39 + 0.78 * i, 4.64, 0.25), (0.68, 0.66, 0.06), 0.35, (-20, 0, 0)) for i in range(2)] + [bx("dark_trim", (-0.6 + k * 0.3, 4.78, -0.26), (0.06, 0.7, 0.16), 0.3, (-20, 0, 0)) for k in range(5)]
p += [tb("dark_trim", [(0.1, 4.1, -0.1), (0.5, 2.2, -0.7), (0.62, 0.05, -0.95), (1.5, 0.03, -1.3)], [0.025] * 4, 7)]
thing("prop_floodlight", p, ((0, 2.5, 0), 9.0, -30), 0.4)

p = [cy("metal_frame", (0, 0, 0), (0, 0.22, 0), 1.55, 1.42, 40), rg("steel_edge", (0, 0.22, 0), (0, 1, 0), 1.36, 0.05, 48, 8), cy("dark_trim", (0, 0.2, 0), (0, 0.26, 0), 1.3, 1.28, 40), rg("glow_pad", (0, 0.26, 0), (0, 1, 0), 1.12, 0.05, 44, 8), rg("glow_pad", (0, 0.27, 0), (0, 1, 0), 0.62, 0.045, 36, 8), el("glow_pad", (0, 0.24, 0), (0.3, 0.09, 0.3), 20, 8)]
p += [bx("steel_edge", (math.cos(a) * 0.87, 0.27, math.sin(a) * 0.87), (0.34, 0.05, 0.12), 0.3, (0, -math.degrees(a), 0), 4) for a in [k * math.tau / 6 for k in range(6)]] + [bx("paint_body", (math.cos(a) * 1.46, 0.12, math.sin(a) * 1.46), (0.24, 0.22, 0.5), 0.3, (0, -math.degrees(a), 0)) for a in [k * math.tau / 4 + 0.4 for k in range(4)]]
thing("prop_jump_pad", p, ((0, 0.2, 0), 4.2, -30))

p = [bx("wood_plank", (0, 0.55 + k * 0.42, 0), (2.5, 0.13, 0.06), 0.3, (0, 0, R.uniform(-1, 1)), 4) for k in range(2)] + [tb("planks_dark", [(1.2 * s, -0.3, -0.05), (1.2 * s, 1.15, -0.05), (1.2 * s, 1.22, -0.05)], [0.075, 0.07, 0.03], 8) for s in (1, -1)]
thing("prop_fence", p, ((0, 0.6, 0), 3.8, -30))

# ------------------------------------------------------------ domes, for a radius of 4: scaled to fit
r = 4.0
v, f = ellipsoid(Vector((0, 0, 0)), (r, r, r * 0.85), 56, 32, None)
p = [([Vector((q.x * (1 + 0.012 * math.cos(math.atan2(q.y, q.x) * 14)), q.y * (1 + 0.012 * math.cos(math.atan2(q.y, q.x) * 14)), max(q.z, -0.2) + 0.6)) for q in v], f, "bone_coral")]
for k in range(8):
    a = k * math.tau / 8 + math.tau / 16
    p.append(tb("bone_shell", [(math.sin(a) * r * 1.02 * math.cos(e), 0.6 + r * 0.86 * math.sin(e), math.cos(a) * r * 1.02 * math.cos(e)) for e in [i * 1.42 / 9 for i in range(10)]], [0.2 - 0.013 * i for i in range(10)], 10))
for k in range(8):
    a = k * math.tau / 8
    if k == 0:
        continue
    d = (math.sin(a), 0, math.cos(a))
    e = 0.42
    c = (d[0] * r * math.cos(e) * 0.99, 0.6 + r * 0.85 * math.sin(e), d[2] * r * math.cos(e) * 0.99)
    ax = (d[0] * 0.92, 0.4, d[2] * 0.92)
    p += [rg("brass_band", c, ax, 0.52, 0.09, 30, 8), cy("glow_window", c, (c[0] + ax[0] * 0.06, c[1] + 0.03, c[2] + ax[2] * 0.06), 0.5, 0.48, 26)]
p += [rg("brass_band", (0, 0.72, 0), (0, 1, 0), r * 1.02, 0.12, 64, 8), rg("brass_band", (0, 0.6 + r * 0.8, 0), (0, 1, 0), r * 0.38, 0.09, 40, 8), tb("brass_band", [(0, 0.6 + r * 0.82, 0), (0, 0.6 + r * 0.95, 0), (0, 0.6 + r * 1.02, 0), (0, 0.6 + r * 1.2, 0)], [0.5, 0.36, 0.16, 0.02], 20), el("bone_shell", (0, 0.6 + r * 1.0, 0), (0.26, 0.26, 0.26), 16, 10)]
thing("dome_coral", p, ((0, 2.2, 0), 14, -25), 1.0, 18)

# ------------------------------------------------------------ pickups, small and simple because there can be a lot of them
paint(enamel_white=((0.96, 0.97, 0.95), 0.3, 0), glow_heal=((0.35, 1.0, 0.45), 0.2, 0, 2.2), brass_coin=((1.0, 0.78, 0.2), 0.25, 0.9), glow_bolt=((0.5, 1.0, 0.4), 0.2, 0, 2.5), glow_screen=((0.4, 0.9, 1.0), 0.2, 0, 1.8), leather_strap=((0.45, 0.28, 0.16), 0.6, 0))
p = [bx("enamel_white", (0, 0, 0), (0.46, 0.34, 0.22), 0.35, n=6), bx("dark_trim", (0, 0.02, 0), (0.475, 0.03, 0.235), 0.3), bx("steel_edge", (-0.12, 0.02, 0.115), (0.05, 0.07, 0.03), 0.4, n=3), bx("steel_edge", (0.12, 0.02, 0.115), (0.05, 0.07, 0.03), 0.4, n=3), tb("dark_trim", [(-0.1, 0.17, 0), (-0.08, 0.235, 0), (0.08, 0.235, 0), (0.1, 0.17, 0)], [0.018] * 4, 7)]
for z in (0.116, -0.116):
    p += [bx("glow_heal", (0, 0.0, z), (0.2, 0.066, 0.02), 0.3, n=3), bx("glow_heal", (0, 0.0, z), (0.066, 0.2, 0.02), 0.3, n=3)]
thing("pick_health", p, ((0, 0, 0), 1.2, -30), 0.1)
p = [cy("brass_coin", (0, 0, -0.018), (0, 0, 0.018), 0.13, 0.13, 20), rg("brass_coin", (0, 0, 0), (0, 0, 1), 0.122, 0.016, 20, 5)]
for z in (0.02, -0.02):
    p += [bx("brass_coin", (0, 0, z), (0.09, 0.03, 0.014), 0.3, (0, 0, a), 3) for a in (0, 60, 120)]
thing("pick_coin", p, ((0, 0, 0), 0.6, -30), 0.05)
p = [cy("leather_strap", (0, -0.24, 0), (0, 0.06, 0), 0.085, 0.1, 14), rg("brass_band", (0, 0.05, 0), (0, 1, 0), 0.1, 0.016, 18, 6), rg("brass_band", (0, -0.2, 0), (0, 1, 0), 0.088, 0.014, 18, 6)]
for k in range(5):
    a = k * math.tau / 5
    x, z = math.cos(a) * 0.05, math.sin(a) * 0.05
    p += [cy("wood_plank", (x, 0, z), (x * 1.5, 0.27, z * 1.5), 0.012, n=6), bx("glow_bolt", (x * 1.5, 0.27, z * 1.5), (0.06, 0.09, 0.012), 0.3, (0, k * 72, 0), 3), bx("glow_bolt", (x * 1.5, 0.27, z * 1.5), (0.012, 0.09, 0.06), 0.3, (0, k * 72, 0), 3)]
thing("pick_thorns", p, ((0, 0, 0), 1.0, -30), 0.1)
p = [bx("metal_frame", (0, 0, 0), (0.42, 0.045, 0.3), 0.3, n=6), bx("glow_screen", (0, 0.018, -0.01), (0.33, 0.02, 0.21), 0.15, n=3), bx("plain_orange", (0.185, 0.02, 0.0), (0.02, 0.02, 0.06), 0.3, n=3)] + [bx("dark_trim", (-0.04 + 0.02 * (k % 2), 0.03, -0.08 + k * 0.045), (0.2 - 0.04 * (k % 2), 0.004, 0.012), 0.2, n=3) for k in range(4)]
p += [bx("rubber_grip" if False else "dark_trim", (0.205 * s, 0, 0.14 * e), (0.06, 0.06, 0.06), 0.5, n=4) for s in (1, -1) for e in (1, -1)]
thing("pick_pad", p, ((0, 0, 0), 1.0, -30), 0.08)
