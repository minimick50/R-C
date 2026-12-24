"""The machines that quests are about (assets/models/devices/*.glb): valves, vents, beacons, anchors, wells, barrier nodes, lien
towers, chime locks, storm masts and the Squall Queen.  Anything that lights up, turns or freezes is a part of its own, which
the scripts find by name.  Fronts face +Z, feet at y = 0 (Godot axes).

Run:  python devices.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(iron_cast=((0.24, 0.25, 0.28), 0.5, 0.7), rust_pipe=((0.5, 0.3, 0.2), 0.6, 0.4), paint_red=((0.82, 0.26, 0.18), 0.45, 0.2), glow_lamp=((1.0, 0.3, 0.2), 0.3, 0, 3.0), rock_basalt=((0.17, 0.14, 0.15), 0.95, 0), glow_hot=((1.0, 0.45, 0.1), 0.3, 0, 3.5),
      coral_white=((0.94, 0.91, 0.86), 0.6, 0), brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), glow_prism=((0.75, 0.65, 0.95), 0.2, 0, 1.0), stone_block=((0.36, 0.33, 0.37), 0.85, 0), glow_rune=((0.6, 0.45, 1.0), 0.3, 0, 1.0), paint_krell=((0.95, 0.71, 0.15), 0.42, 0.2),
      rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), glow_crystal=((0.55, 0.7, 0.95), 0.2, 0, 1.0), canvas_sail=((0.78, 0.73, 0.63), 0.9, 0), cloth_red=((0.6, 0.13, 0.15), 0.85, 0), wood_dark=((0.3, 0.17, 0.1), 0.75, 0), glow_warm=((1.0, 0.72, 0.4), 0.3, 0, 1.6))


def want(n):
    return not ONLY or n in ONLY


def least(*d):
    return np.min(np.stack(d), axis=0)


def polar(Q):
    return np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 0], Q[:, 2])


def fold(Q, n, off=0.0):
    """Turns every one of n sides to the front."""
    r, a = polar(Q)
    a = a - off
    k = np.round(a / (2 * math.pi / n)) * (2 * math.pi / n)
    return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)


def slab(Q, n, y0, y1, r0, r1, e=0.05):
    """An n-sided plinth from radius r0 at its foot to r1 at the top."""
    k = np.clip((Q[:, 1] - y0) / (y1 - y0), 0, 1)
    return smax(fold(Q, n)[:, 2] - (r0 + (r1 - r0) * k), np.abs(Q[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2, e)


def gem(Q, c, r, up, down, n=6, twist=0.0):
    """A cut crystal: n flat sides that run to a point above and below."""
    P = Q - V(*c)
    t = fold(P, n, twist)
    k = np.where(P[:, 1] > 0, P[:, 1] / up, -P[:, 1] / down)
    side = t[:, 2] - r * np.clip((1 - k) / 0.42, 0, 1)
    return np.maximum(side, k - 1) * 0.75


def shift(ps, by):
    """Pieces are sculpted where they stand; parts want them about their own pivot."""
    d = G(*by)
    return [([p - d for p in v], f, m) for v, f, m in ps]


def go(name, parts, view, distance=0.5):
    """parts: [name, pivot, pieces, parent]"""
    t = Thing(name)
    for n, piv, ps, *up in parts:
        t.part(n, piv, shift(ps, piv), up[0] if up else None)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


if want("valve"):
    span((-2.0, -0.1, -2.6), (2.0, 3.6, 2.6))

    def iron(Q):
        m = np.abs(Q) * V(1, 0, 1) + Q * V(0, 1, 0)
        base = np.minimum(box(Q, (0, 0.17, 0), (1.32, 0.17, 1.02), 0.06), box(Q, (0, 0.40, 0), (0.86, 0.12, 0.72), 0.06))
        nuts = np.minimum(disc(m, (1.12, 0.38, 0.82), Y, 0.11, 0.07, 0.02), studs([(0.70, 0.54, 0.56)], 0.06)(m))
        fl = least(*[disc(Q, (0, y, 0), Y, 0.66, 0.10, 0.03) for y in (0.98, 2.30)], *[disc(m, (0, 0.62, z), Z, 0.54, 0.09, 0.03) for z in (1.25, 1.95)])
        a = fold(Q, 8)
        bolts = least(*[cap(a, (0, y - 0.16, 0.55), (0, y + 0.16, 0.55), 0.055) for y in (0.98, 2.30)])
        top = least(disc(Q, (0, 2.58, 0), Y, 0.44, 0.22, 0.10), cap(Q, (0, 2.6, 0), (0, 2.86, 0), 0.2, 0.15))
        hub = least(cap(Q, (0, 1.5, 0.2), (0, 1.5, 0.52), 0.24), box(Q, (0, 1.5, 0.38), (0.34, 0.34, 0.12), 0.05))
        dial = smax(disc(Q, (-0.62, 1.95, 0.42), Z, 0.30, 0.09, 0.03), -disc(Q, (-0.62, 1.95, 0.54), Z, 0.23, 0.08, 0.01), 0.02)
        neck = chain(Q, [(-0.62, 1.7, 0.36), (-0.60, 1.45, 0.28), (-0.35, 1.35, 0.15)], [0.055] * 3, 0.02)
        return least(base, nuts, fl, bolts, top, hub, dial, neck)

    def pipe(Q):
        up = cap(Q, (0, 0.5, 0), (0, 2.5, 0), 0.44)
        across = np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 0.62) - 0.36, np.abs(Q[:, 2]) - 2.05)
        side = chain(Q, [(0.42, 2.0, 0), (0.95, 2.0, -0.05), (1.02, 1.7, -0.1), (1.02, 0.4, -0.1)], [0.15] * 4, 0.05)
        belly = ell(Q, (0, 1.62, 0), (0.60, 0.44, 0.60))
        return smin(smin(up, belly, 0.1), np.minimum(across, side), 0.06)

    def wheel(Q):
        P = Q - V(0, 1.5, 0.66)
        rim = hoop(P, (0, 0, 0), Z, 0.62, 0.075)
        a = np.arctan2(P[:, 1], P[:, 0])
        k = np.round(a / (math.pi * 2 / 5)) * (math.pi * 2 / 5)
        r = np.hypot(P[:, 0], P[:, 1])
        spoke = np.maximum(np.hypot(r * np.sin(a - k), P[:, 2] + 0.05 * np.cos(r * 2.4)) - 0.055, r - 0.62)
        return least(rim, spoke, cap(P, (0, 0, -0.14), (0, 0, 0.08), 0.13))

    def ice(Q):
        d = smin(ell(Q, (0, 1.45, 0.1), (1.22, 1.62, 1.12)), smin(ell(Q, (0.85, 0.5, 0.65), (0.75, 0.62, 0.75)), ell(Q, (-0.9, 0.45, -0.3), (0.72, 0.58, 0.8)), 0.3), 0.35)
        d = d + 0.09 * noise(Q, 2.3) + 0.05 * noise(Q, 5.0)
        spikes = least(*[gem(Q, c, r, h, 0.4, 5, r) for c, r, h in (((0.45, 2.55, 0.3), 0.26, 0.95), ((-0.5, 2.3, 0.45), 0.2, 0.8), ((0.95, 1.35, 0.7), 0.2, 0.75), ((-1.05, 1.0, 0.4), 0.18, 0.7), ((0.1, 2.7, -0.4), 0.22, 0.7))])
        return np.maximum(np.minimum(d, spikes), 0.02 - Q[:, 1])
    go("valve", [["body", (0, 0, 0), [piece("iron_cast", iron, 4600, 0.026, 0.08), piece("rust_pipe", pipe, 1500, 0.04, 0.12), piece("coral_white", lambda Q: disc(Q, (-0.62, 1.95, 0.455), Z, 0.235, 0.012, 0.004), 120, 0.02, 0.06)]],
                 ["wheel", (0, 1.5, 0.66), [piece("paint_red", wheel, 1300, 0.024, 0.08)]], ["lamp", (0, 2.95, 0), [piece("glow_lamp", lambda Q: np.minimum(ball(Q, (0, 2.97, 0), 0.19), disc(Q, (0, 2.86, 0), Y, 0.18, 0.04, 0.02)), 260, 0.025, 0.06)]],
                 ["ice", (0, 0, 0), [piece("glow_crystal", ice, 1700, 0.05, 0.16)]]], ((0, 1.5, 0), 7.5, -30))

if want("vent"):
    span((-3.4, -0.4, -3.4), (3.4, 3.4, 3.4))

    def lay(Q):
        """Cracks that run down from the crater, wandering as they go."""
        r, a = polar(Q)
        wob = 0.35 * np.sin(Q[:, 1] * 3.1 + np.round(a / 1.2566) * 2.0) + 0.16 * noise(Q, 3.0)
        s = a + wob * 0.5
        k = np.round(s / 1.2566) * 1.2566
        return np.abs(r * np.sin(s - k)) - (0.10 + 0.05 * np.sin(Q[:, 1] * 5.0 + k * 3))

    def cone(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        prof = np.interp(y, [-0.3, 0.0, 0.6, 1.2, 1.8, 2.3, 2.5], [2.75, 2.6, 2.05, 1.60, 1.32, 1.16, 1.12])
        cols = 0.16 * np.abs(np.sin(a * 9 + 2.0 * np.floor((y + 0.4 * np.sin(a * 5)) / 0.62))) + 0.10 * noise(Q, 1.7) + 0.06 * noise(Q, 4.3)
        d = np.maximum(r - prof - cols + 0.1, y - 2.32 - 0.16 * np.sin(a * 5 + 1) - 0.1 * noise(Q, 2.2)) * 0.75
        return d

    def rock(Q):
        r, a = polar(Q)
        d = smax(cone(Q), -np.maximum(r - 0.86, 1.9 - Q[:, 1]), 0.08)
        d = smax(d, -np.maximum(lay(Q), np.abs(Q[:, 1] - 1.2) - 0.98), 0.05)
        lumps = least(*[ell(Q, (math.cos(b) * q, 0.05, math.sin(b) * q), (s, s * 0.7, s * 0.9)) for b, q, s in ((0.4, 2.7, 0.5), (1.9, 2.8, 0.38), (3.1, 2.65, 0.55), (4.4, 2.8, 0.42), (5.5, 2.75, 0.35))]) + 0.08 * noise(Q, 3.0)
        return np.minimum(d, lumps)

    def hot(Q):
        r, a = polar(Q)
        crack = np.maximum(np.maximum(np.abs(cone(Q) + 0.10) - 0.07, lay(Q) - 0.02), np.abs(Q[:, 1] - 1.2) - 1.0)
        return np.minimum(crack, np.maximum(r - 0.98, np.abs(Q[:, 1] - 2.10 - 0.04 * noise(Q, 4.0)) - 0.10))

    def crust(Q):
        r, a = polar(Q)
        cap_ = np.maximum(r - 1.05 - 0.12 * np.sin(a * 6), np.abs(Q[:, 1] - 2.36 - 0.14 * (1 - r)) - 0.17) + 0.07 * noise(Q, 3.3)
        return cap_

    def frost(Q):
        return least(*[gem(Q, c, w, h, 0.3, 6, w * 9) for c, w, h in (((0.1, 2.5, 0.0), 0.27, 1.0), ((0.5, 2.45, 0.25), 0.18, 0.65), ((-0.4, 2.45, 0.35), 0.2, 0.7), ((-0.25, 2.45, -0.45), 0.17, 0.55), ((0.45, 2.42, -0.4), 0.14, 0.5))])
    go("vent", [["body", (0, 0, 0), [piece("rock_basalt", rock, 4200, 0.055, 0.18)]], ["hot", (0, 0, 0), [piece("glow_hot", hot, 1500, 0.045, 0.15)]],
                ["crust", (0, 0, 0), [piece("stone_block", crust, 700, 0.05, 0.15)]], ["frost", (0, 0, 0), [piece("glow_crystal", frost, 500, 0.035, 0.12)], "crust"]], ((0, 1.2, 0), 9.0, -30))

if want("beacon"):
    span((-2.6, -0.1, -2.6), (2.6, 9.4, 2.6))

    def coral(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        tw = a + y * 0.42
        prof = np.interp(y, [0.0, 0.25, 0.9, 2.0, 3.6, 5.0, 5.7], [2.3, 2.15, 1.30, 0.86, 0.64, 0.58, 0.80])
        d = np.maximum(r - prof * (1 + 0.13 * np.cos(tw * 5)), np.maximum(y - 5.75, -y)) * 0.8
        buds = least(*[smax(ball(Q, (math.cos(b) * q, h, math.sin(b) * q), s), -ball(Q, (math.cos(b) * (q + s * 0.7), h + s * 0.6, math.sin(b) * (q + s * 0.7)), s * 0.72), 0.03) for b, q, h, s in ((0.3, 1.75, 0.5, 0.36), (1.3, 1.95, 0.35, 0.28), (2.4, 1.7, 0.55, 0.40), (3.6, 1.9, 0.4, 0.30), (4.6, 1.75, 0.5, 0.38), (5.6, 1.95, 0.35, 0.27), (0.9, 0.95, 1.9, 0.22), (3.0, 0.9, 2.5, 0.2), (5.1, 0.8, 3.2, 0.18))])
        t = fold(Q, 3, 0.5)
        arms = chain(t, [(0, 5.0, 0.45), (0, 5.7, 1.05), (0, 6.6, 1.28), (0, 7.5, 1.10), (0, 8.1, 0.72)], [0.24, 0.20, 0.16, 0.12, 0.05], 0.1)
        return smin(smin(d, buds, 0.12), arms, 0.12)

    def gold(Q):
        r, a = polar(Q)
        y = Q[:, 1]
        prof = np.interp(y, [0.0, 0.25, 0.9, 2.0, 3.6, 5.0, 5.7], [2.3, 2.15, 1.30, 0.86, 0.64, 0.58, 0.80])
        tw = (a + y * 0.42) * 5
        inlay = np.maximum(np.abs(r - prof * (1 + 0.13 * np.cos(tw))) - 0.055, np.maximum((np.cos(tw) + 0.86) * prof * 0.25, np.abs(y - 3.3) - 2.3))
        rings = least(*[smax(np.abs(r - q) - 0.13, np.abs(y - h) - 0.12, 0.04) for h, q in ((5.55, 0.86), (0.98, 1.34))])
        t = fold(Q, 3, 0.5)
        tips = np.minimum(ball(t, (0, 8.12, 0.70), 0.13), least(*[hoop(t, (0, h, z), Y, 0.17, 0.05) for h, z in ((6.6, 1.28), (7.5, 1.10))]))
        return least(inlay, rings, tips)
    go("beacon", [["body", (0, 0, 0), [piece("coral_white", coral, 5200, 0.055, 0.18), piece("brass_gold", gold, 3000, 0.04, 0.13)]],
                  ["crystal", (0, 6.75, 0), [piece("glow_prism", lambda Q: gem(Q, (0, 6.75, 0), 0.62, 1.25, 0.95, 6), 260, 0.035, 0.12)]],
                  ["shards", (0, 6.75, 0), [piece("glow_prism", lambda Q: gem(fold(Q, 3), (0, 6.6, 0.98), 0.13, 0.42, 0.30, 4), 300, 0.022, 0.08)]]], ((0, 4.2, 0), 15.0, -30), 0.8)

if want("anchor"):
    span((-3.6, -0.1, -3.6), (3.6, 5.2, 3.6))

    def stone(Q):
        d = np.minimum(slab(Q, 8, 0, 0.42, 3.05, 2.95, 0.05), slab(Q, 8, 0.4, 0.78, 2.62, 2.45, 0.05))
        r, a = polar(Q)
        d = smax(d, -np.maximum(np.abs(r - 1.62) - 0.12, 0.62 - Q[:, 1]), 0.03)
        d = smax(d, -np.maximum(r - 1.2, 0.5 - Q[:, 1]), 0.05)
        d = groove(d, fold(Q, 8, math.pi / 8)[:, 0], 0.03, 0.06)
        foot = box(fold(Q, 4, math.pi / 4), (0, 0.95, 2.22), (0.46, 0.36, 0.40), 0.08)
        return np.minimum(d, foot)

    def bronze(Q):
        t = fold(Q, 4, math.pi / 4)
        claw, _ = blade(t, [(0, 1.1, 2.2), (0, 2.2, 2.52), (0, 3.3, 2.30), (0, 4.2, 1.60), (0, 4.6, 1.05)], [0.34, 0.31, 0.26, 0.20, 0.06], [0.24, 0.20, 0.17, 0.12, 0.06], (0, 0.2, 1))
        for y in (1.7, 2.7, 3.6):
            claw = groove(claw, t[:, 1] - y, 0.04, 0.05)
        joint = np.minimum(disc(t, (0, 1.25, 2.22), X, 0.36, 0.30, 0.05), disc(t, (0, 1.25, 2.22), X, 0.17, 0.38, 0.04))
        r, a = polar(Q)
        ring = smax(np.abs(r - 2.02) - 0.13, np.abs(Q[:, 1] - 0.84) - 0.10, 0.04)
        seat = smax(np.abs(r - 1.12) - 0.14, np.abs(Q[:, 1] - 0.72) - 0.18, 0.05)
        return least(claw, joint, ring, seat)
    go("anchor", [["body", (0, 0, 0), [piece("stone_block", stone, 2200, 0.05, 0.16), piece("brass_gold", bronze, 3400, 0.04, 0.13), piece("glow_rune", lambda Q: np.maximum(np.abs(polar(Q)[0] - 1.62) - 0.08, np.abs(Q[:, 1] - 0.66) - 0.05), 300, 0.035, 0.1)]]], ((0, 2.0, 0), 11.0, -30))

if want("anchor_block"):
    span((-1.6, -1.6, -1.6), (1.6, 1.6, 1.6))

    def cube(Q):
        d = box(Q, (0, 0, 0), (0.92, 0.92, 0.92), 0.10)
        d = d + 0.025 * noise(Q, 4.0)
        return smax(d, -carve(Q, 0.055, 0.90), 0.015)

    def carve(Q, w, deep):
        """Lines cut into every face: a square within a square, and a spoke from each side."""
        s = np.sort(np.abs(Q), axis=1)
        a, b, c = s[:, 0], s[:, 1], s[:, 2]
        ring = np.abs(b - 0.52) - w
        spoke = np.maximum(a - w, 0.52 - b)
        return np.maximum(least(ring, spoke, b - 0.20), deep - 0.06 - c)
    go("anchor_block", [["block", (0, 0, 0), [piece("stone_block", cube, 2200, 0.028, 0.1)]], ["runes", (0, 0, 0), [piece("glow_rune", lambda Q: np.maximum(carve(Q, 0.05, 0.90), np.abs(np.max(np.abs(Q), axis=1) - 0.885) - 0.02), 1300, 0.02, 0.07)], "block"]], ((0, 0, 0), 4.6, -30))

if want("well"):
    span((-2.4, -0.1, -2.4), (2.4, 5.4, 2.4))

    def stone(Q):
        d = np.minimum(slab(Q, 8, 0, 0.32, 1.95, 1.85, 0.05), slab(Q, 8, 0.3, 0.62, 1.60, 1.48, 0.05))
        d = groove(d, fold(Q, 8, math.pi / 8)[:, 0], 0.03, 0.05)
        t = fold(Q, 4)
        horn = chain(t, [(0, 0.2, 1.62), (0, 0.9, 1.62), (0, 1.6, 1.30), (0, 2.1, 0.92)], [0.30, 0.24, 0.17, 0.06], 0.08)
        return np.minimum(d, horn)

    def brass(Q):
        r, a = polar(Q)
        ring = smax(np.abs(r - 1.05) - 0.10, np.abs(Q[:, 1] - 0.68) - 0.09, 0.03)
        t = fold(Q, 4)
        band = np.minimum(hoop(t, (0, 0.98, 1.60), Y, 0.25, 0.06), hoop(t, (0, 1.62, 1.29), Y, 0.18, 0.05))
        return np.minimum(ring, band)

    def small(Q):
        return least(*[gem(Q, (math.cos(b) * q, 0.75, math.sin(b) * q), w, h, 0.4, 6, b) for b, q, w, h in ((0.5, 0.62, 0.20, 1.15), (1.7, 0.68, 0.16, 0.85), (2.8, 0.60, 0.22, 1.35), (4.0, 0.70, 0.15, 0.75), (5.2, 0.62, 0.19, 1.05))])
    go("well", [["body", (0, 0, 0), [piece("stone_block", stone, 2400, 0.04, 0.13), piece("brass_gold", brass, 1100, 0.03, 0.09)]], ["crystal", (0, 0, 0), [piece("glow_crystal", lambda Q: gem(Q, (0, 2.35, 0), 0.46, 2.1, 1.8, 6), 220, 0.05, 0.15)]],
                ["shards", (0, 0, 0), [piece("glow_crystal", small, 500, 0.032, 0.1)]]], ((0, 2.0, 0), 9.0, -30))

if want("node"):
    span((-1.6, -0.1, -1.6), (1.6, 3.6, 1.6))

    def iron(Q):
        base = np.minimum(slab(Q, 8, 0, 0.26, 1.12, 1.06, 0.04), slab(Q, 8, 0.24, 0.46, 0.92, 0.84, 0.04))
        t = fold(Q, 4, math.pi / 4)
        prong = chain(t, [(0, 0.35, 0.86), (0, 1.3, 0.90), (0, 2.1, 0.94), (0, 2.6, 0.86), (0, 2.95, 0.62)], [0.13, 0.11, 0.10, 0.08, 0.05], 0.05)
        coil = least(*[hoop(Q, (0, y, 0), Y, 0.60 - 0.09 * (y - 0.6), 0.055) for y in (1.42, 1.56, 1.70)])
        cup = smax(disc(Q, (0, 2.02, 0), Y, 0.50, 0.10, 0.04), -ball(Q, (0, 2.42, 0), 0.47), 0.03)
        b = fold(Q, 8)
        return least(base, prong, coil, cup, cap(b, (0, 0.24, 0.96), (0, 0.33, 0.96), 0.06))

    def yellow(Q):
        r, a = polar(Q)
        d = smax(r - np.interp(Q[:, 1], [0.4, 1.3, 1.34, 1.80, 1.84, 2.0], [0.74, 0.64, 0.50, 0.46, 0.54, 0.52]), np.abs(Q[:, 1] - 1.2) - 0.8, 0.04)
        t = fold(Q, 4)
        d = smax(d, -box(t, (0, 0.88, 0.74), (0.20, 0.28, 0.12), 0.05), 0.02)
        return d

    def black(Q):
        t = fold(Q, 4)
        return box(t, (0, 0.88, 0.60), (0.19, 0.27, 0.06), 0.03) + 0.02 * np.sign(np.sin(Q[:, 1] * 55))
    go("node", [["body", (0, 0, 0), [piece("iron_cast", iron, 3000, 0.024, 0.08), piece("paint_krell", yellow, 1300, 0.028, 0.09), piece("rubber_dark", black, 400, 0.022, 0.07)]]], ((0, 1.6, 0), 6.6, -30))

if want("lien"):
    span((-2.0, -0.1, -2.0), (2.0, 8.4, 3.0))

    def iron(Q):
        base = np.minimum(slab(Q, 8, 0, 0.40, 1.66, 1.56, 0.05), slab(Q, 8, 0.38, 0.72, 1.32, 1.18, 0.05))
        mast = slab(Q, 8, 0.6, 6.4, 0.66, 0.46, 0.05)
        for y in (1.6, 3.0, 4.4, 5.6):
            mast = groove(mast, Q[:, 1] - y, 0.035, 0.05)
        t = fold(Q, 3, math.pi / 3)
        cable = chain(t, [(0, 0.6, 1.0), (0, 1.6, 0.72), (0, 4.2, 0.62), (0, 6.2, 0.60)], [0.10, 0.09, 0.08, 0.08], 0.05)
        neck = np.minimum(disc(Q, (0, 6.28, 0), Y, 0.78, 0.13, 0.05), disc(Q, (0, 6.02, 0), Y, 0.62, 0.12, 0.05))
        return least(base, mast, cable, neck)

    def yellow(Q):
        t = fold(Q, 3)
        fin, _ = blade(t, [(0, 0.6, 1.20), (0, 2.0, 0.98), (0, 3.4, 0.78), (0, 4.6, 0.62)], [0.42, 0.36, 0.26, 0.10], [0.15, 0.13, 0.11, 0.08], (0, 0, 1))
        r, a = polar(Q)
        ring = smax(np.abs(r - 0.92) - 0.13, np.abs(Q[:, 1] - 5.2) - 0.15, 0.05)
        spoke = np.maximum(np.maximum(np.abs(t[:, 0]) - 0.07, np.abs(Q[:, 1] - 5.2) - 0.07), np.abs(t[:, 2] - 0.66) - 0.28)
        return least(fin, ring, spoke)

    def head(Q):
        m = sym(Q)
        d = box(Q, (0, 7.0, 0), (0.86, 0.56, 0.86), 0.16)
        d = smax(d, (Q[:, 2] - 0.75) + 0.6 * (Q[:, 1] - 7.25), 0.05)
        d = groove(d, Q[:, 2] + 0.25, 0.03, 0.05)
        d = smax(d, -box(Q, (0, 7.15, 0.90), (0.54, 0.19, 0.20), 0.05), 0.02)
        guns = np.minimum(cap(m, (0.42, 6.80, 0.5), (0.42, 6.80, 2.15), 0.13, 0.11), smax(cap(m, (0.42, 6.80, 1.95), (0.42, 6.80, 2.35), 0.18), -cap(m, (0.42, 6.80, 2.1), (0.42, 6.80, 2.8), 0.09), 0.02))
        jack = np.minimum(least(*[hoop(m, (0.42, 6.80, z), Z, 0.145, 0.045) for z in (1.0, 1.15, 1.30, 1.45)]), disc(m, (0.90, 6.95, -0.1), X, 0.34, 0.12, 0.04))
        ant = np.minimum(cap(Q, (-0.5, 7.5, -0.5), (-0.5, 8.25, -0.5), 0.04, 0.02), disc(Q, (0.42, 7.62, -0.42), Y, 0.26, 0.10, 0.04))
        return least(d, guns, jack, ant)

    def cap_(Q):
        m = sym(Q)
        roof = smax(box(Q, (0, 7.50, -0.10), (0.92, 0.10, 0.80), 0.05), -np.maximum(np.abs(Q[:, 0]) - 0.3, 7.52 - Q[:, 1]), 0.02)
        cheek = box(m, (0.90, 7.0, 0.42), (0.07, 0.30, 0.26), 0.04)
        brow = box(Q, (0, 7.40, 0.72), (0.66, 0.07, 0.22), 0.04)
        return least(roof, cheek, brow)
    go("lien", [["body", (0, 0, 0), [piece("iron_cast", iron, 2600, 0.05, 0.16), piece("paint_krell", yellow, 1500, 0.036, 0.12)]], ["head", (0, 7.0, 0), [piece("iron_cast", head, 3000, 0.032, 0.11), piece("paint_krell", cap_, 700, 0.03, 0.1)]]], ((0, 4.0, 0), 15.0, -30), 0.8)

if want("chime"):
    span((-2.6, -0.1, -2.6), (2.6, 7.8, 2.6))

    def stone(Q):
        d = np.minimum(slab(Q, 8, 0, 0.30, 2.05, 1.95, 0.05), slab(Q, 8, 0.28, 0.60, 1.62, 1.50, 0.05))
        t = fold(Q, 4)
        w = 0.74 - 0.022 * (Q[:, 1] - 0.5)
        shaft = smax(t[:, 2] - w, np.abs(Q[:, 1] - 3.0) - 2.6, 0.08)
        shaft = smax(shaft, -box(t, (0, 3.0, 0.74), (0.25, 1.12, 0.10), 0.05), 0.03)
        shaft = np.minimum(shaft, smax(t[:, 2] - (0.98 - 0.35 * np.clip((Q[:, 1] - 0.6) / 0.7, 0, 1)), np.abs(Q[:, 1] - 0.95) - 0.4, 0.05))
        roof = np.maximum(t[:, 2] - np.interp(Q[:, 1], [5.5, 5.75, 6.1, 6.9], [0.95, 0.90, 0.52, 0.05]), np.maximum(5.5 - Q[:, 1], Q[:, 1] - 6.9)) * 0.75
        return least(d, shaft, roof)

    def brass(Q):
        t = fold(Q, 4)
        e = fold(Q, 4, math.pi / 4)
        bands = least(*[smax(np.abs(t[:, 2] - (0.75 - 0.022 * (y - 0.5))) - 0.09, np.abs(Q[:, 1] - y) - 0.13, 0.03) for y in (1.55, 4.45)])
        frame = smax(box(t, (0, 3.0, 0.71), (0.35, 1.22, 0.09), 0.05), -box(t, (0, 3.0, 0.75), (0.24, 1.11, 0.4), 0.04), 0.02)
        horn = chain(e, [(0, 5.6, 1.22), (0, 5.85, 1.42), (0, 6.2, 1.45)], [0.09, 0.07, 0.03], 0.03)
        fin = np.minimum(np.minimum(ball(Q, (0, 6.98, 0), 0.15), cap(Q, (0, 6.9, 0), (0, 7.55, 0), 0.05, 0.015)), hoop(Q, (0, 6.98, 0), Y, 0.26, 0.035))
        return least(bands, frame, horn, fin)
    go("chime", [["body", (0, 0, 0), [piece("stone_block", stone, 2400, 0.045, 0.15), piece("brass_gold", brass, 2600, 0.03, 0.1)]]], ((0, 3.4, 0), 13.5, -30), 0.8)

if want("chime_post"):
    # a crook that leans towards the tower; the chime hangs at (0, 3.2, 0.8)
    span((-0.6, -0.1, -0.6), (0.6, 4.4, 1.4))
    go("chime_post", [["body", (0, 0, 0), [piece("brass_gold", lambda Q: least(chain(Q, [(0, 0.1, 0), (0, 1.4, -0.10), (0, 2.7, -0.06), (0, 3.6, 0.10), (0, 3.95, 0.45), (0, 3.80, 0.80), (0, 3.45, 0.86)], [0.10, 0.075, 0.07, 0.065, 0.06, 0.055, 0.04], 0.05), disc(Q, (0, 0.09, 0), Y, 0.34, 0.09, 0.03),
                   ball(Q, (0, 0.28, 0), 0.15), hoop(Q, (0, 1.4, -0.10), Y, 0.10, 0.035), hoop(Q, (0, 2.7, -0.06), Y, 0.095, 0.035), ball(Q, (0, 3.42, 0.86), 0.09)), 1400, 0.02, 0.07)]]], ((0, 2.0, 0.3), 7.0, -50))

if want("storm"):
    span((-3.8, -0.1, -3.8), (3.8, 17.4, 3.8))

    def stone(Q):
        d = least(slab(Q, 8, 0, 0.45, 3.35, 3.22, 0.06), slab(Q, 8, 0.43, 0.85, 2.75, 2.60, 0.06), slab(Q, 8, 0.83, 1.25, 2.10, 1.85, 0.06))
        d = groove(d, fold(Q, 8, math.pi / 8)[:, 0], 0.04, 0.07)
        return np.minimum(d, box(fold(Q, 4, math.pi / 4), (0, 0.75, 2.55), (0.40, 0.50, 0.40), 0.08))

    def brass(Q):
        t = fold(Q, 6)
        r, a = polar(Q)
        y = Q[:, 1]
        R = np.interp(y, [1.2, 1.6, 2.4, 8.0, 15.9], [1.15, 0.90, 0.66, 0.48, 0.22])
        mast = np.maximum(r - R * (1 + 0.07 * np.cos(a * 6)), np.maximum(1.2 - y, y - 15.95)) * 0.85
        cage = []
        for k in range(4):
            h, q = 4.0 + k * 3.0, 1.42 - k * 0.15
            cage.append(np.maximum(np.hypot(t[:, 0], Q[:, 1] - h) - 0.065, t[:, 2] - q))
            cage.append(ball(t, (0, h, q), 0.13))
            cage.append(smax(np.abs(r - np.interp(np.float64(h), [1.2, 2.4, 8.0, 15.9], [1.1, 0.66, 0.48, 0.22]) - 0.06) - 0.12, np.abs(y - h) - 0.17, 0.04))
        e = fold(Q, 4, math.pi / 4)
        stay = cap(e, (0, 1.2, 2.55), (0, 6.2, 0.45), 0.075)
        crown = chain(fold(Q, 4), [(0, 15.6, 0.2), (0, 16.0, 0.62), (0, 16.6, 0.66), (0, 17.1, 0.42)], [0.09, 0.075, 0.055, 0.02], 0.04)
        return least(mast, stay, crown, *cage)
    go("storm", [["body", (0, 0, 0), [piece("stone_block", stone, 2000, 0.06, 0.2), piece("brass_gold", brass, 5600, 0.05, 0.16)]]], ((0, 8.4, 0), 27.0, -30), 1.2)

if want("airship"):
    # the bag is 36 long about (0, 6, 0), the hull hangs below it; the nose is at +Z
    span((-7.6, -4.6, -21.0), (7.6, 13.4, 19.6))

    def bag(Q):
        k = Q[:, 2] / 18.2
        r = np.hypot(Q[:, 0], (Q[:, 1] - 6.0) / 0.86)
        a = np.arctan2(Q[:, 0], Q[:, 1] - 6.0)
        R = 7.0 * np.sqrt(np.clip(1 - np.where(k > 0, k ** 2, np.abs(k) ** 2.4), 0, 1))
        return (r - R * (1 - 0.028 * np.abs(np.sin(a * 6)) ** 0.5), a)

    def canvas(Q):
        d, a = bag(Q)
        return np.maximum(d, np.abs(Q[:, 2]) - 18.25) * 0.62

    def red(Q):
        d, a = bag(Q)
        bands = least(*[np.maximum(np.abs(d - 0.02) - 0.10, np.abs(Q[:, 2] - z) - 0.34) for z in (-11.0, -5.5, 0.0, 5.5, 11.0)]) * 0.62
        nose = np.maximum(np.abs(d - 0.02) - 0.12, 15.8 - Q[:, 2]) * 0.62
        m = sym(Q)
        fin, _ = blade(Q, [(0, 9.6, -13.2), (0, 11.6, -15.4), (0, 12.9, -17.6)], [2.6, 2.1, 1.3], [0.20, 0.16, 0.10], (0, 0, 1))
        side, _ = blade(m, [(3.6, 4.7, -13.2), (5.6, 3.7, -15.4), (7.0, 3.0, -17.6)], [2.5, 2.0, 1.2], [0.20, 0.16, 0.10], (0, 0, 1))
        patch = least(*[np.maximum(np.abs(d - 0.01) - 0.07, np.maximum(np.abs((a - b) * 6.0) - w, np.abs(Q[:, 2] - z) - w * 0.8)) for b, z, w in ((1.2, 3.0, 1.0), (-0.9, 8.2, 0.8), (2.0, -8.0, 1.1), (-1.8, -2.6, 0.9))]) * 0.62
        return least(bands, nose, fin, side, patch)

    def hull(Q):
        z = Q[:, 2]
        w = np.interp(z, [-8.6, -7.6, -3.0, 3.0, 6.5, 8.6, 9.6], [1.5, 1.9, 2.15, 2.15, 1.75, 0.95, 0.12])
        low = np.interp(z, [-8.6, -5.0, 3.0, 7.0, 9.6], [-2.5, -3.2, -3.2, -2.8, -1.3])
        y = Q[:, 1]
        q = np.abs(Q[:, 0]) - w * np.clip((y - low) / 1.7, 0, 1) ** 0.5
        d = smax(np.maximum(q, low - y), np.maximum(y + 0.35, np.maximum(-8.6 - z, z - 9.6)), 0.12) * 0.75
        for h in (-1.15, -1.75, -2.35):
            d = groove(d, y - h, 0.03, 0.05)
        well_ = np.maximum(np.maximum(np.abs(Q[:, 0]) - w + 0.22, -0.95 - y), np.maximum(-8.2 - z, z - 8.0))
        d = smax(d, -well_, 0.05)
        cabin = smax(box(Q, (0, 0.25, -5.6), (1.55, 1.15, 2.1), 0.2), -box(sym(Q), (1.6, 0.5, -5.6), (0.3, 0.34, 1.5), 0.08), 0.03)
        win = np.stack([np.abs(Q[:, 0]), y, (z + 9.6) % 2.4 - 1.2], axis=1)
        d = smax(d, -np.maximum(box(win, (2.1, -1.52, 0), (0.35, 0.26, 0.42), 0.12), np.abs(z - 0.4) - 6.2), 0.03)
        return np.minimum(d, cabin)

    def iron(Q):
        m = sym(Q)
        z = Q[:, 2]
        w = np.interp(z, [-8.6, -7.6, -3.0, 3.0, 6.5, 8.6, 9.6], [1.5, 1.9, 2.15, 2.15, 1.75, 0.95, 0.12])
        rail = np.maximum(np.hypot(m[:, 0] - w + 0.06, Q[:, 1] - 0.35) - 0.07, np.maximum(-3.4 - z, z - 8.8))
        post = np.maximum(np.hypot(m[:, 0] - w + 0.06, (z + 0.6) % 1.2 - 0.6) - 0.05, np.maximum(np.abs(Q[:, 1] + 0.05) - 0.42, np.maximum(-3.4 - z, z - 8.8)))
        ropes = least(*[cap(m, (1.85, -0.2, zz), (3.4, 2.4, zz * 1.25), 0.075) for zz in (-6.5, -2.2, 2.2, 6.2)])
        pods = np.minimum(np.minimum(cap(m, (3.7, -1.0, -8.0), (3.7, -1.0, -6.4), 0.62, 0.52), hoop(m, (3.7, -1.0, -8.0), Z, 0.60, 0.10)), box(m, (2.7, -1.0, -7.2), (0.9, 0.12, 0.40), 0.06))
        gun = np.minimum(cap(Q, (0, 0.35, 7.4), (0, 0.55, 9.8), 0.20, 0.15), cap(Q, (0, -0.8, 7.4), (0, 0.4, 7.4), 0.16))
        keel = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.10, np.abs(Q[:, 1] - np.interp(z, [-8.6, -5.0, 3.0, 7.0, 9.6], [-2.5, -3.2, -3.2, -2.8, -1.3])) - 0.16), np.maximum(-8.4 - z, z - 9.4))
        return least(rail, post, ropes, pods, gun, keel)

    def lit(Q):
        win = np.stack([np.abs(Q[:, 0]), Q[:, 1], (Q[:, 2] + 9.6) % 2.4 - 1.2], axis=1)
        return np.minimum(np.maximum(box(win, (1.62, -1.52, 0), (0.12, 0.25, 0.41), 0.05), np.abs(Q[:, 2] - 0.4) - 6.2), box(sym(Q), (1.36, 0.5, -5.6), (0.06, 0.32, 1.46), 0.03))

    def prop(Q, s):
        P = Q - V(3.7 * s, -1.0, -8.45)
        a = np.arctan2(P[:, 1], P[:, 0])
        k = np.round(a / (2 * math.pi / 3)) * (2 * math.pi / 3)
        r = np.hypot(P[:, 0], P[:, 1])
        u = r * np.sin(a - k)
        bl = np.maximum(np.abs(u) - 0.10 - 0.16 * np.sin(np.clip(r / 1.9, 0, 1) * math.pi), np.maximum(np.abs(P[:, 2] - u * 0.45) - 0.05, r - 1.9))
        return np.minimum(bl * 0.8, cap(P, (0, 0, -0.18), (0, 0, 0.3), 0.20))
    go("airship", [["body", (0, 0, 0), [piece("canvas_sail", canvas, 3800, 0.18, 0.7), piece("cloth_red", red, 3600, 0.12, 0.45), piece("wood_dark", hull, 4200, 0.075, 0.28), piece("iron_cast", iron, 3600, 0.06, 0.2), piece("glow_warm", lit, 700, 0.06, 0.2)]],
                   ["prop_l", (-3.7, -1.0, -8.45), [piece("wood_dark", lambda Q: prop(Q, -1), 700, 0.045, 0.15)]], ["prop_r", (3.7, -1.0, -8.45), [piece("wood_dark", lambda Q: prop(Q, 1), 700, 0.045, 0.15)]]], ((0, 4.0, 0), 58.0, -48), 3.0)

if want("bridge_stump"):
    # What is left of a bridge: an abutment 6 wide with its deck snapped off, the girders bent down over the drop at +Z. The deck is at y = 2.65.
    span((-3.6, -0.3, -2.0), (3.6, 5.0, 5.4))
    R_ = np.random.default_rng(4)
    ends = [(-2.45, 3.9, -1.35), (-0.85, 2.5, -0.35), (0.85, 3.2, -0.9), (2.45, 4.4, -2.0)]

    def stone(Q):
        m = sym(Q)
        d = box(Q, (0, 1.05, 0), (2.85 + 0.0, 1.35, 1.40), 0.12)
        d = np.minimum(d, box(m, (2.55, 1.25, 0.1), (0.42, 1.55, 1.55), 0.10))
        d = np.minimum(d, box(Q, (0, 2.32, 0), (3.02, 0.16, 1.58), 0.07))
        for y in (0.45, 1.1, 1.75):
            d = groove(d, Q[:, 1] - y, 0.03, 0.05)
        d = d + 0.10 * np.clip(noise(Q, 1.1) - 0.2, 0, 1) + 0.02 * noise(Q, 2.6)
        rub = least(*[box(Q, (c[0], 0.0 + c[1] * 0.4, 1.9 + c[2]), (0.36 * c[1] + 0.12, 0.26 * c[1] + 0.1, 0.32), 0.09) for c in [(-1.9, 0.8, 0.1), (-0.3, 1.0, 0.35), (1.5, 0.7, 0.0), (0.7, 0.4, 0.8)]])
        return np.minimum(d, rub + 0.05 * noise(Q, 1.8))

    def iron(Q):
        d = []
        for x, far, drop in ends:
            pts = [V(x, 2.36, -1.0), V(x, 2.36, 1.4), V(x + 0.04, 2.36 + drop * 0.22, 1.4 + (far - 1.4) * 0.55), V(x + 0.16, 2.36 + drop, far)]
            for h in (0.17, -0.17):
                d.append(blade(Q, [q + V(0, h, 0) for q in pts], [0.15] * 4, [0.028] * 4, X)[0])
            d.append(blade(Q, pts, [0.17] * 4, [0.03] * 4, Y)[0])
        m = sym(Q)
        for z in (-1.1, 0.3):
            d.append(cap(m, (2.86, 2.6, z), (2.86, 3.72, z), 0.065))
        d.append(chain(m, [(2.86, 3.68, -1.3), (2.86, 3.68, 0.4), (2.78, 3.50, 1.3), (2.62, 2.9, 2.0)], [0.055, 0.055, 0.05, 0.035], 0.02))
        d.append(chain(m, [(2.86, 3.15, -1.3), (2.86, 3.15, 0.5), (2.95, 3.25, 1.2)], [0.045, 0.045, 0.03], 0.02))
        for x, z, h in [(-1.7, 1.5, 0.7), (-1.2, 1.6, 0.5), (0.1, 1.5, 0.65), (1.4, 1.6, 0.55), (1.9, 1.5, 0.75)]:
            d.append(chain(Q, [(x, 2.3, z - 0.2), (x, 2.3, z + h * 0.6), (x + 0.12, 2.1, z + h)], [0.03, 0.028, 0.02], 0.02))
        return least(*d)

    def deck(Q):
        # plates, the last of them torn and hanging
        d = box(Q, (0, 2.60, -0.75), (2.72, 0.055, 0.78), 0.03)
        tear = 0.55 + 0.35 * np.sin(Q[:, 0] * 2.3 + 0.6) + 0.18 * np.sin(Q[:, 0] * 6.1)
        d = np.minimum(d, smax(box(Q, (0, 2.60, 0.9), (2.72, 0.055, 0.85), 0.03), Q[:, 2] - 0.9 - tear, 0.02))
        t = [V(1, 0, 0), V(0, 0.80, 0.60), V(0, -0.60, 0.80)]
        d = np.minimum(d, box(Q, (-1.65, 2.12, 2.35), (0.62, 0.05, 0.80), 0.03, t))
        for x in (-1.8, -0.9, 0.0, 0.9, 1.8):
            d = groove(d, Q[:, 0] - x, 0.025, 0.02)
        return d

    def stripe(Q):
        m = sym(Q)
        bars = np.abs(((Q[:, 0] + Q[:, 1] * 0.9 + 40.0) % 0.62) - 0.31) - 0.155
        board = least(box(Q, (0, 3.42, -0.75), (2.5, 0.20, 0.05), 0.02))
        return smax(board, bars * 0.7, 0.01)

    def black(Q):
        m = sym(Q)
        bars = 0.155 - np.abs(((Q[:, 0] + Q[:, 1] * 0.9 + 40.0) % 0.62) - 0.31)
        return least(smax(box(Q, (0, 3.42, -0.75), (2.5, 0.20, 0.045), 0.02), bars * 0.7, 0.01), box(m, (1.7, 3.05, -0.75), (0.06, 0.52, 0.06), 0.02), box(m, (1.7, 2.68, -0.75), (0.10, 0.05, 0.42), 0.02))

    go("bridge_stump", [["body", (0, 0, 0), [piece("stone_block", stone, 2600, 0.07, 0.24), piece("rust_pipe", iron, 3000, 0.034, 0.13), piece("iron_cast", deck, 900, 0.04, 0.16), piece("paint_krell", stripe, 420, 0.03, 0.1), piece("rubber_dark", black, 420, 0.03, 0.1)]],
                       ["lamp", (0, 0, 0), [piece("glow_lamp", lambda Q: ell(sym(Q), (2.3, 3.72, -0.75), (0.13, 0.15, 0.13)), 200, 0.03, 0.1)]]], ((0, 1.8, 0.6), 13.0, -38))

if want("lava_pump"):
    # A Krell pump: a boiler on splayed legs with a piston head, sucking the heat out of the lake. 2.6 across and 3.4 high.
    span((-2.0, -0.6, -2.0), (2.0, 4.2, 2.6))

    def four(Q):
        a = np.arctan2(Q[:, 2], Q[:, 0]) - math.pi / 4
        r = np.hypot(Q[:, 0], Q[:, 2])
        a = a - np.round(a / (math.pi / 2)) * (math.pi / 2)
        return np.stack([np.cos(a) * r, Q[:, 1], np.sin(a) * r], axis=1)

    def body(Q):
        q = four(Q)
        d = least(disc(Q, (0, 1.55, 0), Y, 0.92, 0.72, 0.12), ell(Q, (0, 2.28, 0), (0.88, 0.42, 0.88)), ell(Q, (0, 0.86, 0), (0.86, 0.36, 0.86)))
        for y in (1.05, 2.05):
            d = np.minimum(d, hoop(Q, (0, y, 0), Y, 0.95, 0.06, 0.09))
        return np.minimum(d, box(Q, (0, 1.55, 0.98), (0.40, 0.34, 0.12), 0.05))

    def iron(Q):
        q = four(Q)
        legs = least(chain(q, [(0.80, 1.35, 0), (1.32, 0.95, 0), (1.52, -0.35, 0)], [0.13, 0.12, 0.09], 0.04), ell(q, (1.52, -0.02, 0), (0.27, 0.11, 0.27)), cap(q, (1.34, 0.85, 0), (0.55, 0.45, 0), 0.05))
        head = least(cap(Q, (0, 2.6, 0), (0, 3.35, 0), 0.17), disc(Q, (0, 3.45, 0), Y, 0.46, 0.13, 0.04), cap(Q, (-0.62, 2.45, 0), (-0.62, 3.40, 0), 0.055), cap(Q, (0.62, 2.45, 0), (0.62, 3.40, 0), 0.055), box(Q, (0, 3.42, 0), (0.70, 0.07, 0.10), 0.03))
        snout = least(cap(Q, (0, 0.80, 0), (0, -0.45, 0), 0.30, 0.38), hoop(Q, (0, -0.2, 0), Y, 0.40, 0.06))
        bolts = np.min(np.stack([ball(Q, (0.95 * math.cos(k * math.pi / 5), 2.05, 0.95 * math.sin(k * math.pi / 5)), 0.055) for k in range(10)]), axis=0)
        return least(legs, head, snout, bolts)

    def hose(Q):
        q = sym(Q)
        z = chain(Q, [(0.0, 2.35, -0.8), (0.0, 2.5, -1.35), (0.0, 1.9, -1.72), (0.0, 0.9, -1.75), (0.0, 0.2, -1.9)], [0.17, 0.17, 0.17, 0.17, 0.19], 0.05)
        return z + 0.022 * np.sin(Q[:, 1] * 26)

    def lit(Q):
        return least(box(Q, (0, 1.55, 1.10), (0.27, 0.20, 0.03), 0.02), *[box(Q, (0.915 * math.cos(a), 1.55, 0.915 * math.sin(a)), (0.10, 0.34, 0.10), 0.03, [V(math.cos(a), 0, math.sin(a)), Y, V(-math.sin(a), 0, math.cos(a))]) for a in (0.0, math.pi)])

    go("lava_pump", [["body", (0, 0, 0), [piece("paint_krell", body, 1500, 0.045, 0.16), piece("iron_cast", iron, 2400, 0.036, 0.13), piece("rubber_dark", hose, 700, 0.04, 0.14), piece("glow_hot", lit, 260, 0.03, 0.1)]], ["lamp", (0, 0, 0), [piece("glow_lamp", lambda Q: ell(Q, (0, 3.72, 0), (0.16, 0.18, 0.16)), 160, 0.03, 0.1)]]], ((0, 1.8, 0), 9.5, -35))
