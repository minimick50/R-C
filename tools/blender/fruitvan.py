"""Bo's fruit van and what falls out of it (assets/models/dress/fruit_van.glb, melon_crate.glb, melon.glb, melon_split.glb).
Fronts face +Z, feet at y = 0 (Godot axes).  The cab is open, so that whoever drives it can be seen: the seat is at (0, 0.95, 0.75).

Run:  python fruitvan.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(paint_coral=((0.90, 0.38, 0.24), 0.4, 0.1), paint_cream=((0.95, 0.88, 0.72), 0.45, 0.05), rubber_dark=((0.09, 0.09, 0.1), 0.75, 0), metal_frame=((0.55, 0.57, 0.6), 0.35, 0.85), brass_trim=((0.84, 0.63, 0.3), 0.3, 0.9),
      leather_seat=((0.45, 0.24, 0.13), 0.55, 0), glow_lamp=((1.0, 0.92, 0.7), 0.2, 0, 3.0), glow_cool=((0.45, 0.9, 1.0), 0.2, 0, 2.4), planks_wood=((0.6, 0.42, 0.24), 0.85, 0), cloth_coral=((0.88, 0.36, 0.24), 0.9, 0),
      cloth_cream=((0.95, 0.9, 0.78), 0.9, 0), skin_rind=((0.40, 0.66, 0.24), 0.5, 0), skin_stripe=((0.13, 0.36, 0.14), 0.5, 0), skin_flesh=((0.96, 0.33, 0.34), 0.55, 0), skin_seed=((0.12, 0.08, 0.07), 0.4, 0),
      skin_orange=((0.98, 0.58, 0.14), 0.55, 0), leaf_green=((0.3, 0.58, 0.2), 0.8, 0))


def want(n):
    return not ONLY or n in ONLY


def least(*d):
    return np.min(np.stack(d), axis=0)


def go(name, parts, view, distance=0.8):
    t = Thing(name)
    for n, piv, ps in parts:
        d = G(*piv)
        t.part(n, piv, [([p - d for p in v], f, m) for v, f, m in ps], None)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def melon(Q, c, r, wedge=None):
    """The whole fruit, or with a wedge gone: wedge is (from, to) round its long axis, which is Z."""
    P = Q - V(*c)
    d = ell(P, (0, 0, 0), r)
    a = np.arctan2(P[:, 0], P[:, 1])
    d = d + 0.018 * min(r) * np.cos(a * 10)
    return P, a, d


def stripes(Q, c, r, n=9):
    P, a, d = melon(Q, c, r)
    k = math.tau / n
    off = np.abs(((a + 0.16 * np.sin(P[:, 2] / r[2] * 7.0) + 0.07 * noise(P * 3.0 / max(r), 1.0)) / k) % 1.0 - 0.5) * k * np.hypot(P[:, 0], P[:, 1])
    fade = np.sqrt(np.clip(1 - (P[:, 2] / r[2]) ** 2, 0, 1))
    return np.maximum(np.abs(d) - 0.022 * max(r), off - 0.13 * min(r) * fade)


if want("fruit_van"):
    span((-2.4, -0.1, -3.4), (2.4, 4.9, 3.1))

    def slab(Q, c, h, p=5.0):
        q = np.abs((Q - V(*c)) / V(*h))
        return ((q ** p).sum(axis=1) ** (1 / p) - 1) * min(h)

    def hull(Q):
        # Lower at the nose, with a hollow for the cab
        d = slab(Q, (0, 0.92, 0.0), (1.16, 0.5, 2.5))
        d = np.maximum(d, (Q[:, 1] - 1.46 + 0.32 * np.clip(Q[:, 2] - 1.6, 0, 1)) * 0.9)
        cab = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.92, np.abs(Q[:, 2] - 0.92) - 0.72), 0.72 - Q[:, 1])
        door = np.maximum(np.maximum(np.abs(Q[:, 2] - 0.85) - 0.42, 0.78 - Q[:, 1]), 0.6 - np.abs(Q[:, 0]))
        d = smax(d, -cab, 0.04)
        d = smax(d, -door, 0.06)
        return groove(d, np.abs(Q[:, 1] - 0.74), 0.03, 0.03)

    def store(Q):
        d = slab(Q, (0, 2.02, -1.2), (1.13, 0.82, 1.32), 7.0)
        hatch = np.maximum(np.maximum(np.abs(Q[:, 2] + 1.25) - 0.92, np.abs(Q[:, 1] - 2.05) - 0.5), 0.45 - np.abs(Q[:, 0]))
        return smax(d, -hatch, 0.03)

    def canopy(Q):
        roof = slab(Q, (0, 2.72, 0.78), (1.1, 0.075, 1.0), 4.0)
        posts = cap(sym(Q), (0.98, 1.4, 1.62), (0.95, 2.7, 1.55), 0.05)
        return np.minimum(roof, posts)

    def trim(Q):
        P = sym(Q)
        band = np.maximum(np.abs(slab(Q, (0, 0.92, 0.0), (1.16, 0.5, 2.5))) - 0.03, np.abs(Q[:, 1] - 1.08) - 0.05)
        band = np.maximum(band, 0.5 - np.abs(Q[:, 2] - 0.85))
        rim = np.maximum(np.abs(slab(Q, (0, 2.02, -1.2), (1.13, 0.82, 1.32), 7.0)) - 0.03, np.abs(Q[:, 1] - 2.74) - 0.05)
        return least(band, rim)

    def steel(Q):
        P = sym(Q)
        bump = least(cap(P, (0, 0.62, 2.62), (0.95, 0.62, 2.42), 0.09), cap(P, (0, 0.62, -2.62), (0.95, 0.62, -2.5), 0.08))
        lamps = least(hoop(P, (0.7, 1.0, 2.46), Z, 0.21, 0.045), *[cap(P, (0, y, 2.5 - 0.02 * k), (0.42 - 0.05 * k, y, 2.48 - 0.02 * k), 0.022) for k, y in enumerate((0.84, 0.92, 1.0, 1.08))])
        pods = least(*[disc(P, (0.86, 0.3, z), Y, 0.4, 0.1, 0.05) for z in (1.55, -1.6)])
        screen = least(cap(P, (0, 1.42, 1.78), (0.95, 1.42, 1.68), 0.035), cap(P, (0, 2.05, 1.7), (0.96, 2.05, 1.6), 0.03))
        props_ = least(*[cap(P, (1.1, 1.62, z), (1.92, 2.28, z), 0.025) for z in (-2.05, -0.45)])
        wheel = least(hoop(Q, (0, 1.42, 1.3), (0, 0.75, -0.66), 0.21, 0.025), cap(Q, (0, 1.42, 1.3), (0, 1.2, 1.52), 0.03), cap(Q, (-0.2, 1.42, 1.3), (0.2, 1.42, 1.3), 0.018))
        return least(bump, lamps, pods, screen, props_, wheel)

    def dark(Q):
        P = sym(Q)
        skirt = np.maximum(np.abs(slab(Q, (0, 0.6, 0.0), (1.2, 0.6, 2.56))) - 0.05, np.abs(Q[:, 1] - 0.46) - 0.08)
        under = slab(Q, (0, 0.46, 0), (1.08, 0.13, 2.4), 6.0)
        dash = box(Q, (0, 1.22, 1.6), (0.9, 0.17, 0.14), 0.06)
        inside = box(Q, (0, 2.05, -1.2), (0.42, 0.62, 1.05), 0.03)
        return least(skirt, under, dash, inside, cap(Q, (-0.9, 0.5, -2.5), (-0.9, 1.3, -2.66), 0.07))

    def bench(Q):
        return least(box(Q, (0, 0.86, 0.72), (0.84, 0.12, 0.28), 0.08), box(Q, (0, 1.28, 0.36), (0.84, 0.36, 0.09), 0.07))

    def awn(cream):
        def f(Q):
            P = sym(Q)
            u = (P[:, 0] - 1.08) / 0.92
            y = 2.62 - 0.32 * u - 0.05 * np.sin(np.clip(u, 0, 1) * math.pi)
            z = Q[:, 2] + 1.25
            lip = 0.1 * np.abs(np.cos(z / 0.26 * math.pi / 2)) * (u > 0.97)
            d = np.maximum(np.maximum(np.abs(P[:, 1] - y) * 0.94 - 0.028, np.maximum(1.08 - P[:, 0], P[:, 0] - 2.0)), np.abs(z) - 1.04)
            hem = np.maximum(np.maximum(np.abs(P[:, 0] - 1.99) - 0.025, np.abs(z) - 1.04), np.maximum(P[:, 1] - 2.31, 2.31 - 0.10 - 0.09 * np.abs(np.sin(z / 0.26 * math.pi / 1.0)) - P[:, 1]))
            which = (np.floor((z + 1.04) / 0.26) % 2 == 0) == cream
            inside = np.abs(((z + 1.04) / 0.26) % 1.0 - 0.5) * 0.26 - 0.13
            return np.maximum(np.minimum(d, hem), np.where(which, inside, 0.05))
        return f

    def shelves(Q):
        P = sym(Q)
        s = least(*[box(P, (0.75, y, -1.25), (0.38, 0.03, 0.9), 0.01) for y in (1.58, 2.06)])
        lips = least(*[box(P, (1.1, y + 0.07, -1.25), (0.025, 0.07, 0.9), 0.01) for y in (1.58, 2.06)])
        tail = box(Q, (0, 0.98, -3.0), (0.95, 0.04, 0.42), 0.02)
        return least(s, lips, tail)

    def fruit(seed, cs):
        def f(Q):
            P = sym(Q)
            return least(*[ball(P, c, r) for c, r in cs])
        return f
    rng = np.random.default_rng(4)
    greens, oranges = [], []
    for row, y in enumerate((1.61, 2.09)):
        for i in range(7):
            z = -2.02 + i * 0.26
            r = 0.115 + 0.02 * rng.random()
            (greens if (i // 2 + row) % 2 == 0 else oranges).append(((0.98, y + r, z), r))
            (oranges if (i // 2 + row) % 2 == 0 else greens).append(((0.76, y + r + 0.05, z + 0.12), r))
    MC, MR = (0, 3.62, -1.15), (0.92, 0.84, 1.2)
    SLICE = 2.3

    def cut(Q, wide=0.0):
        """A slice has gone from it, on the driver's side towards the front."""
        P = Q - V(*MC)
        a = np.arctan2(P[:, 2], P[:, 0]) - SLICE
        a = np.arctan2(np.sin(a), np.cos(a))
        return np.maximum((np.abs(a) - 0.42) * np.hypot(P[:, 0], P[:, 2]) + wide, -0.12 - P[:, 1])

    def rind(Q):
        _, _, d = melon(Q, MC, MR)
        return np.maximum(np.maximum(d, -(ell(Q, MC, tuple(q - 0.09 for q in MR)))), -cut(Q))

    def flesh(Q):
        return np.maximum(ell(Q, MC, tuple(q - 0.07 for q in MR)), -cut(Q, 0.005))

    def pips(Q):
        P = Q - V(*MC)
        out = np.full(len(Q), 9.0)
        for s in (-1, 1):
            a = SLICE + s * 0.42
            for u, y in ((0.35, 0.2), (0.52, 0.42), (0.62, 0.12), (0.45, 0.02), (0.7, 0.3), (0.28, 0.45), (0.8, 0.05)):
                out = np.minimum(out, ell(P, (math.cos(a) * u * 0.95, y, math.sin(a) * u * 1.15), (0.032, 0.055, 0.032)))
        return out

    def vine(Q):
        x, y, z = MC
        stalk = chain(Q, [(0, y + 0.78, z), (0.02, y + 0.98, z - 0.05), (0.16, y + 1.08, z - 0.08)], [0.08, 0.06, 0.05], 0.03)
        curl = chain(Q, [(0.14 + 0.16 * math.sin(k * 1.1) * (1 - k / 14), y + 1.06 + 0.025 * k, z - 0.08 + 0.16 * math.cos(k * 1.1) * (1 - k / 14)) for k in range(12)], [0.024] * 12, 0.01)
        cradle = least(*[hoop(Q, (0, y - 0.62, z + e), Y, 0.5, 0.05) for e in (0,)])
        return least(stalk, curl, cradle)

    def leaves(Q):
        x, y, z = MC
        out = np.full(len(Q), 9.0)
        for a in (0.4, 2.4, 4.6):
            P = Q - V(x, y + 0.86, z)
            u = P[:, 0] * math.sin(a) + P[:, 2] * math.cos(a)
            v = P[:, 0] * math.cos(a) - P[:, 2] * math.sin(a)
            top = 0.10 * np.sin(np.clip(u / 0.62, 0, 1) * math.pi) - 0.10 * np.clip(u, 0, 1) - 0.25 * np.abs(v)
            wide = 0.24 * np.sin(np.clip(u / 0.62, 0, 1) * math.pi) ** 0.8 * (1 + 0.18 * np.cos(u * 40))
            out = np.minimum(out, np.maximum(np.maximum(np.abs(P[:, 1] - top) - 0.022, np.abs(v) - wide), np.abs(u - 0.31) - 0.32) * 0.8)
        return out
    C, L = 0.034, 0.1
    go("fruit_van", [["body", (0, 0, 0), [
        piece("paint_coral", lambda Q: np.minimum(hull(Q), canopy(Q)), 12000, C, L), piece("paint_cream", store, 5200, C, L), piece("brass_trim", trim, 2600, 0.026, 0.08), piece("metal_frame", steel, 9000, 0.02, 0.07),
        piece("rubber_dark", dark, 3600, C, L), piece("leather_seat", bench, 1400, 0.03, 0.09), piece("cloth_cream", awn(True), 2600, 0.022, 0.07), piece("cloth_coral", awn(False), 2600, 0.022, 0.07),
        piece("planks_wood", shelves, 1600, 0.024, 0.08), piece("skin_rind", fruit(0, greens), 3600, 0.026, 0.08), piece("skin_orange", fruit(1, oranges), 3600, 0.026, 0.08),
        piece("skin_rind", rind, 5200, 0.032, 0.1), piece("skin_stripe", lambda Q: np.maximum(stripes(Q, MC, MR), -cut(Q)), 5200, 0.024, 0.08), piece("skin_flesh", flesh, 3600, 0.032, 0.1), piece("skin_seed", pips, 1200, 0.015, 0.05),
        piece("planks_wood", vine, 1800, 0.02, 0.07), piece("leaf_green", leaves, 1600, 0.022, 0.07)]
        + [el("glow_lamp", (0.7 * s, 1.0, 2.45), (0.18, 0.18, 0.12), 20, 12) for s in (1, -1)] + [cy("glow_cool", (0.86 * s, 0.17, z), (0.86 * s, 0.21, z), 0.3, 0.3, 24) for s in (1, -1) for z in (1.55, -1.6)]
    ]], ((0, 2.0, 0), 10.5, -38))

MELON = (0.3, 0.27, 0.36)
if want("melon"):
    span((-0.5, -0.1, -0.6), (0.5, 0.8, 0.6))
    c = (0, 0.27, 0)
    go("melon", [["body", (0, 0, 0), [piece("skin_rind", lambda Q: melon(Q, c, MELON)[2], 900, 0.016, 0.05), piece("skin_stripe", lambda Q: stripes(Q, c, MELON), 1500, 0.01, 0.035),
                                      piece("planks_wood", lambda Q: chain(Q, [(0, 0.27, 0.34), (0.02, 0.3, 0.43), (0.06, 0.36, 0.45)], [0.03, 0.02, 0.018], 0.01), 160, 0.01, 0.035)]]], ((0, 0.25, 0), 1.7, -38))

if want("melon_split"):
    span((-0.8, -0.1, -0.8), (0.8, 0.8, 0.8))

    def halves(f):
        """Two halves lying open, and a piece thrown clear."""
        def g_(Q):
            out = []
            for at, turn, lean in ((-0.3, 0.3, 0.5), (0.34, -0.5, -0.65)):
                P = Q - V(at, 0.2, 0.05 * at)
                c_, s_ = math.cos(turn), math.sin(turn)
                P = np.stack([c_ * P[:, 0] + s_ * P[:, 2], P[:, 1], -s_ * P[:, 0] + c_ * P[:, 2]], axis=1)
                c_, s_ = math.cos(lean), math.sin(lean)
                P = np.stack([c_ * P[:, 0] + s_ * P[:, 1], -s_ * P[:, 0] + c_ * P[:, 1], P[:, 2]], axis=1)
                out.append(f(P))
            return np.maximum(least(*out), -0.02 - Q[:, 1])
        return g_
    half = lambda r: lambda P: np.maximum(ell(P, (0, 0.05, 0), r), P[:, 1] - 0.05 - 0.02 * np.sin(np.arctan2(P[:, 0], P[:, 2]) * 11))
    small = tuple(q - 0.035 for q in MELON)
    seeds = lambda P: np.maximum(least(*[ell(P, (0.17 * math.cos(k), 0.055, 0.2 * math.sin(k)), (0.012, 0.012, 0.02)) for k in np.arange(0, 6.2, 0.62)]), P[:, 1] - 0.08)
    go("melon_split", [["body", (0, 0, 0), [piece("skin_rind", halves(lambda P: np.maximum(half(MELON)(P), -ell(P, (0, 0.05, 0), small))), 1500, 0.012, 0.04),
                                            piece("skin_flesh", halves(lambda P: half(tuple(q - 0.03 for q in MELON))(P)), 1300, 0.014, 0.045), piece("skin_seed", halves(seeds), 500, 0.007, 0.025)]]], ((0, 0.15, 0), 2.2, -38))

if want("melon_crate"):
    span((-0.8, -0.1, -0.7), (0.8, 1.1, 0.7))

    def slats(Q):
        P = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        d = least(*[box(P, (0, y, 0.44), (0.62, 0.075, 0.02), 0.008) for y in (0.12, 0.32, 0.52)], *[box(P, (0.6, y, 0), (0.02, 0.075, 0.44), 0.008) for y in (0.12, 0.32, 0.52)])
        return least(d, box(P, (0.55, 0.32, 0.39), (0.045, 0.31, 0.045), 0.01), box(P, (0, 0.04, 0), (0.6, 0.025, 0.42), 0.008)) + 0.004 * noise(Q, 9.0)
    AT = [((-0.32, 0.36, -0.16), (0.24, 0.22, 0.24)), ((0.12, 0.38, -0.18), (0.22, 0.22, 0.22)), ((0.4, 0.36, 0.05), (0.18, 0.2, 0.24)), ((-0.1, 0.4, 0.18), (0.25, 0.22, 0.21)), ((0.18, 0.66, 0.0), (0.24, 0.21, 0.24)), ((-0.24, 0.63, 0.0), (0.2, 0.2, 0.24))]
    go("melon_crate", [["body", (0, 0, 0), [piece("planks_wood", slats, 2400, 0.014, 0.05), piece("skin_rind", lambda Q: least(*[melon(Q, c, r)[2] for c, r in AT]), 2600, 0.018, 0.06),
                                            piece("skin_stripe", lambda Q: least(*[stripes(Q, c, r) for c, r in AT]), 3600, 0.011, 0.035)]]], ((0, 0.4, 0), 2.6, -38))
