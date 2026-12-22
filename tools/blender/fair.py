"""Builds everything that belongs to Jubilee, the funfair moon of Episode 13: three enemies, Dandy Fairweather, the Wheel of
Fortune and the fairground (assets/models/fair/*.glb, enemies in assets/models).  Run:  python fair.py <models_dir> [preview_dir] [name ...]
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
os.makedirs(OUT + "/fair", exist_ok=True)
reset()
paint(paint_red=((0.86, 0.16, 0.2), 0.35, 0.1), paint_white=((0.96, 0.93, 0.86), 0.4, 0.05), paint_teal=((0.1, 0.55, 0.6), 0.35, 0.1), paint_gold=((0.98, 0.72, 0.2), 0.3, 0.3), paint_pink=((0.98, 0.45, 0.62), 0.35, 0.05), paint_navy=((0.12, 0.14, 0.34), 0.4, 0.1), paint_violet=((0.45, 0.25, 0.7), 0.35, 0.1),
      brass_band=((0.86, 0.64, 0.28), 0.28, 0.9), metal_frame=((0.42, 0.44, 0.5), 0.35, 0.85), steel_edge=((0.7, 0.72, 0.76), 0.3, 0.9), dark_trim=((0.09, 0.09, 0.12), 0.5, 0.2), wood_plank=((0.5, 0.32, 0.2), 0.7, 0), canvas_red=((0.84, 0.17, 0.2), 0.9, 0), canvas_cream=((0.96, 0.92, 0.82), 0.9, 0),
      cloth_suit=((0.95, 0.9, 0.82), 0.8, 0), cloth_stripe=((0.82, 0.14, 0.24), 0.8, 0), glow_bulb=((1.0, 0.82, 0.45), 0.2, 0, 3.2), glow_pink=((1.0, 0.35, 0.6), 0.2, 0, 3.0), glow_cyan=((0.35, 0.92, 1.0), 0.2, 0, 3.0), glow_eye=((1.0, 0.85, 0.35), 0.2, 0, 4.0), glow_hot=((1.0, 0.45, 0.15), 0.2, 0, 3.0),
      feather_white=((0.96, 0.95, 0.92), 0.7, 0), paint_beak=((1.0, 0.58, 0.12), 0.4, 0), enamel_eye=((0.04, 0.04, 0.06), 0.1, 0), glass_pane=((0.7, 0.9, 1.0), 0.1, 0), plush_a=((0.98, 0.7, 0.35), 0.95, 0), plush_b=((0.55, 0.8, 0.95), 0.95, 0), rubber_tyre=((0.1, 0.1, 0.12), 0.8, 0))
bpy.data.materials["plush_a"].name = "fur_a"
bpy.data.materials["plush_b"].name = "fur_b"
R = random.Random(3)
TAU = math.tau


def want(n):
    return not ONLY or n in ONLY


def one(name, pieces, view, dist=0.35, sub="fair/"):
    if want(name):
        t = Thing(name)
        t.part(name, (0, 0, 0), pieces)
        t.save(OUT + "/" + sub, PREV, samples=18, distance=dist, view=view)


def both(t, name, pivot, fn, parent=None):
    ps = fn()
    t.part(name + "_r", pivot, ps, parent)
    t.part(name + "_l", (-pivot[0], pivot[1], pivot[2]), mirror_x(ps), parent)


def bulbs(c, r, n, axis="y", m="glow_bulb", s=0.07, y=0.0):
    out = []
    for k in range(n):
        a = k * TAU / n
        p = (c[0] + math.cos(a) * r, c[1] + y, c[2] + math.sin(a) * r) if axis == "y" else (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2])
        out.append(el(m, p, (s, s, s), 8, 6))
    return out


# ------------------------------------------------------------ enemies
if want("enemy_goose"):
    t = Thing("enemy_goose")
    b = [el("feather_white", (0, 0, -0.05), (0.42, 0.36, 0.62), 22, 14), el("feather_white", (0, 0.2, -0.62), (0.22, 0.16, 0.28), 14, 9, rot=(-35, 0, 0)), rg("brass_band", (0, 0.12, 0.36), (0, 0.6, 1), 0.27, 0.045, 28, 8), bx("paint_red", (0, -0.12, 0.45), (0.34, 0.22, 0.12), 0.4), el("glow_bulb", (0, -0.12, 0.53), (0.07, 0.07, 0.03), 12, 7), cy("metal_frame", (0.2, -0.3, 0), (0.2, -0.16, 0), 0.09), cy("metal_frame", (-0.2, -0.3, 0), (-0.2, -0.16, 0), 0.09)]
    t.part("body", (0, 0.8, 0), b)
    h = [tb("feather_white", [(0, -0.04, 0), (0, 0.24, 0.1), (0, 0.5, 0.06), (0, 0.66, 0.1)], [0.17, 0.12, 0.1, 0.12], 14), el("feather_white", (0, 0.76, 0.16), (0.16, 0.15, 0.21), 18, 12), tb("paint_beak", [(0, 0.74, 0.32), (0, 0.71, 0.5), (0, 0.7, 0.62)], [0.1, 0.075, 0.03], 12, 0.6), bx("dark_trim", (0, 0.7, 0.48), (0.16, 0.012, 0.22), 0.3),
         rg("paint_teal", (0, 0.34, 0.1), (0, 1, -0.1), 0.125, 0.035, 22, 7), bx("paint_teal", (0.09, 0.3, 0.2), (0.16, 0.1, 0.05), 0.4, (0, 0, 25)), bx("paint_teal", (-0.09, 0.3, 0.2), (0.16, 0.1, 0.05), 0.4, (0, 0, -25))] + [bx("feather_white", (0.09 * s, 0.86, 0.26), (0.14, 0.04, 0.1), 0.4, (0, 0, 22 * s)) for s in (1, -1)]
    t.part("head", (0, 1.0, 0.42), h, "body")
    t.part("eye", (0, 1.79, 0.68), [el("glow_eye", (0.12 * s, 0, 0), (0.035, 0.045, 0.045), 10, 7) for s in (1, -1)], "head")
    both(t, "arm", (0.36, 0.9, 0.1), lambda: [el("feather_white", (0.06, -0.02, -0.25), (0.08, 0.24, 0.46), 16, 10), el("feather_white", (0.09, -0.12, -0.42), (0.05, 0.15, 0.32), 12, 8), cy("brass_band", (0, 0, 0), (0.08, 0, 0), 0.09)], "body")
    both(t, "leg", (0.2, 0.52, 0), lambda: [cy("paint_beak", (0, 0, 0), (0, -0.44, 0), 0.045), bx("paint_beak", (0, -0.49, 0.1), (0.26, 0.05, 0.34), 0.4), el("metal_frame", (0, -0.2, 0), (0.07, 0.07, 0.07), 10, 7)])
    t.save(OUT, PREV, view=((0, 0.95, 0), 4.0, -32))

if want("enemy_skittle"):
    t = Thing("enemy_skittle")
    prof = [(0, 0.27), (0.08, 0.33), (0.35, 0.43), (0.6, 0.44), (0.9, 0.31), (1.1, 0.2), (1.22, 0.19), (1.38, 0.26), (1.52, 0.25), (1.64, 0.13), (1.68, 0.02)]
    b = [tb("paint_white", [(0, y, 0) for y, r in prof], [r for y, r in prof], 26), rg("paint_red", (0, 1.12, 0), (0, 1, 0), 0.2, 0.035, 26, 7), rg("paint_red", (0, 1.24, 0), (0, 1, 0), 0.2, 0.035, 26, 7), cy("dark_trim", (0, -0.08, 0), (0, 0.02, 0), 0.22, 0.27, 22), bx("dark_trim", (0, 0.66, 0.41), (0.36, 0.09, 0.06), 0.4, (-8, 0, 0))]
    b += [bx("paint_white", (-0.12 + k * 0.08, 0.66, 0.445), (0.055, 0.07, 0.02), 0.2, (-8, 0, 0), 3) for k in range(4)] + [bx("dark_trim", (0.1 * s, 1.5, 0.22), (0.14, 0.035, 0.06), 0.3, (0, 0, 24 * s)) for s in (1, -1)]
    t.part("body", (0, 0.12, 0), b)
    t.part("eye", (0, 1.53, 0.225), [el("glow_eye", (0.09 * s, 0, 0), (0.05, 0.045, 0.03), 12, 7) for s in (1, -1)], "body")
    both(t, "arm", (0.4, 0.86, 0), lambda: [tb("metal_frame", [(0, 0, 0), (0.14, -0.08, 0.06), (0.2, -0.12, 0.2)], [0.04, 0.035, 0.035], 8), el("paint_red", (0.21, -0.13, 0.27), (0.1, 0.1, 0.11), 12, 8)], "body")
    t.save(OUT, PREV, view=((0, 0.95, 0), 4.0, -28))

if want("enemy_jack"):
    t = Thing("enemy_jack")
    b = [bx("paint_violet", (0, 0.45, 0), (0.98, 0.86, 0.98), 0.1, n=7), bx("paint_gold", (0, 0.06, 0), (1.08, 0.12, 1.08), 0.2), bx("paint_gold", (0, 0.86, 0), (1.06, 0.08, 1.06), 0.2)]
    for a in range(4):
        c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2)
        q = lambda x, y, z: (x * c + z * s, y, -x * s + z * c)
        b += [bx("paint_pink", q(0, 0.46, 0.485), (0.5, 0.5, 0.03), 0.12, (0, a * 90, 45), 4), el("glow_bulb", q(0, 0.46, 0.51), (0.09, 0.09, 0.03), 12, 7, rot=(0, a * 90, 0))]
    b += [cy("brass_band", (0.49, 0.5, 0), (0.68, 0.5, 0), 0.04, n=10), cy("brass_band", (0.66, 0.5, 0), (0.66, 0.26, 0), 0.03, n=10), el("paint_red", (0.72, 0.24, 0), (0.09, 0.07, 0.07), 12, 8)]
    t.part("body", (0, 0, 0), b)
    t.part("lid", (0, 0.9, -0.48), [bx("paint_violet", (0, 0.05, 0.48), (1.0, 0.1, 1.0), 0.2), bx("paint_gold", (0, 0.11, 0.48), (0.7, 0.03, 0.7), 0.3)], "body")
    pts = [(math.cos(k * 0.628) * 0.19, k * 0.0125, math.sin(k * 0.628) * 0.19) for k in range(61)]
    t.part("spring", (0, 0.5, 0), [tb("steel_edge", pts, [0.028] * 61, 7)], "body")
    h = [el("paint_white", (0, 0.24, 0), (0.33, 0.31, 0.32), 20, 13), bx("paint_red", (0, -0.02, 0), (0.62, 0.12, 0.62), 0.6), el("paint_red", (0, 0.2, 0.33), (0.08, 0.08, 0.07), 12, 8), bx("dark_trim", (0, 0.08, 0.29), (0.3, 0.06, 0.06), 0.5), tb("metal_frame", [(0.0, 0.42, 0.0), (0.0, 0.66, 0.06), (0.0, 0.92, 0.16)], [0.2, 0.17, 0.2], 18), cy("dark_trim", (0, 0.9, 0.155), (0, 0.935, 0.165), 0.16, 0.16, 18), rg("paint_gold", (0, 0.68, 0.07), (0, 1, 0.3), 0.18, 0.03, 22, 6)]
    h += [tb(("paint_pink", "paint_teal")[k % 2], [(math.sin(a) * 0.3, -0.02, math.cos(a) * 0.3), (math.sin(a) * 0.46, 0.02, math.cos(a) * 0.46)], [0.1, 0.05], 8, 0.4) for k, a in enumerate([j * TAU / 10 for j in range(10)])]
    t.part("head", (0, 1.25, 0), h, "body")
    t.part("eye", (0, 1.58, 0.27), [el("glow_eye", (0.13 * s, 0, 0), (0.06, 0.075, 0.04), 12, 8) for s in (1, -1)], "head")
    t.save(OUT, PREV, view=((0, 1.05, 0), 4.6, -28))

# ------------------------------------------------------------ Dandy Fairweather: a lamp-post of a robot in a boating blazer
if want("dandy"):
    t = Thing("dandy")
    b = [tb("cloth_suit", [(0, 0, 0), (0, 0.18, 0), (0, 0.55, 0), (0, 0.78, 0)], [0.27, 0.25, 0.33, 0.2], 20), tb("cloth_suit", [(0, 0.02, 0), (0, -0.18, 0)], [0.27, 0.34], 20)] + [tb("cloth_stripe", [(math.sin(a) * 0.345, -0.18, math.cos(a) * 0.345), (math.sin(a) * 0.278, 0.02, math.cos(a) * 0.278), (math.sin(a) * 0.258, 0.18, math.cos(a) * 0.258), (math.sin(a) * 0.338, 0.55, math.cos(a) * 0.338), (math.sin(a) * 0.21, 0.78, math.cos(a) * 0.21)], [0.03] * 5, 6) for a in [k * TAU / 9 + 0.35 for k in range(9)]]
    b += [bx("paint_white", (0, 0.52, 0.29), (0.2, 0.4, 0.1), 0.4), bx("paint_teal", (0.1, 0.72, 0.27), (0.18, 0.13, 0.07), 0.5, (0, 0, 18)), bx("paint_teal", (-0.1, 0.72, 0.27), (0.18, 0.13, 0.07), 0.5, (0, 0, -18)), el("paint_gold", (0, 0.72, 0.31), (0.045, 0.045, 0.04), 10, 7), el("glow_pink", (0.23, 0.6, 0.27), (0.06, 0.06, 0.04), 12, 7)] + [el("brass_band", (0, 0.4 - k * 0.12, 0.345 - k * 0.012), (0.025, 0.025, 0.02), 8, 6) for k in range(3)]
    t.part("body", (0, 1.15, 0), b)
    h = [cy("metal_frame", (0, -0.06, 0), (0, 0.12, 0), 0.07), el("paint_white", (0, 0.32, 0), (0.24, 0.29, 0.24), 20, 14), bx("dark_trim", (0, 0.2, 0.2), (0.3, 0.1, 0.1), 0.6), tb("dark_trim", [(0.02, 0.29, 0.25), (0.14, 0.3, 0.24), (0.26, 0.38, 0.16)], [0.03, 0.028, 0.008], 8), tb("dark_trim", [(-0.02, 0.29, 0.25), (-0.14, 0.3, 0.24), (-0.26, 0.38, 0.16)], [0.03, 0.028, 0.008], 8), el("paint_gold", (0, 0.35, 0.25), (0.045, 0.06, 0.05), 10, 7)]
    h += [bx("paint_gold", (-0.12 + k * 0.06, 0.2, 0.245), (0.05, 0.065, 0.03), 0.2, n=3) for k in range(5)]
    h += [cy("canvas_cream", (0, 0.52, 0), (0, 0.55, 0), 0.42, 0.42, 30), cy("canvas_cream", (0, 0.55, 0), (0, 0.76, 0), 0.25, 0.24, 26), rg("cloth_stripe", (0, 0.585, 0), (0, 1, 0), 0.25, 0.03, 28, 6)] + [bx("dark_trim", (0.1 * s, 0.5, 0.23), (0.13, 0.03, 0.04), 0.4, (0, 0, 14 * s)) for s in (1, -1)]
    t.part("head", (0, 1.98, 0), h, "body")
    t.part("eye", (0, 2.4, 0.21), [el("glow_eye", (0.095 * s, 0, 0), (0.05, 0.06, 0.035), 12, 8) for s in (1, -1)], "head")
    t.part("arm_r", (0.34, 1.72, 0), [tb("cloth_suit", [(0, 0, 0), (0.12, -0.26, 0.04), (0.14, -0.5, 0.16)], [0.09, 0.075, 0.07], 12), el("paint_white", (0.15, -0.58, 0.2), (0.075, 0.09, 0.08), 12, 8), cy("wood_plank", (0.15, -1.62, 0.42), (0.15, -0.46, 0.18), 0.028), el("glow_pink", (0.15, -0.42, 0.17), (0.075, 0.075, 0.075), 12, 8)], "body")
    t.part("arm_l", (-0.34, 1.72, 0), [tb("cloth_suit", [(0, 0, 0), (-0.14, -0.24, 0.02), (-0.12, -0.44, 0.18)], [0.09, 0.075, 0.07], 12), el("paint_white", (-0.11, -0.5, 0.25), (0.075, 0.08, 0.09), 12, 8)], "body")
    for s, n in ((1, "r"), (-1, "l")):
        t.part("leg_" + n, (0.13 * s, 1.05, 0), [tb("cloth_suit", [(0, 0, 0), (0.01 * s, -0.5, 0.02), (0, -0.92, 0)], [0.1, 0.075, 0.09], 12), bx("paint_white", (0, -0.98, 0.07), (0.17, 0.12, 0.34), 0.5), bx("dark_trim", (0, -1.02, 0.07), (0.18, 0.05, 0.36), 0.4)])
    t.save(OUT + "/fair", PREV, view=((0, 1.45, 0), 5.6, -28))

# ------------------------------------------------------------ the Wheel of Fortune (rim radius 9; hub at height 11)
if want("boss_wheel"):
    t = Thing("boss_wheel")
    HY = 11.0
    b = [cy("paint_navy", (0, 0, 0), (0, 0.8, 0), 5.2, 4.8, 48), rg("paint_gold", (0, 0.8, 0), (0, 1, 0), 4.75, 0.16, 56, 8), cy("paint_red", (0, 0.8, 0), (0, 1.3, 0), 3.9, 3.7, 44)] + bulbs((0, 0.55, 0), 5.08, 28, s=0.13)
    for z in (1.9, -1.9):
        for s in (1, -1):
            b += [tb("paint_red", [(4.0 * s, 1.0, z * 1.5), (0.7 * s, HY - 0.6, z)], [0.42, 0.34], 12), tb("paint_white", [(3.1 * s, 3.6, z * 1.38), (2.6 * s, 5.0, z * 1.3)], [0.44, 0.42], 12), tb("paint_white", [(1.9 * s, 7.2, z * 1.18), (1.45 * s, 8.5, z * 1.12)], [0.4, 0.385], 12)]
        b += [cy("metal_frame", (-2.35, 5.6, z * 1.27), (2.35, 5.6, z * 1.27), 0.2), el("paint_gold", (0, HY, z * 1.05), (1.15, 1.15, 0.4), 24, 14)]
    b += [tb("paint_gold", [(0, HY + 11.6, 0.9), (0, HY + 10.2, 0.9)], [0.75, 0.05], 3), bx("paint_navy", (0, HY + 12.2, 0), (2.6, 1.1, 2.2), 0.3)] + [tb("metal_frame", [(1.0 * s, 8.6, -2.6), (2.3 * s, HY + 6.0, -2.9), (0.9 * s, HY + 12.0, -0.8)], [0.24, 0.2, 0.18], 10) for s in (1, -1)]
    b += bulbs((0, HY + 12.2, 1.12), 0.42, 8, "z", "glow_pink", 0.1)
    t.part("base", (0, 0, 0), b)
    w = [rg("paint_teal", (0, 0, 0), (0, 0, 1), 9.0, 0.3, 80, 10), rg("paint_gold", (0, 0, 0.45), (0, 0, 1), 8.4, 0.14, 80, 8), rg("paint_gold", (0, 0, -0.45), (0, 0, 1), 8.4, 0.14, 80, 8), rg("paint_gold", (0, 0, 0), (0, 0, 1), 4.2, 0.17, 60, 8), cy("metal_frame", (0, 0, -1.7), (0, 0, 1.7), 0.6)]
    for k in range(8):
        a = k * TAU / 8
        c, s = math.cos(a), math.sin(a)
        w += [tb(("paint_white", "paint_red")[k % 2], [(c * 1.2, s * 1.2, 0), (c * 8.9, s * 8.9, 0)], [0.24, 0.17], 10), tb("metal_frame", [(c * 4.2, s * 4.2, 0), (math.cos(a + TAU / 16) * 8.9, math.sin(a + TAU / 16) * 8.9, 0)], [0.09, 0.09], 8), tb("metal_frame", [(c * 4.2, s * 4.2, 0), (math.cos(a - TAU / 16) * 8.9, math.sin(a - TAU / 16) * 8.9, 0)], [0.09, 0.09], 8)]
        w += [el("glow_bulb", (c * r_, s * r_, 0.3), (0.12, 0.12, 0.12), 8, 6) for r_ in (2.2, 3.2, 5.2, 6.2, 7.2)]
    w += bulbs((0, 0, 0.38), 9.0, 40, "z", s=0.13)
    t.part("wheel", (0, HY, 0), w)
    t.part("hub", (0, HY, 1.75), [cy("paint_red", (0, 0, -0.35), (0, 0, 0.35), 2.0, 1.85, 40), rg("paint_gold", (0, 0, 0.36), (0, 0, 1), 1.72, 0.17, 44, 8), cy("glow_hot", (0, 0, 0.34), (0, 0, 0.42), 1.5, 1.45, 36), el("metal_frame", (0, 0, 0.42), (0.6, 0.6, 0.35), 20, 12)] + [bx("metal_frame", (math.cos(a) * 1.0, math.sin(a) * 1.0, 0.44), (0.9, 0.12, 0.1), 0.3, (0, 0, math.degrees(a))) for a in [k * TAU / 6 for k in range(6)]])
    for s, n in ((1, "door_r"), (-1, "door_l")):
        v, f = [], []
        N = 14
        for z in (0.0, 0.22):
            v.append(G(0, 1.75, z)); v.append(G(0, -1.75, z))
            for i in range(N + 1):
                a = -math.pi / 2 + math.pi * i / N
                v.append(G(s * math.cos(a) * 1.75, math.sin(a) * 1.75, z))
        m = N + 3
        for z in (0, 1):
            o = z * m
            f += [(o + 1, o + 2 + i, o + 3 + i) for i in range(N)] + [(o, o + 1, o + 2 + N)]
        f += [(2 + i, 3 + i, m + 3 + i, m + 2 + i) for i in range(N)] + [(0, 1, m + 1, m)]
        t.part(n, (0, HY, 2.22), [(v, f, "paint_gold"), el("paint_red", (s * 0.75, 0, 0.24), (0.5, 0.8, 0.07), 18, 10), el("glow_bulb", (s * 0.75, 0.0, 0.33), (0.16, 0.16, 0.06), 10, 7)])
    t.save(OUT + "/fair", PREV, view=((0, 10, 0), 40, -24), distance=0.8)

paint(paint_body=((0.9, 0.3, 0.3), 0.35, 0.1), glow_sign=((1.0, 0.9, 0.6), 0.2, 0, 2.5))
if want("wheel_cabin"):
    p = [tb("paint_body", [(0, -2.3, 0), (0, -2.0, 0), (0, -1.3, 0), (0, -1.1, 0)], [0.6, 1.0, 1.15, 1.1], 24), rg("paint_gold", (0, -1.12, 0), (0, 1, 0), 1.12, 0.08, 32, 7), tb("paint_body", [(0, -0.12, 0), (0, 0.1, 0), (0, 0.42, 0), (0, 0.55, 0)], [1.3, 1.1, 0.3, 0.1], 24), rg("paint_gold", (0, -0.12, 0), (0, 1, 0), 1.28, 0.07, 32, 7), cy("metal_frame", (0, 0.4, 0), (0, 0.9, 0), 0.09)]
    p += [cy("brass_band", (math.cos(a) * 1.05, -1.12, math.sin(a) * 1.05), (math.cos(a) * 1.05, -0.1, math.sin(a) * 1.05), 0.05, n=8) for a in [k * TAU / 6 for k in range(6)]] + bulbs((0, -0.2, 0), 1.3, 12, s=0.07) + [el("glow_sign", (0, -1.6, 1.08), (0.42, 0.42, 0.1), 16, 9)]
    one("wheel_cabin", p, ((0, -0.8, 0), 6.5, -28))

# ------------------------------------------------------------ the fairground
def pole(x, z, y0, y1, r=0.07):
    n = 22
    pts = [(x + math.cos(k * 0.9) * r * 0.9, y0 + (y1 - y0) * k / n, z + math.sin(k * 0.9) * r * 0.9) for k in range(n + 1)]
    return [cy("brass_band", (x, y0, z), (x, y1, z), r, n=10), tb("paint_white", pts, [r * 0.35] * (n + 1), 5)]


if want("carousel"):
    t = Thing("carousel")
    t.part("base", (0, 0, 0), [cy("paint_navy", (0, 0, 0), (0, 0.45, 0), 6.4, 6.2, 56), rg("paint_gold", (0, 0.45, 0), (0, 1, 0), 6.15, 0.1, 64, 7)] + bulbs((0, 0.24, 0), 6.32, 36, s=0.09))
    d = [cy("wood_plank", (0, 0, 0), (0, 0.12, 0), 6.0, 6.0, 56), tb("paint_white", [(0, 0.1, 0), (0, 0.8, 0), (0, 3.6, 0), (0, 4.4, 0)], [1.5, 1.25, 1.2, 1.6], 12)]
    d += [bx(("glass_pane"), (math.cos(a) * 1.22, 2.1, math.sin(a) * 1.22), (0.6, 2.0, 0.06), 0.2, (0, 90 - math.degrees(a), 0)) for a in [k * TAU / 8 + 0.2 for k in range(8)]]
    for k in range(16):
        a0, a1 = k * TAU / 16, (k + 1) * TAU / 16
        m = "canvas_red" if k % 2 else "canvas_cream"
        rim, top = 6.5, 7.0
        V = [G(math.cos(a0) * rim, 4.5, math.sin(a0) * rim), G(math.cos(a1) * rim, 4.5, math.sin(a1) * rim), G(math.cos(a1) * 0.3, top, math.sin(a1) * 0.3), G(math.cos(a0) * 0.3, top, math.sin(a0) * 0.3)]
        V += [v + G(0, -0.08, 0) for v in V]
        d.append((V, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (3, 7, 4, 0)], m))
        am = (a0 + a1) / 2
        d += [tb(m, [(math.cos(am) * 6.45, 4.55, math.sin(am) * 6.45), (math.cos(am) * 6.45, 3.9, math.sin(am) * 6.45)], [1.2, 0.35], 10, 0.05, (math.cos(am), 0, math.sin(am))), el("glow_bulb", (math.cos(a0) * 6.55, 4.5, math.sin(a0) * 6.55), (0.1, 0.1, 0.1), 8, 6)]
    d += [el("paint_gold", (0, 7.15, 0), (0.45, 0.45, 0.45), 18, 12), cy("paint_gold", (0, 7.5, 0), (0, 8.6, 0), 0.06), el("glow_pink", (0, 8.7, 0), (0.2, 0.2, 0.2), 14, 9)]
    for k in range(8):
        a = k * TAU / 8
        d += pole(math.cos(a) * 4.6, math.sin(a) * 4.6, 0.1, 5.2)
    t.part("spin", (0, 0.45, 0), d)
    t.save(OUT + "/fair", PREV, view=((0, 3.6, 0), 24, -28), distance=0.6)

if want("horse"):
    p = [el("paint_body", (0, 0, 0), (0.3, 0.34, 0.62), 20, 13), tb("paint_body", [(0, 0.1, 0.42), (0, 0.5, 0.66), (0, 0.78, 0.78)], [0.24, 0.17, 0.14], 14), tb("paint_body", [(0, 0.86, 0.72), (0, 0.78, 0.95), (0, 0.66, 1.18)], [0.15, 0.14, 0.09], 12), bx("paint_gold", (0, 0.32, -0.02), (0.5, 0.12, 0.5), 0.6), bx("paint_red", (0, 0.2, -0.02), (0.66, 0.12, 0.6), 0.6), bx("paint_red", (0, 0.42, -0.24), (0.4, 0.2, 0.08), 0.6)]
    p += [tb("paint_gold", [(0, 0.98 - k * 0.12, 0.66 - k * 0.07), (0.02, 1.02 - k * 0.12, 0.5 - k * 0.08), (0.03, 0.86 - k * 0.12, 0.4 - k * 0.08)], [0.05, 0.07, 0.02], 7) for k in range(6)] + [tb("paint_gold", [(0, 0.2, -0.6), (0, 0.22, -0.86), (0, -0.1, -1.05), (0, -0.36, -1.0)], [0.08, 0.13, 0.12, 0.03], 10)] + [el("enamel_eye", (0.13 * s, 0.84, 0.88), (0.03, 0.04, 0.04), 8, 6) for s in (1, -1)] + [tb("paint_body", [(0.07 * s, 0.94, 0.72), (0.09 * s, 1.1, 0.72)], [0.05, 0.01], 7) for s in (1, -1)]
    for s, z, f in ((1, 0.42, 1), (-1, 0.42, 0.2), (1, -0.42, -0.6), (-1, -0.42, -1)):
        p += [tb("paint_body", [(0.18 * s, -0.12, z), (0.19 * s, -0.42, z + 0.2 * f), (0.19 * s, -0.72, z + 0.02 * f - 0.05)], [0.13, 0.075, 0.06], 10), cy("dark_trim", (0.19 * s, -0.72, z + 0.02 * f - 0.05), (0.19 * s, -0.82, z + 0.03 * f - 0.05), 0.065, 0.08, 10)]
    one("horse", p, ((0, 0.1, 0.1), 4.0, -50))

p = [bx("paint_red", (0, 0.55, 0), (2.0, 1.1, 1.6), 0.08), bx("paint_white", (0, 0.55, 0.81), (1.6, 0.7, 0.06), 0.1), bx("paint_gold", (0, 1.14, 0.1), (2.3, 0.1, 2.0), 0.3), bx("paint_navy", (0, 1.9, -0.7), (2.0, 1.5, 0.12), 0.1)] + [cy("brass_band", (0.92 * s, 1.1, z), (0.92 * s, 2.7, z), 0.05) for s in (1, -1) for z in (0.7, -0.7)]
for k in range(12):
    a0, a1 = k * TAU / 12, (k + 1) * TAU / 12
    V = [G(math.cos(a0) * 1.75, 2.65, math.sin(a0) * 1.5), G(math.cos(a1) * 1.75, 2.65, math.sin(a1) * 1.5), G(0, 3.7, 0)]
    V += [v + G(0, -0.06, 0) for v in V]
    p.append((V, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1)], "canvas_red" if k % 2 else "canvas_cream"))
p += [el("glow_bulb", (math.cos(a) * 1.72, 2.6, math.sin(a) * 1.47), (0.07, 0.07, 0.07), 8, 6) for a in [k * TAU / 14 for k in range(14)]] + [el("paint_gold", (0, 3.75, 0), (0.14, 0.14, 0.14), 12, 8), bx("glow_pink", (0, 2.42, 0.86), (1.3, 0.3, 0.05), 0.3), bx("glass_pane", (0, 1.7, 0.6), (1.6, 0.9, 0.03), 0.1)]
one("ticket_booth", p, ((0, 1.8, 0), 8.0, -28))

p = [bx("paint_red", (0, 0.95, 0), (1.4, 0.7, 0.9), 0.1), bx("glass_pane", (0, 1.85, 0), (1.3, 1.1, 0.84), 0.06), bx("paint_gold", (0, 2.45, 0), (1.5, 0.14, 1.0), 0.3), bx("paint_red", (0, 2.62, 0), (1.1, 0.22, 0.7), 0.4), bx("glow_bulb", (0, 2.64, 0.36), (0.8, 0.14, 0.03), 0.2)] + [el("canvas_cream", (R.uniform(-0.55, 0.55), 1.36 + R.uniform(0, 0.28), R.uniform(-0.33, 0.33)), (0.1, 0.09, 0.1), 8, 6, 0.5, 6, seed=k) for k in range(46)]
for s in (1, -1):
    p += [rg("paint_gold", (0.78 * s, 0.5, -0.05), (1, 0, 0), 0.48, 0.045, 30, 7)] + [cy("brass_band", (0.78 * s, 0.5, -0.05), (0.78 * s, 0.5 + math.cos(a) * 0.46, -0.05 + math.sin(a) * 0.46), 0.022, n=6) for a in [k * TAU / 8 for k in range(8)]] + [tb("brass_band", [(0.55 * s, 1.2, 0.45), (0.55 * s, 1.25, 0.8), (0.5 * s, 1.2, 0.95)], [0.03] * 3, 7)]
one("popcorn", p, ((0, 1.35, 0), 5.6, -30))

p = [cy("paint_navy", (0, 0, 0), (0, 0.3, 0), 0.25, 0.2, 16)]
for k in range(9):
    a, r_ = k * 2.4, 0.18 + 0.2 * math.sqrt(k)
    x, z, y = math.cos(a) * r_, math.sin(a) * r_, 3.1 - r_ * 0.9 + 0.3 * (k % 2)
    p += [el(("paint_red", "paint_gold", "paint_teal", "paint_pink", "paint_violet")[k % 5], (x, y, z), (0.27, 0.33, 0.27), 16, 11), tb("dark_trim", [(0, 0.3, 0), (x * 0.5, 1.6, z * 0.5), (x, y - 0.32, z)], [0.008] * 3, 4)]
one("balloons", p, ((0, 2.0, 0), 6.0, -20))

p = [cy("paint_navy", (0, 0, 0), (0, 0.35, 0), 0.24, 0.16, 14), cy("paint_teal", (0, 0.3, 0), (0, 4.4, 0), 0.075, 0.06, 12), el("glow_bulb", (0, 4.6, 0), (0.24, 0.24, 0.24), 16, 11), tb("paint_gold", [(0, 4.36, 0), (0, 4.46, 0)], [0.08, 0.18], 14)] + [tb("paint_gold", [(0, 3.6, 0), (0.3 * s, 3.8, 0), (0.5 * s, 3.7, 0)], [0.03] * 3, 7) for s in (1, -1)] + [el("glow_pink", (0.5 * s, 3.55, 0), (0.13, 0.13, 0.13), 12, 8) for s in (1, -1)]
one("fair_lamp", p, ((0, 2.4, 0), 7.5, -20))

# the great striped tent: radius 1, scaled up in the level
if want("big_top"):
    p = []
    n = 24
    for k in range(n):
        a0, a1 = k * TAU / n, (k + 1) * TAU / n
        m = "canvas_red" if k % 2 else "canvas_cream"
        P2 = lambda a, r_, y: G(math.cos(a) * r_, y, math.sin(a) * r_)
        rings = [(5.0, 0.0), (5.05, 2.4), (5.3, 2.55), (3.2, 3.5), (1.5, 4.7), (0.35, 6.2)]
        V = [P2(a, r_, y) for r_, y in rings for a in (a0, a1)]
        V += [v * 0.985 for v in V]
        q = len(rings) * 2
        F = []
        for i in range(len(rings) - 1):
            F += [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2), (q + i * 2 + 2, q + i * 2 + 3, q + i * 2 + 1, q + i * 2)]
        p.append((V, F, m))
        am = (a0 + a1) / 2
        p += [tb("canvas_cream" if k % 2 else "canvas_red", [(math.cos(am) * 5.28, 2.6, math.sin(am) * 5.28), (math.cos(am) * 5.28, 2.2, math.sin(am) * 5.28)], [0.68, 0.2], 9, 0.05, (math.cos(am), 0, math.sin(am))), el("glow_bulb", (math.cos(a0) * 5.36, 2.6, math.sin(a0) * 5.36), (0.07, 0.07, 0.07), 8, 6)]
    p += [cy("paint_gold", (0, 6.0, 0), (0, 7.6, 0), 0.06), el("paint_gold", (0, 6.25, 0), (0.3, 0.3, 0.3), 14, 9), ([G(0, 7.55, 0), G(0, 7.0, 0), G(0.55, 7.12, 0.08), G(1.1, 7.35, 0), G(0, 7.55, 0.02), G(0, 7.0, 0.02), G(0.55, 7.12, 0.1), G(1.1, 7.35, 0.02)], [(0, 1, 2, 3), (7, 6, 5, 4)], "canvas_red")]
    one("big_top", p, ((0, 3.4, 0), 19, -20), 0.6)

p = [cy("paint_white", (0, 0, 0), (0, 0.14, 0), 1.9, 1.85, 40), rg("paint_gold", (0, 0.14, 0), (0, 1, 0), 1.7, 0.05, 40, 6), tb("paint_body", [(0, 0.14, 0), (0, 0.3, 0), (0, 0.8, 0), (0, 1.3, 0)], [0.8, 1.15, 1.45, 1.55], 32), rg("paint_gold", (0, 1.3, 0), (0, 1, 0), 1.55, 0.07, 44, 7), cy("paint_navy", (0, 1.05, 0), (0, 1.1, 0), 1.45, 1.45, 32), rg("paint_body", (1.75, 0.8, 0), (0, 0, 1), 0.38, 0.09, 24, 8), rg("paint_white", (0, 0.72, 0), (0, 1, 0), 1.42, 0.05, 40, 6)]
one("teacup", p, ((0, 0.6, 0), 6.0, -25))

p = [el("paint_gold", (0, 0, 0), (0.36, 0.26, 0.12), 18, 11), el("paint_gold", (0.27, 0.27, 0), (0.17, 0.17, 0.11), 14, 9), tb("paint_beak", [(0.42, 0.26, 0), (0.58, 0.23, 0)], [0.07, 0.03], 8, 0.6), el("enamel_eye", (0.31, 0.32, 0.1), (0.03, 0.035, 0.02), 8, 6), el("paint_red", (-0.04, 0.0, 0.12), (0.17, 0.17, 0.03), 18, 8), el("paint_white", (-0.04, 0.0, 0.14), (0.11, 0.11, 0.025), 16, 8), el("paint_red", (-0.04, 0.0, 0.158), (0.05, 0.05, 0.02), 12, 7), tb("paint_gold", [(-0.3, 0.08, 0), (-0.48, 0.24, 0)], [0.1, 0.02], 8, 0.5), cy("metal_frame", (0, -0.6, 0), (0, -0.2, 0), 0.03)]
one("duck", p, ((0, 0, 0), 2.4, -15))

p = [tb("brass_band", [(0, 0, 0), (0, 0.12, 0), (0, 0.2, 0), (0, 0.34, 0)], [0.2, 0.22, 0.17, 0.19], 20), tb("glow_bulb", [(0, 0.34, 0), (0, 0.5, 0), (0, 0.85, 0), (0, 1.12, 0), (0, 1.26, 0)], [0.17, 0.26, 0.42, 0.34, 0.04], 24)] + [rg("brass_band", (0, 0.06 + k * 0.07, 0), (0, 1, 0), 0.2, 0.025, 22, 6) for k in range(4)]
one("golden_bulb", p, ((0, 0.6, 0), 3.0, -20))

p = [bx("paint_body", (0, 0.42, 0), (1.5, 0.5, 2.6), 0.4), bx("paint_body", (0, 0.78, 1.0), (1.4, 0.46, 0.7), 0.6), bx("paint_gold", (0, 0.66, 0), (1.56, 0.08, 2.62), 0.4), bx("dark_trim", (0, 0.76, -0.2), (1.2, 0.3, 1.6), 0.3), el("glow_bulb", (0.4, 0.76, 1.34), (0.13, 0.13, 0.06), 12, 8), el("glow_bulb", (-0.4, 0.76, 1.34), (0.13, 0.13, 0.06), 12, 8)] + [bx("paint_navy", (0, 1.1, z), (1.2, 0.7, 0.16), 0.4, (-8, 0, 0)) for z in (-0.35, -1.05)] + [cy("rubber_tyre", (0.72 * s, 0.16, z), (0.86 * s, 0.16, z), 0.2, n=18) for s in (1, -1) for z in (0.8, -0.8)] + [tb("steel_edge", [(-0.6, 0.9, 0.25), (-0.5, 1.15, 0.05), (0.5, 1.15, 0.05), (0.6, 0.9, 0.25)], [0.04] * 4, 8)]
one("coaster_car", p, ((0, 0.6, 0), 5.0, -38))

# a cuddly prize: a round bear
p = [el("fur_a", (0, 0.34, 0), (0.3, 0.32, 0.27), 18, 12, 0.06, 9), el("fur_a", (0, 0.78, 0.03), (0.27, 0.25, 0.25), 18, 12, 0.06, 9), el("canvas_cream", (0, 0.36, 0.17), (0.2, 0.22, 0.13), 14, 9), el("canvas_cream", (0, 0.72, 0.25), (0.12, 0.09, 0.09), 12, 8), el("enamel_eye", (0, 0.76, 0.34), (0.035, 0.028, 0.02), 8, 6)] + [el("fur_a", (0.2 * s, 0.98, 0), (0.1, 0.1, 0.06), 12, 8) for s in (1, -1)] + [el("enamel_eye", (0.1 * s, 0.84, 0.24), (0.03, 0.035, 0.02), 8, 6) for s in (1, -1)] + [el("fur_a", (0.3 * s, 0.44, 0.08), (0.1, 0.19, 0.11), 12, 8, rot=(0, 0, 30 * s)) for s in (1, -1)] + [el("fur_a", (0.17 * s, 0.1, 0.16), (0.12, 0.11, 0.19), 12, 8) for s in (1, -1)] + [bx("paint_red", (0.08 * s, 0.56, 0.22), (0.14, 0.1, 0.05), 0.5, (0, 0, 20 * s)) for s in (1, -1)]
one("bear", p, ((0, 0.55, 0), 2.6, -22))
