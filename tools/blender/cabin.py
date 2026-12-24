"""Inside the Tuppence (assets/models/cabin/*.glb): the hull runs along +Z from the ramp to the canopy, its floor at y = 0 (Godot axes).

Run:  python cabin.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, piece, span, studs, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(leather_red=((0.62, 0.17, 0.12), 0.6, 0), canvas_pad=((0.8, 0.68, 0.52), 0.9, 0), paint_orange=((0.93, 0.46, 0.13), 0.45, 0.1), quilt_blue=((0.2, 0.34, 0.5), 0.9, 0), leather_brown=((0.42, 0.24, 0.14), 0.6, 0), glass_screen=((0.1, 0.3, 0.4), 0.1, 0.1),
      enamel_blue=((0.09, 0.2, 0.38), 0.3, 0.05), enamel_cream=((0.92, 0.86, 0.72), 0.35, 0), brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), iron_cast=((0.24, 0.25, 0.28), 0.5, 0.7), paint_red=((0.78, 0.2, 0.16), 0.45, 0.1), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0),
      planks_wood=((0.34, 0.2, 0.12), 0.7, 0), canvas_paper=((0.93, 0.89, 0.79), 0.9, 0), glow_warm=((1.0, 0.8, 0.46), 0.3, 0, 2.2), glow_cool=((0.45, 0.88, 1.0), 0.3, 0, 2.2), steel_part=((0.7, 0.72, 0.76), 0.28, 0.9), glow_red=((1.0, 0.32, 0.2), 0.3, 0, 2.6), masonry_pale=((0.7, 0.66, 0.58), 0.85, 0))


def want(n):
    return not ONLY or n in ONLY


def least(*d):
    return np.min(np.stack(d), axis=0)


def fold(Q, n, off=0.0):
    r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 0], Q[:, 2]) - off
    k = np.round(a / (2 * math.pi / n)) * (2 * math.pi / n)
    return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)


def polar(Q):
    return np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 0], Q[:, 2])


def go(name, parts, view, distance=0.8):
    """parts: [name, pivot, pieces, parent]"""
    t = Thing(name)
    for n, piv, ps, *up in parts:
        d = G(*piv)
        t.part(n, piv, [([p - d for p in v], f, m) for v, f, m in ps], up[0] if up else None)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def ext(u, v, lo, hi):
    """a flat shape u between lo and hi along v"""
    return np.maximum(u, np.maximum(lo - v, v - hi))


def rect(a, b, ha, hb, r=0.0):
    qa, qb = np.abs(a) - ha + r, np.abs(b) - hb + r
    return np.hypot(np.maximum(qa, 0), np.maximum(qb, 0)) + np.minimum(np.maximum(qa, qb), 0) - r


def emblem(Q, c, s, z, t=0.07):
    """the winged envelope of the Vega Courier Service, facing +Z, s = half the width of the envelope"""
    x, y = np.abs(Q[:, 0] - c[0]) / s, (Q[:, 1] - c[1]) / s
    env = rect(x, y, 1.0, 0.68, 0.08)
    flap = np.abs(np.abs(y - 0.6 + x * 0.72)) - 0.05
    env = np.maximum(env, -np.maximum(np.maximum(flap, y - 0.7), t * 0.35 - (Q[:, 2] - z)))
    wings = []
    for k, (l, h) in enumerate(((1.75, 0.52), (1.5, 0.14), (1.2, -0.24))):
        u = (x - 1.08) / l
        wings.append(np.maximum(np.maximum(np.abs(y - h - u * (0.62 - 0.16 * k)) - 0.17 * (1.0 - 0.55 * np.clip(u, 0, 1)), -u), u - 1.0))
    d = least(env, *wings) * s
    return np.maximum(d, np.abs(Q[:, 2] - z) - t)


def hull(Q, g=0.0):
    """the inside of the hull: 8.6 wide, 4.3 high at the middle, flat floored; negative inside"""
    x, y = np.abs(Q[:, 0]) / 4.3, (Q[:, 1] - 1.7) / 2.6
    r = (x ** 3.0 + np.abs(y) ** 3.0) ** (1 / 3.0)
    return (r - 1.0) * 3.0 - g


# ------------------------------------------------------------------ the ship itself
if want("hull_bay"):
    # 2.5 along Z: padded wall panels between two ribs, a hand rail and a line of light, both sides at once
    span((-5.0, -0.4, -1.35), (5.0, 4.8, 1.35))

    def pads(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        a = np.arctan2((y - 1.7) / 2.6, x / 4.3)
        u = np.abs(np.sin(a * 5.2)) ** 0.5 * np.abs(np.cos(z * math.pi / 2.2)) ** 0.5
        d = np.abs(hull(Q, 0.12) + 0.13 * u) - 0.16
        return np.maximum(np.maximum(d, np.abs(z) - 1.1), np.maximum(0.55 - y, -9)) * 0.7

    def wall(Q):
        y = Q[:, 1]
        return np.maximum(np.maximum(np.abs(hull(Q, 0.22)) - 0.12, np.abs(Q[:, 2]) - 1.26), -0.2 - y) * 0.8

    def ribs(Q):
        z = np.abs(np.abs(Q[:, 2]) - 1.25)
        d = np.maximum(np.maximum(np.abs(hull(Q, -0.08)) - 0.2, z - 0.13), -0.1 - Q[:, 1])
        return np.maximum(d, np.abs(Q[:, 2]) - 1.25) * 0.8

    def trim(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]], axis=1)
        rail = cap(m, (3.98, 1.18, -1.25), (3.98, 1.18, 1.25), 0.05)
        post = least(*[cap(m, (3.98, 1.18, z), (4.3, 1.18, z), 0.035) for z in (-0.8, 0.8)])
        return np.maximum(least(rail, post), np.abs(Q[:, 2]) - 1.25)

    def stripe(Q):
        return np.maximum(np.maximum(np.abs(hull(Q, 0.02)) - 0.09, np.abs(Q[:, 1] - 0.36) - 0.14), np.abs(Q[:, 2]) - 1.25) * 0.8

    def light(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]], axis=1)
        return np.maximum(cap(m, (2.5, 3.92, -1.05), (2.5, 3.92, 1.05), 0.07), -9)
    go("hull_bay", [["body", (0, 0, 0), [piece("canvas_pad", pads, 6000, 0.05, 0.14), piece("steel_part", wall, 500, 0.09, 0.34), piece("enamel_cream", ribs, 900, 0.06, 0.22), piece("brass_gold", trim, 300, 0.035, 0.12), piece("paint_orange", stripe, 160, 0.06, 0.22), piece("glow_warm", light, 100, 0.04, 0.14)]]], ((0, 2.0, 0), 13.0, -32), 1.0)

if want("cockpit"):
    # the nose: z from 0 to 4.6, a desk of switches under the canopy, two seats behind it
    span((-4.6, -0.3, -0.2), (4.6, 4.7, 5.0))

    def nose(Q):
        k = np.interp(Q[:, 2], [0, 1.5, 3.2, 4.4], [0.0, 0.12, 0.7, 2.2])
        return hull(Q, 0.12 - k)

    def frame(Q):
        z = Q[:, 2]
        shell = np.maximum(np.maximum(np.abs(nose(Q)) - 0.11, np.maximum(-z, z - 4.5)), -0.2 - Q[:, 1])
        glass = np.maximum(np.maximum(1.75 - Q[:, 1], 0.7 - z), z - 4.3)
        ribs = least(*[np.abs(z - h) - 0.09 for h in (0.7, 1.9, 3.1, 4.25)], np.abs(Q[:, 0]) - 0.07, np.abs(np.abs(Q[:, 0]) - 2.0) - 0.07)
        return np.maximum(shell, -np.maximum(glass, -ribs)) * 0.75

    def desk(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        d = np.maximum(np.maximum(np.abs(x) - np.interp(z, [2.2, 3.6], [3.0, 2.2]), np.abs(z - 3.0) - 0.75), np.maximum(-0.1 - y, y - np.interp(z, [2.25, 2.7, 3.7], [0.85, 1.05, 1.5])))
        return np.maximum(d, -box(Q, (0, 0.3, 2.3), (2.4, 0.5, 0.45), 0.1)) * 0.85

    def screens(Q):
        out = []
        for u, w in ((-1.75, 0.42), (-0.62, 0.55), (0.62, 0.55), (1.75, 0.42)):
            P = Q - V(u, 1.36, 3.22)
            n = V(0, 0.76, -0.65)
            s = P @ n
            v = P @ V(0, 0.65, 0.76)
            out.append(np.maximum(rect(P[:, 0], v, w, 0.26, 0.05), np.abs(s) - 0.05))
        return least(*out)

    def knobs(Q):
        rng = np.random.default_rng(8)
        out = []
        for i in range(26):
            u = rng.uniform(-2.4, 2.4)
            z = rng.uniform(2.36, 2.68)
            y = np.interp(z, [2.25, 2.7], [0.87, 1.07])
            out.append(ball(Q, (u, y, z), rng.uniform(0.028, 0.045)))
        yoke = []
        for s in (-1, 1):
            c = V(s * 1.15, 1.12, 2.15)
            yoke += [cap(Q, (s * 1.15, 0.9, 2.5), tuple(c), 0.045), hoop(Q, tuple(c), 0.2, 0.035, (0, 0.35, 1.0)) if False else np.maximum(np.abs(np.hypot(Q[:, 0] - c[0], Q[:, 1] - c[1]) - 0.2) - 0.035, np.abs(Q[:, 2] - c[2]) - 0.035)]
        lever = least(cap(Q, (0, 1.0, 2.6), (0, 1.42, 2.42), 0.03), ball(Q, (0, 1.45, 2.4), 0.075))
        return least(*out, *yoke, lever)

    def seats(Q):
        out = []
        for s in (-1, 1):
            P = Q - V(s * 1.15, 0, 1.0)
            out.append(box(P, (0, 0.62, 0.1), (0.42, 0.13, 0.42), 0.1))
            b = np.stack([P[:, 0], P[:, 1] - 1.25, P[:, 2] + 0.36 + 0.2 * (P[:, 1] - 0.7)], axis=1)
            out.append(box(b, (0, 0, 0), (0.4, 0.62, 0.11), 0.1))
            out.append(box(b, (0, 0.78, 0.02), (0.24, 0.15, 0.1), 0.09))
            out.append(box(P, (0.5, 0.92, 0.05), (0.07, 0.06, 0.34), 0.05))
            out.append(box(P, (-0.5, 0.92, 0.05), (0.07, 0.06, 0.34), 0.05))
        return least(*out)

    def legs(Q):
        return least(*[cap(Q, (s * 1.15, 0, 1.05), (s * 1.15, 0.55, 1.05), 0.11) for s in (-1, 1)], *[ext(np.hypot(Q[:, 0] - s * 1.15, Q[:, 2] - 1.05) - 0.36, Q[:, 1], -0.02, 0.09) for s in (-1, 1)], *[cap(Q, (s * 1.15 + e * 0.5, 0.6, 0.9), (s * 1.15 + e * 0.5, 0.9, 0.9), 0.03) for s in (-1, 1) for e in (-1, 1)])
    go("cockpit", [["body", (0, 0, 0), [piece("enamel_cream", frame, 9000, 0.05, 0.12), piece("enamel_blue", desk, 700, 0.055, 0.2), piece("glow_cool", screens, 200, 0.035, 0.12), piece("brass_gold", knobs, 1100, 0.025, 0.08), piece("leather_brown", seats, 1400, 0.045, 0.16), piece("steel_part", legs, 500, 0.04, 0.14)]]], ((0, 1.9, 2.2), 13.0, 152), 1.0)

if want("bunk"):
    # a bed built into the side of the ship, 2.6 long (Z), its open side towards +X: drawers under, shelf over, a lamp
    span((-1.3, -0.1, -1.7), (1.1, 3.0, 1.7))

    def wood(Q):
        base = box(Q, (-0.1, 0.35, 0), (0.75, 0.36, 1.36), 0.05)
        dr = least(*[np.maximum(np.abs(rect(Q[:, 1] - 0.33, Q[:, 2] - z, 0.22, 0.38)) - 0.018, 0.62 - Q[:, 0]) for z in (-0.88, 0, 0.88)])
        ends = least(*[box(Q, (-0.1, 1.2, z), (0.75, 1.25, 0.06), 0.03) for z in (-1.4, 1.4)])
        shelf = box(Q, (-0.55, 2.0, 0), (0.28, 0.04, 1.36), 0.02)
        top = box(Q, (-0.1, 2.45, 0), (0.75, 0.06, 1.42), 0.03)
        return least(np.maximum(base, -dr), ends, shelf, top)

    def bed(Q):
        n = 0.03 * np.sin(Q[:, 2] * 5 + Q[:, 0] * 2) + 0.02 * np.sin(Q[:, 0] * 9)
        return box(Q, (-0.06, 0.86, 0.32), (0.76, 0.13, 1.0), 0.1) - n * 0.6

    def pillow(Q):
        return least(ell(Q, (-0.12, 0.95, -1.02), (0.5, 0.17, 0.3)), box(Q, (-0.1, 0.78, 0), (0.7, 0.09, 1.32), 0.06))

    def brass(Q):
        k = [ball(Q, (0.68, 0.35, z), 0.045) for z in (-0.88, 0, 0.88)]
        rail = cap(Q, (0.62, 2.3, -1.35), (0.62, 2.3, 1.35), 0.025)
        lampp = least(cap(Q, (-0.6, 1.75, -1.1), (-0.35, 1.62, -1.0), 0.02), ext(np.hypot(Q[:, 0] + 0.35, Q[:, 2] + 1.0) - np.interp(Q[:, 1], [1.45, 1.62], [0.13, 0.04]), Q[:, 1], 1.45, 1.63))
        return least(rail, lampp, *k)

    def curtain(Q):
        z = Q[:, 2]
        return np.maximum(np.maximum(np.abs(Q[:, 0] - 0.62 - 0.05 * np.sin(z * 26)) - 0.025, np.abs(z - 1.12) - 0.24), np.maximum(0.75 - Q[:, 1], Q[:, 1] - 2.28)) * 0.8

    def books(Q):
        rng = np.random.default_rng(2)
        z = -1.1
        out = []
        while z < 0.2:
            w = rng.uniform(0.035, 0.07)
            out.append(box(Q, (-0.56, 2.04 + 0.16, z), (0.15, rng.uniform(0.12, 0.17), w * 0.9), 0.01))
            z += w * 2 + 0.005
        return least(*out)
    go("bunk", [["body", (0, 0, 0), [piece("planks_wood", wood, 1100, 0.035, 0.13), piece("quilt_blue", bed, 500, 0.035, 0.13), piece("canvas_paper", pillow, 400, 0.035, 0.13), piece("brass_gold", brass, 600, 0.022, 0.07), piece("paint_orange", curtain, 700, 0.03, 0.1), piece("paint_red", books, 500, 0.025, 0.09), piece("glow_warm", lambda Q: ball(Q, (-0.35, 1.47, -1.0), 0.07), 60, 0.02, 0.07)]]], ((0, 1.25, 0), 7.6, 52), 1.0)

if want("galley"):
    # somewhere to make tea: a counter 2.2 long (Z) with its front to +X, a kettle, mugs on hooks, a cupboard over it
    span((-1.0, -0.1, -1.3), (0.9, 2.7, 1.3))

    def wood(Q):
        c = box(Q, (-0.2, 0.44, 0), (0.55, 0.46, 1.1), 0.04)
        dr = least(*[np.maximum(np.abs(rect(Q[:, 1] - 0.45, Q[:, 2] - z, 0.33, 0.31)) - 0.018, 0.31 - Q[:, 0]) for z in (-0.72, 0, 0.72)])
        up = box(Q, (-0.45, 2.1, 0), (0.3, 0.36, 1.1), 0.04)
        d2 = least(*[np.maximum(np.abs(rect(Q[:, 1] - 2.1, Q[:, 2] - z, 0.27, 0.48)) - 0.018, -0.19 - Q[:, 0]) for z in (-0.53, 0.53)])
        return np.minimum(np.maximum(c, -dr), np.maximum(up, -d2))

    def top(Q):
        t = box(Q, (-0.18, 0.95, 0), (0.62, 0.05, 1.16), 0.03)
        return np.maximum(t, -ell(Q, (-0.15, 1.0, 0.65), (0.3, 0.16, 0.34)))

    def kettle(Q):
        P = Q - V(-0.18, 1.0, -0.55)
        r, y = np.hypot(P[:, 0], P[:, 2]), P[:, 1]
        b = ext(r - np.interp(y, [0.05, 0.12, 0.3, 0.38], [0.2, 0.23, 0.17, 0.06]), y, 0.05, 0.39)
        sp = cap(P, (0, 0.17, 0.2), (0, 0.33, 0.37), 0.045, 0.025)
        h = np.maximum(np.abs(np.hypot(P[:, 2], P[:, 1] - 0.34) - 0.17) - 0.02, np.maximum(np.abs(P[:, 0]) - 0.02, 0.36 - P[:, 1]))
        tap = least(cap(Q, (-0.55, 0.98, 0.65), (-0.55, 1.35, 0.65), 0.025), cap(Q, (-0.55, 1.35, 0.65), (-0.28, 1.35, 0.65), 0.025), cap(Q, (-0.28, 1.35, 0.65), (-0.28, 1.25, 0.65), 0.025))
        kn = [ball(Q, (0.38, 0.5, z), 0.035) for z in (-0.72, 0, 0.72)] + [ball(Q, (-0.12, 2.1, z), 0.03) for z in (-0.12, 0.12)]
        return least(b, sp, h, tap, *kn)

    def mugs(c):
        def f(Q):
            out = []
            for i, z in enumerate((-0.85, -0.5, -0.15, 0.2, 0.55, 0.9)):
                if i % 2 != c:
                    continue
                P = Q - V(-0.3, 1.58, z)
                r = np.hypot(P[:, 0], P[:, 2])
                out.append(np.maximum(ext(r - 0.075, P[:, 1], -0.09, 0.09), -np.maximum(r - 0.058, -0.06 - P[:, 1])))
                out.append(np.maximum(np.abs(np.hypot(P[:, 0], P[:, 1]) - 0.05) - 0.012, np.abs(P[:, 2] - 0.1) - 0.05) if False else hoopy(P))
            return least(*out)
        return f

    def hoopy(P):
        return np.maximum(np.abs(np.hypot(P[:, 1], P[:, 2] - 0.085) - 0.045) - 0.011, np.abs(P[:, 0]) - 0.012)
    go("galley", [["body", (0, 0, 0), [piece("planks_wood", wood, 1000, 0.03, 0.11), piece("enamel_cream", top, 260, 0.035, 0.13), piece("brass_gold", kettle, 1200, 0.018, 0.06), piece("paint_orange", mugs(0), 500, 0.014, 0.05), piece("enamel_blue", mugs(1), 500, 0.014, 0.05), piece("glow_red", lambda Q: np.maximum(np.hypot(Q[:, 0] + 0.18, Q[:, 2] + 0.55) - 0.2, np.abs(Q[:, 1] - 1.01) - 0.02), 60, 0.02, 0.07)]]], ((0, 1.25, 0), 6.6, 55), 1.0)

if want("map_table"):
    # a round chart table 1.9 across with a ring of brass for a globe of light to float in
    span((-1.2, -0.1, -1.2), (1.2, 1.4, 1.2))

    def body_(Q):
        r, y = polar(Q)[0], Q[:, 1]
        return least(ext(r - np.interp(y, [0, 0.08, 0.14, 0.7, 0.86], [0.6, 0.58, 0.26, 0.24, 0.78]), y, 0, 0.86), ext(r - 0.95, y, 0.86, 0.95))

    def brass(Q):
        r, y = polar(Q)[0], Q[:, 1]
        t = fold(Q, 12)
        return least(np.maximum(np.abs(r - 0.95) - 0.04, np.abs(y - 0.92) - 0.06), np.maximum(np.abs(r - 0.5) - 0.045, np.abs(y - 0.97) - 0.04), np.maximum(np.abs(r - 0.6) - 0.03, np.abs(y - 0.06) - 0.05), box(t, (0, 0.955, 0.82), (0.015, 0.012, 0.07), 0.004))
    go("map_table", [["body", (0, 0, 0), [piece("enamel_blue", body_, 1700, 0.03, 0.08), piece("brass_gold", brass, 1100, 0.022, 0.08), piece("glow_cool", lambda Q: np.maximum(polar(Q)[0] - 0.44, np.abs(Q[:, 1] - 0.955) - 0.015), 60, 0.03, 0.1)]]], ((0, 0.6, 0), 4.6, -28), 1.0)

if want("wardrobe"):
    # a locker 1.7 wide (Z) and 2.5 high with its open front to +X, a rail inside for jackets, boots underneath
    span((-0.7, -0.1, -1.0), (0.8, 2.8, 1.0))

    def shell(Q):
        d = box(Q, (0, 1.27, 0), (0.45, 1.27, 0.86), 0.06)
        return np.maximum(d, -box(Q, (0.2, 1.35, 0), (0.55, 1.02, 0.74), 0.04))

    def brass(Q):
        P = np.stack([Q[:, 0], Q[:, 1], np.abs(Q[:, 2])], axis=1)
        return least(cap(Q, (0.05, 2.12, -0.78), (0.05, 2.12, 0.78), 0.025), *[box(P, (0.46, h, 0.83), (0.03, 0.09, 0.05), 0.01) for h in (0.5, 2.0)], np.maximum(emblem(np.stack([Q[:, 2], Q[:, 1], Q[:, 0]], axis=1), (0, 2.45), 0.1, 0.46, 0.04), 0.42 - Q[:, 0]))

    def boots(Q):
        out = []
        for s, z in ((1, -0.45), (1, -0.2), (1, 0.3), (1, 0.52)):
            out += [box(Q, (0.02, 0.5, z), (0.08, 0.15, 0.07), 0.05), box(Q, (0.12, 0.38, z), (0.18, 0.06, 0.08), 0.05)]
        return least(*out)
    go("wardrobe", [["body", (0, 0, 0), [piece("enamel_blue", shell, 1800, 0.03, 0.08), piece("brass_gold", brass, 700, 0.02, 0.07), piece("leather_brown", boots, 500, 0.025, 0.08)]]], ((0, 1.3, 0), 6.2, 55), 1.0)

if want("jacket"):
    # a courier's jacket on a hanger, 0.7 wide, its collar at y = 0, facing +Z
    span((-0.5, -1.0, -0.3), (0.5, 0.3, 0.3))

    def cloth(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        body_ = ext(np.hypot(Q[:, 0] / np.interp(y, [-0.72, -0.4, -0.12, 0.0], [0.27, 0.26, 0.29, 0.1]), z / np.interp(y, [-0.72, 0], [0.14, 0.09])) * 0.12 - 0.12, y, -0.72, 0.0)
        m = np.stack([x, y, z], axis=1)
        sl = cap(m, (0.25, -0.12, 0), (0.36, -0.68, 0.03), 0.085, 0.07)
        return smin(body_, sl, 0.05)

    def furp(Q):
        return least(np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2]) - 0.11) - 0.05, np.abs(Q[:, 1] - 0.0) - 0.06) + 0.01 * np.sin(Q[:, 0] * 90), np.maximum(np.abs(Q[:, 0]) - 0.022, np.maximum(np.abs(Q[:, 2] - 0.115) - 0.025, np.abs(Q[:, 1] + 0.36) - 0.35)))

    def hook(Q):
        return least(cap(Q, (0, 0.02, 0), (0, 0.13, 0), 0.012), np.maximum(np.abs(np.hypot(Q[:, 1] - 0.18, Q[:, 2]) - 0.05) - 0.012, np.maximum(np.abs(Q[:, 0]) - 0.012, 0.14 - Q[:, 1])))
    go("jacket", [["body", (0, 0, 0), [piece("leather_red", cloth, 700, 0.018, 0.06), piece("canvas_paper", furp, 400, 0.015, 0.05), piece("brass_gold", hook, 120, 0.01, 0.03)]]], ((0, -0.35, 0), 2.6, -24), 1.0)
