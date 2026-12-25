"""The farm in the Orchard (assets/models/farm/*.glb): Nan's house, dry-stone wall, a scarecrow, beehives, the table for the harvest
supper, crates of apples and a picker's ladder.  Fronts face +Z, feet at y = 0 (Godot axes).

Run:  python farm.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, piece, span, sym  # noqa: E402
from sculpt import V, ball, box, cap, chain, disc, ell, hoop, noise, smax, smin, step  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(planks_wood=((0.42, 0.28, 0.16), 0.8, 0), thatch_straw=((0.62, 0.5, 0.26), 0.95, 0), glow_warm=((1.0, 0.78, 0.42), 0.3, 0, 1.8), iron_cast=((0.27, 0.28, 0.31), 0.5, 0.7), stone_block=((0.62, 0.56, 0.48), 0.85, 0),
      brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), plaster_cream=((0.93, 0.87, 0.74), 0.8, 0), paint_red=((0.78, 0.24, 0.18), 0.45, 0.1), paint_blue=((0.2, 0.42, 0.62), 0.45, 0.1), canvas_sail=((0.9, 0.85, 0.74), 0.9, 0),
      bark_old=((0.34, 0.25, 0.17), 0.95, 0), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), bricks_red=((0.5, 0.26, 0.2), 0.9, 0), cloth_red=((0.62, 0.16, 0.16), 0.85, 0), moss_green=((0.3, 0.45, 0.16), 0.95, 0), coral_pink=((0.95, 0.52, 0.48), 0.75, 0),
      canvas_sack=((0.74, 0.58, 0.38), 0.95, 0), skin_carrot=((0.95, 0.48, 0.12), 0.6, 0), bone_crust=((0.78, 0.5, 0.22), 0.7, 0))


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


if want("farmhouse"):
    # 8.4 wide, 5.8 deep, 7.4 to the top of its chimney; the door faces +Z
    span((-5.6, -0.8, -4.2), (6.0, 8.0, 5.4))

    def top(Q):
        x, z = Q[:, 0], np.abs(Q[:, 2])
        brow = 1.25 * np.exp(-((np.abs(x) - 2.35) / 0.85) ** 2) * step(1.0, 2.7, Q[:, 2])
        return 5.95 + 0.016 * x * x - np.interp(z, [0, 0.4, 2.9, 3.6], [0, 0.16, 2.75, 3.4]) + brow

    def walls(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        d = smax(smax(x - 4.15, z - 2.85, 0.12), np.maximum((y - top(Q)) * 0.62, -0.5 - y), 0.05)
        d = d + 0.03 * noise(Q, 0.9)
        door = np.maximum(x - 0.62, np.maximum(y - 2.2, 2.55 - Q[:, 2]))
        return np.maximum(d, -door)

    def thatch(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        t = top(Q)
        d = smax(np.abs(y - t - 0.12) * 0.66 - 0.25, smax(x - 4.85, z - 3.55, 0.3), 0.22)
        d = d + 0.035 * np.sin(Q[:, 0] * 11 + noise(Q, 1.2) * 3.0) * step(2.6, 3.4, z) + 0.03 * noise(Q, 2.6)
        d = groove(d, np.abs(((t - y + z) / 0.62) % 1.0 - 0.5) * 0.62, 0.05, 0.03)
        lap = 0.85 + 0.2 * np.abs(np.sin(Q[:, 0] * 2.6))
        ridge = smax(np.abs(y - t - 0.42) * 0.7 - 0.13, smax(x - 4.95, z - lap, 0.08), 0.1)
        P = Q - V(0, 0, 3.6)
        porch = smax(np.abs(P[:, 1] - 3.0 + 0.62 * np.abs(P[:, 0]) + 0.10 * P[:, 0] ** 2) * 0.75 - 0.17, smax(np.abs(P[:, 0]) - 1.45, np.abs(P[:, 2]) - 1.15, 0.2), 0.14)
        return least(d, ridge, porch + 0.02 * noise(Q, 3.0))

    def timber(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        front = np.abs(z - 2.86) - 0.09
        end = np.abs(x - 4.16) - 0.09
        beam = np.maximum(np.abs(y - 2.62) - 0.13, np.minimum(np.maximum(front, x - 4.2), np.maximum(end, np.abs(z) - 2.9)))
        posts = np.maximum(np.maximum(np.abs(x - 4.12) - 0.16, np.abs(np.abs(z) - 2.82) - 0.16), np.maximum(-y, y - 3.1))
        studs_ = np.maximum(np.maximum(front, np.minimum(np.abs(x - 1.15), np.abs(x - 3.5)) - 0.1), np.maximum(-y, y - 2.7))
        gable = np.maximum(np.maximum(end, np.abs(z) - 0.11), np.maximum(2.6 - y, y - 5.5))
        brace = np.maximum(end, np.maximum(np.abs(np.abs(np.abs(z) - 1.3) * 0.0 + (y - 2.7) - (2.35 - np.abs(z)) * 0.95) * 0.72 - 0.1, np.maximum(2.6 - y, np.abs(z) - 2.4)))
        frame = np.maximum(np.maximum(np.abs(np.maximum(x - 0.72, y - 2.28)) - 0.11, np.maximum(-y, y - 2.5)), np.abs(z - 2.9) - 0.13)
        door = np.maximum(np.maximum(x - 0.62, np.maximum(y - 2.2, 0.02 - y)), np.abs(z - 2.74) - 0.06)
        door = groove(door, np.abs((Q[:, 0] / 0.31) % 1.0 - 0.5) * 0.31, 0.02, 0.03)
        low = np.maximum(np.maximum(np.abs(np.maximum(np.abs(x - 2.35) - 0.62, np.abs(y - 1.55) - 0.5)) - 0.075, np.abs(z - 2.93) - 0.1), np.maximum(np.abs(x - 2.35) - 0.72, np.abs(y - 1.55) - 0.6))
        up = np.maximum(np.maximum(np.abs(np.maximum(np.abs(x - 2.35) - 0.5, np.abs(y - 3.45) - 0.42)) - 0.075, np.abs(z - 2.93) - 0.1), np.maximum(np.abs(x - 2.35) - 0.6, np.abs(y - 3.45) - 0.52))
        bars = np.maximum(np.minimum(np.maximum(np.abs(x - 2.35) - 0.03, np.minimum(np.abs(y - 1.55) - 0.5, np.abs(y - 3.45) - 0.42)), np.maximum(np.abs(x - 2.35) - 0.55, np.minimum(np.abs(y - 1.55), np.abs(y - 3.45)) - 0.03)), np.abs(z - 2.93) - 0.05)
        shelf = box(sym(Q), (2.35, 0.86, 3.12), (0.72, 0.15, 0.17), 0.04)
        porch = least(cap(sym(Q), (1.15, -0.1, 4.45), (1.15, 2.35, 4.45), 0.11), cap(Q, (-1.2, 2.3, 4.45), (1.2, 2.3, 4.45), 0.1), cap(sym(Q), (1.15, 1.75, 4.45), (0.6, 2.3, 4.45), 0.07), cap(sym(Q), (1.15, 2.3, 4.45), (1.15, 2.3, 2.8), 0.08))
        return least(beam, posts, studs_, gable, brace, frame, door, low, up, bars, shelf, porch)

    def stone(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        foot = smax(np.maximum(x - 4.27, z - 2.97), np.maximum(-0.6 - y, y - 0.5 - 0.05 * noise(Q, 1.6)), 0.08)
        foot = np.maximum(foot, -np.maximum(x - 0.66, np.maximum(y - 2.2, 2.6 - Q[:, 2])))
        step_ = least(box(Q, (0, -0.12, 3.75), (1.5, 0.2, 1.0), 0.06), box(Q, (0, -0.28, 4.75), (1.0, 0.18, 0.4), 0.06))
        w = np.interp(y, [-0.6, 2.4, 3.1, 7.0], [1.05, 1.0, 0.6, 0.52])
        c = smax(np.maximum(np.abs(Q[:, 2]) - w, np.abs(Q[:, 0] - 4.45) - np.minimum(w, 0.62)), np.maximum(-0.6 - y, y - 7.0), 0.1)
        cope = box(Q, (4.45, 7.0, 0), (0.72, 0.13, 0.68), 0.05)
        d = least(foot, step_, c, cope)
        row = np.floor(y / 0.42)
        along = np.where(np.abs(Q[:, 0]) > 4.0, Q[:, 2], Q[:, 0]) + row * 0.37
        d = groove(d, np.abs((y / 0.42) % 1.0 - 0.5) * 0.42, 0.035, 0.05)
        return groove(d, np.abs((along / 0.74) % 1.0 - 0.5) * 0.74, 0.035, 0.045) + 0.035 * noise(Q, 1.9)

    def glass(Q):
        P = sym(Q)
        return least(box(P, (2.35, 1.55, 2.88), (0.6, 0.48, 0.05), 0.01), box(P, (2.35, 3.45, 2.88), (0.48, 0.4, 0.05), 0.01), box(Q, (0, 1.62, 2.8), (0.24, 0.24, 0.06), 0.02))

    rng = np.random.default_rng(3)
    BOX = [(s * 2.35 + u, 1.1 + rng.uniform(-0.03, 0.06), 3.14 + rng.uniform(-0.1, 0.1)) for s in (-1, 1) for u in np.linspace(-0.6, 0.6, 8)]

    def green(Q):
        d = least(*[ball(Q, (x, y - 0.06, z), 0.13) for x, y, z in BOX])
        vine = chain(Q, [(-4.0, 0, 3.05), (-3.85, 1.2, 3.05), (-4.0, 2.4, 3.05), (-3.3, 2.85, 3.08)], [0.2, 0.26, 0.3, 0.2], 0.2)
        return np.minimum(d, vine) + 0.07 * noise(Q, 5.0)

    def blooms(Q):
        more = [(-3.72, 1.0, 3.3), (-3.98, 1.7, 3.32), (-3.75, 2.3, 3.36), (-3.4, 2.75, 3.3), (-4.1, 0.55, 3.24), (-3.95, 2.65, 3.34)]
        return least(*[ball(Q, (x, y + 0.08, z + 0.05), 0.075) for x, y, z in BOX], *[ball(Q, p, 0.09) for p in more])
    go("farmhouse", [["body", (0, 0, 0), [piece("plaster_cream", walls, 2600, 0.08, 0.3), piece("thatch_straw", thatch, 9000, 0.07, 0.25), piece("planks_wood", timber, 9000, 0.045, 0.16), piece("stone_block", stone, 5200, 0.07, 0.25), piece("glow_warm", glass, 260, 0.05, 0.12),
                                          piece("moss_green", green, 2200, 0.05, 0.15), piece("coral_pink", blooms, 1500, 0.03, 0.07), cy("bricks_red", (4.45, 7.05, 0), (4.45, 7.6, 0), 0.24, 0.2, 16), el("brass_gold", (0.42, 1.05, 2.86), (0.06, 0.06, 0.06), 10, 8)]]], ((0, 3.2, 0), 23.0, -30), 1.2)

if want("stone_wall"):
    # 3 long, a little over 1 high, laid dry
    span((-1.8, -0.5, -0.6), (1.8, 1.5, 0.6))
    rng = np.random.default_rng(12)
    STONES = []
    for r, (y, h) in enumerate([(-0.12, 0.2), (0.24, 0.17), (0.55, 0.15), (0.82, 0.13)]):
        x = -1.5 - (0.18 if r % 2 else 0.0)
        while x < 1.5:
            w = rng.uniform(0.17, 0.33)
            a = min(max(x, -1.5) + 0.0, 1.5)
            b = min(x + w * 2, 1.5)
            if b - a > 0.14:
                t = rng.uniform(-3, 3) * math.pi / 180
                STONES.append(((a + b) / 2, y, rng.uniform(-0.03, 0.03), (b - a) / 2 - 0.008, h - 0.012, 0.3 - r * 0.028 + rng.uniform(-0.03, 0.03), t))
            x += w * 2
    x = -1.42
    while x < 1.5:
        w = rng.uniform(0.07, 0.12)
        STONES.append((x, 1.05, rng.uniform(-0.02, 0.02), w, rng.uniform(0.15, 0.2), 0.23, rng.uniform(-10, 10) * math.pi / 180))
        x += w * 2 - 0.01

    def wall(Q):
        out = np.full(len(Q), 9.0)
        for x, y, z, a, b, c, t in STONES:
            ax = [V(math.cos(t), math.sin(t), 0), V(-math.sin(t), math.cos(t), 0), Z]
            out = np.minimum(out, box(Q, (x, y, z), (a, b, c), 0.075, ax))
        out = np.minimum(out, box(Q, (0, 0.36, 0), (1.44, 0.6, 0.17), 0.02))
        return out + 0.022 * noise(Q, 3.4) + 0.008 * noise(Q, 9.0)

    def moss(Q):
        d = wall(Q) - 0.022 - 0.03 * noise(Q + 5.0, 1.8)
        return np.maximum(d, -np.minimum(0.95 + 0.5 * noise(Q, 1.3), 9.0) * 0.0 + np.maximum(0.98 - Q[:, 1], 0.28 - noise(Q + 9.0, 1.5)))
    go("stone_wall", [["body", (0, 0, 0), [piece("stone_block", wall, 4200, 0.02, 0.07), piece("moss_green", moss, 500, 0.024, 0.05)]]], ((0, 0.5, 0), 5.0, -28), 0.5)

if want("scarecrow"):
    # 2.5 high, arms out to 1.3 each side
    span((-1.7, -0.4, -0.7), (1.7, 3.0, 0.8))

    def coat(Q):
        P = sym(Q)
        r = np.interp(Q[:, 1], [0.72, 0.9, 1.35, 1.75, 1.95], [0.5, 0.45, 0.33, 0.32, 0.14])
        body = np.maximum(np.hypot(Q[:, 0], Q[:, 2] * 1.35) - r - 0.03 * np.sin(np.arctan2(Q[:, 2], Q[:, 0]) * 7) * step(1.5, 0.7, Q[:, 1]), np.maximum(0.72 + 0.05 * np.sin(Q[:, 0] * 14) - Q[:, 1], Q[:, 1] - 1.98)) * 0.8
        arm = chain(P, [(0.2, 1.72, 0), (0.7, 1.7, 0), (1.12, 1.62, 0.02)], [0.19, 0.17, 0.21], 0.08)
        return smin(body, arm, 0.12) + 0.018 * noise(Q, 4.0)

    def straw(Q):
        P = sym(Q)
        hand = least(*[cap(P, (1.05, 1.62, 0.02), (1.42 + 0.05 * math.cos(k), 1.6 + 0.16 * math.sin(k * 1.9), 0.16 * math.cos(k * 1.9)), 0.045, 0.018) for k in range(7)])
        neck = least(*[cap(Q, (0.05 * math.cos(k), 1.95, 0.05 * math.sin(k)), (0.27 * math.cos(k), 1.86, 0.24 * math.sin(k)), 0.05, 0.02) for k in np.arange(0, 6.2, 0.62)])
        hem = least(*[cap(Q, (0.3 * math.cos(k), 0.82, 0.22 * math.sin(k)), (0.4 * math.cos(k), 0.5 + 0.05 * math.sin(k * 5), 0.3 * math.sin(k)), 0.05, 0.02) for k in np.arange(0, 6.2, 0.52)])
        y = Q[:, 1] - 2.52 - 0.1 * Q[:, 0]
        r = np.hypot(Q[:, 0], Q[:, 2])
        brim = np.maximum(np.abs(y + 0.09 * r * r - 0.02 * np.sin(np.arctan2(Q[:, 2], Q[:, 0]) * 3)) - 0.03, r - 0.6)
        crown = np.maximum(r - np.interp(y, [0, 0.3, 0.42], [0.3, 0.24, 0.06]), np.maximum(-y, y - 0.42))
        return least(hand, neck, hem, smin(brim, crown, 0.06)) + 0.012 * noise(Q, 9.0)

    def sack(Q):
        return smin(ell(Q, (0, 2.27, 0.02), (0.29, 0.32, 0.27)), ell(Q, (0, 2.0, 0), (0.14, 0.1, 0.13)), 0.1) + 0.014 * noise(Q, 5.0)

    def dark(Q):
        P = sym(Q)
        eyes = disc(P, (0.11, 2.33, 0.275), (0.3, 0.1, 1), 0.042, 0.03, 0.01)
        arc = [(0.15 * math.sin(a), 2.21 - 0.08 * math.cos(a), 0.272 - 0.05 * abs(math.sin(a))) for a in np.linspace(-1.35, 1.35, 9)]
        smile = chain(Q, arc, [0.012] * 9, 0.005)
        return least(eyes, smile)

    def nose(Q):
        return cap(Q, (0, 2.27, 0.25), (0.02, 2.25, 0.47), 0.045, 0.014) + 0.004 * np.sin(Q[:, 2] * 90)

    def cheeks(Q):
        return ell(sym(Q), (0.175, 2.215, 0.225), (0.055, 0.045, 0.03))
    go("scarecrow", [["body", (0, 0, 0), [piece("cloth_red", coat, 2600, 0.03, 0.09), piece("thatch_straw", straw, 3400, 0.018, 0.06), piece("canvas_sack", sack, 1200, 0.022, 0.08), piece("rubber_dark", dark, 1100, 0.008, 0.03), piece("skin_carrot", nose, 300, 0.01, 0.04), piece("coral_pink", cheeks, 200, 0.012, 0.03),
                                          cy("planks_wood", (0, -0.4, -0.02), (0, 2.1, 0), 0.07, 0.06, 10), cy("planks_wood", (-1.3, 1.62, 0), (1.3, 1.62, 0), 0.045, 0.045, 8), bx("paint_blue", (0.17, 1.12, 0.29), (0.2, 0.2, 0.05), 0.3, (0, 20, 8)), bx("brass_gold", (0, 1.62, 0.26), (0.05, 0.05, 0.03), 0.5),
                                          bx("brass_gold", (0, 1.42, 0.27), (0.05, 0.05, 0.03), 0.5), rg("paint_red", (0.24 * 0.1, 2.58, 0), (0.1, -1, 0), 0.29, 0.035)]]], ((0, 1.4, 0), 6.0, -24), 0.5)

if want("beehive"):
    # two straw hives on a bench, 1.7 high
    span((-1.2, -0.3, -0.7), (1.2, 2.0, 0.7))

    def skep(Q):
        out = np.full(len(Q), 9.0)
        for x, s in ((-0.5, 1.0), (0.5, 0.88)):
            P = (Q - V(x, 0.62, 0)) / s
            r, y = np.hypot(P[:, 0], P[:, 2]), P[:, 1]
            for k in range(11):
                h = 0.045 + k * 0.085
                out = np.minimum(out, (np.hypot(r - 0.4 * math.sqrt(max(0.02, 1 - (k / 11.2) ** 2.4)), y - h) - 0.055) * s)
            out = np.minimum(out, np.maximum(r - 0.4 * np.sqrt(np.clip(1 - np.clip(y / 0.95, 0, 1) ** 2.4, 0.0, 1)), np.maximum(-y, y - 0.95)) * s)
            out = np.minimum(out, ball(P, (0, 1.0, 0), 0.07) * s)
            out = np.maximum(out, -np.maximum(np.hypot(P[:, 0], P[:, 1] - 0.05) - 0.1, 0.2 - P[:, 2]) * s)
        return out + 0.006 * noise(Q, 12.0)

    def bench(Q):
        P = sym(Q)
        d = least(box(Q, (0, 0.56, 0), (1.05, 0.05, 0.5), 0.02), box(P, (0.85, 0.2, 0.32), (0.06, 0.42, 0.06), 0.02), box(P, (0.85, 0.2, -0.32), (0.06, 0.42, 0.06), 0.02), box(P, (0.85, 0.22, 0), (0.04, 0.05, 0.32), 0.01), box(Q, (0, 0.22, 0), (0.85, 0.04, 0.04), 0.01))
        return groove(d, np.abs((Q[:, 2] / 0.25) % 1.0 - 0.5) * 0.25, 0.012, 0.014)
    go("beehive", [["body", (0, 0, 0), [piece("thatch_straw", skep, 5200, 0.018, 0.06), piece("planks_wood", bench, 900, 0.02, 0.06), el("rubber_dark", (-0.5, 0.68, 0.3), (0.1, 0.09, 0.04), 12, 8), el("rubber_dark", (0.5, 0.67, 0.26), (0.09, 0.08, 0.04), 12, 8)]]], ((0, 0.8, 0), 4.6, -28), 0.4)

if want("supper_table"):
    # 5.6 long, 1.9 wide with its benches. What is on it is a part of its own, "laid": it comes out for the harvest supper
    span((-3.1, -0.3, -1.4), (3.1, 1.9, 1.4))

    def wood(Q):
        P = sym(Q)
        boards = groove(box(Q, (0, 0.86, 0), (2.75, 0.055, 0.62), 0.02), np.abs((Q[:, 2] / 0.31) % 1.0 - 0.5) * 0.31, 0.014, 0.02)
        legs = least(cap(P, (2.1, -0.2, 0.55), (2.1, 0.82, -0.3), 0.065), cap(P, (2.1, -0.2, -0.55), (2.1, 0.82, 0.3), 0.065), box(Q, (0, 0.34, 0), (2.1, 0.05, 0.05), 0.02))
        z = np.abs(Q[:, 2])
        R = np.stack([P[:, 0], Q[:, 1], z], axis=1)
        seat = least(box(R, (0, 0.46, 1.08), (2.55, 0.05, 0.19), 0.02), box(R, (2.0, 0.12, 1.08), (0.06, 0.34, 0.15), 0.02), box(R, (0, 0.2, 1.08), (2.0, 0.05, 0.04), 0.01))
        return least(boards, legs, seat)

    def cloth_(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        lie = np.maximum(np.abs(y - 0.93) - 0.022, np.maximum(x - 2.35, z - 0.66))
        fall = np.maximum(np.abs(z - 0.665 - 0.03 * np.sin(Q[:, 0] * 6.5) * step(0.93, 0.6, y)) - 0.022, np.maximum(np.maximum(y - 0.95, 0.56 + 0.05 * np.abs(np.sin(Q[:, 0] * 3.25)) - y), x - 2.35))
        return smin(lie, fall, 0.05)

    PIES = [(-1.6, 0.18), (0.25, -0.2), (1.75, 0.22)]

    def crust(Q):
        out = []
        for x, z in PIES:
            P = Q - V(x, 0.99, z)
            r, a = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 2], P[:, 0])
            out.append(smin(np.hypot(r - 0.23 - 0.012 * np.sin(a * 14), P[:, 1] - 0.06) - 0.035, ell(P, (0, 0.045, 0), (0.22, 0.075, 0.22)), 0.02))
        loaf = [smin(ell(Q, (x, 1.05, z), (l, 0.11, 0.13)), ell(Q, (x, 1.1, z), (l * 0.8, 0.09, 0.09)), 0.05) + 0.02 * np.exp(-(np.abs(((Q[:, 0] - x) / 0.14) % 1.0 - 0.5) * 0.14 / 0.016) ** 2) for x, z, l in [(-0.75, -0.12, 0.27), (-0.62, 0.22, 0.22), (1.05, 0.05, 0.28)]]
        return least(*out, *loaf)

    def tin(Q):
        d = least(*[np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - np.interp(Q[:, 1], [0.94, 1.06], [0.2, 0.26]), np.abs(Q[:, 1] - 1.0) - 0.055) for x, z in PIES])
        lamp = least(*[least(disc(Q, (x, 0.97, 0), Y, 0.13, 0.03, 0.01), disc(Q, (x, 1.36, 0), Y, 0.13, 0.035, 0.01), hoop(Q, (x, 1.47, 0), Z, 0.08, 0.014), *[cap(Q, (x + 0.11 * math.cos(k), 0.98, 0.11 * math.sin(k)), (x + 0.11 * math.cos(k), 1.35, 0.11 * math.sin(k)), 0.013) for k in np.arange(0, 6, math.pi / 2)]) for x in (-2.3, 2.35)])
        return least(d, lamp)

    PLATES = [(x, z) for x in (-2.0, -1.15, -0.2, 0.7, 1.45) for z in (-0.45, 0.47)]

    def china(Q):
        plates = least(*[smax(np.abs(Q[:, 1] - 0.965 - 0.9 * np.maximum(np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.1, 0) ** 2) - 0.012, np.hypot(Q[:, 0] - x, Q[:, 2] - z) - 0.155, 0.01) for x, z in PLATES])
        mugs = least(*[np.minimum(np.maximum(np.abs(np.hypot(Q[:, 0] - x - 0.24, Q[:, 2] - z * 0.85) - 0.052) - 0.012, np.abs(Q[:, 1] - 1.01) - 0.065), hoop(Q, (x + 0.31, 1.01, z * 0.85), Z, 0.035, 0.01)) for x, z in PLATES])
        P = Q - V(-0.12, 0.94, 0.12)
        r = np.hypot(P[:, 0], P[:, 2])
        jug = np.maximum(np.abs(r - np.interp(P[:, 1], [0, 0.12, 0.26, 0.34], [0.09, 0.13, 0.075, 0.1])) - 0.014, np.maximum(-P[:, 1], P[:, 1] - 0.34))
        return least(plates, mugs, jug, hoop(Q, (0.0, 1.12, 0.12), Z, 0.075, 0.016))

    def fruit(Q):
        rng = np.random.default_rng(4)
        heap = [(-1.98 + 0.0 * k + rng.uniform(-0.13, 0.13), 1.0 + (0.1 if k > 5 else 0.0), rng.uniform(-0.12, 0.12)) for k in range(9)]
        heap += [(2.0 + rng.uniform(-0.12, 0.12), 1.0 + (0.1 if k > 4 else 0.0), -0.15 + rng.uniform(-0.1, 0.1)) for k in range(7)]
        return least(*[ell(Q, p, (0.072, 0.066, 0.072)) for p in heap])

    def flame(Q):
        return least(*[ell(Q, (x, 1.14, 0), (0.06, 0.11, 0.06)) for x in (-2.3, 2.35)])
    go("supper_table", [["body", (0, 0, 0), [piece("planks_wood", wood, 1800, 0.03, 0.1)]], ["laid", (0, 0, 0), [piece("canvas_sail", cloth_, 2400, 0.028, 0.09), piece("bone_crust", crust, 4200, 0.013, 0.05), piece("brass_gold", tin, 3000, 0.012, 0.045), piece("paint_blue", china, 5200, 0.012, 0.045),
                                             piece("paint_red", fruit, 2000, 0.016, 0.05), piece("glow_warm", flame, 160, 0.02, 0.06)], "body"]], ((0, 0.7, 0), 9.0, -24), 0.4)

if want("apple_crates"):
    # three crates of apples, two of them stacked; 1.5 wide, 1.1 high
    span((-1.3, -0.2, -0.8), (1.3, 1.5, 0.8))
    CR = [((-0.35, 0.0, 0.0), 0.0), ((-0.3, 0.52, 0.02), 0.22), ((0.72, 0.0, 0.12), -0.35)]

    def local(Q, c, t):
        P = Q - V(*c)
        return np.stack([P[:, 0] * math.cos(t) - P[:, 2] * math.sin(t), P[:, 1], P[:, 0] * math.sin(t) + P[:, 2] * math.cos(t)], axis=1)

    def slats(Q):
        out = []
        for c, t in CR:
            P = np.abs(local(Q, c, t) * V(1, 1, 1))
            y = local(Q, c, t)[:, 1]
            side = np.minimum(np.maximum(np.abs(P[:, 0] - 0.45) - 0.022, P[:, 2] - 0.33), np.maximum(np.abs(P[:, 2] - 0.33) - 0.022, P[:, 0] - 0.46))
            side = np.maximum(side, np.maximum(np.maximum(0.02 - y, y - 0.5), 0.022 - np.abs(((y - 0.02) / 0.16) % 1.0 - 0.0) * 0.16))
            post = np.maximum(np.maximum(np.abs(P[:, 0] - 0.41) - 0.035, np.abs(P[:, 2] - 0.29) - 0.035), np.maximum(-y, y - 0.52))
            floor = np.maximum(np.maximum(P[:, 0] - 0.45, P[:, 2] - 0.33), np.abs(y - 0.04) - 0.025)
            out += [side, post, floor]
        return least(*out)

    def apples(Q):
        rng = np.random.default_rng(8)
        out = []
        for i, (c, t) in enumerate(CR):
            P = local(Q, c, t)
            if i:
                out += [ell(P, (x + rng.uniform(-0.02, 0.02), 0.44 + rng.uniform(-0.02, 0.05), z + rng.uniform(-0.02, 0.02)), (0.078, 0.072, 0.078)) for x in np.linspace(-0.33, 0.33, 5) for z in np.linspace(-0.21, 0.21, 3)]
                out += [ell(P, (x + rng.uniform(-0.03, 0.03), 0.56, z), (0.078, 0.072, 0.078)) for x in (-0.2, 0.0, 0.2) for z in (-0.1, 0.1)]
        out += [ell(Q, p, (0.078, 0.072, 0.078)) for p in [(0.2, 0.07, 0.55), (1.2, 0.07, 0.6), (0.05, 0.07, 0.62)]]
        return least(*out)

    def back(Q):
        return least(*[np.maximum(np.maximum(np.abs(local(Q, c, t)[:, 0]) - 0.42, np.abs(local(Q, c, t)[:, 2]) - 0.3), np.abs(local(Q, c, t)[:, 1] - 0.22) - 0.2) for c, t in CR])
    go("apple_crates", [["body", (0, 0, 0), [piece("planks_wood", slats, 3000, 0.018, 0.05), piece("paint_red", apples, 5200, 0.016, 0.05), piece("rubber_dark", back, 200, 0.03, 0.08)]]], ((0.1, 0.5, 0), 4.0, -28), 0.3)

if want("picking_ladder"):
    # a three-legged ladder, 3.6 high; the rungs face +Z
    span((-0.9, -0.3, -1.6), (0.9, 4.0, 1.0))

    def lad(Q):
        P = sym(Q)
        rail = cap(P, (0.58, -0.1, 0.62), (0.13, 3.5, -0.1), 0.055, 0.045)
        rungs = least(*[cap(P, (0, y, 0.62 - 0.2 * (y + 0.1)), (0.58 - 0.125 * (y + 0.1), y, 0.62 - 0.2 * (y + 0.1)), 0.04) for y in np.arange(0.35, 3.4, 0.42)])
        prop = cap(Q, (0, 3.35, -0.1), (0, -0.1, -1.25), 0.05)
        return least(rail, rungs, prop, box(Q, (0, 3.45, -0.08), (0.22, 0.05, 0.12), 0.02))

    def pail(Q):
        P = Q - V(0.4, 1.55, 0.42)
        r = np.hypot(P[:, 0], P[:, 2])
        return least(np.maximum(np.abs(r - np.interp(P[:, 1], [0, 0.3], [0.12, 0.16])) - 0.014, np.abs(P[:, 1] - 0.15) - 0.15), np.maximum(r - 0.12, np.abs(P[:, 1] - 0.02) - 0.02), np.maximum(hoop(Q, (0.4, 1.83, 0.42), X, 0.15, 0.012), 1.83 - Q[:, 1]))

    def apples_(Q):
        return least(*[ell(Q, (0.4 + 0.07 * math.cos(k), 1.82 + 0.02 * math.sin(k * 3), 0.42 + 0.07 * math.sin(k)), (0.065, 0.06, 0.065)) for k in np.arange(0, 6, 1.25)])
    go("picking_ladder", [["body", (0, 0, 0), [piece("planks_wood", lad, 1500, 0.02, 0.07), piece("iron_cast", pail, 700, 0.012, 0.04), piece("paint_red", apples_, 420, 0.014, 0.04)]]], ((0, 1.8, 0), 7.5, -28), 0.4)
