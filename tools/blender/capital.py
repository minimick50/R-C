"""Sculpts THE LEDGER, the Krell flagship (assets/models/space/carrier.glb): 170 m long, a shark-mouthed anvil of a ship.
Its size and the places where scripts/flight/space_hulk.gd mounts guns and shield nodes must stay as they are.

Run:  python capital.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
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

OUT, PREV = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
reset()
paint(hull_dark=((0.17, 0.18, 0.22), 0.5, 0.5), hull_main=((0.92, 0.68, 0.16), 0.45, 0.2), plates_steel=((0.42, 0.44, 0.5), 0.5, 0.6), dark_trim=((0.08, 0.08, 0.1), 0.6, 0.3), glow_cool=((0.45, 0.9, 1.0), 0.3, 0, 2.5), glow_window=((1.0, 0.82, 0.5), 0.3, 0, 2.0),
      steel_gun=((0.62, 0.65, 0.7), 0.35, 0.85), glow_eye=((1.0, 0.35, 0.2), 0.3, 0, 3.5), glow_engine=((1.0, 0.55, 0.25), 0.3, 0, 4.5))
span((-54, -13, -82), (54, 41, 90))


def ramp(Q, zs, vs):
    return np.interp(Q[:, 2], zs, vs)


def slab(Q, zs, ws, tops, lows, edge, r=1.2):
    """A long armoured body: half width, top and bottom along Z, with its long edges cut off."""
    w, t_, l_ = ramp(Q, zs, ws), ramp(Q, zs, tops), ramp(Q, zs, lows)
    mid, h = (t_ + l_) / 2, (t_ - l_) / 2
    x, y = np.abs(Q[:, 0]), np.abs(Q[:, 1] - mid)
    d = np.maximum(x - w, y - h)
    d = smax(d, (x - w + y - h + edge) * 0.7071, r * 0.5)
    return smax(d, np.maximum(zs[0] - Q[:, 2], Q[:, 2] - zs[-1]), r)


def plated(Q, d, step, wide=0.35, deep=0.55):
    """Armour joints across the ship, staggered between its two halves."""
    off = np.where(np.abs(Q[:, 0]) > ramp(Q, [-80, 88], [9, 9]), step * 0.5, 0.0)
    k = (Q[:, 2] + off) / step
    return groove(d, np.abs(k - np.round(k)) * step, wide, deep)


def body(Q):
    return slab(Q, [-78, -62, -20, 30, 50, 58, 80, 88], [15, 19, 17, 13, 13, 21, 21, 15], [11, 13, 12, 9, 9, 10, 9, 5], [-7, -10, -10, -8, -8, -10, -10, -6], 5.0)


def maw(Q):
    y0 = -2.6 + 0.012 * (Q[:, 0] ** 2) * 0.35
    return np.maximum(np.maximum(np.abs(Q[:, 1] - y0) - np.clip((Q[:, 2] - 62) * 0.22, 0, 3.6), 62 - Q[:, 2]), np.abs(Q[:, 0]) - ramp(Q, [62, 80, 88], [22, 22, 14.5]))


def wings(Q):
    m = sym(Q)
    w, _ = blade(m, [(14, 2.0, -28), (33, 2.5, -34), (45, 2.0, -41)], [30, 22, 21], [4.2, 3.0, 2.6], Z)
    pod = slab(m - V(46.5, 0, 0), [-74, -66, -40, -14, -6], [4.0, 5.8, 6.2, 5.2, 2.4], [5.5, 7.6, 7.6, 6.4, 3.0], [-5.0, -7.0, -7.4, -5.8, -2.4], 3.2)
    return smin(w, pod, 2.0)


def hull(Q):
    m = sym(Q)
    d = plated(Q, body(Q), 9.5)
    d = groove(d, np.where(np.abs(Q[:, 1]) < 9, np.abs(Q[:, 1] - 3.2), 9.0), 0.35, 0.6)
    d = smax(d, -np.maximum(maw(Q), -(body(Q) + 9.0)), 0.6)
    trench = box(Q, (0, 11.5, 8), (3.2, 3.4, 34), 0.5)
    d = smax(d, -trench, 0.4)
    d = smin(d, plated(Q, wings(Q), 8.0), 2.2)
    keel, _ = blade(Q, [(0, -9, 50), (0, -11.2, 10), (0, -11.4, -40), (0, -8.5, -74)], [2.4, 3.6, 3.6, 2.4], [1.6, 2.0, 2.0, 1.2], X)
    return smin(d, keel, 1.5)


def tower_(Q):
    deck2 = slab(Q, [-72, -66, -30, -22], [10, 12, 11, 8], [18, 19, 17.5, 13], [8, 8, 8, 8], 2.5)
    tower = slab(Q, [-66, -62, -48, -43], [6.0, 7.2, 6.8, 5.2], [28, 30, 29, 26], [14, 14, 14, 14], 1.8)
    top = slab(Q, [-64, -61, -50, -46.5], [8.4, 9.6, 9.0, 7.4], [34.5, 35.5, 35, 33.2], [29.5, 29.5, 29.5, 29.8], 1.4)
    fins = np.min(np.stack([box(sym(Q), (7.4, 23, z), (0.5, 5.2, 0.9), 0.15) for z in (-60.5, -56, -51.5)]), axis=0)
    bays = np.min(np.stack([box(sym(Q), (11.6, 12.2, z), (0.9, 2.2, 1.6), 0.2) for z in (-60, -54, -48, -42, -36)]), axis=0)
    return np.min(np.stack([groove(deck2, np.abs(Q[:, 1] - 14.5), 0.3, 0.45), groove(tower, np.abs(np.abs(Q[:, 1] - 21.5) - 3.2), 0.28, 0.4), top, fins, bays]), axis=0)


def steel(Q):
    m = sym(Q)
    d = np.full(len(Q), 1e9)
    for x, y, r in ((0, 2, 6.2), (11, 1, 4.6), (46.5, 0.3, 4.6)):
        z0 = -80.2 if x < 40 else -76.5
        c = m - V(x, y, 0)
        rr = np.hypot(c[:, 0], c[:, 1])
        bell = smax(np.abs(rr - np.interp(Q[:, 2], [z0, z0 + 7], [r, r * 0.78])) - 0.45, np.maximum(z0 - Q[:, 2], Q[:, 2] - z0 - 7), 0.2)
        ribs = np.maximum(np.abs(((np.arctan2(c[:, 1], c[:, 0]) / math.tau * 12) % 1.0) - 0.5) * math.tau / 12 * rr - 0.35, np.maximum(np.abs(rr - r) - 0.9, np.maximum(z0 + 1.0 - Q[:, 2], Q[:, 2] - z0 - 6.5)))
        d = np.minimum(d, np.minimum(bell, ribs))
    for k in range(9):
        z = 36 - 6.2 * k
        d = np.minimum(d, np.minimum(box(m, (4.6, 8.6, z), (1.5, 1.2, 1.9), 0.3), cap(Q, (-3.4, 8.2, z), (3.4, 8.2, z), 0.5)))
    side = np.min(np.stack([box(m, (ww, -1.5, z), (1.1, 2.2, 2.6), 0.4) for z, ww in ((44, 13), (33, 13.2), (22, 14), (11, 14.8), (0, 15.6))]), axis=0)
    mast = np.min(np.stack([cap(Q, (2.2, 34, -57), (2.2, 39.8, -57), 0.45, 0.12), cap(Q, (-3.0, 34, -54), (-3.0, 38.2, -54), 0.4, 0.12), smax(np.abs(ell(Q, (-3.0, 38.9, -54), (2.6, 1.5, 2.6))) - 0.18, Q[:, 1] - 38.7, 0.1)]), axis=0)
    pipes = np.min(np.stack([chain(m, [(12.5, 12.6, -20), (12.0, 13.4, -34), (13.6, 13.8, -50), (12.0, 12.4, -66)], [0.7] * 4, 0.3), chain(m, [(19.5, 5.6, -24), (30, 5.4, -30), (41, 5.2, -36)], [0.55] * 3, 0.3)]), axis=0)
    teeth = np.full(len(Q), 1e9)
    for i in range(13):
        a = (i - 6) / 6.0
        x = 13.6 * a
        z = 88.0 - 5.0 * max(abs(a) - 0.72, 0) / 0.28
        teeth = np.minimum(teeth, cap(Q, (x, 1.6 + 0.0042 * x * x, z - 0.6), (x, -2.9 + 0.0042 * x * x, z - 0.2), 1.05, 0.1))
        if i < 12:
            teeth = np.minimum(teeth, cap(Q, (x + 1.15, -6.4 + 0.0042 * x * x, z - 0.6), (x + 1.15, -2.2 + 0.0042 * x * x, z - 0.2), 0.95, 0.1))
    return np.min(np.stack([d, side, pipes, mast, teeth]), axis=0)


def yellow(Q):
    m = sym(Q)
    b = body(Q)
    stripe = smax(np.abs(b) - 0.45, np.maximum(np.abs(Q[:, 1] - 4.9) - 0.8, np.maximum(-60 - Q[:, 2], Q[:, 2] - 56)), 0.1)
    brow, _ = blade(m, [(1.0, 7.2, 88.2), (9.0, 8.6, 87.2), (17.5, 10.6, 80.0)], [1.3, 1.5, 0.6], [1.0, 1.1, 0.5], Y)
    head = np.maximum(np.maximum(np.abs(b) - 0.25, 58.8 - Q[:, 2]), np.maximum(5.6 - Q[:, 1], Q[:, 2] - 84))
    head = np.maximum(head, 0.55 - np.abs(np.abs(((Q[:, 2] - 58) / 6.5) % 1.0 - 0.5) * 6.5))
    chev = smax(np.abs(wings(Q)) - 0.62, np.maximum(np.abs(((m[:, 0] + Q[:, 2] * 0.5) / 7.0) % 1.0 - 0.5) * 7.0 - 1.4, np.maximum(1.0 - Q[:, 1], np.maximum(22 - m[:, 0], m[:, 0] - 39))), 0.1)
    podband = np.min(np.stack([smax(np.abs(slab(m - V(46.5, 0, 0), [-74, -66, -40, -14, -6], [4.0, 5.8, 6.2, 5.2, 2.4], [5.5, 7.6, 7.6, 6.4, 3.0], [-5.0, -7.0, -7.4, -5.8, -2.4], 3.2)) - 0.35, np.abs(Q[:, 2] - z) - 1.1, 0.1) for z in (-62, -20)]), axis=0)
    crown = np.maximum(np.maximum(np.abs(np.abs(Q[:, 0]) - 0) - 10.0, np.abs(Q[:, 1] - 35.6) - 0.5), np.abs(Q[:, 2] + 55.4) - 9.4)
    return np.min(np.stack([stripe, brow, head, chev, podband, crown]), axis=0)


def dark(Q):
    gullet = np.maximum(maw(Q), body(Q) + 7.5)
    tr = box(Q, (0, 7.9, 8), (3.3, 0.5, 34), 0.1)
    vents = np.min(np.stack([box(sym(Q), (8.6, 12.7, z), (2.4, 0.5, 1.0), 0.2) for z in (-14, -11, -8)]), axis=0)
    return np.min(np.stack([gullet, tr, vents]), axis=0)


def windows(Q):
    m = sym(Q)
    d = np.full(len(Q), 1e9)
    for y, w, z0, z1 in ((16.2, 11.6, -64, -30), (22.6, 7.0, -61, -48), (25.6, 7.0, -61, -48)):
        k = Q[:, 2] / 2.4
        d = np.minimum(d, np.maximum(np.maximum(np.maximum(np.abs(k - np.round(k)) * 2.4 - 0.62, np.abs(Q[:, 1] - y) - 0.42), np.abs(np.abs(Q[:, 0]) - w) - 1.2), np.maximum(z0 - Q[:, 2], Q[:, 2] - z1)))
    bridge = np.maximum(np.maximum(np.abs(Q[:, 1] - 32.4) - 0.75, np.abs(Q[:, 0]) - 7.4), np.abs(Q[:, 2] + 47.0) - 1.1)
    k = Q[:, 2] / 3.2
    hull_ = np.maximum(np.maximum(np.maximum(np.abs(k - np.round(k)) * 3.2 - 0.7, np.abs(Q[:, 1] - 1.2) - 0.4), np.abs(body(Q)) - 0.22), np.maximum(-58 - Q[:, 2], Q[:, 2] - 52))
    return np.min(np.stack([d, bridge, hull_]), axis=0)


parts = [piece("hull_dark", hull, 12500, 0.72, 3.0), piece("hull_dark", tower_, 5200, 0.40, 1.6), piece("plates_steel", steel, 9000, 0.52, 1.6), piece("hull_main", yellow, 6500, 0.5, 1.8), piece("dark_trim", dark, 900, 0.7, 2.0), piece("glow_window", windows, 3000, 0.36, 1.1),
         piece("glow_cool", lambda Q: np.minimum(box(Q, (0, -2.6, 79.0), (9.5, 1.5, 0.6), 0.3), box(Q, (0, 8.5, 8), (0.5, 0.35, 32), 0.1)), 200, 0.35, 1.0),
         piece("glow_eye", lambda Q: ell(sym(Q), (10.5, 6.6, 85.6), (2.2, 0.75, 1.2)), 200, 0.28, 0.8),
         piece("glow_engine", lambda Q: np.min(np.stack([np.maximum(np.hypot(sym(Q)[:, 0] - x, Q[:, 1] - y) - r * 0.76, np.abs(Q[:, 2] - z) - 0.5) for x, y, r, z in ((0, 2, 6.2, -78.4), (11, 1, 4.6, -78.4), (46.5, 0.3, 4.6, -74.6))]), axis=0), 700, 0.5, 1.5)]
t = Thing("carrier")
t.part("body", (0, 0, 0), parts)
t.save(OUT, PREV, samples=16, distance=12.0, view=((0, 6, 0), 260.0, -145))
