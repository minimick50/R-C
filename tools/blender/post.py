"""Victorian post-office pieces for Farthing (assets/models/post/*.glb): brick bays with arched windows, a rotunda, sash
windows, a serving hatch and a proper parcel.  Backs are on z = 0, fronts face +Z, feet at y = 0 (Godot axes).

Run:  python post.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(bricks_red=((0.72, 0.34, 0.26), 0.88, 0), plaster_cream=((0.95, 0.9, 0.78), 0.6, 0), brass_horn=((0.84, 0.62, 0.28), 0.3, 0.9), paint_blue=((0.12, 0.3, 0.44), 0.45, 0.1), paint_red=((0.8, 0.17, 0.15), 0.4, 0.1), paint_green=((0.24, 0.46, 0.16), 0.9, 0),
      glow_warm=((1.0, 0.84, 0.56), 0.4, 0, 1.0), tiles_roof=((0.14, 0.38, 0.48), 0.5, 0.2), wood_counter=((0.5, 0.3, 0.16), 0.55, 0), canvas_card=((0.78, 0.57, 0.35), 0.9, 0), cloth_string=((0.94, 0.88, 0.72), 0.9, 0), plastic_label=((0.98, 0.96, 0.9), 0.7, 0), rubber_dark=((0.08, 0.08, 0.1), 0.8, 0))


def want(n):
    return not ONLY or n in ONLY


def go(name, parts, view, distance=0.6):
    t = Thing(name)
    t.part("body", (0, 0, 0), parts)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def arch(Q, cx, w, y0, y1):
    """Inside of a round-headed opening, w half wide, from y0 up to y1 at its crown."""
    x, y = np.abs(Q[:, 0] - cx), Q[:, 1]
    spring = y1 - w
    return np.maximum(np.where(y < spring, x - w, np.hypot(x, y - spring) - w), y0 - y)


if want("bay"):
    # 8 wide, 12 high, standing 0.9 proud of the wall behind it
    span((-4.6, -0.5, -0.4), (4.6, 14.4, 1.7))

    def bricks(Q):
        d = box(Q, (0, 5.6, 0.10), (4.0, 5.7, 0.34), 0.04)
        return smax(d, -np.maximum(arch(Q, 0, 1.62, 2.55, 8.4), np.abs(Q[:, 2] - 0.4) - 0.36), 0.03)

    def cream(Q):
        m = sym(Q)
        plinth = np.minimum(box(Q, (0, 0.55, 0.22), (4.05, 0.62, 0.52), 0.10), box(Q, (0, 1.22, 0.18), (4.02, 0.10, 0.44), 0.05))
        pil = np.min(np.stack([box(m, (3.62, 5.6, 0.34), (0.44, 5.0, 0.34), 0.08), box(m, (3.62, 1.62, 0.36), (0.54, 0.30, 0.42), 0.09), box(m, (3.62, 9.72, 0.38), (0.54, 0.24, 0.44), 0.08), box(m, (3.62, 10.12, 0.42), (0.62, 0.16, 0.52), 0.05)]), axis=0)
        pil = smax(pil, -box(m, (3.62, 5.7, 0.72), (0.23, 3.4, 0.09), 0.04), 0.03)
        ring = np.maximum(np.abs(arch(Q, 0, 1.86, 2.3, 8.64)) - 0.24, np.abs(Q[:, 2] - 0.34) - 0.28)
        ring = smax(smax(ring, 2.5 - Q[:, 1], 0.02), -9 - Q[:, 0], 0.02)
        a = np.arctan2(Q[:, 1] - 6.78, Q[:, 0])
        ring = groove(ring, np.where(Q[:, 1] > 6.8, np.abs(((a / math.pi * 9) % 1.0) - 0.5) * 0.65 * -1 + 0.325, np.abs((Q[:, 1] / 0.72) % 1.0 - 0.5) * 0.72 * -1 + 0.36), 0.03, 0.05)
        key = box(Q, (0, 8.72, 0.42), (0.34, 0.48, 0.38), 0.08)
        sill = np.minimum(box(Q, (0, 2.42, 0.48), (2.35, 0.14, 0.52), 0.06), box(m, (1.7, 2.08, 0.40), (0.17, 0.26, 0.30), 0.09))
        corn = np.min(np.stack([box(Q, (0, 10.62, 0.36), (4.12, 0.18, 0.60), 0.06), box(Q, (0, 11.10, 0.48), (4.25, 0.16, 0.80), 0.06), box(Q, (0, 11.36, 0.44), (4.18, 0.14, 0.72), 0.05)]), axis=0)
        k = (Q[:, 0] / 0.55 - np.round(Q[:, 0] / 0.55)) * 0.55
        dent = np.maximum(box(np.stack([k, Q[:, 1], Q[:, 2]], axis=1), (0, 10.87, 0.72), (0.15, 0.14, 0.34), 0.03), np.abs(Q[:, 0]) - 4.05)
        para = np.minimum(box(Q, (0, 11.85, 0.16), (4.0, 0.42, 0.26), 0.05), box(m, (3.62, 12.0, 0.22), (0.46, 0.62, 0.40), 0.07))
        ped = smax(box(Q, (0, 12.3, 0.20), (1.75, 1.05, 0.32), 0.06), np.maximum((np.abs(Q[:, 0]) * 0.72 + Q[:, 1] - 13.45) * 0.8, 11.5 - Q[:, 1]), 0.05)
        urn = np.minimum(ball(m, (3.62, 12.98, 0.22), 0.36), disc(m, (3.62, 12.66, 0.22), Y, 0.26, 0.07, 0.03))
        return np.min(np.stack([plinth, pil, ring, key, sill, corn, dent, para, ped, urn]), axis=0)

    def bars(Q):
        x, y = Q[:, 0], Q[:, 1]
        grid = np.min(np.stack([np.abs(np.abs(x) - 0.56) - 0.045, np.where(np.abs(np.abs(x) - 1.6) < 9, np.min(np.abs(y[:, None] - np.array([3.75, 5.0, 6.75])), axis=1) - 0.05, 9)]), axis=0)
        a = np.arctan2(y - 6.78, x)
        fan = np.where(y > 6.78, np.abs(np.sin((a - math.pi / 2) * 3)) * np.hypot(x, y - 6.78) / 3 - 0.04, 9.0)
        grid = np.where(y > 6.8, np.minimum(fan, np.abs(np.hypot(x, y - 6.78) - 0.62) - 0.05), grid)
        return smax(smax(np.minimum(grid, np.abs(arch(Q, 0, 1.55, 2.6, 8.33)) - 0.07), arch(Q, 0, 1.64, 2.5, 8.42), 0.01), np.abs(Q[:, 2] - 0.20) - 0.075, 0.01)

    def horn(Q):
        o = V(0, 12.42, 0.60)
        coil = hoop(Q, o, Z, 0.42, 0.075)
        bell, _ = blade(Q, [(0.36, 12.20, 0.60), (0.72, 12.12, 0.60), (1.02, 12.06, 0.60)], [0.07, 0.10, 0.24], [0.07, 0.10, 0.20], (0, 1, 0))
        pipe = cap(Q, (-0.95, 12.70, 0.60), (-0.30, 12.68, 0.60), 0.06, 0.07)
        return np.min(np.stack([coil, bell, pipe, disc(Q, (-1.0, 12.70, 0.6), X, 0.12, 0.05, 0.02)]), axis=0)
    go("bay", [piece("bricks_red", bricks, 900, 0.075, 0.3), piece("plaster_cream", cream, 5200, 0.062, 0.25), piece("paint_blue", bars, 3400, 0.036, 0.12), piece("glow_warm", lambda Q: np.maximum(arch(Q, 0, 1.63, 2.54, 8.41), np.abs(Q[:, 2] - 0.05) - 0.08), 420, 0.055, 0.2), piece("brass_horn", horn, 900, 0.036, 0.12)], ((0, 6.4, 0), 27.0, -28))

if want("rotunda"):
    # roof of the Archive: rests on columns at radius 9, its underside at y = 0
    span((-11, -0.7, -11), (11, 10.6, 11))

    def pol(Q):
        return np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])

    def cream(Q):
        r, a = pol(Q)
        ent = smax(np.abs(r - 9.15) - 0.85, np.abs(Q[:, 1] - 0.42) - 0.42, 0.06)
        cor = np.minimum(smax(np.abs(r - 9.3) - 1.15, np.abs(Q[:, 1] - 1.30) - 0.16, 0.05), smax(np.abs(r - 9.2) - 0.95, np.abs(Q[:, 1] - 1.62) - 0.18, 0.05))
        k = ((a / math.tau * 72) % 1.0 - 0.5) * math.tau * 9.9 / 72
        dent = np.maximum(np.maximum(np.abs(k) - 0.20, np.abs(r - 9.95) - 0.32), np.abs(Q[:, 1] - 0.98) - 0.16)
        drum = smax(np.abs(r - 8.1) - 0.45, np.abs(Q[:, 1] - 2.35) - 0.72, 0.05)
        lantern = np.minimum(smax(np.abs(r - 1.55) - 0.35, np.abs(Q[:, 1] - 7.15) - 0.25, 0.04), np.max(np.stack([np.abs(r - 1.32) - 0.17, np.abs(((a / math.tau * 8) % 1.0 - 0.5)) * math.tau * 1.3 / 8 - 0.17, np.abs(Q[:, 1] - 7.95) - 0.72]), axis=0))
        return np.min(np.stack([ent, cor, dent, drum, lantern]), axis=0)

    def roof(Q):
        r, a = pol(Q)
        y = Q[:, 1] - 2.7
        R = np.sqrt((r / 8.35) ** 2 + (np.maximum(y, 0) / 4.5) ** 2)
        sc = 0.05 * np.abs(np.sin(a * 48)) + 0.05 * (1 - ((np.arctan2(np.maximum(y, 0) * 1.85, r) * 16) % 1.0))
        shell = smax(np.abs((R - 1.0) * 4.5) - 0.14 - sc, 2.6 - Q[:, 1], 0.05)
        shell = smax(shell, 1.75 - r, 0.05)
        cap_ = smax(r - np.interp(Q[:, 1], [8.6, 8.8, 9.4, 9.9], [1.75, 1.62, 0.75, 0.12]), np.maximum(8.6 - Q[:, 1], Q[:, 1] - 9.95), 0.05)
        return np.minimum(shell, cap_)

    def brass(Q):
        r, a = pol(Q)
        y = Q[:, 1] - 2.7
        R = np.sqrt((r / 8.35) ** 2 + (np.maximum(y, 0) / 4.5) ** 2)
        k = np.abs((a / math.tau * 16) % 1.0 - 0.5) * math.tau / 16 * np.maximum(r, 0.4)
        ribs = smax(np.maximum(np.abs((R - 1.0) * 4.5 - 0.16) - 0.13, k - 0.13), np.maximum(2.75 - Q[:, 1], 1.8 - r), 0.03)
        bands = np.min(np.stack([hoop(Q, (0, 3.08, 0), Y, 8.45, 0.13, 0.17), hoop(Q, (0, 6.98, 0), Y, 1.95, 0.10, 0.12), ball(Q, (0, 10.12, 0), 0.26)]), axis=0)
        studs_ = np.maximum(np.hypot(((a / math.tau * 20) % 1.0 - 0.5) * math.tau * 8.55 / 20, Q[:, 1] - 2.35) - 0.24, np.abs(r - 8.58) - 0.10)
        return np.min(np.stack([ribs, bands, studs_]), axis=0)
    go("rotunda", [piece("plaster_cream", cream, 6500, 0.13, 0.4), piece("tiles_roof", roof, 6500, 0.13, 0.4), piece("brass_horn", brass, 5000, 0.11, 0.3), piece("glow_warm", lambda Q: np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2]) - 1.2) - 0.06, np.abs(Q[:, 1] - 7.95) - 0.7), 300, 0.09, 0.2)], ((0, 4.5, 0), 34.0, -28), 1.0)

if want("pillar"):
    span((-1.3, -0.3, -1.3), (1.3, 7.6, 1.3))

    def cream(Q):
        r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
        R = 0.66 - 0.014 * Q[:, 1]
        sh = smax((r - R + 0.05 * np.abs(np.cos(a * 8)) ** 0.6 * ((Q[:, 1] > 1.0) & (Q[:, 1] < 6.0))) * 0.85, np.maximum(0.2 - Q[:, 1], Q[:, 1] - 6.9), 0.05)
        cp = np.min(np.stack([disc(Q, (0, 6.42, 0), Y, 0.72, 0.09, 0.05), disc(Q, (0, 6.66, 0), Y, 0.86, 0.13, 0.09), box(Q, (0, 6.90, 0), (0.95, 0.12, 0.95), 0.04)]), axis=0)
        scroll = np.min(np.stack([disc(Q, (0.74 * x, 6.62, 0.74 * z), (z, 0, -x), 0.23, 0.12, 0.05) for x in (1, -1) for z in (1, -1)]), axis=0)
        return np.min(np.stack([sh, cp, scroll, box(Q, (0, 0.12, 0), (0.98, 0.16, 0.98), 0.05)]), axis=0)
    go("pillar", [piece("plaster_cream", cream, 3400, 0.055, 0.2), piece("brass_horn", lambda Q: np.minimum(np.minimum(hoop(Q, (0, 0.40, 0), Y, 0.74, 0.13, 0.13), hoop(Q, (0, 0.68, 0), Y, 0.68, 0.08, 0.09)), hoop(Q, (0, 6.22, 0), Y, 0.60, 0.06, 0.07)), 1000, 0.036, 0.12)], ((0, 3.5, 0), 15.0, -28))

if want("sash"):
    span((-1.2, -0.5, -0.3), (1.2, 2.5, 0.8))

    def cream(Q):
        m = sym(Q)
        ring = smax(np.maximum(np.abs(arch(Q, 0, 0.70, 0.0, 1.95)) - 0.11, np.abs(Q[:, 2] - 0.06) - 0.17), -Q[:, 1] - 0.05, 0.02)
        return np.min(np.stack([ring, box(Q, (0, -0.06, 0.20), (0.95, 0.075, 0.26), 0.035), box(Q, (0, 2.0, 0.12), (0.13, 0.20, 0.19), 0.04), box(m, (0.62, -0.22, 0.14), (0.08, 0.13, 0.15), 0.04)]), axis=0)
    go("sash", [piece("plaster_cream", cream, 1300, 0.030, 0.1), piece("paint_blue", lambda Q: smax(smax(np.min(np.stack([np.abs(Q[:, 0]) - 0.025, np.min(np.abs(Q[:, 1][:, None] - np.array([0.62, 1.24])), axis=1) - 0.028, np.abs(arch(Q, 0, 0.60, 0.06, 1.85)) - 0.05]), axis=0), arch(Q, 0, 0.64, 0.0, 1.9), 0.01), np.abs(Q[:, 2] - 0.06) - 0.035, 0.01), 900, 0.022, 0.07),
                piece("glow_warm", lambda Q: np.maximum(arch(Q, 0, 0.64, 0.0, 1.9), np.abs(Q[:, 2] + 0.02) - 0.05), 320, 0.030, 0.1), piece("paint_red", lambda Q: box(Q, (0, 0.11, 0.30), (0.66, 0.11, 0.13), 0.04), 100, 0.03, 0.08),
                piece("paint_green", lambda Q: np.min(np.stack([ball(Q, (x, 0.30 + 0.04 * math.sin(x * 9), 0.30), 0.10) for x in np.linspace(-0.52, 0.52, 7)]), axis=0) + 0.02 * noise(Q, 11), 500, 0.024, 0.07)], ((0, 0.9, 0), 5.0, -28), 0.25)

if want("hatch"):
    # a serving hatch: 2.6 wide, sill at y = 1.1, shelves of pigeonholes lit from inside
    span((-1.9, 0.4, -0.5), (1.9, 3.4, 1.0))

    def cream(Q):
        fr = smax(box(Q, (0, 1.98, 0.08), (1.48, 0.98, 0.20), 0.07), -box(Q, (0, 1.98, 0.2), (1.22, 0.76, 0.6), 0.05), 0.02)
        return np.minimum(fr, box(Q, (0, 2.98, 0.14), (1.62, 0.11, 0.30), 0.04))

    def wood(Q):
        top = np.minimum(box(Q, (0, 1.12, 0.36), (1.62, 0.075, 0.46), 0.04), box(sym(Q), (1.2, 0.86, 0.30), (0.08, 0.22, 0.28), 0.05))
        shelf = np.minimum(np.min(np.abs(Q[:, 1][:, None] - np.array([1.55, 1.98, 2.41])), axis=1) - 0.030, np.abs((Q[:, 0] / 0.41 + 0.5) % 1.0 - 0.5) * 0.41 - 0.028)
        return np.minimum(top, np.maximum(shelf, box(Q, (0, 1.98, 0.02), (1.22, 0.76, 0.08), 0.01)))

    def post_(Q):
        d = np.full(len(Q), 1e9)
        for i in range(6):
            for j in range(3):
                k = (i * 5 + j * 3) % 7
                if k > 4:
                    continue
                d = np.minimum(d, box(Q, (-1.025 + 0.41 * i, 1.64 + 0.43 * j + 0.02 * k, 0.05), (0.09 + 0.014 * k, 0.07 + 0.02 * k, 0.08), 0.015))
        return np.minimum(d, np.minimum(box(Q, (0.95, 1.32, 0.45), (0.22, 0.12, 0.17), 0.02), box(Q, (0.98, 1.50, 0.44), (0.15, 0.07, 0.12), 0.02)))
    go("hatch", [piece("plaster_cream", cream, 700, 0.034, 0.1), piece("wood_counter", wood, 4200, 0.024, 0.08), piece("canvas_card", post_, 1300, 0.022, 0.07), piece("glow_warm", lambda Q: box(Q, (0, 1.98, -0.06), (1.22, 0.76, 0.05), 0.01), 120, 0.035, 0.1),
                 piece("brass_horn", lambda Q: np.minimum(smax(ell(Q, (-0.95, 1.21, 0.52), (0.13, 0.12, 0.13)), 1.20 - Q[:, 1], 0.01), ball(Q, (-0.95, 1.345, 0.52), 0.03)), 300, 0.016, 0.05)], ((0, 1.9, 0), 6.0, -28), 0.3)

if want("parcel"):
    # a unit cube of a parcel, its middle at the origin
    span((-0.62, -0.62, -0.62), (0.62, 0.72, 0.62))

    def card(Q):
        d = box(Q, (0, 0, 0), (0.488, 0.488, 0.488), 0.035)
        for a_, b_, c_ in ((0, 1, 2), (1, 2, 0), (2, 0, 1)):
            d = d + 0.018 * np.exp(-((np.abs(Q[:, a_])) / 0.045) ** 2) * (np.abs(Q[:, b_]) > 0.4)
        d = groove(d, np.where(Q[:, 1] > 0.4, np.abs(np.abs(Q[:, 2]) - 0.34) + 0.10 * np.maximum(np.abs(Q[:, 0]) - 0.2, 0), 9.0), 0.008, 0.014)
        return d + 0.010 * noise(Q, 3.2) + 0.006 * noise(Q, 8.0)

    def string(Q):
        shell = np.abs(box(Q, (0, 0, 0), (0.492, 0.492, 0.492), 0.035)) - 0.013
        s_ = smax(shell, np.minimum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - 0.020, 0.008)
        s_ = smax(s_, np.where((np.abs(Q[:, 1]) > 0.44) | (np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) > 0.44), -1.0, 1.0), 0.005)
        bow = np.min(np.stack([chain(Q, [(0, 0.51, 0), (0.09 * x, 0.565, 0.05 * x), (0.16 * x, 0.55, 0.01), (0.09 * x, 0.52, -0.03 * x), (0, 0.51, 0)], [0.016] * 5, 0.01) for x in (1, -1)] + [chain(Q, [(0, 0.51, 0), (0.05 * x, 0.515, -0.10), (0.11 * x, 0.51, -0.16)], [0.015, 0.014, 0.010], 0.01) for x in (1, -1)] + [ball(Q, (0, 0.52, 0), 0.032)]), axis=0)
        return np.minimum(s_, bow)
    go("parcel", [piece("canvas_card", card, 700, 0.024, 0.08), piece("cloth_string", string, 900, 0.013, 0.05), piece("plastic_label", lambda Q: np.minimum(box(Q, (-0.24, 0.14, 0.488), (0.16, 0.10, 0.012), 0.008), box(Q, (0.492, -0.17, -0.22), (0.012, 0.09, 0.15), 0.008)), 120, 0.016, 0.05), piece("paint_red", lambda Q: np.minimum(box(Q, (0.31, 0.31, 0.490), (0.085, 0.10, 0.014), 0.008), box(Q, (0.490, 0.30, 0.30), (0.014, 0.10, 0.085), 0.008)), 120, 0.014, 0.05)], ((0, 0, 0), 2.6, -28), 0.15)

if want("cubbies"):
    # a bank of pigeonholes 7.9 wide and 9.6 high, stuffed with post
    span((-4.3, -0.4, -0.3), (4.3, 11.0, 1.6))
    PX, PY = 1.24, 1.42

    def wood(Q):
        m = sym(Q)
        x, y = Q[:, 0], Q[:, 1] - 1.55
        up = np.abs((x / PX + 0.5) % 1.0 - 0.5) * PX - 0.075
        shelf = np.abs(y / PY - np.round(y / PY)) * PY - 0.08
        grid = np.maximum(np.minimum(up, shelf), box(Q, (0, 5.10, 0.46), (3.72, 3.58, 0.44), 0.02))
        base = np.minimum(box(Q, (0, 0.72, 0.50), (3.72, 0.74, 0.50), 0.05), box(Q, (0, 1.50, 0.56), (3.78, 0.08, 0.60), 0.04))
        for k in range(5):
            base = smax(base, -box(Q, (-2.96 + 1.48 * k, 0.74, 1.03), (0.56, 0.46, 0.07), 0.04), 0.02)
        return np.minimum(np.minimum(grid, base), box(Q, (0, 5.1, 0.02), (3.72, 3.6, 0.05), 0.01))

    def cream(Q):
        m = sym(Q)
        pil = smax(box(m, (3.86, 4.7, 0.55), (0.24, 4.9, 0.55), 0.06), -box(m, (3.86, 5.0, 1.13), (0.11, 3.4, 0.06), 0.03), 0.02)
        top = np.min(np.stack([box(Q, (0, 8.92, 0.60), (4.05, 0.24, 0.68), 0.06), box(Q, (0, 9.26, 0.70), (4.15, 0.13, 0.86), 0.05), box(m, (3.86, 0.30, 0.6), (0.31, 0.40, 0.66), 0.06)]), axis=0)
        ped = smax(box(Q, (0, 9.9, 0.55), (2.3, 0.75, 0.24), 0.05), np.maximum((np.abs(Q[:, 0]) * 0.36 + Q[:, 1] - 10.42) * 0.9, 9.3 - Q[:, 1]), 0.04)
        return np.min(np.stack([pil, top, ped]), axis=0)

    def cells(pick):
        out = []
        for i in range(6):
            for j in range(5):
                k = (i * 7 + j * 5 + i * j) % 9
                out.append((-3.1 + PX * i, 1.62 + PY * j, k)) if k in pick else None
        return out

    def parcels(pick):
        C = cells(pick)

        def f(Q):
            d = np.full(len(Q), 1e9)
            for x, y, k in C:
                w, h, t = 0.24 + 0.035 * (k % 5), 0.20 + 0.055 * (k % 6), 0.30
                a = 0.12 * ((k % 3) - 1)
                ax = [V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0), Z]
                d = np.minimum(d, box(Q, (x + 0.05 * ((k % 4) - 1.5), y + h, 0.55 + 0.05 * (k % 3)), (w, h, t), 0.03, ax))
            return d
        return f

    def letters(Q):
        d = np.full(len(Q), 1e9)
        for x, y, k in cells((2, 5, 8)):
            for q in range(5):
                a = 0.05 * ((q * 3 + k) % 5 - 2)
                ax = [V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0), Z]
                d = np.minimum(d, box(Q, (x - 0.34 + 0.17 * q, y + 0.36 + 0.03 * ((q + k) % 3), 0.52), (0.045, 0.36, 0.30), 0.012, ax))
        return d

    def brass(Q):
        x = (Q[:, 0] / PX - np.round(Q[:, 0] / PX - 0.5) - 0.5) * PX
        y = Q[:, 1] - 1.55
        k = np.round(y / PY)
        tag = np.maximum(np.maximum(box(np.stack([x, y - k * PY, Q[:, 2]], axis=1), (0, 0.0, 0.91), (0.20, 0.052, 0.03), 0.012), np.abs(Q[:, 0]) - 3.7), np.maximum(-0.4 - k, k - 4.4))
        knobs = np.min(np.stack([ball(Q, (-2.96 + 1.48 * i, 0.74, 1.02), 0.085) for i in range(5)]), axis=0)
        return np.min(np.stack([tag, knobs, hoop(Q, (0, 9.72, 0.82), Z, 0.30, 0.06), disc(Q, (0, 9.72, 0.80), Z, 0.13, 0.05, 0.02)]), axis=0)
    go("cubbies", [piece("wood_counter", wood, 7000, 0.055, 0.2), piece("plaster_cream", cream, 1700, 0.060, 0.2), piece("canvas_card", parcels((1, 4)), 900, 0.045, 0.12), piece("paint_red", parcels((7,)), 400, 0.045, 0.12), piece("paint_blue", parcels((3,)), 400, 0.045, 0.12), piece("plastic_label", letters, 1500, 0.034, 0.1), piece("brass_horn", brass, 1300, 0.026, 0.08)], ((0, 5.0, 0), 21.0, -24), 0.8)
