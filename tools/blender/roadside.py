"""Sculpted roadside things that replace plainer ones in assets/models/dress: a hover truck, a crashed pod and a butterfly.
Sizes match SOLID in scripts/world/dressing.gd.

Run:  python roadside.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, piece, span, studs, sym, worn  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(hull_wreck=((0.36, 0.35, 0.36), 0.55, 0.5), paint_body=((0.92, 0.7, 0.2), 0.42, 0.2), dark_trim=((0.09, 0.09, 0.11), 0.6, 0.2), metal_frame=((0.42, 0.44, 0.48), 0.4, 0.75), wood_end=((0.6, 0.42, 0.24), 0.8, 0), glow_cool=((0.45, 0.9, 1.0), 0.3, 0, 2.2), glow_lamp=((1.0, 0.88, 0.62), 0.3, 0, 2.2),
      plain_char=((0.06, 0.05, 0.05), 0.95, 0), glow_hot=((1.0, 0.45, 0.15), 0.3, 0, 2.5), steel_edge=((0.62, 0.64, 0.68), 0.35, 0.85), rock_grey=((0.45, 0.42, 0.4), 0.95, 0), canvas_net=((0.62, 0.55, 0.42), 0.95, 0))


def want(n):
    return not ONLY or n in ONLY


def put(name, parts, view, distance=0.35):
    t = Thing(name)
    t.part(name, (0, 0, 0), parts)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


if want("hover_truck"):
    # a stubby pick-up on four hover pads: round cab, big bumper, open bed with a crate and a rolled tarp
    span((-1.2, 0.0, -1.6), (1.2, 2.2, 1.7))

    def shell(Q):
        m = sym(Q)
        chassis = box(Q, (0, 0.62, -0.05), (0.70, 0.20, 1.18), 0.14)
        hood = smin(box(Q, (0, 0.86, 0.86), (0.60, 0.20, 0.36), 0.15), ell(Q, (0, 0.92, 0.80), (0.58, 0.20, 0.44)), 0.08)
        cab = smax(box(Q, (0, 1.22, 0.24), (0.60, 0.42, 0.42), 0.20), (Q[:, 2] - 0.66 + 0.55 * (Q[:, 1] - 1.0)) * 0.88, 0.08)
        d = smin(smin(chassis, hood, 0.10), cab, 0.08)
        arch = np.min(np.stack([ell(m, (0.70, 0.58, z), (0.22, 0.30, 0.40)) for z in (0.82, -0.82)]), axis=0)
        d = smin(d, arch, 0.06)
        bed = smax(box(Q, (0, 0.92, -0.72), (0.66, 0.24, 0.50), 0.06), -box(Q, (0, 1.10, -0.72), (0.57, 0.28, 0.42), 0.05), 0.02)
        d = np.minimum(d, bed)
        for z in (0.62, -0.20):
            d = groove(d, np.where(Q[:, 1] < 1.35, np.abs(Q[:, 2] - z), 9.0), 0.010, 0.018)
        win = np.min(np.stack([box(m, (0.60, 1.32, 0.18), (0.10, 0.16, 0.24), 0.05), box(Q, (0, 1.30, 0.56), (0.46, 0.17, 0.14), 0.05), box(Q, (0, 1.36, -0.18), (0.40, 0.13, 0.10), 0.04)]), axis=0)
        return smax(d, -win, 0.02)

    def glass(Q):
        cab = smax(box(Q, (0, 1.22, 0.24), (0.555, 0.38, 0.375), 0.18), (Q[:, 2] - 0.62 + 0.55 * (Q[:, 1] - 1.0)) * 0.88, 0.08)
        return np.maximum(cab, 1.10 - Q[:, 1])

    def metal(Q):
        m = sym(Q)
        bump = np.minimum(chain(m, [(0, 0.52, 1.30), (0.52, 0.54, 1.27), (0.76, 0.58, 1.02)], [0.075, 0.075, 0.055], 0.03), chain(m, [(0, 0.76, 1.29), (0.34, 0.76, 1.27)], [0.035] * 2, 0.01))
        grille = np.min(np.stack([box(Q, (x, 0.80, 1.215), (0.022, 0.10, 0.03), 0.01) for x in np.linspace(-0.27, 0.27, 7)]), axis=0)
        rack = np.min(np.stack([cap(Q, (-0.52, 1.70, z), (0.52, 1.70, z), 0.026) for z in (0.02, 0.38)] + [cap(m, (0.50, 1.70, -0.06), (0.50, 1.70, 0.46), 0.026)] + [cap(m, (0.50, 1.60, z), (0.50, 1.70, z), 0.022) for z in (0.0, 0.40)]), axis=0)
        pads = np.min(np.stack([np.minimum(hoop(m, (0.72, 0.36, z), Y, 0.23, 0.06, 0.09), cap(m, (0.70, 0.40, z), (0.66, 0.62, z), 0.09)) for z in (0.82, -0.82)]), axis=0)
        ant = cap(Q, (-0.48, 1.55, -0.10), (-0.56, 1.98, -0.26), 0.014, 0.006)
        pipe = chain(Q, [(0.50, 0.85, -0.22), (0.62, 1.10, -0.26), (0.62, 1.62, -0.27)], [0.05] * 3, 0.02)
        lamp = np.min(np.stack([hoop(m, (0.44, 0.90, 1.18), Z, 0.105, 0.026, 0.045), hoop(m, (0.18, 1.745, 0.42), Z, 0.07, 0.018, 0.03)]), axis=0)
        return np.min(np.stack([bump, grille, rack, pads, ant, pipe, lamp]), axis=0)

    def load(Q):
        a = 0.28
        ax = [V(math.cos(a), 0, math.sin(a)), Y, V(-math.sin(a), 0, math.cos(a))]
        c = box(Q, (0.20, 1.10, -0.66), (0.25, 0.22, 0.24), 0.03, ax)
        c = smax(c, -np.minimum(box(Q, (0.20, 1.10, -0.66), (0.19, 0.16, 0.30), 0.02, ax), box(Q, (0.20, 1.10, -0.66), (0.30, 0.16, 0.18), 0.02, ax)) - 0.0, 0.01)
        return np.minimum(c, box(Q, (0.20, 1.10, -0.66), (0.225, 0.20, 0.215), 0.02, ax))
    put("hover_truck", [piece("paint_body", shell, 3400, 0.028, 0.1), piece("dark_trim", lambda Q: np.minimum(glass(Q), box(Q, (0, 0.80, 1.17), (0.32, 0.12, 0.03), 0.02)), 700, 0.032, 0.1), piece("metal_frame", metal, 3200, 0.020, 0.07), piece("wood_end", load, 900, 0.022, 0.08),
                        piece("canvas_net", lambda Q: smax(np.minimum(cap(Q, (-0.46, 1.06, -1.05), (-0.46, 1.06, -0.40), 0.13), cap(Q, (-0.24, 1.02, -1.02), (-0.22, 1.02, -0.44), 0.11)) + 0.012 * np.sin(Q[:, 2] * 22), 0.6 - Q[:, 1], 0.01), 500, 0.026, 0.08),
                        piece("glow_cool", lambda Q: np.min(np.stack([disc(sym(Q), (0.72, 0.30, z), Y, 0.20, 0.035, 0.01) for z in (0.82, -0.82)] + [box(sym(Q), (0.56, 0.78, -1.235), (0.07, 0.05, 0.02), 0.01)]), axis=0), 260, 0.024, 0.07), piece("glow_lamp", lambda Q: np.minimum(disc(sym(Q), (0.44, 0.90, 1.175), Z, 0.09, 0.035, 0.01), disc(sym(Q), (0.18, 1.745, 0.415), Z, 0.058, 0.02, 0.01)), 260, 0.018, 0.05)], ((0, 0.95, 0), 6.4, -32))

if want("wreck_pod"):
    # an escape pod that came in hard: nose dug in, hatch blown, one fin gone, still warm inside
    span((-3.6, -0.9, -3.6), (4.6, 3.0, 3.8))
    A = V(0.42, 0.20, -0.88) / np.linalg.norm(V(0.42, 0.20, -0.88))
    S1 = np.cross(A, Y) / np.linalg.norm(np.cross(A, Y))
    U1 = np.cross(S1, A)
    O = V(0.1, 0.62, 0.0)

    def loc(Q):
        q = Q - O
        return np.stack([q @ S1, q @ U1, q @ A], axis=1)

    def shell(Q):
        q = loc(Q)
        r = np.hypot(q[:, 0], q[:, 1])
        R = np.interp(q[:, 2], [-2.6, -2.0, -0.8, 0.8, 1.8, 2.1], [0.35, 0.90, 1.22, 1.24, 1.02, 0.86])
        d = smax((r - R) * 0.85, np.maximum(-2.6 - q[:, 2], q[:, 2] - 2.1), 0.12)
        for z in (-1.35, -0.2, 1.05):
            d = groove(d, np.abs(q[:, 2] - z), 0.035, 0.06)
        a = np.arctan2(q[:, 1], q[:, 0])
        d = groove(d, np.abs(((a / math.tau * 8) % 1.0) - 0.5) * math.tau / 8 * r, 0.03, 0.045)
        d = d + 0.16 * np.clip(noise(Q, 0.9) + 0.1, 0, 1) * np.clip((-0.5 - q[:, 2]) * 1.2, 0, 1)
        hole = ell(q, (-0.35, 1.05, 0.35), (0.62, 0.80, 0.78)) + 0.05 * noise(Q, 3.0)
        d = smax(d, -hole, 0.03)
        for x, z in ((0.92, -0.75), (-0.98, 1.4)):
            c = V(x, 0.62, z)
            d = smax(d, -disc(q, c, (x, 0.62, 0), 0.24, 0.22, 0.05), 0.03)
        fin, _ = blade(q, [(-1.0, 0.2, 1.5), (-1.75, 0.35, 1.9), (-2.35, 0.55, 2.35)], [0.55, 0.42, 0.18], [0.07, 0.06, 0.03], A)
        stub, _ = blade(q, [(1.0, 0.2, 1.5), (1.45, 0.3, 1.75)], [0.55, 0.45], [0.07, 0.06], A)
        stub = smax(stub, q[:, 0] - 1.40 - 0.2 * noise(Q, 3), 0.02)
        return np.min(np.stack([d, fin, stub]), axis=0)

    def paint_(Q):
        q = loc(Q)
        r = np.hypot(q[:, 0], q[:, 1])
        R = np.interp(q[:, 2], [-2.6, -2.0, -0.8, 0.8, 1.8, 2.1], [0.35, 0.90, 1.22, 1.24, 1.02, 0.86])
        hole = ell(q, (-0.35, 1.05, 0.35), (0.70, 0.70, 0.86)) + 0.10 * noise(Q, 4.0)
        band = np.maximum(np.maximum(np.abs(r - R) - 0.035, np.abs(q[:, 2] - 0.42) - 0.30), -hole)
        return smax(band, (0.10 - noise(Q, 2.2)) * 0.25 - 0.06, 0.01)

    def metal(Q):
        q = loc(Q)
        bell = smax(np.abs(np.hypot(q[:, 0], q[:, 1]) - np.interp(q[:, 2], [2.0, 2.7], [0.45, 0.72])) - 0.05, np.maximum(2.0 - q[:, 2], q[:, 2] - 2.7), 0.02)
        ribs = np.min(np.stack([hoop(q, (0, 0, z), Z, r, 0.05, 0.08) for z, r in ((2.05, 0.9), (1.78, 1.03))] + [hoop(q, V(x, 0.62, z) * V(1.0, 1.0, 1.0), (x, 0.62, 0), 0.25, 0.045, 0.07) for x, z in ((0.92, -0.75), (-0.98, 1.4))]), axis=0)
        hatch = box(Q, (1.95, 0.12, 1.75), (0.55, 0.06, 0.66), 0.05, [V(0.94, 0.22, 0.26), V(-0.24, 0.97, 0.06), V(-0.24, -0.12, 0.96)])
        hatch = np.minimum(smax(hatch, -box(Q, (1.95, 0.20, 1.75), (0.28, 0.12, 0.30), 0.05), 0.02), hoop(Q, (1.95, 0.24, 1.75), Y, 0.16, 0.025))
        strut = np.minimum(cap(Q, (-1.75, -0.2, 0.9), (-0.95, 0.75, 0.45), 0.06), cap(q, (0.3, 0.9, -0.4), (0.9, 1.75, -0.7), 0.035, 0.01))
        return np.min(np.stack([bell, ribs, hatch, strut]), axis=0)

    def rock_(Q):
        d = np.full(len(Q), 1e9)
        for k in range(11):
            a = 1.9 + (k - 5) * 0.34
            r = 1.75 + 0.35 * ((k * 7) % 3)
            s = 0.17 + 0.075 * ((k * 5) % 4)
            c = (-0.95 + r * math.cos(a), -0.05, 1.75 + r * math.sin(a) * 0.62)
            d = np.minimum(d, box(Q, c, (s, s * 0.72, s * 0.85), 0.10, [V(math.cos(a), 0.2, math.sin(a)), Y, V(-math.sin(a), 0, math.cos(a))]))
        return d + 0.09 * noise(Q, 2.2)
    put("wreck_pod", [piece("hull_wreck", shell, 3600, 0.055, 0.2), piece("paint_body", paint_, 700, 0.05, 0.16), piece("steel_edge", metal, 1800, 0.036, 0.13), piece("rock_grey", rock_, 1400, 0.07, 0.2), piece("plain_char", lambda Q: ell(loc(Q), (-0.2, 0.25, 0.2), (0.95, 0.85, 1.4)), 300, 0.10, 0.25),
                      piece("glow_hot", lambda Q: np.minimum(np.minimum(disc(loc(Q), (0, 0, 2.15), Z, 0.42, 0.05, 0.02), disc(loc(Q), (0.84, 0.57, -0.75), (0.92, 0.62, 0), 0.20, 0.04, 0.02)), np.min(np.stack([ell(loc(Q), (-0.55 + 0.3 * k, 1.0, 0.1 + 0.25 * k), (0.10, 0.10, 0.10)) for k in range(3)]), axis=0)), 260, 0.05, 0.12)], ((0.3, 0.7, 0), 13.0, -40), 0.6)
