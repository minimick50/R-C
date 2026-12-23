"""Builds everything that belongs to Farthing, the sorting-office world of Episode 12: three enemies, the Grand Sorter and the props.
Run:  python farthing.py <out_dir> [preview_dir] [name ...]
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(canvas_card=((0.76, 0.55, 0.33), 0.9, 0), canvas_paper=((0.95, 0.91, 0.8), 0.9, 0), paint_red=((0.78, 0.16, 0.14), 0.4, 0.1), paint_blue=((0.1, 0.28, 0.42), 0.42, 0.1),
      paint_cream=((0.94, 0.88, 0.74), 0.5, 0.05), brass_band=((0.84, 0.62, 0.28), 0.3, 0.9), dark_trim=((0.09, 0.09, 0.11), 0.55, 0.2), metal_frame=((0.4, 0.42, 0.46), 0.4, 0.8),
      leather_glove=((0.82, 0.13, 0.12), 0.45, 0), steel_spring=((0.7, 0.72, 0.76), 0.3, 0.9), rubber_ink=((0.1, 0.09, 0.2), 0.6, 0), wood_handle=((0.5, 0.3, 0.16), 0.55, 0),
      cloth_string=((0.92, 0.86, 0.7), 0.9, 0), glow_eye=((1.0, 0.82, 0.35), 0.2, 0, 4.0), glow_throat=((1.0, 0.5, 0.2), 0.2, 0, 2.5), glow_clock=((1.0, 0.94, 0.75), 0.2, 0, 1.2),
      tiles_roof=((0.12, 0.33, 0.44), 0.6, 0), bricks_wall=((0.74, 0.34, 0.26), 0.85, 0), plain_ink=((0.12, 0.1, 0.25), 0.7, 0), plain_white=((0.98, 0.96, 0.9), 0.75, 0), plain_airred=((0.85, 0.2, 0.18), 0.75, 0), plain_airblue=((0.16, 0.35, 0.65), 0.75, 0))


def want(n):
    return not ONLY or n in ONLY


def both(t, name, pivot, fn, parent=None):
    ps = fn()
    t.part(name + "_r", pivot, ps, parent)
    t.part(name + "_l", (-pivot[0], pivot[1], pivot[2]), mirror_x(ps), parent)


def spring(mat, a, b, r, turns, thick=0.02):
    pts = []
    N = turns * 10
    for i in range(N + 1):
        k = i / N
        t = k * turns * math.tau
        pts.append((a[0] + (b[0] - a[0]) * k + math.cos(t) * r, a[1] + (b[1] - a[1]) * k + math.sin(t) * r, a[2] + (b[2] - a[2]) * k))
    return tb(mat, pts, [thick] * len(pts), 6)


def stamp_mark(c, s=1.0, rot=(0, 0, 0)):
    return [bx("plain_white", c, (0.2 * s, 0.24 * s, 0.012), 0.1, rot, 3), bx("plain_airred", (c[0], c[1], c[2] + 0.006), (0.13 * s, 0.15 * s, 0.012), 0.2, rot, 3)]


# ------------------------------------------------------------ enemies
if want("enemy_boxer"):
    t = Thing("enemy_boxer")
    w = 1.0
    b = [bx("canvas_card", (0, 0, 0), (w, 0.72, 0.84), 0.12, n=7), bx("cloth_string", (0, 0, 0), (0.09, 0.745, 0.865), 0.1), bx("cloth_string", (0, 0.02, 0), (1.025, 0.07, 0.865), 0.1)]
    b += stamp_mark((0.32, 0.18, 0.425)) + [bx("canvas_paper", (-0.27, -0.16, 0.424), (0.3, 0.17, 0.012), 0.1, n=3)]
    b += [bx("plain_ink", (-0.27, -0.13 - k * 0.045, 0.432), (0.22 - k * 0.05, 0.014, 0.008), 0.2, n=3) for k in range(3)]
    b += [bx("dark_trim", (0, 0.37, 0), (0.88, 0.05, 0.72), 0.2)]
    t.part("body", (0, 0.72, 0), b)
    lid = [bx("canvas_card", (0, 0.07, 0.42), (1.06, 0.14, 0.9), 0.15, n=7), bx("cloth_string", (0, 0.075, 0.42), (0.095, 0.16, 0.925), 0.1),
           el("cloth_string", (0.11, 0.17, 0.42), (0.13, 0.05, 0.07), 12, 8, rot=(0, 25, 15)), el("cloth_string", (-0.11, 0.17, 0.42), (0.13, 0.05, 0.07), 12, 8, rot=(0, -25, -15)), el("cloth_string", (0, 0.17, 0.42), (0.05, 0.05, 0.05), 10, 8)]
    t.part("head", (0, 1.1, -0.42), lid, "body")
    t.part("eye", (0, 1.13, 0.3), [el("glow_eye", (0.17, 0, 0), (0.09, 0.075, 0.05), 12, 8), el("glow_eye", (-0.17, 0, 0), (0.09, 0.075, 0.05), 12, 8), bx("dark_trim", (0.17, 0.07, 0.01), (0.22, 0.04, 0.08), 0.3, (0, 0, 18)), bx("dark_trim", (-0.17, 0.07, 0.01), (0.22, 0.04, 0.08), 0.3, (0, 0, -18))], "body")
    both(t, "arm", (0.52, 0.86, 0.08), lambda: [cy("metal_frame", (-0.06, 0, 0), (0.08, 0, 0), 0.1), spring("steel_spring", (0.08, 0, 0.02), (0.1, 0.05, 0.5), 0.085, 5, 0.018)])
    # The gloves are parts of their own, so that a punch stretches the spring and not the leather
    for n, m, side in (("glove_l", "arm_l", -1), ("glove_r", "arm_r", 1)):
        t.part(n, ((0.52 + 0.1) * side, 0.86 + 0.05, 0.08 + 0.5), [el("leather_glove", (0, 0.02, 0.22), (0.2, 0.19, 0.23), 18, 12), el("leather_glove", (-0.16 * side, 0.07, 0.18), (0.08, 0.09, 0.13), 12, 8), cy("plain_white", (0, 0.01, -0.03), (0, 0.01, 0.06), 0.13, 0.14)], m)
    both(t, "leg", (0.26, 0.4, 0), lambda: [spring("steel_spring", (0, 0.0, 0), (0, -0.01, 0.0), 0.06, 1, 0.015), tb("metal_frame", [(0, 0, 0), (0, -0.28, 0)], [0.05, 0.05], 10), bx("dark_trim", (0, -0.33, 0.07), (0.2, 0.13, 0.34), 0.6, n=6), bx("plain_white", (0, -0.385, 0.07), (0.22, 0.04, 0.36), 0.4)])
    t.save(OUT, PREV, view=((0, 0.8, 0), 3.8, -32))

if want("enemy_stamper"):
    t = Thing("enemy_stamper")
    b = [bx("wood_handle", (0, 0.0, 0), (1.25, 0.42, 0.95), 0.3, n=8), bx("rubber_ink", (0, -0.27, 0), (1.3, 0.16, 1.0), 0.15), bx("brass_band", (0, -0.17, 0), (1.33, 0.07, 1.03), 0.3), bx("canvas_paper", (0, 0.0, 0.48), (0.8, 0.26, 0.02), 0.1),
         bx("plain_airred", (0, 0.0, 0.492), (0.62, 0.13, 0.012), 0.1, n=3), cy("brass_band", (0, 0.2, 0), (0, 0.32, 0), 0.3, 0.24, 24)]
    t.part("body", (0, 0.36, 0), b)
    h = [tb("wood_handle", [(0, 0, 0), (0, 0.25, 0), (0, 0.55, 0), (0, 0.85, 0), (0, 1.1, 0), (0, 1.32, 0), (0, 1.42, 0)], [0.17, 0.12, 0.13, 0.24, 0.31, 0.25, 0.06], 24), rg("brass_band", (0, 0.32, 0), (0, 1, 0), 0.135, 0.035), rg("brass_band", (0, 0.72, 0), (0, 1, 0), 0.2, 0.03),
         bx("paint_blue", (0, 1.36, 0), (0.62, 0.1, 0.62), 0.9, n=8), cy("paint_blue", (0, 1.38, 0), (0, 1.62, 0), 0.24, 0.27, 24), bx("dark_trim", (0, 1.36, 0.3), (0.42, 0.04, 0.24), 0.6), bx("brass_band", (0, 1.5, 0.255), (0.16, 0.13, 0.04), 0.4)]
    t.part("head", (0, 0.66, 0), h, "body")
    t.part("eye", (0, 1.7, 0.26), [el("glow_eye", (0, 0, 0), (0.13, 0.1, 0.06), 14, 10), rg("brass_band", (0, 0, 0.01), (0, 0, 1), 0.14, 0.025, 24, 6)], "head")
    both(t, "arm", (0.34, 1.38, 0), lambda: [el("brass_band", (0, 0, 0), (0.08, 0.08, 0.08), 12, 8), tb("metal_frame", [(0.02, 0, 0), (0.24, -0.1, 0.04), (0.34, -0.36, 0.14)], [0.045, 0.04, 0.04], 10), el("plain_white", (0.35, -0.44, 0.17), (0.1, 0.1, 0.1), 12, 8)], "head")
    t.save(OUT, PREV, view=((0, 1.05, 0), 4.8, -30))

if want("enemy_paperwing"):
    t = Thing("enemy_paperwing")

    def fold(mat, pts, thick=0.02):
        P_ = [G(*q) for q in pts]
        n = (P_[1] - P_[0]).cross(P_[2] - P_[0]).normalized() * thick
        k = len(P_)
        f = [tuple(range(k)), tuple(reversed(range(k, 2 * k)))] + [(i, k + i, k + (i + 1) % k, (i + 1) % k) for i in range(k)]
        return [q + n for q in P_] + [q - n for q in P_], f, mat
    b = [fold("plain_white", [(0, 0.06, 0.55), (0.13, -0.02, 0.1), (0, 0.24, 0.0)]), fold("canvas_paper", [(0, 0.06, 0.55), (0, 0.24, 0.0), (-0.13, -0.02, 0.1)]), fold("plain_white", [(0, 0.24, 0), (0.13, -0.02, 0.1), (0.05, 0.02, -0.5)]), fold("canvas_paper", [(0, 0.24, 0), (0.05, 0.02, -0.5), (-0.05, 0.02, -0.5), (-0.13, -0.02, 0.1)]),
         fold("canvas_paper", [(0, 0.06, 0.55), (-0.13, -0.02, 0.1), (0.13, -0.02, 0.1)]), fold("plain_airred", [(0, 0.05, -0.42), (0.28, 0.3, -0.85), (0, 0.14, -0.78)]), fold("plain_airblue", [(0, 0.05, -0.42), (0, 0.14, -0.78), (-0.28, 0.3, -0.85)]),
         fold("plain_white", [(0, 0.1, 0.5), (0.08, 0.32, 0.72), (0, 0.36, 0.7)]), fold("canvas_paper", [(0, 0.1, 0.5), (0, 0.36, 0.7), (-0.08, 0.32, 0.72)]), fold("plain_airred", [(0.05, 0.36, 0.68), (0, 0.24, 1.05), (-0.05, 0.36, 0.68)])]
    t.part("body", (0, 0.4, 0), b)
    t.part("eye", (0, 0.72, 0.74), [el("glow_eye", (0.055, 0, 0), (0.035, 0.035, 0.035), 8, 6), el("glow_eye", (-0.055, 0, 0), (0.035, 0.035, 0.035), 8, 6)], "body")
    both(t, "arm", (0.05, 0.56, 0.1), lambda: [fold("plain_white", [(0, 0, 0.3), (0.75, 0.16, 0.12), (0.7, 0.14, -0.3), (0, 0, -0.35)]), fold("plain_airblue", [(0.75, 0.16, 0.12), (1.35, 0.0, -0.2), (0.7, 0.14, -0.3)]), fold("plain_airred", [(0.3, 0.075, 0.24), (0.42, 0.105, 0.21), (0.4, 0.1, -0.3), (0.28, 0.07, -0.31)], 0.03)], "body")
    t.save(OUT, PREV, view=((0, 0.5, 0), 3.8, -35))

# ------------------------------------------------------------ the Grand Sorter
if want("boss_sorter"):
    t = Thing("boss_sorter")
    base = [bx("dark_trim", (0, 0.5, 0), (8.4, 1.0, 6.4), 0.25), bx("paint_blue", (0, 1.25, 0), (7.6, 0.7, 5.8), 0.2), bx("brass_band", (0, 0.95, 0), (8.0, 0.18, 6.1), 0.3)]
    for s in (1, -1):
        for k in range(4):
            base.append(cy("metal_frame", (4.0 * s, 0.62, -2.2 + k * 1.45), (4.45 * s, 0.62, -2.2 + k * 1.45), 0.6, 0.6, 20))
            base.append(cy("brass_band", (4.45 * s, 0.62, -2.2 + k * 1.45), (4.55 * s, 0.62, -2.2 + k * 1.45), 0.22, 0.16, 16))
    t.part("base", (0, 0, 0), base)
    b = [bx("paint_red", (0, 3.6, -0.6), (6.6, 6.4, 4.0), 0.12, n=8), bx("brass_band", (0, 0.55, -0.6), (6.9, 0.35, 4.3), 0.3), bx("brass_band", (0, 6.75, -0.6), (6.9, 0.3, 4.3), 0.3), bx("paint_blue", (0, 7.0, -0.6), (6.3, 0.4, 3.8), 0.3)]
    for i in range(5):              # pigeonholes over the mouth, letters poking out
        for j in range(2):
            x, y = -2.32 + i * 1.16, 5.2 + j * 0.8
            b.append(bx("dark_trim", (x, y, 1.38), (0.96, 0.62, 0.12), 0.1))
            b += [bx("brass_band", (x, y - 0.35, 1.43), (1.04, 0.07, 0.14), 0.3), bx("canvas_paper" if (i + j) % 2 else "plain_white", (x + 0.12 * ((i * 3 + j) % 3 - 1), y - 0.08, 1.45), (0.62, 0.4, 0.1), 0.1, (0, 0, 7 * ((i + j * 2) % 3 - 1)))]
    b += [bx("dark_trim", (0, 2.75, 1.3), (4.5, 3.3, 0.5), 0.12)]
    for s in (1, -1):               # the mouth's frame and side pipes
        b += [bx("brass_band", (2.42 * s, 2.75, 1.5), (0.36, 3.7, 0.5), 0.4), tb("brass_band", [(3.3 * s, 1.4, -1.2), (4.0 * s, 2.4, -1.4), (4.0 * s, 5.2, -1.4), (3.3 * s, 6.3, -1.2)], [0.34, 0.34, 0.34, 0.34], 16), rg("dark_trim", (4.0 * s, 3.8, -1.4), (0, 1, 0), 0.36, 0.09)]
    b += [bx("brass_band", (0, 4.55, 1.5), (5.2, 0.34, 0.5), 0.4), bx("brass_band", (0, 0.98, 1.5), (5.2, 0.34, 0.5), 0.4)]
    t.part("body", (0, 1.4, 0), b, "base")
    t.part("throat", (0, 4.15, 1.45), [bx("glow_throat", (0, 0, 0), (4.0, 2.9, 0.2), 0.3), rg("dark_trim", (0, 0, 0.12), (0, 0, 1), 1.0, 0.14, 32, 6), rg("dark_trim", (0, 0, 0.14), (0, 0, 1), 0.45, 0.1, 24, 6)], "body")
    for nm, y, s in (("jaw_top", 5.8, -1), ("jaw_bottom", 2.5, 1)):
        ps = [bx("paint_cream", (0, s * 0.82, 0), (4.5, 1.64, 0.3), 0.15)]
        for k in range(4):
            ps.append(bx("paint_red" if k % 2 else "paint_blue", (-1.68 + k * 1.12, s * 1.05, 0.17), (0.62, 0.9, 0.06), 0.2, (0, 0, 24)))
        ps.append(bx("metal_frame", (0, s * 1.62, 0), (4.5, 0.14, 0.4), 0.3))
        t.part(nm, (0, y, 2.0), ps, "body")
    h = [cy("paint_red", (0, 0, 0), (0, 1.5, 0), 1.7, 1.7, 36), cy("brass_band", (0, 0.0, 0), (0, 0.24, 0), 1.85, 1.85, 36), cy("brass_band", (0, 1.4, 0), (0, 1.62, 0), 1.95, 1.9, 36), el("paint_red", (0, 1.6, 0), (1.85, 0.8, 1.85), 32, 14),
         el("brass_band", (0, 2.45, 0), (0.24, 0.3, 0.24), 14, 10), bx("dark_trim", (0, 0.42, 1.62), (1.9, 0.16, 0.2), 0.3), cy("glow_clock", (0, 1.0, 1.62), (0, 1.0, 1.78), 0.62, 0.62, 32), rg("brass_band", (0, 1.0, 1.75), (0, 0, 1), 0.66, 0.1, 36, 8)]
    h += [bx("dark_trim", (0.62 * 0.8 * math.sin(k * math.tau / 12), 1.0 + 0.62 * 0.8 * math.cos(k * math.tau / 12), 1.79), (0.05, 0.1, 0.03), 0.2, (0, 0, -k * 30), 3) for k in range(12)]
    t.part("head", (0, 8.6, -0.6), h, "body")
    t.part("hand_long", (0, 9.6, 1.23), [bx("dark_trim", (0, 0.2, 0), (0.07, 0.5, 0.03), 0.3)], "head")
    t.part("hand_short", (0, 9.6, 1.25), [bx("plain_airred", (0, 0.13, 0), (0.09, 0.34, 0.03), 0.3)], "head")

    def arm():
        return [el("brass_band", (0, 0, 0), (0.75, 0.75, 0.75), 20, 14), tb("metal_frame", [(0.3, 0, 0), (1.7, 0.5, 0.8), (2.2, -0.4, 2.2)], [0.36, 0.34, 0.32], 16), el("brass_band", (2.2, -0.45, 2.25), (0.5, 0.5, 0.5), 16, 12), tb("wood_handle", [(2.2, -0.5, 2.25), (2.2, -1.2, 2.25), (2.2, -1.9, 2.25), (2.2, -2.6, 2.25)], [0.34, 0.44, 0.3, 0.42], 20),
                bx("wood_handle", (2.2, -2.9, 2.25), (2.3, 0.6, 1.9), 0.3, n=8), bx("brass_band", (2.2, -3.22, 2.25), (2.4, 0.12, 2.0), 0.3), bx("rubber_ink", (2.2, -3.42, 2.25), (2.3, 0.3, 1.9), 0.15)]
    both(t, "arm", (3.5, 6.4, 0.2), arm, "body")
    t.save(OUT, PREV, samples=20, distance=1.2, view=((0, 5.6, 0), 24, -28))

if want("sorter_core"):
    t = Thing("sorter_core")
    t.part("frame", (0, 0, 0), [cy("dark_trim", (0, 0, 0), (0, 0.5, 0), 1.7, 1.4, 32), cy("brass_band", (0, 0.5, 0), (0, 0.8, 0), 1.0, 0.8, 32)] + [tb("brass_band", [(math.cos(a) * 1.35, 0.4, math.sin(a) * 1.35), (math.cos(a) * 1.75, 2.2, math.sin(a) * 1.75), (math.cos(a) * 0.9, 3.9, math.sin(a) * 0.9), (0, 4.2, 0)], [0.14, 0.12, 0.1, 0.12], 10) for a in (0.78, 2.35, 3.92, 5.5)])
    for nm, r, ax in (("ring_a", 1.15, (0, 1, 0)), ("ring_b", 0.95, (1, 0, 0))):
        t.part(nm, (0, 2.3, 0), [rg("brass_band", (0, 0, 0), ax, r, 0.09, 40, 8)] + [bx("brass_band", ((math.cos(k * math.tau / 12) * (r + 0.12), 0, math.sin(k * math.tau / 12) * (r + 0.12)) if ax[1] else (0, math.cos(k * math.tau / 12) * (r + 0.12), math.sin(k * math.tau / 12) * (r + 0.12))), (0.16, 0.16, 0.16), 0.2, n=3) for k in range(12)])
    t.part("heart", (0, 2.3, 0), [el("glow_throat", (0, 0, 0), (0.66, 0.66, 0.66), 24, 16)])
    t.save(OUT, PREV, view=((0, 2.2, 0), 9, -30))

# ------------------------------------------------------------ props
if want("post_box"):
    t = Thing("post_box")
    t.part("box", (0, 0, 0), [cy("dark_trim", (0, 0, 0), (0, 0.16, 0), 0.48, 0.46, 28), cy("paint_red", (0, 0.16, 0), (0, 1.5, 0), 0.42, 0.42, 28), cy("brass_band", (0, 1.46, 0), (0, 1.56, 0), 0.5, 0.48, 28), el("paint_red", (0, 1.56, 0), (0.48, 0.22, 0.48), 26, 12), el("brass_band", (0, 1.8, 0), (0.07, 0.08, 0.07), 10, 8),
                              bx("dark_trim", (0, 1.22, 0.4), (0.46, 0.08, 0.1), 0.3), bx("brass_band", (0, 1.31, 0.42), (0.54, 0.05, 0.1), 0.3), bx("plain_white", (0, 0.86, 0.415), (0.32, 0.36, 0.03), 0.1)] + [bx("plain_ink", (0, 0.96 - k * 0.07, 0.435), (0.22, 0.02, 0.01), 0.1, n=3) for k in range(4)])
    t.save(OUT, PREV, view=((0, 0.9, 0), 3.6, -30))

if want("parcel_stack"):
    t = Thing("parcel_stack")
    ps = []
    for c, s, r in [((0, 0.8, 0), (2.0, 1.6, 1.8), 4), ((1.5, 0.5, 0.5), (1.1, 1.0, 1.2), -18), ((-0.2, 2.1, 0.05), (1.4, 1.0, 1.3), 21), ((0.1, 2.95, 0), (0.8, 0.7, 0.8), -9), ((-1.4, 0.42, 0.6), (0.9, 0.84, 0.9), 33)]:
        ca, sa = math.cos(math.radians(r)), math.sin(math.radians(r))
        ps += [bx("canvas_card", c, s, 0.08, (0, r, 0), 6), bx("cloth_string", c, (0.1, s[1] + 0.03, s[2] + 0.03), 0.1, (0, r, 0)), bx("cloth_string", c, (s[0] + 0.03, 0.09, s[2] + 0.03), 0.1, (0, r, 0))]
        f = (c[0] + sa * (s[2] / 2 + 0.012) + ca * s[0] * 0.28, c[1] + s[1] * 0.25, c[2] + ca * (s[2] / 2 + 0.012) - sa * s[0] * 0.28)
        ps.append(bx("plain_airred", f, (0.24, 0.3, 0.02), 0.1, (0, r, 0), 3))
    t.part("stack", (0, 0, 0), ps)
    t.save(OUT, PREV, view=((0, 1.6, 0), 7.5, -30))

if want("clock_tower"):
    t = Thing("clock_tower")
    ps = [bx("bricks_wall", (0, 7, 0), (6, 14, 6), 0.03, n=4), bx("paint_cream", (0, 0.6, 0), (6.8, 1.2, 6.8), 0.1), bx("paint_cream", (0, 9.6, 0), (6.6, 0.5, 6.6), 0.2), bx("paint_cream", (0, 14.1, 0), (7.0, 0.7, 7.0), 0.2)]
    for sx in (1, -1):
        for sz in (1, -1):
            ps += [bx("paint_cream", (3.0 * sx, 7, 3.0 * sz), (0.7, 13, 0.7), 0.1), bx("paint_cream", (2.5 * sx, 16.0, 2.5 * sz), (0.6, 3.2, 0.6), 0.2)]
    for k in range(4):
        a = k * 90
        d = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        ps += [cy("glow_clock", (d[0] * 2.95, 11.8, d[1] * 2.95), (d[0] * 3.12, 11.8, d[1] * 3.12), 1.5, 1.5, 36), rg("brass_band", (d[0] * 3.1, 11.8, d[1] * 3.1), (d[0], 0, d[1]), 1.6, 0.16, 40, 8), bx("dark_trim", (d[0] * 3.16, 12.25, d[1] * 3.16), (0.14, 1.0, 0.06), 0.2, (0, a, 0)), bx("dark_trim", (d[0] * 3.16 + d[1] * 0.32, 11.95, d[1] * 3.16 - d[0] * 0.32), (0.75, 0.14, 0.06), 0.2, (0, a, 0)),
               bx("dark_trim", (d[0] * 3.0, 5.6, d[1] * 3.0), (1.5, 2.6, 0.2), 0.2, (0, a, 0)), bx("paint_cream", (d[0] * 3.05, 4.2, d[1] * 3.05), (2.0, 0.25, 0.5), 0.2, (0, a, 0))]
    ps += [bx("tiles_roof", (0, 17.8, 0), (7.4, 0.5, 7.4), 0.2), tb("tiles_roof", [(0, 17.9, 0), (0, 19.5, 0), (0, 21.6, 0), (0, 23.2, 0)], [4.6, 2.7, 1.1, 0.12], 4), el("brass_band", (0, 23.3, 0), (0.4, 0.4, 0.4), 14, 10), tb("brass_band", [(0, 14.5, 0), (0, 15.0, 0), (0, 15.8, 0), (0, 16.4, 0)], [1.3, 1.1, 0.8, 0.2], 24)]
    t.part("tower", (0, 0, 0), ps)
    t.save(OUT, PREV, samples=20, distance=1.5, view=((0, 11, 0), 44, -30))

if want("sorting_press"):
    t = Thing("sorting_press")
    t.part("frame", (0, 0, 0), [bx("paint_blue", (2.3 * s, 2.7, 0), (0.6, 5.4, 1.2), 0.2) for s in (1, -1)] + [bx("paint_blue", (0, 5.5, 0), (5.4, 0.9, 1.5), 0.2), bx("brass_band", (0, 5.02, 0), (5.5, 0.12, 1.6), 0.3), bx("plain_airred", (0, 5.5, 0.77), (3.0, 0.5, 0.05), 0.1)])
    t.part("ram", (0, 4.6, 0), [cy("steel_spring", (0, 0.6, 0), (0, -0.7, 0), 0.4, 0.4, 20), bx("wood_handle", (0, -0.9, 0), (3.5, 0.5, 1.9), 0.25), bx("brass_band", (0, -1.17, 0), (3.6, 0.12, 2.0), 0.3), bx("rubber_ink", (0, -1.34, 0), (3.5, 0.24, 1.9), 0.15)])
    t.save(OUT, PREV, view=((0, 2.8, 0), 12, -28))
