"""Carved stone left behind by the Builders (assets/models/ruins/*.glb): gate towers with guardian faces, columns, obelisks,
walls and fallen pieces.  Everything stands on y = 0 with its front towards +Z (Godot axes).

Run:  python ruins.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(glyph_stone=((0.72, 0.62, 0.48), 0.85, 0), rock_stone=((0.62, 0.54, 0.42), 0.9, 0), brass_trim=((0.8, 0.58, 0.26), 0.3, 0.9), glow_rune=((1.0, 0.8, 0.4), 0.3, 0, 2.0), glow_melt=((1.0, 0.5, 0.18), 0.3, 0, 3.0))


def want(n):
    return not ONLY or n in ONLY


def go(name, parts, view, distance=0.8):
    t = Thing(name)
    t.part("body", (0, 0, 0), parts)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def worn(Q, k=0.05, f=1.1):
    return k * noise(Q, f) + 0.5 * k * noise(Q + 7.0, f * 2.6)


def chipped(Q, d, k=0.10, f=0.8):
    """Knocks pieces off the edges."""
    return d + k * np.clip(noise(Q + 3.0, f) - 0.25, 0, 1) * 2.0


def face(Q, c, s):
    """A calm guardian's mask of half-height s, its middle at c, looking down +Z."""
    m = sym(Q - V(*c)) / s
    d = smin(ell(m, (0, 0.10, 0), (0.66, 0.82, 0.34)), ell(m, (0, -0.52, 0.04), (0.44, 0.44, 0.30)), 0.12)
    d = smin(d, chain(m, [(0.05, 0.36, 0.33), (0.30, 0.46, 0.29), (0.58, 0.30, 0.14)], [0.085, 0.095, 0.05], 0.05), 0.07)
    d = smin(d, chain(m, [(0, 0.38, 0.33), (0, 0.02, 0.42), (0, -0.14, 0.47)], [0.07, 0.085, 0.125], 0.05), 0.07)
    d = smin(d, ell(m, (0.36, -0.12, 0.24), (0.19, 0.15, 0.11)), 0.10)
    d = smin(d, chain(m, [(0, -0.42, 0.34), (0.19, -0.44, 0.29)], [0.075, 0.045], 0.03), 0.05)
    d = smax(d, -ell(m, (0.30, 0.18, 0.36), (0.20, 0.075, 0.14)), 0.03)
    d = groove(d, np.where(np.abs(m[:, 0]) < 0.24, m[:, 1] + 0.425, 9.0), 0.018, 0.04)
    crown = np.min(np.stack([box(m, (x, 0.90 + 0.13 * (1 - x) - 0.10 * x, 0.02), (0.148, 0.27 + 0.10 * (1 - x), 0.18), 0.05) for x in (0.0, 0.29, 0.56)]), axis=0)
    ear = box(m, (0.655, 0.04, -0.04), (0.11, 0.44, 0.17), 0.05)
    return np.min(np.stack([d, crown, ear]), axis=0) * s


if want("gate_tower"):
    span((-2.4, -0.4, -2.4), (2.4, 12.8, 2.9))

    def tower(Q):
        k = 1.0 - 0.018 * np.clip(Q[:, 1], 0, 12)
        q = np.stack([Q[:, 0] / k, Q[:, 1], Q[:, 2] / k], axis=1)
        d = box(q, (0, 5.7, 0), (1.42, 5.7, 1.42), 0.16)
        for y in (2.35, 4.9, 7.6, 9.9):
            d = groove(d, Q[:, 1] - y, 0.05, 0.07)
        d = np.minimum(d, box(Q, (0, 0.42, 0), (1.82, 0.44, 1.82), 0.14))
        d = np.minimum(d, box(Q, (0, 1.02, 0), (1.62, 0.22, 1.62), 0.10))
        d = np.minimum(d, box(Q, (0, 11.35, 0), (1.52, 0.30, 1.52), 0.12))
        d = np.minimum(d, box(Q, (0, 11.95, 0), (1.72, 0.40, 1.72), 0.14))
        for s in (1, -1):                                        # a tall recess on front and back, with the light inside
            d = smax(d, -box(Q, (0, 5.2, 1.45 * s), (0.52, 2.75, 0.34), 0.12), 0.05)
        sides = np.min(np.stack([box(sym(Q), (1.36, y, 0), (0.10, 0.75, 0.62), 0.05) for y in (3.6, 6.2, 8.7)]), axis=0)
        return chipped(Q, np.minimum(d, sides), 0.09) + worn(Q, 0.035)

    def mask(Q):
        return np.minimum(face(Q, (0, 9.45, 1.20), 1.12), face(Q * V(1, 1, -1), (0, 9.45, 1.20), 1.12)) + worn(Q, 0.012, 2.5)

    def brass(Q):
        q = np.stack([Q[:, 0], Q[:, 2]], axis=1)
        d = np.full(len(Q), 1e9)
        for y, R in ((1.36, 1.46), (7.98, 1.27), (11.02, 1.24)):
            r = (np.abs(q[:, 0]) ** 6 + np.abs(q[:, 1]) ** 6) ** (1 / 6)
            d = np.minimum(d, np.sqrt((r - R) ** 2 + ((Q[:, 1] - y) / 1.8) ** 2) - 0.085)
        for s in (1, -1):
            fr = smax(box(Q, (0, 5.2, 1.36 * s), (0.64, 2.88, 0.13), 0.12), -box(Q, (0, 5.2, 1.36 * s), (0.52, 2.75, 0.5), 0.12), 0.02)
            d = np.minimum(d, fr)
        top = np.minimum(ball(Q, (0, 12.50, 0), 0.34), hoop(Q, (0, 12.36, 0), Y, 0.42, 0.09))
        return np.minimum(d, top)

    def light(Q):
        d = np.full(len(Q), 1e9)
        for s in (1, -1):
            d = np.minimum(d, box(Q, (0, 5.2, 1.13 * s), (0.10, 2.45, 0.05), 0.04))
            for k in range(5):
                y = 3.3 + k * 0.95
                d = np.minimum(d, hoop(Q, (0, y, 1.13 * s), Z, 0.26, 0.05) if k % 2 == 0 else box(Q, (0, y, 1.13 * s), (0.34, 0.05, 0.05), 0.03))
        return d
    go("gate_tower", [piece("glyph_stone", tower, 6000, 0.10, 0.4), piece("rock_stone", mask, 4600, 0.045, 0.2), piece("brass_trim", brass, 3200, 0.05, 0.25), piece("glow_rune", light, 1300, 0.04, 0.12)], ((0, 6.2, 0), 26.0, -28))


def column(Q, h, broken):
    r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
    R = 0.70 - 0.012 * Q[:, 1] + 0.03 * np.sin(np.clip(Q[:, 1] / 9.0, 0, 1) * math.pi)
    flute = 0.055 * np.abs(np.cos(a * 7)) ** 0.6
    shaft = smax((r - R + flute * ((Q[:, 1] > 1.35) & (Q[:, 1] < (h - 1.25 if not broken else 99)))) * 0.85, np.maximum(0.3 - Q[:, 1], Q[:, 1] - h), 0.05)
    for y in np.arange(2.9, h - 0.6, 1.85):
        shaft = groove(shaft, Q[:, 1] - y - 0.05 * np.sin(a * 2 + y), 0.035, 0.06)
    base = np.min(np.stack([box(Q, (0, 0.18, 0), (0.98, 0.20, 0.98), 0.07), disc(Q, (0, 0.52, 0), Y, 0.90, 0.16, 0.07), disc(Q, (0, 0.82, 0), Y, 0.79, 0.14, 0.06)]), axis=0)
    return shaft, base


if want("column"):
    span((-1.5, -0.3, -1.5), (1.5, 10.4, 1.5))

    def stone(Q):
        d, b = column(Q, 9.0, False)
        r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
        bell = np.interp(Q[:, 1], [8.0, 8.35, 8.8, 9.15], [0.62, 0.70, 0.92, 1.02])
        capital = smax((r - bell + 0.07 * np.abs(np.sin(a * 4))) * 0.7, np.maximum(8.05 - Q[:, 1], Q[:, 1] - 9.12), 0.05)
        return chipped(Q, np.min(np.stack([d, b, capital, box(Q, (0, 9.32, 0), (1.04, 0.22, 1.04), 0.08)]), axis=0), 0.07) + worn(Q, 0.022, 1.6)
    go("column", [piece("glyph_stone", stone, 4200, 0.062, 0.25), piece("brass_trim", lambda Q: np.minimum(np.minimum(hoop(Q, (0, 7.92, 0), Y, 0.66, 0.075, 0.11), hoop(Q, (0, 1.16, 0), Y, 0.735, 0.07, 0.11)), hoop(Q, (0, 5.2, 0), Y, 0.665, 0.045, 0.16)), 1000, 0.04, 0.15)], ((0, 4.8, 0), 20.0, -28))

if want("column_broken"):
    span((-1.7, -0.3, -1.5), (3.6, 6.4, 1.9))

    def stone(Q):
        d, b = column(Q, 5.6, True)
        d = smax(d, (Q[:, 1] - 4.7 - 0.75 * Q[:, 0] + 0.5 * Q[:, 2] - 0.7 * noise(Q, 1.5)) * 0.7, 0.03)
        ax = V(0.84, 0.0, 0.54)
        q = Q - V(1.95, 0.52, 0.55)
        drum = smax(np.sqrt(np.maximum((q ** 2).sum(1) - (q @ ax) ** 2, 1e-9)) - 0.60, np.abs(q @ ax + 0.12 * noise(Q, 1.8)) - 0.78, 0.05)
        chips = np.min(np.stack([box(Q, (x, 0.12, z), (s, s * 0.7, s * 0.8), 0.06) for x, z, s in ((-1.25, 0.8, 0.26), (0.9, -1.05, 0.22), (1.3, 1.4, 0.18))]), axis=0)
        return chipped(Q, np.min(np.stack([d, b, drum, chips]), axis=0), 0.09, 1.1) + worn(Q, 0.03, 1.6)
    go("column_broken", [piece("glyph_stone", stone, 3600, 0.062, 0.25), piece("brass_trim", lambda Q: hoop(Q, (0, 1.16, 0), Y, 0.735, 0.07, 0.11), 400, 0.045, 0.15)], ((0.6, 2.6, 0), 14.0, -28))

if want("obelisk"):
    span((-1.8, -0.4, -1.8), (1.8, 8.0, 1.8))

    def stone(Q):
        k = np.interp(Q[:, 1], [0.6, 6.0, 6.6], [0.86, 0.52, 0.44])
        q = np.abs(np.stack([Q[:, 0], Q[:, 2]], axis=1))
        d = smax(np.maximum(q[:, 0], q[:, 1]) - k, np.maximum(0.4 - Q[:, 1], Q[:, 1] - 6.45), 0.07)
        d = smax(d, (q[:, 0] + q[:, 1]) * 0.7071 - k * 1.17, 0.03)
        for y in (2.2, 4.1):
            d = groove(d, Q[:, 1] - y, 0.035, 0.05)
        for s in (1, -1):
            d = smax(d, -box(Q, (0, 3.1, 0.80 * s), (0.20, 1.9, 0.26), 0.06), 0.03)
        steps = np.min(np.stack([box(Q, (0, 0.12, 0), (1.50, 0.20, 1.50), 0.08), box(Q, (0, 0.46, 0), (1.18, 0.20, 1.18), 0.08), box(Q, (0, 0.78, 0), (0.98, 0.16, 0.98), 0.07)]), axis=0)
        return chipped(Q, np.minimum(d, steps), 0.07) + worn(Q, 0.025, 1.5)

    def brass(Q):
        claws = np.min(np.stack([chain(Q, [(0.40 * math.cos(a), 6.30, 0.40 * math.sin(a)), (0.74 * math.cos(a), 6.75, 0.74 * math.sin(a)), (0.70 * math.cos(a), 7.35, 0.70 * math.sin(a)), (0.44 * math.cos(a), 7.72, 0.44 * math.sin(a))], [0.11, 0.095, 0.075, 0.02], 0.04) for a in (0.785, 2.356, 3.927, 5.498)]), axis=0)
        return np.minimum(claws, hoop(Q, (0, 6.40, 0), Y, 0.50, 0.10, 0.12))
    go("obelisk", [piece("glyph_stone", stone, 2800, 0.065, 0.25), piece("brass_trim", brass, 1500, 0.042, 0.15), piece("glow_rune", lambda Q: np.min(np.stack([box(Q, (0, 3.1, 0.60 * s), (0.05, 1.7, 0.05), 0.03) for s in (1, -1)] + [disc(Q, (0, y, 0.60 * s), Z, 0.13, 0.05, 0.02) for s in (1, -1) for y in (1.7, 3.1, 4.5)]), axis=0), 700, 0.035, 0.1)], ((0, 3.9, 0), 16.0, -28))

if want("colossus_head"):
    span((-3.2, -1.0, -2.6), (3.2, 5.6, 3.0))
    ca, sa = math.cos(0.42), math.sin(0.42)

    def turn(Q):
        q = Q - V(0, 1.35, 0)
        q = np.stack([q[:, 0] * ca + q[:, 1] * sa, -q[:, 0] * sa + q[:, 1] * ca, q[:, 2]], axis=1)
        cb, sb = math.cos(-0.34), math.sin(-0.34)
        return np.stack([q[:, 0], q[:, 1] * cb + q[:, 2] * sb, -q[:, 1] * sb + q[:, 2] * cb], axis=1)

    def stone(Q):
        q = turn(Q)
        d = smin(face(q, (0, 0.3, 0.5), 2.0), ell(q, (0, 0.45, -0.35), (1.38, 1.70, 1.25)), 0.25)
        d = smax(d, -(q[:, 1] + 1.45 + 0.3 * noise(Q, 1.2)), 0.05)
        crack = np.abs(q[:, 0] - 0.55 + 0.25 * np.sin(q[:, 1] * 2.6) + 0.15 * noise(Q, 2.0))
        d = groove(d, np.where(q[:, 1] > -0.1, crack, 9.0), 0.04, 0.10)
        return chipped(Q, d, 0.12, 0.9) + worn(Q, 0.035, 1.4)
    go("colossus_head", [piece("glyph_stone", stone, 5200, 0.062, 0.3), piece("brass_trim", lambda Q: smax(np.abs(ell(turn(Q), (0, 0.45, -0.35), (1.40, 1.72, 1.27))) - 0.07, np.abs(turn(Q)[:, 1] - 1.42) - 0.13, 0.03), 900, 0.055, 0.2)], ((0, 1.6, 0), 11.0, -28))

if want("block"):
    span((-1.9, -1.3, -1.5), (1.9, 1.3, 1.5))

    def stone(Q):
        d = box(Q, (0, 0, 0), (1.35, 0.82, 1.0), 0.12)
        for s in (1, -1):
            d = smax(d, -box(Q, (0, 0.05, 1.05 * s), (1.0, 0.46, 0.14), 0.05), 0.03)
            d = np.minimum(d, np.minimum(hoop(Q, (-0.42, 0.05, 0.93 * s), Z, 0.27, 0.055), box(Q, (0.42, 0.05, 0.92 * s), (0.32, 0.055, 0.06), 0.03)))
        d = smax(d, (Q @ V(0.62, 0.66, 0.42)) - 1.20 - 0.18 * noise(Q, 1.8), 0.03)
        return chipped(Q, d, 0.12, 1.2) + worn(Q, 0.03, 1.7)
    go("block", [piece("glyph_stone", stone, 1700, 0.055, 0.2)], ((0, 0, 0), 6.5, -28))

if want("wall_run"):
    span((-6.8, -0.5, -1.3), (6.8, 4.6, 1.3))

    def stone(Q):
        d = box(Q, (0, 1.65, 0), (5.95, 1.72, 0.50), 0.10)
        d = np.minimum(d, box(Q, (0, 0.22, 0), (6.05, 0.30, 0.70), 0.08))
        d = np.minimum(d, box(Q, (0, 3.42, 0), (6.05, 0.20, 0.66), 0.07))
        for k in range(4):
            x = -4.5 + 3.0 * k
            for s in (1, -1):
                d = smax(d, -box(Q, (x, 1.85, 0.56 * s), (1.12, 0.92, 0.14), 0.05), 0.03)
                if k in (0, 2):
                    d = np.minimum(d, np.minimum(hoop(Q, (x, 1.85, 0.46 * s), Z, 0.52, 0.07), disc(Q, (x, 1.85, 0.45 * s), Z, 0.20, 0.07, 0.03)))
                else:
                    d = np.minimum(d, np.min(np.stack([chain(Q, [(x - 0.8, y, 0.46 * s), (x - 0.4, y + 0.22, 0.46 * s), (x, y, 0.46 * s), (x + 0.4, y + 0.22, 0.46 * s), (x + 0.8, y, 0.46 * s)], [0.06] * 5, 0.02) for y in (1.35, 1.80, 2.25)]), axis=0))
        for x in (-6.0, -3.0, 0.0, 3.0, 6.0):
            d = np.minimum(d, box(Q, (x, 1.65, 0), (0.26, 1.80, 0.63), 0.08))
        bite = np.minimum(np.hypot(Q[:, 0] - 4.6, Q[:, 1] - 4.4) - 1.75, np.hypot(Q[:, 0] + 1.9, Q[:, 1] - 4.1) - 0.95) - 0.30 * noise(Q, 1.3)
        d = smax(d, -bite, 0.03)
        rub = np.min(np.stack([box(Q, (x, 0.18, z), (s, s * 0.6, s * 0.8), 0.06) for x, z, s in ((4.2, 0.95, 0.38), (5.1, 0.85, 0.27), (-1.6, 0.92, 0.30), (3.6, -0.9, 0.30))]), axis=0)
        return chipped(Q, np.minimum(d, rub), 0.09, 1.0) + worn(Q, 0.025, 1.6)
    go("wall_run", [piece("glyph_stone", stone, 6200, 0.07, 0.25), piece("brass_trim", lambda Q: smax(smax(box(Q, (0, 2.98, 0), (6.0, 0.075, 0.56), 0.03), -(np.hypot(Q[:, 0] - 4.6, Q[:, 1] - 4.4) - 1.8), 0.02), -(np.hypot(Q[:, 0] + 1.9, Q[:, 1] - 4.1) - 1.0), 0.02), 500, 0.06, 0.2)], ((0, 1.8, 0), 17.0, -24))

if want("court_wall"):
    # a length of courtyard wall, 4.7 long and 3.6 high, with a carved panel to either side
    span((-2.9, -0.8, -1.1), (2.9, 4.5, 1.1))

    def stone(Q):
        d = box(Q, (0, 1.4, 0), (2.28, 1.95, 0.42), 0.09)
        d = np.minimum(np.minimum(d, box(Q, (0, -0.05, 0), (2.36, 0.42, 0.62), 0.09)), box(Q, (0, 3.30, 0), (2.38, 0.24, 0.62), 0.09))
        for s in (1, -1):
            d = smax(d, -box(Q, (0, 1.78, 0.48 * s), (1.55, 1.02, 0.14), 0.06), 0.03)
            d = np.min(np.stack([d, hoop(Q, (0, 1.78, 0.38 * s), Z, 0.72, 0.075), hoop(Q, (0, 1.78, 0.38 * s), Z, 0.34, 0.06)] + [cap(Q, (0.80 * math.cos(a), 1.78 + 0.80 * math.sin(a), 0.38 * s), (1.02 * math.cos(a), 1.78 + 1.02 * math.sin(a) * 0.92, 0.38 * s), 0.055) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]), axis=0)
        d = np.minimum(d, box(sym(Q), (2.12, 1.45, 0), (0.24, 2.02, 0.56), 0.08))
        d = groove(d, np.where(np.abs(Q[:, 0]) > 1.6, np.abs(np.abs(Q[:, 1] - 1.75) - 0.62), 9.0), 0.025, 0.04)
        return chipped(Q, d, 0.09, 1.0) + worn(Q, 0.025, 1.6)
    go("court_wall", [piece("glyph_stone", stone, 3000, 0.055, 0.22), piece("glow_rune", lambda Q: np.min(np.stack([disc(Q, (0, 1.78, 0.36 * s), Z, 0.15, 0.06, 0.02) for s in (1, -1)]), axis=0), 160, 0.04, 0.1)], ((0, 1.6, 0), 8.5, -28))

if want("court_wall_broken"):
    span((-2.9, -0.8, -1.3), (2.9, 4.2, 1.3))

    def stone(Q):
        d = np.minimum(box(Q, (0, 1.2, 0), (2.28, 1.8, 0.42), 0.09), box(Q, (0, -0.05, 0), (2.36, 0.42, 0.62), 0.09))
        d = np.minimum(d, box(sym(Q), (2.12, 1.3, 0), (0.24, 1.9, 0.56), 0.08))
        for s in (1, -1):
            d = smax(d, -box(Q, (0, 1.78, 0.48 * s), (1.55, 1.02, 0.14), 0.06), 0.03)
            d = np.minimum(d, hoop(Q, (0, 1.78, 0.38 * s), Z, 0.72, 0.075))
        d = smax(d, (Q[:, 1] - 1.55 - 0.42 * np.abs(Q[:, 0] + 0.7) - 0.7 * noise(Q, 1.1)) * 0.75, 0.03)
        for k in range(4):
            d = groove(d, np.abs(Q[:, 1] - 0.55 * k - 0.4), 0.02, 0.035)
        rub = np.min(np.stack([box(Q, (x, -0.02 + s * 0.3, z), (s, s * 0.6, s * 0.8), 0.06) for x, z, s in ((-0.6, 0.85, 0.42), (0.5, 0.95, 0.30), (0.2, -0.9, 0.38), (1.3, 0.8, 0.22))]), axis=0)
        return chipped(Q, np.minimum(d, rub), 0.10, 1.1) + worn(Q, 0.03, 1.6)
    go("court_wall_broken", [piece("glyph_stone", stone, 2400, 0.058, 0.22)], ((0, 1.2, 0), 8.0, -28))


def forge(Q, h):
    m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
    k = np.interp(Q[:, 1], [0.8, h], [0.72, 0.60])
    d = smax(np.maximum(m[:, 0], m[:, 2]) - k, np.maximum(0.3 - Q[:, 1], Q[:, 1] - h), 0.06)
    d = smax(d, (m[:, 0] + m[:, 2]) * 0.7071 - k * 1.22, 0.03)
    a = np.maximum(m[:, 0], m[:, 2])
    slot = np.maximum(np.minimum(m[:, 0], m[:, 2]) - 0.13, np.abs(Q[:, 1] - h * 0.5 - 0.3) - (h * 0.5 - 0.95))
    d = smax(d, -np.maximum(slot, 0.48 - a), 0.03)
    for y in np.arange(2.0, h - 0.5, 1.6):
        d = groove(d, Q[:, 1] - y, 0.03, 0.05)
    return np.minimum(d, np.minimum(box(Q, (0, 0.18, 0), (1.06, 0.22, 1.06), 0.08), box(Q, (0, 0.58, 0), (0.90, 0.20, 0.90), 0.08)))


if want("forge_pillar"):
    span((-1.5, -0.3, -1.5), (1.5, 10.2, 1.5))
    go("forge_pillar", [piece("rock_stone", lambda Q: chipped(Q, np.min(np.stack([forge(Q, 9.0), box(Q, (0, 9.02, 0), (0.86, 0.18, 0.86), 0.07), box(Q, (0, 9.36, 0), (1.06, 0.20, 1.06), 0.08)] + [cap(Q, (0.86 * x, 9.45, 0.86 * z), (1.02 * x, 9.98, 1.02 * z), 0.16, 0.04) for x in (1, -1) for z in (1, -1)]), axis=0), 0.07) + worn(Q, 0.03, 1.5), 3000, 0.062, 0.22),
                        piece("glow_melt", lambda Q: smax(np.minimum(box(Q, (0, 4.8, 0), (0.12, 3.5, 0.535), 0.03), box(Q, (0, 4.8, 0), (0.535, 3.5, 0.12), 0.03)), -9 - Q[:, 1], 0.01) + 0.03 * noise(Q, 2.2), 500, 0.06, 0.15), piece("brass_trim", lambda Q: np.minimum(box(Q, (0, 8.55, 0), (0.70, 0.10, 0.70), 0.04), box(Q, (0, 1.02, 0), (0.80, 0.10, 0.80), 0.04)), 300, 0.06, 0.2)], ((0, 4.8, 0), 20.0, -28))

if want("forge_pillar_broken"):
    span((-1.6, -0.3, -1.6), (2.8, 6.0, 1.8))

    def stone(Q):
        d = smax(forge(Q, 5.8), (Q[:, 1] - 4.5 - 0.7 * Q[:, 0] - 0.7 * noise(Q, 1.4)) * 0.75, 0.03)
        top = box(Q, (1.75, 0.42, 0.45), (0.80, 0.46, 0.62), 0.10, [V(0.93, 0.28, 0.24), V(-0.29, 0.95, 0.05), V(-0.21, -0.12, 0.97)])
        return chipped(Q, np.minimum(d, top), 0.09, 1.1) + worn(Q, 0.03, 1.5)
    go("forge_pillar_broken", [piece("rock_stone", stone, 2600, 0.062, 0.22), piece("glow_melt", lambda Q: smax(np.minimum(box(Q, (0, 2.9, 0), (0.12, 1.6, 0.535), 0.03), box(Q, (0, 2.9, 0), (0.535, 1.6, 0.12), 0.03)), (Q[:, 1] - 3.9 - 0.7 * Q[:, 0]) * 0.8, 0.01), 300, 0.06, 0.15)], ((0.4, 2.4, 0), 13.0, -28))

if want("road_post"):
    span((-0.8, -0.2, -0.8), (0.8, 4.8, 0.8))
    go("road_post", [piece("glyph_stone", lambda Q: chipped(Q, np.minimum(groove(smax(np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - np.interp(Q[:, 1], [0.3, 3.5], [0.32, 0.23]), np.maximum(-Q[:, 1], Q[:, 1] - 3.55), 0.05), np.minimum(np.abs(Q[:, 1] - 1.3), np.abs(Q[:, 1] - 2.5)), 0.02, 0.035), np.minimum(box(Q, (0, 0.14, 0), (0.48, 0.18, 0.48), 0.05), box(Q, (0, 0.40, 0), (0.39, 0.10, 0.39), 0.04))), 0.04, 1.6) + worn(Q, 0.012, 2.4), 1100, 0.034, 0.12),
                     piece("brass_trim", lambda Q: np.min(np.stack([box(Q, (0, 3.62, 0), (0.33, 0.07, 0.33), 0.03), hoop(Q, (0, 4.05, 0), X, 0.30, 0.035), hoop(Q, (0, 4.05, 0), Z, 0.30, 0.035), ball(Q, (0, 4.42, 0), 0.07), cap(Q, (0, 3.6, 0), (0, 3.8, 0), 0.08)]), axis=0), 1100, 0.022, 0.08), piece("glow_rune", lambda Q: ball(Q, (0, 4.05, 0), 0.19), 260, 0.035, 0.1)], ((0, 2.2, 0), 9.0, -28))

if want("brazier"):
    span((-1.4, -0.3, -1.4), (1.4, 5.0, 1.4))

    def stone(Q):
        r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
        sh = smax((np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - np.interp(Q[:, 1], [0.6, 3.2], [0.62, 0.46])), np.maximum(0.3 - Q[:, 1], Q[:, 1] - 3.3), 0.05)
        sh = smax(sh, (np.abs(Q[:, 0]) + np.abs(Q[:, 2])) * 0.7071 - 0.66, 0.03)
        sh = groove(sh, np.minimum(np.abs(Q[:, 1] - 1.35), np.abs(Q[:, 1] - 2.3)), 0.03, 0.045)
        base = np.minimum(box(Q, (0, 0.18, 0), (0.95, 0.22, 0.95), 0.07), box(Q, (0, 0.55, 0), (0.78, 0.18, 0.78), 0.06))
        return chipped(Q, np.min(np.stack([sh, base, box(Q, (0, 3.35, 0), (0.70, 0.14, 0.70), 0.05)]), axis=0), 0.06, 1.3) + worn(Q, 0.02, 1.7)

    def brass(Q):
        r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
        bowl = smax(np.abs(np.sqrt((r / 1.05) ** 2 + ((Q[:, 1] - 4.15) / 0.72) ** 2) - 1.0) * 0.72 - 0.06, Q[:, 1] - 4.18, 0.03)
        bowl = bowl + 0.03 * np.abs(np.sin(a * 6)) * (Q[:, 1] < 4.1)
        horns = np.min(np.stack([chain(Q, [(0.98 * math.cos(q), 4.05, 0.98 * math.sin(q)), (1.22 * math.cos(q), 4.30, 1.22 * math.sin(q)), (1.18 * math.cos(q), 4.72, 1.18 * math.sin(q))], [0.10, 0.08, 0.015], 0.03) for q in (0.785, 2.356, 3.927, 5.498)]), axis=0)
        return np.min(np.stack([bowl, horns, hoop(Q, (0, 4.17, 0), Y, 1.03, 0.07, 0.09), hoop(Q, (0, 3.50, 0), Y, 0.32, 0.10, 0.12), box(Q, (0, 0.80, 0), (0.70, 0.07, 0.70), 0.03)]), axis=0)

    def coals(Q):
        d = np.min(np.stack([ell(Q, (0.62 * math.cos(q * 2.4) * (q / 11) ** 0.5, 4.12 + 0.12 * math.sin(q * 3.0), 0.62 * math.sin(q * 2.4) * (q / 11) ** 0.5), (0.26, 0.20, 0.24)) for q in range(12)]), axis=0)
        return np.minimum(d, disc(Q, (0, 4.0, 0), Y, 0.88, 0.06, 0.02)) + 0.03 * noise(Q, 7)
    go("brazier", [piece("glyph_stone", stone, 1700, 0.05, 0.2), piece("brass_trim", brass, 2200, 0.036, 0.15), piece("glow_melt", coals, 700, 0.045, 0.12)], ((0, 2.3, 0), 10.0, -28))

if want("forge_leaf"):
    # one leaf of the forge gate, 5.2 wide and 10 high, its foot at y = 0 and its opening edge towards +X
    span((-3.0, -0.3, -1.2), (3.0, 10.4, 1.2))

    def stone(Q):
        d = box(Q, (0, 5.0, 0), (2.60, 5.0, 0.52), 0.08)
        for s in (1, -1):
            d = smax(d, -box(Q, (0, 5.0, 0.62 * s), (2.12, 4.45, 0.17), 0.10), 0.04)
            for y in (1.55, 5.0, 8.45):
                d = np.minimum(d, box(Q, (0, y, 0.44 * s), (1.95, 1.42, 0.10), 0.08))
            d = np.minimum(d, np.minimum(hoop(Q, (0, 5.0, 0.52 * s), Z, 1.08, 0.13), hoop(Q, (0, 5.0, 0.52 * s), Z, 0.58, 0.09)))
            for y in (1.55, 8.45):
                d = np.minimum(d, np.min(np.stack([chain(Q, [(-1.5, y + o, 0.54 * s), (-0.75, y + o + 0.35, 0.54 * s), (0, y + o, 0.54 * s), (0.75, y + o + 0.35, 0.54 * s), (1.5, y + o, 0.54 * s)], [0.08] * 5, 0.02) for o in (-0.65, -0.15, 0.35)]), axis=0))
        return chipped(Q, d, 0.09, 0.9) + worn(Q, 0.025, 1.4)

    def brass(Q):
        d = np.full(len(Q), 1e9)
        for s in (1, -1):
            d = np.minimum(d, np.min(np.stack([box(Q, (0, y, 0.56 * s), (2.62, 0.17, 0.10), 0.05) for y in (3.28, 6.72)]), axis=0))
            teeth = np.min(np.stack([box(Q, (1.36 * math.cos(q), 5.0 + 1.36 * math.sin(q), 0.58 * s), (0.19, 0.19, 0.12), 0.04) for q in np.linspace(0, math.tau, 13)[:-1]]), axis=0)
            d = np.minimum(d, np.minimum(teeth, disc(Q, (0, 5.0, 0.52 * s), Z, 0.26, 0.14, 0.05)))
            d = np.minimum(d, studs([(x, y, 0.66 * s) for x in (-2.2, -1.1, 0.0, 1.1, 2.2) for y in (3.28, 6.72)], 0.11)(Q))
        return np.minimum(d, box(Q, (2.56, 5.0, 0), (0.10, 4.95, 0.56), 0.04))
    go("forge_leaf", [piece("glyph_stone", stone, 5200, 0.085, 0.3), piece("brass_trim", brass, 2600, 0.055, 0.2)], ((0, 5.0, 0), 20.0, -28))

if want("coral_spire"):
    # grown rather than built: a twist of pearl coral holding a light, 4.6 high
    span((-1.3, -0.3, -1.3), (1.3, 5.4, 1.3))

    def coral(Q):
        d = np.full(len(Q), 1e9)
        for k in range(3):
            q0 = k * math.tau / 3
            pts = [((0.52 - 0.075 * i) * math.cos(q0 + i * 0.62), 0.1 + i * 0.62, (0.52 - 0.075 * i) * math.sin(q0 + i * 0.62)) for i in range(6)]
            pts += [(0.36 * math.cos(q0 + 3.9), 3.75, 0.36 * math.sin(q0 + 3.9)), (0.50 * math.cos(q0 + 4.3), 4.35, 0.50 * math.sin(q0 + 4.3)), (0.30 * math.cos(q0 + 4.7), 4.90, 0.30 * math.sin(q0 + 4.7))]
            d = np.minimum(d, chain(Q, pts, [0.36, 0.33, 0.30, 0.27, 0.24, 0.21, 0.17, 0.12, 0.03], 0.10))
        foot = np.min(np.stack([ell(Q, (0.62 * math.cos(q), 0.10, 0.62 * math.sin(q)), (0.36, 0.24, 0.36)) for q in np.linspace(0, math.tau, 8)[:-1]]), axis=0)
        d = smin(d, foot, 0.18)
        return d + 0.022 * np.abs(noise(Q, 5.0)) + 0.012 * noise(Q, 11.0)
    go("coral_spire", [piece("rock_stone", coral, 4200, 0.046, 0.2), piece("brass_trim", lambda Q: np.min(np.stack([hoop(Q, (0, 0.52, 0), Y, 0.86, 0.055, 0.09), hoop(Q, (0, 3.10, 0), Y, 0.44, 0.05, 0.08), hoop(Q, (0, 4.2, 0), Y, 0.42, 0.035, 0.05)]), axis=0), 900, 0.034, 0.12), piece("glow_rune", lambda Q: ball(Q, (0, 4.22, 0), 0.30), 260, 0.05, 0.12)], ((0, 2.4, 0), 10.5, -28))
