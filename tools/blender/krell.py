"""Krell Consolidated's heavy plant (assets/models/krell/*.glb): the dropship, a flak gun, the control tower and everything a
refinery needs.  Fronts face +Z, feet at y = 0 (Godot axes).

Run:  python krell.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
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
paint(paint_red=((0.78, 0.16, 0.12), 0.45, 0.1), plates_steel=((0.36, 0.36, 0.39), 0.5, 0.5), metal_iron=((0.27, 0.28, 0.31), 0.45, 0.8), paint_krell=((0.95, 0.71, 0.15), 0.42, 0.2), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), rust_pipe=((0.45, 0.24, 0.15), 0.8, 0.2),
      glow_warm=((1.0, 0.6, 0.26), 0.3, 0, 2.2), glow_cool=((0.45, 0.88, 1.0), 0.3, 0, 1.8), glow_red=((1.0, 0.3, 0.2), 0.3, 0, 3.0))


def want(n):
    return not ONLY or n in ONLY


def go(name, parts, view, distance=0.8):
    t = Thing(name)
    t.part("body", (0, 0, 0), parts)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def least(*d):
    return np.min(np.stack(d), axis=0)


def stripes(u, p=0.8):
    """Negative inside every other slanted band of width p / 2."""
    return np.abs((u / p) % 1.0 - 0.5) * p - p * 0.25


def skin(d, out=0.03, t=0.05):
    """A thin plate lying on the surface of d."""
    return np.abs(d - out) - t


def ladder(Q, x, z, y0, y1, w=0.28, r=0.045):
    rails = np.minimum(cap(Q, (x - w, y0, z), (x - w, y1, z), r), cap(Q, (x + w, y0, z), (x + w, y1, z), r))
    k = np.clip(np.round((Q[:, 1] - y0) / 0.45), 0, int((y1 - y0) / 0.45)) * 0.45 + y0
    rung = np.maximum(np.hypot(Q[:, 1] - k, Q[:, 2] - z) - r * 0.8, np.abs(Q[:, 0] - x) - w)
    return np.minimum(rails, rung)


if want("dropship"):
    # 11 across the engines, 15 long, 6 high; the nose looks down +Z
    span((-6.2, -0.2, -8.6), (6.2, 7.6, 8.4))
    ZS = (-3.7, 2.3)

    def fuselage(Q):
        d = smin(box(Q, (0, 3.35, -1.2), (2.35, 1.30, 5.0), 0.75), ell(Q, (0, 3.05, 4.3), (1.95, 1.30, 3.2)), 0.8)
        return smin(d, box(Q, (0, 4.75, -2.2), (1.35, 0.55, 3.5), 0.35), 0.5)

    def hull(Q):
        m = sym(Q)
        d = fuselage(Q)
        for z in (-4.6, -1.9, 0.9, 3.5):
            d = groove(d, Q[:, 2] - z, 0.045, 0.07)
        d = groove(d, np.where(np.abs(Q[:, 2]) < 4.6, Q[:, 1] - 2.75, 9.0), 0.04, 0.06)
        d = smax(d, -box(m, (2.4, 3.35, -0.5), (0.35, 0.85, 0.95), 0.12), 0.05)
        d = smax(d, -box(Q, (0, 3.2, -6.5), (1.55, 0.95, 0.8), 0.2), 0.06)
        wing = least(*[box(m, (3.1, 3.95, z), (1.5, 0.24, 0.85), 0.16) for z in ZS])
        return smin(d, wing, 0.25)

    def yellow(Q):
        m = sym(Q)
        band = smax(skin(fuselage(Q), 0.03, 0.06), np.abs(Q[:, 1] - 3.75) - 0.24, 0.02)
        band = smax(band, np.abs(Q[:, 2] + 0.8) - 5.0, 0.02)
        nose = smax(skin(fuselage(Q), 0.03, 0.06), 6.35 - Q[:, 2], 0.02)
        rims = least(*[smax(smax(cap(m, (4.45, 3.5, z), (4.45, 4.5, z), 1.10), -cap(m, (4.45, 2.0, z), (4.45, 6.5, z), 0.80), 0.04), np.abs(Q[:, 1] - 4.6) - 0.26, 0.05) for z in ZS])
        fin, _ = blade(m, [(1.1, 4.9, -4.2), (1.7, 5.9, -5.5), (2.1, 6.9, -6.9)], [1.5, 1.05, 0.55], [0.15, 0.12, 0.08], (0.5, 1.0, 0.0))
        return least(band, nose, rims, fin)

    def iron(Q):
        m = sym(Q)
        pods = []
        for z in ZS:
            pod = smax(cap(m, (4.45, 2.55, z), (4.45, 4.05, z), 1.03), -cap(m, (4.45, 0.4, z), (4.45, 2.6, z), 0.80), 0.05)
            pod = smax(pod, -cap(m, (4.45, 4.6, z), (4.45, 6.5, z), 0.82), 0.05)
            pod = smax(pod, np.abs(Q[:, 1] - 3.15) - 1.50, 0.06)
            pod = groove(groove(pod, Q[:, 1] - 2.55, 0.04, 0.06), Q[:, 1] - 3.45, 0.04, 0.06)
            a = np.arctan2(Q[:, 2] - z, m[:, 0] - 4.45)
            fan = np.maximum(np.hypot(Q[:, 2] - z, m[:, 0] - 4.45) - 0.82, np.maximum(np.abs(np.sin(a * 4 + Q[:, 1] * 2.0)) * np.hypot(Q[:, 2] - z, m[:, 0] - 4.45) * 0.25 - 0.06, np.abs(Q[:, 1] - 4.25) - 0.13))
            pods += [pod, fan, ball(m, (4.45, 4.3, z), 0.24)]
        legs = []
        for z in (-3.1, 2.4):
            legs += [chain(m, [(1.7, 2.5, z), (2.7, 1.35, z), (2.7, 0.35, z)], [0.24, 0.20, 0.15], 0.06), box(m, (2.7, 0.13, z), (0.48, 0.13, 0.66), 0.08), cap(m, (1.5, 2.1, z + 0.5), (2.65, 1.0, z), 0.09)]
        guns = np.minimum(cap(m, (0.62, 1.95, 4.6), (0.62, 1.95, 7.3), 0.14, 0.11), box(m, (0.62, 1.98, 4.7), (0.28, 0.26, 0.7), 0.1))
        frame = smax(skin(ell(Q, (0, 3.85, 4.55), (1.32, 0.95, 1.75)), 0.02, 0.07), least(np.abs(np.abs(Q[:, 0]) - 0.42) - 0.06, np.abs(Q[:, 2] - 4.9) - 0.07, np.abs(fuselage(Q)) - 0.14), 0.02)
        door = groove(box(m, (2.18, 3.35, -0.5), (0.12, 0.80, 0.90), 0.05), Q[:, 2] + 0.5, 0.03, 0.06)
        spine = least(box(Q, (0, 5.35, -1.2), (0.55, 0.22, 0.85), 0.08), disc(Q, (0, 5.62, -1.2), Y, 0.42, 0.10, 0.04), cap(Q, (0.5, 5.2, -3.6), (0.5, 6.9, -3.6), 0.05, 0.025), box(Q, (0, 5.32, -3.3), (0.8, 0.16, 0.5), 0.06))
        tail = least(*[smax(cap(m, (0.78, 3.2, -5.7), (0.78, 3.2, -6.75), 0.62), -cap(m, (0.78, 3.2, -6.2), (0.78, 3.2, -8), 0.46), 0.04)])
        return least(*pods, *legs, guns, frame, door, spine, tail, studs([(2.36, 4.35, -4.0), (2.36, 4.35, -1.2), (2.36, 4.35, 0.4)], 0.09)(Q))

    def black(Q):
        band = smax(skin(fuselage(Q), 0.045, 0.06), np.abs(Q[:, 1] - 3.75) - 0.24, 0.02)
        band = smax(smax(band, stripes(Q[:, 2] + Q[:, 1], 1.1), 0.02), np.abs(Q[:, 2] + 3.4) - 1.5, 0.02)
        return band

    def cool(Q):
        return smax(ell(Q, (0, 3.85, 4.55), (1.32, 0.95, 1.75)), -(fuselage(Q) - 0.01), 0.02)

    def hot(Q):
        m = sym(Q)
        return least(*[disc(m, (4.45, 2.35, z), Y, 0.78, 0.10, 0.05) for z in ZS], disc(m, (0.78, 3.2, -6.3), Z, 0.47, 0.08, 0.04))

    go("dropship", [piece("plates_steel", hull, 4600, 0.085, 0.3), piece("paint_krell", yellow, 3600, 0.07, 0.22), piece("metal_iron", iron, 9000, 0.065, 0.2), piece("rubber_dark", black, 900, 0.05, 0.2), piece("glow_cool", cool, 700, 0.06, 0.2),
                    piece("glow_warm", hot, 600, 0.05, 0.15), piece("glow_red", lambda Q: least(ball(sym(Q), (2.12, 6.95, -6.95), 0.16), ball(Q, (0.5, 6.95, -3.6), 0.11)), 200, 0.04, 0.1)], ((0, 3.2, 0), 26.0, -38), 2.0)

if want("flak"):
    # a twin gun on a turntable, muzzles up at forty degrees; about 3.4 across and 6 high
    span((-2.4, -0.2, -2.6), (2.4, 6.6, 6.2))
    c, s = math.cos(math.radians(42)), math.sin(math.radians(42))
    F, U = V(0, s, c), V(0, c, -s)
    P0 = V(0, 2.15, -0.1)

    def at(x, u, f):
        return tuple(P0 + V(x, 0, 0) + U * u + F * f)

    def base(Q):
        ang = np.arctan2(Q[:, 2], Q[:, 0])
        k = np.round(ang / (math.pi / 4)) * (math.pi / 4)
        octo = Q[:, 0] * np.cos(k) + Q[:, 2] * np.sin(k)
        d = smax(octo - (1.75 - 0.22 * Q[:, 1]), np.abs(Q[:, 1] - 0.45) - 0.45, 0.08)
        d = groove(d, Q[:, 1] - 0.42, 0.03, 0.05)
        yoke = least(box(sym(Q), (1.02, 1.75, -0.1), (0.20, 0.85, 0.62), 0.12), disc(sym(Q), (1.10, 2.15, -0.1), X, 0.52, 0.26, 0.06))
        return np.minimum(d, yoke)

    def iron(Q):
        m = sym(Q)
        barrel = cap(m, at(0.42, 0.10, 0.6), at(0.42, 0.10, 4.9), 0.20, 0.155)
        barrel = np.minimum(barrel, smax(cap(m, at(0.42, 0.10, 4.55), at(0.42, 0.10, 5.25), 0.27), -cap(m, at(0.42, 0.10, 4.8), at(0.42, 0.10, 6.0), 0.15), 0.03))
        f = (Q - P0) @ F
        jacket = smax(cap(m, at(0.42, 0.10, 0.8), at(0.42, 0.10, 2.9), 0.29), -(np.abs((f / 0.34) % 1.0 - 0.5) * 0.34 - 0.06), 0.02)
        turn = np.minimum(disc(Q, (0, 0.98, 0), Y, 1.35, 0.14, 0.05), studs([(1.22 * math.cos(a), 1.12, 1.22 * math.sin(a)) for a in np.arange(12) * math.pi / 6], 0.08)(np.stack([Q[:, 0], Q[:, 1], Q[:, 2]], axis=1)))
        drum = groove(disc(m, at(0.80, -0.12, -0.55), X, 0.46, 0.20, 0.05), m[:, 0] - 0.80, 0.03, 0.05)
        ram = np.minimum(cap(Q, (0, 1.05, 0.95), at(0, -0.35, 1.45), 0.13), cap(Q, (0, 1.05, 0.95), at(0, -0.35, 0.9), 0.18))
        seat = np.minimum(box(Q, (-1.45, 1.75, -0.95), (0.26, 0.07, 0.28), 0.05), np.minimum(box(Q, (-1.45, 2.10, -1.22), (0.26, 0.34, 0.06), 0.05), chain(Q, [(-1.1, 1.2, -0.6), (-1.4, 1.3, -0.9), (-1.45, 1.7, -0.95)], [0.07] * 3, 0.03)))
        return least(barrel, jacket, turn, drum, ram, seat)

    def yellow(Q):
        body = box(Q, at(0, 0, 0.05), (0.78, 0.42, 0.85), 0.14, [X, U, F])
        plate = smax(box(Q, at(0, 0.28, 1.05), (1.38, 0.80, 0.07), 0.05, [X, U, F]), -box(sym(Q), at(0.42, 0.10, 1.05), (0.33, 0.33, 0.4), 0.12, [X, U, F]), 0.03)
        ang = np.arctan2(Q[:, 2], Q[:, 0])
        k = np.round(ang / (math.pi / 4)) * (math.pi / 4)
        octo = Q[:, 0] * np.cos(k) + Q[:, 2] * np.sin(k)
        rim = smax(np.abs(octo - (1.75 - 0.22 * Q[:, 1]) - 0.02) - 0.045, np.abs(Q[:, 1] - 0.68) - 0.15, 0.01)
        return least(body, plate, rim)

    def black(Q):
        ang = np.arctan2(Q[:, 2], Q[:, 0])
        k = np.round(ang / (math.pi / 4)) * (math.pi / 4)
        octo = Q[:, 0] * np.cos(k) + Q[:, 2] * np.sin(k)
        side = -Q[:, 0] * np.sin(k) + Q[:, 2] * np.cos(k)
        rim = smax(np.abs(octo - (1.75 - 0.22 * Q[:, 1]) - 0.035) - 0.05, np.abs(Q[:, 1] - 0.68) - 0.15, 0.01)
        return smax(rim, stripes(side + Q[:, 1], 0.42), 0.01)
    go("flak", [piece("plates_steel", base, 2600, 0.04, 0.12), piece("metal_iron", iron, 4800, 0.036, 0.11), piece("paint_krell", yellow, 1900, 0.032, 0.1), piece("rubber_dark", black, 900, 0.028, 0.1),
                piece("glow_red", lambda Q: least(box(Q, at(0, 0.62, 1.13), (0.12, 0.07, 0.04), 0.02, [X, U, F]), ball(Q, at(1.2, 0.95, 1.05), 0.09)), 200, 0.02, 0.06)], ((0, 2.6, 0.8), 11.5, -48), 0.8)

if want("tower"):
    # a control tower: a braced shaft 7 across, 12 high, with a glazed cabin leaning out over the top of it, 17 in all
    span((-5.0, -0.2, -5.0), (5.0, 20.5, 5.4))

    def shaft_(Q):
        t = np.clip(Q[:, 1] / 12.0, 0, 1)
        h = 3.35 - 0.55 * t
        q = np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2]))
        return smax(q - h, np.abs(Q[:, 1] - 5.9) - 5.95, 0.1)

    def steel(Q):
        d = shaft_(Q)
        for y in (2.9, 5.9, 8.9):
            d = groove(d, Q[:, 1] - y, 0.05, 0.08)
        d = groove(d, np.minimum(np.abs(np.abs(Q[:, 0]) - 1.2), np.abs(np.abs(Q[:, 2]) - 1.2)), 0.04, 0.06)
        d = smax(d, -box(Q, (0, 1.4, 3.3), (1.0, 1.45, 0.6), 0.12), 0.05)
        m = np.abs(Q) * V(1, 0, 1) + Q * V(0, 1, 0)
        roof = smax(box(Q, (0, 15.45, 0), (4.25, 0.26, 4.25), 0.14), -box(Q, (0, 15.8, 0), (3.7, 0.24, 3.7), 0.1), 0.05)
        floor = box(Q, (0, 12.25, 0), (3.75, 0.36, 3.75), 0.14)
        corb = least(*[chain(m, [(2.75, 9.9, 2.75), (3.45, 11.95, 3.45)], [0.22, 0.34], 0.08)])
        return least(d, roof, floor, corb)

    def iron(Q):
        m = np.abs(Q) * V(1, 0, 1) + Q * V(0, 1, 0)
        legs = chain(m, [(3.45, 0.0, 3.45), (3.05, 6.0, 3.05), (2.80, 11.9, 2.80)], [0.42, 0.34, 0.28], 0.06)
        # the cabin's posts lean outwards like a real tower's, so that the glass does not catch the lamps
        posts = np.minimum(cap(m, (3.05, 12.5, 3.05), (3.85, 15.3, 3.85), 0.17), np.minimum(cap(m, (1.05, 12.5, 3.05), (1.32, 15.3, 3.85), 0.11), cap(m, (3.05, 12.5, 1.05), (3.85, 15.3, 1.32), 0.11)))
        door = groove(box(Q, (0, 1.35, 2.86), (0.95, 1.40, 0.10), 0.05), Q[:, 0], 0.03, 0.06)
        lad = ladder(Q, 2.2, 3.30, 0.2, 12.4)
        rail = np.minimum(smax(np.abs(np.maximum(m[:, 0], m[:, 2]) - 3.98) - 0.05, np.abs(Q[:, 1] - 13.15) - 0.05, 0.02), cap(m, (3.98, 12.3, 3.98), (3.98, 13.2, 3.98), 0.06))
        rail = np.minimum(rail, np.minimum(cap(m, (1.4, 12.3, 3.98), (1.4, 13.2, 3.98), 0.05), cap(m, (3.98, 12.3, 1.4), (3.98, 13.2, 1.4), 0.05)))
        top = least(box(Q, (-1.4, 16.0, -1.2), (1.1, 0.5, 0.9), 0.12), disc(Q, (-1.4, 16.55, -1.2), Y, 0.62, 0.12, 0.05), cap(Q, (2.4, 15.6, -2.0), (2.4, 20.0, -2.0), 0.09, 0.04), cap(Q, (1.7, 18.2, -2.0), (3.1, 18.2, -2.0), 0.04), cap(Q, (1.9, 19.0, -2.0), (2.9, 19.0, -2.0), 0.04))
        n = V(0.35, 0.62, 0.70)
        n = n / np.linalg.norm(n)
        e = (Q - V(1.2, 17.35, 1.0)) @ n
        r = np.linalg.norm(Q - V(1.2, 17.35, 1.0) - e[:, None] * n, axis=1)
        dish = np.maximum(np.abs(e - 0.22 * r * r) - 0.07, r - 1.35)
        dish = least(dish, cap(Q, (1.2, 15.6, 0.8), (1.2, 17.3, 1.0), 0.16, 0.10), cap(Q, tuple(V(1.2, 17.35, 1.0)), tuple(V(1.2, 17.35, 1.0) + n * 0.95), 0.05))
        pipes = np.minimum(chain(Q, [(-3.35, 0.2, 1.6), (-3.3, 5.0, 1.6), (-2.95, 11.8, 1.5)], [0.17] * 3, 0.05), chain(Q, [(-3.35, 0.2, 1.05), (-3.3, 5.0, 1.05), (-2.95, 11.8, 0.95)], [0.12] * 3, 0.05))
        return least(legs, posts, door, lad, rail, top, dish, pipes, studs([(sx * 2.0, y, 3.25 - 0.045 * y) for y in (2.4, 5.4, 8.4) for sx in (-1, 0)], 0.10)(Q))

    def yellow(Q):
        band = smax(skin(shaft_(Q), 0.03, 0.06), np.abs(Q[:, 1] - 7.4) - 0.55, 0.02)
        edge = smax(np.abs(np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - 3.80) - 0.09, np.abs(Q[:, 1] - 12.25) - 0.26, 0.03)
        eave = smax(np.abs(np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - 4.30) - 0.08, np.abs(Q[:, 1] - 15.45) - 0.20, 0.03)
        hood = box(Q, (0, 3.05, 3.35), (1.35, 0.13, 0.55), 0.06)
        return least(band, edge, eave, hood)

    def black(Q):
        band = smax(skin(shaft_(Q), 0.045, 0.06), np.abs(Q[:, 1] - 7.4) - 0.55, 0.02)
        side = np.where(np.abs(Q[:, 0]) > np.abs(Q[:, 2]), Q[:, 2], Q[:, 0])
        return smax(band, stripes(side + Q[:, 1], 1.3), 0.02)

    def glass(Q):
        h = 2.98 + (Q[:, 1] - 12.5) * 0.286
        return smax(np.maximum(np.abs(Q[:, 0]), np.abs(Q[:, 2])) - h, np.abs(Q[:, 1] - 13.95) - 1.36, 0.04)
    go("tower", [piece("plates_steel", steel, 3400, 0.085, 0.3), piece("metal_iron", iron, 9500, 0.065, 0.2), piece("paint_krell", yellow, 1600, 0.06, 0.2), piece("rubber_dark", black, 1100, 0.055, 0.2), piece("glow_cool", glass, 300, 0.1, 0.3),
                 piece("glow_red", lambda Q: least(ball(Q, (2.4, 20.05, -2.0), 0.17), box(Q, (0, 2.72, 3.10), (0.5, 0.09, 0.10), 0.04)), 200, 0.05, 0.14)], ((0, 9.0, 0), 33.0, -36), 2.4)

if want("stack"):
    # a chimney 22 high
    span((-2.8, -0.2, -2.8), (2.8, 22.8, 2.8))

    def R(y):
        return 1.18 + 0.42 * np.clip(1 - y / 21.0, 0, 1) + 0.55 * np.clip(1 - y / 2.6, 0, 1) ** 2

    def rust(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        d = smax(r - R(Q[:, 1]), np.abs(Q[:, 1] - 10.9) - 10.95, 0.1)
        d = smax(d, -np.maximum(r - 0.92, 20.2 - Q[:, 1]), 0.05)
        for y in (3.4, 6.2, 9.0, 11.8, 14.6, 17.4):
            d = groove(d, Q[:, 1] - y, 0.05, 0.06)
        a = np.arctan2(Q[:, 2], Q[:, 0])
        return groove(d, np.abs(np.sin(a * 2 + np.floor((Q[:, 1] - 0.6) / 2.8) * 1.57)) * r * 0.5, 0.035, 0.05)

    def iron(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        rings = least(*[smax(np.abs(r - R(np.float64(y)) - 0.06) - 0.15, np.abs(Q[:, 1] - y) - 0.14, 0.05) for y in (2.0, 7.6, 13.2, 21.7)])
        a = np.arctan2(Q[:, 2], Q[:, 0])
        k = np.round(a / (math.pi / 6)) * (math.pi / 6)
        nuts = least(*[np.sqrt((r - R(np.float64(y)) - 0.20) ** 2 + (r * np.sin(a - k)) ** 2 + (Q[:, 1] - y) ** 2) - 0.10 for y in (2.0, 7.6, 13.2)])
        lad = ladder(Q, 0.0, 1.98, 2.0, 20.6, 0.28, 0.05)
        cage = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2] - 2.0) - 0.62) - 0.045, np.maximum(1.9 - Q[:, 2], np.abs((Q[:, 1] / 1.4) % 1.0 - 0.5) * 1.4 - 0.05))
        cage = np.maximum(cage, np.abs(Q[:, 1] - 12.4) - 8.2)
        stay = least(*[box(Q, (0, y, 1.72), (0.30, 0.05, 0.34), 0.03) for y in (4.8, 9.6, 14.4, 19.2)])
        deck = np.minimum(smax(np.abs(r - 1.95) - 0.62, np.abs(Q[:, 1] - 15.4) - 0.07, 0.03), np.minimum(np.maximum(np.abs(r - 2.5) - 0.045, np.abs(Q[:, 1] - 16.3) - 0.045), np.maximum(np.sqrt((r - 2.5) ** 2 + (r * np.sin(a - k)) ** 2) - 0.045, np.abs(Q[:, 1] - 15.85) - 0.45)))
        return least(rings, nuts, lad, cage, stay, deck)

    def yellow(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        return least(*[smax(np.abs(r - R(Q[:, 1]) - 0.05) - 0.08, np.abs(Q[:, 1] - y) - 0.42, 0.03) for y in (18.6, 20.6)])
    go("stack", [piece("rust_pipe", rust, 2600, 0.07, 0.24), piece("metal_iron", iron, 6500, 0.055, 0.16), piece("paint_krell", yellow, 900, 0.05, 0.16), piece("glow_red", lambda Q: least(*[ball(Q, (2.5 * math.cos(a), 16.42, 2.5 * math.sin(a)), 0.13) for a in (0.5, 2.6, 4.7)]), 200, 0.04, 0.12)],
       ((0, 11.0, 0), 34.0, -30), 2.0)

if want("tank"):
    # a starglass vessel 6 across and 8 high, with windows on what is inside
    span((-4.6, -0.2, -4.2), (4.6, 9.4, 4.6))
    WIN = 6

    def turn(Q, n=WIN, off=0.0):
        a = np.arctan2(Q[:, 0], Q[:, 2]) - off
        k = np.round(a / (2 * math.pi / n)) * (2 * math.pi / n)
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)

    def vessel(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        d = smax(r - 2.85, np.abs(Q[:, 1] - 3.3) - 2.9, 0.1)
        return smin(d, ell(Q, (0, 6.1, 0), (2.85, 1.35, 2.85)), 0.15)

    def steel(Q):
        t = turn(Q)
        d = vessel(Q)
        d = smax(d, -box(t, (0, 3.45, 2.9), (0.48, 1.44, 0.5), 0.40), 0.05)
        d = groove(groove(d, Q[:, 1] - 1.15, 0.04, 0.06), Q[:, 1] - 5.85, 0.04, 0.06)
        return groove(d, np.where(Q[:, 1] > 5.9, turn(Q, 8)[:, 0], 9.0), 0.035, 0.05)

    def iron(Q):
        t = turn(Q)
        r = np.hypot(Q[:, 0], Q[:, 2])
        hoops = least(*[smax(np.abs(r - 2.92) - 0.13, np.abs(Q[:, 1] - y) - 0.16, 0.05) for y in (0.55, 5.45)])
        frame = smax(box(t, (0, 3.45, 2.86), (0.62, 1.58, 0.17), 0.16), -np.minimum(box(t, (0, 3.45, 2.86), (0.44, 1.40, 0.9), 0.40), 9.0), 0.04)
        bars = np.minimum(cap(t, (-0.45, 2.75, 2.88), (0.45, 2.75, 2.88), 0.05), cap(t, (-0.45, 4.15, 2.88), (0.45, 4.15, 2.88), 0.05))
        ribs = chain(turn(Q, WIN, math.pi / WIN), [(0, 0.1, 3.02), (0, 5.4, 3.02)], [0.17, 0.17], 0.05)
        feet = box(turn(Q, WIN, math.pi / WIN), (0, 0.16, 3.15), (0.34, 0.16, 0.40), 0.07)
        hatch = np.minimum(disc(Q, (0, 7.45, 0), Y, 0.82, 0.18, 0.06), np.minimum(hoop(Q, (0, 7.98, 0), Y, 0.40, 0.06), np.minimum(cap(Q, (0, 7.5, 0), (0, 8.0, 0), 0.09), np.minimum(cap(Q, (-0.4, 7.98, 0), (0.4, 7.98, 0), 0.045), cap(Q, (0, 7.98, -0.4), (0, 7.98, 0.4), 0.045)))))
        pipe = np.minimum(chain(Q, [(1.5, 7.0, 0.6), (2.3, 7.75, 0.9), (3.45, 7.2, 1.35), (3.75, 5.0, 1.45), (3.75, 0.2, 1.45)], [0.25] * 5, 0.08), np.minimum(disc(Q, (3.75, 2.4, 1.45), Y, 0.40, 0.10, 0.04), disc(Q, (3.75, 2.9, 1.45), Y, 0.40, 0.10, 0.04)))
        valve = np.minimum(hoop(Q, (4.25, 2.65, 1.62), X, 0.34, 0.05), np.minimum(cap(Q, (3.75, 2.65, 1.45), (4.28, 2.65, 1.62), 0.07), cap(Q, (4.25, 2.32, 1.62), (4.25, 2.98, 1.62), 0.04)))
        return least(hoops, frame, bars, ribs, feet, hatch, pipe, valve)

    def yellow(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        return smax(np.abs(r - 2.89) - 0.06, np.abs(Q[:, 1] - 0.98) - 0.20, 0.02)

    def black(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        return smax(smax(np.abs(r - 2.905) - 0.06, np.abs(Q[:, 1] - 0.98) - 0.20, 0.02), stripes(np.arctan2(Q[:, 2], Q[:, 0]) * 2.9 + Q[:, 1], 18.22 / 20), 0.02)

    def cool(Q):
        t = turn(Q)
        return box(t, (0, 3.45, 2.68), (0.44, 1.40, 0.10), 0.36)
    go("tank", [piece("plates_steel", steel, 3000, 0.06, 0.2), piece("metal_iron", iron, 7000, 0.048, 0.15), piece("paint_krell", yellow, 700, 0.045, 0.15), piece("rubber_dark", black, 900, 0.045, 0.15), piece("glow_cool", cool, 900, 0.045, 0.15)], ((0, 4.0, 0), 17.5, -30), 1.2)

if want("yard_wall"):
    # 6 long, 4.3 high and 1.3 thick; posts stand on both ends, so that lengths of it join up
    span((-3.6, -0.3, -1.3), (3.6, 5.2, 1.3))

    def steel(Q):
        d = smax(np.abs(Q[:, 2]) - (0.58 - 0.045 * Q[:, 1] + 0.30 * np.clip(1 - Q[:, 1] / 0.8, 0, 1)), np.maximum(np.abs(Q[:, 0]) - 3.0, np.abs(Q[:, 1] - 1.9) - 1.9), 0.05)
        for x in (-1.0, 1.0):
            d = groove(d, Q[:, 0] - x, 0.035, 0.06)
        m = np.stack([Q[:, 0], Q[:, 1], np.abs(Q[:, 2])], axis=1)
        d = smax(d, -box(m, (0, 2.1, 0.62), (0.72, 0.85, 0.20), 0.08), 0.03)
        return smax(d, -np.minimum(box(m, (-2.0, 2.5, 0.60), (0.66, 0.42, 0.16), 0.06), box(m, (2.0, 2.5, 0.60), (0.66, 0.42, 0.16), 0.06)), 0.03)

    def iron(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        post = smax(np.maximum(m[:, 0] - 3.0 - 0.30, 2.70 - m[:, 0]), np.maximum(m[:, 2] - (0.80 - 0.05 * Q[:, 1]), np.abs(Q[:, 1] - 2.15) - 2.2), 0.06)
        ribs = np.maximum(box(m, (0, 2.1, 0.50), (0.70, 0.83, 0.10), 0.04), np.abs((Q[:, 1] / 0.28) % 1.0 - 0.5) * 0.28 - 0.075)
        spikes = cap(np.stack([(Q[:, 0] + 0.35) % 0.7 - 0.35, Q[:, 1], Q[:, 2]], axis=1), (0, 4.1, 0), (0, 4.75, 0), 0.055, 0.015)
        spikes = np.maximum(spikes, np.abs(Q[:, 0]) - 2.7)
        bolts = studs([(3.0, y, 0.76 - 0.05 * y) for y in (0.6, 1.8, 3.0, 4.0)], 0.07)(m)
        return least(post, ribs, spikes, bolts)

    def yellow(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        return np.minimum(box(Q, (0, 3.92, 0), (2.72, 0.22, 0.52), 0.06), box(m, (3.0, 4.42, 0), (0.38, 0.16, 0.70), 0.06))

    def black(Q):
        return smax(box(Q, (0, 3.92, 0), (2.70, 0.235, 0.535), 0.06), stripes(Q[:, 0] + Q[:, 1] * np.sign(Q[:, 2]), 0.9), 0.015)
    go("yard_wall", [piece("plates_steel", steel, 900, 0.045, 0.14), piece("metal_iron", iron, 2400, 0.035, 0.11), piece("paint_krell", yellow, 700, 0.036, 0.12), piece("rubber_dark", black, 650, 0.034, 0.11),
                     piece("glow_red", lambda Q: ball(np.abs(Q) * V(1, 0, 0) + Q * V(0, 1, 1), (3.0, 4.62, 0), 0.10), 120, 0.03, 0.08)], ((0, 2.1, 0), 10.5, -28), 0.8)

if want("hall"):
    # the refinery itself: 22 wide, 12 deep, 10 to the eaves and 15 to the top of the saw-tooth roof
    span((-13.0, -0.3, -7.6), (13.0, 16.8, 8.4))

    def steel(Q):
        d = box(Q, (0, 4.9, 0), (10.7, 4.95, 5.7), 0.12)
        for x in (-7.2, -0.8, 2.4, 5.6, 8.4):
            d = groove(d, Q[:, 0] - x, 0.06, 0.10)
        d = groove(d, Q[:, 1] - 6.0, 0.06, 0.10)
        d = smax(d, -box(Q, (-4.0, 2.3, 5.9), (2.9, 2.4, 1.6), 0.25), 0.08)
        win = np.stack([(Q[:, 0] + 1.6) % 3.2 - 1.6, Q[:, 1], np.abs(Q[:, 2])], axis=1)
        d = smax(d, -np.maximum(box(win, (0, 7.6, 5.9), (1.05, 0.85, 0.5), 0.12), np.abs(Q[:, 0]) - 9.8), 0.05)
        # saw-tooth roof lights: four teeth, glass to the front
        z = (Q[:, 2] + 5.6) % 2.8
        tooth = np.maximum(np.maximum(Q[:, 1] - (10.0 + z * 0.95), 9.5 - Q[:, 1]), np.maximum(np.abs(Q[:, 0]) - 10.3, np.abs(Q[:, 2]) - 5.6))
        return np.minimum(d, tooth * 0.7)

    def iron(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        butt = least(*[smax(np.maximum(np.abs(Q[:, 0] - x) - 0.42, np.maximum(m[:, 2] - (6.75 - 0.10 * Q[:, 1]), 5.4 - m[:, 2])), np.abs(Q[:, 1] - 4.9) - 5.0, 0.08) for x in (-10.5, -7.6, 0.0, 5.6, 10.5)])
        side = least(*[smax(np.maximum(np.abs(Q[:, 2] - z) - 0.42, np.maximum(m[:, 0] - (11.75 - 0.10 * Q[:, 1]), 10.4 - m[:, 0])), np.abs(Q[:, 1] - 4.9) - 5.0, 0.08) for z in (-3.0, 0.4, 3.6)])
        frame = smax(box(Q, (-4.0, 2.6, 5.95), (3.5, 3.0, 0.45), 0.2), -box(Q, (-4.0, 2.2, 5.9), (2.85, 2.5, 2.0), 0.25), 0.05)
        shut = box(Q, (-4.0, 4.25, 5.35), (2.9, 0.62, 0.16), 0.05) + 0.03 * np.sign(np.sin(Q[:, 1] * 18))
        duct = np.minimum(chain(Q, [(2.8, 0.2, 6.35), (2.8, 5.2, 6.35), (4.0, 6.2, 6.35), (8.2, 6.2, 6.35), (9.0, 5.2, 6.35), (9.0, 0.2, 6.35)], [0.36] * 6, 0.12), chain(Q, [(3.8, 0.2, 6.25), (3.8, 4.4, 6.25), (4.6, 5.1, 6.25), (7.4, 5.1, 6.25), (8.1, 4.4, 6.25), (8.1, 0.2, 6.25)], [0.24] * 6, 0.1))
        fl = least(*[disc(Q, (x, y, 6.35), Y, 0.52, 0.12, 0.04) for x in (2.8, 9.0) for y in (1.4, 4.2)], *[disc(Q, (x, 6.2, 6.35), X, 0.52, 0.12, 0.04) for x in (5.2, 7.0)])
        walk = np.minimum(box(Q, (-5.4, 6.05, 6.75), (5.2, 0.08, 0.85), 0.03), np.minimum(np.maximum(np.hypot(Q[:, 1] - 7.05, Q[:, 2] - 7.55) - 0.055, np.abs(Q[:, 0] + 5.4) - 5.2), np.maximum(np.hypot((Q[:, 0] + 0.65) % 1.3 - 0.65, Q[:, 2] - 7.55) - 0.05, np.maximum(np.abs(Q[:, 1] - 6.55) - 0.5, np.abs(Q[:, 0] + 5.4) - 5.2))))
        z = (Q[:, 2] + 5.6) % 2.8
        glaz = np.maximum(np.maximum(np.abs(z - 2.72) - 0.10, np.abs(Q[:, 1] - 11.4) - 1.3), np.maximum(np.abs((Q[:, 0] / 1.7) % 1.0 - 0.5) * 1.7 - 0.10, np.maximum(np.abs(Q[:, 0]) - 10.3, np.abs(Q[:, 2]) - 5.75)))
        vent = least(*[np.minimum(cap(Q, (x, 10.5, -4.2), (x, 14.2, -4.2), 0.62), np.minimum(disc(Q, (x, 14.4, -4.2), Y, 0.98, 0.12, 0.05), disc(Q, (x, 13.2, -4.2), Y, 0.78, 0.12, 0.05))) for x in (-8.6, 8.6)])
        return least(butt, side, frame, shut, duct, fl, walk, glaz, vent, studs([(x, y, 6.62 - 0.1 * y) for x in (-10.5, -7.6, 0.0, 5.6, 10.5) for y in (1.0, 3.4, 8.8)], 0.15)(np.stack([Q[:, 0], Q[:, 1], np.abs(Q[:, 2])], axis=1)))

    def yellow(Q):
        d = box(Q, (0, 4.9, 0), (10.7, 4.95, 5.7), 0.12)
        band = smax(skin(d, 0.04, 0.09), np.abs(Q[:, 1] - 9.35) - 0.42, 0.03)
        hood = np.minimum(box(Q, (-4.0, 5.65, 6.25), (3.75, 0.20, 0.75), 0.08), smax(smax(box(Q, (-4.0, 2.6, 6.02), (3.30, 2.80, 0.45), 0.2), -box(Q, (-4.0, 2.2, 5.9), (2.95, 2.55, 2.0), 0.25), 0.03), -Q[:, 2] + 6.2, 0.02))
        return np.minimum(band, hood)

    def black(Q):
        door = smax(smax(box(Q, (-4.0, 2.6, 6.05), (3.30, 2.80, 0.45), 0.2), -box(Q, (-4.0, 2.2, 5.9), (2.95, 2.55, 2.0), 0.25), 0.03), -Q[:, 2] + 6.2, 0.02)
        return smax(door, stripes(Q[:, 0] + Q[:, 1], 1.0), 0.02)

    def warm(Q):
        win = np.stack([(Q[:, 0] + 1.6) % 3.2 - 1.6, Q[:, 1], np.abs(Q[:, 2])], axis=1)
        w = np.maximum(box(win, (0, 7.6, 5.46), (1.05, 0.85, 0.09), 0.06), np.abs(Q[:, 0]) - 9.8)
        z = (Q[:, 2] + 5.6) % 2.8
        roof = np.maximum(np.maximum(np.abs(z - 2.70) - 0.075, np.abs(Q[:, 1] - 11.35) - 1.15), np.maximum(np.abs(Q[:, 0]) - 10.2, np.abs(Q[:, 2]) - 5.72))
        return least(w, box(Q, (-4.0, 2.2, 4.45), (2.85, 2.35, 0.12), 0.05), roof)
    go("hall", [piece("plates_steel", steel, 5200, 0.12, 0.42), piece("metal_iron", iron, 12000, 0.09, 0.3), piece("paint_krell", yellow, 1600, 0.09, 0.3), piece("rubber_dark", black, 900, 0.07, 0.25), piece("glow_warm", warm, 1600, 0.085, 0.3)], ((0, 6.0, 0), 42.0, -32), 3.0)

# ------------------------------------------------------------------ Halcyon: the depot and the reactor deck
if want("gantry"):
    # a dock crane 16 high whose arm runs 14 out along +Z; what hangs from it is a part of its own
    span((-2.4, -0.3, -6.4), (2.4, 18.2, 15.0))

    def frame(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        m = np.stack([x, y, np.abs(z)], axis=1)
        foot = box(Q, (0, 0.35, 0), (2.0, 0.4, 2.0), 0.1)
        legs = cap(m, (1.35, 0.6, 1.35), (0.72, 12.6, 0.72), 0.17, 0.14)
        k = np.floor(y / 2.0)
        t = (y / 2.0) % 1.0
        w = np.interp(y, [0.6, 12.6], [1.35, 0.72])
        lace = np.maximum(np.maximum(np.minimum(np.abs(np.abs(m[:, 0] - (2 * t - 1) * w * np.where(k % 2 == 0, 1, -1)) * 0.8) - 0.07, 9), np.abs(m[:, 2] - w) - 0.07), np.maximum(0.8 - y, y - 12.5))
        lace2 = np.maximum(np.maximum(np.abs(np.abs(m[:, 2] - (2 * t - 1) * w * np.where(k % 2 == 0, 1, -1)) * 0.8) - 0.07, np.abs(m[:, 0] - w) - 0.07), np.maximum(0.8 - y, y - 12.5))
        ring = np.maximum(np.maximum(np.maximum(x, np.abs(z)) - w - 0.1, -(np.maximum(x, np.abs(z)) - w + 0.1)), np.abs((y / 2.0) % 1.0 - 0.5) * -2.0 + 0.93)
        ring = np.maximum(ring, np.maximum(0.8 - y, y - 12.6))
        top = np.maximum(np.hypot(Q[:, 0], z) - 1.15, np.abs(y - 12.85) - 0.28)
        return least(foot, legs, lace, lace2, ring, top)

    def arm(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], Q[:, 2]
        end = np.maximum(-5.4 - z, z - 14.2)
        chords = np.maximum(np.minimum(np.hypot(x - 0.62, y - 13.4) - 0.13, np.hypot(x, y - 14.6) - 0.13), end)
        t = np.abs((z / 1.6) % 1.0 - 0.5) * 2.0
        web = np.maximum(np.hypot((x - np.interp(t, [0, 1], [0.0, 0.62])) * 0.9, (y - np.interp(t, [0, 1], [14.6, 13.4])) * 0.6) - 0.08, end)
        king = cap(np.stack([x, y, z], axis=1), (0.5, 13.3, -0.2), (0.05, 17.4, 0.0), 0.13, 0.1)
        ties = np.minimum(cap(Q, (0, 17.3, 0), (0, 14.7, 12.6), 0.05), cap(Q, (0, 17.3, 0), (0, 14.7, -4.8), 0.05))
        cab = np.maximum(box(Q, (1.35, 12.6, 1.5), (0.65, 0.85, 0.9), 0.12), -box(Q, (1.35, 12.8, 2.3), (0.5, 0.42, 0.4), 0.05))
        return least(chords, web, king, ties, cab)

    def dark(Q):
        weight = box(Q, (0, 13.0, -4.8), (0.95, 0.95, 0.8), 0.08)
        trolley = box(Q, (0, 13.1, 11.6), (0.85, 0.2, 0.7), 0.06)
        return least(weight, trolley, ladder(Q, 0.0, 1.62, 0.6, 12.4))

    def load(Q):
        ropes = least(*[cap(sym(Q), (0.35, 13.0, z), (0.3, 8.6, z), 0.035) for z in (11.3, 11.9)])
        return np.minimum(ropes, np.minimum(box(Q, (0, 8.4, 11.6), (0.5, 0.3, 0.5), 0.08), hoop(Q, (0, 7.75, 11.6), Z, 0.32, 0.09)))
    t = Thing("gantry")
    t.part("body", (0, 0, 0), [piece("paint_krell", arm, 5200, 0.07, 0.25), piece("metal_iron", frame, 6500, 0.075, 0.27), piece("rubber_dark", dark, 900, 0.06, 0.2), piece("glow_red", lambda Q: ball(Q, (0, 17.6, 0), 0.2), 60, 0.05, 0.15), piece("glow_warm", lambda Q: box(Q, (1.35, 12.8, 2.12), (0.5, 0.42, 0.05)), 40, 0.05, 0.15)])
    g = G(0, 13.0, 11.6)
    t.part("load", (0, 13.0, 11.6), [([p - g for p in v], f, m) for v, f, m in [piece("metal_iron", load, 900, 0.05, 0.16)]])
    t.save(OUT, PREV, samples=20, distance=1.6, view=((0, 9, 3.5), 34.0, -55))

if want("reactor_core"):
    # 13 high and 6 across.  The burning column, and the two rings that turn round it, are parts
    span((-4.4, -0.3, -4.4), (4.4, 14.6, 4.4))

    def P6(Q, n=6, off=0.0):
        a = np.arctan2(Q[:, 0], Q[:, 2]) - off
        k = np.round(a / (math.tau / n)) * (math.tau / n)
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.stack([r * np.sin(a - k), Q[:, 1], r * np.cos(a - k)], axis=1)

    def shell(Q):
        y = Q[:, 1]
        r = np.hypot(Q[:, 0], Q[:, 2])
        base = np.maximum(r - np.interp(y, [0, 0.5, 0.55, 1.6, 2.1, 2.6], [3.3, 3.2, 2.8, 2.55, 2.0, 1.75]), np.maximum(-0.3 - y, y - 2.6))
        base = groove(base, np.abs((np.arctan2(Q[:, 0], Q[:, 2]) * 18 / math.tau) % 1.0 - 0.5) * 0.9, 0.05, 0.08)
        crown = np.maximum(r - np.interp(y, [10.6, 11.2, 12.0, 13.0], [1.75, 2.1, 1.7, 0.7]), np.maximum(10.6 - y, y - 13.0))
        crown = np.maximum(crown, -np.maximum(r - 0.9, y - 11.4))
        return np.minimum(base, crown)

    def claws(Q):
        t = P6(Q, 4, math.pi / 4)
        c, _ = blade(t, [(0, 1.2, 2.5), (0, 4.0, 3.1), (0, 7.2, 3.0), (0, 10.2, 2.1), (0, 11.4, 1.5)], [0.5, 0.42, 0.36, 0.34, 0.3], [0.32, 0.27, 0.24, 0.24, 0.26], (0, 0, 1))
        pipe = chain(P6(Q, 4), [(0, 0.8, 3.0), (0, 2.6, 2.3), (0, 2.9, 1.7)], [0.22, 0.2, 0.2], 0.08)
        return least(c, pipe)

    def trim(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        y = Q[:, 1]
        bands = least(np.maximum(np.abs(r - 2.72) - 0.13, np.abs(y - 1.25) - 0.16), np.maximum(np.abs(r - 2.02) - 0.13, np.abs(y - 11.25) - 0.18))
        s = np.maximum(np.maximum(np.abs(r - 3.24) - 0.07, np.abs(y - 0.26) - 0.2), stripes(np.arctan2(Q[:, 0], Q[:, 2]) * 3.2 + y * 0.8, 1.0))
        bolts = ball(P6(Q, 12), (0, 2.25, 1.95), 0.13)
        return least(bands, s, bolts, cap(Q, (0, 12.9, 0), (0, 14.4, 0), 0.1, 0.03))

    def plasma(Q):
        y = Q[:, 1]
        a = np.arctan2(Q[:, 0], Q[:, 2])
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.maximum(r - 0.85 - 0.16 * np.sin(y * 1.9 + a * 2) - 0.06 * np.sin(y * 5 - a * 3), np.maximum(2.4 - y, y - 11.0))

    def turning(h, R, n):
        def f(Q):
            r = np.hypot(Q[:, 0], Q[:, 2])
            t = P6(Q, n)
            ring = np.maximum(np.abs(r - R) - 0.13, np.abs(Q[:, 1] - h) - 0.2)
            return np.minimum(ring, box(t, (0, h, R), (0.36, 0.34, 0.24), 0.05))
        return f
    t = Thing("reactor_core")
    t.part("body", (0, 0, 0), [piece("plates_steel", shell, 2600, 0.085, 0.3), piece("metal_iron", claws, 2600, 0.075, 0.26), piece("paint_krell", trim, 2200, 0.055, 0.19)])
    t.part("plasma", (0, 0, 0), [piece("glow_warm", plasma, 900, 0.1, 0.34)])
    for n, h, R, c in (("ring_a", 5.0, 2.05, 6), ("ring_b", 8.2, 1.95, 5)):
        g = G(0, h, 0)
        t.part(n, (0, h, 0), [([p - g for p in v], f, m) for v, f, m in [piece("paint_krell", turning(h, R, c), 1300, 0.05, 0.17)]])
    t.save(OUT, PREV, samples=20, distance=1.5, view=((0, 6.8, 0), 29.0, -30))

if want("claw"):
    # one of the great fingers that hold the reactor deck: stands outside its rim and leans in towards +Z, 19 high
    span((-1.9, -10.5, -3.4), (1.9, 19.6, 6.6))

    def bone(Q):
        d, _ = blade(Q, [(0, -10.0, 3.0), (0, -5.0, -0.6), (0, 0.5, -2.0), (0, 7.0, -1.4), (0, 13.0, 1.4), (0, 17.0, 4.2), (0, 19.2, 6.2)], [0.5, 1.2, 1.5, 1.25, 0.95, 0.62, 0.1], [0.4, 0.85, 1.0, 0.85, 0.62, 0.4, 0.06], (0, 0, 1))
        d = groove(d, np.abs((Q[:, 1] / 2.4) % 1.0 - 0.5) * 2.4, 0.07, 0.12)
        return d

    def slit(Q):
        d, _ = blade(Q, [(0, 1.5, -1.05), (0, 7.0, -0.52), (0, 13.0, 2.0), (0, 16.6, 4.4)], [0.22, 0.24, 0.17, 0.05], [0.12, 0.12, 0.1, 0.05], (0, 0, 1))
        return d

    def collar(Q):
        c = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.75, np.abs(Q[:, 2] + 1.9) - 1.25), np.abs(Q[:, 1] - 0.0) - 0.55)
        arm_ = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.8, np.abs(Q[:, 1] + 0.7) - 0.3), np.maximum(-1.5 - Q[:, 2], Q[:, 2] - 3.4))
        band = np.maximum(np.maximum(np.abs(Q[:, 0]) - 1.35, np.abs(Q[:, 2] + 0.2 - (Q[:, 1] - 9.6) * 0.42) - 1.0), np.abs(Q[:, 1] - 9.6) - 0.3)
        return least(c, arm_, band)
    go("claw", [piece("plates_steel", bone, 2600, 0.11, 0.4), piece("glow_warm", slit, 500, 0.07, 0.24), piece("paint_krell", collar, 900, 0.08, 0.28)], ((0, 5.0, 1.6), 44.0, -60), 2.0)

if want("lift_frame"):
    # the lift between depot and reactor: a round car in a cage 5.6 high, open towards +Z
    span((-3.6, -0.3, -3.6), (3.6, 7.4, 3.6))

    def cage(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        r = np.hypot(x, z)
        a = np.arctan2(x, -z)
        posts = least(*[cap(Q, (math.sin(k) * 2.95, 0, -math.cos(k) * 2.95), (math.sin(k) * 2.95, 5.4, -math.cos(k) * 2.95), 0.15) for k in (-2.0, -1.2, -0.4, 0.4, 1.2, 2.0)])
        hoops = np.maximum(np.maximum(np.abs(r - 2.95) - 0.1, least(*[np.abs(y - h) - 0.09 for h in (1.1, 3.2)])), np.abs(a) - 2.0)
        top = np.maximum(np.abs(r - 2.75) - 0.42, np.abs(y - 5.5) - 0.2)
        beam = least(box(Q, (0, 5.9, 0), (3.0, 0.2, 0.28), 0.05), box(Q, (0, 5.9, 0), (0.28, 0.2, 3.0), 0.05))
        return least(posts, hoops, top, beam)

    def yellow(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        floor_ = np.maximum(np.maximum(np.abs(r - 2.62) - 0.3, np.abs(Q[:, 1] - 0.2) - 0.14), stripes(np.arctan2(Q[:, 0], Q[:, 2]) * 2.6, 0.9))
        wheel = np.minimum(np.maximum(np.abs(np.hypot(Q[:, 1] - 6.55, Q[:, 2]) - 0.6) - 0.12, np.abs(Q[:, 0]) - 0.16), box(Q, (0, 6.55, 0), (0.12, 0.09, 0.6)))
        return np.minimum(floor_, wheel)

    def dark(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        plate = np.maximum(r - 2.4, np.abs(Q[:, 1] - 0.14) - 0.14)
        ropes = cap(sym(Q), (0.35, 0.2, 0), (0.35, 6.4, 0), 0.04)
        panel = box(Q, (2.15, 1.15, 2.05), (0.24, 0.5, 0.16), 0.05)
        return least(plate, ropes, panel)
    go("lift_frame", [piece("plates_steel", cage, 9000, 0.042, 0.15), piece("paint_krell", yellow, 1300, 0.05, 0.17), piece("rubber_dark", dark, 700, 0.06, 0.2), piece("glow_cool", lambda Q: box(Q, (2.15, 1.35, 2.2), (0.16, 0.14, 0.03)), 40, 0.03, 0.1)], ((0, 3.1, 0), 15.0, -25))

if want("hut"):
    # the prefab hut that goes up wherever Krell does: 8 wide, 4.5 high, 6 deep, its door to +Z.  The game stretches it to size
    span((-4.7, -0.2, -3.6), (4.7, 6.4, 4.1))

    def shell(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        d = np.maximum(np.maximum(x - 3.8, z - 2.8), np.maximum(-0.1 - y, y - 4.3))
        d = np.maximum(d, (x + y - 7.6) * 0.72)
        d = np.maximum(d, (z + y - 6.75) * 0.72)
        rib = 0.09 * (np.abs(((Q[:, 0]) / 0.5) % 1.0 - 0.5) < 0.24) * (z > 2.6) + 0.09 * (np.abs(((Q[:, 2]) / 0.5) % 1.0 - 0.5) < 0.24) * (x > 3.6)
        d = d + rib * (y > 1.0) * (y < 3.7)
        d = np.maximum(d, -box(Q, (0, 1.35, 2.9), (0.95, 1.4, 0.4), 0.05))
        for u in (-2.45, 2.45):
            d = np.maximum(d, -box(Q, (u, 2.55, 2.85), (0.82, 0.42, 0.3), 0.08))
        for s in (-1, 1):
            d = np.maximum(d, -box(Q, (s * 3.85, 2.55, 0), (0.3, 0.42, 1.5), 0.08))
        return d * 0.85

    def yellow(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        post = np.maximum(np.maximum(np.abs(x - 3.75) - 0.24, np.abs(z - 2.75) - 0.24), np.maximum(-0.1 - y, y - 3.75))
        slope = cap(np.stack([x, y, z], axis=1), (3.75, 3.7, 2.75), (3.35, 4.3, 2.4), 0.2)
        eave = np.maximum(np.minimum(np.maximum(np.abs(x - 3.32) - 0.1, z - 2.5), np.maximum(np.abs(z - 2.42) - 0.1, x - 3.3)), np.abs(y - 4.32) - 0.12)
        frame = np.maximum(np.abs(rect2(Q[:, 0], y - 1.3, 1.12, 1.5)) - 0.14, np.abs(Q[:, 2] - 2.92) - 0.16)
        frame = np.maximum(frame, -0.1 - y)
        haz = np.maximum(skin(np.maximum(np.maximum(x - 3.84, z - 2.84), np.abs(y - 0.62) - 0.24), 0.02, 0.05), stripes(Q[:, 0] + Q[:, 2] + y, 0.75))
        haz = np.maximum(haz, np.abs(y - 0.62) - 0.24)
        return least(post, slope, eave, frame, haz)

    def dark(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        skirt = np.maximum(np.maximum(x - 3.95, z - 2.95), np.abs(y - 0.12) - 0.24)
        door = box(Q, (0, 1.3, 2.72), (0.95, 1.38, 0.08), 0.03)
        door = np.maximum(door, -np.maximum(np.abs(Q[:, 0]) - 0.03, 2.7 - Q[:, 2]))
        bars = least(*[box(Q, (u + e, 2.55, 2.82), (0.035, 0.42, 0.05), 0.01) for u in (-2.45, 2.45) for e in (-0.4, 0, 0.4)])
        ac = least(box(Q, (-1.9, 4.65, -0.6), (0.95, 0.42, 0.8), 0.08), box(Q, (1.5, 4.55, 0.9), (0.6, 0.3, 0.6), 0.08))
        fan = np.maximum(np.abs(np.hypot(Q[:, 0] + 1.9, Q[:, 2] + 0.6) - 0.55) - 0.07, np.abs(y - 5.08) - 0.07)
        blade_ = np.maximum(np.minimum(np.abs(Q[:, 0] + 1.9 + Q[:, 2] + 0.6), np.abs(Q[:, 0] + 1.9 - Q[:, 2] - 0.6)) - 0.08, np.maximum(np.hypot(Q[:, 0] + 1.9, Q[:, 2] + 0.6) - 0.55, np.abs(y - 5.06) - 0.03))
        ant = least(cap(Q, (2.7, 4.2, -1.8), (2.7, 6.1, -1.8), 0.045, 0.02), *[cap(Q, (2.4, h, -1.8), (3.0, h, -1.8), 0.025) for h in (5.3, 5.6, 5.85)])
        pipe = chain(Q, [(3.2, 0.4, -2.95), (3.2, 4.3, -2.95), (2.6, 4.75, -2.3), (0.4, 4.75, -2.0), (-1.0, 4.6, -1.4)], [0.12] * 5, 0.08)
        return least(skirt, door, bars, ac, fan, blade_, ant, pipe)

    def rect2(a, b, ha, hb):
        return np.maximum(np.abs(a) - ha, np.abs(b) - hb)

    def glow(Q):
        a = least(*[box(Q, (u, 2.55, 2.66), (0.8, 0.4, 0.05), 0.02) for u in (-2.45, 2.45)], *[box(Q, (s * 3.64, 2.55, 0), (0.05, 0.4, 1.46), 0.02) for s in (-1, 1)])
        return least(a, box(Q, (0, 3.12, 3.0), (0.5, 0.07, 0.1), 0.03))
    go("hut", [piece("plates_steel", shell, 2600, 0.055, 0.2), piece("paint_krell", yellow, 1900, 0.05, 0.18), piece("metal_iron", dark, 2000, 0.045, 0.16), piece("glow_cool", glow, 200, 0.05, 0.18), piece("glow_red", lambda Q: ball(Q, (2.7, 6.15, -1.8), 0.09), 40, 0.03, 0.1)], ((0, 2.5, 0), 17.0, -32), 1.2)

if want("toll_gate"):
    # a gate across a road that was free yesterday: a way through 7.6 wide along Z, 9 high, a booth in its left leg.  The boom is a part, hinged at x = -3.9
    span((-7.2, -0.2, -2.4), (7.2, 11.0, 2.6))

    def shell(Q):
        x, y, z = Q[:, 0], Q[:, 1], Q[:, 2]
        legs = least(*[np.maximum(np.maximum(np.abs(np.abs(x) - 5.4) - np.interp(y, [0, 1.0, 1.1, 6.6], [1.5, 1.5, 1.25, 1.1]), np.abs(z) - np.interp(y, [0, 1.0, 1.1, 6.6], [1.7, 1.7, 1.45, 1.2])), np.maximum(-0.2 - y, y - 6.7))])
        legs = np.maximum(legs, -box(Q, (-4.2, 2.3, 0), (0.5, 0.75, 0.95), 0.08))
        legs = np.maximum(legs, -box(Q, (-5.4, 2.3, 1.5), (0.8, 0.7, 0.5), 0.08))
        beam = box(Q, (0, 7.4, 0), (6.6, 0.75, 1.15), 0.2)
        return np.maximum(least(legs, beam), -box(Q, (0, 7.4, 1.2), (4.9, 0.5, 0.2), 0.05))

    def yellow(Q):
        x, y, z = np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])
        foot = np.maximum(np.maximum(np.abs(x - 5.4) - 1.6, z - 1.8), np.abs(y - 0.55) - 0.42)
        foot = np.maximum(foot, stripes(Q[:, 0] + Q[:, 2] + y, 0.95))
        caps = np.maximum(np.maximum(np.abs(x - 5.4) - 1.3, z - 1.4), np.abs(y - 6.55) - 0.16)
        rim = np.maximum(np.abs(np.maximum(x - 5.0, np.abs(y - 7.4) - 0.6)) - 0.1, np.abs(Q[:, 2] - 1.18) - 0.12)
        sill = box(Q, (-4.0, 1.5, 0), (0.35, 0.08, 1.05), 0.03)
        crown = np.maximum(np.maximum(x - np.interp(y, [8.1, 9.2], [2.4, 1.5]), z - 0.7), np.maximum(8.1 - y, y - 9.2))
        return least(foot, caps, rim, sill, crown)

    def dark(Q):
        x = Q[:, 0]
        sign = box(Q, (0, 7.4, 1.05), (4.9, 0.5, 0.1), 0.03)
        lamps = least(*[box(Q, (u, 8.3, 1.0), (0.32, 0.22, 0.28), 0.06) for u in (-4.6, 4.6)], *[cap(Q, (u, 7.9, 0.7), (u, 8.3, 0.9), 0.07) for u in (-4.6, 4.6)])
        cams = least(box(Q, (5.0, 5.4, 1.5), (0.2, 0.16, 0.4), 0.05), cap(Q, (5.0, 5.4, 1.2), (5.0, 5.8, 0.9), 0.06))
        horn = least(cap(Q, (0, 9.1, 0), (0, 9.9, 0), 0.09), cap(Q, (0, 9.8, 0.0), (0, 9.8, 0.75), 0.08, 0.34), cap(Q, (0, 9.8, 0.0), (0, 9.8, -0.75), 0.08, 0.34))
        slots = least(*[box(Q, (5.4, 1.7 + k * 0.45, 1.42), (0.75, 0.08, 0.1), 0.02) for k in range(6)])
        return least(sign, lamps, cams, horn, slots, ladder(Q, 6.62, 0.0, 0.0, 6.6))

    def glow(Q):
        return least(box(Q, (-5.4, 2.3, 0.6), (0.72, 0.62, 0.12), 0.03), *[box(Q, (u, 8.3, 1.3), (0.25, 0.16, 0.04), 0.02) for u in (-4.6, 4.6)], box(Q, (-4.6, 2.3, 0), (0.06, 0.66, 0.86), 0.02))

    def boom(Q):
        d = box(Q, (0.35, 1.25, 1.95), (3.95, 0.13, 0.08), 0.04)
        return np.maximum(d, stripes(Q[:, 0] + Q[:, 1], 1.1)), np.maximum(d, -stripes(Q[:, 0] + Q[:, 1], 1.1)), least(box(Q, (-3.95, 1.2, 1.95), (0.3, 0.42, 0.24), 0.06), box(Q, (-4.45, 1.2, 1.95), (0.35, 0.28, 0.3), 0.05))
    t = Thing("toll_gate")
    t.part("body", (0, 0, 0), [piece("plates_steel", shell, 4200, 0.07, 0.17), piece("paint_krell", yellow, 2600, 0.06, 0.15), piece("metal_iron", dark, 2400, 0.05, 0.14), piece("glow_warm", glow, 500, 0.04, 0.1), piece("glow_red", lambda Q: least(ball(Q, (0, 10.0, 0), 0.16), ball(Q, (5.0, 5.4, 1.9), 0.09)), 80, 0.04, 0.14)])
    g_ = G(-3.95, 1.25, 1.95)
    bp = [piece("paint_red", lambda Q: boom(Q)[0], 260, 0.045, 0.16), piece("paint_krell", lambda Q: boom(Q)[1], 260, 0.045, 0.16), piece("metal_iron", lambda Q: boom(Q)[2], 200, 0.05, 0.18)]
    t.part("boom", (-3.95, 1.25, 1.95), [([p - g_ for p in v], f, m) for v, f, m in bp])
    t.save(OUT, PREV, samples=20, distance=1.4, view=((0, 5.0, 0), 25.0, -28))

if want("drill_rig"):
    # a derrick 18 high on a decked base 11 across, with a winch, mud tanks and a rack of pipe.  The bit hangs through the deck: a part, pivot at y = 6
    span((-6.6, -0.6, -6.6), (6.6, 19.6, 6.6))

    def yellow(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        y = Q[:, 1]
        w = lambda h: np.interp(h, [1.0, 17.0], [3.1, 0.95])
        legs = cap(m, (3.1, 1.0, 3.1), (0.95, 17.0, 0.95), 0.22, 0.16)
        out = [legs]
        hs = [1.2, 4.6, 7.8, 10.8, 13.4, 15.6, 17.0]
        for i, h in enumerate(hs[1:]):
            out.append(np.maximum(np.abs(np.maximum(m[:, 0], m[:, 2]) - w(h)) - 0.1, np.abs(y - h) - 0.1))
        for h0, h1 in zip(hs[:-1], hs[1:]):
            a, b = w(h0), w(h1)
            out.append(cap(Q * [1, 1, 1], (-a, h0, a), (b, h1, b), 0.08))
            out.append(cap(Q, (a, h0, -a), (-b, h1, -b), 0.08))
            out.append(cap(Q, (a, h0, a), (b, h1, -b), 0.08))
            out.append(cap(Q, (-a, h0, -a), (-b, h1, b), 0.08))
        return least(*out)

    def deck(Q):
        t = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        d = np.maximum(np.maximum(t[:, 0], t[:, 2]) - 5.4, (t[:, 0] + t[:, 2] - 9.0) * 0.72)
        d = np.maximum(d, np.abs(Q[:, 1] - 0.45) - 0.55)
        return np.maximum(d, 1.7 - np.hypot(Q[:, 0], Q[:, 2]))

    def stripe(Q):
        t = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        e = np.maximum(np.maximum(t[:, 0], t[:, 2]) - 5.4, (t[:, 0] + t[:, 2] - 9.0) * 0.72)
        band = np.maximum(np.abs(e) - 0.08, np.abs(Q[:, 1] - 0.62) - 0.26)
        band = np.maximum(band, stripes(Q[:, 0] + Q[:, 2] + Q[:, 1], 1.0))
        ring = np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 2]) - 1.8) - 0.16, np.abs(Q[:, 1] - 1.06) - 0.14)
        return least(band, ring)

    def kit(Q):
        out = []
        crown = box(Q, (0, 17.4, 0), (1.35, 0.45, 1.35), 0.12)
        shv = np.maximum(np.abs(np.hypot(Q[:, 1] - 18.2, Q[:, 0]) - 0.6) - 0.16, np.abs(np.abs(Q[:, 2]) - 0.4) - 0.12)
        out += [crown, shv]
        dr = np.maximum(np.hypot(Q[:, 1] - 1.75, Q[:, 2] - 4.0) - 0.62, np.abs(Q[:, 0]) - 0.9)
        fl = np.maximum(np.hypot(Q[:, 1] - 1.75, Q[:, 2] - 4.0) - 0.85, np.abs(np.abs(Q[:, 0]) - 0.95) - 0.08)
        out += [dr, fl, box(Q, (1.75, 1.6, 4.0), (0.62, 0.6, 0.55), 0.08)]
        for k in range(5):
            out.append(np.maximum(np.hypot(Q[:, 1] - 1.2 - (k % 2) * 0.26, Q[:, 0] + 4.55 - k * 0.16) - 0.13, np.abs(Q[:, 2] + 0.2) - 3.0))
        out.append(ladder(np.stack([Q[:, 2], Q[:, 1], Q[:, 0]], axis=1), 0.0, 3.3, 1.0, 4.4))
        cable = [cap(Q, (0, 2.2, 3.7), (0, 18.1, 0.5), 0.045), cap(Q, (0, 18.0, -0.5), (0, 13.6, 0), 0.045), box(Q, (0, 13.2, 0), (0.42, 0.55, 0.34), 0.1)]
        return least(*out, *cable)

    def tanks(Q):
        out = []
        for z in (-1.7, 0.3, 2.3):
            r = np.hypot(Q[:, 0] - 4.5, Q[:, 2] - z)
            out.append(np.maximum(r - 0.8, np.abs(Q[:, 1] - 2.0) - 1.05))
            out.append(ell(Q, (4.5, 3.05, z), (0.8, 0.35, 0.8)))
        out.append(chain(Q, [(4.5, 3.4, -1.7), (4.5, 3.75, -0.7), (4.5, 3.75, 1.6), (4.5, 3.4, 2.3)], [0.1] * 4, 0.1))
        return least(*out)

    def bit(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        a = np.arctan2(Q[:, 0], Q[:, 2])
        y = Q[:, 1]
        shaft = np.maximum(r - 0.3, np.maximum(1.0 - y, y - 12.8))
        ph = ((y * 0.9 + a / math.tau * 1.0) % 1.0) - 0.5
        aug = np.maximum(np.maximum(np.abs(ph) - 0.11, r - np.interp(y, [-0.3, 1.0, 7.5, 8.2], [0.5, 1.35, 1.35, 0.4])), np.maximum(-0.3 - y, y - 8.0))
        tip = np.maximum(r - np.interp(y, [-0.5, 1.2], [0.05, 0.85]), np.maximum(-0.5 - y, y - 1.2))
        col = np.maximum(r - 0.55, np.abs(y - 12.4) - 0.3)
        return least(shaft, aug * 0.7, tip, col)
    t = Thing("drill_rig")
    t.part("body", (0, 0, 0), [piece("paint_krell", yellow, 4200, 0.08, 0.3), piece("plates_steel", deck, 500, 0.12, 0.45), piece("paint_krell", stripe, 700, 0.07, 0.26), piece("metal_iron", kit, 3000, 0.07, 0.25), piece("rust_pipe", tanks, 900, 0.08, 0.3), piece("glow_red", lambda Q: ball(Q, (0, 18.95, 0), 0.24), 80, 0.06, 0.2), piece("glow_warm", lambda Q: least(*[ball(Q, (s * 2.4, 4.9, 2.4), 0.2) for s in (-1, 1)]), 100, 0.05, 0.18)])
    g_ = G(0, 6.0, 0)
    t.part("bit", (0, 6.0, 0), [([p - g_ for p in v], f, m) for v, f, m in [piece("metal_iron", bit, 2200, 0.07, 0.25)]])
    t.save(OUT, PREV, samples=20, distance=1.8, view=((0, 8.6, 0), 38.0, -30))
