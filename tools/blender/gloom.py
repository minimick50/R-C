"""The giant mushrooms of Moth Hollow (assets/models/gloom/*.glb): each about 9 high, feet at y = 0 (Godot axes). Gills and spots glow.

Run:  python gloom.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import piece, span  # noqa: E402
from sculpt import V, chain, ell, noise, smax, smin, step  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(skin_gloom=((0.34, 0.24, 0.62), 0.55, 0), skin_stem=((0.78, 0.72, 0.84), 0.8, 0), glow_gill=((0.35, 0.9, 1.0), 0.4, 0, 1.6), glow_spot=((0.7, 0.95, 1.0), 0.4, 0, 1.4))


def polar(Q):
    return np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 0], Q[:, 2])


class Shroom:
    """One mushroom: a bent stalk from `foot` to `top`, and a cap of radius r and height h leaning by `lean`."""

    def __init__(s, foot, top, w, r, h, droop, seed, lean=(0.0, 0.0), roots=6):
        s.foot, s.top, s.w, s.r, s.h, s.droop, s.seed, s.roots = V(*foot), V(*top), w, r, h, droop, seed, roots
        s.up = V(lean[0], 1.0, lean[1])
        s.up /= np.linalg.norm(s.up)
        s.ax = np.cross(s.up, V(0, 0, 1))
        s.ax /= np.linalg.norm(s.ax)
        s.az = np.cross(s.ax, s.up)
        rng = np.random.default_rng(seed)
        s.spots = [(rng.uniform(0, math.tau), math.sqrt(rng.uniform(0.02, 0.84)), rng.uniform(0.05, 0.12)) for _ in range(26)]

    def mid(s, y):
        """The middle of the stalk at a height, leaning over in an easy curve."""
        t = np.clip((y - s.foot[1]) / (s.top[1] - s.foot[1]), 0, 1)
        k = t * t * (3 - 2 * t)
        b = 0.35 * s.w * np.sin(t * math.pi * 1.4 + s.seed)
        return s.foot[0] + (s.top[0] - s.foot[0]) * k + b, s.foot[2] + (s.top[2] - s.foot[2]) * k + b * 0.6, t

    def stem(s, Q):
        x, z, t = s.mid(Q[:, 1])
        dx, dz = Q[:, 0] - x, Q[:, 2] - z
        r, a = np.hypot(dx, dz), np.arctan2(dx, dz)
        R = s.w * np.interp(t, [0, 0.08, 0.3, 0.75, 1.0], [1.55, 1.2, 0.86, 0.72, 0.98])
        R = R * (1 + 0.045 * np.sin(a * 11 + 3 * np.sin(t * 5)) + 0.02 * np.sin(a * 23))
        d = np.maximum(r - R, np.maximum(s.foot[1] - 0.8 - Q[:, 1], Q[:, 1] - s.top[1] - 0.1))
        for k in range(s.roots):
            b = k * math.tau / s.roots + s.seed
            q = s.w * (2.3 + 0.7 * math.sin(k * 2.7 + s.seed))
            f = s.foot
            d = smin(d, chain(Q, [(f[0] + math.cos(b) * s.w * 0.7, f[1] + s.w * 0.9, f[2] + math.sin(b) * s.w * 0.7), (f[0] + math.cos(b) * q * 0.66, f[1] + s.w * 0.16, f[2] + math.sin(b) * q * 0.66), (f[0] + math.cos(b) * q, f[1] - 0.5, f[2] + math.sin(b) * q)],
                              [s.w * 0.42, s.w * 0.28, s.w * 0.12], 0.3), s.w * 0.4)
        # The skirt: what is left of the veil it grew out of, hanging in a frill under the cap
        ys = s.foot[1] + (s.top[1] - s.foot[1]) * 0.78
        fall = (ys - Q[:, 1]) / (s.w * 0.9)
        rs = s.w * (0.72 + 0.75 * np.clip(fall, 0, 1) ** 0.8) * (1 + 0.09 * np.sin(a * 9) * np.clip(fall, 0, 1))
        skirt = np.maximum(np.abs(r - rs) - 0.055 * (1 + s.w * 0.4), np.maximum(-fall, fall - 1 - 0.12 * np.sin(a * 9 + 1)) * s.w * 0.9)
        return smin(d, skirt * 0.7, 0.12) + 0.035 * s.w * noise(Q, 1.1)

    def own(s, Q):
        P = Q - s.top
        return np.stack([P @ s.ax, P @ s.up, P @ s.az], axis=1)

    def brim(s, r):
        """The height of the top of the cap over its middle, down to a rolled edge."""
        t = np.clip(r / s.r, 0, 1)
        return s.h * (np.sqrt(np.clip(1 - t ** 2.3, 0, 1)) * (1 + s.droop) - s.droop)

    def cap_(s, Q):
        P = s.own(Q)
        r, a = polar(P)
        r2 = r * (1 + 0.028 * np.sin(a * 5 + s.seed) + 0.015 * np.sin(a * 13))
        up = P[:, 1] - s.brim(r2)
        under = s.brim(r2) - (0.16 + 0.62 * (1 - np.clip(r2 / s.r, 0, 1) ** 1.6)) * s.h * 0.75 - P[:, 1]
        d = smax(smax(up * 0.55, under * 0.55, 0.1 * s.h), (r2 - s.r) * 0.9, 0.14 * s.h)
        return d + 0.035 * noise(Q, 0.9) + 0.012 * noise(Q, 3.0)

    def gills(s, Q):
        P = s.own(Q)
        r, a = polar(P)
        n = 46
        ceiling = s.brim(r * 1.02) - (0.16 + 0.62 * (1 - np.clip(r / s.r, 0, 1) ** 1.6)) * s.h * 0.75
        deep = 0.30 * s.h * np.sin(np.clip(r / s.r, 0, 1) * math.pi) ** 0.6 + 0.02
        leaf = np.abs(np.sin(a * n / 2)) * 2 * r / n - 0.028 - 0.012 * s.r
        d = np.maximum(leaf * 0.8, np.maximum(P[:, 1] - ceiling - 0.05, ceiling - deep - P[:, 1]) * 0.6)
        return np.maximum(d, np.maximum(r - s.r * 0.95, s.w * 0.75 - r))

    def dots(s, Q):
        P = s.own(Q)
        out = np.full(len(Q), 9.0)
        for a, q, k in s.spots:
            r = q * s.r * 0.94
            y = float(s.brim(np.float64(r)))
            out = np.minimum(out, ell(P, (math.sin(a) * r, y - 0.01 * s.h, math.cos(a) * r), (k * s.r, 0.075 * s.h * (0.6 + k * 4), k * s.r)))
        return out


def many(group, what):
    return lambda Q: np.min(np.stack([getattr(m, what)(Q) for m in group]), axis=0)


GROUPS = {
    # a wide umbrella
    "gloom_a": ([Shroom((0, 0, 0), (0.5, 7.0, 0.2), 0.78, 4.1, 1.9, 0.45, 1, (0.08, 0.05))], ((-5.4, -1.0, -5.4), (5.6, 9.6, 5.4)), (9000, 5200, 7000, 2600)),
    # a tall bell with a small one at its foot
    "gloom_b": ([Shroom((0, 0, 0), (-0.4, 6.4, 0.3), 0.72, 2.7, 3.0, 0.85, 4, (-0.07, 0.06)), Shroom((2.3, 0, 1.2), (2.9, 2.5, 1.7), 0.36, 1.35, 1.2, 0.7, 8, (0.22, 0.15), 5)], ((-4.6, -1.0, -4.4), (5.0, 10.4, 4.8)), (9000, 5600, 7000, 2600)),
    # three together, leaning apart
    "gloom_c": ([Shroom((-0.6, 0, 0), (-1.9, 5.6, -0.7), 0.6, 2.7, 1.3, 0.5, 2, (-0.2, -0.1)), Shroom((0.7, 0, 0.3), (1.7, 7.4, 0.6), 0.62, 2.9, 1.5, 0.4, 6, (0.16, 0.08)), Shroom((0.2, 0, 1.0), (0.6, 3.0, 2.7), 0.42, 1.7, 0.95, 0.6, 9, (0.06, 0.3), 5)],
                ((-5.6, -1.0, -4.6), (5.6, 9.8, 5.4)), (10000, 6000, 8000, 3000)),
}
for name, (group, box_, tris) in GROUPS.items():
    if ONLY and name not in ONLY:
        continue
    span(*box_)
    t = Thing(name)
    t.part("body", (0, 0, 0), [piece("skin_gloom", many(group, "cap_"), tris[0], 0.075, 0.28), piece("skin_stem", many(group, "stem"), tris[1], 0.06, 0.22), piece("glow_gill", many(group, "gills"), tris[2], 0.045, 0.2),
                               piece("glow_spot", many(group, "dots"), tris[3], 0.045, 0.16)])
    t.save(OUT, PREV, samples=20, distance=1.5, view=((0, 4.6, 0), 24.0, -28))
