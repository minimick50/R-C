"""The Lantern of Meridian (assets/models/lantern.glb): the Builders' lighthouse, 80 metres of fluted stone and brass.
The lamp itself is hung in the crown by scripts/world/twilight.gd at y = 69.  The door faces +Z, feet at y = 0 (Godot axes).

Run:  python lantern.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import Y, Z, groove, piece, span  # noqa: E402
from sculpt import V, ball, box, cap, chain, disc, hoop, noise, smax, smin  # noqa: E402

OUT, PREV = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
reset()
paint(stone_block=((0.52, 0.47, 0.5), 0.8, 0), brass_gold=((0.8, 0.58, 0.28), 0.3, 0.9), glow_rune=((1.0, 0.82, 0.5), 0.3, 0, 0.5))
span((-14, -1.0, -14), (14, 84, 14))
LEVELS = (17.5, 28.5, 39.5, 50.5)
RINGS = (12.0, 23.0, 34.0, 45.0, 56.0)


def R(y):
    return 7.3 - 3.5 * np.clip((y - 4.0) / 60.0, 0, 1)


def fold(Q, n, off=0.0):
    """Turns every one of n faces of the tower to the front."""
    a = np.arctan2(Q[:, 0], Q[:, 2]) - off
    k = np.round(a / (2 * math.pi / n)) * (2 * math.pi / n)
    r = np.hypot(Q[:, 0], Q[:, 2])
    return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)


def slot(t, y, w, h, z, deep):
    """A tall pointed window in a face that lies at distance z."""
    x, v = np.abs(t[:, 0]), t[:, 1] - y
    return np.maximum(np.maximum(x - w * np.clip(1.0 - np.maximum(v - h * 0.45, 0) / (h * 0.55), 0, 1), np.abs(v) - h), np.abs(t[:, 2] - z) - deep)


def stone(Q):
    t = fold(Q, 8)
    y = Q[:, 1]
    # a hollow-faced octagon, like a column that eight people leaned on
    d = smax(t[:, 2] - R(y) + 0.45 * np.cos(np.clip(t[:, 0] / np.maximum(R(y), 0.1) * 3.6, -1.5, 1.5)), np.abs(y - 33.5) - 30.5, 0.2)
    d *= 0.9
    for c in np.arange(6.5, 62.0, 3.7):
        d = groove(d, y - c, 0.10, 0.14)
    for k in LEVELS:
        d = smax(d, -slot(t, k, 0.85, 3.1, R(np.float64(k)), 1.0), 0.12)
    steps = np.min(np.stack([np.maximum(t[:, 2] - r, y - h) for r, h in ((11.8, 1.2), (10.9, 2.5), (10.0, 3.9))]), axis=0)
    steps = np.maximum(steps, -0.8 - y) + 0.05 * noise(Q * 0.8)
    b = fold(Q, 8, math.pi / 8)
    grow = 3.4 * np.clip(1 - (y - 3.5) / 19.0, 0, 1) ** 1.6
    butt = smax(np.maximum(np.abs(b[:, 0]) - (0.62 + 0.05 * grow), b[:, 2] - R(y) * 1.05 - grow), np.maximum(y - 22.5, 2.0 - y), 0.15) * 0.85
    caps = np.maximum(np.abs(b[:, 0]) - 0.95, np.maximum(np.abs(y - 12.2) - 0.45, b[:, 2] - R(y) * 1.05 - grow - 0.45))
    flare = smax(t[:, 2] - (3.7 + 2.1 * np.clip((y - 57.5) / 6.0, 0, 1) ** 2), np.abs(y - 60.8) - 3.3, 0.15) * 0.8
    corb = np.maximum(np.abs(b[:, 0]) - 0.42, np.maximum(np.abs(y - 61.2) - 2.4, b[:, 2] - (3.9 + 2.3 * np.clip((y - 58.8) / 4.6, 0, 1))))
    d = np.min(np.stack([smin(d, butt, 0.25), steps, caps, flare, corb]), axis=0)
    return smax(d, -np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.7, np.hypot(Q[:, 0], np.maximum(y - 7.4, 0)) - 1.7), np.maximum(3.9 - y, 5.4 - Q[:, 2])), 0.12)


def brass(Q):
    t = fold(Q, 8)
    b = fold(Q, 8, math.pi / 8)
    y = Q[:, 1]
    rings = []
    for k in RINGS:
        r = R(np.float64(k)) + 0.12
        rings.append(smax(np.abs(t[:, 2] - r) - 0.42, np.abs(y - k) - 0.50, 0.15))
        rings.append(smax(np.abs(t[:, 2] - r - 0.25) - 0.40, np.abs(np.abs(y - k) - 0.55) - 0.14, 0.06))
        rings.append(ball(b, (0, k, r * 1.08 + 0.35), 0.62))
    deck = smax(np.abs(t[:, 2] - 4.2) - 2.2, np.abs(y - 64.4) - 0.35, 0.1)
    rail = np.minimum(np.maximum(np.abs(t[:, 2] - 6.2) - 0.11, np.abs(y - 66.1) - 0.11), np.minimum(cap(b, (0, 64.6, 6.65), (0, 66.5, 6.65), 0.16), cap(t, (0, 64.6, 6.2), (0, 66.1, 6.2), 0.11)))
    claws = chain(b, [(0, 64.6, 5.0), (0, 67.0, 5.75), (0, 70.0, 5.75), (0, 73.0, 4.4), (0, 75.2, 2.0), (0, 75.8, 0.6)], [0.46, 0.38, 0.33, 0.30, 0.30, 0.34], 0.15)
    r = np.hypot(Q[:, 0], Q[:, 2])
    zs = np.array([74.8, 75.6, 76.4, 77.2, 78.0, 79.2, 82.6])
    rs = np.array([1.2, 1.75, 1.35, 0.55, 0.95, 0.42, 0.04])
    spire = np.maximum(r - np.interp(y, zs, rs), np.maximum(74.8 - y, y - 82.6)) * 0.8
    halo = np.minimum(hoop(Q, (0, 72.2, 0), Y, 5.0, 0.22), hoop(Q, (0, 66.6, 0), Y, 5.62, 0.22))
    frames = []
    for k in LEVELS:
        z = R(np.float64(k)) - 0.45
        frames.append(smax(slot(t, k, 1.25, 3.7, z, 0.35), -slot(t, k, 0.85, 3.05, z, 2.0), 0.05))
    arch = np.maximum(np.abs(Q[:, 0]) - 1.7, np.hypot(Q[:, 0], np.maximum(y - 7.4, 0)) - 1.7)
    door = np.maximum(np.maximum(np.abs(arch - 0.28) - 0.28, 3.9 - y), np.abs(Q[:, 2] - 7.0) - 0.5)
    leaf = groove(np.maximum(np.maximum(arch, 3.9 - y), np.abs(Q[:, 2] - 6.0) - 0.15), Q[:, 0], 0.06, 0.12)
    return np.min(np.stack(rings + [deck, rail, claws, spire, halo, door, leaf] + frames), axis=0)


def rune(Q):
    t = fold(Q, 8)
    w = np.min(np.stack([slot(t, k, 0.80, 3.0, R(np.float64(k)) - 1.15, 0.14) for k in LEVELS]), axis=0)
    seam = np.maximum(np.abs(np.abs(Q[:, 0]) - 0.75) - 0.09, np.maximum(np.abs(Q[:, 1] - 6.1) - 1.5, np.abs(Q[:, 2] - 6.17) - 0.06))
    return np.minimum(w, seam)


t = Thing("lantern")
t.part("body", (0, 0, 0), [piece("stone_block", stone, 7500, 0.26, 0.9), piece("brass_gold", brass, 11000, 0.17, 0.6), piece("glow_rune", rune, 900, 0.16, 0.5)])
t.save(OUT, PREV, samples=20, distance=6.0, view=((0, 40.0, 0), 118.0, -30))
