"""Sculpts the small wildlife (assets/models/dress: hopper, bird, crab, flutter). The part names and hinges are the ones that
scripts/world/wildlife.gd flaps and hops.

Run:  python critters.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, piece, span, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(feather_a=((0.2, 0.55, 0.85), 0.7, 0), feather_b=((0.95, 0.93, 0.88), 0.7, 0), paint_body=((0.95, 0.6, 0.15), 0.5, 0), skin_a=((0.78, 0.6, 0.4), 0.85, 0), skin_b=((0.96, 0.9, 0.78), 0.85, 0), enamel_eye=((0.03, 0.03, 0.04), 0.12, 0), enamel_glint=((1, 1, 1), 0.1, 0),
      chitin_a=((0.85, 0.35, 0.25), 0.35, 0), glow_cool=((0.45, 0.9, 1.0), 0.3, 0, 1.6), dark_trim=((0.06, 0.06, 0.08), 0.6, 0))


def want(n):
    return not ONLY or n in ONLY


def move(ps, at):
    d = G(*at)
    return [([p - d for p in v], f, m) for v, f, m in ps]


def split(name, parts, view):
    t = Thing(name)
    for n, at, ps, par in parts:
        t.part(n, at, move(ps, at), par)
    t.save(OUT, PREV, samples=20, distance=0.12, view=view)


def eyes(x, y, z, r, out=0.75):
    """Two glossy eyes with a glint in each."""
    return [piece("enamel_eye", lambda Q: ell(sym(Q), (x, y, z), (r * out, r, r * out)), 260, r * 0.16, r * 0.5), piece("enamel_glint", lambda Q: ball(sym(Q), (x + r * 0.42, y + r * 0.42, z + r * 0.52), r * 0.24), 60, r * 0.08, r * 0.2)]


if want("hopper"):
    span((-0.45, -0.1, -0.5), (0.45, 1.05, 0.55))

    def fur(Q):
        m = sym(Q)
        d = smin(ell(Q, (0, 0.235, -0.06), (0.185, 0.185, 0.235)), ell(Q, (0, 0.25, 0.10), (0.145, 0.165, 0.15)), 0.06)
        d = smin(d, ell(Q, (0, 0.455, 0.185), (0.155, 0.145, 0.150)), 0.045)
        d = smin(d, ell(m, (0.085, 0.405, 0.255), (0.070, 0.062, 0.060)), 0.03)
        d = smin(d, ell(m, (0.075, 0.055, 0.175), (0.045, 0.050, 0.075)), 0.03)
        ear, _ = blade(m, [(0.065, 0.56, 0.155), (0.105, 0.72, 0.100), (0.135, 0.88, 0.010), (0.140, 0.955, -0.035)], [0.042, 0.062, 0.050, 0.012], [0.024, 0.022, 0.018, 0.010], (1, 0, 0.35))
        ear = smax(ear, -blade(m + V(0, 0, -0.022), [(0.066, 0.58, 0.160), (0.105, 0.72, 0.105), (0.133, 0.87, 0.018)], [0.022, 0.040, 0.026], [0.018, 0.018, 0.014], (1, 0, 0.35))[0], 0.008)
        d = smin(d, ear, 0.02)
        return d + 0.0035 * noise(Q, 26)

    def pale(Q):
        m = sym(Q)
        d = np.minimum(ell(Q, (0, 0.215, 0.075), (0.120, 0.140, 0.195)), ell(m, (0.035, 0.400, 0.305), (0.050, 0.042, 0.042)))
        tail = ball(Q, (0, 0.265, -0.315), 0.072) + 0.012 * noise(Q, 22)
        return np.min(np.stack([d, tail]), axis=0) + 0.003 * noise(Q, 26)
    leg = lambda s: [piece("skin_a", lambda Q: smin(ell(Q, (0.150 * s, 0.170, -0.090), (0.075, 0.125, 0.130)), ell(Q, (0.155 * s, 0.045, -0.015), (0.050, 0.042, 0.130)), 0.035) + 0.003 * noise(Q, 26), 500, 0.013, 0.05)]
    split("hopper", [("body", (0, 0, 0), [piece("skin_a", fur, 2600, 0.0105, 0.05), piece("skin_b", pale, 900, 0.012, 0.05), piece("enamel_eye", lambda Q: ell(Q, (0, 0.425, 0.343), (0.020, 0.014, 0.014)), 60, 0.005, 0.015)] + eyes(0.108, 0.485, 0.285, 0.036), None),
                     ("leg_l", (0.15, 0.17, -0.08), leg(1), "body"), ("leg_r", (-0.15, 0.17, -0.08), leg(-1), "body")], ((0, 0.45, 0), 2.5, -30))

if want("bird"):
    span((-0.95, -0.35, -0.75), (0.95, 0.45, 0.65))

    def back(Q):
        m = sym(Q)
        d = smin(ell(Q, (0, 0.0, -0.02), (0.125, 0.125, 0.255)), ell(Q, (0, 0.100, 0.245), (0.098, 0.098, 0.112)), 0.06)
        crest, _ = blade(Q, [(0, 0.18, 0.27), (0, 0.255, 0.17), (0, 0.285, 0.05)], [0.045, 0.040, 0.006], [0.016, 0.014, 0.005], (0, 1, 0.6))
        tail = np.min(np.stack([blade(Q, [(0.012 * k, 0.0, -0.20), (0.045 * k, 0.012, -0.40), (0.085 * k, 0.03, -0.585 + 0.03 * abs(k))], [0.035, 0.040, 0.016], [0.014, 0.010, 0.006], X)[0] for k in (-1.6, -0.8, 0, 0.8, 1.6)]), axis=0)
        return np.minimum(smin(d, crest, 0.02), smin(d, tail, 0.03))

    def pale(Q):
        return smin(ell(Q, (0, -0.030, 0.045), (0.105, 0.112, 0.205)), ell(Q, (0, 0.062, 0.270), (0.076, 0.070, 0.090)), 0.04)

    def wing(s):
        def f(Q):
            q = Q * V(s, 1, 1)
            arm, _ = blade(q, [(0.05, 0.05, 0.06), (0.36, 0.085, 0.10), (0.62, 0.065, 0.0)], [0.115, 0.095, 0.045], [0.022, 0.018, 0.012], Z)
            fan = np.full(len(Q), 1e9)
            for k in range(8):
                t = k / 7.0
                a, b = V(0.12 + 0.46 * t, 0.055, -0.01), V(0.16 + 0.70 * t, 0.045 - 0.01 * t, -0.27 + 0.05 * abs(t - 0.4))
                fan = np.minimum(fan, blade(q, [tuple(a), tuple((a + b) / 2), tuple(b)], [0.045, 0.050, 0.020], [0.011, 0.009, 0.005], (1, 0, 0.3))[0])
            return smin(arm, fan, 0.012)
        return f
    tips = lambda s: (lambda Q: smax(wing(s)(Q) - 0.0035, 0.55 - Q[:, 0] * s + 0.3 * Q[:, 2], 0.004))
    split("bird", [("body", (0, 0, 0), [piece("feather_a", back, 2200, 0.0105, 0.05), piece("feather_b", pale, 500, 0.013, 0.05), piece("paint_body", lambda Q: np.minimum(cap(Q, (0, 0.085, 0.335), (0, 0.055, 0.475), 0.036, 0.004), np.min(np.stack([cap(sym(Q), (0.045, -0.12, -0.04), (0.045, -0.155, -0.18), 0.010, 0.006)]), axis=0)), 260, 0.008, 0.03)] + eyes(0.074, 0.128, 0.300, 0.026), None),
                   ("wing_l", (0.08, 0.05, 0.05), [piece("feather_a", wing(1), 1000, 0.0085, 0.04), piece("feather_b", tips(1), 400, 0.0085, 0.04)], "body"), ("wing_r", (-0.08, 0.05, 0.05), [piece("feather_a", wing(-1), 1000, 0.0085, 0.04), piece("feather_b", tips(-1), 400, 0.0085, 0.04)], "body")], ((0, 0, 0), 2.6, -30))

if want("crab"):
    span((-0.75, -0.08, -0.45), (0.75, 0.55, 0.65))

    def shell(Q):
        m = sym(Q)
        d = smax(ell(Q, (0, 0.185, 0), (0.305, 0.140, 0.225)), 0.150 - Q[:, 1], 0.03)
        spikes = np.min(np.stack([cap(m, (0.27 * math.cos(a), 0.19, 0.20 * math.sin(a)), (0.355 * math.cos(a), 0.205, 0.265 * math.sin(a)), 0.030, 0.006) for a in (-0.75, -0.3, 0.15, 0.6)]), axis=0)
        d = smin(d, spikes, 0.02)
        d = smax(d, -np.min(np.stack([ball(m, (x, 0.32, z), 0.030) for x, z in ((0.09, 0.02), (0.16, -0.08), (0.05, -0.11))]), axis=0), 0.01)
        stalk = cap(m, (0.085, 0.27, 0.155), (0.105, 0.385, 0.195), 0.018)
        arm = chain(m, [(0.24, 0.17, 0.12), (0.40, 0.215, 0.22), (0.345, 0.240, 0.34)], [0.042, 0.036, 0.044], 0.02)
        claw = ell(m, (0.300, 0.255, 0.425), (0.085, 0.066, 0.110))
        claw = smax(claw, -box(m, (0.255, 0.265, 0.500), (0.030, 0.10, 0.075), 0.01, [V(0.9, 0, 0.43), Y, V(-0.43, 0, 0.9)]), 0.01)
        thumb, _ = blade(m, [(0.215, 0.250, 0.400), (0.185, 0.255, 0.475), (0.215, 0.258, 0.540)], [0.026, 0.026, 0.006], [0.026, 0.022, 0.006], Y)
        return np.min(np.stack([d, stalk, arm, smin(claw, thumb, 0.01)]), axis=0)

    def legs(s):
        return [piece("chitin_a", lambda Q: np.min(np.stack([chain(Q * V(s, 1, 1), [(0.20, 0.155, z), (0.40, 0.255, z * 1.8), (0.53, 0.0, z * 2.4)], [0.026, 0.024, 0.006], 0.01) for z in (-0.12, -0.03, 0.06)]), axis=0), 500, 0.010, 0.04)]
    split("crab", [("body", (0, 0, 0), [piece("chitin_a", shell, 2600, 0.0115, 0.05), piece("skin_b", lambda Q: ell(Q, (0, 0.145, 0.015), (0.262, 0.075, 0.195)), 400, 0.016, 0.06)] + eyes(0.107, 0.402, 0.202, 0.036, 0.95), None),
                   ("leg_l", (0.2, 0.16, 0), legs(1), "body"), ("leg_r", (-0.2, 0.16, 0), legs(-1), "body")], ((0, 0.2, 0), 2.1, -25))

if want("flutter"):
    span((-0.30, -0.05, -0.24), (0.30, 0.06, 0.26))

    def shape(Q, s, grow=0.0):
        q = Q * V(s, 1, 1)
        up = ell(np.stack([q[:, 0] * 0.86 + (q[:, 2]) * -0.5, q[:, 1] * 0, q[:, 0] * 0.5 + q[:, 2] * 0.86], axis=1), (0.075, 0, 0.115), (0.075, 1, 0.115))
        lo = ell(np.stack([q[:, 0] * 0.80 + q[:, 2] * 0.6, q[:, 1] * 0, -q[:, 0] * 0.6 + q[:, 2] * 0.80], axis=1), (0.045, 0, -0.105), (0.058, 1, 0.082))
        return np.maximum(smin(up, lo, 0.012), 0.004 - q[:, 0]) - grow

    def rim(s):
        def f(Q):
            q = Q * V(s, 1, 1)
            d = np.maximum(np.abs(shape(Q, s) + 0.010) - 0.010, np.abs(Q[:, 1]) - 0.0045)
            veins = np.min(np.stack([cap(q * V(1, 0, 1), (0.004, 0, 0.0), e, 0.0042, 0.003) for e in ((0.13, 0, 0.15), (0.165, 0, 0.085), (0.12, 0, -0.045), (0.075, 0, -0.12))]), axis=0)
            return np.minimum(d, np.maximum(np.maximum(veins, shape(Q, s)), np.abs(Q[:, 1]) - 0.0042))
        return f
    pane = lambda s: [piece("glow_cool", lambda Q: np.maximum(shape(Q, s), np.abs(Q[:, 1]) - 0.0026), 200, 0.0045, 0.02), piece("dark_trim", rim(s), 700, 0.0042, 0.015)]
    split("flutter", [("body", (0, 0, 0), [piece("dark_trim", lambda Q: np.min(np.stack([chain(Q, [(0, 0.004, 0.075), (0, 0.004, 0.02), (0, -0.002, -0.12)], [0.013, 0.017, 0.007], 0.01), ball(Q, (0, 0.010, 0.092), 0.016), chain(sym(Q), [(0.006, 0.02, 0.10), (0.03, 0.045, 0.15), (0.05, 0.045, 0.175)], [0.0032, 0.003, 0.0055], 0.002)]), axis=0), 400, 0.0042, 0.015)], None),
                      ("wing_l", (0.005, 0, 0), pane(1), "body"), ("wing_r", (-0.005, 0, 0), pane(-1), "body")], ((0, 0, 0), 0.75, -30))
