"""The sleeping Colossus of Oriel (assets/models/colossus.glb): a Builder giant 52 metres high, seated with its hands on its
knees, carved from pale stone and banded in gold.  Parts: seat, head, halo, core, seams and eyes (the last three light up).

Run:  python colossus.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, chipped, face, groove, piece, span, studs, sym, worn  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
reset()
paint(rock_stone=((0.9, 0.87, 0.82), 0.6, 0.05), glyph_stone=((0.74, 0.71, 0.70), 0.75, 0), brass_trim=((0.88, 0.68, 0.32), 0.3, 0.9), plastic_dim=((0.3, 0.32, 0.42), 0.4, 0.2))
t = Thing("colossus")


def blocks(Q, d, h, deep, seed=0.0):
    row = np.floor(Q[:, 1] / h)
    d = d + deep * np.exp(-((Q[:, 1] / h - np.round(Q[:, 1] / h)) / 0.022) ** 2)
    a = (Q[:, 0] + Q[:, 2] * 0.8 + (row * 0.63 + seed) * h) / (h * 1.7)
    return d + deep * np.exp(-((a - np.round(a)) / 0.014) ** 2)


# ------------------------------------------------------------------ throne
span((-20, -1, -20), (20, 41, 8))


def throne(Q):
    m = sym(Q)
    d = blocks(Q, box(Q, (0, 3.9, -6), (17.8, 4.1, 10.9), 0.35), 2.7, 0.16)
    d = np.minimum(d, box(Q, (0, 0.9, -5.6), (18.9, 1.0, 12.2), 0.3))
    for x in (-13.0, -4.6, 4.6, 13.0):
        d = smax(d, -box(Q, (x, 4.6, 5.2), (3.2, 2.5, 0.55), 0.2), 0.1)
        d = np.min(np.stack([d, hoop(Q, (x, 4.6, 4.75), Z, 1.55, 0.24), disc(Q, (x, 4.6, 4.75), Z, 0.65, 0.25, 0.1)]), axis=0)
    back = box(Q, (0, 22.5, -14.6), (11.2, 14.6, 2.1), 0.5)
    back = smax(back, (np.abs(Q[:, 0]) * 0.55 + Q[:, 1] - 41.0) * 0.87, 0.3)
    back = blocks(Q, back, 3.4, 0.14, 0.4)
    side = np.minimum(box(m, (15.6, 11.8, -9.0), (2.0, 4.2, 6.8), 0.6), box(m, (15.6, 16.2, -8.6), (2.4, 0.75, 7.6), 0.4))
    return chipped(Q, np.min(np.stack([d, back, side]), axis=0), 0.35, 0.22) + worn(Q, 0.10, 0.35)


def throne_gold(Q):
    m = sym(Q)
    lip = smax(box(Q, (0, 8.15, -6), (18.15, 0.34, 11.25), 0.15), -box(Q, (0, 8.6, -6), (17.0, 0.6, 10.1), 0.2), 0.05)
    edge = smax(np.abs((np.abs(Q[:, 0]) * 0.55 + Q[:, 1] - 40.7) * 0.87) - 0.32, np.maximum(np.abs(Q[:, 2] + 14.6) - 2.35, 33.0 - Q[:, 1]), 0.05)
    post = box(m, (11.3, 22.0, -14.6), (0.42, 13.4, 2.4), 0.15)
    knobs = np.minimum(ball(m, (15.6, 17.9, -1.6), 1.25), hoop(m, (15.6, 16.9, -1.6), Y, 1.1, 0.25))
    return np.min(np.stack([lip, edge, post, knobs]), axis=0)


parts = [piece("glyph_stone", throne, 9000, 0.36, 1.2), piece("brass_trim", throne_gold, 3000, 0.25, 0.8)]

# ------------------------------------------------------------------ legs
span((-11, -0.6, -6), (11, 18.5, 23))


def legs(Q):
    m = sym(Q)
    thigh, _ = blade(m, [(5.6, 12.2, -5.0), (6.0, 12.3, 5.0), (6.0, 12.9, 13.6)], [3.35, 3.15, 2.65], [3.0, 2.9, 2.55], X)
    knee = ell(m, (6.0, 13.2, 14.9), (2.75, 2.65, 2.75))
    shin, _ = blade(m, [(6.0, 12.8, 14.9), (6.05, 7.5, 14.4), (6.0, 2.2, 14.9)], [2.55, 2.45, 2.0], [2.35, 2.55, 2.0], X)
    ridge, _ = blade(m, [(6.0, 11.4, 17.2), (6.0, 7.0, 16.8), (6.0, 2.6, 16.8)], [1.05, 1.15, 0.75], [0.55, 0.5, 0.4], X)
    d = smin(smin(thigh, knee, 1.0), smin(shin, ridge, 0.5), 0.8)
    foot = smin(box(m, (6.0, 1.1, 15.4), (2.7, 1.2, 2.9), 0.7), ell(m, (6.0, 1.6, 15.2), (2.4, 2.2, 2.9)), 0.6)
    toes = np.min(np.stack([ell(m, (6.0 + 1.25 * k, 0.85, 19.2 - 0.22 * abs(k + 0.5)), (0.72, 0.85, 2.1)) for k in (-1.6, -0.6, 0.45, 1.5)]), axis=0)
    d = smin(d, smin(foot, toes, 0.35), 0.5)
    for y in (4.3, 9.6):
        d = groove(d, np.where(Q[:, 2] > 10, np.abs(Q[:, 1] - y), 9.0), 0.12, 0.18)
    for z in (0.0, 6.5):
        d = groove(d, np.where(Q[:, 1] > 9, np.abs(Q[:, 2] - z), 9.0), 0.12, 0.18)
    kilt = box(Q, (0, 11.4, 4.6), (3.3, 3.2, 8.6), 0.5) + 0.22 * np.abs(np.sin(Q[:, 0] * 2.2))
    d = np.minimum(d, kilt)
    return smax(chipped(Q, d, 0.30, 0.25) + worn(Q, 0.07, 0.5), 0.0 - Q[:, 1], 0.1)


def legs_gold(Q):
    m = sym(Q)
    q = m - V(6.0, 0, 14.6)
    r = (np.abs(q[:, 0] / 1.0) ** 3 + np.abs(q[:, 2]) ** 3) ** (1 / 3)
    ank = np.sqrt((r - 2.25) ** 2 + ((Q[:, 1] - 3.1) / 2.0) ** 2) - 0.32
    cap_ = smax(np.abs(ell(m, (6.0, 13.3, 15.1), (3.0, 2.85, 3.0))) - 0.22, np.maximum(15.6 - Q[:, 2], np.hypot(m[:, 0] - 6.0, Q[:, 1] - 13.4) - 2.1), 0.08)
    q2 = m - V(6.0, 12.4, 0)
    r2 = (np.abs(q2[:, 0]) ** 3 + np.abs(q2[:, 1]) ** 3) ** (1 / 3)
    band = np.sqrt((r2 - 3.1) ** 2 + ((Q[:, 2] - 10.2) / 2.0) ** 2) - 0.32
    hem = box(Q, (0, 11.4, 13.0), (3.4, 3.3, 0.45), 0.15)
    return np.min(np.stack([ank, cap_, band, hem]), axis=0)


parts += [piece("rock_stone", legs, 9500, 0.27, 1.0), piece("brass_trim", legs_gold, 3600, 0.19, 0.7)]

# ------------------------------------------------------------------ body and arms
span((-20, 14, -13), (20, 42.5, 21))


def trunk(Q):
    m = sym(Q)
    waist = box(Q, (0, 18.8, -6), (6.6, 4.6, 4.2), 1.6)
    chest, _ = blade(Q, [(0, 21.5, -6.0), (0, 28.0, -6.0), (0, 34.5, -6.4)], [6.8, 9.0, 9.8], [4.2, 5.3, 4.9], X)
    d = smin(waist, chest, 1.4)
    pec = box(m, (4.6, 32.0, -1.9), (4.0, 2.6, 1.5), 1.0, [V(0.985, 0.17, 0), V(-0.17, 0.985, 0), Z])
    abs_ = np.min(np.stack([box(m, (1.85, 22.4 - 2.6 * k, -2.0), (1.65, 1.1, 0.9), 0.45) for k in range(3)]), axis=0)
    d = smin(smin(d, pec, 0.5), abs_, 0.4)
    neck = cap(Q, (0, 35.0, -6.0), (0, 40.5, -5.2), 3.0, 2.5)
    d = smin(d, neck, 1.0)
    d = smax(d, -disc(Q, (0, 28, 0.4), Z, 3.1, 1.5, 0.3), 0.25)
    sho = ell(m, (12.4, 34.6, -6), (4.4, 4.2, 4.5))
    upper = chain(m, [(13.0, 33.0, -6.0), (13.9, 27.5, -4.6), (13.7, 21.6, -2.4)], [2.7, 2.65, 2.15], 0.6)
    fore = chain(m, [(13.7, 21.0, -2.2), (12.4, 20.2, 5.5), (9.9, 18.4, 13.2)], [2.2, 2.25, 1.75], 0.6)
    hand = box(m, (8.9, 17.7, 15.6), (2.3, 1.0, 2.5), 0.7, [V(0.97, 0, 0.24), Y, V(-0.24, 0, 0.97)])
    for k in range(4):
        x = 7.2 + 1.12 * k
        hand = smin(hand, chain(m, [(x, 17.8, 17.2), (x - 0.15, 17.2, 19.0), (x - 0.2, 15.6, 19.7)], [0.60, 0.56, 0.46], 0.2), 0.12)
    hand = smin(hand, chain(m, [(6.9, 17.6, 14.4), (5.9, 17.0, 15.8), (5.6, 16.2, 17.0)], [0.75, 0.65, 0.5], 0.2), 0.3)
    d = np.minimum(smin(d, sho, 0.9), smin(smin(upper, fore, 0.8), hand, 0.7))
    d = groove(d, np.where(np.abs(Q[:, 0]) < 10.5, np.abs(Q[:, 1] - 25.2), 9.0), 0.12, 0.2)
    return chipped(Q, d, 0.32, 0.22) + worn(Q, 0.08, 0.45)


def trunk_gold(Q):
    m = sym(Q)
    ring = np.minimum(hoop(Q, (0, 28, 0.35), Z, 3.35, 0.48, 0.65), np.min(np.stack([cap(Q, (3.6 * math.cos(a), 28 + 3.6 * math.sin(a), 0.35), (4.75 * math.cos(a), 28 + 4.75 * math.sin(a), 0.1), 0.42, 0.10) for a in np.linspace(0, math.tau, 13)[:-1]]), axis=0))
    r, a = np.hypot(Q[:, 0], Q[:, 2] + 5.6), np.arctan2(Q[:, 2] + 5.6, Q[:, 0])
    collar = np.min(np.stack([np.sqrt((r - (3.4 + 1.55 * k)) ** 2 + ((Q[:, 1] - (37.6 - 1.05 * k)) / 1.0) ** 2) - 0.42 for k in range(3)]), axis=0)
    collar = np.minimum(collar, np.maximum(np.maximum(np.abs(((a / math.tau * 28) % 1.0) - 0.5) * math.tau / 28 * r - 0.26, np.abs(r - 7.6) - 0.75), np.abs(Q[:, 1] - 34.6) - 0.85))
    paul = np.min(np.stack([smax(np.abs(ell(m, (12.5, 34.7, -6), (4.75 + 0.05 * k, 4.55, 4.85 + 0.05 * k))) - 0.20, np.abs((m - V(12.5, 37.6 - 2.1 * k, -6)) @ V(-0.26, 0.966, 0)) - 0.62, 0.06) for k in range(3)]), axis=0)
    arm = np.min(np.stack([hoop(m, (13.85, 25.6, -4.0), (0.02, -0.95, 0.3), 2.55, 0.40, 0.70), hoop(m, (10.7, 19.0, 10.7), (-0.31, -0.22, 0.92), 2.0, 0.36, 0.85), disc(m, (13.8, 21.1, -2.3), X, 1.5, 2.6, 0.3)]), axis=0)
    belt_ = smax(np.abs(box(Q, (0, 16.4, -6), (6.75, 1.05, 4.4), 1.4)) - 0.30, np.abs(Q[:, 1] - 16.4) - 0.85, 0.08)
    return np.min(np.stack([ring, collar, paul, arm, belt_]), axis=0)


parts += [piece("rock_stone", trunk, 13000, 0.33, 1.1), piece("brass_trim", trunk_gold, 9000, 0.23, 0.8)]
t.part("seat", (0, 0, 0), parts)

# ------------------------------------------------------------------ what lights up
span((-16, 0, -8), (16, 36, 21))


def seams(Q):
    m = sym(Q)
    shin = chain(m, [(6.0, 11.3, 17.78), (6.0, 7.0, 17.34), (6.0, 3.9, 17.28)], [0.17] * 3, 0.1)
    arm = chain(m, [(13.6, 22.9, -1.6), (12.4, 22.45, 5.3), (10.3, 20.45, 12.0)], [0.17] * 3, 0.1)
    body_ = chain(m, [(8.6, 34.0, -1.25), (6.9, 28.8, -0.55), (5.3, 24.6, -1.0), (4.6, 18.0, -1.65)], [0.20] * 4, 0.1)
    link = cap(m, (4.9, 28, -0.35), (6.9, 28.6, -0.55), 0.18)
    return np.min(np.stack([shin, arm, body_, link]), axis=0)


t.part("seams", (0, 0, 0), [piece("plastic_dim", seams, 2200, 0.13, 0.4)], "seat")
span((-3.5, 24.5, -1.5), (3.5, 31.5, 3.0))
t.part("core", (0, 28, 0.4), [([p - G(0, 28, 0.4) for p in v], f, m) for v, f, m in [piece("plastic_dim", lambda Q: ell(Q, (0, 28, 0.2), (2.75, 2.75, 1.25)) + 0.06 * np.abs(np.sin(np.arctan2(Q[:, 1] - 28, Q[:, 0]) * 6)), 900, 0.16, 0.5)]], "seat")

# ------------------------------------------------------------------ head: its pivot is the base of the skull
span((-7.5, -6.5, -7), (7.5, 9.5, 7))
S_ = 5.0
C_ = (0, 0.4, 2.5)


def skull(Q):
    m = sym(Q)
    d = smin(face(Q, C_, S_), ell(Q, (0, 0.6, -0.4), (3.7, 4.6, 3.9)), 0.8)
    return chipped(Q, d, 0.22, 0.35) + worn(Q, 0.05, 0.8)


def crown(Q):
    m = sym(Q)
    cloth = smax(np.abs(ell(m, (0, 0.4, -0.7), (4.55, 5.4, 4.6))) - 0.28, np.maximum((Q[:, 2] - 1.2) * 0.9, -5.4 - Q[:, 1]), 0.1) + 0.10 * np.sin(Q[:, 1] * 5.2)
    lap, _ = blade(m, [(4.1, 1.5, 0.2), (4.5, -2.4, 0.4), (4.2, -5.4, 0.9)], [1.3, 1.35, 1.0], [0.42, 0.40, 0.32], (0, 0, 1))
    lap = lap + 0.08 * np.sin(Q[:, 1] * 5.2)
    brow = smax(np.abs(ell(m, (0, 0.4, 0.6), (4.5, 5.6, 4.6))) - 0.34, np.maximum(np.abs(Q[:, 1] - 4.15) - 0.45, -Q[:, 2]), 0.08)
    crest, _ = blade(Q, [(0, 4.6, 5.0), (0, 6.6, 4.3), (0, 8.9, 2.4)], [0.85, 0.95, 0.10], [0.32, 0.30, 0.10], X)
    beard, _ = blade(Q, [(0, -3.9, 3.9), (0, -5.2, 4.3), (0, -6.2, 4.6)], [0.75, 0.62, 0.42], [0.55, 0.5, 0.4], X)
    return np.min(np.stack([cloth, lap, brow, crest, beard + 0.07 * np.sin(Q[:, 1] * 9)]), axis=0)


t.part("head", (0, 42, -5), [piece("rock_stone", skull, 6500, 0.15, 0.6), piece("brass_trim", crown, 6000, 0.14, 0.5)])
t.part("eyes", (0, 42, -5), [piece("plastic_dim", lambda Q: ell(sym(Q - V(*C_)), (0.30 * S_, 0.18 * S_, 0.262 * S_), (0.185 * S_, 0.062 * S_, 0.05 * S_)), 400, 0.10, 0.3)], "head")

# ------------------------------------------------------------------ the halo
span((-13.5, -13.5, -1.5), (13.5, 13.5, 1.5))


def halo(Q):
    d = np.minimum(hoop(Q, (0, 0, 0), Z, 7.7, 0.42, 0.55), hoop(Q, (0, 0, 0), Z, 6.5, 0.16, 0.25))
    for k in range(16):
        a = k * math.tau / 16
        L = 12.6 if k % 2 == 0 else 10.6
        c, s = math.cos(a), math.sin(a)
        ray, _ = blade(Q, [(8.0 * c, 8.0 * s, 0), ((L * 0.5 + 4.6) * c, (L * 0.5 + 4.6) * s, 0), (L * c, L * s, 0)], [0.42, 0.62, 0.06], [0.22, 0.20, 0.06], (-s, c, 0))
        d = np.minimum(d, ray)
        if k % 2 == 0:
            d = np.minimum(d, ball(Q, (7.7 * c, 7.7 * s, 0.35), 0.62))
    return d


t.part("halo", (0, 44, -11), [piece("brass_trim", halo, 5200, 0.15, 0.4)])
t.save(OUT, PREV, samples=16, distance=6.0, view=((0, 25, 0), 105.0, -30))
