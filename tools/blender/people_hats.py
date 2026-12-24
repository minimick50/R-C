"""Hats, and the features of folk from other worlds. They were first cut for a slightly bigger head, so fit() takes them in."""
import math

import numpy as np

from people_head import HC
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, mirror, noise, smax, smin, step


def fit(field, k=0.905, lift=0.006):
    def go(P):
        q = (P - HC - V(0, 0.004, lift)) / k + HC
        return field(q) * k
    return go


def scalp(q):
    m = mirror(q)
    return smin(ell(m, (0, 0.022, 0.055), (0.166, 0.180, 0.162)), ell(m, (0, -0.03, -0.045), (0.138, 0.128, 0.140)), 0.08)


def locks(q, specs):
    d = np.full(len(q), 1e9)
    for pts, w_, t, up in specs:
        d = np.minimum(d, blade(q, pts, w_, t, up)[0])
    return d


def cap_dome(P):
    q = P - HC
    d = smax(scalp(q) - 0.036, -(q[:, 2] - 0.085 + 0.12 * q[:, 1]), 0.012)
    a = np.arctan2(q[:, 0], q[:, 1])
    d = d + 0.003 * np.exp(-((np.abs(((a / (math.pi / 3)) % 1) - 0.5) - 0.5) / 0.03) ** 2)
    m = mirror(q)
    curve = 0.082 - 1.3 * m[:, 0] ** 2 + 0.10 * (m[:, 1] + 0.15)
    peak = smax(np.abs(m[:, 2] - curve) - 0.009, np.sqrt((m[:, 0] / 0.128) ** 2 + ((m[:, 1] + 0.125) / 0.185) ** 2) * 0.14 - 0.14, 0.008)
    return smin(d, smax(peak, m[:, 1] + 0.10, 0.01), 0.012)


def cap_trim(P):
    q = P - HC
    band = smax(np.abs(scalp(q) - 0.037) - 0.006, np.abs(q[:, 2] - 0.093 + 0.12 * q[:, 1]) - 0.011, 0.005)
    return np.minimum(band, np.minimum(ell(q, (0, 0.015, 0.258), (0.014, 0.014, 0.009)), box(q, (0, -0.188, 0.150), (0.034, 0.012, 0.022), 0.008)))


def ranger(P):
    q = P - HC
    r = np.sqrt(q[:, 0] ** 2 + (q[:, 1] - 0.01) ** 2)
    a = np.arctan2(q[:, 0], q[:, 1])
    edge = 0.330 + 0.012 * np.cos(2 * a)
    lift = 0.100 + 0.055 * step(0.22, 0.34, r) * np.abs(np.sin(a)) - 0.02 * step(0.2, 0.33, r) * np.abs(np.cos(a)) + 0.004 * noise(q, 9.0)
    brim = smax(np.abs(q[:, 2] - lift) - 0.008, r - edge, 0.007)
    crown = smax(ell(q, (0, 0.015, 0.10), (0.185, 0.195, 0.19)), 0.095 - q[:, 2], 0.01)
    crown = smax(crown, -ell(q, (0, 0.02, 0.325), (0.042, 0.15, 0.075)), 0.03)
    crown = smax(crown, -ball(mirror(q), (0.125, -0.13, 0.27), 0.075), 0.03)
    return smin(brim, crown, 0.02)


def ranger_band(P):
    q = P - HC
    d = smax(np.abs(ell(q, (0, 0.015, 0.10), (0.190, 0.200, 0.19))) - 0.007, np.abs(q[:, 2] - 0.132) - 0.017, 0.005)
    return np.minimum(d, locks(q, [([(0.19, 0.03, 0.13), (0.215, 0.09, 0.21), (0.205, 0.155, 0.27)], [0.018, 0.024, 0.004], [0.004, 0.004, 0.003], (0, 1, -0.5))]))


def goggle_strap(P):
    q = P - HC
    return smax(np.abs(scalp(q) - 0.034) - 0.006, np.abs(q[:, 2] - 0.125 + 0.25 * (q[:, 1] + 0.15)) - 0.017, 0.005)


GA = V(0.22, -1.0, 0.42) / np.linalg.norm(V(0.22, -1.0, 0.42))
GC = V(0.066, -0.190, 0.142)


def goggle_rims(P):
    m = mirror(P - HC)
    d = smax(disc(m, GC, GA, 0.058, 0.026, 0.008), -disc(m, GC + GA * 0.03, GA, 0.043, 0.03, 0.005), 0.004)
    return np.minimum(d, cap(m, (0, -0.208, 0.142), (0.03, -0.207, 0.142), 0.009))


def goggle_glass(P):
    return disc(mirror(P - HC), GC + GA * 0.004, GA, 0.045, 0.012, 0.01)


def helm(q):
    m = mirror(q)
    return smin(ell(m, (0, 0.012, 0.045), (0.205, 0.222, 0.205)), ell(m, (0, -0.035, -0.105), (0.150, 0.165, 0.095)), 0.08)


def helmet_shell(P):
    q = P - HC
    m = mirror(q)
    d = smax(helm(q), -(q[:, 2] + 0.175), 0.012)
    slot = np.maximum(np.maximum(np.abs(m[:, 2] - 0.025 - 0.10 * m[:, 0]) - 0.038, m[:, 0] - 0.165), m[:, 1] + 0.02)
    d = smax(d, -np.maximum(slot, -(helm(q) + 0.03)), 0.01)
    ridge = smax(helm(q) - 0.014, m[:, 0] - 0.024, 0.01)
    ridge = smax(ridge, 0.10 - q[:, 2], 0.01)
    return smin(d, ridge, 0.012) + 0.004 * np.exp(-((m[:, 0] - 0.085) / 0.004) ** 2) * step(0.09, 0.11, q[:, 2])


def helmet_trim(P):
    q = P - HC
    m = mirror(q)
    d = disc(m, (0.198, 0.02, 0.0), (1, 0, 0), 0.052, 0.024, 0.008)
    d = np.minimum(d, disc(m, (0.224, 0.02, 0.0), (1, 0, 0), 0.03, 0.01, 0.005))
    jaw = smax(helm(q) - 0.012, np.maximum(q[:, 2] + 0.095, m[:, 1] + 0.05), 0.012)
    jaw = smax(jaw, -(q[:, 2] + 0.17), 0.01)
    for x in (0.0, 0.034, 0.068):
        jaw = smax(jaw, -box(m, (x, -0.19, -0.128), (0.008, 0.05, 0.022), 0.005), 0.004)
    ant = cap(q, (0.215, 0.05, 0.02), (0.222, 0.085, 0.22), 0.006, 0.004)
    return np.minimum(np.minimum(d, jaw), ant)


def visor(P):
    q = P - HC
    m = mirror(q)
    return smax(helm(q) + 0.005, np.maximum(np.maximum(np.abs(m[:, 2] - 0.025 - 0.10 * m[:, 0]) - 0.041, m[:, 0] - 0.17), m[:, 1]), 0.006)


def horns(P):
    m = mirror(P - HC)
    pts = [(0.095, -0.055, 0.165), (0.145, -0.045, 0.235), (0.195, 0.005, 0.270), (0.215, 0.075, 0.255), (0.200, 0.125, 0.215)]
    d = chain(m, pts, [0.044, 0.039, 0.031, 0.020, 0.006], 0.02)
    s = np.linalg.norm(m - V(*pts[0]), axis=1)
    return d + 0.0018 * np.sin(s * 150)


def long_ears(P):
    m = mirror(P - HC)
    d, _ = blade(m, [(0.150, 0.015, 0.0), (0.225, 0.045, 0.035), (0.310, 0.085, 0.085), (0.375, 0.115, 0.135)], [0.036, 0.046, 0.032, 0.005], [0.016, 0.012, 0.009, 0.004], (0, -0.4, 1))
    e, _ = blade(m, [(0.180, 0.012, 0.012), (0.240, 0.035, 0.042), (0.310, 0.070, 0.085)], [0.018, 0.026, 0.012], [0.009, 0.008, 0.004], (0, -0.4, 1))
    return smax(d, -(e - 0.002), 0.008)


def frill(P):
    q = P - HC
    m = mirror(q)
    d = np.full(len(q), 1e9)
    for k, (y, z, L, w_) in enumerate([(-0.10, 0.175, 0.10, 0.045), (-0.02, 0.21, 0.135, 0.055), (0.08, 0.205, 0.14, 0.055), (0.16, 0.14, 0.12, 0.05)]):
        a = math.atan2(z - 0.03, y - 0.0)
        t = V(0, math.cos(a) * 0.75 + 0.45, math.sin(a) * 0.9)
        t /= np.linalg.norm(t)
        b = V(0, y, z) - t * 0.03
        d = smin(d, blade(q, [b, b + t * L * 0.6, b + t * L * 1.15 + V(0, 0.03, 0)], [w_, w_ * 0.8, 0.006], [0.018, 0.012, 0.004], (0, 1, 0))[0], 0.02)
    side = np.full(len(q), 1e9)
    for k in range(3):
        b = V(0.155, 0.02, 0.03 - 0.045 * k)
        side = np.minimum(side, blade(m, [b, b + V(0.05, 0.075, 0.03 - 0.03 * k), b + V(0.075, 0.150, 0.04 - 0.05 * k)], [0.022, 0.02, 0.004], [0.010, 0.008, 0.003], (0, -0.2, 1))[0])
    return np.minimum(d, side)


HAT = (HC + V(-0.36, -0.36, -0.21), HC + V(0.36, 0.38, 0.34))
EXTRA = (HC + V(-0.40, -0.24, -0.16), HC + V(0.40, 0.36, 0.42))
GOGGLES = {"k": 0.985, "lift": 0.012}
HATS = {
    "T_cap": [(fit(cap_dome, 0.955, 0.020), HAT, 0.0060, 1500, "cloth_hat"), (fit(cap_trim, 0.955, 0.020), HAT, 0.0050, 650, "cloth_top2")],
    "T_ranger": [(fit(ranger, 0.935), HAT, 0.0066, 2000, "cloth_hat"), (fit(ranger_band, 0.935), HAT, 0.0050, 650, "leather_belt")],
    "T_goggles": [(fit(goggle_strap, **GOGGLES), HAT, 0.0056, 650, "leather_belt"), (fit(goggle_rims, **GOGGLES), HAT, 0.0046, 1100, "brass_buckle"), (fit(goggle_glass, **GOGGLES), HAT, 0.0050, 240, "lens_goggle")],
    "T_helmet": [(fit(helmet_shell), HAT, 0.0058, 2600, "paint_plate"), (fit(helmet_trim), HAT, 0.0050, 1900, "metal_trim"), (fit(visor), HAT, 0.0058, 380, "glow_visor")],
}
EXTRAS = {"X_horns": [(fit(horns), EXTRA, 0.0055, 1600, "bone_horn")], "X_ears": [(fit(long_ears), EXTRA, 0.0056, 1000, "skin_face")], "X_frill": [(fit(frill), EXTRA, 0.0056, 1700, "hair_main")]}
