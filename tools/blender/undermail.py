"""The Undermail: the old Vega Courier sorting stations under every world (assets/models/undermail/*.glb).  Fronts face +Z,
feet at y = 0 (Godot axes).  Whatever moves is a part of its own.

Run:  python undermail.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(enamel_blue=((0.09, 0.2, 0.38), 0.3, 0.05), enamel_cream=((0.92, 0.86, 0.72), 0.35, 0), brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), iron_cast=((0.24, 0.25, 0.28), 0.5, 0.7), paint_red=((0.78, 0.2, 0.16), 0.45, 0.1), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0),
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


# ------------------------------------------------------------------ the building
if want("pilaster"):
    # 1.5 wide, 8 high, stands 0.55 off the wall behind it (at z = 0), with a lamp on it
    span((-1.1, -0.1, -0.2), (1.1, 8.3, 1.6))

    def shaft(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        d = ext(np.maximum(x - np.interp(y, [0, 0.9, 1.0, 6.9, 7.3, 8.0], [0.75, 0.75, 0.55, 0.55, 0.75, 0.9]), z - np.interp(y, [0, 0.9, 1.0, 6.9, 7.3, 8.0], [0.55, 0.55, 0.36, 0.36, 0.6, 0.8])), y, 0.0, 8.0)
        return np.maximum(np.maximum(d, -0.1 - z), -np.maximum(rect(Q[:, 0], y - 4.0, 0.3, 2.6), 0.29 - z))

    def brass(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        out = [np.maximum(np.maximum(x - w, z - p), np.maximum(np.abs(y - h) - t, -z)) for h, w, p, t in ((1.0, 0.8, 0.6, 0.07), (6.85, 0.66, 0.46, 0.08), (7.3, 0.8, 0.66, 0.05))]
        arm = chain(Q, [(0, 5.2, 0.3), (0, 5.0, 0.8), (0, 5.45, 1.05)], [0.05, 0.05, 0.05], 0.05)
        cup = ext(np.hypot(Q[:, 0], Q[:, 2] - 1.05) - np.interp(y, [5.4, 5.62], [0.08, 0.24]), y, 5.4, 5.62)
        top = ext(np.hypot(Q[:, 0], Q[:, 2] - 1.05) - np.interp(y, [6.12, 6.34], [0.2, 0.04]), y, 6.12, 6.36)
        return least(*out, arm, cup, top, np.maximum(np.hypot(Q[:, 0], y - 5.2) - 0.18, np.abs(z - 0.32) - 0.07))
    go("pilaster", [["body", (0, 0, 0), [piece("enamel_cream", shaft, 420, 0.05, 0.19), piece("brass_gold", brass, 900, 0.035, 0.12), piece("glow_warm", lambda Q: ell(Q, (0, 5.88, 1.05), (0.24, 0.3, 0.24)), 120, 0.04, 0.13)]]], ((0, 4.0, 0.3), 15.0, -30), 1.0)

if want("pigeonholes"):
    # a sorting cabinet 4.4 wide and 4.6 high, a slot for everybody, some of them still with post in
    span((-2.5, -0.1, -0.2), (2.5, 5.2, 1.1))

    def case_(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        d = np.maximum(np.maximum(np.abs(x) - 2.2, z - 0.7), np.maximum(-y, np.maximum(y - 4.6, -z)))
        gx = 0.267 - np.abs((x / 0.6 + 0.5) % 1.0 - 0.5) * 0.6
        gy = 0.2 - np.abs(((y - 1.35) / 0.46 + 0.5) % 1.0 - 0.5) * 0.46
        hole = np.maximum(np.maximum(-gx, -gy), np.maximum(np.abs(x) - 2.08, np.maximum(1.14 - y, np.maximum(y - 4.32, 0.18 - z))))
        d = np.maximum(d, -hole)
        base = np.maximum(np.maximum(np.abs(x) - 2.3, z - 0.95), np.maximum(-y, np.maximum(np.abs(y - 0.5) - 0.5, -z)))
        draws = np.maximum(np.maximum(np.abs(np.abs((x / 1.45 + 0.5) % 1.0 - 0.5) * 1.45 - 0.66) - 0.02, 0.88 - z), np.abs(y - 0.5) - 0.42)
        return np.minimum(d, np.maximum(base, -draws))

    def post(Q):
        rng = np.random.default_rng(12)
        out = []
        for i in range(7):
            for j in range(6):
                if rng.random() < 0.5:
                    continue
                c = V((i - 3) * 0.6 + rng.uniform(-0.05, 0.05), 1.35 + j * 0.46 - 0.05, 0.48)
                a = rng.uniform(-0.25, 0.25)
                P = Q - c
                u, v = P[:, 0] * math.cos(a) + P[:, 1] * math.sin(a), P[:, 1] * math.cos(a) - P[:, 0] * math.sin(a)
                n = rng.integers(1, 4)
                out.append(np.maximum(np.maximum(np.abs(u) - 0.2, np.abs(v + 0.12 - 0.03 * n) - 0.028 * n), np.abs(P[:, 2]) - 0.26))
        return least(*out)

    def brass(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        cornice = np.maximum(np.maximum(np.abs(x) - 2.36, np.abs(y - 4.68) - 0.1), np.maximum(z - 0.86, -z))
        knobs = least(*[ball(Q, (u, 0.55, 1.0), 0.09) for u in (-1.45, 0, 1.45)])
        plates = np.maximum(np.maximum(np.abs(np.abs((x / 0.6 + 0.5) % 1.0 - 0.5) * 0.6) - 0.09, np.abs(np.abs(((y - 1.35) / 0.46 + 0.5) % 1.0 - 0.5) * 0.46 - 0.23) - 0.022), np.maximum(np.abs(z - 0.71) - 0.03, np.maximum(1.0 - y, np.maximum(y - 4.5, np.abs(x) - 2.0))))
        return least(cornice, knobs, plates)
    go("pigeonholes", [["body", (0, 0, 0), [piece("planks_wood", case_, 2600, 0.04, 0.15), piece("canvas_paper", post, 1000, 0.03, 0.10), piece("brass_gold", brass, 800, 0.03, 0.11)]]], ((0, 2.4, 0.3), 11.0, -26), 1.0)

if want("portal"):
    # the way between two halls: 8 wide, 8 high, 1.6 deep, a way through 4.2 wide and 5.3 high.  The doors slide apart
    span((-4.4, -0.2, -1.1), (4.4, 9.2, 1.1))

    def hole(Q, g=0.0):
        y = Q[:, 1]
        return np.where(y > 3.2, np.hypot(Q[:, 0], y - 3.2), np.abs(Q[:, 0])) - 2.1 - g

    def frame(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        d = np.maximum(np.maximum(x - 4.0, z - 0.7), np.maximum(-0.1 - y, y - 8.0))
        d = np.maximum(d, -hole(Q))
        col = ext(np.maximum(np.abs(x - 3.3) - np.interp(y, [0, 0.8, 0.9, 6.2, 6.7], [0.6, 0.6, 0.45, 0.42, 0.62]), z - np.interp(y, [0, 0.8, 0.9, 6.2, 6.7], [1.0, 1.0, 0.86, 0.84, 1.0])), y, -0.1, 6.7)
        lint = np.maximum(np.maximum(x - 4.2, z - 1.0), np.abs(y - 7.75) - 0.32)
        return least(d, col, lint)

    def brass(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        arch = np.maximum(np.maximum(np.abs(hole(Q, 0.2)) - 0.22, z - 0.86), -y)
        q2 = np.stack([Q[:, 0], y, z], axis=1)
        mark = emblem(q2, (0, 6.7), 0.62, 0.74, 0.12)
        bands = least(*[np.maximum(np.maximum(np.abs(x - 3.3) - 0.56, z - 0.97), np.abs(y - h) - 0.07) for h in (0.95, 6.2)])
        ball_ = ball(q2, (0, 8.35, 0), 0.34)
        return least(arch, mark, bands, ball_)

    def leaf(s):
        def f(Q):
            x, y, z = Q[:, 0] * s, Q[:, 1], np.abs(Q[:, 2])
            d = np.maximum(np.maximum(hole(Q, 0.12), z - 0.26), np.maximum(0.015 - x, -y))
            pan = np.maximum(rect(x - 1.05, y - 1.2, 0.72, 0.85, 0.1), 0.18 - z)
            pan2 = np.maximum(np.maximum(hole(Q, -0.3), np.maximum(0.33 - x, 2.4 - y)), 0.18 - z)
            return np.maximum(d, -np.minimum(pan, pan2))
        return f

    def trim(s):
        def f(Q):
            x, y, z = Q[:, 0] * s, Q[:, 1], np.abs(Q[:, 2])
            edge = np.maximum(np.maximum(np.abs(x - 0.1) - 0.09, z - 0.31), np.maximum(-y, y - 5.2))
            bar = np.maximum(np.maximum(np.abs(y - 2.2) - 0.11, z - 0.31), np.maximum(-x, x - 2.05))
            wheel = np.maximum(np.minimum(np.abs(np.hypot(x - 0.02, y - 2.2) - 0.55) - 0.08, np.hypot(x - 0.02, y - 2.2) - 0.2), np.maximum(z - 0.4, 0.012 - x))
            return least(edge, bar, wheel)
        return f
    go("portal", [["body", (0, 0, 0), [piece("enamel_cream", frame, 1100, 0.07, 0.27), piece("brass_gold", brass, 3200, 0.05, 0.18)]],
                  ["left", (0, 0, 0), [piece("enamel_blue", leaf(-1), 420, 0.06, 0.22), piece("brass_gold", trim(-1), 500, 0.05, 0.18)]],
                  ["right", (0, 0, 0), [piece("enamel_blue", leaf(1), 420, 0.06, 0.22), piece("brass_gold", trim(1), 500, 0.05, 0.18)]]], ((0, 4.3, 0), 18.0, -28), 1.2)

if want("sorter"):
    # the great sorting engine at the end of a hall: 9 wide, 7.6 high, 3.4 deep.  Its two wheels are parts
    span((-5.0, -0.1, -2.0), (5.0, 8.4, 2.6))

    def body_(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        cab = box(Q, (0, 2.6, -0.4), (4.4, 2.6, 1.2), 0.25)
        cab = np.maximum(cab, -box(Q, (0, 1.5, 0.9), (1.5, 0.75, 0.6), 0.1))
        crown = np.maximum(np.maximum(np.hypot(x, (y - 5.0) * 1.15) - 2.9, 4.9 - y), np.abs(z + 0.4) - 0.9)
        legs = least(*[box(Q, (u, 0.3, -0.4), (0.4, 0.4, 1.35), 0.08) for u in (-3.9, -1.9, 1.9, 3.9)])
        return least(cab, crown, legs)

    def brass(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        out = [np.maximum(np.maximum(np.abs(x) - 4.48, np.abs(z + 0.4) - 1.28), np.abs(y - h) - 0.1) for h in (0.75, 4.85)]
        out.append(np.maximum(np.abs(np.hypot(x, y - 5.95) - 0.95) - 0.11, np.abs(z - 0.55) - 0.12))
        out.append(np.maximum(np.minimum(rect(x + 0.0, y - 6.2, 0.05, 0.4), rect(x - 0.22, y - 5.95, 0.3, 0.05)), np.abs(z - 0.62) - 0.05))
        for s in (-1, 1):
            out.append(chain(Q, [(s * 4.2, 1.4, 0.4), (s * 4.75, 1.8, 0.5), (s * 4.75, 5.6, 0.3), (s * 3.6, 6.4, -0.3), (s * 2.0, 6.6, -0.4)], [0.2] * 5, 0.1))
            for h in (2.4, 4.0, 5.3):
                out.append(np.maximum(np.hypot(x - s * 4.75, z - np.interp(h, [1.8, 5.6], [0.5, 0.3])) - 0.29, np.abs(y - h) - 0.09))
        out.append(np.maximum(np.abs(rect(x, y - 1.5, 1.62, 0.87, 0.1)) - 0.12, np.abs(z - 0.82) - 0.12))
        return least(*out)

    def dark(Q):
        slots = least(*[np.maximum(rect(Q[:, 0] - u, Q[:, 1] - 4.35, 0.32, 0.07), np.abs(Q[:, 2] - 0.8) - 0.05) for u in np.linspace(-3.6, 3.6, 7)])
        lip = box(Q, (0, 0.8, 1.35), (1.45, 0.1, 0.7), 0.05)
        rolls = least(*[cap(Q, (-1.35, 0.95, w), (1.35, 0.95, w), 0.12) for w in (0.85, 1.2, 1.55, 1.9)])
        return least(slots, lip, rolls)

    def lights(Q):
        dial = np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 5.95) - 0.88, np.abs(Q[:, 2] - 0.5) - 0.08)
        return least(dial, *[ball(Q, (u, 0.42 + 0.0, 0.92), 0.12) for u in (-3.0, -2.4, 2.4, 3.0)])

    def wheel(cx, R, n):
        def f(Q):
            P = Q - V(cx, 2.75, 0.95)
            r, a = np.hypot(P[:, 0], P[:, 1]), np.arctan2(P[:, 0], P[:, 1])
            z = np.abs(P[:, 2])
            st = math.tau / n
            k = np.round(a / st) * st
            spoke = np.maximum(np.maximum(np.abs(r * np.sin(a - k)) - 0.07, np.abs(r - R * 0.5) - R * 0.5), z - 0.09)
            rim = np.maximum(np.abs(r - R) - 0.12, z - 0.18)
            cups = np.maximum(rect(r * np.sin(a - k), r * np.cos(a - k) - R - 0.12, 0.2, 0.2, 0.04), z - 0.2)
            return least(spoke, rim, cups, np.maximum(r - 0.24, z - 0.26))
        return f
    go("sorter", [["body", (0, 0, 0), [piece("enamel_blue", body_, 1500, 0.08, 0.3), piece("brass_gold", brass, 2800, 0.055, 0.2), piece("rubber_dark", dark, 700, 0.05, 0.18), piece("glow_warm", lights, 260, 0.05, 0.18)]],
                  ["wheel_a", (-2.85, 2.75, 0.95), [piece("brass_gold", wheel(-2.85, 1.05, 8), 1600, 0.04, 0.14)]],
                  ["wheel_b", (2.85, 2.75, 0.95), [piece("paint_red", wheel(2.85, 1.05, 8), 1600, 0.04, 0.14)]]], ((0, 3.8, 0), 19.0, -26), 1.3)

# ------------------------------------------------------------------ the machinery
if want("stamper"):
    # a postmarking hammer: its face is 3 x 3 at y = 0, its shaft goes up out of sight
    span((-1.9, -0.2, -1.9), (1.9, 9.4, 1.9))

    def head(Q):
        y = Q[:, 1]
        m = np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2]))
        d = ext(m - np.interp(y, [0.35, 1.5, 1.9, 2.3], [1.5, 1.5, 1.15, 0.7]), y, 0.35, 2.3)
        d = np.maximum(d, (np.abs(Q[:, 0]) + np.abs(Q[:, 2]) - 2.6) * 0.72)
        f = fold(Q, 4)
        return np.maximum(d, -np.maximum(rect(f[:, 0], y - 0.95, 0.85, 0.33, 0.06), 1.42 - f[:, 2]))

    def pad(Q):
        r, y = polar(Q)[0], Q[:, 1]
        m = np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2]))
        d = np.maximum(np.maximum(m - 1.45, (np.abs(Q[:, 0]) + np.abs(Q[:, 2]) - 2.55) * 0.72), np.abs(y - 0.2) - 0.2)
        ringcut = np.maximum(np.abs(np.abs(r - 1.05) - 0.14) - 0.05, y - 0.06)
        bars = np.maximum(np.maximum(np.abs(np.abs((Q[:, 2] / 0.34 + 0.5) % 1.0 - 0.5) * 0.34) - 0.05, r - 0.72), y - 0.06)
        return np.maximum(d, -np.minimum(ringcut, bars))

    def shaft(Q):
        r, y = polar(Q)[0], Q[:, 1]
        return least(ext(r - 0.36, y, 2.0, 9.4), *[ext(r - 0.52, y, h, h + 0.22) for h in (2.3, 4.4, 6.5, 8.6)])

    def warn(Q):
        f = fold(Q, 4)
        st = np.abs(((f[:, 0] + Q[:, 1]) / 0.5) % 1.0 - 0.5) * 0.5 - 0.125
        return np.maximum(np.maximum(np.maximum(np.abs(f[:, 0]) - 1.2, np.abs(Q[:, 1] - 0.95) - 0.3), np.abs(f[:, 2] - 1.43) - 0.05), st)
    go("stamper", [["body", (0, 0, 0), [piece("paint_red", head, 900, 0.045, 0.12), piece("rubber_dark", pad, 2200, 0.035, 0.09), piece("brass_gold", shaft, 1500, 0.05, 0.13), piece("enamel_cream", warn, 700, 0.035, 0.1)]]], ((0, 3.4, 0), 15.0, -30), 1.0)

if want("tray"):
    # a parcel tray that carries a courier just as well: 3.4 square, its top at y = 0
    span((-2.0, -1.2, -2.0), (2.0, 0.4, 2.0))

    def deck(Q):
        d = np.maximum(rect(Q[:, 0], Q[:, 2], 1.6, 1.6, 0.25), np.abs(Q[:, 1] + 0.16) - 0.16)
        g = np.maximum(np.abs(np.abs((Q[:, 0] / 0.42 + 0.5) % 1.0 - 0.5) * 0.42) - 0.035, np.maximum(-0.04 - Q[:, 1], rect(Q[:, 0], Q[:, 2], 1.35, 1.35)))
        return np.maximum(d, -g)

    def rim(Q):
        e = np.abs(rect(Q[:, 0], Q[:, 2], 1.62, 1.62, 0.3)) - 0.09
        return least(np.maximum(e, np.abs(Q[:, 1] + 0.14) - 0.2), *[ball(Q, (sx * 1.55, -0.12, sz * 1.55), 0.24) for sx in (-1, 1) for sz in (-1, 1)])

    def under(Q):
        r = polar(Q)[0]
        y = Q[:, 1]
        return least(ext(r - np.interp(y, [-0.75, -0.3], [0.55, 1.15]), y, -0.75, -0.28), box(Q, (0, -0.42, 0), (1.35, 0.12, 0.2), 0.05), box(Q, (0, -0.42, 0), (0.2, 0.12, 1.35), 0.05))
    go("tray", [["body", (0, 0, 0), [piece("enamel_blue", deck, 700, 0.045, 0.17), piece("brass_gold", rim, 700, 0.045, 0.16), piece("iron_cast", under, 400, 0.05, 0.18), piece("glow_cool", lambda Q: np.maximum(polar(Q)[0] - 0.46, np.abs(Q[:, 1] + 0.8) - 0.07), 80, 0.05, 0.17)]]], ((0, -0.3, 0), 7.5, -32), 1.0)

if want("sweeper"):
    # a sorting arm: two paddles 6.6 long on a drum, turning about y; the paddles are 0.75 high and can be jumped
    span((-7.0, -0.1, -1.5), (7.0, 2.6, 1.5))

    def drum(Q):
        r, y = polar(Q)[0], Q[:, 1]
        return np.minimum(ext(r - np.interp(y, [0, 0.3, 0.35, 1.3, 1.7], [1.25, 1.25, 1.0, 0.95, 0.6]), y, 0, 1.7), ext(r - 0.2, y, 1.6, 2.1))

    def arm(Q):
        x = np.abs(Q[:, 0])
        beam = box(np.stack([x, Q[:, 1], Q[:, 2]], axis=1), (3.7, 0.95, 0), (2.9, 0.09, 0.09), 0.03)
        pad_ = box(np.stack([x, Q[:, 1], Q[:, 2]], axis=1), (4.0, 0.52, 0), (2.6, 0.34, 0.16), 0.08)
        stripe = np.abs(((x + Q[:, 1]) / 1.0) % 1.0 - 0.5) - 0.25
        return beam, np.maximum(pad_, stripe), np.maximum(pad_, -stripe)
    go("sweeper", [["body", (0, 0, 0), [piece("enamel_blue", drum, 500, 0.055, 0.2), piece("brass_gold", lambda Q: least(arm(Q)[0], ball(Q, (0, 2.2, 0), 0.26), np.maximum(np.abs(polar(Q)[0] - 1.02) - 0.08, np.abs(Q[:, 1] - 0.7) - 0.09)), 700, 0.045, 0.16), piece("paint_red", lambda Q: arm(Q)[1], 900, 0.045, 0.12), piece("enamel_cream", lambda Q: arm(Q)[2], 900, 0.045, 0.12)]]], ((0, 1.0, 0), 15.0, -24), 1.0)

if want("desk_bell"):
    # a counter bell for somebody with a hammer: 1.7 across, 1.5 high.  The button on top is a part
    span((-1.0, -0.1, -1.0), (1.0, 1.8, 1.0))

    def base(Q):
        r, y = polar(Q)[0], Q[:, 1]
        return ext(r - np.interp(y, [0, 0.16, 0.22], [0.85, 0.85, 0.7]), y, 0, 0.24)

    def dome(Q):
        r, y = polar(Q)[0], Q[:, 1]
        d = np.maximum(np.abs(np.hypot(r, (y - 0.34) * 1.05) - 0.72) - 0.05, 0.34 - y)
        return least(d, np.maximum(np.abs(r - 0.74) - 0.07, np.abs(y - 0.36) - 0.05), ext(r - 0.06, y, 0.2, 1.15))
    go("desk_bell", [["body", (0, 0, 0), [piece("planks_wood", base, 160, 0.03, 0.11), piece("brass_gold", dome, 900, 0.03, 0.11)]],
                     ["button", (0, 1.1, 0), [piece("paint_red", lambda Q: ell(Q, (0, 1.24, 0), (0.24, 0.16, 0.24)), 160, 0.03, 0.1)]]], ((0, 0.6, 0), 4.6, -30), 1.0)

if want("rib"):
    # a rib of the vaulted roof: from wall to wall 16 wide (its feet at x = +-8, y = 0), its crown 4 above them
    span((-8.6, -1.6, -0.7), (8.6, 5.2, 0.7))

    def arch(Q, w, t):
        q = np.hypot(Q[:, 0] / 8.0, Q[:, 1] / 4.0)
        s = np.hypot(Q[:, 0] / 64.0, Q[:, 1] / 16.0) / np.maximum(q, 1e-6)
        return np.maximum(np.maximum(np.abs((q - 1.0) / np.maximum(s, 1e-6)) - w, np.abs(Q[:, 2]) - t), -Q[:, 1])

    def cream(Q):
        foot = np.maximum(np.maximum(np.abs(np.abs(Q[:, 0]) - 7.75) - np.interp(Q[:, 1], [-1.3, 0], [0.1, 0.45]), np.abs(Q[:, 2]) - np.interp(Q[:, 1], [-1.3, 0], [0.15, 0.42])), np.maximum(-1.3 - Q[:, 1], Q[:, 1] - 0.25))
        return np.minimum(arch(Q, 0.34, 0.34), foot)

    def brass(Q):
        z = np.abs(Q[:, 2])
        edge = np.maximum(np.abs(arch(Q, 0.36, 9) + 0.02) - 0.05, np.abs(z - 0.36) - 0.06)
        q2 = np.stack([Q[:, 0], Q[:, 1], z], axis=1)
        boss = np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 3.8) - 0.62, z - 0.5)
        return least(np.maximum(edge, 0.1 - Q[:, 1]), np.maximum(boss, -np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 3.8) - 0.42, 0.4 - z)))
    go("rib", [["body", (0, 0, 0), [piece("enamel_cream", cream, 900, 0.07, 0.26), piece("brass_gold", brass, 1100, 0.055, 0.2), piece("glow_warm", lambda Q: np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 3.8) - 0.38, np.abs(Q[:, 2]) - 0.44), 120, 0.05, 0.18)]]], ((0, 1.6, 0), 21.0, -20), 1.2)

# ------------------------------------------------------------------ the office
if want("clerk"):
    # the last clerk on duty: a pillar box with a face, a peaked cap and two arms.  1.5 wide, 2.5 high; head and arms are parts
    span((-1.6, -0.1, -1.0), (1.6, 3.0, 1.2))

    def body_(Q):
        r, y = polar(Q)[0], Q[:, 1]
        d = ext(r - np.interp(y, [0.35, 0.5, 0.55, 1.6, 1.75], [0.62, 0.62, 0.55, 0.58, 0.4]), y, 0.35, 1.75)
        return np.maximum(d, -np.maximum(rect(Q[:, 0], y - 1.33, 0.28, 0.05), 0.42 - Q[:, 2]))

    def brass(Q):
        r, y = polar(Q)[0], Q[:, 1]
        return least(np.maximum(np.abs(r - 0.6) - 0.05, np.abs(y - 1.62) - 0.05), np.maximum(np.abs(r - 0.6) - 0.06, np.abs(y - 0.52) - 0.05), np.maximum(emblem(Q, (0, 0.98), 0.17, 0.58, 0.05), 0.5 - Q[:, 2]), ext(r - 0.16, y, 1.7, 1.95), *[ball(Q, (s * 0.62, 1.5, 0), 0.15) for s in (-1, 1)], np.maximum(np.abs(rect(Q[:, 0], y - 1.33, 0.32, 0.09, 0.03)) - 0.025, np.abs(Q[:, 2] - 0.55) - 0.06))

    def wheel(Q):
        return least(*[np.maximum(np.hypot(Q[:, 1] - 0.24, Q[:, 2]) - 0.24, np.abs(np.abs(Q[:, 0]) - 0.36) - 0.09)], np.maximum(np.hypot(Q[:, 1] - 0.15, Q[:, 2] + 0.42) - 0.14, np.abs(Q[:, 0]) - 0.07))

    def face(Q):
        return ell(Q, (0, 2.24, 0), (0.44, 0.34, 0.4))

    def capw(Q):
        r, y = np.hypot(Q[:, 0], Q[:, 2]), Q[:, 1]
        crown = ext(r - np.interp(y, [2.42, 2.55, 2.72, 2.78], [0.42, 0.43, 0.55, 0.5]), y, 2.42, 2.78)
        peak = np.maximum(np.maximum(np.hypot(Q[:, 0], Q[:, 2] - 0.18) - 0.46, np.abs(y - 2.43 + 0.16 * (Q[:, 2] - 0.3)) - 0.03), 0.2 - Q[:, 2])
        return np.minimum(crown, peak)

    def eyes(Q):
        return least(*[ell(Q, (s * 0.17, 2.26, 0.35), (0.09, 0.12, 0.08)) for s in (-1, 1)])

    def tash(Q):
        x = np.abs(Q[:, 0])
        return least(cap(np.stack([x, Q[:, 1], Q[:, 2]], axis=1), (0.05, 2.08, 0.42), (0.3, 2.03, 0.33), 0.055, 0.02), np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2]) - 0.44) - 0.03, np.abs(Q[:, 1] - 2.47) - 0.035), np.maximum(emblem(Q, (0, 2.62), 0.075, 0.5, 0.05), 0.4 - Q[:, 2]))

    def armf(s):
        def f(Q):
            return chain(Q, [(s * 0.66, 1.5, 0), (s * 0.98, 1.12, 0.1), (s * 0.86, 0.92, 0.48)], [0.075, 0.07, 0.06], 0.03)
        return f

    def hand(s):
        def f(Q):
            c = (s * 0.84, 0.9, 0.56)
            return least(ball(Q, c, 0.12), cap(Q, c, (c[0] - 0.07, c[1] - 0.03, c[2] + 0.19), 0.04), cap(Q, c, (c[0] + 0.07, c[1] - 0.03, c[2] + 0.19), 0.04), ball(Q, (s * 0.98, 1.12, 0.1), 0.1))
        return f
    go("clerk", [["body", (0, 0, 0), [piece("paint_red", body_, 700, 0.035, 0.13), piece("brass_gold", brass, 1200, 0.025, 0.09), piece("rubber_dark", wheel, 300, 0.03, 0.11)]],
                 ["head", (0, 1.9, 0), [piece("enamel_cream", face, 400, 0.03, 0.11), piece("enamel_blue", capw, 600, 0.025, 0.09), piece("glow_cool", eyes, 160, 0.02, 0.07), piece("brass_gold", tash, 400, 0.018, 0.06)]],
                 ["arm_l", (-0.62, 1.5, 0), [piece("iron_cast", armf(-1), 300, 0.02, 0.075), piece("brass_gold", hand(-1), 300, 0.02, 0.075)]],
                 ["arm_r", (0.62, 1.5, 0), [piece("iron_cast", armf(1), 300, 0.02, 0.075), piece("brass_gold", hand(1), 300, 0.02, 0.075)]]], ((0, 1.4, 0), 6.6, -24), 1.0)

if want("gold_letter"):
    # the one that never got there: 1.0 wide, standing on edge, facing +Z, its middle at y = 0
    span((-0.6, -0.45, -0.15), (0.6, 0.45, 0.15))

    def paper(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        d = np.maximum(rect(x, y, 0.5, 0.33, 0.03), np.abs(z) - 0.035)
        fl = np.maximum(np.abs(y - 0.3 + np.abs(x) * 0.62) - 0.012, 0.022 - z)
        return np.maximum(d, -fl)

    def foil(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        return least(np.maximum(np.abs(rect(x, y, 0.5, 0.33, 0.03)) - 0.018, np.abs(z) - 0.045), np.maximum(rect(x - 0.34, y - 0.19, 0.08, 0.1), np.abs(z + 0.04) - 0.015))
    go("gold_letter", [["body", (0, 0, 0), [piece("canvas_paper", paper, 400, 0.012, 0.05), piece("brass_gold", foil, 400, 0.012, 0.045), piece("paint_red", lambda Q: np.maximum(np.hypot(Q[:, 0], Q[:, 1] + 0.03) - 0.11 - 0.012 * np.sin(np.arctan2(Q[:, 0], Q[:, 1] + 0.03) * 9), np.abs(Q[:, 2] - 0.05) - 0.025), 200, 0.012, 0.04)]]], ((0, 0, 0), 2.6, -24), 1.0)

if want("counter"):
    # the postmaster's counter: a curve 7 wide with a brass grille, scales, a lamp and more paperwork than one clerk can do
    span((-3.9, -0.1, -2.6), (3.9, 3.0, 1.4))

    def arcd(Q, r0, r1):
        r = np.hypot(Q[:, 0], Q[:, 2] + 4.0)
        a = np.arctan2(Q[:, 0], Q[:, 2] + 4.0)
        return np.maximum(np.maximum(r0 - r, r - r1), (np.abs(a) - 0.72) * 4.0), r, a

    def wood(Q):
        d, r, a = arcd(Q, 3.6, 4.5)
        y = Q[:, 1]
        c = np.maximum(d, np.maximum(-y, y - 1.1))
        s = 0.18
        k = np.abs((a / s + 0.5) % 1.0 - 0.5) * s * 4.5
        c = np.maximum(c, -np.maximum(np.maximum(np.abs(k) * -1 + 0.08, 4.44 - r), np.maximum(0.2 - y, y - 0.92)))
        top, _, _ = arcd(Q, 3.45, 4.7)
        return np.minimum(c, np.maximum(top, np.abs(y - 1.16) - 0.07))

    def brass(Q):
        d, r, a = arcd(Q, 4.35, 4.42)
        y = Q[:, 1]
        s = 0.06
        bars = np.maximum(np.maximum(np.hypot(np.abs((a / s + 0.5) % 1.0 - 0.5) * s * 4.38, r - 4.38) - 0.025, np.abs(a) - 0.7), np.maximum(1.2 - y, y - 2.3))
        bars = np.maximum(bars, 0.17 - np.abs(a))
        rail = np.maximum(np.maximum(np.abs(r - 4.38) - 0.05, np.abs(a) - 0.72), np.abs(y - 2.32) - 0.05)
        kick = np.maximum(np.maximum(np.abs(r - 4.52) - 0.04, np.abs(a) - 0.72), np.abs(y - 0.12) - 0.1)
        lampp = least(cap(Q, (-1.9, 1.2, -0.25), (-1.9, 1.75, -0.25), 0.035), ext(np.hypot(Q[:, 0] + 1.9, Q[:, 2] + 0.25) - np.interp(y, [1.7, 1.95], [0.26, 0.1]), y, 1.7, 1.95), ext(np.hypot(Q[:, 0] + 1.9, Q[:, 2] + 0.25) - 0.15, y, 1.2, 1.27))
        return least(bars, rail, kick, lampp)

    def paper(Q):
        rng = np.random.default_rng(3)
        out = []
        for a, n in ((0.42, 9), (0.55, 5), (-0.6, 7), (0.3, 3)):
            for k in range(n):
                w = a + rng.uniform(-0.015, 0.015)
                c = V(math.sin(w) * 3.95, 1.26 + k * 0.075, math.cos(w) * 3.95 - 4.0)
                t = rng.uniform(-0.5, 0.5)
                P = Q - c
                u, v = P[:, 0] * math.cos(t) - P[:, 2] * math.sin(t), P[:, 0] * math.sin(t) + P[:, 2] * math.cos(t)
                out.append(np.maximum(rect(u, v, 0.24, 0.17), np.abs(P[:, 1]) - 0.032))
        return least(*out)
    go("counter", [["body", (0, 0, 0), [piece("planks_wood", wood, 3200, 0.04, 0.1), piece("brass_gold", brass, 2600, 0.028, 0.1), piece("canvas_paper", paper, 500, 0.03, 0.1), piece("glow_warm", lambda Q: ell(Q, (-1.9, 1.7, -0.25), (0.13, 0.12, 0.13)), 60, 0.03, 0.1)]]], ((0, 1.2, 0), 11.5, -24), 1.0)

if want("kiosk"):
    # the way down: a hood of blue iron over a stair, 5.4 wide, 5.6 deep, 5.6 high, its mouth towards +Z.  The gate is a part
    span((-3.4, -0.3, -3.4), (3.4, 6.6, 3.6))

    def tunnel(Q, r):
        y = Q[:, 1]
        return np.where(y > 2.2, np.hypot(Q[:, 0], y - 2.2), np.abs(Q[:, 0])) - r

    def plinth(Q):
        d = np.maximum(rect(Q[:, 0], Q[:, 2], 2.75, 2.85, 0.2), np.abs(Q[:, 1] - 0.1) - 0.38)
        well = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.45, np.abs(Q[:, 2] - 0.4) - 2.9), -0.1 - Q[:, 1])
        steps = least(*[box(Q, (0, 0.28 - k * 0.2, 2.35 - k * 0.55), (1.5, 0.12, 0.3), 0.02) for k in range(4)])
        return np.minimum(np.maximum(d, -np.maximum(well, Q[:, 2] - 2.6)), np.maximum(steps, -0.29 - Q[:, 1]))

    def hood(Q):
        z = Q[:, 2]
        slope = np.interp(z, [-2.4, 2.2], [0.75, 1.0])
        P = np.stack([Q[:, 0], np.where(Q[:, 1] > 0.4, (Q[:, 1] - 0.4) / slope + 0.4, Q[:, 1]), z], axis=1)
        shell = np.maximum(np.abs(tunnel(P, 2.12)) - 0.13, np.maximum(np.abs(z + 0.1) - 2.4, 0.4 - Q[:, 1]))
        back = np.maximum(np.maximum(tunnel(P, 2.1), np.abs(z + 2.4) - 0.12), 0.4 - Q[:, 1])
        return np.minimum(shell, back) * 0.85

    def brass(Q):
        z = Q[:, 2]
        front = np.maximum(np.maximum(np.abs(tunnel(Q, 2.12)) - 0.24, np.abs(z - 2.3) - 0.2), 0.4 - Q[:, 1])
        slope = np.interp(z, [-2.4, 2.2], [0.75, 1.0])
        P = np.stack([Q[:, 0], np.where(Q[:, 1] > 0.4, (Q[:, 1] - 0.4) / slope + 0.4, Q[:, 1]), z], axis=1)
        ribs = least(*[np.maximum(np.maximum(np.abs(tunnel(P, 2.14)) - 0.2, np.abs(z - h) - 0.1), 0.4 - Q[:, 1]) for h in (-2.2, -0.7, 0.8)])
        mark = emblem(Q, (0, 5.1), 0.62, 2.35, 0.13)
        post = least(*[cap(Q, (s * 2.5, 0.4, 2.45), (s * 2.5, 2.7, 2.45), 0.075) for s in (-1, 1)], *[ext(np.hypot(Q[:, 0] - s * 2.5, Q[:, 2] - 2.45) - np.interp(Q[:, 1], [3.25, 3.5], [0.26, 0.05]), Q[:, 1], 3.25, 3.52) for s in (-1, 1)], *[ext(np.hypot(Q[:, 0] - s * 2.5, Q[:, 2] - 2.45) - 0.2, Q[:, 1], 2.66, 2.76) for s in (-1, 1)])
        return least(front, ribs, mark, post)

    def gate(Q):
        bars = np.maximum(np.maximum(np.abs(np.abs((Q[:, 0] / 0.42 + 0.5) % 1.0 - 0.5) * 0.42) - 0.045, np.abs(Q[:, 2] - 1.6) - 0.045), np.maximum(tunnel(Q, 1.95), 0.2 - Q[:, 1]))
        rails = np.maximum(np.maximum(np.minimum(np.abs(Q[:, 1] - 0.7), np.abs(Q[:, 1] - 2.2)) - 0.07, np.abs(Q[:, 2] - 1.6) - 0.07), np.abs(Q[:, 0]) - 1.95)
        return np.minimum(bars, rails)

    def lamps(Q):
        return least(*[ell(Q, (s * 2.5, 3.0, 2.45), (0.2, 0.27, 0.2)) for s in (-1, 1)], ell(Q, (0, 3.7, -0.4), (0.22, 0.14, 0.22)))
    go("kiosk", [["body", (0, 0, 0), [piece("masonry_pale", plinth, 700, 0.055, 0.2), piece("enamel_blue", hood, 1100, 0.055, 0.2), piece("brass_gold", brass, 2800, 0.045, 0.16), piece("glow_warm", lamps, 260, 0.04, 0.13)]],
                 ["gate", (0, 0, 1.6), [piece("iron_cast", gate, 900, 0.035, 0.12)]]], ((0, 2.7, 0), 15.0, -30), 1.2)
