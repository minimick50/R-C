"""Landmarks for the lands beyond the passes (assets/models/outlands/*.glb), a few for each world.  Fronts face +Z, feet at
y = 0 (Godot axes).  Anything that turns or lights up is a part of its own.

Run:  python outlands.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(bark_old=((0.34, 0.25, 0.17), 0.95, 0), planks_wood=((0.42, 0.28, 0.16), 0.8, 0), thatch_straw=((0.62, 0.5, 0.26), 0.95, 0), glow_warm=((1.0, 0.78, 0.42), 0.3, 0, 1.8), iron_cast=((0.27, 0.28, 0.31), 0.5, 0.7), paint_krell=((0.95, 0.71, 0.15), 0.42, 0.2),
      steel_part=((0.7, 0.72, 0.76), 0.28, 0.9), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), glow_red=((1.0, 0.32, 0.2), 0.3, 0, 3.0), stone_block=((0.62, 0.56, 0.48), 0.85, 0), brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), glow_cool=((0.45, 0.88, 1.0), 0.3, 0, 1.8),
      plaster_cream=((0.93, 0.87, 0.74), 0.8, 0), paint_red=((0.78, 0.24, 0.18), 0.45, 0.1), paint_blue=((0.2, 0.42, 0.62), 0.45, 0.1), canvas_sail=((0.9, 0.85, 0.74), 0.9, 0), glass_green=((0.3, 0.75, 0.6), 0.1, 0.1), rock_basalt=((0.17, 0.14, 0.15), 0.95, 0),
      ice_pale=((0.72, 0.86, 0.96), 0.2, 0), rust_pipe=((0.48, 0.27, 0.17), 0.75, 0.3), cloth_red=((0.62, 0.16, 0.16), 0.85, 0), glow_rune=((0.6, 0.45, 1.0), 0.3, 0, 1.4))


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


# ------------------------------------------------------------------ Verdance: the Canopy
if want("great_tree"):
    # a trunk 32 high and 6 across, for decks to be built round; the crowns are planted on its boughs by the game
    span((-13, -3.0, -13), (13, 36, 13))
    rng = np.random.default_rng(5)
    ROOTS = [(k * math.pi / 4.5 + rng.uniform(-0.25, 0.25), rng.uniform(7.5, 11.0), rng.uniform(0.75, 1.15)) for k in range(9)]
    BOUGHS = [(k * math.tau / 5 + 0.3, 7.0 + (k % 3) * 1.1, 29.5 + (k % 2) * 2.6) for k in range(5)]

    def bark(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        tw = a + y * 0.035
        R = np.interp(y, [-3, 0, 2, 5, 12, 22, 28, 32], [6.4, 5.2, 4.1, 3.4, 3.0, 2.75, 2.7, 1.6])
        d = np.maximum(r - R - 0.26 * np.abs(np.sin(tw * 7)) - 0.14 * np.sin(tw * 19 + y * 0.5), y - 31.5)
        for b, q, w in ROOTS:
            c, s = math.cos(b), math.sin(b)
            d = smin(d, chain(Q, [(c * 2.4, 5.5, s * 2.4), (c * 4.2, 2.6, s * 4.2), (c * q * 0.72, 0.9, s * q * 0.72), (c * q, -1.2, s * q)], [w * 1.25, w * 1.1, w * 0.85, w * 0.6], 0.6), 0.9)
        for b, q, h in BOUGHS:
            c, s = math.cos(b), math.sin(b)
            d = smin(d, chain(Q, [(c * 1.2, 24.0, s * 1.2), (c * 3.6, 27.2, s * 3.6), (c * q, h, s * q)], [1.5, 1.15, 0.72], 0.6), 0.8)
        return (d + 0.13 * noise(Q, 0.9) + 0.07 * noise(Q, 2.2)) * 0.8

    def fungus(Q):
        out = []
        for b, h, w in ((0.5, 6.5, 1.0), (0.9, 7.6, 0.75), (2.6, 9.2, 0.9), (3.0, 8.3, 0.7), (4.4, 6.9, 1.1), (4.9, 8.0, 0.8), (1.9, 16.0, 0.8), (5.6, 15.2, 0.9)):
            c, s = math.cos(b), math.sin(b)
            out.append(ell(Q, (c * 3.5, h, s * 3.5), (w, 0.20, w)))
        return least(*out)
    go("great_tree", [["body", (0, 0, 0), [piece("bark_old", bark, 6500, 0.24, 0.8), piece("glow_warm", fungus, 700, 0.12, 0.4)]]], ((0, 15, 0), 58.0, -30), 3.0)

if want("tree_hut"):
    span((-4.2, -0.3, -4.2), (4.2, 7.4, 4.6))

    def walls(Q):
        r, a = polar(Q)
        d = np.maximum(r - 2.45 - 0.05 * np.abs(np.sin(a * 13)), np.maximum(-Q[:, 1], Q[:, 1] - 2.9))
        for y in (0.75, 1.5, 2.25):
            d = groove(d, Q[:, 1] - y, 0.035, 0.05)
        d = smax(d, -np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.72, np.hypot(Q[:, 0], np.maximum(Q[:, 1] - 1.35, 0)) - 0.72), 1.4 - Q[:, 2]), 0.05)
        w = fold(Q, 6)
        return smax(d, -np.maximum(np.maximum(np.hypot(w[:, 0], Q[:, 1] - 1.7) - 0.42, 1.9 - w[:, 2]), np.where(np.abs(a) < 0.6, 9.0, -9.0)), 0.04)

    def thatch(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        layers = 0.16 * np.abs((y * 1.15) % 1.0 - 0.0) + 0.05 * np.sin(a * 31 + np.floor(y * 1.15) * 2.0)
        R = np.interp(y, [2.45, 2.9, 4.2, 5.6, 6.4], [3.7, 3.35, 2.1, 0.9, 0.18])
        d = np.maximum(np.maximum(r - R - layers * 0.8, y - 6.4), 2.45 - y)
        inner = np.maximum(r - (R - 0.55), y - 5.2)
        return smax(d, -inner, 0.05) * 0.75

    def trim(Q):
        r, a = polar(Q)
        door = np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 0.72, np.hypot(Q[:, 0], np.maximum(Q[:, 1] - 1.35, 0)) - 0.72) - 0.08) - 0.09, np.maximum(np.abs(Q[:, 2] - 2.42) - 0.16, -Q[:, 1]))
        w = fold(Q, 6)
        rim = np.where(np.abs(a) < 0.6, 9.0, np.maximum(np.abs(np.hypot(w[:, 0], Q[:, 1] - 1.7) - 0.45) - 0.07, np.abs(w[:, 2] - 2.45) - 0.12))
        posts = cap(fold(Q, 6, math.pi / 6), (0, 0, 2.6), (0, 2.9, 2.62), 0.13)
        top = np.minimum(chain(Q, [(0, 6.2, 0), (0.05, 6.9, 0.1), (0.3, 7.2, 0.3)], [0.16, 0.11, 0.05], 0.05), smax(np.abs(r - 2.62) - 0.12, np.abs(Q[:, 1] - 0.12) - 0.14, 0.03))
        lamp = np.minimum(chain(Q, [(1.15, 2.3, 2.3), (1.3, 2.5, 2.9), (1.3, 2.2, 3.05)], [0.05, 0.045, 0.03], 0.02), hoop(Q, (1.3, 2.05, 3.05), Y, 0.17, 0.03))
        return least(door, rim, posts, top, lamp)
    go("tree_hut", [["body", (0, 0, 0), [piece("planks_wood", walls, 1900, 0.05, 0.16), piece("thatch_straw", thatch, 2400, 0.07, 0.22), piece("bark_old", trim, 2600, 0.04, 0.13), piece("glow_warm", lambda Q: least(np.where(np.abs(polar(Q)[1]) < 0.6, 9.0, np.maximum(np.hypot(fold(Q, 6)[:, 0], Q[:, 1] - 1.7) - 0.41, np.abs(fold(Q, 6)[:, 2] - 2.26) - 0.05)),
                     ell(Q, (1.3, 1.98, 3.05), (0.14, 0.2, 0.14)), np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.7, np.abs(Q[:, 1] - 1.0) - 1.0), np.abs(Q[:, 2] - 1.6) - 0.05)), 700, 0.045, 0.15)]]], ((0, 3.0, 0), 13.5, -28))

if want("saw_rig"):
    # a tracked engine with a great saw blade on a boom; the blade (part) spins about its own Z... the rig bites towards +Z
    span((-2.8, -0.1, -3.6), (2.8, 4.8, 6.4))

    def iron(Q):
        m = sym(Q)
        track = smax(box(m, (1.55, 0.62, -0.7), (0.42, 0.60, 2.35), 0.5), -box(m, (2.0, 0.62, -0.7), (0.12, 0.34, 1.75), 0.3), 0.04) + 0.05 * np.sign(np.sin((Q[:, 2] + Q[:, 1]) * 11)) * (np.abs(Q[:, 1] - 0.62) > 0.42)
        wheels = least(*[disc(m, (1.95, 0.60, z), X, 0.30, 0.10, 0.03) for z in (-2.2, -1.2, -0.2, 0.8)])
        boom = np.minimum(chain(m, [(0.55, 1.7, 0.6), (0.50, 2.7, 2.2), (0.34, 2.2, 4.0)], [0.20, 0.18, 0.15], 0.05), cap(m, (0.62, 1.5, 1.2), (0.45, 2.45, 2.5), 0.12))
        hub = np.minimum(cap(Q, (-0.5, 2.15, 4.15), (0.5, 2.15, 4.15), 0.26), disc(sym(Q), (0.42, 2.15, 4.15), X, 0.42, 0.06, 0.03))
        pipe = np.minimum(cap(m, (0.62, 2.6, -2.2), (0.62, 4.1, -2.35), 0.15), hoop(m, (0.62, 4.1, -2.35), Y, 0.15, 0.045))
        grill = np.maximum(box(Q, (0, 1.85, -2.75), (0.8, 0.5, 0.14), 0.05), np.abs((Q[:, 1] / 0.22) % 1.0 - 0.5) * 0.22 - 0.06)
        return least(track, wheels, boom, hub, pipe, grill)

    def yellow(Q):
        d = box(Q, (0, 1.75, -1.1), (1.15, 0.72, 1.6), 0.18)
        d = groove(groove(d, Q[:, 2] + 0.6, 0.03, 0.05), Q[:, 1] - 1.6, 0.03, 0.05)
        cab = smax(box(Q, (0, 2.85, -0.55), (0.85, 0.62, 0.72), 0.14), -box(Q, (0, 2.95, 0.1), (0.66, 0.36, 0.5), 0.06), 0.03)
        guard = smax(np.maximum(np.abs(np.hypot(Q[:, 1] - 2.15, Q[:, 2] - 4.15) - 1.62) - 0.06, np.abs(Q[:, 0]) - 0.24), 2.55 - Q[:, 1] + (Q[:, 2] - 4.15) * 0.3, 0.02)
        return least(d, cab, guard)

    def blade_(Q):
        r = np.hypot(Q[:, 1] - 2.15, Q[:, 2] - 4.15)
        a = np.arctan2(Q[:, 1] - 2.15, Q[:, 2] - 4.15)
        teeth = 1.42 + 0.16 * ((a * 18 / math.tau) % 1.0)
        d = np.maximum(r - teeth, np.abs(Q[:, 0]) - 0.045)
        return np.maximum(d, -(np.hypot(r - 0.85, (np.abs((a * 5 / math.tau) % 1.0 - 0.5)) * r * 1.25) - 0.2)) * 0.8
    go("saw_rig", [["body", (0, 0, 0), [piece("iron_cast", iron, 3600, 0.042, 0.14), piece("paint_krell", yellow, 1700, 0.045, 0.15), piece("glow_red", lambda Q: least(box(Q, (0, 2.95, 0.0), (0.62, 0.32, 0.06), 0.03), ball(Q, (0, 3.6, -0.6), 0.14)), 200, 0.04, 0.12)]],
                   ["blade", (0, 2.15, 4.15), [piece("steel_part", blade_, 1400, 0.03, 0.1)]]], ((0, 2.0, 1.2), 14.0, -48))

if want("shroom"):
    # a springy cap 4 across; the game stands it on a stem and squashes it when it is used
    span((-2.6, -1.2, -2.6), (2.6, 1.6, 2.6))

    def cap_(Q):
        r, a = polar(Q)
        d = ell(Q, (0, 0.05, 0), (2.05, 0.92, 2.05))
        return smax(d, -ell(Q, (0, -0.55, 0), (1.75, 0.75, 1.75)), 0.12)

    def gills(Q):
        r, a = polar(Q)
        return np.maximum(np.maximum(np.abs(np.sin(a * 16)) * r * 0.07 - 0.03, np.abs(Q[:, 1] + 0.02 + r * 0.05) - 0.22), np.maximum(r - 1.7, 0.4 - r))

    def dots(Q):
        out = []
        for k, (b, q, s) in enumerate(((0.2, 0.5, 0.34), (1.5, 1.05, 0.26), (2.7, 0.75, 0.3), (3.9, 1.2, 0.28), (4.9, 0.6, 0.24), (5.7, 1.35, 0.3), (0.9, 1.5, 0.22), (2.2, 1.55, 0.24), (3.3, 1.6, 0.2))):
            y = 0.05 + 0.92 * math.sqrt(max(0, 1 - (q / 2.05) ** 2))
            out.append(ell(Q, (math.cos(b) * q, y - 0.02, math.sin(b) * q), (s, 0.10, s)))
        return least(*out)
    go("shroom", [["body", (0, 0, 0), [piece("paint_red", cap_, 1300, 0.045, 0.15), piece("plaster_cream", gills, 900, 0.045, 0.15), piece("glow_warm", dots, 700, 0.03, 0.1)]]], ((0, 0, 0), 7.5, -20))

if want("bell"):
    # a storm bell in a wooden frame; the bell (part) swings about its yoke
    span((-1.9, -0.1, -1.4), (1.9, 3.9, 1.4))

    def frame(Q):
        m = sym(Q)
        legs = np.minimum(cap(m, (1.35, 0, 0.75), (1.18, 3.3, 0), 0.13, 0.11), cap(m, (1.35, 0, -0.75), (1.18, 3.3, 0), 0.13, 0.11))
        return least(legs, cap(Q, (-1.65, 3.38, 0), (1.65, 3.38, 0), 0.15), cap(m, (1.3, 0.9, 0.55), (1.3, 0.9, -0.55), 0.07), box(m, (1.36, 0.06, 0), (0.18, 0.07, 1.05), 0.04))

    def bell_(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        R = np.interp(y, [1.15, 1.30, 1.55, 2.2, 2.65, 2.9, 3.0], [0.98, 0.90, 0.74, 0.60, 0.50, 0.30, 0.05])
        d = np.maximum(r - R, np.maximum(1.15 - y, y - 3.0))
        d = smax(d, -np.maximum(r - (R - 0.12), y - 2.75), 0.03)
        for h in (1.62, 2.45):
            d = np.minimum(d, np.maximum(np.abs(r - np.interp(h, [1.15, 1.30, 1.55, 2.2, 2.65], [0.98, 0.90, 0.74, 0.60, 0.50])) - 0.05, np.abs(y - h) - 0.05))
        return np.minimum(d * 0.85, np.minimum(cap(Q, (0, 2.9, 0), (0, 3.35, 0), 0.10), np.minimum(cap(Q, (0, 2.7, 0), (0, 1.25, 0), 0.045), ball(Q, (0, 1.15, 0), 0.17))))
    go("bell", [["frame", (0, 0, 0), [piece("planks_wood", frame, 900, 0.035, 0.12)]], ["bell", (0, 3.35, 0), [piece("brass_gold", bell_, 1700, 0.03, 0.1)]]], ((0, 1.8, 0), 7.5, -30))
