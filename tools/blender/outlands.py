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
      bricks_red=((0.5, 0.26, 0.2), 0.9, 0), coral_pink=((0.95, 0.52, 0.48), 0.75, 0), glyph_stone=((0.62, 0.56, 0.48), 0.85, 0), copper_dome=((0.36, 0.58, 0.5), 0.55, 0.5), plates_steel=((0.42, 0.44, 0.48), 0.5, 0.5), ice_pale=((0.72, 0.86, 0.96), 0.2, 0), rust_pipe=((0.48, 0.27, 0.17), 0.75, 0.3), cloth_red=((0.62, 0.16, 0.16), 0.85, 0), glow_rune=((0.6, 0.45, 1.0), 0.3, 0, 1.4))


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

# ------------------------------------------------------------------ Tessaly: the Iron Whale
if want("icebreaker"):
    # 72 long, bow to +Z, the ice at y = 0.  A torn side at x > 0 leads into the hold (floor 1.2), a ramp from there comes up
    # through the hatch to the main deck (7.5), and an outside stair at x < 0 goes on to the bridge wings (12.5)
    span((-11, -7, -38), (11, 26, 39))

    def W(z, y):
        w = np.interp(z, [-36, -33, -26, -8, 12, 24, 31, 36], [5.4, 6.6, 7.6, 8.0, 7.8, 5.6, 2.8, 0.2])
        return w * np.interp(y, [-6.5, -5, -2, 2, 8], [0.25, 0.62, 0.9, 1.0, 1.05])

    def outer(Q, grow=0.0):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        top = np.interp(z, [18, 22, 36], [7.5, 10.0, 11.4])
        lean = np.where(z > 20, (y - 7.5) * 0.35, 0)
        return np.maximum(np.maximum(x - W(z - lean, y) - grow, np.maximum(-6.4 - y, y - top)), np.maximum(-36 - z, z - 36.5 - np.maximum(y, 0) * 0.12))

    def torn(Q):
        return np.maximum(np.hypot((Q[:, 2] - 3.0) / 1.15, Q[:, 1] - 1.6) - 3.3 - 0.9 * noise(Q, 0.75) - 0.35 * noise(Q, 2.0), 4.0 - Q[:, 0])

    def steel(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        d = outer(Q) * 0.8
        for k in (-28, -20, -12, -4, 4, 12, 20, 27):
            d = groove(d, z - k, 0.07, 0.07)
        d = groove(d, y - 3.4, 0.06, 0.07)
        hold = np.maximum(np.maximum(np.abs(x) - W(z, y) + 0.55, np.maximum(1.2 - y, y - 6.9)), np.maximum(-9.5 - z, z - 19.5))
        d = smax(d, -hold, 0.1)
        hatch = box(Q, (-2.4, 7.5, 3.9), (2.4, 1.4, 4.2), 0.2)
        d = smax(d, -hatch, 0.08)
        d = smax(d, -torn(Q), 0.12)
        well_ = np.maximum(np.maximum(np.abs(x) - W(z, y) + 0.3, 7.5 - y), np.maximum(-35.4 - z, z - 21.0))
        d = np.maximum(d, -well_)
        # bulwarks
        bul = np.maximum(np.maximum(np.abs(np.abs(x) - W(z, np.full_like(y, 8.0)) + 0.14) - 0.14, np.abs(y - 8.1) - 0.7), np.maximum(-35.8 - z, z - 21.5))
        ramp = np.maximum(np.maximum(np.abs(x + 2.6) - 1.5, np.abs(y - (1.2 + (z + 7.0) * 0.43)) - 0.22), np.maximum(-7.2 - z, z - 8.0))
        return least(d, bul, ramp)

    def house(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        low = box(Q, (0, 10.0, -20), (5.0, 2.5, 7.4), 0.25)
        low = smax(low, -np.maximum(np.maximum(np.abs(y - 10.4) - 0.45, np.abs((z / 2.4) % 1.0 - 0.5) * 2.4 - 0.45), np.maximum(4.7 - np.abs(x), np.abs(z + 20) - 6.4)), 0.04)
        wing = box(Q, (0, 12.4, -20), (6.9, 0.18, 7.6), 0.08)
        top = box(Q, (0, 14.2, -17.6), (4.0, 1.75, 3.0), 0.3)
        top = smax(top, -np.maximum(np.maximum(np.abs(y - 14.7) - 0.6, np.abs((x / 1.5) % 1.0 - 0.5) * 1.5 - 0.6), np.maximum(-15.0 - z, np.abs(x) - 3.7)), 0.05)
        cap_ = box(Q, (0, 16.1, -17.6), (4.5, 0.2, 3.5), 0.1)
        stair = np.maximum(np.maximum(np.abs(x + 6.1) - 0.85, np.abs(y - (7.5 + (-8.0 - z) * 0.40)) - 0.2), np.maximum(-20.6 - z, z + 7.8))
        return least(low, wing, top, cap_, stair)

    def red(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        band = smax(np.abs(outer(Q)) - 0.2, np.maximum(y + 0.2, -6.3 - y), 0.03) * 0.8
        band = smax(band, -torn(Q), 0.1)
        fun = smax(np.maximum(np.hypot(x, (z + 25.0) / 1.25) - 1.75, np.abs(y - 16.0) - 3.8), -np.maximum(np.hypot(x, (z + 25.0) / 1.25) - 1.4, 17.5 - y), 0.05)
        return np.minimum(band, fun)

    def iron(Q):
        m = sym(Q)
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        mast = np.minimum(cap(Q, (0, 7.5, 15.5), (0, 23.5, 15.5), 0.34, 0.20), np.minimum(cap(Q, (0, 10.0, 15.5), (-3.4, 19.5, 7.0), 0.20, 0.13), cap(Q, (-3.2, 19.5, 15.5), (3.2, 19.5, 15.5), 0.14)))
        stays = least(cap(m, (0, 22.5, 15.5), (5.6, 8.4, 20.5), 0.05), cap(m, (0, 22.5, 15.5), (7.2, 8.4, 8.0), 0.05), cap(Q, (0, 23.0, 15.5), (0, 11.6, 34.0), 0.05), cap(Q, (0, 22.8, 15.5), (0, 16.4, -15.0), 0.05))
        bands = least(*[smax(np.abs(np.hypot(x, (z + 25.0) / 1.25) - 1.8) - 0.12, np.abs(y - h) - 0.16, 0.04) for h in (13.0, 19.4)])
        rail = np.minimum(np.maximum(np.maximum(np.abs(np.maximum(np.abs(x) - 6.8, np.abs(z + 20) - 7.5)) - 0.06, np.abs(y - 13.5) - 0.06), -np.maximum(np.abs(x + 6.1) - 0.9, np.abs(z + 20.4) - 9)), least(*[cap(m, (6.8, 12.4, k), (6.8, 13.5, k), 0.05) for k in (-27.4, -24.4, -21.4, -18.4, -15.4, -12.6)]))
        winch = np.minimum(groove(disc(sym(Q), (0.9, 8.5, 19.0), X, 0.85, 0.75, 0.1), m[:, 0] - 0.9, 0.08, 0.15), box(Q, (0, 7.9, 19.0), (2.0, 0.4, 1.0), 0.1))
        anc = np.minimum(np.minimum(cap(m, (3.7, 6.8, 29.6), (3.5, 3.8, 30.2), 0.22), chain(m, [(2.9, 4.6, 31.6), (3.5, 3.6, 30.3), (4.2, 4.6, 28.8)], [0.12, 0.26, 0.12], 0.08)), hoop(m, (3.75, 7.0, 29.5), X, 0.34, 0.09))
        vents = least(*[np.minimum(cap(Q, (sx, 7.5, kz), (sx, 9.4, kz), 0.38), ell(Q, (sx, 9.6, kz + 0.35), (0.6, 0.55, 0.7))) for sx, kz in ((5.2, -6.0), (-5.2, 14.0), (5.2, 13.0))])
        return least(mast, stays, bands, rail, winch, anc, vents)

    def lit(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        a = np.maximum(np.maximum(np.abs(y - 10.4) - 0.43, np.abs((z / 2.4) % 1.0 - 0.5) * 2.4 - 0.43), np.maximum(np.abs(np.abs(x) - 4.62) - 0.06, np.abs(z + 20) - 6.4))
        b = np.maximum(np.maximum(np.abs(y - 14.7) - 0.58, np.abs((x / 1.5) % 1.0 - 0.5) * 1.5 - 0.58), np.maximum(np.abs(z + 14.92) - 0.06, np.abs(x) - 3.7))
        c = np.maximum(np.hypot(y - 5.2, (z / 4.0 % 1.0 - 0.5) * 4.0) - 0.32, np.maximum(np.abs(np.abs(x) - W(z, y) + 0.0) - 0.12, np.maximum(np.abs(z + 2) - 26, np.where((np.abs(z - 3) < 6) & (x > 0), 9.0, -9.0))))
        return least(a, b, c)
    go("icebreaker", [["body", (0, 0, 0), [piece("plates_steel", steel, 9000, 0.21, 0.8), piece("plaster_cream", house, 3600, 0.15, 0.5), piece("paint_red", red, 2600, 0.18, 0.6), piece("iron_cast", iron, 6000, 0.11, 0.35), piece("glow_warm", lit, 1200, 0.11, 0.35)]]], ((0, 6, 0), 92.0, -52), 5.0)

if want("ice_block"):
    span((-1.5, -0.2, -1.4), (1.5, 2.2, 1.4))

    def ice_(Q):
        d = box(Q, (0, 0.85, 0), (1.0, 0.85, 0.85), 0.12) + 0.10 * noise(Q, 1.7) + 0.04 * noise(Q, 4.5)
        return smax(d, (Q[:, 0] * 0.5 + (Q[:, 1] - 0.85) * 0.8 + Q[:, 2] * 0.3) - 0.95, 0.05)
    go("ice_block", [["body", (0, 0, 0), [piece("ice_pale", ice_, 900, 0.045, 0.14)]]], ((0, 0.8, 0), 5.5, -30))

# ------------------------------------------------------------------ Solenne: the Drowned City
if want("sun_temple"):
    # three steps 34 wide at the foot; the stair climbs from z = 25 to a door at z = 9.5 on the second step (y = 6)
    span((-18.5, -1.0, -18.5), (18.5, 22.5, 27))

    def stone(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        a = np.maximum(x, np.abs(z))
        l1 = np.maximum(a - 17 + y * 0.10, np.maximum(-1 - y, y - 3.0))
        l2 = np.maximum(a - 13 + (y - 3) * 0.10, np.maximum(2.5 - y, y - 6.0))
        l3 = np.maximum(a - 9.6 + (y - 6) * 0.12, np.maximum(5.5 - y, y - 14.0))
        l4 = np.maximum(a - 6.6 + (y - 14) * 0.12, np.maximum(13.5 - y, y - 16.6))
        d = least(l1, l2, l3, l4)
        for h in (1.5, 4.5, 8.0, 10.0, 12.0):
            d = groove(d, y - h, 0.06, 0.09)
        d = groove(d, np.where(y < 14, np.abs((np.where(x > np.abs(z), z, Q[:, 0]) / 2.6 + np.floor(y / 1.5) * 0.5) % 1.0 - 0.5) * 2.6, 9.0), 0.05, 0.07)
        room = np.maximum(np.maximum(x - 7.2, np.abs(z) - 7.2), np.maximum(6.0 - y, y - 12.6))
        door = np.maximum(np.maximum(x - 2.1, y - 11.2), np.maximum(6.0 - y, 6.0 - z))
        d = smax(smax(d, -room, 0.1), -door, 0.08)
        st = np.maximum(x - 3.6, np.maximum(y - np.floor((25.4 - z) / 0.62) * 0.257, np.maximum(9.0 - z, -1 - y)))
        side = np.maximum(np.abs(x - 4.2) - 0.75, np.maximum(y - (25.6 - z) * 0.415 - 0.8, np.maximum(9.0 - z, np.maximum(z - 26.2, -1 - y))))
        cols = cap(np.stack([x, y, z], axis=1), (5.4, 6, 11.2), (5.4, 12.4, 11.2), 0.72, 0.6)
        lint = box(Q, (0, 12.9, 10.9), (6.8, 0.55, 1.4), 0.12)
        return least(d, st * 0.8, side * 0.8, cols, lint)

    def brass(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        fr = np.maximum(np.maximum(np.abs(np.maximum(x - 2.1, y - 11.2)) - 0.22, 6.0 - y), np.abs(z - 9.35) - 0.3)
        P = Q - V(0, 19.2, 3.0)
        r, a = np.hypot(P[:, 0], P[:, 1]), np.arctan2(P[:, 0], P[:, 1])
        ring = np.maximum(np.abs(r - 2.0) - 0.28, np.abs(P[:, 2]) - 0.3)
        rays = np.maximum(np.maximum(np.abs(np.sin(a * 6)) * r - 0.42 * np.clip(1 - (r - 2.2) / 1.6, 0.05, 1), np.abs(r - 2.8) - 0.75), np.abs(P[:, 2]) - 0.2)
        stem = cap(Q, (0, 16.5, 3.0), (0, 17.2, 3.0), 0.5)
        caps = least(*[np.maximum(np.hypot(x - 5.4, z - 11.2) - 0.95, np.abs(y - h) - 0.2) for h in (6.3, 12.1)])
        trim = np.maximum(np.abs(np.maximum(x, np.abs(z)) - 8.72) - 0.16, np.abs(y - 13.4) - 0.3)
        return least(fr, ring, rays, stem, caps, trim)
    go("sun_temple", [["body", (0, 0, 0), [piece("stone_block", stone, 8000, 0.17, 0.6), piece("brass_gold", brass, 3200, 0.11, 0.35)]], ["lens", (0, 19.2, 3.0), [piece("glow_warm", lambda Q: ell(Q, (0, 19.2, 3.0), (1.72, 1.72, 0.4)), 300, 0.12, 0.4)]],
                      ["door", (0, 6, 8.6), [piece("brass_gold", lambda Q: groove(groove(box(Q, (0, 8.6, 8.6), (2.08, 2.6, 0.3), 0.06), Q[:, 0], 0.05, 0.12), np.abs(np.hypot(Q[:, 0], Q[:, 1] - 8.6) - 1.3), 0.07, 0.12), 900, 0.07, 0.25)]]], ((0, 8.5, 3), 58.0, -30), 3.0)

if want("sun_mirror"):
    # a two-sided mirror on a turning head; the beam passes at y = 2.2
    span((-1.9, -0.1, -1.9), (1.9, 4.2, 1.9))

    def stone(Q):
        t = fold(Q, 8)
        d = np.maximum(t[:, 2] - np.interp(Q[:, 1], [0, 0.25, 0.3, 0.55, 0.6, 0.95], [1.35, 1.3, 1.05, 1.0, 0.72, 0.62]), np.maximum(-Q[:, 1], Q[:, 1] - 0.95))
        return d

    def brass(Q):
        P = Q - V(0, 2.2, 0)
        r = np.hypot(P[:, 0], P[:, 1])
        ring = np.maximum(np.abs(r - 1.36) - 0.12, np.abs(P[:, 2]) - 0.13)
        fork = np.minimum(chain(sym(Q), [(0, 1.0, 0), (0.9, 1.05, 0), (1.62, 1.6, 0), (1.62, 2.2, 0)], [0.16, 0.14, 0.12, 0.12], 0.06), disc(sym(Q), (1.6, 2.2, 0), X, 0.24, 0.16, 0.03))
        a = np.arctan2(P[:, 0], P[:, 1])
        rays = np.maximum(np.maximum(np.abs(np.sin(a * 4)) * r - 0.12, np.abs(r - 1.62) - 0.18), np.maximum(np.abs(P[:, 2]) - 0.07, np.where(P[:, 1] < 0.4, 9.0, -9.0)))
        return least(ring, fork, rays, disc(Q, (0, 1.0, 0), Y, 0.5, 0.1, 0.03))
    go("sun_mirror", [["body", (0, 0, 0), [piece("stone_block", stone, 700, 0.045, 0.15)]], ["mirror", (0, 1.0, 0), [piece("brass_gold", brass, 2400, 0.03, 0.1), piece("steel_part", lambda Q: ell(Q, (0, 2.2, 0), (1.28, 1.28, 0.07)), 400, 0.035, 0.12)]]], ((0, 1.9, 0), 8.0, -30))

# ------------------------------------------------------------------ Embrys: the Glassworks
if want("glass_furnace"):
    # a beehive kiln 11 high; its mouth looks to +Z, bellows at -X
    span((-9.0, -0.3, -6.6), (6.8, 15.5, 7.4))

    def brick(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        R = np.interp(y, [0, 1.0, 3.5, 6.0, 8.0, 9.4, 10.2], [5.7, 5.6, 5.3, 4.4, 3.0, 1.9, 1.7])
        d = np.maximum(r - R - 0.05 * np.sin(a * 34 + np.floor(y / 0.5) * 3.1), np.maximum(-y, y - 14.2))
        R2 = np.where(y > 9.6, 1.7 - (y - 9.6) * 0.05, R)
        d = np.maximum(r - R2 - 0.05 * np.sin(a * 34 + np.floor(y / 0.5) * 3.1), np.maximum(-y, y - 14.2))
        for h in np.arange(0.5, 14, 0.5):
            d = groove(d, y - h, 0.03, 0.04)
        mouth = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.7, np.hypot(Q[:, 0], np.maximum(y - 2.2, 0)) - 1.7), np.maximum(0.7 - y, 2.0 - Q[:, 2]))
        ports = np.where(np.abs(a) > 0.7, np.maximum(np.hypot(fold(Q, 6)[:, 0], y - 2.6) - 0.62, 3.6 - fold(Q, 6)[:, 2]), 9.0)
        d = smax(smax(d, -mouth, 0.08), -ports, 0.05)
        return smax(d, -np.maximum(r - 1.1, 11.5 - y), 0.05) * 0.85

    def iron(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        hoops = least(*[smax(np.abs(r - q) - 0.24, np.abs(y - h) - 0.26, 0.07) for h, q in ((1.6, 5.62), (4.6, 4.98), (9.7, 1.86), (13.8, 1.6))])
        arch = np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 1.7, np.hypot(Q[:, 0], np.maximum(y - 2.2, 0)) - 1.7) - 0.18) - 0.2, np.maximum(np.abs(Q[:, 2] - 5.4) - 0.45, 0.2 - y))
        shelf = box(Q, (0, 0.62, 6.0), (2.4, 0.14, 1.0), 0.05)
        noz = cap(Q, (-6.4, 1.6, 0.4), (-5.0, 1.6, 0.2), 0.22, 0.34)
        fr = least(cap(Q, (-8.4, 0, -1.4), (-8.4, 4.4, -1.4), 0.16), cap(Q, (-8.4, 0, 2.2), (-8.4, 4.4, 2.2), 0.16), cap(Q, (-8.4, 4.3, -1.6), (-8.4, 4.3, 2.4), 0.15), cap(Q, (-8.4, 4.3, 0.4), (-6.6, 3.2, 0.4), 0.10))
        return least(hoops, arch, shelf, noz, fr)

    def bellows(Q):
        P = Q - V(-7.4, 1.8, 0.4)
        k = np.clip((P[:, 0] + 1.3) / 2.6, 0, 1)
        w = 1.5 - 1.15 * k
        folds = 0.09 * np.abs(np.sin(P[:, 0] * 7))
        return np.maximum(np.maximum(np.abs(P[:, 2]) - w, np.abs(P[:, 1]) - w * 0.85 + folds), np.abs(P[:, 0]) - 1.3) * 0.7
    go("glass_furnace", [["body", (0, 0, 0), [piece("rust_pipe", brick, 5200, 0.10, 0.34), piece("iron_cast", iron, 5000, 0.075, 0.25), piece("cloth_red", bellows, 700, 0.06, 0.2)]], ["fire", (0, 0, 0), [piece("glow_warm", lambda Q: np.minimum(np.maximum(np.hypot(Q[:, 0], np.maximum(Q[:, 1] - 2.2, 0)) - 1.68, np.maximum(np.abs(Q[:, 2] - 3.2) - 0.15, np.maximum(0.7 - Q[:, 1], np.abs(Q[:, 0]) - 1.68))),
                         np.where(np.abs(polar(Q)[1]) > 0.7, np.maximum(np.hypot(fold(Q, 6)[:, 0], Q[:, 1] - 2.6) - 0.6, np.abs(fold(Q, 6)[:, 2] - 4.6) - 0.08), 9.0)), 500, 0.08, 0.25)]]], ((0, 6, 0), 30.0, -28), 1.8)

if want("slag_bucket"):
    # a cable bucket with a steel lid to ride on: the lid is at y = 0, the wheels run on a cable at y = 5.4
    span((-2.6, -2.6, -2.6), (2.6, 6.2, 2.6))

    def iron(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        tub = np.maximum(r - np.interp(y, [-2.3, -1.9, -0.3, 0.0], [1.1, 1.45, 1.95, 2.0]), np.maximum(-2.3 - y, y))
        tub = groove(tub, y + 0.9, 0.04, 0.06)
        yoke = np.minimum(chain(sym(Q), [(2.05, -0.5, 0), (2.15, 1.5, 0), (1.5, 3.6, 0), (0.0, 4.7, 0)], [0.17, 0.15, 0.14, 0.15], 0.06), disc(sym(Q), (2.05, -0.5, 0), X, 0.36, 0.14, 0.04))
        whl = np.minimum(least(*[groove(disc(Q, (0, 5.4, k), X, 0.42, 0.16, 0.04), Q[:, 0], 0.05, 0.1) for k in (-0.7, 0.7)]), box(Q, (0, 5.05, 0), (0.12, 0.4, 0.95), 0.05))
        return least(tub, yoke, whl)
    go("slag_bucket", [["body", (0, 0, 0), [piece("iron_cast", iron, 2400, 0.045, 0.15), piece("paint_krell", lambda Q: np.maximum(np.abs(polar(Q)[0] - 1.98) - 0.09, np.abs(Q[:, 1] + 0.16) - 0.18), 400, 0.045, 0.15), piece("glow_warm", lambda Q: np.where(np.abs(np.sin(polar(Q)[1] * 4)) < 0.9, np.maximum(np.abs(polar(Q)[0] - 1.72) - 0.10, np.abs(Q[:, 1] + 1.3) - 0.2), 9.0), 300, 0.045, 0.15)]]], ((0, 1.2, 0), 11.5, -30))

if want("phoenix"):
    # a bird of glass seven metres high with its wings up, on a stone foot
    span((-6.6, -0.2, -3.6), (6.6, 9.4, 3.6))

    def glass(Q):
        m = sym(Q)
        body = smin(ell(Q, (0, 3.6, 0), (0.95, 1.6, 0.85)), chain(Q, [(0, 4.8, 0.1), (0, 5.9, 0.35), (0, 6.5, 0.75)], [0.6, 0.38, 0.36], 0.3), 0.4)
        beak, _ = blade(Q, [(0, 6.5, 0.95), (0, 6.4, 1.5), (0, 6.2, 1.8)], [0.18, 0.11, 0.02], [0.14, 0.08, 0.02], (0, 1, 0))
        out = [body, beak]
        for k in range(7):
            a = 0.35 + k * 0.17
            L = 5.6 - abs(k - 3) * 0.45
            b, _ = blade(m, [(0.6, 4.4 - k * 0.12, -0.1), (0.6 + math.sin(a) * L * 0.55, 4.4 + math.cos(a) * L * 0.62, -0.35), (0.6 + math.sin(a) * L, 4.2 + math.cos(a) * L * 0.92, -0.2)], [0.42, 0.46, 0.05], [0.13, 0.11, 0.04], (0, 0.2, 1))
            out.append(b)
        for k in range(5):
            x = (k - 2) * 0.42
            b, _ = blade(Q, [(x * 0.5, 2.6, -0.4), (x * 1.6, 1.4, -1.6), (x * 2.6, 0.75, -3.1)], [0.26, 0.32, 0.05], [0.11, 0.10, 0.04], (0, 1, 0.3))
            out.append(b)
        for k in range(3):
            b, _ = blade(Q, [(0, 6.75, 0.4), (0, 7.3 + k * 0.2, -0.1 - k * 0.25), (0, 7.7 + k * 0.15, -0.7 - k * 0.4)], [0.12, 0.14, 0.03], [0.06, 0.05, 0.02], (1, 0, 0))
            out.append(b)
        return least(*out)
    go("phoenix", [["foot", (0, 0, 0), [piece("rock_basalt", lambda Q: np.minimum(np.maximum(fold(Q, 7)[:, 2] - np.interp(Q[:, 1], [0, 0.6, 0.65, 1.3], [1.9, 1.7, 1.3, 1.1]), np.maximum(-Q[:, 1], Q[:, 1] - 1.3)), cap(sym(Q), (0.35, 1.2, 0), (0.4, 2.4, 0), 0.16)), 700, 0.06, 0.2)]], ["glass", (0, 0, 0), [piece("glow_red", glass, 4200, 0.055, 0.18)]]], ((0, 4.4, 0), 17.0, -25))

# ------------------------------------------------------------------ Oriel: the Shoals
if want("lighthouse"):
    # 26 high, 5 across at the gallery (y = 19); the stair winds round the outside and is laid by the game
    span((-5.6, -1.0, -5.6), (5.6, 28.5, 5.6))

    def Rl(y):
        return np.interp(y, [-1, 0, 1.4, 1.5, 18.4], [4.6, 4.5, 4.2, 3.7, 2.35])

    def white(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        d = np.maximum(r - Rl(y), np.maximum(-1 - y, y - 18.5))
        for h in np.arange(1.5, 18, 2.4):
            d = groove(d, y - h, 0.04, 0.05)
        for k, h in ((0.0, 4.0), (2.1, 8.0), (4.2, 12.0), (0.9, 15.4)):
            t = np.stack([Q[:, 0] * math.cos(k) - Q[:, 2] * math.sin(k), Q[:, 1], Q[:, 0] * math.sin(k) + Q[:, 2] * math.cos(k)], axis=1)
            d = smax(d, -np.maximum(np.maximum(np.abs(t[:, 0]) - 0.42, np.abs(y - h) - 0.75), Rl(np.float64(h)) - 0.35 - t[:, 2]), 0.03)
        return d

    def red(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        bands = least(*[np.maximum(np.abs(r - Rl(y) + 0.08) - 0.2, np.abs(y - h) - 1.15) for h in (5.2, 10.0, 14.8)])
        dome = np.maximum(r - np.interp(y, [23.3, 23.6, 24.6, 25.4, 25.8], [2.85, 2.6, 1.8, 0.8, 0.2]), np.maximum(23.2 - y, y - 25.8)) * 0.8
        return np.minimum(bands, dome)

    def iron(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        deck = np.maximum(r - np.interp(y, [18.3, 18.7, 19.0], [2.5, 3.7, 3.9]), np.maximum(18.3 - y, y - 19.0))
        t = fold(Q, 12)
        rail = np.minimum(np.maximum(np.abs(r - 3.75) - 0.05, np.abs(np.abs(y - 19.75) - 0.35) - 0.05), cap(t, (0, 19, 3.75), (0, 20.15, 3.75), 0.05))
        bars = np.minimum(cap(fold(Q, 8), (0, 19, 2.1), (0, 23.5, 2.1), 0.09), np.maximum(np.abs(r - 2.1) - 0.07, np.abs(y - 21.2) - 0.07))
        top = np.minimum(cap(Q, (0, 25.7, 0), (0, 27.8, 0), 0.10, 0.03), ball(Q, (0, 26.2, 0), 0.28))
        base = np.maximum(r - 2.3, np.abs(y - 19.3) - 0.35)
        return least(deck, rail, bars, top, base)
    go("lighthouse", [["body", (0, 0, 0), [piece("plaster_cream", white, 2600, 0.09, 0.3), piece("paint_red", red, 3000, 0.08, 0.28), piece("iron_cast", iron, 4200, 0.055, 0.18), piece("glow_warm", lambda Q: least(*[np.maximum(np.maximum(np.abs(Q[:, 0] * math.cos(k) - Q[:, 2] * math.sin(k)) - 0.4, np.abs(Q[:, 1] - h) - 0.72), np.abs(Q[:, 0] * math.sin(k) + Q[:, 2] * math.cos(k) - float(Rl(np.float64(h))) + 0.28) - 0.06) for k, h in ((0.0, 4.0), (2.1, 8.0), (4.2, 12.0), (0.9, 15.4))]), 200, 0.08, 0.25)]],
                      ["lamp", (0, 21.4, 0), [piece("glass_green", lambda Q: np.maximum(np.hypot(Q[:, 0], Q[:, 2]) - 1.05 - 0.12 * np.abs(np.sin((Q[:, 1] - 21.4) * 6)), np.abs(Q[:, 1] - 21.4) - 1.5), 700, 0.07, 0.22)]]], ((0, 12.5, 0), 44.0, -25), 2.0)

if want("shipwreck"):
    # the ribs and half the planks of a wooden ship 30 long, lying over on its side; the hold opens to +X
    span((-8.5, -3.2, -17), (8.5, 12.5, 18))
    T = math.radians(24)

    def lay(Q):
        return np.stack([Q[:, 0] * math.cos(T) + Q[:, 1] * math.sin(T), -Q[:, 0] * math.sin(T) + Q[:, 1] * math.cos(T), Q[:, 2]], axis=1)

    def hull_(P):
        z, y, x = P[:, 2], P[:, 1], np.abs(P[:, 0])
        w = np.interp(z, [-15.5, -12, -4, 6, 12, 16], [2.6, 3.9, 4.6, 4.3, 2.6, 0.1])
        low = np.interp(z, [-15.5, -10, 8, 16], [-0.6, -2.0, -2.0, 1.6])
        k = np.clip((y - low) / 5.4, 0, 1)
        return np.maximum(np.maximum(x - w * k ** 0.45, low - y), np.maximum(np.abs(z) - 16, y - np.interp(z, [-16, -10, 6, 16], [6.6, 4.4, 4.2, 6.0])))

    def planks(Q):
        P = lay(Q)
        d = hull_(P)
        s = np.maximum(d, -(d + 0.26))
        gone = np.maximum(np.hypot((P[:, 2] - 1.5) / 5.0, (P[:, 1] - 1.6) / 2.6) - 1.0 - 0.25 * noise(Q, 0.7), 1.2 - P[:, 0])
        gone2 = np.maximum(np.hypot((P[:, 2] - 7.0) / 3.0, (P[:, 1] - 2.6) / 1.6) - 1.0 - 0.3 * noise(Q, 0.9), P[:, 0] + 1.2)
        s = np.maximum(np.maximum(s, -gone * 2.0), -gone2 * 1.2)
        s = groove(s, np.abs((P[:, 1] / 0.6) % 1.0 - 0.5) * 0.6, 0.03, 0.05)
        deck = np.maximum(np.maximum(d + 0.2, np.abs(P[:, 1] - 3.4) - 0.12), -np.maximum(np.abs(P[:, 2] - 2.0) - 4.4, 0.4 - P[:, 0]))
        return np.minimum(s, deck) * 0.85

    def ribs(Q):
        P = lay(Q)
        d = hull_(P)
        r = np.maximum(np.maximum(np.abs(d + 0.35) - 0.2, np.abs((P[:, 2] / 2.0) % 1.0 - 0.5) * 2.0 - 0.17), np.abs(P[:, 2]) - 15)
        keel = np.maximum(np.maximum(np.abs(P[:, 0]) - 0.24, np.abs(P[:, 1] - np.interp(P[:, 2], [-15.5, -10, 8, 16.5], [-0.6, -2.0, -2.0, 1.8])) - 0.36), np.abs(P[:, 2]) - 16.6)
        mast = cap(P, (0, -1.8, 4.0), (0.3, 11.2, 3.2), 0.36, 0.26)
        yard = cap(P, (-3.6, 8.6, 3.6), (3.2, 9.4, 3.2), 0.17, 0.12)
        spr = cap(P, (0, 5.4, 14.6), (0, 7.4, 19.0), 0.24, 0.12)
        return least(r, keel, mast, yard, spr)
    go("shipwreck", [["body", (0, 0, 0), [piece("planks_wood", planks, 6500, 0.11, 0.4), piece("bark_old", ribs, 4200, 0.10, 0.32)]]], ((0, 3, 0), 42.0, -62), 2.0)

if want("giant_shell"):
    span((-3.4, -0.6, -3.6), (3.4, 5.6, 3.6))

    def shell_(Q):
        P = Q - V(0, 2.0, -0.4)
        out = []
        for k in range(26):
            t = k / 25.0
            a = t * 2.6 * math.tau
            r = 2.3 * (1 - t) ** 1.25 + 0.05
            y = 2.9 * t ** 0.9 - 0.7
            c = V(math.cos(a) * r * 0.62, y, math.sin(a) * r * 0.62)
            out.append(ball(P, c, r * 0.86))
        d = out[0]
        for o in out[1:]:
            d = smin(d, o, 0.22)
        a = np.arctan2(P[:, 2], P[:, 0])
        d = d + 0.05 * np.sin(a * 22 + P[:, 1] * 6)
        return smax(d, -ell(P, (2.5, -0.9, 0.6), (1.7, 1.15, 1.5)), 0.1)
    go("giant_shell", [["body", (0, 0, 0), [piece("plaster_cream", shell_, 3000, 0.06, 0.2)]]], ((0, 2.0, 0), 12.5, -40))

# ------------------------------------------------------------------ Kaldra: the Boneyard
if want("builder_ring"):
    # a ring 52 across, standing up in the XY plane about its own middle; runes are a part of their own
    span((-28.5, -28.5, -3.4), (28.5, 28.5, 3.4))

    def polar2(Q):
        return np.hypot(Q[:, 0], Q[:, 1]), np.arctan2(Q[:, 0], Q[:, 1])

    def stone(Q):
        r, a = polar2(Q)
        z = Q[:, 2]
        d = smax(np.abs(r - 24.0) - 2.3, np.abs(z) - 1.9, 0.25)
        k = (a * 24 / math.tau) % 1.0 - 0.5
        d = groove(d, k * math.tau / 24 * r, 0.12, 0.22)
        d = smax(d, -np.maximum(np.maximum(np.abs(k) * math.tau / 24 * r - 1.7, np.abs(r - 24.0) - 1.1), 1.72 - np.abs(z)), 0.06)
        big = (a * 8 / math.tau) % 1.0 - 0.5
        blk = smax(np.maximum(np.abs(big) * math.tau / 8 * r - 1.6, np.abs(r - 24.2) - 3.1), np.abs(z) - 2.5, 0.2)
        return np.minimum(d, blk)

    def brass(Q):
        r, a = polar2(Q)
        z = Q[:, 2]
        inner = np.maximum(np.abs(r - 21.55) - 0.32, np.abs(z) - 1.5)
        outer_ = np.maximum(np.abs(r - 26.4) - 0.28, np.abs(z) - 1.2)
        big = (a * 8 / math.tau) % 1.0 - 0.5
        caps = np.maximum(np.maximum(np.abs(big) * math.tau / 8 * r - 0.9, np.abs(np.abs(r - 24.2) - 3.1) - 0.35), np.abs(z) - 1.7)
        return least(inner, outer_, caps)

    def runes(Q):
        r, a = polar2(Q)
        z = np.abs(Q[:, 2])
        k = (a * 24 / math.tau) % 1.0 - 0.5
        u = np.abs(k) * math.tau / 24 * r
        g = least(np.maximum(np.abs(np.hypot(u, r - 24.0) - 0.72) - 0.12, np.abs(z - 1.76) - 0.08), np.maximum(np.maximum(u - 0.12, np.abs(r - 24.0) - 0.98), np.abs(z - 1.76) - 0.08))
        return g
    go("builder_ring", [["body", (0, 0, 0), [piece("stone_block", stone, 6000, 0.26, 0.9), piece("brass_gold", brass, 3200, 0.2, 0.7)]], ["runes", (0, 0, 0), [piece("glow_rune", runes, 2600, 0.10, 0.4)]]], ((0, 0, 0), 78.0, -30), 4.0)

# ------------------------------------------------------------------ Meridian: Moth Hollow
if want("great_moth"):
    # 7 long, wings 9 out to each side; stands with its feet at y = 0 and looks to +Z.  Its back (y = 3) is wide enough to ride
    span((-11.5, -0.2, -5.4), (11.5, 6.6, 6.4))

    def fur(Q):
        body = smin(ell(Q, (0, 2.0, 0.2), (1.35, 1.15, 1.7)), chain(Q, [(0, 1.9, -1.0), (0, 1.7, -2.6), (0, 1.3, -4.3)], [1.05, 0.92, 0.4], 0.4), 0.5)
        head = ell(Q, (0, 2.35, 2.3), (0.85, 0.78, 0.8))
        ruff = ell(Q, (0, 2.3, 1.35), (1.45, 1.2, 0.75))
        d = smin(smin(body, head, 0.25), ruff, 0.3)
        rings = 0.05 * np.sin(Q[:, 2] * 7.0) * (Q[:, 2] < -0.8)
        return d + rings + 0.05 * noise(Q, 3.4) + 0.03 * noise(Q, 8.0)

    def legs(Q):
        m = sym(Q)
        out = [chain(m, [(0.8, 1.5, z), (1.7, 1.4, z + s * 0.4), (2.1, 0.08, z + s * 0.9)], [0.17, 0.12, 0.08], 0.06) for z, s in ((1.2, 1), (0.3, 0), (-0.6, -1))]
        for k in range(9):
            t = k / 8.0
            c = V(0.35 + t * 1.5, 2.9 + t * 1.3 - t * t * 0.4, 2.7 + t * 1.5)
            out.append(cap(m, tuple(c), tuple(c + V(0.42, 0.30, -0.30) * (1.1 - t)), 0.045))
        out.append(chain(m, [(0.35, 2.9, 2.7), (1.1, 3.5, 3.5), (1.85, 3.8, 4.2)], [0.08, 0.06, 0.03], 0.03))
        return least(*out)

    def wing(Q, s):
        x = Q[:, 0] * s
        z = Q[:, 2]
        fore = np.maximum(np.hypot((x - 5.4) / 5.6, (z - 1.7 - (x - 1.0) * 0.22) / np.interp(x, [0.9, 3, 7, 10.5], [0.7, 2.0, 2.9, 1.6])) - 1.0, 0.85 - x)
        hind = np.maximum(np.hypot((x - 3.6) / 3.7, (z + 2.0 + (x - 1.0) * 0.12) / np.interp(x, [0.9, 3, 6], [0.6, 1.9, 1.9])) - 1.0, 0.85 - x)
        flat = np.minimum(fore, hind)
        y = 2.65 + 0.05 * np.sin(x * 1.3) + 0.03 * x
        return np.maximum(flat * 1.4, np.abs(Q[:, 1] - y) - 0.07 - 0.05 * np.clip(1 - x / 9.0, 0, 1)), y, x, z

    def wing_fur(Q, s):
        return wing(Q, s)[0] * 0.7

    def wing_eye(Q, s):
        d, y, x, z = wing(Q, s)
        e = np.minimum(np.abs(np.hypot(x - 6.6, z - 3.2) - 0.95) - 0.17, np.hypot(x - 6.6, z - 3.2) - 0.42)
        e = np.minimum(e, np.minimum(np.abs(np.hypot(x - 4.0, z + 2.5) - 0.7) - 0.14, np.hypot(x - 4.0, z + 2.5) - 0.28))
        veins = np.minimum(np.abs(z - 1.6 - (x - 1.0) * 0.30) - 0.07, np.abs(z - 1.0 - (x - 1.0) * 0.02) - 0.06)
        return np.maximum(np.maximum(np.minimum(e, veins), np.abs(Q[:, 1] - y) - 0.17), d - 0.05)
    parts_ = [["body", (0, 0, 0), [piece("canvas_sail", fur, 3000, 0.07, 0.24), piece("bark_old", legs, 1800, 0.045, 0.15), piece("glow_cool", lambda Q: ell(sym(Q), (0.55, 2.55, 2.85), (0.34, 0.38, 0.30)), 240, 0.05, 0.16)]]]
    for n, s in (("wing_l", -1), ("wing_r", 1)):
        parts_.append([n, (0.9 * s, 2.7, 0.2), [piece("cloth_red", lambda Q, s=s: wing_fur(Q, s), 1500, 0.07, 0.24), piece("glow_rune", lambda Q, s=s: wing_eye(Q, s), 1200, 0.06, 0.2)]])
    go("great_moth", parts_, ((0, 2.4, 0), 25.0, -32), 1.2)

if want("cocoon"):
    # hung between two stones; it opens when the moth wakes (the two halves are parts)
    span((-3.6, -0.3, -3.4), (3.6, 9.2, 3.4))

    def silk(Q):
        d = ell(Q, (0, 4.4, 0), (2.1, 3.6, 2.0))
        a = np.arctan2(Q[:, 2], Q[:, 0])
        d = d + 0.09 * np.sin(Q[:, 1] * 8 + a * 3) + 0.05 * np.sin(Q[:, 1] * 13 - a * 5) + 0.08 * noise(Q, 1.6)
        return d * 0.8

    def threads(Q):
        out = []
        for k in range(9):
            a = k * 2.4
            out.append(chain(Q, [(math.cos(a) * 1.5, 5.8 - (k % 3) * 1.6, math.sin(a) * 1.5), (math.cos(a) * 2.5, 6.5 - (k % 4), math.sin(a) * 2.5), (math.cos(a) * 3.3, 8.6 if k % 2 else 0.0, math.sin(a) * 3.1)], [0.13, 0.08, 0.10], 0.06))
        return least(*out)
    go("cocoon", [["silk", (0, 0, 0), [piece("plaster_cream", silk, 2200, 0.07, 0.24)]], ["threads", (0, 0, 0), [piece("canvas_sail", threads, 1400, 0.05, 0.17)]]], ((0, 4.4, 0), 17.0, -30))

if want("moth_lamp"):
    span((-1.7, -0.1, -1.4), (1.7, 5.0, 1.9))

    def iron(Q):
        t = fold(Q, 6)
        base = np.maximum(t[:, 2] - np.interp(Q[:, 1], [0, 0.3, 0.35, 0.8], [0.72, 0.66, 0.42, 0.24]), np.maximum(-Q[:, 1], Q[:, 1] - 0.8))
        post = chain(Q, [(0, 0.6, 0), (0, 2.6, -0.12), (0, 4.0, 0.0), (0, 4.6, 0.5), (0, 4.35, 0.95)], [0.13, 0.10, 0.09, 0.08, 0.05], 0.06)
        leaf, _ = blade(sym(Q), [(0.05, 2.2, -0.1), (0.7, 2.75, -0.05), (1.25, 2.6, 0.05)], [0.16, 0.26, 0.03], [0.05, 0.05, 0.02], (0, 0.3, 1))
        P = Q - V(0, 3.45, 0.95)
        r = np.hypot(P[:, 0], P[:, 2])
        cage = least(cap(np.stack([fold(P, 5)[:, 0], P[:, 1], fold(P, 5)[:, 2]], axis=1), (0, -0.5, 0.40), (0, 0.5, 0.34), 0.035), np.maximum(np.abs(r - 0.42) - 0.05, np.abs(P[:, 1] + 0.5) - 0.05), np.maximum(r - np.interp(P[:, 1], [0.48, 0.55, 0.9], [0.52, 0.48, 0.05]), np.maximum(0.48 - P[:, 1], P[:, 1] - 0.9)))
        return least(base, post, leaf, cage)
    go("moth_lamp", [["body", (0, 0, 0), [piece("brass_gold", iron, 2600, 0.028, 0.09)]], ["flame", (0, 3.45, 0.95), [piece("glow_warm", lambda Q: ell(Q, (0, 3.42, 0.95), (0.27, 0.38, 0.27)), 200, 0.03, 0.1)]]], ((0, 2.4, 0.3), 8.5, -40))

# ------------------------------------------------------------------ Haven: the Orchard
if want("windmill"):
    # 15 high to the top of its cap; the sails turn about (0, 11.6, 3.6).  A gallery goes round it at y = 5
    span((-7.0, -0.8, -7.0), (7.0, 16.5, 7.0))

    def Rm(y):
        return np.interp(y, [-0.8, 0, 5, 11.0], [3.9, 3.8, 3.1, 2.2])

    def tower(Q):
        t = fold(Q, 8)
        y = Q[:, 1]
        d = np.maximum(t[:, 2] - Rm(y), np.maximum(-0.8 - y, y - 11.1))
        d = groove(d, np.abs((y / 0.75) % 1.0 - 0.5) * 0.75, 0.03, 0.045)
        door = np.maximum(np.abs(Q[:, 0]) - 0.75, np.minimum(np.maximum(y - 1.9, -y - 0.1), np.hypot(Q[:, 0], y - 1.9) - 0.75))
        return smax(d, -np.maximum(door, 3.3 - Q[:, 2]), 0.03)

    def wood(Q):
        y = Q[:, 1]
        t = fold(Q, 8)
        r, a = polar(Q)
        deck = np.maximum(r - 4.9, np.abs(y - 4.95) - 0.12)
        deck = np.maximum(deck, 2.9 - r)
        rail = np.minimum(np.maximum(np.abs(r - 4.75) - 0.06, np.abs(np.abs(y - 5.75) - 0.25) - 0.05), cap(fold(Q, 16), (0, 5, 4.75), (0, 6.1, 4.75), 0.07))
        rail = np.maximum(rail, 0.9 - np.abs(np.arctan2(np.sin(a - math.pi / 2), np.cos(a - math.pi / 2))) * r) 
        strut = cap(t, (0, 3.2, 3.2), (0, 4.85, 4.6), 0.13)
        P = Q - V(0, 11.0, 0)
        roof = np.maximum(np.hypot(P[:, 0], P[:, 2] * 0.86) - np.interp(P[:, 1], [-0.1, 0.0, 0.5, 2.0, 3.6, 4.2], [2.6, 2.75, 2.65, 2.05, 0.9, 0.12]), np.maximum(-0.1 - P[:, 1], P[:, 1] - 4.2)) * 0.8
        roof = groove(roof, np.abs((P[:, 1] / 0.5) % 1.0 - 0.5) * 0.5, 0.03, 0.05)
        tail = np.minimum(cap(Q, (0, 12.0, -1.8), (0, 6.2, -5.0), 0.16, 0.12), cap(sym(Q), (1.7, 11.4, -1.4), (0, 7.0, -4.6), 0.09))
        frame = np.maximum(np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 0.75, y - 2.2)) - 0.13, np.maximum(-y, y - 2.5)), np.abs(Q[:, 2] - 3.62) - 0.2)
        leaf = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.72, np.abs(y - 1.1) - 1.15), np.abs(Q[:, 2] - 3.35) - 0.08)
        return least(deck, rail, strut, roof, tail, frame, leaf)

    def glass(Q):
        t = fold(Q, 4, math.pi / 4)
        return least(*[np.maximum(np.maximum(np.abs(t[:, 0]) - 0.36, np.abs(Q[:, 1] - h) - 0.5), np.abs(t[:, 2] - float(Rm(np.float64(h))) * 1.0) - 0.09) for h in (3.2, 7.6)])

    def arms(Q):
        P = Q - V(0, 11.6, 3.6)
        k = np.round(np.arctan2(P[:, 0], P[:, 1]) / (math.pi / 2)) * (math.pi / 2)
        u = P[:, 0] * np.cos(k) - P[:, 1] * np.sin(k)
        v = P[:, 0] * np.sin(k) + P[:, 1] * np.cos(k)
        z = P[:, 2]
        spar = np.maximum(np.maximum(np.abs(u) - 0.13, np.abs(z) - 0.11), np.maximum(v - 6.9, -v))
        rungs = np.maximum(np.maximum(np.abs((v / 0.75) % 1.0 - 0.5) * 0.75 - 0.045, np.maximum(-0.1 - u, u - 1.5)), np.maximum(np.maximum(1.3 - v, v - 6.85), np.abs(z - 0.02) - 0.05))
        side = np.maximum(np.maximum(np.abs(np.abs(u - 0.75) - 0.75) - 0.05, np.abs(z - 0.02) - 0.05), np.maximum(1.3 - v, v - 6.85))
        hub = np.minimum(np.maximum(np.hypot(P[:, 0], P[:, 1]) - 0.55, np.abs(z) - 0.32), cap(Q, (0, 11.6, 1.6), (0, 11.6, 4.1), 0.26, 0.2))
        return least(spar, rungs, side, hub)

    def sheet(Q):
        P = Q - V(0, 11.6, 3.6)
        k = np.round(np.arctan2(P[:, 0], P[:, 1]) / (math.pi / 2)) * (math.pi / 2)
        u = P[:, 0] * np.cos(k) - P[:, 1] * np.sin(k)
        v = P[:, 0] * np.sin(k) + P[:, 1] * np.cos(k)
        return np.maximum(np.maximum(np.abs(u - 0.78) - 0.70, np.abs(P[:, 2] + 0.06 + 0.10 * np.sin((u - 0.1) * 2.1)) - 0.055), np.maximum(1.5 - v, v - 6.7))
    go("windmill", [["body", (0, 0, 0), [piece("plaster_cream", tower, 1700, 0.12, 0.4), piece("planks_wood", wood, 5200, 0.09, 0.32), piece("glow_warm", glass, 300, 0.08, 0.25)]],
                    ["sails", (0, 11.6, 3.6), [piece("bark_old", arms, 3600, 0.06, 0.2), piece("canvas_sail", sheet, 1500, 0.07, 0.24)]]], ((0, 8.2, 0), 34.0, -28), 1.5)

if want("barn"):
    # 9 wide, 12 long, 8 high; its doors face +Z
    span((-6.0, -0.6, -7.2), (6.0, 9.2, 7.2))

    def roofline(Q, off=0.0):
        x = np.abs(Q[:, 0])
        return Q[:, 1] - np.interp(x, [0, 2.6, 4.5, 5.4], [8.0, 6.5, 3.9, 2.9]) - off

    def walls(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        d = np.maximum(np.maximum(x - 4.5, np.abs(z) - 6.0), np.maximum(roofline(Q) * 0.6, -0.6 - y))
        d = groove(d, np.where(np.abs(z) > 5.9, np.abs((Q[:, 0] / 0.5) % 1.0 - 0.5) * 0.5, np.abs((z / 0.5) % 1.0 - 0.5) * 0.5), 0.03, 0.05)
        return np.maximum(d, -np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.9, np.abs(y - 5.4) - 0.8), 5.75 - z))

    def white(Q):
        x, y, z = Q[:, 0], Q[:, 1], np.abs(Q[:, 2])
        face = np.abs(Q[:, 2] - 6.05) - 0.12
        ax = np.abs(x)
        frame = np.maximum(np.maximum(np.abs(np.maximum(ax - 2.1, y - 3.6)) - 0.14, np.maximum(-y, y - 3.9)), face)
        cross = np.minimum(np.abs(np.abs(ax - 1.05) * 1.72 - np.abs(y - 1.8)) * 0.5 - 0.12, ax - 0.13)
        cross = np.maximum(np.maximum(cross, face - 0.02), np.maximum(ax - 2.05, np.abs(y - 1.8) - 1.75))
        loft = np.maximum(np.abs(np.maximum(ax - 0.95, np.abs(y - 5.4) - 0.85)) - 0.12, face)
        corner = np.maximum(np.maximum(np.abs(np.abs(x) - 4.5) - 0.14, np.abs(z - 6.0) - 0.14), np.maximum(y - 3.9, -0.4 - y))
        edge = np.maximum(np.abs(roofline(Q, -0.1)) * 0.6 - 0.12, np.abs(z - 6.45) - 0.12)
        edge = np.maximum(edge, ax - 5.3)
        return least(frame, cross, loft, corner, edge)

    def roof(Q):
        d = np.maximum(np.maximum(np.abs(roofline(Q, 0.12)) * 0.6 - 0.13, np.abs(Q[:, 0]) - 5.4), np.abs(Q[:, 2]) - 6.5)
        d = groove(d, np.abs((Q[:, 1] / 0.55) % 1.0 - 0.5) * 0.55, 0.03, 0.05)
        beam = box(Q, (0, 7.4, 7.0), (0.12, 0.14, 0.9))
        return least(d, beam, cap(Q, (0, 7.4, 7.7), (0, 6.3, 7.7), 0.04), hoop(Q, (0, 6.1, 7.7), X, 0.18, 0.05))
    go("barn", [["body", (0, 0, 0), [piece("paint_red", walls, 1300, 0.12, 0.4), piece("plaster_cream", white, 5200, 0.05, 0.18), piece("thatch_straw", roof, 1500, 0.10, 0.34), piece("rubber_dark", lambda Q: box(Q, (0, 5.4, 5.7), (0.85, 0.75, 0.06)), 60, 0.1, 0.3)]]], ((0, 3.8, 0), 27.0, -32), 1.3)

if want("woolly"):
    # a cloud on six short legs, 1.5 long; looks to +Z.  The head and each pair of legs are parts
    span((-1.0, -0.1, -1.2), (1.0, 1.9, 1.5))

    def fleece(Q):
        d = ell(Q, (0, 0.88, -0.1), (0.56, 0.48, 0.72))
        rng = np.random.default_rng(3)
        for k in range(34):
            a, b = rng.uniform(0, math.tau), rng.uniform(-0.75, 1.0)
            c = V(math.cos(a) * math.sqrt(1 - min(b * b, 1)) * 0.52, 0.88 + b * 0.42, math.sin(a) * math.sqrt(1 - min(b * b, 1)) * 0.68 - 0.1)
            d = smin(d, ball(Q, c, rng.uniform(0.15, 0.23)), 0.05)
        d = smin(d, ball(Q, (0, 0.95, -0.92), 0.17), 0.05)
        return d

    def face(Q):
        d = smin(ell(Q, (0, 1.12, 0.78), (0.21, 0.23, 0.26)), ell(Q, (0, 1.02, 1.0), (0.14, 0.12, 0.13)), 0.08)
        ears = ell(sym(Q), (0.30, 1.16, 0.72), (0.17, 0.05, 0.09))
        return least(d, ears)

    def curl(Q):
        d = ball(Q, (0, 1.36, 0.70), 0.17)
        for x, z in ((0.13, 0.74), (-0.13, 0.74), (0.0, 0.85)):
            d = smin(d, ball(Q, (x, 1.32, z), 0.11), 0.04)
        return d

    def horn(Q):
        return chain(sym(Q), [(0.10, 1.36, 0.62), (0.20, 1.52, 0.56), (0.30, 1.50, 0.62)], [0.055, 0.045, 0.02], 0.03)

    def eyes(Q):
        return ball(sym(Q), (0.12, 1.17, 0.985), 0.045)

    def leg(z):
        return lambda Q: least(cap(sym(Q), (0.28, 0.6, z), (0.30, 0.06, z), 0.085, 0.07), ell(sym(Q), (0.30, 0.06, z + 0.03), (0.10, 0.07, 0.13)))
    go("woolly", [["body", (0, 0, 0), [piece("canvas_sail", fleece, 1500, 0.03, 0.1)]],
                  ["head", (0, 1.05, 0.55), [piece("bark_old", face, 700, 0.022, 0.07), piece("canvas_sail", curl, 300, 0.03, 0.09), piece("brass_gold", horn, 260, 0.016, 0.05), piece("rubber_dark", eyes, 120, 0.016, 0.05)]],
                  ["legs_a", (0, 0.6, 0), [piece("bark_old", lambda Q: np.minimum(leg(0.36)(Q), leg(-0.52)(Q)), 420, 0.025, 0.08)]],
                  ["legs_b", (0, 0.6, 0), [piece("bark_old", leg(-0.08), 240, 0.025, 0.08)]]], ((0, 0.85, 0), 4.6, -38))

# ------------------------------------------------------------------ Vesper: Windbreak Canyon
if want("turbine"):
    # 22 to the hub; the rotor turns about (0, 22, 2.4), each of its three blades 11 long
    span((-12.5, -1.0, -3.6), (12.5, 34.5, 4.2))

    def mast(Q):
        t = fold(Q, 3)
        y = Q[:, 1]
        r = np.hypot(Q[:, 0], Q[:, 2])
        d = np.maximum(r - np.interp(y, [-1, 0, 1.2, 1.3, 21], [2.6, 2.6, 2.3, 1.35, 0.75]), np.maximum(-1 - y, y - 21.4))
        for h in (6.0, 11.0, 16.0):
            d = groove(d, y - h, 0.05, 0.07)
        fin = np.maximum(np.maximum(np.abs(t[:, 0]) - 0.16, t[:, 2] - np.interp(y, [-1, 0, 5.5], [3.2, 3.1, 1.1])), np.maximum(-1 - y, y - 5.5))
        nac = smax(ell(Q, (0, 22.0, -0.4), (1.25, 1.2, 2.7)), 20.7 - y, 0.1)
        return least(d, fin, nac)

    def trim(Q):
        y = Q[:, 1]
        r = np.hypot(Q[:, 0], Q[:, 2])
        rings = least(*[np.maximum(np.abs(r - np.interp(y, [0, 21], [1.42, 0.8])) - 0.10, np.abs(y - h) - 0.28) for h in (3.4, 8.5, 13.5, 18.5)])
        tail = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.07, np.abs(Q[:, 2] + 2.8) - 0.75), np.abs(y - 22.9 - (Q[:, 2] + 2.8) * -0.4) - 1.0)
        return np.minimum(rings, tail)

    def blades(Q):
        P = Q - V(0, 22.0, 2.4)
        k = np.round(np.arctan2(P[:, 0], P[:, 1]) / (math.tau / 3)) * (math.tau / 3)
        u = P[:, 0] * np.cos(k) - P[:, 1] * np.sin(k)
        v = P[:, 0] * np.sin(k) + P[:, 1] * np.cos(k)
        z = P[:, 2]
        tw = np.interp(v, [0, 2, 11], [0.9, 0.6, 0.1])
        a, b = u * np.cos(tw) - z * np.sin(tw), u * np.sin(tw) + z * np.cos(tw)
        w = np.interp(v, [0.3, 1.2, 3.0, 8.0, 11.2], [0.28, 0.42, 1.05, 0.7, 0.18])
        return np.maximum(np.hypot((a - w * 0.35) / w, b / np.interp(v, [0, 3, 11], [0.24, 0.2, 0.09])) - 1.0, np.maximum(0.2 - v, v - 11.3) * 1.0) * 0.12

    def nose(Q):
        return np.minimum(ell(Q, (0, 22.0, 2.7), (0.75, 0.75, 1.1)), cap(Q, (0, 22, 1.4), (0, 22, 2.6), 0.42))
    go("turbine", [["body", (0, 0, 0), [piece("plates_steel", mast, 2000, 0.13, 0.45), piece("paint_red", trim, 1300, 0.08, 0.3)]],
                   ["rotor", (0, 22.0, 2.4), [piece("plaster_cream", blades, 2400, 0.09, 0.32), piece("paint_red", nose, 500, 0.08, 0.25)]]], ((0, 16.5, 0), 62.0, -28), 3.0)

if want("kite_dragon"):
    # the head and shoulders of a paper dragon, 5 across; its tail of hoops is strung on behind by the game
    span((-4.2, -2.6, -2.4), (4.2, 2.8, 3.4))

    def paper(Q):
        m = sym(Q)
        head = smin(ell(Q, (0, 0.2, 0.6), (1.05, 0.85, 1.25)), ell(Q, (0, -0.1, 1.9), (0.72, 0.42, 0.95)), 0.3)
        jaw = ell(Q, (0, -0.85, 1.35), (0.62, 0.2, 1.15))
        brow = ell(m, (0.55, 0.78, 1.0), (0.42, 0.2, 0.55))
        return least(head, jaw, brow, ball(m, (0.32, 0.18, 2.65), 0.2))

    def fins(Q):
        m = sym(Q)
        out = []
        for a, l in ((0.1, 3.6), (0.55, 3.1), (1.0, 2.5), (1.4, 2.0)):
            tip = V(math.cos(a) * l, math.sin(a) * l * 0.85, -1.4 - a * 0.4)
            b, _ = blade(m, [(0.5, 0.2, 0.1), tuple(V(0.5, 0.2, 0.1) * 0.45 + tip * 0.55), tuple(tip)], [0.30, 0.55, 0.05], [0.07, 0.06, 0.05], (0, 0, 1))
            out.append(b)
        crest = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.07, Q[:, 1] - 1.0 - 0.75 * np.abs(np.sin(Q[:, 2] * 2.4))), np.maximum(-Q[:, 1], np.abs(Q[:, 2] - 0.0) - 1.4))
        return least(crest, *out)

    def gold(Q):
        m = sym(Q)
        horn = chain(m, [(0.45, 0.9, 0.3), (0.75, 1.7, -0.3), (0.65, 2.4, -1.0)], [0.17, 0.12, 0.04], 0.06)
        whisk = chain(m, [(0.5, -0.1, 2.5), (1.4, -0.3, 2.6), (2.1, 0.3, 2.0), (2.6, 0.2, 1.1)], [0.07, 0.06, 0.05, 0.02], 0.05)
        teeth = least(*[cap(m, (0.18 + k * 0.12, -0.42, 2.55 - k * 0.32), (0.18 + k * 0.12, -0.72, 2.55 - k * 0.32), 0.07, 0.015) for k in range(4)])
        ring = hoop(Q, (0, 0.05, -0.75), Z, 0.95, 0.08)
        return least(horn, whisk, teeth, ring)

    def eyes(Q):
        return ball(sym(Q), (0.62, 0.52, 1.35), 0.24)
    go("kite_dragon", [["body", (0, 0, 0), [piece("cloth_red", paper, 1700, 0.05, 0.17), piece("canvas_sail", fins, 1900, 0.045, 0.15), piece("brass_gold", gold, 1500, 0.035, 0.12), piece("glow_warm", eyes, 160, 0.05, 0.15)]]], ((0, 0, 0.3), 11.0, -32))

# ------------------------------------------------------------------ Farthing: the Night Mail
if want("loco"):
    # 9 long, 3.2 wide, runs towards +Z.  The roof of its cab is at 3.9, the top of its boiler at 3.0
    span((-1.9, 0.0, -4.8), (1.9, 5.0, 5.4))

    def red(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        boiler = np.maximum(np.hypot(Q[:, 0], y - 2.0) - 1.02, np.abs(z - 1.4) - 2.9)
        cab = np.maximum(box(Q, (0, 2.35, -2.9), (1.45, 1.35, 1.5), 0.12), -np.maximum(np.maximum(np.abs(z + 2.8) - 0.75, np.abs(y - 2.85) - 0.5), 1.2 - x))
        cab = np.maximum(cab, -np.maximum(np.maximum(np.abs(x - 0.75) - 0.42, np.abs(y - 3.05) - 0.36), -1.7 - z))
        skirt = box(Q, (0, 1.05, 0.2), (1.35, 0.24, 4.4), 0.1)
        return least(boiler, cab, skirt)

    def brass(Q):
        y, z = Q[:, 1], Q[:, 2]
        r = np.hypot(Q[:, 0], y - 2.0)
        bands = least(*[np.maximum(np.abs(r - 1.04) - 0.05, np.abs(z - h) - 0.1) for h in (-0.8, 0.6, 2.0, 3.4)])
        dome = np.minimum(ell(Q, (0, 3.0, 0.6), (0.42, 0.55, 0.42)), ell(Q, (0, 3.0, -0.6), (0.3, 0.42, 0.3)))
        face = np.maximum(np.abs(np.hypot(Q[:, 0], y - 2.0) - 0.86) - 0.12, np.abs(z - 4.35) - 0.12)
        lampb = np.maximum(np.abs(np.hypot(Q[:, 0], y - 3.35) - 0.42) - 0.07, np.abs(z - 4.05) - 0.3)
        horn = hoop(Q, (0, 2.0, 4.52), Z, 0.36, 0.055)
        rail = cap(sym(Q), (1.18, 2.35, -1.3), (1.18, 2.35, 4.0), 0.045)
        return least(bands, dome, face, lampb, horn, rail)

    def black(Q):
        y, z = Q[:, 1], Q[:, 2]
        m = sym(Q)
        funnel = np.maximum(np.hypot(Q[:, 0], z - 3.1) - np.interp(y, [2.7, 3.0, 4.1, 4.5, 4.75], [0.5, 0.33, 0.36, 0.62, 0.52]), np.maximum(2.7 - y, y - 4.75))
        funnel = np.maximum(funnel, -np.maximum(np.hypot(Q[:, 0], z - 3.1) - 0.3, 4.3 - y))
        roof = np.maximum(np.maximum(np.abs(np.hypot(Q[:, 0] * 0.55, y - 2.3) - 1.55) - 0.09, np.abs(z + 2.9) - 1.85), np.maximum(np.abs(Q[:, 0]) - 1.65, 3.4 - y))
        frame = box(Q, (0, 0.72, 0.0), (0.95, 0.16, 4.5), 0.05)
        wheels = least(*[np.maximum(np.hypot(y - rr, z - zz) - rr, np.abs(np.abs(Q[:, 0]) - 1.12) - 0.14) for zz, rr in ((-3.2, 0.62), (-1.2, 0.8), (0.8, 0.8), (2.7, 0.5), (3.9, 0.5))])
        plough = np.maximum(np.maximum(np.abs(Q[:, 0]) + (z - 4.4) * 0.9 - 1.3, np.abs(y - 0.55) - 0.42), np.maximum(4.1 - z, z - 5.3))
        plough = groove(plough, np.abs((Q[:, 0] / 0.34) % 1.0 - 0.5) * 0.34, 0.05, 0.1)
        face = np.maximum(np.hypot(Q[:, 0], y - 2.0) - 0.78, np.abs(z - 4.32) - 0.08)
        return least(funnel, roof, frame, wheels, plough, face)

    def steel(Q):
        m = sym(Q)
        rods = np.minimum(box(m, (1.32, 0.72, -0.2), (0.05, 0.09, 1.25)), least(*[np.maximum(np.hypot(Q[:, 1] - rr, Q[:, 2] - zz) - 0.2, np.abs(np.abs(Q[:, 0]) - 1.28) - 0.07) for zz, rr in ((-3.2, 0.62), (-1.2, 0.8), (0.8, 0.8), (2.7, 0.5), (3.9, 0.5))]))
        pist = np.maximum(np.hypot(m[:, 0] - 1.25, m[:, 1] - 0.95) - 0.26, np.abs(m[:, 2] - 3.2) - 0.6)
        return np.minimum(rods, pist)
    go("loco", [["body", (0, 0, 0), [piece("paint_red", red, 1800, 0.07, 0.24), piece("brass_gold", brass, 6200, 0.035, 0.12), piece("iron_cast", black, 3600, 0.055, 0.2), piece("steel_part", steel, 900, 0.045, 0.15), piece("glow_warm", lambda Q: np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 3.35) - 0.36, np.abs(Q[:, 2] - 4.2) - 0.12), 160, 0.06, 0.2)]]], ((0, 2.2, 0.3), 15.5, -40), 1.2)

if want("mail_coach"):
    # 8 long, 3 wide, its flat roof at 3.6 for running along
    span((-1.8, 0.0, -4.4), (1.8, 4.2, 4.4))

    def bodyw(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        d = box(Q, (0, 2.15, 0), (1.42, 1.2, 3.85), 0.08)
        for c in (-2.7, -1.35, 1.35, 2.7):
            d = np.maximum(d, -np.maximum(np.maximum(np.abs(z - c) - 0.42, np.abs(y - 2.55) - 0.42), 1.34 - x))
        return np.maximum(d, -np.maximum(np.maximum(np.abs(z) - 0.62, np.abs(y - 2.05) - 1.0), 1.35 - x))

    def gold(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        out = [np.maximum(np.abs(np.maximum(np.abs(z - c) - 0.46, np.abs(y - 2.55) - 0.46)) - 0.05, np.abs(x - 1.44) - 0.05) for c in (-2.7, -1.35, 1.35, 2.7)]
        out.append(np.maximum(np.abs(y - 1.62) - 0.05, np.maximum(np.abs(x - 1.44) - 0.04, np.maximum(np.abs(z) - 3.8, 0.7 - np.abs(z)))))
        out.append(np.maximum(np.abs(np.hypot(z, y - 2.15) - 0.30) - 0.05, np.abs(x - 1.42) - 0.06))
        out.append(np.maximum(np.maximum(np.abs(np.abs(z) - 0.62) - 0.07, np.abs(y - 2.05) - 1.05), np.abs(x - 1.44) - 0.06))
        return least(*out)

    def dark(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        roof = box(Q, (0, 3.47, 0), (1.62, 0.13, 4.05), 0.08)
        vents = least(*[box(Q, (0, 3.68, c), (0.32, 0.09, 0.4), 0.05) for c in (-2.6, 2.6)])
        frame = box(Q, (0, 0.8, 0), (1.2, 0.15, 3.95), 0.05)
        wheels = least(*[np.maximum(np.hypot(y - 0.5, z - c) - 0.5, np.abs(x - 1.1) - 0.13) for c in (-3.0, -1.9, 1.9, 3.0)])
        join = np.minimum(cap(Q, (0, 0.8, 3.8), (0, 0.8, 4.35), 0.14), cap(Q, (0, 0.8, -3.8), (0, 0.8, -4.35), 0.14))
        ladder = np.minimum(cap(sym(Q), (0.35, 0.9, -4.05), (0.35, 3.6, -4.05), 0.045), np.maximum(np.maximum(x - 0.35, np.abs((y / 0.45) % 1.0 - 0.5) * 0.45 - 0.035), np.maximum(np.abs(z + 4.05) - 0.04, np.abs(y - 2.2) - 1.3)))
        return least(roof, vents, frame, wheels, join, ladder)
    go("mail_coach", [["body", (0, 0, 0), [piece("paint_red", bodyw, 1100, 0.07, 0.24), piece("brass_gold", gold, 2400, 0.04, 0.13), piece("iron_cast", dark, 2600, 0.05, 0.17), piece("glow_warm", lambda Q: least(*[np.maximum(np.maximum(np.abs(Q[:, 2] - c) - 0.42, np.abs(Q[:, 1] - 2.55) - 0.42), np.abs(np.abs(Q[:, 0]) - 1.33) - 0.04) for c in (-2.7, -1.35, 1.35, 2.7)]), 260, 0.06, 0.2), piece("planks_wood", lambda Q: np.maximum(np.maximum(np.abs(Q[:, 2]) - 0.6, np.abs(Q[:, 1] - 2.05) - 1.0), np.abs(np.abs(Q[:, 0]) - 1.34) - 0.05), 160, 0.07, 0.2)]]], ((0, 1.9, 0), 13.0, -42), 1.2)

# ------------------------------------------------------------------ Jubilee: crazy golf
if want("golf_face"):
    # a laughing jester 9 high; the ball goes in at its mouth (2.6 wide, 2 high, along Z).  The jaw is a part
    span((-6.2, -0.4, -2.6), (6.2, 10.4, 3.4))

    def skin(Q):
        m = sym(Q)
        d = ell(Q, (0, 3.6, 0), (3.1, 3.7, 1.9))
        d = smin(d, ell(m, (1.7, 2.7, 1.1), (0.95, 0.8, 0.9)), 0.4)
        d = smin(d, ell(m, (3.1, 3.7, -0.1), (0.5, 0.85, 0.35)), 0.15)
        hole = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.45, Q[:, 1] - 2.0 + (Q[:, 0] * 0.45) ** 2), -Q[:, 1] - 1)
        return np.maximum(smax(d, -hole, 0.12), -0.4 - Q[:, 1])

    def reds(Q):
        m = sym(Q)
        nose = ball(Q, (0, 3.75, 2.1), 0.72)
        hole = np.maximum(np.abs(Q[:, 0]) - 1.45, Q[:, 1] - 2.0 + (Q[:, 0] * 0.45) ** 2)
        lips = np.maximum(np.maximum(np.abs(hole - 0.18) - 0.2, np.abs(Q[:, 2] - np.interp(np.abs(Q[:, 0]), [0, 1.7], [1.75, 1.35])) - 0.32), -Q[:, 1])
        hat = chain(Q, [(-0.6, 6.4, -0.1), (-2.6, 8.4, -0.2), (-4.6, 7.4, 0.0)], [1.75, 1.2, 0.35], 0.5)
        return least(nose, lips, hat)

    def blues(Q):
        hat = chain(Q, [(0.6, 6.4, -0.1), (2.6, 8.4, -0.2), (4.6, 7.4, 0.0)], [1.75, 1.2, 0.35], 0.5)
        tri = ell(sym(Q), (1.15, 5.55, 1.45), (0.24, 0.6, 0.3))
        return least(hat, tri, chain(Q, [(0, 7.0, -0.2), (0, 9.0, -0.5), (0.2, 9.7, 0.4)], [1.3, 0.7, 0.25], 0.4))

    def golds(Q):
        bells = least(ball(Q, (-4.8, 6.9, 0.0), 0.5), ball(Q, (4.8, 6.9, 0.0), 0.5), ball(Q, (0.2, 9.65, 0.75), 0.42))
        band = np.maximum(np.abs(np.hypot(Q[:, 0] / 1.28, Q[:, 2] / 0.82) - 2.05) - 0.2, np.abs(Q[:, 1] - 5.95 - 0.12 * np.abs(np.sin(np.arctan2(Q[:, 0], Q[:, 2]) * 7))) - 0.42)
        return np.minimum(bells, band)
    go("golf_face", [["body", (0, 0, 0), [piece("plaster_cream", skin, 2200, 0.09, 0.32), piece("paint_red", reds, 1700, 0.08, 0.28), piece("paint_blue", blues, 1500, 0.09, 0.3), piece("brass_gold", golds, 1100, 0.07, 0.24), piece("rubber_dark", lambda Q: ell(sym(Q), (1.15, 4.55, 1.62), (0.36, 0.5, 0.3)), 240, 0.07, 0.2), piece("glow_warm", lambda Q: ball(sym(Q), (1.02, 4.72, 1.9), 0.12), 80, 0.05, 0.15)]],
                     ["gate", (0, 2.0, 0.6), [piece("plaster_cream", lambda Q: least(*[np.maximum(box(Q, (x, 1.35, 0.6), (0.22, 0.62, 0.16), 0.08), -9) for x in (-1.15, -0.69, -0.23, 0.23, 0.69, 1.15)]), 420, 0.06, 0.2)]]], ((0, 4.8, 0), 27.0, -24), 1.2)

# ------------------------------------------------------------------ Halcyon: the Cloudwharf
if want("sky_whale"):
    # 24 long, looks to +Z.  Its back is level and 5 across from z = -6 to 6, at y = 0, for standing on
    span((-13.5, -8.0, -15.0), (13.5, 3.2, 12.5))

    def back(Q):
        z, x, y = Q[:, 2], Q[:, 0], Q[:, 1]
        w = np.interp(z, [-13, -9, -4, 2, 7, 10.5, 11.6], [0.45, 1.3, 2.9, 3.9, 3.6, 2.2, 0.3])
        h = np.interp(z, [-13, -9, -4, 2, 7, 10.5, 11.6], [0.45, 1.1, 2.3, 3.1, 2.9, 1.8, 0.3])
        c = np.interp(z, [-13, -9, -4, 2, 7, 10.5, 11.6], [-0.7, -1.1, -2.3, -3.0, -2.9, -3.1, -3.4])
        r = np.hypot(x / w, (y - c) / h)
        d = (r - 1.0) * np.minimum(w, h) * 0.8
        return np.maximum(d, np.maximum(z - 11.7, -13.0 - z))

    def skin(Q):
        d = back(Q)
        hump = ell(Q, (0, -0.35, -8.0), (0.35, 0.75, 1.3))
        brow = ell(sym(Q), (2.7, -2.3, 7.6), (0.9, 0.5, 1.2))
        d = smin(d, hump, 0.5)
        d = smin(d, brow, 0.5)
        return smax(d, -(Q[:, 1] + 3.35 + np.interp(np.abs(Q[:, 0]), [0, 4], [0, -0.4]) - np.interp(Q[:, 2], [-13, -6, 6, 11.6], [2.6, 0.9, 0.0, 0.1])), 0.06)

    def belly(Q):
        d = back(Q) + 0.05
        k = Q[:, 0] / np.interp(Q[:, 2], [-13, -4, 2, 11.6], [0.5, 2.6, 3.8, 1.4])
        d = d + 0.10 * np.abs(np.sin(k * 11)) * (Q[:, 2] > -7.0)
        return smax(d, Q[:, 1] + 3.35 + np.interp(np.abs(Q[:, 0]), [0, 4], [0, -0.4]) - np.interp(Q[:, 2], [-13, -6, 6, 11.6], [2.6, 0.9, 0.0, 0.1]), 0.06)

    def flipper(Q, s):
        P = Q * V(s, 1, 1)
        d, _ = blade(P, [(3.0, -3.6, 4.0), (6.0, -4.0, 3.0), (9.2, -3.7, 0.8), (12.6, -3.0, -2.4)], [1.25, 1.5, 1.1, 0.2], [0.42, 0.3, 0.2, 0.08], (0, 1, 0.1))
        return d

    def fluke(Q):
        m = sym(Q)
        d, _ = blade(m, [(0.1, -0.7, -12.4), (2.2, -0.55, -13.0), (4.9, -0.2, -14.6)], [0.95, 1.2, 0.15], [0.32, 0.2, 0.06], (0, 1, 0))
        return least(d, ell(Q, (0, -0.7, -12.4), (0.6, 0.42, 1.0)))

    def barn(Q):
        rng = np.random.default_rng(12)
        out = []
        for k in range(16):
            s = 1 if k % 2 else -1
            z = rng.uniform(-3, 9)
            out.append(ball(Q, (s * np.interp(z, [-4, 2, 9], [2.6, 3.5, 2.8]), -1.9 - rng.uniform(0, 0.7), z), rng.uniform(0.12, 0.26)))
        return least(*out)
    go("sky_whale", [["body", (0, 0, 0), [piece("paint_blue", skin, 3000, 0.16, 0.6), piece("plaster_cream", belly, 3200, 0.14, 0.5), piece("stone_block", barn, 700, 0.08, 0.3), piece("rubber_dark", lambda Q: ball(sym(Q), (3.05, -2.75, 7.9), 0.3), 160, 0.07, 0.2)]],
                     ["fin_l", (-2.8, -3.6, 3.8), [piece("paint_blue", lambda Q: flipper(Q, -1), 700, 0.12, 0.4)]], ["fin_r", (2.8, -3.6, 3.8), [piece("paint_blue", lambda Q: flipper(Q, 1), 700, 0.12, 0.4)]],
                     ["tail", (0, -0.8, -11.4), [piece("paint_blue", fluke, 900, 0.12, 0.4)]]], ((0, -2.4, -0.5), 42.0, -38), 2.6)

if want("net_winch"):
    span((-1.7, -0.2, -1.9), (1.7, 3.6, 1.9))

    def frame(Q):
        m = sym(Q)
        return least(box(Q, (0, 0.15, 0), (1.5, 0.2, 1.7), 0.06), cap(m, (1.25, 0.2, 1.2), (1.1, 2.0, 0), 0.14), cap(m, (1.25, 0.2, -1.2), (1.1, 2.0, 0), 0.14), cap(Q, (-1.35, 1.95, 0), (1.35, 1.95, 0), 0.16), box(Q, (0, 0.75, -1.35), (0.7, 0.5, 0.35), 0.08))

    def rope(Q):
        r = np.hypot(Q[:, 1] - 1.95, Q[:, 2])
        return np.maximum(r - 0.72 - 0.05 * np.sin(Q[:, 0] * 34), np.abs(Q[:, 0]) - 0.78)

    def trim(Q):
        r = np.hypot(Q[:, 1] - 1.95, Q[:, 2])
        disc_ = np.maximum(np.abs(r - 0.55) - 0.48, np.abs(np.abs(Q[:, 0]) - 0.88) - 0.07)
        crank = least(cap(Q, (1.35, 1.95, 0), (1.55, 1.95, 0), 0.12), cap(Q, (1.5, 1.95, 0), (1.5, 2.8, 0.4), 0.08), cap(Q, (1.45, 2.8, 0.4), (1.7, 2.8, 0.4), 0.1))
        return least(disc_, crank, box(Q, (0, 1.33, -1.35), (0.5, 0.1, 0.25), 0.04))
    go("net_winch", [["body", (0, 0, 0), [piece("plates_steel", frame, 1500, 0.045, 0.15), piece("canvas_sail", rope, 1500, 0.035, 0.12), piece("paint_krell", trim, 1300, 0.04, 0.13), piece("glow_red", lambda Q: ball(Q, (0, 1.55, -1.35), 0.16), 80, 0.04, 0.1)]]], ((0, 1.4, 0), 7.6, -40))

if want("cloud_boat"):
    # a fishing boat 8 long that hangs under its own balloon; deck at y = 0
    span((-2.6, -1.8, -4.6), (2.6, 7.6, 4.9))

    def hull(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        w = np.interp(z, [-4, -3, 0, 2.5, 4.5], [1.0, 1.45, 1.7, 1.3, 0.06])
        low = np.interp(z, [-4, -2, 2.5, 4.5], [-0.9, -1.4, -1.35, 0.1])
        top = np.interp(z, [-4, 0, 4.5], [0.85, 0.5, 1.15])
        k = np.clip((y - low) / (top - low + 1e-6), 0, 1)
        d = np.maximum(np.maximum(x - w * k ** 0.4, low - y), np.maximum(y - top, np.abs(z - 0.2) - 4.35)) * 0.8
        d = np.maximum(d, -np.maximum(np.maximum(x - w * 0.86, -0.02 - y), np.abs(z) - 3.7))
        return groove(d, np.abs((y / 0.32) % 1.0 - 0.5) * 0.32, 0.02, 0.03)

    def bag(Q):
        a = np.arctan2(Q[:, 0], Q[:, 1] - 5.2)
        return ell(Q, (0, 5.2, 0.1), (1.95, 1.75, 3.7)) + 0.05 * np.abs(np.sin(a * 5))

    def rig(Q):
        m = sym(Q)
        ropes = least(*[cap(m, (1.45, 0.6, z), (1.5, 4.4, z * 1.1), 0.035) for z in (-2.6, 0.0, 2.4)])
        rod = chain(Q, [(0.9, 0.4, -3.2), (1.7, 2.2, -4.0), (2.5, 2.9, -4.4)], [0.07, 0.05, 0.025], 0.02)
        rail = np.maximum(np.abs(np.abs(Q[:, 0]) - np.interp(Q[:, 2], [-4, -3, 0, 2.5, 4.5], [0.98, 1.42, 1.66, 1.27, 0.08])) - 0.07, np.maximum(np.abs(Q[:, 1] - np.interp(Q[:, 2], [-4, 0, 4.5], [0.88, 0.53, 1.18])) - 0.07, np.abs(Q[:, 2] - 0.2) - 4.3))
        bands = np.maximum(np.abs(ell(Q, (0, 5.2, 0.1), (1.95, 1.75, 3.7))) - 0.07, least(*[np.abs(Q[:, 2] - c) - 0.09 for c in (-2.0, 0.1, 2.2)]))
        return least(ropes, rod, rail, bands)

    def fan(Q):
        P = Q - V(0, 0.9, -4.25)
        a = np.arctan2(P[:, 0], P[:, 1])
        r = np.hypot(P[:, 0], P[:, 1])
        bl = np.maximum(np.abs(np.sin(a * 1.5)) * r - 0.16, np.maximum(np.abs(P[:, 2] - 0.0) - 0.05, r - 0.85))
        return np.minimum(bl, cap(Q, (0, 0.9, -4.5), (0, 0.9, -3.8), 0.14))
    go("cloud_boat", [["body", (0, 0, 0), [piece("planks_wood", hull, 2200, 0.06, 0.2), piece("canvas_sail", bag, 1300, 0.08, 0.3), piece("brass_gold", rig, 2600, 0.04, 0.13)]], ["fan", (0, 0.9, -4.25), [piece("paint_red", fan, 500, 0.04, 0.12)]]], ((0, 2.8, 0), 17.0, -38), 1.2)

# ------------------------------------------------------------------ Seren: the Choir
if want("chime"):
    # a singing crystal 5 high held in a stone calyx; the crystal is a part
    span((-1.9, -0.2, -1.9), (1.9, 6.2, 1.9))

    def calyx(Q):
        t = fold(Q, 5)
        base = np.maximum(polar(Q)[0] - np.interp(Q[:, 1], [0, 0.25, 0.3, 0.9], [1.5, 1.4, 0.95, 0.6]), np.maximum(-0.2 - Q[:, 1], Q[:, 1] - 0.9))
        petal, _ = blade(t, [(0, 0.5, 0.5), (0, 1.3, 1.35), (0, 2.5, 1.45), (0, 3.2, 1.0)], [0.42, 0.62, 0.42, 0.05], [0.13, 0.11, 0.08, 0.04], (0, 0.4, 1))
        return least(base, petal)

    def gold(Q):
        r = polar(Q)[0]
        ring = np.maximum(np.abs(r - 1.0) - 0.09, np.abs(Q[:, 1] - 0.62) - 0.08)
        t = fold(Q, 5, math.pi / 5)
        bead = ball(t, (0, 0.62, 1.12), 0.15)
        return np.minimum(ring, bead)

    def gem(Q):
        t = fold(Q, 6)
        y = Q[:, 1]
        w = np.interp(y, [1.0, 1.7, 3.6, 5.6], [0.12, 0.62, 0.74, 0.04])
        return np.maximum(t[:, 2] - w, np.maximum(1.0 - y, y - 5.7)) * 0.8
    go("chime", [["body", (0, 0, 0), [piece("plaster_cream", calyx, 2000, 0.05, 0.17), piece("brass_gold", gold, 700, 0.04, 0.13)]], ["gem", (0, 1.0, 0), [piece("glow_cool", gem, 420, 0.07, 0.22)]]], ((0, 2.7, 0), 10.5, -30))

# ------------------------------------------------------------------ Solenne: the Sun Engine
if want("sun_engine"):
    # a golden sun in a crescent, 25 across, about its own middle.  The sun and its three rings are parts
    span((-13.5, -12.6, -3.4), (13.5, 12.5, 3.4))

    def horn(Q):
        r1 = np.hypot(Q[:, 0], Q[:, 1] - 0.6)
        r2 = np.hypot(Q[:, 0], Q[:, 1] - 3.0)
        d = smax(np.maximum(r1 - 11.9, 10.35 - r2), np.abs(Q[:, 2]) - 1.05, 0.25)
        a = np.arctan2(Q[:, 0], -(Q[:, 1] - 0.6))
        d = groove(d, np.abs((a * 26 / math.tau) % 1.0 - 0.5) * 2.8, 0.09, 0.14)
        foot = np.maximum(np.maximum(np.abs(Q[:, 0]) - np.interp(Q[:, 1], [-12.4, -11.2, -9.6], [3.4, 2.7, 1.5]), np.abs(Q[:, 2]) - np.interp(Q[:, 1], [-12.4, -11.2, -9.6], [2.0, 1.7, 1.2])), np.maximum(-12.4 - Q[:, 1], Q[:, 1] + 9.4))
        return np.minimum(d, foot)

    def trim(Q):
        r1 = np.hypot(Q[:, 0], Q[:, 1] - 0.6)
        r2 = np.hypot(Q[:, 0], Q[:, 1] - 3.0)
        edge = np.maximum(np.maximum(np.abs(r1 - 11.9) - 0.16, 10.2 - r2), np.abs(np.abs(Q[:, 2]) - 0.92) - 0.2)
        edge2 = np.maximum(np.maximum(np.abs(r2 - 10.35) - 0.14, r1 - 11.9), np.abs(np.abs(Q[:, 2]) - 0.92) - 0.18)
        pins = np.maximum(np.hypot(Q[:, 1], Q[:, 2]) - 0.5, np.abs(np.abs(Q[:, 0]) - 9.9) - 1.0)
        knob = ball(sym(Q), (11.1, 0.0, 0.0), 0.95)
        tip = ball(sym(Q), (10.05, 6.95, 0.0), 0.5)
        return least(edge, edge2, pins, knob, tip)

    def sun(Q):
        r = np.linalg.norm(Q, axis=1)
        a = np.arctan2(Q[:, 0], Q[:, 2])
        d = r - 3.1
        d = groove(d, np.abs((a * 12 / math.tau) % 1.0 - 0.5) * np.hypot(Q[:, 0], Q[:, 2]) * math.tau / 12, 0.08, 0.13)
        return groove(d, np.abs(np.abs(Q[:, 1]) - 1.1), 0.08, 0.13)

    def rays(Q):
        r = np.hypot(Q[:, 0], Q[:, 1])
        a = np.arctan2(Q[:, 0], Q[:, 1])
        ring = smax(np.abs(r - 4.5) - 0.34, np.abs(Q[:, 2]) - 0.26, 0.05)
        k = np.round(a / (math.tau / 16)) * (math.tau / 16)
        u, v = r * np.sin(a - k), r * np.cos(a - k)
        long = np.where(np.round(a / (math.tau / 16)) % 2 == 0, 6.1, 5.5)
        w = np.clip((long - v) / (long - 4.6), 0, 1) * 0.42
        spike = np.maximum(np.abs(u + 0.16 * np.sin((v - 4.6) * 3.4)) - w, np.maximum(np.maximum(4.6 - v, v - long), np.abs(Q[:, 2]) - 0.14))
        return np.minimum(ring, spike)

    def band(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        a = np.arctan2(Q[:, 0], Q[:, 2])
        ring = smax(np.abs(r - 7.0) - 0.22, np.abs(Q[:, 1]) - 0.62, 0.05)
        k = np.round(a / (math.tau / 12)) * (math.tau / 12)
        P = np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)
        return least(ring, ball(P, (0, 0, 7.2), 0.36), np.maximum(np.abs(np.abs(Q[:, 1]) - 0.62) - 0.1, np.abs(r - 7.0) - 0.32))

    def hoopr(Q):
        r = np.hypot(Q[:, 1], Q[:, 2])
        a = np.arctan2(Q[:, 1], Q[:, 2])
        ring = smax(np.abs(r - 8.6) - 0.3, np.abs(Q[:, 0]) - 0.5, 0.06)
        k = np.abs((a * 24 / math.tau) % 1.0 - 0.5) * math.tau / 24 * r
        ring = smax(ring, -np.maximum(np.maximum(k - 0.55, np.abs(np.abs(Q[:, 0]) - 0.5) - 0.14), np.abs(r - 8.6) - 0.16), 0.03)
        return ring

    def hoopg(Q):
        r = np.hypot(Q[:, 1], Q[:, 2])
        a = np.arctan2(Q[:, 1], Q[:, 2])
        k = np.abs((a * 24 / math.tau) % 1.0 - 0.5) * math.tau / 24 * r
        return np.maximum(np.maximum(k - 0.5, np.abs(np.abs(Q[:, 0]) - 0.4) - 0.05), np.abs(r - 8.6) - 0.12)
    span((-13.5, -12.6, -9.4), (13.5, 12.5, 9.4))
    go("sun_engine", [["body", (0, 0, 0), [piece("glyph_stone", horn, 3200, 0.16, 0.6), piece("brass_gold", trim, 3000, 0.11, 0.4)]],
                      ["core", (0, 0, 0), [piece("brass_gold", sun, 1800, 0.12, 0.44)]],
                      ["ring_a", (0, 0, 0), [piece("brass_gold", rays, 3000, 0.08, 0.3)]],
                      ["ring_b", (0, 0, 0), [piece("brass_gold", band, 2600, 0.10, 0.36)]],
                      ["ring_c", (0, 0, 0), [piece("brass_gold", hoopr, 2800, 0.11, 0.4), piece("glow_warm", hoopg, 1400, 0.08, 0.3)]]], ((0, 0, 0), 43.0, -22), 2.0)

if want("sun_pyramid"):
    # the stepped hill it stands on: 22 wide, 15.4 deep, 8 high, with a stair up the front (+Z)
    span((-12.0, -0.6, -10.4), (12.0, 9.8, 8.2))

    def steps_(Q):
        P = Q - V(0, 0, -2.0)
        out = []
        for k in range(4):
            w = (22.0 - k * 4.5) * 0.5
            t = np.maximum(np.maximum(np.abs(P[:, 0]) - w + (Q[:, 1] - k * 2.0) * 0.1, np.abs(P[:, 2]) - w * 0.7 + (Q[:, 1] - k * 2.0) * 0.1), np.maximum(k * 2.0 - 0.6 - Q[:, 1], Q[:, 1] - k * 2.0 - 1.85))
            out.append(groove(t, np.where(np.abs(P[:, 2]) > w * 0.7 - 0.5, np.abs((Q[:, 0] / 1.9 + 0.5 * k) % 1.0 - 0.5) * 1.9, np.abs((Q[:, 2] / 1.9 + 0.5 * k) % 1.0 - 0.5) * 1.9), 0.05, 0.1))
        return least(*out)

    def stair(Q):
        k = np.clip(np.floor(6.7 - Q[:, 2]), 0, 7)
        d = np.maximum(np.maximum(np.abs(Q[:, 0]) - 2.0, Q[:, 1] - (k + 1.0)), np.maximum(-0.6 - Q[:, 1], np.maximum(Q[:, 2] - 6.7, -1.4 - Q[:, 2])))
        cheek = np.maximum(np.maximum(np.abs(np.abs(Q[:, 0]) - 2.5) - 0.5, Q[:, 1] - np.clip(8.6 - (Q[:, 2] + 0.8), 0.8, 8.7)), np.maximum(-0.6 - Q[:, 1], np.maximum(Q[:, 2] - 7.4, -1.4 - Q[:, 2])))
        return np.minimum(d * 0.8, cheek * 0.7)

    def gold(Q):
        P = Q - V(0, 0, -2.0)
        out = []
        for k in range(4):
            w = (22.0 - k * 4.5) * 0.5
            b = np.maximum(np.abs(P[:, 0]) - w, np.abs(P[:, 2]) - w * 0.7)
            out.append(np.maximum(np.abs(b + 0.12) - 0.2, np.abs(Q[:, 1] - k * 2.0 - 1.9) - 0.14))
        orb = ball(sym(Q), (2.5, 1.35, 6.9), 0.55)
        return least(orb, np.maximum(least(*out), 2.05 - np.abs(Q[:, 0]) - (Q[:, 2] < -1.4) * 9))

    def suns(Q):
        # a rayed disc cut on either side of the stair, on the lowest step
        m = sym(Q) - V(7.0, 0.95, 5.62)
        r = np.hypot(m[:, 0], m[:, 1])
        a = np.arctan2(m[:, 0], m[:, 1])
        disc_ = np.maximum(r - 0.42, np.abs(m[:, 2]) - 0.2)
        ray = np.maximum(np.maximum(np.abs(np.sin(a * 6)) * r * 0.16 - 0.055, np.abs(r - 0.68) - 0.17), np.abs(m[:, 2]) - 0.16)
        return np.minimum(disc_, ray)
    go("sun_pyramid", [["body", (0, 0, 0), [piece("glyph_stone", steps_, 2600, 0.13, 0.5), piece("stone_block", stair, 5200, 0.065, 0.24), piece("brass_gold", lambda Q: np.minimum(gold(Q), suns(Q)), 6500, 0.055, 0.2)]]], ((0, 3.6, -1.5), 38.0, -28), 1.6)

if want("sun_wall"):
    # a bay of the arena wall, 6.9 wide, 7.4 high: pilasters, a cornice, and a golden sun in a niche.  Front +Z
    span((-3.6, -0.5, -1.0), (3.6, 7.7, 1.3))

    def stone(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        wall = box(Q, (0, 3.2, -0.05), (3.42, 3.7, 0.55), 0.04)
        niche = np.maximum(np.maximum(x - 1.75, np.where(y > 3.9, np.hypot(x, y - 3.9) - 1.75, -9)), np.maximum(0.95 - y, 0.18 - z))
        wall = smax(wall, -niche, 0.04)
        wall = groove(wall, np.where(x > 1.9, np.abs((y / 1.1) % 1.0 - 0.5) * 1.1, 9), 0.04, 0.07)
        pil = np.maximum(np.maximum(np.abs(x - 2.95) - np.interp(y, [0, 0.5, 0.55, 6.0, 6.05, 6.6], [0.6, 0.55, 0.42, 0.36, 0.5, 0.58]), np.abs(z - 0.45) - 0.32), np.maximum(-0.4 - y, y - 6.6))
        corn = np.maximum(np.maximum(x - 3.45, z - np.interp(y, [6.5, 6.8, 7.05], [0.7, 0.95, 1.1])), np.maximum(np.maximum(6.5 - y, y - 7.1), -0.7 - z))
        sill = box(Q, (0, 0.75, 0.55), (2.1, 0.22, 0.22), 0.04)
        return least(wall, pil, corn, sill)

    def gold(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        r, a = np.hypot(x, y - 3.7), np.arctan2(x, y - 3.7)
        disc_ = np.maximum(r - 0.62, np.abs(z - 0.28) - 0.17)
        ringd = np.maximum(np.abs(r - 0.82) - 0.09, np.abs(z - 0.28) - 0.14)
        k = np.round(a / (math.tau / 16)) * (math.tau / 16)
        u, v = r * np.sin(a - k), r * np.cos(a - k)
        long = np.where(np.round(a / (math.tau / 16)) % 2 == 0, 1.6, 1.32)
        ray = np.maximum(np.abs(u) - 0.17 * np.clip((long - v) / 0.7, 0, 1), np.maximum(np.maximum(0.86 - v, v - long), np.abs(z - 0.25) - 0.11))
        arch = np.maximum(np.abs(np.where(y > 3.9, np.hypot(x, y - 3.9), np.abs(x)) - 1.8) - 0.09, np.maximum(np.abs(z - 0.5) - 0.09, 0.95 - y))
        top = np.maximum(np.maximum(np.abs(x) - 3.48, np.abs(y - 7.2) - 0.11), np.abs(z - 0.2) - 0.98)
        return least(disc_, ringd, ray, arch, top)
    go("sun_wall", [["body", (0, 0, 0), [piece("glyph_stone", stone, 1900, 0.075, 0.28), piece("brass_gold", gold, 2200, 0.05, 0.18)]]], ((0, 3.6, 0), 15.0, -28), 1.2)

# ------------------------------------------------------------------ Verdance: the Sunken Observatory
if want("observatory"):
    # 18 across, 15 high, its door towards +Z.  The great telescope looks out through the slit; the dome has a hole in its back
    span((-10.2, -1.4, -10.2), (10.2, 16.0, 11.4))

    def P12(Q, n, off=0.0):
        a = np.arctan2(Q[:, 0], Q[:, 2]) - off
        k = np.round(a / (math.tau / n)) * (math.tau / n)
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)

    def drum(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        d = np.maximum(r - np.interp(y, [-1.2, 0, 0.6, 0.65, 4.0, 4.05, 4.7], [9.4, 9.2, 9.0, 8.5, 8.4, 8.8, 9.0]), np.maximum(-1.2 - y, y - 4.7))
        d = np.maximum(d, -np.maximum(r - 7.6, 0.3 - y))
        d = groove(d, np.where(y > 0.7, np.abs((y / 0.85) % 1.0 - 0.5) * 0.85, 9), 0.05, 0.08)
        t = P12(Q, 12, math.pi / 12)
        pil = np.maximum(np.maximum(np.abs(t[:, 0]) - 0.55, np.abs(t[:, 2] - 8.6) - 0.45), np.maximum(-1.0 - y, y - 4.4))
        porch = np.maximum(np.maximum(np.abs(Q[:, 0]) - np.interp(y, [0, 5.4], [3.3, 2.9]), np.abs(Q[:, 2] - 8.6) - 1.7), np.maximum(-1.2 - y, y - 5.6))
        lintel = np.maximum(np.maximum(np.abs(Q[:, 0]) - np.interp(y, [5.5, 6.1, 7.6], [3.6, 3.5, 0.2]), np.abs(Q[:, 2] - 8.7) - 1.9), np.maximum(5.5 - y, y - 7.6))
        door = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.7, np.where(y > 2.9, np.hypot(Q[:, 0], y - 2.9) - 1.7, -9)), np.maximum(-0.4 - y, 8.2 - Q[:, 2]))
        d = least(d, pil, porch, lintel)
        d = np.maximum(d, -door)
        return d + 0.05 * noise(Q, 0.8)

    def dome(Q):
        P = Q - V(0, 4.5, 0)
        r = np.linalg.norm(P, axis=1)
        d = np.abs(r - 8.0) - 0.2
        a = np.arctan2(P[:, 0], P[:, 2])
        rib = np.maximum(np.abs(r - 8.18) - 0.2, np.abs(np.sin(a * 8)) * np.hypot(P[:, 0], P[:, 2]) / 8.0 - 0.17)
        d = np.maximum(np.minimum(d, rib), -P[:, 1])
        slit = np.maximum(np.abs(P[:, 0]) - 1.7, np.maximum(-1.2 - P[:, 2], 1.0 - P[:, 1]))
        hole = least(ell(P, (-5.2, 5.6, -4.2), (2.9, 2.6, 2.7)), ell(P, (-7.2, 3.0, -2.6), (1.8, 2.0, 2.3)), ell(P, (-2.6, 7.4, -4.6), (1.7, 1.6, 1.6))) + 0.45 * noise(Q, 0.55)
        return np.maximum(np.maximum(d, -slit), -hole) * 0.8

    def gold(Q):
        P = Q - V(0, 4.5, 0)
        r = np.linalg.norm(P, axis=1)
        frame = np.maximum(np.maximum(np.abs(np.abs(P[:, 0]) - 1.75) - 0.16, np.abs(r - 8.25) - 0.26), np.maximum(-1.3 - P[:, 2], -P[:, 1]))
        belt = np.maximum(np.abs(np.hypot(P[:, 0], P[:, 2]) - 8.35) - 0.2, np.abs(P[:, 1] - 0.25) - 0.22)
        belt = np.maximum(belt, 1.7 - np.where(P[:, 2] > 0, np.abs(P[:, 0]), 9))
        eye = np.minimum(hoop(Q, (0, 6.45, 10.6), Z, 0.55, 0.11), ball(Q, (0, 6.45, 10.55), 0.24))
        arch = np.maximum(np.abs(np.where(Q[:, 1] > 2.9, np.hypot(Q[:, 0], Q[:, 1] - 2.9), np.abs(Q[:, 0])) - 1.85) - 0.12, np.maximum(np.abs(Q[:, 2] - 10.3) - 0.12, -0.2 - Q[:, 1]))
        return least(frame, belt, eye, arch)

    A, B = V(0, 5.0, -2.6), V(0, 15.0, 6.6)
    U = (B - A) / np.linalg.norm(B - A)

    def along(Q):
        P = Q - A
        s = P @ U
        return s, np.linalg.norm(P - np.outer(s, U), axis=1)

    def scope(Q):
        s, r = along(Q)
        L = float(np.linalg.norm(B - A))
        tube = np.maximum(r - np.interp(s, [0, 0.6, 0.65, 5.0, 5.05, 9.6, 9.65, L], [0.55, 0.6, 0.85, 0.85, 1.05, 1.05, 1.3, 1.36]), np.maximum(-s, s - L))
        tube = np.maximum(tube, -np.maximum(r - 1.12, L - 0.5 - s))
        bands = least(*[np.maximum(np.abs(r - w) - 0.12, np.abs(s - h) - 0.18) for h, w in ((1.5, 0.92), (4.4, 0.92), (7.2, 1.12), (9.0, 1.12))])
        finder = np.minimum(cap(Q, tuple(A + U * 2.0 + V(1.25, 0, 0)), tuple(A + U * 6.4 + V(1.25, 0, 0)), 0.2, 0.26), cap(Q, tuple(A + U * 4.4 + V(1.25, 0, 0)), tuple(A + U * 4.4), 0.1))
        return least(tube, bands, finder)

    def mount(Q):
        m = sym(Q)
        return least(cap(m, (1.9, 0.4, -0.4), (1.35, 7.3, -0.4), 0.36, 0.26), cap(Q, (-1.5, 7.3, -0.4), (1.5, 7.3, -0.4), 0.3), np.maximum(np.hypot(Q[:, 0], Q[:, 2] + 0.4) - 2.8, np.abs(Q[:, 1] - 0.45) - 0.22))

    def lens(Q):
        s, r = along(Q)
        L = float(np.linalg.norm(B - A))
        return np.maximum(r - 1.14, np.abs(s - (L - 0.45)) - 0.08)

    def rune(Q):
        t = P12(Q, 12)
        return np.maximum(np.maximum(np.abs(np.hypot(t[:, 0], t[:, 1] - 2.4) - 0.5) - 0.1, np.abs(t[:, 2] - 8.5) - 0.1), 3.4 - np.where(Q[:, 2] > 0, np.abs(Q[:, 0]), 9))
    go("observatory", [["body", (0, 0, 0), [piece("glyph_stone", drum, 4200, 0.13, 0.5), piece("copper_dome", dome, 5200, 0.12, 0.45), piece("brass_gold", gold, 2600, 0.085, 0.32), piece("glow_cool", rune, 1100, 0.07, 0.26)]],
                       ["scope", (0, 7.3, -0.4), [piece("brass_gold", scope, 3000, 0.075, 0.28), piece("iron_cast", mount, 900, 0.1, 0.36), piece("glass_green", lens, 200, 0.08, 0.26)]]], ((0, 6.2, 0), 36.0, -32), 1.6)

# ------------------------------------------------------------------ Haven: the ship that brought everybody
if want("verdance_one"):
    # 34 long, nose towards +Z, half settled into the hill it landed on; two hundred years of moss on its back
    span((-9.0, -5.5, -19.0), (9.0, 11.5, 18.5))

    def Rh(z):
        return np.interp(z, [-15, -12, -4, 6, 11, 14.5, 17.2], [3.9, 4.6, 5.0, 4.8, 3.9, 2.2, 0.15])

    def hull(Q):
        r = np.hypot(Q[:, 0], (Q[:, 1] - 2.0) * 1.06)
        d = np.maximum(r - Rh(Q[:, 2]), np.maximum(-15 - Q[:, 2], Q[:, 2] - 17.3)) * 0.85
        d = groove(d, np.abs((Q[:, 2] / 3.4) % 1.0 - 0.5) * 3.4, 0.06, 0.1)
        a = np.arctan2(Q[:, 0], Q[:, 1] - 2.0)
        d = groove(d, np.abs((a * 10 / math.tau) % 1.0 - 0.5) * r * math.tau / 10, 0.05, 0.08)
        lock = np.maximum(np.maximum(np.abs(Q[:, 2] - 1.5) - 1.5, np.abs(Q[:, 1] - 0.6) - 1.9), 3.9 - np.abs(Q[:, 0]))
        torn = ell(Q, (3.6, 5.6, -6.5), (1.7, 1.6, 2.4)) + 0.4 * noise(Q, 0.6)
        return np.maximum(np.maximum(d, -lock), -np.maximum(torn, -(r - 4.2)))

    def paint_(Q):
        r = np.hypot(Q[:, 0], (Q[:, 1] - 2.0) * 1.06)
        skin_ = np.abs(r - Rh(Q[:, 2]) - 0.05) - 0.07
        band = np.maximum(skin_, np.minimum(np.abs(Q[:, 2] - 8.6) - 0.7, np.abs(Q[:, 2] - 10.4) - 0.3))
        m = sym(Q)
        fin, _ = blade(Q, [(0, 5.8, -8.5), (0, 8.6, -12.0), (0, 11.0, -15.4)], [2.9, 1.9, 0.8], [0.3, 0.24, 0.14], (1, 0, 0))
        wing, _ = blade(m, [(3.9, 1.0, -7.5), (6.4, 0.2, -10.6), (8.6, -0.6, -13.8)], [2.8, 1.9, 0.7], [0.32, 0.26, 0.15], (0, 1, 0))
        frame = np.maximum(np.abs(np.maximum(np.abs(Q[:, 2] - 1.5) - 1.55, np.abs(Q[:, 1] - 0.6) - 1.95)) - 0.14, np.abs(np.abs(Q[:, 0]) - 4.9) - 0.25)
        return least(band, fin, wing, frame)

    def engines(Q):
        out = []
        for x, y in ((-2.3, 0.7), (2.3, 0.7), (0.0, 4.5)):
            r = np.hypot(Q[:, 0] - x, Q[:, 1] - y)
            z = Q[:, 2]
            bell = np.maximum(np.abs(r - np.interp(z, [-18.4, -16.4, -14.6], [2.0, 1.35, 1.1])) - 0.14, np.maximum(-18.4 - z, z + 14.6))
            out += [bell, np.maximum(np.abs(r - 1.55) - 0.12, np.abs(z + 17.0) - 0.16), np.maximum(r - 0.6, np.abs(z + 15.6) - 0.9)]
        legs = [chain(sym(Q), [(3.2, -0.6, z), (5.2, -2.4, z * 1.05), (5.4, -4.6, z * 1.05)], [0.42, 0.36, 0.32], 0.12) for z in (9.0, -9.0)]
        dish = np.minimum(cap(Q, (0, 6.6, 3.8), (0, 8.4, 3.8), 0.14), np.maximum(np.abs(np.linalg.norm(Q - V(0, 10.2, 4.4), axis=1) - 1.7) - 0.09, np.linalg.norm(Q - V(0, 8.8, 3.9), axis=1) - 1.35))
        return least(dish, *out, *legs)

    def windows(Q):
        m = sym(Q)
        out = [np.maximum(np.maximum(np.abs(m[:, 2] - z) - 0.36, np.abs(m[:, 1] - 3.3) - 0.3), np.abs(np.hypot(m[:, 0], (m[:, 1] - 2) * 1.06) - Rh(m[:, 2]) - 0.02) - 0.08) for z in (-9, -7.4, -5.8, -4.2, -2.6, 4.2, 5.8)]
        bridge = np.maximum(np.maximum(np.abs(np.hypot(Q[:, 0], (Q[:, 1] - 2) * 1.06) - Rh(Q[:, 2]) - 0.03) - 0.1, np.abs(Q[:, 2] - 12.7) - 0.75), 3.1 - Q[:, 1])
        bridge = np.maximum(bridge, 0.12 - np.abs((Q[:, 0] / 1.1) % 1.0 - 0.5) * 1.1)
        return least(bridge, *out)

    def moss(Q):
        r = np.hypot(Q[:, 0], (Q[:, 1] - 2.0) * 1.06)
        n = noise(Q, 0.35) + 0.5 * noise(Q, 0.9)
        top = 5.4 - Q[:, 1] + n * 2.6
        return np.maximum(np.maximum(np.abs(r - Rh(Q[:, 2]) - 0.08) - 0.2, top), np.maximum(-13.5 - Q[:, 2], Q[:, 2] - 11.8)) * 0.6
    paint(moss_green=((0.33, 0.5, 0.22), 0.95, 0))
    go("verdance_one", [["body", (0, 0, 0), [piece("plates_steel", hull, 4200, 0.17, 0.65), piece("paint_red", paint_, 2600, 0.12, 0.45), piece("iron_cast", engines, 3800, 0.11, 0.4), piece("glow_warm", windows, 1200, 0.09, 0.32), piece("moss_green", moss, 2400, 0.15, 0.55)]]], ((0, 1.5, -0.5), 56.0, -52), 2.4)

# ------------------------------------------------------------------ Tessaly: Frostline Station and the caves
if want("greenhouse"):
    # a dome of glass on an iron frame, 9.4 across and 5.6 high, its porch towards +Z; the glass and the plants inside are put in by the game
    span((-5.0, -0.5, -5.0), (5.0, 6.4, 6.8))

    def ico():
        g = (1 + 5 ** 0.5) / 2
        v = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
        v = [np.array(p) / np.linalg.norm(p) for p in v]
        f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        e = set()
        for t in f:
            m = []
            for i in range(3):
                p = v[t[i]] + v[t[(i + 1) % 3]]
                m.append(p / np.linalg.norm(p))
            for i in range(3):
                for q in ((v[t[i]], m[i]), (m[i], v[t[(i + 1) % 3]]), (m[i], m[(i + 1) % 3])):
                    k = tuple(sorted((tuple(np.round(q[0], 4)), tuple(np.round(q[1], 4)))))
                    e.add(k)
        return e
    EDGES = [(np.array(a) * 4.6 + V(0, 0.9, 0), np.array(b) * 4.6 + V(0, 0.9, 0)) for a, b in ico() if max(a[1], b[1]) > -0.12]

    def frame(Q):
        d = least(*[cap(Q, tuple(a), tuple(b), 0.075) for a, b in EDGES])
        r = np.hypot(Q[:, 0], Q[:, 2])
        base = np.maximum(np.abs(r - 4.62) - 0.24, np.abs(Q[:, 1] - 0.45) - 0.6)
        inporch = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.15, Q[:, 1] - 2.7), 3.2 - Q[:, 2])
        d = np.maximum(np.minimum(d, base), -inporch)
        porch = np.maximum(np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 1.25, Q[:, 1] - 2.7)) - 0.12, np.abs(Q[:, 2] - 5.1) - 1.05), -0.4 - Q[:, 1])
        return np.minimum(d, porch)

    go("greenhouse", [["body", (0, 0, 0), [piece("iron_cast", frame, 9000, 0.055, 0.2)]]], ((0, 2.5, 0.4), 20.0, -32), 1.2)

if want("snowcat"):
    # a tracked snow lorry 5.6 long, cab at +Z
    span((-1.9, -0.1, -3.2), (1.9, 3.4, 3.2))

    def bodyc(Q):
        cab = np.maximum(box(Q, (0, 1.95, 1.35), (1.2, 0.95, 1.0), 0.18), -least(box(Q, (0, 2.25, 2.3), (0.98, 0.42, 0.3), 0.06), box(Q, (0, 2.25, 1.35), (1.5, 0.4, 0.62), 0.06)))
        nose = box(Q, (0, 1.25, 2.55), (1.05, 0.36, 0.45), 0.12)
        bed = np.maximum(box(Q, (0, 1.45, -1.35), (1.25, 0.5, 1.45), 0.06), -box(Q, (0, 1.9, -1.35), (1.1, 0.7, 1.3), 0.04))
        return least(cab, nose, bed)

    def tracks(Q):
        x = np.abs(np.abs(Q[:, 0]) - 1.35) - 0.36
        y, z = Q[:, 1] - 0.55, Q[:, 2]
        e = np.maximum(np.abs(z) - 2.2, 0)
        loop = np.hypot(e, y) - 0.52
        t = np.maximum(np.minimum(np.maximum(np.abs(loop) - 0.09, x), np.maximum(loop, x + 0.14)), x)
        lug = np.maximum(np.maximum(np.abs(loop - 0.1) - 0.07, x), np.abs((z / 0.4) % 1.0 - 0.5) * 0.4 - 0.09)
        wheels = least(*[np.maximum(np.hypot(y + 0.02, z - c) - 0.36, x + 0.02) for c in (-2.1, -1.05, 0, 1.05, 2.1)])
        return least(t, lug, wheels, box(Q, (0, 0.85, 0), (1.0, 0.14, 2.4), 0.04))

    def bits(Q):
        plough = np.maximum(np.maximum(np.abs(np.hypot(Q[:, 1] - 1.0, Q[:, 2] - 3.7) - 0.95) - 0.06, np.abs(Q[:, 0]) - 1.6), np.maximum(Q[:, 2] - 3.05, np.abs(Q[:, 1] - 0.65) - 0.6))
        rack = least(cap(sym(Q), (0.95, 3.02, 0.6), (0.95, 3.02, 2.1), 0.05), cap(Q, (-0.95, 3.02, 0.6), (0.95, 3.02, 0.6), 0.05), cap(Q, (-0.95, 3.02, 2.1), (0.95, 3.02, 2.1), 0.05))
        pipe = cap(Q, (1.05, 1.6, 0.25), (1.05, 3.1, 0.2), 0.09)
        load = least(*[np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.34, np.abs(Q[:, 1] - 1.75) - 0.5) for x, z in ((-0.6, -0.7), (0.25, -0.75), (-0.3, -1.6), (0.65, -1.7))])
        return least(plough, rack, pipe, load)
    go("snowcat", [["body", (0, 0, 0), [piece("paint_red", bodyc, 1500, 0.05, 0.17), piece("iron_cast", tracks, 8000, 0.03, 0.1), piece("steel_part", bits, 1500, 0.045, 0.15), piece("glow_warm", lambda Q: ball(sym(Q), (0.72, 1.3, 2.98), 0.15), 90, 0.04, 0.12), piece("glow_cool", lambda Q: least(box(Q, (0, 2.25, 2.12), (0.98, 0.42, 0.05)), box(Q, (0, 2.25, 1.35), (1.12, 0.4, 0.62))), 160, 0.06, 0.18)]]], ((0, 1.4, 0), 10.5, -36))

if want("ice_cave"):
    # the mouth of a cave under the glacier: 18 wide, 9 high, 13 deep, open towards +Z and closed behind
    span((-9.6, -1.2, -8.4), (9.6, 9.8, 6.6))
    rng = np.random.default_rng(21)
    TEETH = [(rng.uniform(-3.4, 3.4), rng.uniform(1.0, 5.0), rng.uniform(0.9, 2.3)) for _ in range(20)]

    def ice(Q):
        d = ell(Q, (0, 0.6, -1.6), (9.0, 8.2, 6.4))
        d = smin(d, ell(Q, (-6.2, 0.2, 1.6), (3.0, 5.4, 3.4)), 1.0)
        d = smin(d, ell(Q, (6.0, 0.2, 1.2), (3.2, 6.4, 3.6)), 1.0)
        d = d + 0.7 * noise(Q, 0.35) + 0.22 * np.abs(np.sin(Q[:, 0] * 1.7 + Q[:, 2] * 0.8))
        hole = np.maximum(np.hypot(Q[:, 0] / 4.3, (Q[:, 1] - 0.2) / 5.1) - 1.0 + 0.10 * noise(Q, 0.6), -4.6 - Q[:, 2]) * 3.6
        d = np.maximum(smax(d, -hole, 0.35), -1.2 - Q[:, 1])
        return d * 0.75

    def icicles(Q):
        out = []
        for x, z, l in TEETH:
            y = 0.2 + 5.1 * math.sqrt(max(0.05, 1 - (x / 4.3) ** 2)) + 0.3
            out.append(cap(Q, (x, y, z), (x, y - l, z), 0.26, 0.02))
        for x, z, h in ((-5.2, 5.0, 2.8), (-6.6, 4.4, 1.8), (5.4, 5.0, 2.3), (6.8, 4.0, 3.2), (-4.2, 5.6, 1.3), (4.4, 5.8, 1.2)):
            out.append(cap(Q, (x, -0.8, z), (x * 1.06, h, z + 0.3), 0.62, 0.05))
        return least(*out)
    go("ice_cave", [["body", (0, 0, 0), [piece("ice_pale", ice, 4200, 0.17, 0.65)]], ["teeth", (0, 0, 0), [piece("ice_pale", icicles, 2200, 0.08, 0.3)]]], ((0, 3.4, 0), 30.0, -24), 1.6)

# ------------------------------------------------------------------ Embrys: Cinder Rest
if want("gauge_tower"):
    # 14 high; a pressure gauge the size of a cart wheel on either face.  The needle (about its own middle, Z) is a part
    span((-3.4, -0.3, -3.0), (3.4, 14.6, 3.0))

    def iron(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        base = np.maximum(polar(fold(Q, 8))[0] * 0 + fold(Q, 8)[:, 2] - np.interp(y, [0, 0.6, 0.65, 1.2], [2.3, 2.2, 1.7, 1.6]), np.maximum(-0.3 - y, y - 1.2))
        m = np.stack([x, y, z], axis=1)
        legs = cap(m, (1.45, 1.0, 1.45), (0.85, 8.6, 0.85), 0.17, 0.14)
        hoops = least(*[np.maximum(np.abs(np.maximum(x, z) - np.interp(h, [1, 8.6], [1.45, 0.85])) - 0.1, np.abs(y - h) - 0.1) for h in (3.0, 5.0, 7.0)])
        cross = least(*[np.minimum(cap(m, (np.interp(h, [1, 8.6], [1.45, 0.85]) * 0.0, h, np.interp(h, [1, 8.6], [1.45, 0.85])), (np.interp(h + 2, [1, 8.6], [1.45, 0.85]), h + 2, np.interp(h + 2, [1, 8.6], [1.45, 0.85])), 0.07), cap(m, (np.interp(h, [1, 8.6], [1.45, 0.85]), h, 0.0), (np.interp(h + 2, [1, 8.6], [1.45, 0.85]), h + 2, np.interp(h + 2, [1, 8.6], [1.45, 0.85])), 0.07)) for h in (1.0, 3.0, 5.0)])
        deck = np.maximum(polar(Q)[0] - 1.9, np.abs(y - 8.7) - 0.14)
        drum = np.maximum(np.hypot(Q[:, 0], y - 11.2) - 2.25, z - 0.62)
        return least(base, legs, hoops, cross, deck, drum)

    def copper(Q):
        y, z = Q[:, 1], np.abs(Q[:, 2])
        r = np.hypot(Q[:, 0], y - 11.2)
        rim = np.maximum(np.abs(r - 2.25) - 0.2, np.abs(z - 0.62) - 0.18)
        bolts = least(*[ball(np.stack([Q[:, 0], y, z], axis=1), (math.sin(k * math.tau / 12) * 2.25, 11.2 + math.cos(k * math.tau / 12) * 2.25, 0.82), 0.12) for k in range(12)])
        pipe = least(cap(Q, (0, 1.0, 0), (0, 9.4, 0), 0.42), *[np.maximum(polar(Q)[0] - 0.56, np.abs(y - h) - 0.14) for h in (2.4, 4.6, 6.8)])
        side_ = chain(Q, [(1.9, 0.2, 0.4), (2.6, 2.6, 0.2), (2.7, 9.2, 0.0), (2.2, 10.4, 0.0)], [0.2, 0.2, 0.2, 0.18], 0.1)
        valve = np.minimum(np.maximum(np.abs(np.hypot(Q[:, 1] - 3.6, Q[:, 2]) - 0.5) - 0.08, np.abs(Q[:, 0] - 3.05) - 0.08), cap(Q, (2.6, 3.6, 0), (3.1, 3.6, 0), 0.08))
        stack_ = np.maximum(np.hypot(Q[:, 0], Q[:, 2]) - np.interp(y, [13.2, 13.9, 14.1, 14.4], [0.5, 0.42, 0.62, 0.5]), np.maximum(13.2 - y, y - 14.4))
        return least(rim, bolts, pipe, side_, valve, stack_)

    def face(Q):
        return np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 11.2) - 2.05, np.abs(np.abs(Q[:, 2]) - 0.62) - 0.07)

    def ticks(Q):
        a, r = np.arctan2(Q[:, 0], Q[:, 1] - 11.2), np.hypot(Q[:, 0], Q[:, 1] - 11.2)
        k = np.round(a / (math.tau / 20)) * (math.tau / 20)
        long = np.where(np.round(a / (math.tau / 20)) % 5 == 0, 0.34, 0.18)
        return np.maximum(np.maximum(np.maximum(np.abs(r * np.sin(a - k)) - 0.055, np.abs(r - 1.68) - long), np.abs(np.abs(Q[:, 2]) - 0.7) - 0.05), np.abs(a) - 2.4)

    def needle(Q):
        out = []
        for s in (1, -1):
            P = Q - V(0, 11.2, 0.8 * s)
            out.append(np.maximum(np.maximum(np.abs(P[:, 0]) - np.interp(P[:, 1], [-0.5, 0, 1.6], [0.16, 0.13, 0.015]), np.maximum(-0.5 - P[:, 1], P[:, 1] - 1.6)), np.abs(P[:, 2]) - 0.05))
            out.append(np.maximum(np.hypot(P[:, 0], P[:, 1]) - 0.24, np.abs(P[:, 2]) - 0.09))
        return least(*out)
    go("gauge_tower", [["body", (0, 0, 0), [piece("iron_cast", iron, 5200, 0.07, 0.25), piece("rust_pipe", copper, 3200, 0.06, 0.22), piece("plaster_cream", face, 300, 0.12, 0.4), piece("rubber_dark", ticks, 1300, 0.035, 0.12)]],
                       ["needle", (0, 11.2, 0), [piece("glow_red", needle, 700, 0.035, 0.12)]]], ((0, 7.2, 0), 27.0, -30), 1.4)

if want("ore_cart"):
    span((-1.0, -0.1, -1.5), (1.0, 2.1, 1.5))

    def tub(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        w, l = np.interp(y, [0.55, 1.55], [0.5, 0.86]), np.interp(y, [0.55, 1.55], [0.95, 1.3])
        d = np.maximum(np.maximum(x - w, z - l), np.maximum(0.55 - y, y - 1.55))
        d = np.maximum(d, -np.maximum(np.maximum(x - w + 0.1, z - l + 0.1), 0.7 - y))
        lip = np.maximum(np.abs(np.maximum(x - 0.86, z - 1.3)) - 0.08, np.abs(y - 1.55) - 0.07)
        ribs = np.maximum(np.maximum(np.abs(np.maximum(x - w, z - l) - 0.02) - 0.05, np.minimum(np.abs(z - 0.5) - 0.07, 9)), np.maximum(0.55 - y, y - 1.5))
        return least(d, lip, ribs)

    def iron(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        wheel = np.maximum(np.hypot(Q[:, 1] - 0.3, m[:, 2] - 0.65) - 0.3, np.abs(m[:, 0] - 0.62) - 0.08)
        return least(wheel, cap(m, (0, 0.3, 0.65), (0.7, 0.3, 0.65), 0.07), box(Q, (0, 0.45, 0), (0.42, 0.09, 1.2), 0.03), cap(m, (0, 0.45, 1.2), (0, 0.45, 1.45), 0.08))

    def ore(Q):
        rng = np.random.default_rng(4)
        return least(*[box(Q, (rng.uniform(-0.5, 0.5), rng.uniform(1.35, 1.75) , rng.uniform(-0.85, 0.85)), tuple(rng.uniform(0.16, 0.3, 3)), 0.04, None) + 0.03 * noise(Q, 3) for _ in range(16)])
    go("ore_cart", [["body", (0, 0, 0), [piece("rust_pipe", tub, 1200, 0.035, 0.12), piece("iron_cast", iron, 800, 0.035, 0.12), piece("rock_basalt", ore, 700, 0.045, 0.15), piece("glow_warm", lambda Q: least(ball(Q, (0.2, 1.62, 0.3), 0.2), ball(Q, (-0.35, 1.55, -0.45), 0.18), ball(Q, (0.3, 1.5, -0.8), 0.16)), 160, 0.04, 0.12)]]], ((0, 0.9, 0), 5.2, -38))

if want("smelter"):
    # the town's own furnace: 7 across, 12 high, its mouth towards +Z, a crucible slung beside it
    span((-4.6, -0.4, -4.2), (5.4, 13.0, 5.2))

    def brick(Q):
        r = polar(Q)[0]
        y = Q[:, 1]
        d = np.maximum(r - np.interp(y, [-0.3, 0, 0.7, 0.75, 4.2, 6.6, 7.0, 11.6], [3.5, 3.4, 3.3, 2.95, 2.75, 1.3, 1.05, 0.9]), np.maximum(-0.3 - y, y - 11.6))
        mouth = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.0, np.where(y > 1.7, np.hypot(Q[:, 0], y - 1.7) - 1.0, -9)), np.maximum(0.45 - y, 1.2 - Q[:, 2]))
        hood = np.maximum(np.maximum(np.abs(np.where(y > 1.7, np.hypot(Q[:, 0], y - 1.7), np.abs(Q[:, 0])) - 1.3) - 0.3, np.maximum(-0.2 - y, y - 3.3)), np.abs(Q[:, 2] - 2.7) - 0.6)
        return np.maximum(np.minimum(d, hood), -mouth) + 0.04 * noise(Q, 1.2)

    def iron(Q):
        r = polar(Q)[0]
        y = Q[:, 1]
        bands = least(*[np.maximum(np.abs(r - w) - 0.09, np.abs(y - h) - 0.16) for h, w in ((3.4, 2.86), (4.6, 2.55), (7.2, 1.1), (9.4, 1.03), (11.5, 1.02))])
        bands = np.maximum(bands, -np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.6, y - 3.4), -Q[:, 2]))
        bow = least(cap(Q, (3.6, 0, 2.6), (3.6, 4.2, 2.6), 0.14), cap(Q, (3.6, 4.2, 2.6), (3.6, 4.2, 4.4), 0.12), cap(Q, (3.6, 4.2, 4.2), (3.6, 2.9, 4.2), 0.05))
        pr = np.hypot(Q[:, 0] - 3.6, Q[:, 2] - 4.2)
        pot = np.maximum(np.abs(pr - np.interp(y, [1.5, 1.9, 2.8], [0.45, 0.72, 0.78])) - 0.08, np.abs(y - 2.15) - 0.65)
        pot = np.minimum(pot, np.maximum(pr - 0.7, np.abs(y - 1.6) - 0.1))
        chute = chain(Q, [(-2.6, 7.4, -2.2), (-1.6, 6.4, -1.3), (-1.0, 5.6, -0.8)], [0.5, 0.45, 0.4], 0.1)
        return least(bands, bow, pot, chute)
    go("smelter", [["body", (0, 0, 0), [piece("bricks_red", brick, 2400, 0.09, 0.34), piece("iron_cast", iron, 2400, 0.06, 0.22), piece("glow_warm", lambda Q: least(np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.95, np.abs(Q[:, 1] - 1.4) - 1.2), np.abs(Q[:, 2] - 1.5) - 0.2), np.maximum(np.hypot(Q[:, 0] - 3.6, Q[:, 2] - 4.2) - 0.7, np.abs(Q[:, 1] - 2.55) - 0.08)), 260, 0.07, 0.24)]]], ((0.3, 5.4, 0), 25.0, -30), 1.3)

# ------------------------------------------------------------------ Oriel: Lumen Reach
if want("pearl_fountain"):
    # a coral tree that holds up a pearl, in a pool like an open shell: 10 across, 10 high.  The pearl is a part
    span((-5.6, -0.4, -5.6), (5.6, 10.4, 5.6))

    def bowl(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        lob = 4.75 + 0.34 * np.abs(np.sin(a * 8))
        d = np.maximum(r - lob + (0.95 - y) * 0.35, np.maximum(-0.4 - y, y - 0.95 - 0.1 * np.abs(np.sin(a * 8))))
        d = smax(d, -np.maximum(r - 4.05, 0.5 - y), 0.08)
        return d + 0.05 * np.sin(a * 64) * (r > 4.1)

    def gold(Q):
        r, a = polar(Q)
        ring = np.maximum(np.abs(r - 4.2) - 0.09, np.abs(Q[:, 1] - 0.98) - 0.07)
        hold = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2]) - 1.12) - 0.1, np.abs(Q[:, 1] - 7.3) - 0.13)
        beads = least(*[ball(Q, (math.sin(k * math.tau / 5 + 0.2) * 1.2, 7.3, math.cos(k * math.tau / 5 + 0.2) * 1.2), 0.2) for k in range(5)])
        return least(ring, hold, beads)

    def coral(Q):
        out = []
        for k in range(5):
            a = k * math.tau / 5 + 0.2
            p = lambda r, y, t: (math.sin(a + t) * r, y, math.cos(a + t) * r)
            out.append(chain(Q, [p(0.9, 0.3, 0), p(0.75, 2.4, 0.5), p(1.0, 4.4, 1.0), p(1.75, 6.0, 1.35), p(1.35, 7.6, 1.7), p(1.0, 8.4, 1.9)], [0.62, 0.46, 0.38, 0.3, 0.2, 0.1], 0.3))
            out.append(chain(Q, [p(1.0, 4.2, 1.0), p(2.2, 5.2, 0.8), p(3.0, 6.7, 0.95)], [0.27, 0.2, 0.07], 0.15))
            out.append(chain(Q, [p(2.2, 5.2, 0.8), p(2.9, 5.5, 0.45), p(3.5, 6.3, 0.3)], [0.18, 0.13, 0.05], 0.1))
            out.append(chain(Q, [p(0.8, 2.2, 0.5), p(1.9, 2.9, 0.1), p(2.5, 4.1, -0.05)], [0.25, 0.18, 0.06], 0.12))
        d = out[0]
        for o in out[1:]:
            d = smin(d, o, 0.16)
        return d + 0.04 * noise(Q, 2.6)

    def pearl(Q):
        return ball(Q, (0, 8.0, 0), 1.42)
    go("pearl_fountain", [["body", (0, 0, 0), [piece("plaster_cream", bowl, 2600, 0.08, 0.3), piece("coral_pink", coral, 4600, 0.07, 0.26), piece("brass_gold", gold, 1500, 0.045, 0.16)]], ["pearl", (0, 8.0, 0), [piece("glow_cool", pearl, 500, 0.12, 0.4)]]], ((0, 4.8, 0), 22.0, -30), 1.3)

# ------------------------------------------------------------------ Verdance: Mossgate
if want("moss_gate"):
    # the old stone gate the town is named after, with a way through 7.4 wide and 5.2 high (along Z); 13 wide, 9.6 high in all
    span((-7.2, -1.4, -1.9), (7.2, 10.2, 1.9))

    def stone(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        post = np.maximum(np.maximum(np.abs(x - 5.0) - np.interp(y, [0, 0.9, 1.0, 6.4], [1.4, 1.35, 1.12, 0.98]), z - np.interp(y, [0, 0.9, 1.0, 6.4], [1.3, 1.25, 1.05, 0.92])), np.maximum(-1.3 - y, y - 6.4))
        post = groove(post, np.abs((y / 1.35) % 1.0 - 0.5) * 1.35, 0.06, 0.1)
        beam = np.maximum(np.maximum(x - np.interp(y, [6.2, 7.0, 8.0], [6.7, 6.9, 5.6]), z - 1.15), np.maximum(6.2 - y, y - 7.9))
        top = np.maximum(np.maximum(x - np.interp(y, [7.8, 8.6, 9.6], [3.0, 2.2, 0.7]), z - 0.95), np.maximum(7.8 - y, y - 9.5))
        chip = ell(Q, (5.6, 8.0, 0.4), (1.4, 0.8, 1.6)) + 0.3 * noise(Q, 0.8)
        d = np.maximum(least(post, beam, top), -chip)
        return d + 0.06 * noise(Q, 0.9)

    def rune(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        out = []
        for h, s in ((2.3, 0), (3.7, 1), (5.0, 2)):
            u, v = x - 5.0, y - h
            if s == 0:
                g = np.abs(np.hypot(u, v) - 0.38) - 0.08
            elif s == 1:
                g = np.minimum(np.maximum(np.abs(u) - 0.08, np.abs(v) - 0.45), np.maximum(np.abs(v - 0.2) - 0.08, np.abs(u) - 0.36))
            else:
                g = np.maximum(np.abs(np.maximum(np.abs(u) * 0.86 + v * 0.5, -v) - 0.3) - 0.07, -9)
            out.append(np.maximum(g, np.abs(z - 1.0) - 0.1))
        eye = np.maximum(np.minimum(np.abs(np.hypot(Q[:, 0], y - 8.35) - 0.5) - 0.09, np.hypot(Q[:, 0], y - 8.35) - 0.2), np.abs(z - 0.95) - 0.1)
        return least(eye, *out)

    def moss(Q):
        d = stone(Q)
        n = noise(Q, 0.5) + 0.6 * noise(Q, 1.3)
        up = np.minimum(np.abs(Q[:, 1] - 7.6) - 0.9 - n * 1.3, np.minimum(np.abs(Q[:, 1] - 9.2) - 0.5 - n * 0.5, Q[:, 1] - 0.7 - n * 0.9))
        d = np.maximum(d - 0.17, up)
        rng = np.random.default_rng(9)
        for k in range(15):
            x = rng.uniform(-6.4, 6.4)
            l = rng.uniform(0.7, 2.6) if abs(x) < 4 else rng.uniform(0.6, 1.4)
            s = rng.choice([-1, 1])
            d = smin(d, cap(Q, (x, 7.0, 1.15 * s), (x + rng.uniform(-0.2, 0.2), 6.9 - l, 1.28 * s), 0.2, 0.05), 0.14)
        return d * 0.8
    paint(moss_green=((0.33, 0.5, 0.22), 0.95, 0))
    go("moss_gate", [["body", (0, 0, 0), [piece("glyph_stone", stone, 2600, 0.10, 0.4), piece("moss_green", moss, 4200, 0.09, 0.34), piece("glow_cool", rune, 1200, 0.045, 0.17)]]], ((0, 4.4, 0), 25.0, -26), 1.3)

if want("burrow"):
    # a round house with its garden on its roof: 7.4 across, 4.6 high with the chimney.  Door towards +Z
    span((-4.2, -0.8, -4.2), (4.2, 5.6, 4.6))

    def wall(Q):
        r = polar(Q)[0]
        y = Q[:, 1]
        d = np.maximum(r - np.interp(y, [-0.6, 0, 1.6, 2.2], [3.3, 3.25, 3.15, 3.0]), np.maximum(-0.6 - y, y - 2.3))
        porch = np.maximum(np.hypot(Q[:, 0], np.maximum(y - 1.15, 0) * 1.0) - 1.45, np.maximum(np.abs(Q[:, 2] - 3.0) - 0.75, np.maximum(-0.6 - y, y - 2.7)))
        d = smin(d, porch, 0.12)
        door = np.maximum(np.hypot(Q[:, 0], y - 1.15) - 1.02, 3.35 - Q[:, 2])
        return np.maximum(d, -door)

    def roof(Q):
        r = polar(Q)[0]
        d = ell(Q, (0, 1.75, 0), (3.85, 2.15, 3.85))
        d = np.maximum(d, 1.75 + 0.08 * np.sin(polar(Q)[1] * 9) - Q[:, 1])
        brow = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 1] - 1.15) - 1.75) - 0.24, np.maximum(np.abs(Q[:, 2] - 3.25) - 0.72, 1.0 - Q[:, 1]))
        return smin(d, brow, 0.3) + 0.09 * noise(Q, 1.1)

    def wood(Q):
        y = Q[:, 1]
        r = np.hypot(Q[:, 0], y - 1.15)
        door = np.maximum(r - 0.98, np.abs(Q[:, 2] - 3.42) - 0.07)
        door = groove(door, np.abs((Q[:, 0] / 0.32) % 1.0 - 0.5) * 0.32, 0.025, 0.05)
        frame = np.maximum(np.abs(r - 1.12) - 0.13, np.abs(Q[:, 2] - 3.72) - 0.12)
        frame = np.maximum(frame, -0.1 - y)
        wins = []
        for a in (0.95, -0.95, 2.2, -2.2):
            c = V(math.sin(a) * 3.12, 1.2, math.cos(a) * 3.12)
            n_ = V(math.sin(a), 0, math.cos(a))
            P = Q - c
            u, v, w = P[:, 0] * n_[2] - P[:, 2] * n_[0], P[:, 1], P @ n_
            wins.append(np.maximum(np.minimum(np.abs(np.hypot(u, v) - 0.52) - 0.09, np.maximum(np.minimum(np.abs(u), np.abs(v)) - 0.035, np.hypot(u, v) - 0.5)), np.abs(w) - 0.13))
        step = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.0, np.abs(y - 0.02) - 0.13), np.abs(Q[:, 2] - 4.05) - 0.4)
        return least(door, frame, step, *wins)

    def pane(Q):
        out = []
        for a in (0.95, -0.95, 2.2, -2.2):
            P = Q - V(math.sin(a) * 3.12, 1.2, math.cos(a) * 3.12)
            u, w = P[:, 0] * math.cos(a) - P[:, 2] * math.sin(a), P[:, 0] * math.sin(a) + P[:, 2] * math.cos(a)
            out.append(np.maximum(np.hypot(u, P[:, 1]) - 0.5, np.abs(w) - 0.06))
        return least(ball(Q, (0.68, 1.12, 3.55), 0.08) + 0.02, *out)

    def chim(Q):
        r = np.hypot(Q[:, 0] + 1.5, Q[:, 2] + 0.9)
        return np.maximum(np.minimum(r - 0.36, np.maximum(r - 0.46, np.abs(Q[:, 1] - 4.7) - 0.13)), np.maximum(2.6 - Q[:, 1], np.maximum(Q[:, 1] - 4.85, -(np.maximum(r - 0.24, 4.4 - Q[:, 1])))))
    paint(moss_green=((0.33, 0.5, 0.22), 0.95, 0))
    go("burrow", [["body", (0, 0, 0), [piece("plaster_cream", wall, 1500, 0.07, 0.26), piece("moss_green", roof, 2000, 0.08, 0.3), piece("planks_wood", wood, 2600, 0.035, 0.12), piece("glow_warm", pane, 300, 0.05, 0.17), piece("bricks_red", chim, 400, 0.05, 0.18)]]], ((0, 2.0, 0), 13.5, -28), 1.1)

if want("town_mast"):
    # the comms mast in Mossgate's square: a timber tower 13 high with a crow's nest, a dish and lanterns
    span((-2.6, -0.3, -2.6), (2.6, 14.6, 2.6))

    def timber_(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        y = Q[:, 1]
        w = lambda h: np.interp(h, [0, 9.4], [1.55, 0.72])
        legs = cap(m, (1.55, 0, 1.55), (0.72, 9.4, 0.72), 0.15, 0.12)
        out = [legs]
        for i, h in enumerate((0.9, 3.1, 5.2, 7.2)):
            out.append(np.maximum(np.abs(np.maximum(m[:, 0], m[:, 2]) - w(h)) - 0.08, np.abs(y - h) - 0.09))
            a, b = w(h), w(h + 2.0)
            out.append(cap(m, (0.0, h, a), (b, h + 2.0, b), 0.065))
            out.append(cap(m, (a, h, 0.0), (b, h + 2.0, b), 0.065))
        nest = np.maximum(polar(fold(Q, 8))[0] * 0 + fold(Q, 8)[:, 2] - 1.75, np.abs(y - 9.5) - 0.1)
        rail = np.maximum(np.abs(fold(Q, 8)[:, 2] - 1.68) - 0.06, np.minimum(np.abs(y - 10.3) - 0.06, np.abs(y - 9.95) - 0.04))
        posts = cap(fold(Q, 8, math.pi / 8), (0, 9.5, 1.78), (0, 10.4, 1.78), 0.07)
        roofp = cap(fold(Q, 4, math.pi / 4), (0, 9.5, 1.1), (0, 11.7, 1.1), 0.08)
        return least(nest, rail, posts, roofp, *out)

    def roof(Q):
        t = fold(Q, 8)
        y = Q[:, 1]
        return np.maximum(t[:, 2] - np.interp(y, [11.5, 11.6, 13.0], [1.95, 1.9, 0.12]), np.maximum(11.5 - y, y - 13.0)) * 0.8

    def metal(Q):
        spike = np.minimum(cap(Q, (0, 12.9, 0), (0, 14.4, 0), 0.06, 0.02), ball(Q, (0, 13.4, 0), 0.14))
        P = Q - V(1.5, 8.2, 1.2)
        n = V(0.72, 0.35, 0.6) / np.linalg.norm([0.72, 0.35, 0.6])
        s = P @ n
        r = np.linalg.norm(P - np.outer(s, n), axis=1)
        dish = np.maximum(np.abs(s - 0.25 * r * r) - 0.05, r - 0.95)
        horn = np.minimum(cap(Q, tuple(V(1.5, 8.2, 1.2)), tuple(V(1.5, 8.2, 1.2) + n * 0.75), 0.05), ball(Q, tuple(V(1.5, 8.2, 1.2) + n * 0.75), 0.11))
        arm = cap(Q, (0.75, 8.0, 0.6), (1.5, 8.2, 1.2), 0.07)
        cages = least(*[np.minimum(cap(Q, (x, 9.4, z), (x, 8.95, z), 0.03), np.maximum(np.abs(np.maximum(np.abs(Q[:, 0] - x), np.abs(Q[:, 2] - z)) - 0.17) - 0.03, np.minimum(np.abs(Q[:, 1] - 8.95) - 0.04, np.abs(Q[:, 1] - 8.45) - 0.04))) for x, z in ((-1.7, 0), (0, -1.7), (0, 1.7))])
        return least(spike, dish, horn, arm, cages)

    def lamps(Q):
        return least(*[ell(Q, (x, 8.7, z), (0.15, 0.2, 0.15)) for x, z in ((-1.7, 0), (0, -1.7), (0, 1.7))])

    def foot(Q):
        t = fold(Q, 8)
        return np.maximum(t[:, 2] - np.interp(Q[:, 1], [0, 0.45, 0.5], [2.35, 2.3, 2.1]), np.maximum(-0.3 - Q[:, 1], Q[:, 1] - 0.5))
    go("town_mast", [["body", (0, 0, 0), [piece("planks_wood", timber_, 6200, 0.05, 0.19), piece("thatch_straw", roof, 500, 0.08, 0.3), piece("steel_part", metal, 2600, 0.035, 0.13), piece("glow_warm", lamps, 240, 0.04, 0.13), piece("glyph_stone", foot, 400, 0.09, 0.34)]]], ((0, 7.2, 0), 25.0, -32), 1.3)

# ------------------------------------------------------------------ Meridian: the Wayfarers
if want("wayfarer_tent"):
    # a round tent 8 across and 6.6 high: patched cloth on bent poles, a smoke hole, its flap open towards +Z
    span((-4.7, -0.3, -4.7), (4.7, 7.6, 5.6))

    def Rt(y):
        return np.interp(y, [0, 1.7, 1.9, 3.4, 4.9, 5.5], [3.85, 3.75, 3.95, 2.5, 0.95, 0.62])

    def cloth(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        sag = 0.16 * np.abs(np.sin(a * 6)) * np.interp(y, [0, 1.8, 3.6, 5.4], [0.3, 0.6, 1.0, 0.1])
        d = np.abs(r - Rt(y) + sag) - 0.08
        d = np.maximum(d, np.maximum(-0.2 - y, y - 5.45)) * 0.7
        flap = np.maximum(np.maximum(np.abs(Q[:, 0]) - np.interp(y, [0, 2.7], [1.0, 0.25]), y - 2.7), 1.5 - Q[:, 2])
        d = np.maximum(d, -flap)
        fold_ = np.maximum(np.maximum(np.abs(np.abs(Q[:, 0]) - np.interp(y, [0, 2.7], [1.5, 0.35])) - np.interp(y, [0, 2.7], [0.5, 0.12]), np.maximum(-0.1 - y, y - 2.8)), np.abs(Q[:, 2] - 3.95 + 0.25 * np.abs(Q[:, 0])) - 0.09)
        return np.minimum(d, fold_)

    def trim(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        eave = np.maximum(np.abs(r - 3.98) - 0.09, np.abs(y - 1.72 - 0.16 * np.abs((a * 24 / math.tau) % 1.0 - 0.5) * 2) - 0.2)
        eave = np.maximum(eave, np.where(Q[:, 2] > 0, 0.9 - np.abs(Q[:, 0]), -9))
        band = np.maximum(np.abs(r - Rt(y) - 0.03) - 0.09, np.abs(y - 3.2) - 0.14)
        k = np.round(a / (math.tau / 12)) * (math.tau / 12)
        P = np.stack([r * np.sin(a - k), y, r * np.cos(a - k)], axis=1)
        dia = np.maximum(np.abs(P[:, 0]) * 1.2 + np.abs(y - 2.55) - 0.34, np.abs(r - Rt(y) - 0.02) - 0.12)
        return least(eave, band, dia)

    def wood(Q):
        t = fold(Q, 12, math.pi / 12)
        poles = chain(t, [(0, -0.2, 3.95), (0, 1.8, 3.95), (0, 3.4, 2.55), (0, 5.4, 0.72), (0, 7.0, -0.45)], [0.09, 0.09, 0.08, 0.07, 0.05], 0.05)
        ring = np.maximum(np.abs(polar(Q)[0] - 0.72) - 0.1, np.abs(Q[:, 1] - 5.42) - 0.1)
        door = np.minimum(cap(sym(Q), (1.15, -0.1, 4.05), (0.2, 3.2, 3.5), 0.09), cap(Q, (0, 3.0, 3.6), (0, 2.3, 4.9), 0.05))
        return least(poles, ring, door)
    go("wayfarer_tent", [["body", (0, 0, 0), [piece("canvas_sail", cloth, 3400, 0.075, 0.28), piece("cloth_red", trim, 2600, 0.05, 0.18), piece("planks_wood", wood, 2600, 0.05, 0.18), piece("glow_warm", lambda Q: ell(Q, (0, 2.05, 4.9), (0.16, 0.22, 0.16)), 80, 0.04, 0.12)]]], ((0, 3.0, 0), 19.0, -28), 1.2)

if want("bow_wagon"):
    # a bow-top living wagon 5 long: canvas over hoops, painted ends, steps at the front (+Z)
    span((-1.9, -0.1, -3.4), (1.9, 4.3, 4.4))

    def top(Q):
        P = Q[:, 1] - 2.1
        r = np.where(P > 0, np.hypot(Q[:, 0] / 1.42, P / 1.75), np.maximum(np.abs(Q[:, 0]) / 1.42, 0))
        d = np.maximum((r - 1.03) * 1.4, np.maximum(np.abs(Q[:, 2]) - 2.55, 1.9 - Q[:, 1]))
        ribs = 0.035 * np.abs(np.sin(Q[:, 2] * 3.7))
        return d + ribs

    def body(Q):
        P = Q[:, 1] - 2.1
        inside = np.where(P > 0, np.hypot(Q[:, 0] / 1.36, P / 1.69) - 1.0, np.abs(Q[:, 0]) - 1.36)
        ends = np.maximum(np.maximum(inside - 0.06, np.abs(np.abs(Q[:, 2]) - 2.52) - 0.09), 1.3 - Q[:, 1])
        doorway = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.5, Q[:, 1] - 3.0), -Q[:, 2])
        ends = np.maximum(ends, -np.maximum(doorway, 2.32 - Q[:, 2]))
        w = np.interp(Q[:, 1], [1.05, 2.1], [1.05, 1.36])
        tub = np.maximum(np.maximum(np.abs(Q[:, 0]) - w, np.abs(Q[:, 2]) - 2.5), np.maximum(1.05 - Q[:, 1], Q[:, 1] - 2.12))
        tub = np.maximum(tub, -np.maximum(np.maximum(np.abs(Q[:, 0]) - w + 0.1, np.abs(Q[:, 2]) - 2.36), 1.2 - Q[:, 1]))
        return np.minimum(ends, groove(tub, np.abs((Q[:, 1] / 0.27) % 1.0 - 0.5) * 0.27, 0.02, 0.04))

    def gold(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        rail = np.maximum(np.abs(m[:, 0] - 1.42) - 0.06, np.maximum(np.abs(Q[:, 1] - 2.1) - 0.07, m[:, 2] - 2.6))
        P = Q[:, 1] - 2.1
        r = np.hypot(Q[:, 0] / 1.42, P / 1.75)
        bow = np.maximum(np.maximum(np.abs(r - 1.0) * 1.4 - 0.1, np.abs(m[:, 2] - 2.6) - 0.08), -P)
        scroll = np.maximum(np.minimum(np.abs(np.hypot(m[:, 0] - 0.95, Q[:, 1] - 2.55) - 0.2) - 0.045, np.hypot(m[:, 0] - 0.95, Q[:, 1] - 2.55) - 0.08), np.abs(m[:, 2] - 2.62) - 0.05)
        door = np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 0.53, Q[:, 1] - 3.03)) - 0.06, np.maximum(np.abs(Q[:, 2] - 2.62) - 0.07, 1.3 - Q[:, 1]))
        return least(rail, bow, scroll, door)

    def wheels(Q):
        out = []
        for z, R in ((1.5, 0.62), (-1.45, 0.82)):
            x = np.abs(np.abs(Q[:, 0]) - 1.28)
            y, w = Q[:, 1] - R, Q[:, 2] - z
            r, a = np.hypot(y, w), np.arctan2(y, w)
            k = np.round(a / (math.tau / 10)) * (math.tau / 10)
            out += [np.maximum(np.abs(r - R + 0.05) - 0.06, x - 0.08), np.maximum(np.maximum(np.abs(r * np.sin(a - k)) - 0.04, r - R), x - 0.04), np.maximum(r - 0.13, x - 0.14), cap(Q, (-1.28, R, z), (1.28, R, z), 0.07)]
        frame = np.minimum(box(Q, (0, 0.95, 0), (0.75, 0.09, 2.4), 0.03), cap(sym(Q), (0.45, 0.9, 2.3), (0.35, 0.55, 4.2), 0.06))
        steps = least(*[box(Q, (0, 0.95 - k * 0.32, 2.75 + k * 0.3), (0.46, 0.04, 0.16), 0.01) for k in range(3)])
        return least(frame, steps, *out)
    go("bow_wagon", [["body", (0, 0, 0), [piece("canvas_sail", top, 1500, 0.045, 0.16), piece("paint_red", body, 1600, 0.04, 0.14), piece("brass_gold", gold, 2600, 0.03, 0.11), piece("planks_wood", wheels, 4200, 0.03, 0.11), piece("glow_warm", lambda Q: least(ell(Q, (0.78, 2.9, 2.75), (0.12, 0.17, 0.12)), np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.28, np.abs(Q[:, 1] - 2.75) - 0.24), np.abs(Q[:, 2] + 2.58) - 0.06)), 160, 0.035, 0.11)]]], ((0, 1.9, 0.4), 11.5, -38), 1.1)

# ------------------------------------------------------------------ Vesper: Stormwatch
if want("storm_tower"):
    # the keeper's tower: 9 across the foot, 25 to the tip of the rod, a lamp room at 14.  The wind cups on top are a part
    span((-5.4, -0.8, -5.4), (5.4, 26.0, 5.4))

    def oct_(Q, off=math.pi / 8):
        return fold(Q, 8, off)

    def stone(Q):
        t = oct_(Q)
        y = Q[:, 1]
        d = np.maximum(t[:, 2] - np.interp(y, [-0.8, 0, 1.0, 1.1, 5.0, 5.05, 5.6], [4.7, 4.5, 4.1, 3.7, 3.3, 3.6, 3.7]), np.maximum(-0.8 - y, y - 5.6))
        d = groove(d, np.abs((y / 0.8) % 1.0 - 0.5) * 0.8, 0.05, 0.08)
        door = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.85, np.where(y > 2.1, np.hypot(Q[:, 0], y - 2.1) - 0.85, -9)), 3.0 - Q[:, 2])
        return np.maximum(d, -np.maximum(door, -0.1 - y))

    def wood(Q):
        t = oct_(Q)
        y = Q[:, 1]
        shaft = np.maximum(t[:, 2] - np.interp(y, [5.4, 13.2], [3.1, 2.35]), np.maximum(5.4 - y, y - 13.2))
        shaft = groove(shaft, np.abs((t[:, 0] / 0.5) % 1.0 - 0.5) * 0.5, 0.03, 0.06)
        gal = np.maximum(t[:, 2] - np.interp(y, [12.6, 13.2, 13.5], [2.6, 3.9, 4.0]), np.maximum(12.6 - y, y - 13.5))
        rail = np.maximum(np.abs(t[:, 2] - 3.85) - 0.07, np.minimum(np.abs(y - 14.4) - 0.07, np.abs(y - 13.95) - 0.04))
        c = fold(Q, 8, 0.0)
        posts = cap(c, (0, 13.4, 4.12), (0, 14.5, 4.12), 0.09)
        brace = cap(c, (0, 10.8, 2.75), (0, 12.9, 3.9), 0.12)
        doorp = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.82, np.where(y > 2.1, np.hypot(Q[:, 0], y - 2.1) - 0.82, -9)), np.maximum(np.abs(Q[:, 2] - 3.3) - 0.08, -0.05 - y))
        return least(shaft, gal, rail, posts, brace, doorp)

    def iron(Q):
        t = oct_(Q)
        c = fold(Q, 8, 0.0)
        y = Q[:, 1]
        mull = cap(c, (0, 13.4, 2.75), (0, 17.0, 2.75), 0.13)
        sill = np.maximum(np.abs(t[:, 2] - 2.52) - 0.13, np.minimum(np.abs(y - 13.9) - 0.4, np.abs(y - 16.9) - 0.16))
        corner = cap(c, (0, 5.5, 3.36), (0, 13.0, 2.56), 0.13)
        rod = np.minimum(cap(Q, (0, 19.6, 0), (0, 25.4, 0), 0.12, 0.03), least(*[np.maximum(np.abs(np.hypot(polar(Q)[0] - w, y - h)) - 0.11, -9) for h, w in ((20.6, 1.15), (21.25, 0.95), (21.85, 0.72), (22.35, 0.5))]))
        stays = cap(c, (0, 20.5, 1.1), (0, 19.0, 1.4), 0.06)
        lad = np.minimum(cap(np.stack([np.abs(Q[:, 0] - 0.0), y, Q[:, 2]], axis=1), (0.3, 5.6, -3.4), (0.3, 13.2, -2.75), 0.05), np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.3, np.abs((y / 0.42) % 1.0 - 0.5) * 0.42 - 0.035), np.maximum(np.abs(Q[:, 2] + np.interp(y, [5.6, 13.2], [3.4, 2.75])) - 0.04, np.maximum(5.6 - y, y - 13.2))))
        return least(mull, sill, corner, rod, stays, lad)

    def copper(Q):
        t = oct_(Q)
        y = Q[:, 1]
        d = np.maximum(t[:, 2] - np.interp(y, [16.9, 17.1, 17.3, 18.6, 19.4, 20.0], [3.4, 3.45, 3.1, 1.9, 0.75, 0.3]), np.maximum(16.9 - y, y - 20.0)) * 0.85
        return groove(d, np.abs(t[:, 0]) * 1.0 + 0.0, 0.03, 0.05)

    def cups(Q):
        out = [np.maximum(polar(Q)[0] - 0.16, np.abs(Q[:, 1] - 23.4) - 0.22)]
        for k in range(3):
            a = k * math.tau / 3
            e = V(math.sin(a) * 1.35, 23.4, math.cos(a) * 1.35)
            out.append(cap(Q, (0, 23.4, 0), tuple(e), 0.05))
            n_ = V(math.cos(a), 0, -math.sin(a))
            s = (Q - e) @ n_
            out.append(np.maximum(np.abs(np.linalg.norm(Q - e, axis=1) - 0.36) - 0.05, -s))
        return least(*out)
    go("storm_tower", [["body", (0, 0, 0), [piece("glyph_stone", stone, 1800, 0.11, 0.42), piece("planks_wood", wood, 5200, 0.075, 0.28), piece("iron_cast", iron, 5600, 0.06, 0.22), piece("copper_dome", copper, 1100, 0.10, 0.38), piece("glow_warm", lambda Q: np.maximum(oct_(Q)[:, 2] - 2.42, np.maximum(14.2 - Q[:, 1], Q[:, 1] - 16.8)), 300, 0.14, 0.5)]],
                       ["cups", (0, 23.4, 0), [piece("paint_red", cups, 900, 0.045, 0.16)]]], ((0, 12.4, 0), 44.0, -30), 1.8)

# ------------------------------------------------------------------ Kaldra: Anvilhome
if want("great_anvil"):
    # the anvil the town grew up round, on its plinth: 9.4 long (X), 5.2 to the face.  The cog standing on it is a part
    span((-5.6, -0.4, -3.6), (5.6, 13.2, 3.6))

    def plinth(Q):
        t = fold(Q, 8)
        y = Q[:, 1]
        d = np.maximum(t[:, 2] - np.interp(y, [0, 0.5, 0.55, 1.1, 1.15], [3.35, 3.35, 2.95, 2.85, 2.7]), np.maximum(-0.4 - y, y - 1.15))
        return groove(d, np.abs(np.abs(t[:, 0]) - 0.62), 0.04, 0.07)

    def anvil(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        hx = np.interp(y, [1.1, 1.7, 2.3, 3.0, 3.6, 4.1, 4.2], [2.5, 2.4, 1.35, 1.2, 1.7, 2.5, 2.55])
        hz = np.interp(y, [1.1, 1.7, 2.3, 3.0, 3.6, 4.1, 4.2], [1.65, 1.55, 0.95, 0.9, 1.05, 1.25, 1.25])
        body_ = np.maximum(np.maximum(x - hx, z - hz), np.maximum(1.1 - y, y - 5.0)) * 0.8
        body_ = np.maximum(body_, -np.maximum(np.hypot(Q[:, 0], y - 1.0) - 0.75, z - 9))
        k = np.clip((Q[:, 0] - 2.3) / 2.9, 0, 1)
        horn = np.maximum(np.hypot(np.maximum(y - 4.95 + 0.62 * (1 - k * 0.72), 0) * 1.0 + np.minimum(y - 4.2 - 0.35 * k, 0), Q[:, 2] * 0.62) - (0.72 * (1 - k ** 1.6) + 0.03), np.maximum(2.1 - Q[:, 0], Q[:, 0] - 5.2)) * 0.75
        heel = np.maximum(np.maximum(-Q[:, 0] - 4.2, Q[:, 0] + 2.0), np.maximum(z - 1.12, np.maximum(np.interp(-Q[:, 0], [2.4, 4.2], [4.0, 4.5]) - y, y - 5.0))) * 0.9
        return smin(smin(body_, horn, 0.25), heel, 0.12) + 0.025 * noise(Q, 0.7)

    def trim(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        band = np.maximum(np.maximum(x - 2.62, z - 1.36), np.abs(y - 4.38) - 0.12)
        foot = np.maximum(np.maximum(x - 2.62, z - 1.76), np.abs(y - 1.32) - 0.14)
        bosses = least(*[np.hypot(np.hypot(Q[:, 0] - u, y - v), z - 0.98) - 0.16 for u, v in ((-0.8, 2.65), (0.8, 2.65), (0, 3.35))])
        return least(band, foot, bosses)

    def saddle(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        return np.maximum(np.maximum(x - np.interp(y, [5.0, 6.2], [1.5, 0.75]), z - np.interp(y, [5.0, 6.2], [0.95, 0.62])), np.maximum(4.95 - y, np.maximum(y - 6.3, 3.32 - np.hypot(Q[:, 0], y - 9.2))))

    def cog(Q):
        P = Q - V(0, 9.2, 0)
        r, a = np.hypot(P[:, 0], P[:, 1]), np.arctan2(P[:, 0], P[:, 1])
        z = np.abs(P[:, 2])
        step = math.tau / 12
        k = np.round(a / step) * step
        u, v = r * np.sin(a - k), r * np.cos(a - k)
        teeth = np.maximum(np.maximum(np.abs(u) - np.interp(v, [2.8, 3.7], [0.46, 0.3]), np.abs(v - 3.2) - 0.52), z - 0.36)
        rim = np.maximum(np.abs(r - 2.62) - 0.4, z - 0.42)
        rim = np.maximum(rim, -np.maximum(np.abs(r - 2.62) - 0.19, 0.34 - z))
        s6 = math.tau / 6
        k6 = np.round(a / s6) * s6
        spokes = np.maximum(np.maximum(np.abs(r * np.sin(a - k6)) - np.interp(r, [0.8, 2.4], [0.3, 0.17]), np.abs(r - 1.6) - 0.95), z - 0.24)
        hub = np.maximum(np.abs(r - 0.92) - 0.2, z - 0.5)
        return least(teeth, rim, spokes, hub)
    go("great_anvil", [["body", (0, 0, 0), [piece("glyph_stone", plinth, 1800, 0.07, 0.25), piece("iron_cast", anvil, 2400, 0.075, 0.28), piece("brass_gold", trim, 1100, 0.05, 0.18), piece("copper_dome", saddle, 300, 0.07, 0.25)]],
                       ["cog", (0, 9.2, 0), [piece("brass_gold", cog, 9500, 0.045, 0.12), piece("glow_warm", lambda Q: ell(Q, (0, 9.2, 0), (0.74, 0.74, 0.42)), 300, 0.06, 0.2)]]], ((0, 5.8, 0), 25.0, -28), 1.4)

if want("smithy"):
    # an open-air forge 6.4 x 4.4: brick hearth with a copper hood, bellows, a trough and a rack of tongs.  Open towards +Z
    span((-3.5, -0.4, -2.6), (3.5, 6.8, 2.6))

    def brick(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        base = np.maximum(np.maximum(np.abs(x + 0.4) - 1.75, np.abs(z + 0.9) - 1.25), np.maximum(-0.4 - y, y - 1.15))
        bowl = ell(Q, (-0.4, 1.25, -0.75), (1.15, 0.5, 0.75))
        base = np.maximum(base, -bowl)
        arch = np.maximum(np.maximum(np.abs(x + 0.4) - 0.6, np.where(y > 0.45, np.hypot(x + 0.4, y - 0.45) - 0.6, -9)), -0.35 - z)
        base = np.maximum(base, -arch)
        back = np.maximum(np.maximum(np.abs(x + 0.4) - 1.75, np.abs(z + 1.95) - 0.22), np.maximum(-0.4 - y, y - 2.7))
        stackp = np.maximum(np.maximum(np.abs(x + 0.4) - 0.55, np.abs(z + 1.1) - 0.5), np.maximum(3.9 - y, y - 6.2))
        cap_ = np.maximum(np.maximum(np.abs(x + 0.4) - 0.7, np.abs(z + 1.1) - 0.65), np.abs(y - 6.05) - 0.14)
        hole = np.maximum(np.maximum(np.abs(x + 0.4) - 0.34, np.abs(z + 1.1) - 0.3), 5.2 - y)
        return np.maximum(least(base, back, stackp, cap_), -hole)

    def hood(Q):
        x, y, z = Q[:, 0] + 0.4, Q[:, 1], Q[:, 2]
        wx, wz = np.interp(y, [2.55, 2.75, 4.1], [1.7, 1.66, 0.66]), np.interp(y, [2.55, 2.75, 4.1], [1.2, 1.16, 0.6])
        out = np.maximum(np.maximum(np.abs(x) - wx, np.abs(z + 1.1 - np.interp(y, [2.6, 4.1], [0.25, 0.0])) - wz), np.maximum(2.55 - y, y - 4.1)) * 0.8
        inn = np.maximum(np.maximum(np.abs(x) - wx + 0.1, np.abs(z + 1.1 - np.interp(y, [2.6, 4.1], [0.25, 0.0])) - wz + 0.1), y - 3.9) * 0.8
        lip = np.maximum(np.abs(np.maximum(np.abs(x) - 1.7, np.abs(z + 0.85) - 1.2)) - 0.08, np.abs(y - 2.62) - 0.1)
        return np.minimum(np.maximum(out, -inn), lip)

    def wood(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        out = []
        P = Q - V(2.35, 1.35, -1.0)
        for s in (-1, 1):
            leaf = np.maximum(np.maximum(np.abs(P[:, 1] - s * (0.22 + 0.24 * np.clip((P[:, 0] + 0.95) / 1.9, 0, 1))) - 0.05, np.abs(P[:, 0]) - 0.95), np.abs(P[:, 2]) - np.interp(P[:, 0], [-0.95, 0.95], [0.16, 0.62]))
            out.append(leaf)
        out += [cap(Q, (2.6, 1.8, -1.0), (3.1, 2.5, -1.0), 0.06), cap(Q, (1.7, -0.3, -1.45), (1.7, 1.2, -1.45), 0.1), cap(Q, (1.7, -0.3, -0.55), (1.7, 1.2, -0.55), 0.1), cap(Q, (2.9, -0.3, -1.5), (2.9, 1.1, -1.5), 0.1), cap(Q, (2.9, -0.3, -0.5), (2.9, 1.1, -0.5), 0.1)]
        tr = np.maximum(np.maximum(np.abs(x - 2.0) - 0.95, np.abs(z - 1.3) - 0.45), np.maximum(-0.2 - y, y - 0.75))
        tr = np.maximum(tr, -np.maximum(np.maximum(np.abs(x - 2.0) - 0.84, np.abs(z - 1.3) - 0.34), 0.1 - y))
        rack = least(cap(Q, (-3.1, -0.3, -1.2), (-3.1, 2.3, -1.2), 0.09), cap(Q, (-3.1, -0.3, 1.2), (-3.1, 2.3, 1.2), 0.09), cap(Q, (-3.1, 2.15, -1.4), (-3.1, 2.15, 1.4), 0.08), cap(Q, (-3.1, 1.2, -1.2), (-3.1, 1.2, 1.2), 0.05))
        return least(tr, rack, *out)

    def leather(Q):
        P = Q - V(2.35, 1.35, -1.0)
        h = 0.18 + 0.24 * np.clip((P[:, 0] + 0.95) / 1.9, 0, 1)
        w = np.interp(P[:, 0], [-0.95, 0.95], [0.12, 0.56]) - 0.07 * np.abs(np.sin(P[:, 1] / np.maximum(h, 0.1) * 4.7))
        return np.maximum(np.maximum(np.abs(P[:, 1]) - h, np.abs(P[:, 0]) - 0.88), np.abs(P[:, 2]) - w) * 0.8

    def iron(Q):
        out = [cap(Q, (1.5, 1.35, -1.0), (0.9, 1.2, -0.9), 0.1, 0.07)]
        for i, zz in enumerate((-0.9, -0.45, 0.0, 0.45, 0.9)):
            l = (1.0, 1.2, 0.85, 1.3, 1.05)[i]
            out.append(cap(Q, (-3.0, 2.12, zz - 0.05), (-2.96, 2.12 - l, zz + 0.05), 0.032))
            out.append(cap(Q, (-3.0, 2.12, zz + 0.05), (-2.96, 2.12 - l, zz - 0.05), 0.032))
            if i % 2:
                out.append(box(Q, (-2.96, 2.12 - l, zz), (0.1, 0.12, 0.22), 0.03))
        for u in (1.35, 2.65):
            out.append(np.maximum(np.abs(np.maximum(np.abs(Q[:, 0] - u) - 0.05, -9)), np.maximum(np.maximum(np.abs(Q[:, 2] - 1.3) - 0.49, np.abs(Q[:, 1] - 0.25) - 0.5), 0.46 - np.maximum(np.abs(Q[:, 2] - 1.3), -(Q[:, 1] + 9)))))
        out.append(cap(Q, (-1.0, 1.35, 0.1), (-0.3, 1.24, -0.9), 0.05))
        return least(*out)

    def coals(Q):
        rng = np.random.default_rng(4)
        out = [ell(Q, (-0.4, 1.0, -0.75), (1.05, 0.22, 0.66))]
        for _ in range(22):
            a, r = rng.uniform(0, math.tau), rng.uniform(0, 0.85)
            out.append(ball(Q, (-0.4 + math.sin(a) * r, 1.16 + 0.1 * (0.85 - r), -0.75 + math.cos(a) * r * 0.62), rng.uniform(0.11, 0.18)))
        return least(*out)
    go("smithy", [["body", (0, 0, 0), [piece("bricks_red", brick, 1500, 0.06, 0.22), piece("copper_dome", hood, 900, 0.05, 0.18), piece("planks_wood", wood, 2200, 0.04, 0.14), piece("cloth_red", leather, 500, 0.04, 0.14), piece("iron_cast", iron, 2200, 0.028, 0.10), piece("glow_warm", coals, 700, 0.05, 0.17), piece("glow_cool", lambda Q: np.maximum(np.maximum(np.abs(Q[:, 0] - 2.0) - 0.86, np.abs(Q[:, 2] - 1.3) - 0.36), np.abs(Q[:, 1] - 0.55) - 0.04), 40, 0.06, 0.2)]]], ((0, 2.6, 0), 15.5, -32), 1.2)

if want("ring_block"):
    # one stone of the old ring: 4.6 along X, 3.2 thick, 6 deep, its outer face up and its gravity channel underneath
    span((-2.5, -2.1, -3.4), (2.5, 2.2, 3.4))

    def stone(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        d = np.maximum(np.maximum(x - 2.26, z - 2.9), np.abs(y) - 1.55)
        d = np.maximum(d, (z + np.abs(y) - 4.1) * 0.72)
        panel = np.maximum(np.maximum(x - 1.7, np.abs(y) - 0.95), 2.78 - z)
        d = np.maximum(d, -np.maximum(panel, -9))
        ch = np.maximum(z - 1.1, y + 1.36)
        d = np.maximum(d, -ch)
        return d + 0.03 * noise(Q, 0.8)

    def brass(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        rail = np.maximum(np.maximum(x - 2.36, np.abs(z - 2.55) - 0.3), np.abs(y - 1.62) - 0.14)
        rib = np.maximum(np.maximum(np.abs(x - 2.2) - 0.14, z - 3.0), np.maximum(np.abs(y) - 1.68, (z + np.abs(y) - 4.3) * 0.72))
        P = np.hypot(Q[:, 0], y)
        disc = np.maximum(np.minimum(np.abs(P - 0.62) - 0.1, np.maximum(np.minimum(np.abs(Q[:, 0] + y), np.abs(Q[:, 0] - y)) - 0.07, P - 0.6)), np.abs(z - 2.82) - 0.1)
        lipc = np.maximum(np.maximum(np.abs(z - 1.18) - 0.1, x - 2.3), np.abs(y + 1.54) - 0.09)
        return least(rail, rib, disc, lipc)

    def glow(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        return np.minimum(np.maximum(np.maximum(x - 1.7, z - 0.7), np.abs(y + 1.38) - 0.08), np.maximum(np.maximum(np.abs(np.hypot(Q[:, 0], y)) - 0.2, np.abs(z - 2.84) - 0.1), -9))
    go("ring_block", [["body", (0, 0, 0), [piece("glyph_stone", stone, 520, 0.09, 0.34), piece("brass_gold", brass, 900, 0.06, 0.22), piece("glow_cool", glow, 120, 0.06, 0.22)]]], ((0, 0, 0), 14.0, -34), 1.0)

# ------------------------------------------------------------------ Solenne: Saltreach
if want("salt_belfry"):
    # the well house in Saltreach's square: four horseshoe arches over the water, the Wayfarer's bell above, a tiled dome.
    # 7.4 across, 13.6 high.  The bell is a part
    span((-4.2, -0.4, -4.2), (4.2, 14.4, 4.2))

    def horseshoe(u, y, w, top):
        return np.where(y > top, np.hypot(u, y - top) - w, np.abs(u) - np.interp(y, [top - 0.9, top], [w * 0.86, w]))

    def walls(Q):
        t = fold(Q, 4)
        x, y, z = np.abs(t[:, 0]), Q[:, 1], t[:, 2]
        half = np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2]))
        d = np.maximum(half - np.interp(y, [0.0, 0.3, 5.3], [3.05, 3.0, 2.85]), np.maximum(-0.4 - y, y - 5.4))
        d = np.maximum(d, 2.25 - half)
        d = np.maximum(d, -np.maximum(horseshoe(t[:, 0], y, 1.55, 2.6), 0.9 - y))
        corn = np.maximum(np.abs(half - 2.8) - 0.42, np.abs(y - 5.5) - 0.2)
        m = np.maximum(np.maximum(half - 3.15, 2.75 - half), np.maximum(np.abs(np.abs(((t[:, 0] + 0.45) / 0.9) % 1.0 - 0.5) * 0.9) - 0.26, np.abs(y - 5.95) - 0.32))
        up = np.maximum(np.maximum(half - 1.55, 1.15 - half), np.maximum(5.4 - y, y - 9.0))
        up = np.maximum(up, -np.maximum(horseshoe(t[:, 0], y, 0.82, 7.7), 6.4 - y))
        deck = np.maximum(half - 2.6, np.abs(y - 5.5) - 0.16)
        cap_ = np.maximum(half - 1.8, np.abs(y - 9.05) - 0.16)
        basin = np.maximum(np.abs(polar(Q)[0] - 1.95) - 0.2, np.maximum(-0.4 - y, y - 0.82))
        return least(d, corn, m, up, deck, cap_, basin) + 0.012 * noise(Q, 0.6)

    def tiles(Q):
        t = fold(Q, 4)
        y = Q[:, 1]
        r, a = polar(Q)
        dome = np.maximum(r - np.interp(y, [9.2, 9.5, 10.1, 10.8, 11.5, 12.1, 12.7, 13.1], [1.35, 1.42, 1.62, 1.55, 1.15, 0.62, 0.2, 0.05]) * (1 + 0.045 * np.abs(np.sin(a * 8))), np.maximum(9.2 - y, y - 13.1)) * 0.75
        ring = np.maximum(np.maximum(np.abs(np.where(y > 2.6, np.hypot(t[:, 0], y - 2.6), np.abs(t[:, 0]) / np.interp(y, [1.7, 2.6], [0.86, 1.0])) - 1.7) - 0.13, 0.9 - y), np.abs(t[:, 2] - 2.92) - 0.1)
        band = np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - 2.88) - 0.08, np.abs(y - 4.95) - 0.17)
        star = np.maximum(np.minimum(np.maximum(np.abs(t[:, 0] ** 1), np.abs(y - 6.0)) * 1.0, 9) * 0 + np.minimum(np.maximum(np.abs(np.abs(t[:, 0]) - 2.2), np.abs(y - 3.9)), (np.abs(np.abs(t[:, 0]) - 2.2) + np.abs(y - 3.9)) * 0.72) - 0.3, np.abs(t[:, 2] - 2.92) - 0.07)
        rim = np.maximum(np.abs(r - 1.95) - 0.3, np.abs(y - 0.86) - 0.09)
        return least(dome, ring, band, star, rim)

    def gold(Q):
        y = Q[:, 1]
        fin = least(cap(Q, (0, 13.0, 0), (0, 14.1, 0), 0.06, 0.02), ball(Q, (0, 13.35, 0), 0.17), ball(Q, (0, 13.7, 0), 0.1))
        beam = cap(Q, (-1.3, 8.7, 0), (1.3, 8.7, 0), 0.09)
        return np.minimum(fin, beam)

    def bell_(Q):
        r = polar(Q)[0]
        y = Q[:, 1]
        o = np.maximum(r - np.interp(y, [7.0, 7.08, 7.3, 7.9, 8.2, 8.35], [0.66, 0.64, 0.5, 0.38, 0.3, 0.08]), np.maximum(7.0 - y, y - 8.4))
        i = np.maximum(r - np.interp(y, [7.0, 7.3, 7.9, 8.15], [0.56, 0.42, 0.3, 0.1]), y - 8.15)
        return least(np.maximum(o, -i), cap(Q, (0, 8.3, 0), (0, 8.7, 0), 0.06), cap(Q, (0, 8.1, 0), (0, 7.0, 0), 0.03), ball(Q, (0, 6.95, 0), 0.12))
    paint(tile_blue=((0.16, 0.45, 0.62), 0.3, 0.1), adobe_sand=((0.86, 0.66, 0.44), 0.9, 0))
    go("salt_belfry", [["body", (0, 0, 0), [piece("adobe_sand", walls, 5200, 0.06, 0.22), piece("tile_blue", tiles, 5200, 0.05, 0.18), piece("brass_gold", gold, 300, 0.04, 0.14), piece("glow_cool", lambda Q: np.maximum(polar(Q)[0] - 1.8, np.abs(Q[:, 1] - 0.6) - 0.05), 80, 0.07, 0.25)]],
                       ["bell", (0, 8.7, 0), [piece("brass_gold", bell_, 900, 0.035, 0.12)]]], ((0, 6.6, 0), 25.0, -30), 1.4)

if want("souk"):
    # a covered market lane: 5.6 wide between its posts, 9 long (Z), 4.6 high, cloth sagging between the beams, rugs and lamps hung on it
    span((-3.4, -0.3, -5.0), (3.4, 5.2, 5.0))

    def wood(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]], axis=1)
        out = []
        for z in (-4.4, -1.47, 1.47, 4.4):
            out += [cap(m, (2.9, -0.3, z), (2.85, 3.5, z), 0.12, 0.1), cap(m, (2.95, 3.4, z), (0, 4.5, z), 0.09), cap(m, (2.87, 2.7, z), (2.1, 3.65, z), 0.06)]
        out += [cap(m, (2.9, 3.45, -4.8), (2.9, 3.45, 4.8), 0.09), cap(Q, (0, 4.5, -4.8), (0, 4.5, 4.8), 0.1)]
        return least(*out)

    def cloth_(shift):
        def f(Q):
            x = np.abs(Q[:, 0])
            u = ((Q[:, 2] + 4.4) / 2.933)
            bay = np.floor(np.clip(u, 0, 2.999))
            v = u - bay
            h = 4.62 - x * 0.375 - 0.42 * np.sin(np.pi * np.clip(v, 0, 1)) * (0.45 + 0.55 * np.sin(np.pi * np.clip(x / 2.95, 0, 1)))
            stripe = np.floor((np.abs(Q[:, 0]) * 1.0 + 0.0) / 0.74) + bay
            sheet = np.maximum(np.abs(Q[:, 1] - h) * 0.8 - 0.045, np.maximum(x - 3.15, np.abs(Q[:, 2]) - 4.4))
            hem = np.maximum(np.abs(x - 3.13) - 0.045, np.maximum(np.abs(Q[:, 1] - 3.2 - 0.09 * np.sin(Q[:, 2] * 7.0)) - 0.24, np.abs(Q[:, 2]) - 4.4))
            d = np.minimum(sheet, hem)
            sel = np.where((np.floor((Q[:, 2] + 4.4) / 0.733) % 2) == shift, -9.0, 9.0)
            edge = 0.3665 - np.abs(((Q[:, 2] + 4.4) / 0.733) % 1.0 - 0.5) * 0.733
            return np.maximum(d, np.where(sel < 0, -edge, edge))
        return f

    def lamps(Q):
        out = []
        for z, x in ((-3.0, 0.8), (0.0, -0.9), (3.0, 0.6)):
            out.append(ell(Q, (x, 3.05, z), (0.2, 0.28, 0.2)))
        return least(*out)

    def metal(Q):
        out = []
        for z, x in ((-3.0, 0.8), (0.0, -0.9), (3.0, 0.6)):
            out += [cap(Q, (x, 3.3, z), (x, 3.95, z), 0.02), np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - np.interp(Q[:, 1], [3.24, 3.5], [0.22, 0.03]), np.maximum(3.24 - Q[:, 1], Q[:, 1] - 3.5)), np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.13, np.abs(Q[:, 1] - 2.77) - 0.05)]
        return least(*out)
    go("souk", [["body", (0, 0, 0), [piece("planks_wood", wood, 1500, 0.045, 0.17), piece("cloth_red", cloth_(0), 2400, 0.045, 0.16), piece("canvas_sail", cloth_(1), 2400, 0.045, 0.16), piece("glow_warm", lamps, 300, 0.045, 0.15), piece("brass_gold", metal, 500, 0.03, 0.10)]]], ((0, 2.4, 0), 17.0, -40), 1.2)

# ------------------------------------------------------------------ Seren: the garden
if want("hedge_arc"):
    # a clipped hedge along 40 degrees of a circle of radius 10 (its middle at the origin, the circle's centre at z = -10), 1.0 high, in flower
    span((-4.2, -0.2, -1.6), (4.2, 1.5, 1.0))

    def rz(Q):
        r = np.hypot(Q[:, 0], Q[:, 2] + 10.0) - 10.0
        a = np.arctan2(Q[:, 0], Q[:, 2] + 10.0)
        return r, a

    def leaf(Q):
        r, a = rz(Q)
        y = Q[:, 1]
        d = np.hypot(np.maximum(np.abs(r) - 0.3, 0), np.maximum(np.abs(y - 0.45) - 0.4, 0)) - 0.14
        d = np.maximum(d, (np.abs(a) - 0.349) * 10.0)
        end = np.minimum(np.linalg.norm(Q - V(math.sin(0.349) * 10, 0.85, math.cos(0.349) * 10 - 10), axis=1), np.linalg.norm(Q - V(-math.sin(0.349) * 10, 0.85, math.cos(0.349) * 10 - 10), axis=1)) - 0.55
        return smin(d, end, 0.15) + 0.05 * noise(Q, 0.35) + 0.03 * noise(Q, 0.16)

    def bloom(k):
        def f(Q):
            rng = np.random.default_rng(20 + k)
            out = []
            for i in range(26):
                a = rng.uniform(-0.34, 0.34)
                u = rng.uniform(-0.42, 0.42)
                y = 1.0 if abs(u) < 0.3 else rng.uniform(0.4, 0.95)
                rr = 10 + (u if abs(u) < 0.3 else math.copysign(0.45, u))
                out.append(ell(Q, (math.sin(a) * rr, y, math.cos(a) * rr - 10), (0.1, 0.075, 0.1)))
            return least(*out)
        return f
    paint(leaf_hedge=((0.16, 0.42, 0.26), 0.9, 0), leaf_pink=((1.0, 0.62, 0.74), 0.7, 0), leaf_white=((1.0, 0.98, 0.92), 0.7, 0))
    go("hedge_arc", [["body", (0, 0, 0), [piece("leaf_hedge", leaf, 1500, 0.06, 0.21), piece("leaf_pink", bloom(0), 900, 0.035, 0.1), piece("leaf_white", bloom(1), 900, 0.035, 0.1)]]], ((0, 0.5, 0), 9.5, -28), 1.0)

if want("pergola"):
    # an arch to walk under: 3.4 wide, 3.6 high, 1.5 deep (Z), white wood with roses all over it
    span((-2.4, -0.2, -1.2), (2.4, 4.4, 1.2))

    def white(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        post = cap(m, (1.75, 0, 0.6), (1.75, 2.6, 0.6), 0.08)
        hoop_ = np.maximum(np.maximum(np.abs(np.hypot(Q[:, 0], (Q[:, 1] - 2.6) * 1.35) - 1.75) - 0.08, 2.6 - Q[:, 1]), np.abs(m[:, 2] - 0.6) - 0.08)
        rungs = [cap(m, (1.75, h, -0.6), (1.75, h, 0.6), 0.04) for h in (0.5, 1.2, 1.9, 2.55)]
        for a in (0.35, 0.8, 1.25):
            rungs.append(cap(m, (math.cos(a) * 1.75, 2.6 + math.sin(a) * 1.75 / 1.35, -0.75), (math.cos(a) * 1.75, 2.6 + math.sin(a) * 1.75 / 1.35, 0.75), 0.05))
        rungs.append(cap(m, (0, 3.9, -0.75), (0, 3.9, 0.75), 0.05))
        foot = box(m, (1.75, 0.1, 0.6), (0.16, 0.14, 0.16), 0.03)
        return least(post, hoop_, foot, *rungs)

    def vine(Q):
        rng = np.random.default_rng(31)
        out = []
        for i in range(46):
            t = rng.uniform(0, 1)
            s = rng.choice([-1, 1])
            if t < 0.5:
                c = V(s * 1.75, t * 5.2, rng.uniform(-0.65, 0.65))
            else:
                a = (t - 0.5) * math.pi
                c = V(s * math.cos(a) * 1.8, 2.6 + math.sin(a) * 1.8 / 1.35, rng.uniform(-0.7, 0.7))
            out.append(ell(Q, tuple(c), (rng.uniform(0.18, 0.34), rng.uniform(0.18, 0.34), rng.uniform(0.18, 0.3))))
        return least(*out) + 0.06 * noise(Q, 0.22)

    def rose(k):
        def f(Q):
            rng = np.random.default_rng(50 + k)
            out = []
            for i in range(34):
                t = rng.uniform(0.02, 1)
                s = rng.choice([-1, 1])
                z = rng.choice([-1, 1]) * rng.uniform(0.35, 0.85)
                if t < 0.5:
                    c = V(s * (1.75 + rng.choice([-1, 1]) * 0.2), t * 5.2, z)
                else:
                    a = (t - 0.5) * math.pi
                    rr = 1.8 + rng.choice([-0.2, 0.24])
                    c = V(s * math.cos(a) * rr, 2.6 + math.sin(a) * rr / 1.35, z)
                out.append(ball(Q, tuple(c), rng.uniform(0.08, 0.13)))
            return least(*out)
        return f
    paint(leaf_hedge=((0.16, 0.42, 0.26), 0.9, 0), leaf_pink=((1.0, 0.62, 0.74), 0.7, 0), leaf_white=((1.0, 0.98, 0.92), 0.7, 0), enamel_white=((0.96, 0.95, 0.92), 0.35, 0))
    go("pergola", [["body", (0, 0, 0), [piece("enamel_white", white, 1500, 0.045, 0.16), piece("leaf_hedge", vine, 2800, 0.055, 0.15), piece("leaf_pink", rose(0), 900, 0.04, 0.1), piece("leaf_white", rose(1), 700, 0.04, 0.1)]]], ((0, 2.0, 0), 11.0, -28), 1.0)

if want("topiary"):
    # a bird clipped out of a bush, in a white stone pot: 3.3 high, facing +Z
    span((-1.3, -0.1, -1.6), (1.3, 3.6, 1.5))

    def bird(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]], axis=1)
        b = ell(Q, (0, 1.75, 0), (0.52, 0.55, 0.75))
        neck = chain(Q, [(0, 1.95, 0.45), (0, 2.45, 0.62), (0, 2.8, 0.55)], [0.3, 0.2, 0.2], 0.1)
        head = ell(Q, (0, 2.92, 0.62), (0.22, 0.21, 0.27))
        beak = cap(Q, (0, 2.9, 0.82), (0, 2.82, 1.14), 0.08, 0.02)
        tail = least(*[chain(Q, [(0, 1.8, -0.55), (u * 0.5, 2.3, -1.0), (u, 2.95, -1.12)], [0.2, 0.16, 0.13], 0.08) for u in (-0.55, -0.2, 0.2, 0.55)])
        wing = ell(m, (0.48, 1.85, -0.1), (0.16, 0.36, 0.62))
        stem = cap(Q, (0, 0.8, 0), (0, 1.4, 0), 0.14)
        return smin(smin(smin(smin(b, neck, 0.15), head, 0.1), smin(tail, wing, 0.05), 0.12), least(beak, stem), 0.05) + 0.045 * noise(Q, 0.24)

    def pot(Q):
        r, y = polar(Q)[0], Q[:, 1]
        o = ext_(r - np.interp(y, [0, 0.1, 0.16, 0.7, 0.8, 0.9], [0.5, 0.48, 0.36, 0.56, 0.66, 0.66]), y, 0, 0.9)
        return np.maximum(o, -ext_(r - 0.54, y, 0.74, 2.0))

    def ext_(u, v, lo, hi):
        return np.maximum(u, np.maximum(lo - v, v - hi))
    paint(leaf_hedge=((0.16, 0.42, 0.26), 0.9, 0), enamel_white=((0.96, 0.95, 0.92), 0.35, 0))
    go("topiary", [["body", (0, 0, 0), [piece("leaf_hedge", bird, 1900, 0.05, 0.16), piece("enamel_white", pot, 500, 0.05, 0.17), piece("brass_gold", lambda Q: least(np.maximum(np.abs(polar(Q)[0] - 0.66) - 0.04, np.abs(Q[:, 1] - 0.86) - 0.05), np.maximum(np.abs(polar(Q)[0] - 0.47) - 0.04, np.abs(Q[:, 1] - 0.4) - 0.03)), 300, 0.03, 0.1)]]], ((0, 1.7, 0), 8.2, -28), 1.0)

if want("maker_statue"):
    # one of the Makers as the Keepers remember them: tall, long-armed, a crown of leaves, a seed of light held out.  6.2 high, facing +Z
    span((-1.9, -0.2, -1.6), (1.9, 6.8, 2.2))

    def fig(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]], axis=1)
        y = Q[:, 1]
        r = np.hypot(Q[:, 0], Q[:, 2] * 1.25)
        a = np.arctan2(Q[:, 0], Q[:, 2])
        robe = np.maximum(r - np.interp(y, [1.0, 1.3, 2.6, 3.8, 4.5, 4.9], [1.05, 0.98, 0.62, 0.44, 0.5, 0.2]) * (1 + 0.07 * np.sin(a * 11) * np.interp(y, [1.0, 3.6], [1.0, 0.1])), np.maximum(1.0 - y, y - 4.9)) * 0.85
        neck = cap(Q, (0, 4.8, 0), (0, 5.2, 0.05), 0.13)
        head = ell(Q, (0, 5.5, 0.08), (0.27, 0.42, 0.31))
        arm = chain(m, [(0.42, 4.55, 0), (0.78, 3.75, 0.35), (0.3, 3.55, 1.05)], [0.17, 0.13, 0.09], 0.08)
        hand = ell(m, (0.2, 3.52, 1.15), (0.14, 0.07, 0.18))
        eyes = ell(m, (0.11, 5.52, 0.36), (0.07, 0.03, 0.06))
        return np.maximum(smin(smin(smin(robe, neck, 0.12), head, 0.06), smin(arm, hand, 0.05), 0.08), -eyes)

    def base(Q):
        t = fold(Q, 8)
        y = Q[:, 1]
        return np.maximum(t[:, 2] - np.interp(y, [0, 0.3, 0.35, 0.85, 0.9, 1.05], [1.5, 1.5, 1.25, 1.2, 1.35, 1.35]), np.maximum(-0.2 - y, y - 1.05))

    def crown(Q):
        t = fold(Q - V(0, 0, 0.05), 9)
        lf = blade(t, (0, 5.72, 0.26), (0, 6.35, 0.5), 0.2, 0.05) if False else np.maximum(cap(t, (0, 5.7, 0.27), (0, 6.3, 0.5), 0.13, 0.02), -9)
        band = np.maximum(np.abs(np.hypot(Q[:, 0], (Q[:, 2] - 0.05)) - 0.29) - 0.04, np.abs(Q[:, 1] - 5.72) - 0.05)
        hem = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2] * 1.25) - 1.04) - 0.06, np.abs(Q[:, 1] - 1.12) - 0.06)
        belt = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2] * 1.25) - 0.52) - 0.05, np.abs(Q[:, 1] - 3.2) - 0.06)
        return least(lf, band, hem, belt)
    paint(glyph_white=((0.9, 0.89, 0.86), 0.6, 0))
    go("maker_statue", [["body", (0, 0, 0), [piece("glyph_white", fig, 3000, 0.05, 0.17), piece("glyph_white", base, 300, 0.08, 0.3), piece("brass_gold", crown, 900, 0.035, 0.11), piece("glow_cool", lambda Q: ell(Q, (0, 3.75, 1.16), (0.15, 0.2, 0.15)), 90, 0.035, 0.11)]]], ((0, 3.2, 0), 14.5, -28), 1.1)

if want("keeper_dome"):
    # a Keeper's house, a seed pod of white shell on a stone ring: radius 1.0 at the foot, 1.05 high, its round door to +Z.  Scaled by the game
    span((-1.35, -0.1, -1.35), (1.35, 1.5, 1.45))
    N = 9

    def shellr(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        k = np.abs(np.sin(a * N / 2.0)) ** 0.7
        return r - np.interp(y, [0.0, 0.12, 0.35, 0.6, 0.8, 0.93, 1.0], [0.97, 1.0, 0.96, 0.78, 0.52, 0.24, 0.05]) * (0.955 + 0.045 * k)

    def doorcut(Q, g=0.0):
        return np.maximum(np.where(Q[:, 1] > 0.24, np.hypot(Q[:, 0], Q[:, 1] - 0.24), np.abs(Q[:, 0])) - 0.21 - g, 0.45 - Q[:, 2])

    def shell(Q):
        d = np.maximum(shellr(Q), np.maximum(-Q[:, 1], Q[:, 1] - 1.0)) * 0.8
        porch = np.maximum(np.maximum(np.where(Q[:, 1] > 0.24, np.hypot(Q[:, 0], Q[:, 1] - 0.24), np.abs(Q[:, 0])) - 0.29, np.abs(Q[:, 2] - 0.8) - 0.3), -Q[:, 1])
        d = smin(d, porch, 0.06)
        w = least(*[np.linalg.norm((Q - V(math.sin(a) * 0.96, 0.4, math.cos(a) * 0.96)) , axis=1) - 0.13 for a in (1.25, -1.25, 2.4, -2.4)])
        return np.maximum(np.maximum(d, -doorcut(Q)), -w)

    def gold(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        k = np.round(a / (math.tau / N)) * (math.tau / N)
        seam = np.maximum(np.maximum(np.abs(r * np.sin(a - k)) - 0.012, np.abs(shellr(Q)) - 0.022), np.maximum(0.05 - y, y - 0.95))
        seam = np.maximum(seam, -doorcut(Q, 0.12))
        frame = np.maximum(np.maximum(np.abs(np.where(y > 0.24, np.hypot(Q[:, 0], y - 0.24), np.abs(Q[:, 0])) - 0.235) - 0.026, np.abs(Q[:, 2] - 1.09) - 0.035), -y)
        ring = np.maximum(np.abs(r - 1.0) - 0.03, np.abs(y - 0.03) - 0.035)
        ring = np.maximum(ring, -doorcut(Q, 0.02))
        wr = []
        for b in (1.25, -1.25, 2.4, -2.4):
            P = Q - V(math.sin(b) * 0.95, 0.4, math.cos(b) * 0.95)
            n_ = V(math.sin(b) * 0.95, 0.3, math.cos(b) * 0.95)
            n_ = n_ / np.linalg.norm(n_)
            s = P @ n_
            q = np.linalg.norm(P - np.outer(s, n_), axis=1)
            wr.append(np.maximum(np.abs(q - 0.13) - 0.02, np.abs(s) - 0.045))
        tip = least(ball(Q, (0, 1.07, 0), 0.055), cap(Q, (0, 0.95, 0), (0, 1.22, 0), 0.02, 0.006), np.maximum(np.abs(r - 0.2) - 0.02, np.abs(y - 0.955) - 0.025))
        return least(seam, frame, ring, tip, *wr)

    def glow(Q):
        wins = least(*[ell(Q, (math.sin(a) * 0.86, 0.38, math.cos(a) * 0.86), (0.12, 0.12, 0.12)) for a in (1.25, -1.25, 2.4, -2.4)])
        fan = np.maximum(np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 0.24) - 0.21, np.abs(Q[:, 2] - 0.9) - 0.015), 0.27 - Q[:, 1])
        return least(wins, fan)

    def door(Q):
        d = np.maximum(np.maximum(np.where(Q[:, 1] > 0.24, np.hypot(Q[:, 0], Q[:, 1] - 0.24), np.abs(Q[:, 0])) - 0.21, np.abs(Q[:, 2] - 0.9) - 0.025), np.maximum(-Q[:, 1], Q[:, 1] - 0.26))
        d = np.maximum(d, -np.maximum(np.abs(Q[:, 0]) - 0.006, 0.9 - Q[:, 2]))
        return d
    paint(enamel_shell=((0.93, 0.92, 0.95), 0.3, 0.05))
    go("keeper_dome", [["body", (0, 0, 0), [piece("enamel_shell", shell, 3600, 0.022, 0.07), piece("brass_gold", gold, 3000, 0.012, 0.036), piece("glow_cool", glow, 300, 0.02, 0.06), piece("planks_wood", door, 200, 0.02, 0.06)]]], ((0, 0.5, 0), 3.7, -26), 0.9)

# ------------------------------------------------------------------ Tessaly: the Vault
if want("vault_gate"):
    # the Builders' door in the ice: a stone face 17 wide and 14.6 high, a round way 7.6 across with its middle at 5.4, two rings of
    # brass round it (parts, about Z at y = 5.4) and a pillar with a flame-bowl either side.  Faces +Z; the way itself is at z = 0.6
    span((-9.4, -1.4, -2.4), (9.4, 15.6, 3.6))
    C = 5.4

    def rr(Q):
        return np.hypot(Q[:, 0], Q[:, 1] - C)

    def face(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        slab = np.maximum(np.maximum(x - np.interp(y, [0, 6, 11.5, 14.2], [7.4, 7.2, 5.6, 2.2]), z - np.interp(y, [0, 13], [0.9, 0.3])), np.maximum(-1.2 - y, np.maximum(y - 14.2, -2.0 - z)))
        st = np.abs(((y + 0.6) / 1.5) % 1.0 - 0.5) * 1.5
        slab = groove(slab, st, 0.07, 0.12)
        slab = np.maximum(slab, -np.maximum(rr(Q) - 4.9, 0.25 - z))
        slab = np.maximum(slab, -np.maximum(rr(Q) - 3.7, -1.4 - z))
        col = np.maximum(np.maximum(np.abs(x - 7.4) - np.interp(y, [0, 0.9, 1.0, 9.4, 9.8, 10.6], [1.25, 1.25, 0.95, 0.8, 1.15, 1.2]), np.abs(z - 0.9) - np.interp(y, [0, 0.9, 1.0, 9.4, 9.8, 10.6], [1.25, 1.25, 0.95, 0.8, 1.15, 1.2])), np.maximum(-1.2 - y, y - 10.6))
        col = groove(col, np.abs(((y) / 2.1) % 1.0 - 0.5) * 2.1, 0.05, 0.09)
        lint = np.maximum(np.maximum(x - np.interp(y, [11.3, 12.4], [6.4, 5.8]), z - 1.3), np.maximum(11.3 - y, np.maximum(y - 12.4, -1 - z)))
        return least(slab, col, lint) + 0.05 * noise(Q, 0.7)

    def gold(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        lip = np.maximum(np.abs(rr(Q) - 3.72) - 0.16, np.abs(z - 0.35) - 0.2)
        rim = np.maximum(np.abs(rr(Q) - 5.0) - 0.14, np.abs(z - 0.78) - 0.2)
        bands = least(*[np.maximum(np.maximum(np.abs(x - 7.4) - 1.0, np.abs(z - 0.9) - 1.0), np.abs(y - h) - 0.12) for h in (1.2, 9.2)])
        bowl = np.maximum(np.hypot(x - 7.4, z - 0.9) - np.interp(y, [10.6, 10.9, 11.6, 11.9], [0.4, 0.45, 1.15, 1.2]), np.maximum(10.6 - y, y - 11.9))
        bowl = np.maximum(bowl, -np.maximum(np.hypot(x - 7.4, z - 0.9) - 1.0, 11.55 - y))
        eye = np.maximum(np.abs(np.hypot(Q[:, 0], (y - 12.9) * 1.5) - 0.95) - 0.1, np.abs(z - 0.42) - 0.16)
        return least(lip, rim, bands, bowl, eye)

    def rune(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        out = [np.maximum(np.hypot(Q[:, 0], (y - 12.9) * 1.5) - 0.5, np.abs(z - 0.42) - 0.12)]
        for i, h in enumerate((2.6, 4.7, 6.8, 8.6)):
            u, v = x - 7.4, y - h
            g = [np.abs(np.hypot(u, v) - 0.36) - 0.07, np.minimum(np.maximum(np.abs(u) - 0.07, np.abs(v) - 0.42), np.maximum(np.abs(v) - 0.07, np.abs(u) - 0.42)), np.abs(np.abs(u) + np.abs(v) - 0.42) - 0.07, np.minimum(np.maximum(np.abs(np.abs(u) - 0.25) - 0.06, np.abs(v) - 0.42), np.maximum(np.abs(v) - 0.06, np.abs(u) - 0.28))][i]
            out.append(np.maximum(g, np.abs(z - 1.86 + np.interp(y, [1.0, 9.4], [0.0, 0.15])) - 0.1))
        out.append(np.maximum(np.hypot(x - 7.4, z - 0.9) - 0.98, np.abs(y - 11.62) - 0.1))
        return least(*out)

    def ring_(r0, n, w):
        def f(Q):
            r, a = rr(Q), np.arctan2(Q[:, 0], Q[:, 1] - C)
            st = math.tau / n
            k = np.round(a / st) * st
            u, v = r * np.sin(a - k), r * np.cos(a - k)
            band = np.maximum(np.abs(r - r0) - w, np.abs(Q[:, 2] - 0.62) - 0.12)
            tooth = np.maximum(np.maximum(np.abs(u) - 0.2, np.abs(v - r0) - w - 0.16), np.abs(Q[:, 2] - 0.62) - 0.2)
            cut = np.maximum(np.abs(np.abs(u) - r0 * st * 0.25) - 0.05, np.abs(v - r0) - w * 0.5)
            return np.minimum(np.maximum(band, -cut), tooth)
        return f
    go("vault_gate", [["body", (0, 0, 0), [piece("glyph_stone", face, 5200, 0.10, 0.3), piece("brass_gold", gold, 3200, 0.07, 0.2), piece("glow_cool", rune, 1700, 0.05, 0.13)]],
                      ["ring_a", (0, C, 0.62), [piece("brass_gold", ring_(4.55, 14, 0.24), 2200, 0.05, 0.14)]],
                      ["ring_b", (0, C, 0.62), [piece("copper_dome", ring_(4.02, 9, 0.17), 1500, 0.045, 0.13)]]], ((0, 6.8, 0), 32.0, -24), 1.6)

# ------------------------------------------------------------------ Jubilee: the Comet's station
if want("comet_station"):
    # a coaster station, 17.6 along X and 9.4 deep: striped posts, a roof with its edges turned up, bulbs all round, a comet on top,
    # a driver's box at one end.  The deck's top is at y = 0.6 and the track goes through the middle along X
    span((-9.4, -0.3, -5.2), (9.4, 10.4, 5.2))

    def roofy(Q):
        return 5.35 + 0.95 * (np.abs(Q[:, 2]) / 4.7) ** 2.2 + 0.35 * (np.abs(Q[:, 0]) / 8.8) ** 3

    def roofb(Q, g=0.0):
        return np.maximum(np.abs(Q[:, 0]) - 8.8 - g, np.abs(Q[:, 2]) - 4.7 - g)

    def red(Q):
        y = Q[:, 1]
        roof = np.maximum(np.abs(y - roofy(Q) - 0.1) * 0.85 - 0.13, roofb(Q))
        skirt = np.maximum(np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 8.0, np.abs(Q[:, 2]) - 4.0)) - 0.08, np.abs(y - 0.28) - 0.4), -9)
        skirt = np.maximum(skirt, np.sin(Q[:, 0] * 4.2 + Q[:, 2] * 4.2) * 0.2)
        t = cap(Q * [1, 1, 1], (-0.6, 8.2, 0), (-0.6, 8.2, 0), 0.0)
        posts = []
        for x in (-7.0, 7.0):
            for z in (-3.2, 3.2):
                r = np.hypot(Q[:, 0] - x, Q[:, 2] - z)
                a = np.arctan2(Q[:, 0] - x, Q[:, 2] - z)
                posts.append(np.maximum(np.maximum(r - 0.25, np.abs(y - 3.1) - 2.5), np.sin(a * 2 + y * 4.0) * 0.15))
        return least(roof, skirt, *posts)

    def cream(Q):
        y = Q[:, 1]
        under = np.maximum(np.abs(y - roofy(Q) + 0.1) * 0.85 - 0.07, roofb(Q, -0.12))
        skirt = np.maximum(np.maximum(np.abs(np.maximum(np.abs(Q[:, 0]) - 8.0, np.abs(Q[:, 2]) - 4.0)) - 0.075, np.abs(y - 0.28) - 0.4), -np.sin(Q[:, 0] * 4.2 + Q[:, 2] * 4.2) * 0.2)
        posts = [np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.23, np.abs(y - 3.1) - 2.5) for x in (-7.0, 7.0) for z in (-3.2, 3.2)]
        booth = np.maximum(np.hypot(Q[:, 0] - 5.4, Q[:, 2] - 2.9) - 0.85, np.maximum(0.55 - y, y - 1.75))
        roofk = np.maximum(np.hypot(Q[:, 0] - 5.4, Q[:, 2] - 2.9) - np.interp(y, [2.95, 3.05, 3.7], [1.1, 1.05, 0.1]), np.maximum(2.95 - y, y - 3.7))
        return least(under, skirt, booth, roofk, *posts)

    def gold(Q):
        y = Q[:, 1]
        edge = np.maximum(np.abs(roofb(Q)) - 0.1, np.abs(y - roofy(Q)) - 0.24)
        caps_ = [np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - np.interp(y, [5.0, 5.35], [0.28, 0.6]), np.maximum(5.0 - y, y - roofy(Q))) for x in (-7.0, 7.0) for z in (-3.2, 3.2)]
        feet = [np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.38, np.abs(y - 0.72) - 0.14) for x in (-7.0, 7.0) for z in (-3.2, 3.2)]
        rails = least(*[np.maximum(np.minimum(np.hypot(y - h, Q[:, 2] - s * 3.75) - 0.05, 9), np.abs(np.abs(Q[:, 0]) - 4.0) - 2.4) for h in (1.15, 1.6) for s in (-1,)], *[cap(Q, (x, 0.6, -3.75), (x, 1.65, -3.75), 0.05) for x in (-6.4, -4.8, -3.2, -1.6, 1.6, 3.2, 4.8, 6.4)])
        P = Q - V(2.2, 7.7, 0)
        a = np.arctan2(P[:, 1], P[:, 0])
        r = np.hypot(P[:, 0], P[:, 1])
        k = np.abs(((a / (math.tau / 5) + 0.25) % 1.0) - 0.5) * 2
        star = np.maximum(r - (0.72 + 0.72 * (1 - k)), np.abs(P[:, 2]) - 0.34 + 0.12 * r) * 0.7
        pole = cap(Q, (2.2, 5.4, 0), (2.2, 7.0, 0), 0.14)
        lever = least(cap(Q, (4.3, 0.6, 3.2), (4.15, 1.5, 3.0), 0.05), ball(Q, (4.13, 1.58, 2.97), 0.12))
        boothr = np.maximum(np.abs(np.hypot(Q[:, 0] - 5.4, Q[:, 2] - 2.9) - 0.86) - 0.05, np.minimum(np.abs(y - 1.75) - 0.06, np.abs(y - 2.92) - 0.06))
        boothp = least(*[cap(Q, (5.4 + math.sin(b) * 0.8, 1.7, 2.9 + math.cos(b) * 0.8), (5.4 + math.sin(b) * 0.8, 2.95, 2.9 + math.cos(b) * 0.8), 0.045) for b in np.linspace(0, math.tau, 7)[:-1]])
        return least(edge, rails, star, pole, lever, boothr, boothp, *caps_, *feet)

    def tail(c):
        def f(Q):
            out = []
            for i in range(3):
                h = 7.95 - i * 0.42
                pts = [(1.6, h, 0), (-0.6, h + 0.25, 0), (-3.2, h + 0.1 - i * 0.12, 0), (-5.4 + i * 0.8, h - 0.5 - i * 0.15, 0)]
                if i % 2 == c:
                    d = chain(Q * [1, 1, 0.55], pts, [0.24, 0.2, 0.13, 0.03], 0.1)
                    out.append(d)
            return least(*out)
        return f

    def bulbs(Q):
        y = Q[:, 1]
        out = np.full(len(Q), 9.0)
        for z in (-4.82, 4.82):
            k = np.clip(np.round(Q[:, 0] / 0.7), -12, 12) * 0.7
            yy = 5.35 + 0.95 * (4.7 / 4.7) ** 2.2 + 0.35 * (np.abs(k) / 8.8) ** 3
            out = np.minimum(out, np.sqrt((Q[:, 0] - k) ** 2 + (y - yy) ** 2 + (Q[:, 2] - z) ** 2) - 0.12)
        for x in (-8.92, 8.92):
            k = np.clip(np.round(Q[:, 2] / 0.7), -6, 6) * 0.7
            yy = 5.7 + 0.95 * (np.abs(k) / 4.7) ** 2.2
            out = np.minimum(out, np.sqrt((Q[:, 2] - k) ** 2 + (y - yy) ** 2 + (Q[:, 0] - x) ** 2) - 0.12)
        return least(out, ball(Q, (5.4, 2.45, 2.9), 0.2))
    go("comet_station", [["body", (0, 0, 0), [piece("paint_red", red, 3600, 0.08, 0.24), piece("plaster_cream", cream, 2600, 0.07, 0.22), piece("brass_gold", gold, 4200, 0.06, 0.18), piece("paint_blue", tail(0), 500, 0.06, 0.2), piece("coral_pink", tail(1), 300, 0.06, 0.2), piece("glow_warm", bulbs, 1300, 0.055, 0.15)]]], ((0, 4.4, 0), 25.0, -24), 1.5)

if want("road_gate"):
    # The gateway where a road goes through the cliffs: two hewn posts 5.2 either side on heaped stone, a bent beam across at 5.9, all lashed with rope.
    LEAN = 0.16

    def post_at(m):
        """Points moved so that the leaning post stands upright at x = 0."""
        P = m.copy()
        P[:, 0] = m[:, 0] - 5.2 + LEAN * (np.clip(m[:, 1], 0, None) / 6.6) ** 1.4
        return P

    def wood(Q):
        m = sym(Q)
        P = post_at(m)
        r, a = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 2], P[:, 0])
        rad = np.interp(P[:, 1], [-0.4, 0.4, 3.0, 5.6, 6.9], [0.50, 0.42, 0.345, 0.30, 0.27])
        hewn = r * np.cos((a + math.pi / 8) % (math.pi / 4) - math.pi / 8)
        d = smax((hewn - rad) * 0.9, np.maximum(-0.5 - P[:, 1], P[:, 1] - 6.95), 0.05)
        # the top of the post is cut to a point, with a notch under it
        d = smax(d, (r + (P[:, 1] - 7.15) * 0.9) * 0.72, 0.03)
        d = groove(d, P[:, 1] - 6.42, 0.05, 0.06)
        brace = least(cap(m, (5.02, 4.1, 0.0), (3.9, 5.75, 0.0), 0.13, 0.115), cap(m, (5.20, 0.35, 0.95), (5.13, 2.3, 0.28), 0.13, 0.10))
        return smin(d, brace, 0.03) + 0.018 * noise(Q * np.array([[5.0, 0.7, 5.0]]), 1.0)

    def beam(Q):
        # it sags a little and its ends turn up
        x = np.abs(Q[:, 0])
        by = 5.86 + 0.05 * np.cos(x * 0.5) + 0.030 * np.clip(x - 5.6, 0, None) ** 2 * 5
        b = np.hypot((Q[:, 1] - by) * 0.96, Q[:, 2] - 0.0)
        d = smax(b - np.interp(x, [0, 5.0, 6.6], [0.235, 0.22, 0.15]), x - 6.72, 0.05)
        return d + 0.012 * np.sin(np.arctan2(Q[:, 2], Q[:, 1] - by) * 5 + x * 0.6) + 0.015 * noise(Q * np.array([[0.7, 5.0, 5.0]]), 1.0)

    def stones(Q):
        m = sym(Q) - V(5.2, 0, 0)
        rng = np.random.default_rng(8)
        ds = []
        for ring, n, r, h, k in ((0, 8, 0.78, 0.16, 0.40), (1, 7, 0.62, 0.55, 0.33), (2, 5, 0.46, 0.90, 0.26)):
            for i in range(n):
                a = i * math.tau / n + ring * 0.4 + rng.uniform(-0.12, 0.12)
                t = rng.uniform(-0.3, 0.3)
                ax = [V(math.cos(a), t * 0.4, math.sin(a)), V(-0.4 * t * math.cos(a), 1, -0.4 * t * math.sin(a)), V(-math.sin(a), 0, math.cos(a))]
                ax = [v / np.linalg.norm(v) for v in ax]
                ds.append(box(m, (r * math.cos(a), h + rng.uniform(-0.04, 0.05), r * math.sin(a)), (k * 0.62, k * rng.uniform(0.44, 0.58), k * rng.uniform(0.72, 0.95)), 0.09, ax))
        return np.min(np.stack(ds), axis=0) + 0.035 * noise(Q, 2.2)

    def rope(Q):
        m = sym(Q)
        P = post_at(m)
        ds = []
        for y in (5.52, 5.62, 5.72, 6.02, 6.12, 6.22):
            ds.append(hoop(P, (0, y, 0), Y, 0.335, 0.045))
        for k in range(4):
            ds.append(hoop(m, (4.70 + k * 0.095, 5.86, 0), X, 0.262, 0.045))
        for k in range(3):
            ds.append(hoop(P, (0, 1.95 + k * 0.1, 0.06), Y, 0.45, 0.045))
        ds.append(chain(m, [(4.86, 5.7, 0.26), (4.80, 5.3, 0.33), (4.84, 5.05, 0.32)], [0.035, 0.032, 0.028], 0.01))
        return np.min(np.stack(ds), axis=0)

    def iron(Q):
        m = sym(Q)
        P = post_at(m)
        d = least(hoop(P, (0, 4.75, 0), Y, 0.335, 0.05, 0.10), hoop(P, (0, 1.30, 0), Y, 0.41, 0.05, 0.10))
        # the arm for a lantern, with a scroll under it
        d = np.minimum(d, chain(m, [(4.75, 4.75, 0.18), (4.45, 4.80, 0.42), (4.22, 4.72, 0.55), (4.20, 4.60, 0.56)], [0.045, 0.04, 0.035, 0.03], 0.02))
        # rings for the board to hang from
        d = np.minimum(d, least(hoop(m, (3.6, 5.62, 0.0), X, 0.27, 0.035), cap(m, (3.6, 5.62, 0.10), (3.6, 5.35, 0.10), 0.03), hoop(m, (1.4, 5.66, 0.0), X, 0.27, 0.035), cap(m, (1.4, 5.62, 0.10), (1.4, 5.35, 0.10), 0.03)))
        return d

    def flags(Q):
        m = sym(Q)
        ds = []
        for x, y0, long, w in ((6.15, 5.86, 1.5, 0.27),):
            t = np.clip((y0 - m[:, 1]) / long, 0, 1)
            sway = 0.10 * np.sin(t * 5.0) * t
            half = w * (1 - 0.25 * t)
            cut = m[:, 1] - (y0 - long + 0.30 * (1 - np.abs(m[:, 0] - x) / w))
            ds.append(smax(np.maximum(np.abs(m[:, 0] - x) - half, np.abs(Q[:, 2] - sway) - 0.022), np.maximum(m[:, 1] - y0, -cut * 0.8), 0.01))
        return np.min(np.stack(ds), axis=0) * 0.8

    span((0.9, -0.6, -1.4), (7.0, 7.6, 1.4))
    half = [piece("bark_old", wood, 1500, 0.055, 0.2), piece("stone_block", stones, 1000, 0.055, 0.2), piece("canvas_sail", rope, 900, 0.030, 0.12), piece("iron_cast", iron, 520, 0.030, 0.12), piece("cloth_red", flags, 160, 0.03, 0.12)]
    span((-7.2, 5.2, -0.7), (7.2, 7.4, 0.7))
    whole = half + mirror_x(half) + [piece("bark_old", beam, 700, 0.055, 0.2)]
    go("road_gate", [["body", (0, 0, 0), whole]], ((0, 3.4, 0), 21.0, -24))
