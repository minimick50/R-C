"""Dead machines for Kaldra's Boneyard (assets/models/wrecks/*.glb): a Krell strider that fell on its side, and heaps of what came off
the others.  Feet at y = 0 (Godot axes); the strider lies along X, its nose to +X.

Run:  python wrecks.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, piece, span  # noqa: E402
from sculpt import V, ball, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(paint_krell=((0.62, 0.42, 0.16), 0.7, 0.3), plates_steel=((0.34, 0.3, 0.29), 0.7, 0.5), rust_pipe=((0.48, 0.27, 0.17), 0.85, 0.3), iron_cast=((0.2, 0.19, 0.2), 0.7, 0.6), rubber_dark=((0.07, 0.07, 0.08), 0.8, 0), glass_dark=((0.1, 0.16, 0.18), 0.2, 0.2), brass_gold=((0.6, 0.42, 0.2), 0.5, 0.8))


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


def turned(deg, axis):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, s], [0, -s, c]]), "y": np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]), "z": np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]])}[axis]


if want("strider"):
    # about 34 across its legs and 13 high at the tallest knee
    span((-19, -2.0, -18), (19, 15.0, 18))
    TILT = turned(17, "x") @ turned(-9, "z")
    MID = V(0, 3.6, 0)

    def own(Q):
        return (Q - MID) @ TILT.T

    def hull(Q):
        P = own(Q)
        x, y, z = P[:, 0], P[:, 1], P[:, 2]
        top = ell(P, (0, 0.2, 0), (7.6, 3.5, 4.6))
        d = smax(top, -y - 1.6, 0.5)
        nose = ell(P, (6.2, -0.3, 0), (3.2, 2.0, 2.7))
        d = smin(d, nose, 0.7)
        d = groove(d, np.abs(((x + 0.4) / 2.6) % 1.0 - 0.5) * 2.6, 0.08, 0.12)
        d = groove(d, np.abs(np.abs(z) - 1.7), 0.08, 0.10)
        d = groove(d, np.abs(y + 0.2), 0.07, 0.10)
        inside_ = ell(P, (0, 0.1, 0), (7.1, 3.05, 4.1))
        # Torn open along one flank, with a ragged edge
        rag = 0.5 * noise(Q, 0.9) + 0.25 * noise(Q, 2.4)
        tear = np.maximum(ell(P, (-1.6, 1.0, 4.0), (3.9, 2.5, 3.0)) + rag, -9.0)
        d = np.maximum(d, -np.minimum(np.maximum(inside_, -0.0 + tear - 1.2), tear))
        return np.maximum(d, -inside_) if False else d + 0.05 * noise(Q, 0.7)

    def ribs(Q):
        P = own(Q)
        out = []
        for x in (-4.4, -3.0, -1.6, -0.2, 1.2):
            k = math.sqrt(max(0.05, 1 - (x / 7.6) ** 2))
            r = np.hypot(P[:, 1] / 3.2, P[:, 2] / 4.3)
            ring_ = np.maximum(np.abs(r - k * 0.97) * 3.4 - 0.16, np.abs(P[:, 0] - x) - 0.15)
            out.append(np.maximum(ring_, -P[:, 1] - 1.5))
        spine = np.maximum(np.hypot(P[:, 1] - 2.95, P[:, 2]) - 0.32, np.abs(P[:, 0]) - 5.6)
        deck_ = box(P, (-1.4, -1.35, 0.4), (4.6, 0.16, 3.4), 0.05)
        core = least(disc(P, (-2.6, 0.0, 0.3), X, 1.15, 1.5, 0.15), disc(P, (0.6, -0.2, 0.2), Y, 0.95, 1.1, 0.15), cap(P, (-1.2, 0.2, 0.3), (0.6, 0.6, 0.2), 0.3))
        pipes = least(chain(P, [(-3.4, 1.0, 1.0), (-2.2, 1.9, 1.8), (-0.4, 1.4, 2.4), (0.9, 0.4, 1.9)], [0.16] * 4, 0.1), chain(P, [(-3.8, 0.2, 1.4), (-2.6, 0.2, 2.6), (-1.6, -0.9, 3.8), (-2.0, -2.6, 5.0)], [0.12, 0.12, 0.1, 0.08], 0.1))
        return least(*out, spine, deck_, core, pipes)

    # [hip, knee, ankle, how far the foot is turned]
    LEGS = [((4.2, 4.6, 3.6), (8.6, 11.6, 8.2), (13.6, 0.7, 12.6)), ((-4.2, 5.0, 3.8), (-9.6, 12.4, 6.6), (-14.6, 0.7, 11.2)),
            ((-4.6, 2.9, -3.8), (-9.4, 6.6, -9.8), (-15.6, 0.6, -8.0)), ((4.4, 2.6, -3.8), (9.0, 1.2, -9.4), (16.4, 0.9, -12.6))]

    def legs(Q):
        out = []
        for h, k, a in LEGS:
            h, k, a = V(*h), V(*k), V(*a)
            u = (k - h) / np.linalg.norm(k - h)
            v = (a - k) / np.linalg.norm(a - k)
            thigh = smin(cap(Q, h, k, 0.95, 0.72), cap(Q, h + (k - h) * 0.2, h + (k - h) * 0.62, 1.2, 1.0), 0.3)
            shin = smin(cap(Q, k, a, 0.62, 0.42), cap(Q, k + (a - k) * 0.12, k + (a - k) * 0.5, 0.86, 0.62), 0.25)
            t = (Q - h) @ u
            thigh = groove(thigh, np.abs((t / 2.1) % 1.0 - 0.5) * 2.1, 0.07, 0.09)
            t = (Q - k) @ v
            shin = groove(shin, np.abs((t / 2.4) % 1.0 - 0.5) * 2.4, 0.07, 0.08)
            out += [thigh, shin]
        return least(*out) + 0.03 * noise(Q, 1.1)

    def joints(Q):
        out = []
        for i, (h, k, a) in enumerate(LEGS):
            h, k, a = V(*h), V(*k), V(*a)
            side = np.cross(k - h, a - k)
            side /= np.linalg.norm(side)
            out += [disc(Q, k, side, 1.15, 1.0, 0.12), disc(Q, k, side, 0.6, 1.22, 0.08), ball(Q, h, 1.3)]
            # Rams beside the thighs
            off = side * 0.95
            out += [cap(Q, h + (k - h) * 0.22 + off, h + (k - h) * 0.6 + off, 0.26), cap(Q, h + (k - h) * 0.55 + off, k + off * 0.6, 0.14)]
            b = math.atan2(a[2] - k[2], a[0] - k[0])
            for w in (-0.55, 0.0, 0.55, math.pi):
                r = 2.4 if w != math.pi else 1.6
                tip = a + V(math.cos(b + w) * r, -1.0, math.sin(b + w) * r)
                out.append(cap(Q, a, tip, 0.52, 0.2))
            out.append(ball(Q, a, 0.72))
        return least(*out)

    def trim(Q):
        P = own(Q)
        eye = hoop(P, (8.7, 0.1, 0), V(1, 0.1, 0), 1.05, 0.24)
        stack = least(np.maximum(np.abs(np.hypot(P[:, 0] + 4.4, P[:, 2] + 1.7) - 0.48) - 0.1, np.abs(P[:, 1] - 3.2) - 1.3), np.maximum(np.abs(np.hypot(P[:, 0] + 3.0, P[:, 2] + 1.9) - 0.42) - 0.1, np.abs(P[:, 1] - 3.2) - 0.9))
        gun = least(cap(P, (4.6, 2.2, 1.0), (10.4, 0.6, 2.4), 0.34, 0.28), cap(P, (4.6, 2.2, 1.0), (7.2, 1.5, 1.62), 0.55), disc(P, (4.4, 2.3, 0.9), Y, 0.95, 0.5, 0.1), hoop(P, (10.4, 0.6, 2.4), V(5.8, -1.6, 1.4), 0.3, 0.14))
        mast = chain(P, [(1.4, 3.3, -1.0), (1.7, 5.6, -1.2), (3.6, 7.0, -2.2)], [0.13, 0.1, 0.05], 0.05)
        return least(eye, stack, gun, mast)

    def lens(Q):
        P = own(Q)
        return ell(P, (8.62, 0.1, 0), (0.5, 0.95, 0.95))
    go("strider", [["body", (0, 0, 0), [piece("paint_krell", hull, 9000, 0.11, 0.45), piece("rust_pipe", ribs, 9000, 0.075, 0.4), piece("plates_steel", legs, 8000, 0.10, 0.45), piece("iron_cast", joints, 11000, 0.085, 0.4), piece("iron_cast", trim, 5200, 0.06, 0.3), piece("glass_dark", lens, 400, 0.08, 0.3)]]], ((0, 4.6, 0), 58.0, -28), 2.5)

for name, seed in (("scrap_a", 5), ("scrap_b", 17)):
    if not want(name):
        continue
    # A heap about 6 across and 2.4 high
    span((-4.0, -0.8, -4.0), (4.0, 3.6, 4.0))
    rng = np.random.default_rng(seed)
    BITS = [[], [], [], []]
    for n in range(46):
        r = 3.0 * math.sqrt(rng.random())
        a = rng.uniform(0, math.tau)
        at = V(math.cos(a) * r, 2.0 * (1 - (r / 3.3) ** 1.5) + rng.uniform(-0.15, 0.12), math.sin(a) * r)
        R = turned(rng.uniform(-60, 60), "x") @ turned(rng.uniform(0, 360), "y") @ turned(rng.uniform(-60, 60), "z")
        BITS[rng.integers(4)].append((rng.integers(5), at, R, rng.uniform(0.7, 1.2)))

    def bits(which):
        def fn(Q):
            out = []
            for kind, at, R, s in BITS[which]:
                P = ((Q - at) @ R.T) / s
                rr, aa = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 2], P[:, 0])
                if kind == 0:       # a cog
                    d = np.maximum(rr - 0.68 - 0.09 * np.clip(np.sin(aa * 10) * 4, -1, 1), np.abs(P[:, 1]) - 0.10)
                    d = np.maximum(d, -np.maximum(np.abs(rr - 0.36) - 0.15, 0.09 - np.abs(np.sin(aa * 2.0)) * rr))
                elif kind == 1:     # a bent plate with holes along its edge
                    bow = P[:, 1] - 0.28 * P[:, 0] ** 2
                    d = np.maximum(np.maximum(np.abs(bow) * 0.8 - 0.05, np.abs(P[:, 0]) - 0.85), np.abs(P[:, 2]) - 0.55)
                    d = np.maximum(d, -(np.hypot((P[:, 0] / 0.42 % 1.0 - 0.5) * 0.42, np.abs(P[:, 2]) - 0.42) - 0.06))
                elif kind == 2:     # pipe with a flange
                    d = least(np.maximum(np.abs(rr - 0.2) - 0.045, np.abs(P[:, 1]) - 1.05), np.maximum(np.abs(rr - 0.26) - 0.09, np.abs(np.abs(P[:, 1]) - 1.0) - 0.05))
                elif kind == 3:     # a coil spring
                    t = P[:, 1] / 0.24
                    q = (t - aa / math.tau) - np.round(t - aa / math.tau)
                    d = np.maximum(np.hypot(rr - 0.3, q * 0.24) - 0.055, np.abs(P[:, 1]) - 0.7)
                else:               # a drum
                    d = groove(np.maximum(rr - 0.42, np.abs(P[:, 1]) - 0.6), np.abs(np.abs(P[:, 1]) - 0.3), 0.05, -0.05)
                out.append(d * s)
            return least(*out)
        return fn

    def mound(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        d = np.maximum((Q[:, 1] - 1.85 * (1 - np.clip(r / 3.3, 0, 1) ** 1.6) + 0.12 + 0.2 * noise(Q, 1.3) + 0.1 * noise(Q, 3.0)) * 0.7, -0.6 - Q[:, 1])
        return smax(d, r - 3.2 - 0.35 * noise(Q, 0.8), 0.3)
    go(name, [["body", (0, 0, 0), [piece("rust_pipe", mound, 1800, 0.07, 0.25), piece("rust_pipe", bits(0), 6000, 0.028, 0.13), piece("plates_steel", bits(1), 6000, 0.028, 0.13), piece("paint_krell", bits(2), 6000, 0.028, 0.13), piece("brass_gold", bits(3), 6000, 0.028, 0.13)]]], ((0, 1.0, 0), 11.0, -28), 0.6)
