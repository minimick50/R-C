"""The Crazy Green (assets/models/golf/*.glb): a lamp that is a ball on a tee, a gateway of crossed clubs, the clubhouse and a bag of
clubs as tall as a shed.  Fronts face +Z, feet at y = 0 (Godot axes).

Run:  python golf.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(paint_red=((0.78, 0.24, 0.18), 0.45, 0.1), paint_cream=((0.95, 0.91, 0.82), 0.5, 0), paint_blue=((0.2, 0.42, 0.62), 0.45, 0.1), glow_warm=((1.0, 0.78, 0.42), 0.3, 0, 1.8), steel_part=((0.7, 0.72, 0.76), 0.28, 0.9),
      rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), brass_gold=((0.84, 0.63, 0.3), 0.3, 0.9), planks_wood=((0.42, 0.28, 0.16), 0.8, 0), cloth_red=((0.62, 0.16, 0.16), 0.85, 0), leather_tan=((0.6, 0.36, 0.18), 0.6, 0))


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


def dimples(Q, c, r, n, deep, wide):
    """A golf ball: a sphere with n dents spread evenly over it."""
    P = Q - V(*c)
    d = np.linalg.norm(P, axis=1)
    k = np.arange(n) + 0.5
    y = 1 - 2 * k / n
    a = k * 2.39996
    N = np.stack([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)], axis=1)
    near = np.full(len(Q), -1.0)
    U = P / np.maximum(d, 1e-6)[:, None]
    for i in range(0, n, 64):
        near = np.maximum(near, (U @ N[i:i + 64].T).max(axis=1))
    gap = np.arccos(np.clip(near, -1, 1)) * r
    return d - r + deep * np.clip(1 - (gap / wide) ** 2, 0, 1)


def club(Q, foot, top, out, s=1.0):
    """The parts of one club: shaft, grip and head. `out` is the way its face looks."""
    f, t, o = V(*foot), V(*top), V(*out)
    way = (t - f) / np.linalg.norm(t - f)
    long = np.linalg.norm(t - f)
    shaft = cap(Q, f, f + way * long * 0.8, 0.06 * s, 0.075 * s)
    grip = cap(Q, f + way * long * 0.76, t, 0.105 * s, 0.13 * s)
    along = (Q - f) @ way
    grip = grip + 0.014 * s * np.sin(along * 26 / s)
    P = Q - (f + o * 0.34 * s)
    u, v = P @ o, P @ Y
    w = P @ np.cross(o, Y)
    head = np.sqrt((u / 0.62) ** 2 + (np.where(v > 0, v / 0.4, v / 0.24)) ** 2 + (w / 0.46) ** 2)
    head = (head - s) * 0.3
    head = smax(head, -(v + 0.17 * s), 0.05)
    sole = np.maximum(np.maximum(np.abs(v + 0.17 * s) - 0.045 * s, np.hypot(u / 1.3, w) - 0.43 * s), -9)
    ring_ = cap(Q, f + way * 0.28 * s, f + way * 0.55 * s, 0.11 * s, 0.085 * s)
    return shaft, grip, head, sole, ring_


if want("golf_lamp"):
    # 2.9 high
    span((-0.9, -0.3, -0.9), (0.9, 3.2, 0.9))

    def tee(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.maximum(r - np.interp(Q[:, 1], [-0.2, 0.0, 0.1, 0.3, 1.4, 1.9, 2.08, 2.14], [0.4, 0.4, 0.34, 0.13, 0.1, 0.17, 0.33, 0.35]), np.maximum(-0.2 - Q[:, 1], Q[:, 1] - 2.14)) * 0.8

    def bands(Q):
        return least(hoop(Q, (0, 2.12, 0), Y, 0.345, 0.03), hoop(Q, (0, 0.12, 0), Y, 0.33, 0.035), hoop(Q, (0, 0.75, 0), Y, 0.115, 0.025), hoop(Q, (0, 1.2, 0), Y, 0.108, 0.025))
    go("golf_lamp", [["body", (0, 0, 0), [piece("paint_red", tee, 1300, 0.018, 0.06), piece("brass_gold", bands, 1500, 0.011, 0.04), piece("glow_warm", lambda Q: dimples(Q, (0, 2.46, 0), 0.42, 90, 0.022, 0.052), 5200, 0.014, 0.06)]]], ((0, 1.5, 0), 6.5, -28), 0.4)

if want("club_arch"):
    # a gateway 4.6 wide between the heads and 7 high
    span((-3.6, -0.3, -1.3), (3.6, 7.8, 1.3))
    L = club, (-2.55, 0.42, 0.16), (1.15, 7.2, 0.16), (-0.96, 0, 0.28)
    R = club, (2.55, 0.42, -0.16), (-1.15, 7.2, -0.16), (0.96, 0, 0.28)

    def part(i):
        return lambda Q: least(*[c(Q, f, t, V(*o) / np.linalg.norm(V(*o)), 1.35)[i] for c, f, t, o in (L, R)])

    def cloth_(Q):
        sag = 4.25 - 0.32 * (1 - (Q[:, 0] / 1.05) ** 2)
        z = 0.34 + 0.05 * np.sin(Q[:, 0] * 5)
        d = np.maximum(np.abs(Q[:, 2] - z) - 0.03, np.maximum(np.abs(Q[:, 0]) - 0.98, np.maximum(Q[:, 1] - sag - 0.35, 3.0 + 0.3 * np.abs(Q[:, 0]) - Q[:, 1])))
        return d

    def rope(Q):
        return least(chain(Q, [(-1.02, 4.62, 0.33), (0, 4.28, 0.36), (1.02, 4.62, 0.33)], [0.035] * 3, 0.03), cap(Q, (-0.98, 4.6, 0.33), (-0.62, 4.1, 0.2), 0.03), cap(Q, (0.98, 4.6, 0.33), (0.62, 4.1, 0.0), 0.03))
    go("club_arch", [["body", (0, 0, 0), [piece("steel_part", part(0), 1500, 0.035, 0.12), piece("rubber_dark", part(1), 2400, 0.03, 0.1), piece("paint_red", part(2), 2200, 0.045, 0.16), piece("brass_gold", lambda Q: least(part(3)(Q), part(4)(Q), rope(Q)), 2600, 0.025, 0.08),
                                          piece("cloth_red", cloth_, 700, 0.024, 0.08), piece("paint_cream", lambda Q: dimples(Q, (0, 5.05, 0.0), 0.52, 90, 0.028, 0.064), 4200, 0.02, 0.08), piece("paint_cream", lambda Q: np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 3.72) - 0.27, np.abs(Q[:, 2] - 0.38) - 0.035), 300, 0.02, 0.06)]]], ((0, 3.6, 0), 19.0, -20), 0.9)

if want("clubhouse"):
    # round, 7.6 across its porch and 8 high with the flag; the door faces +Z
    span((-4.4, -0.7, -4.4), (4.4, 8.8, 4.8))

    def wall(Q):
        r, a = polar(Q)
        return np.maximum(r - 3.0 - 0.05 * (np.sin(a * 12) > 0), np.maximum(-0.6 - Q[:, 1], Q[:, 1] - 3.25)) * 0.9

    def shell(which):
        def fn(Q):
            r, a = polar(Q)
            seam = np.sin(a * 12) * r / 12.0
            d = np.maximum(np.abs(r - 2.92) - 0.14, np.maximum(0.35 - Q[:, 1], Q[:, 1] - 3.2))
            d = np.maximum(d, -seam if which else seam)
            door = np.maximum(np.abs(Q[:, 0]) - 0.72, np.maximum(np.minimum(np.maximum(Q[:, 1] - 1.75, -9.0), 9.0), -Q[:, 2]))
            door = np.minimum(door, np.maximum(np.hypot(Q[:, 0], Q[:, 1] - 1.75) - 0.72, -Q[:, 2]))
            F = fold(Q, 6, math.pi / 6)
            win = np.maximum(np.hypot(F[:, 0], F[:, 1] - 1.95) - 0.5, 1.5 - F[:, 2])
            win = np.where(np.abs(np.arctan2(Q[:, 0], Q[:, 2])) < 0.3, 9.0, win)
            return np.maximum(d, -np.minimum(door, win))
        return fn

    def dome(Q):
        d = dimples(Q, (0, 3.25, 0), 3.55, 260, 0.12, 0.33)
        return np.maximum(d, 3.25 - Q[:, 1])

    def trim(Q):
        r, a = polar(Q)
        F = fold(Q, 6, math.pi / 6)
        rims = np.where(np.abs(np.arctan2(Q[:, 0], Q[:, 2])) < 0.3, 9.0, np.minimum(hoop(F, (0, 1.95, 3.03), Z, 0.52, 0.07), np.minimum(np.maximum(np.abs(F[:, 0]) - 0.03, np.abs(F[:, 1] - 1.95) - 0.5), np.maximum(np.abs(F[:, 1] - 1.95) - 0.03, np.abs(F[:, 0]) - 0.5)) + np.maximum(0, np.abs(F[:, 2] - 2.95) - 0.04)))
        gut = hoop(Q, (0, 3.28, 0), Y, 3.6, 0.1)
        door = np.maximum(np.minimum(np.maximum(np.abs(np.abs(Q[:, 0]) - 0.76) - 0.07, np.maximum(0.3 - Q[:, 1], Q[:, 1] - 1.75)), np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 1] - 1.75) - 0.76) - 0.07, 1.75 - Q[:, 1])), np.abs(Q[:, 2] - 3.0) - 0.16)
        pole = least(cap(Q, (0, 6.6, 0), (0, 8.5, 0), 0.05), ball(Q, (0, 8.52, 0), 0.1), disc(Q, (0, 6.82, 0), Y, 0.3, 0.08, 0.03))
        return least(rims, gut, door, pole)

    def wood(Q):
        r, a = polar(Q)
        base = groove(np.maximum(r - 3.75, np.maximum(-0.6 - Q[:, 1], Q[:, 1] - 0.35)), np.abs(((Q[:, 1] + 0.6) / 0.32) % 1.0 - 0.5) * 0.32, 0.03, 0.03)
        steps = least(box(Q, (0, -0.1, 3.95), (1.1, 0.28, 0.4), 0.04), box(Q, (0, -0.32, 4.35), (1.3, 0.26, 0.35), 0.04))
        door = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.72, np.minimum(np.maximum(Q[:, 1] - 1.75, 0.3 - Q[:, 1]), np.hypot(Q[:, 0], Q[:, 1] - 1.75) - 0.72)), np.abs(Q[:, 2] - 2.86) - 0.06)
        door = groove(door, np.abs((Q[:, 0] / 0.36) % 1.0 - 0.5) * 0.36, 0.02, 0.03)
        posts = cap(fold(Q, 12, math.pi / 12), (0, 0.3, 3.55), (0, 3.3, 3.5), 0.09)
        F = fold(Q, 12, math.pi / 12)
        rail = np.where(np.abs(a) < 0.27, 9.0, np.maximum(np.abs(r - 3.55) - 0.045, np.abs(np.abs(Q[:, 1] - 0.85) - 0.2) - 0.045))
        return least(base, steps, door, posts, rail)

    def glass(Q):
        F = fold(Q, 6, math.pi / 6)
        return np.where(np.abs(np.arctan2(Q[:, 0], Q[:, 2])) < 0.3, 9.0, np.maximum(np.hypot(F[:, 0], F[:, 1] - 1.95) - 0.49, np.abs(F[:, 2] - 2.88) - 0.05))

    def flag(Q):
        P = Q - V(0.06, 8.05, 0)
        z = 0.12 * np.sin(P[:, 0] * 3.2)
        return np.maximum(np.abs(P[:, 2] - z) - 0.025, np.maximum(np.abs(P[:, 1]) - 0.42 * (1 - P[:, 0] / 1.45), np.maximum(-P[:, 0], P[:, 0] - 1.45)))
    go("clubhouse", [["body", (0, 0, 0), [piece("paint_cream", shell(0), 3000, 0.045, 0.16), piece("paint_red", shell(1), 3000, 0.045, 0.16), piece("paint_cream", dome, 16000, 0.055, 0.25), piece("brass_gold", trim, 6000, 0.035, 0.12), piece("planks_wood", wood, 5200, 0.045, 0.16),
                                          piece("glow_warm", glass, 420, 0.04, 0.12), piece("cloth_red", flag, 500, 0.022, 0.07)]]], ((0, 3.6, 0), 24.0, -26), 1.2)

if want("golf_bag"):
    # leans back on its stand, 4.6 high with its clubs
    span((-1.7, -0.3, -2.2), (1.7, 5.4, 1.6))
    LEAN = math.radians(14)
    UP, FW = V(0, math.cos(LEAN), -math.sin(LEAN)), V(0, math.sin(LEAN), math.cos(LEAN))

    def own(Q):
        return np.stack([Q[:, 0], Q @ UP, Q @ FW], axis=1)

    def bag(Q):
        P = own(Q)
        r = np.hypot(P[:, 0], P[:, 2])
        R = np.interp(P[:, 1], [0, 0.15, 1.2, 2.9, 3.1], [0.72, 0.76, 0.68, 0.8, 0.8])
        d = smax(r - R, np.maximum(-P[:, 1], P[:, 1] - 3.1), 0.08)
        d = np.maximum(d, -np.maximum(r - 0.66, 2.7 - P[:, 1]))
        pocket = smin(box(P, (0, 0.95, 0.74), (0.5, 0.62, 0.2), 0.14), box(P, (0.74, 1.2, 0), (0.18, 0.75, 0.36), 0.14), 0.01)
        return smin(d, pocket, 0.05) + 0.012 * noise(Q, 2.2)

    def trim(Q):
        P = own(Q)
        strap = chain(P, [(-0.74, 2.75, 0.1), (-1.18, 2.1, 0.3), (-1.12, 1.2, 0.3), (-0.72, 0.6, 0.12)], [0.07, 0.11, 0.11, 0.07], 0.05)
        return least(hoop(P, (0, 3.05, 0), Y, 0.8, 0.09), hoop(P, (0, 0.12, 0), Y, 0.75, 0.1), hoop(P, (0, 2.1, 0), Y, 0.745, 0.05), strap, box(P, (0, 1.5, 0.76), (0.54, 0.1, 0.22), 0.06))

    def metal(Q):
        P = own(Q)
        legs = least(cap(sym(Q), (0.45, 2.5, -1.15), (0.95, -0.15, -1.75), 0.06), cap(Q, (-0.62, 1.0, -1.42), (0.62, 1.0, -1.42), 0.04))
        return least(legs, ball(P, (0, 1.42, 0.98), 0.075), hoop(P, (0.4, 1.0, 0.96), Z, 0.08, 0.02), *[cap(P, (x, 2.2, z), (x * 1.5, h - 0.2, z * 1.3), 0.05) for x, z, h, _ in CLUBS])
    CLUBS = [(-0.3, -0.12, 4.6, 0), (0.28, -0.2, 4.95, 1), (0.02, 0.28, 4.35, 2), (0.34, 0.22, 4.05, 3), (-0.3, 0.26, 4.1, 3)]

    def woods(Q):
        P = own(Q)
        return least(*[smax(ell(P, (x * 1.5 + (0.16 if x > 0 else -0.16), h, z * 1.3 + 0.06), (0.36, 0.25, 0.3)), -(P[:, 1] - h + 0.16) if k == 9 else -9.0 + 0 * P[:, 0], 0.02) for x, z, h, k in CLUBS if k < 2])

    def irons(Q):
        P = own(Q)
        return least(*[box(P, (x * 1.5 + (0.14 if x > 0 else -0.14), h, z * 1.3), (0.26, 0.17, 0.05), 0.04, [V(math.cos(0.5), math.sin(0.5) * (1 if x > 0 else -1), 0), V(-math.sin(0.5) * (1 if x > 0 else -1), math.cos(0.5), 0), Z]) for x, z, h, k in CLUBS if k >= 2])
    go("golf_bag", [["body", (0, 0, 0), [piece("paint_blue", bag, 3600, 0.04, 0.14), piece("leather_tan", trim, 3600, 0.032, 0.11), piece("steel_part", metal, 2200, 0.022, 0.07), piece("paint_red", woods, 900, 0.03, 0.1), piece("steel_part", irons, 900, 0.02, 0.07)]]], ((0, 2.3, 0), 12.0, -28), 0.7)
