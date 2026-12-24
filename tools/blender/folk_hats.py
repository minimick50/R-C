"""Hats and other things worn by the folk. A hat is made round its own origin, the middle of its brim, for a head 0.27 to the side;
scripts/player/person_rig.gd knows where each kind of creature wears one. Each: [(material, field, lo, hi, cell, triangles)]."""
import math

import numpy as np

from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, mirror, noise, smax, smin, step


def unit(v):
    return v / np.linalg.norm(v)


def _tilted(fn, side=0.0, back=0.0):
    """Nobody wears a hat dead straight."""
    c, s, cb, sb = math.cos(side), math.sin(side), math.cos(back), math.sin(back)

    def f(P):
        q = np.stack([P[:, 0] * c - P[:, 2] * s, P[:, 1], P[:, 0] * s + P[:, 2] * c], axis=1)
        return fn(np.stack([q[:, 0], q[:, 1] * cb + q[:, 2] * sb, -q[:, 1] * sb + q[:, 2] * cb], axis=1))
    return f


def captain():
    def top(q):
        d = smin(ell(q, (0, -0.01, 0.105), (0.335, 0.325, 0.090)), ell(q, (0, -0.15, 0.135), (0.21, 0.13, 0.085)), 0.08)
        return smin(d, smax(np.hypot(q[:, 0], q[:, 1]) - 0.272, np.abs(q[:, 2] - 0.015) - 0.058, 0.012), 0.025) + 0.004 * noise(q, 12.0)

    def peak(q):
        d = smax(np.abs(ell(q, (0, -0.16, -0.175), (0.330, 0.385, 0.175))) - 0.014, np.maximum(q[:, 1] + 0.225, -0.125 - q[:, 2]), 0.012)
        return np.minimum(d, smax(np.abs(np.hypot(q[:, 0], q[:, 1]) - 0.278) - 0.010, np.abs(q[:, 2] + 0.025) - 0.013, 0.006))
    badge = lambda q: np.minimum(disc(q, (0, -0.325, 0.062), (0, -1, 0.25), 0.050, 0.014, 0.008), np.minimum(ball(mirror(q), (0.262, -0.095, -0.022), 0.020), hoop(q, (0, 0, -0.008), (0, 0, 1), 0.281, 0.009)))
    return [("cloth_hat", top, (-0.40, -0.40, -0.06), (0.40, 0.40, 0.24), 0.0095, 1300), ("leather_peak", peak, (-0.40, -0.60, -0.14), (0.40, 0.32, 0.06), 0.0072, 900), ("brass_badge", badge, (-0.31, -0.37, -0.06), (0.31, 0.31, 0.13), 0.0062, 700)]


def flat():
    def top(q):
        d = smin(ell(q, (0, 0.02, 0.045), (0.315, 0.315, 0.105)), ell(q, (0, -0.19, 0.025), (0.235, 0.165, 0.060)), 0.09)
        a = np.arctan2(q[:, 0], q[:, 1] - 0.02)
        d = smax(d, -0.030 - q[:, 2], 0.016) + 0.0055 * np.abs(np.cos(a * 4)) ** 14 * step(0.04, 0.10, q[:, 2])
        return smin(d, ball(q, (0, 0.02, 0.150), 0.022), 0.012) + 0.003 * noise(q, 14.0)
    peak = lambda q: smax(np.abs(ell(q, (0, -0.12, -0.120), (0.290, 0.330, 0.140))) - 0.013, np.maximum(q[:, 1] + 0.215, -0.095 - q[:, 2]), 0.012)
    return [("cloth_hat", top, (-0.37, -0.40, -0.05), (0.37, 0.38, 0.19), 0.0095, 1300), ("cloth_hat2", peak, (-0.34, -0.50, -0.11), (0.34, -0.18, 0.06), 0.0074, 520)]


def ranger():
    def felt(q):
        r = np.hypot(q[:, 0], q[:, 1])
        crown = smax(ell(q, (0, 0.01, 0.055), (0.262, 0.275, 0.235)), -ell(q, (0, -0.02, 0.330), (0.055, 0.200, 0.080)), 0.05)
        crown = smax(crown, -0.02 - q[:, 2], 0.015)
        for s in (-1, 1):
            crown = smax(crown, -ell(q, (0.135 * s, -0.215, 0.235), (0.060, 0.080, 0.085)), 0.05)
        lift = 0.105 * np.clip((np.abs(q[:, 0]) - 0.20) / 0.25, 0, 1.2) ** 1.6 - 0.055 * np.clip((-q[:, 1] - 0.24) / 0.2, 0, 1.2) - 0.02 * np.clip((q[:, 1] - 0.24) / 0.2, 0, 1)
        brim = smax(np.abs(q[:, 2] - lift + 0.004) - 0.013, r - 0.455 - 0.012 * np.sin(np.arctan2(q[:, 0], q[:, 1]) * 5), 0.014)
        return smin(crown, brim, 0.04) + 0.003 * noise(q, 13.0)
    band = lambda q: np.minimum(smax(np.abs(np.hypot(q[:, 0], q[:, 1] * 0.965 - 0.01) - 0.264) - 0.013, np.abs(q[:, 2] - 0.050) - 0.026, 0.008), box(q, (0.262, -0.06, 0.052), (0.014, 0.036, 0.034), 0.008))
    feather = lambda q: blade(q, [(0.262, -0.02, 0.040), (0.300, 0.06, 0.150), (0.300, 0.18, 0.235), (0.275, 0.29, 0.265)], [0.010, 0.036, 0.034, 0.004], [0.010, 0.009, 0.007, 0.004], (0, -0.5, 1))[0]
    return [("leather_hat", felt, (-0.50, -0.50, -0.12), (0.50, 0.50, 0.32), 0.0100, 2000), ("leather_band", band, (-0.30, -0.31, 0.0), (0.30, 0.32, 0.10), 0.0074, 500), ("skin_feather", feather, (0.22, -0.06, 0.0), (0.34, 0.33, 0.31), 0.0060, 260)]


def goggles():
    c, n = V(0.105, -0.030, 0.050), unit(V(0.18, -0.80, 0.42))
    ax = np.array([unit(np.cross(n, V(0, 0, 1))), unit(np.cross(np.cross(n, V(0, 0, 1)), n)), n])

    def rims(q):
        m = mirror(q)
        d = smax(disc(m, c, n, 0.092, 0.042, 0.012), -disc(m, c + n * 0.04, n, 0.068, 0.030, 0.004), 0.005)
        return np.minimum(d, cap(m, (-0.02, -0.055, 0.050), (0.03, -0.055, 0.050), 0.016))
    lens = lambda q: ell(mirror(q) @ ax.T, ax @ (c + n * 0.014), (0.069, 0.069, 0.026))
    return [("brass_rim", rims, (-0.23, -0.18, -0.06), (0.23, 0.08, 0.17), 0.0056, 1100), ("lens_goggle", lens, (-0.21, -0.16, -0.04), (0.21, 0.04, 0.15), 0.0072, 260)]


def hard():
    def shell(q):
        d = smax(ell(q, (0, 0.01, -0.02), (0.310, 0.325, 0.265)), -0.015 - q[:, 2], 0.012)
        for x in (0.0, 0.105):
            d = smin(d, smax(ell(mirror(q), (0, 0.01, -0.02), (0.326, 0.341, 0.281)), np.maximum(np.abs(np.abs(q[:, 0]) - x) - 0.018, 0.02 - q[:, 2]), 0.008), 0.018)
        r = np.hypot(q[:, 0] / 1.0, (q[:, 1] - 0.0) / 1.12)
        return smin(d, smax(np.abs(q[:, 2] + 0.012 + 0.10 * np.maximum(-q[:, 1] - 0.26, 0)) - 0.013, r - 0.358, 0.012), 0.02)
    lamp = lambda q: np.minimum(smax(disc(q, (0, -0.345, 0.115), (0, -1, 0.10), 0.066, 0.040, 0.012), -disc(q, (0, -0.392, 0.120), (0, -1, 0.10), 0.050, 0.018, 0.004), 0.004), box(q, (0, -0.300, 0.112), (0.034, 0.040, 0.034), 0.010))
    glow = lambda q: ell(q, (0, -0.366, 0.117), (0.050, 0.022, 0.050))
    return [("paint_hat", shell, (-0.40, -0.44, -0.06), (0.40, 0.42, 0.29), 0.0098, 1700), ("metal_trim", lamp, (-0.09, -0.41, 0.03), (0.09, -0.24, 0.20), 0.0062, 420), ("glow_lamp", glow, (-0.07, -0.40, 0.05), (0.07, -0.33, 0.18), 0.0070, 120)]


def beanie():
    def knit(q):
        d = smax(ell(q, (0, 0.03, -0.01), (0.290, 0.300, 0.290)), -0.01 - q[:, 2], 0.02)
        return d + 0.0050 * np.sin(np.arctan2(q[:, 0], q[:, 1] - 0.03) * 34) * step(0.30, 0.20, q[:, 2])

    def trim(q):
        a = np.arctan2(q[:, 0], q[:, 1])
        roll = hoop(q, (0, 0.02, 0.022), (0, -0.06, 1), 0.288, 0.034, 0.052) + 0.005 * np.sin(a * 44)
        bob = ball(q, (0, 0.05, 0.325), 0.076) + 0.014 * noise(q, 34.0)
        return np.minimum(roll, bob)
    return [("cloth_knit", knit, (-0.33, -0.31, -0.04), (0.33, 0.37, 0.31), 0.0092, 1700), ("cloth_knit2", trim, (-0.36, -0.35, -0.06), (0.36, 0.40, 0.43), 0.0090, 1500)]


def wrap():
    def cloth(q):
        d = smax(ell(q, (0, 0.03, 0.0), (0.292, 0.300, 0.235)), -0.02 - q[:, 2], 0.02)
        for i, (z, t) in enumerate(((0.030, 0.10), (0.085, -0.14), (0.140, 0.08))):
            d = smin(d, hoop(q, (0, 0.025, z), (t, -0.10, 1), 0.290 - 0.020 * i, 0.034, 0.040), 0.014)
        return d + 0.004 * np.sin(np.arctan2(q[:, 0], q[:, 1]) * 12 + q[:, 2] * 60)

    def tail(q):
        d, _ = blade(q, [(0.14, 0.24, 0.06), (0.20, 0.30, -0.08), (0.17, 0.31, -0.26), (0.21, 0.36, -0.42)], [0.040, 0.066, 0.074, 0.070], [0.030, 0.020, 0.016, 0.012], (1, -0.3, 0))
        return np.minimum(d, ball(q, (0.02, -0.300, 0.080), 0.030))
    return [("cloth_hat", cloth, (-0.34, -0.34, -0.06), (0.34, 0.38, 0.26), 0.0095, 1900), ("cloth_hat2", tail, (-0.06, -0.35, -0.46), (0.32, 0.42, 0.14), 0.0088, 620)]


def topper():
    def silk(q):
        r = np.hypot(q[:, 0], q[:, 1])
        d = smax(r - 0.205 - 0.055 * (np.clip(q[:, 2] / 0.40, 0, 1) - 0.35) ** 2 * 2.4, np.maximum(q[:, 2] - 0.395, -0.01 - q[:, 2]), 0.018)
        brim = smax(np.abs(q[:, 2] - 0.28 * np.maximum(np.abs(q[:, 0]) - 0.21, 0)) - 0.013, r - 0.335, 0.012)
        return smin(d, brim, 0.02)
    band = lambda q: np.minimum(smax(np.abs(np.hypot(q[:, 0], q[:, 1]) - 0.214) - 0.012, np.abs(q[:, 2] - 0.060) - 0.038, 0.008), ell(q, (0.10, -0.215, 0.065), (0.055, 0.030, 0.050)))
    return [("cloth_hat", silk, (-0.38, -0.38, -0.04), (0.38, 0.38, 0.44), 0.0100, 1500), ("cloth_hat2", band, (-0.25, -0.27, 0.0), (0.25, 0.25, 0.13), 0.0075, 560)]



def _lean(parts, side, back):
    return [(m, _tilted(f, side, back), V(*lo) - 0.05, V(*hi) + 0.05, c, t) for m, f, lo, hi, c, t in parts]


HATS = {"captain": lambda: _lean(captain(), -0.13, 0.0), "flat": lambda: _lean(flat(), 0.08, -0.04), "ranger": lambda: _lean(ranger(), -0.07, 0.03), "goggles": goggles, "hard": lambda: _lean(hard(), 0.03, -0.05),
        "beanie": lambda: _lean(beanie(), -0.05, 0.10), "wrap": wrap, "topper": lambda: _lean(topper(), -0.13, 0.05)}


# ================================================================== tails and shells, made round the place where they meet the body
def fin_tail(q):
    d, a = blade(q, [(0, -0.02, 0.0), (0, 0.18, -0.13), (0.05, 0.36, -0.20), (0.15, 0.50, -0.13), (0.26, 0.56, 0.03)], [0.090, 0.135, 0.150, 0.115, 0.012], [0.080, 0.058, 0.040, 0.024, 0.008], (0, 0.15, 1))
    return d + 0.003 * np.sin(a * 60) * step(0.3, 0.5, a)


def long_tail(q):
    return chain(q, [(0, -0.02, 0.0), (0, 0.17, -0.17), (0.04, 0.35, -0.26), (0.14, 0.50, -0.22), (0.23, 0.57, -0.07), (0.20, 0.55, 0.06)], [0.095, 0.082, 0.064, 0.047, 0.032, 0.016], 0.03) - 0.004 * np.abs(np.sin(q[:, 1] * 60))


def brush_tail(q):
    d = chain(q, [(0, -0.02, 0.0), (0, 0.15, -0.10), (0.03, 0.31, -0.13), (0.09, 0.46, -0.06), (0.13, 0.55, 0.06)], [0.070, 0.098, 0.112, 0.090, 0.020], 0.04)
    return d + 0.006 * np.sin(q[:, 2] * 60 + q[:, 0] * 45 + 3 * noise(q, 8.0))


def shell(q):
    """A tortoise's own front door, worn like a rucksack."""
    y = np.maximum(q[:, 1], 0)
    d = smax(ell(q, (0, 0.0, 0.0), (0.300, 0.215, 0.360)), -0.03 - q[:, 1], 0.03)
    best = np.full(len(q), 1e9)
    second = np.full(len(q), 1e9)
    for x, z in ((0, 0.0), (0, 0.225), (0, -0.225), (0.185, 0.115), (-0.185, 0.115), (0.185, -0.115), (-0.185, -0.115), (0.13, 0.32), (-0.13, 0.32), (0.13, -0.32), (-0.13, -0.32), (0.32, 0.0), (-0.32, 0.0), (0.30, 0.25), (-0.30, 0.25), (0.30, -0.25), (-0.30, -0.25)):
        r = np.hypot(q[:, 0] - x, q[:, 2] - z)
        second = np.where(r < best, best, np.minimum(second, r))
        best = np.minimum(best, r)
    edge = second - best
    return d - 0.018 * step(0.0, 0.055, edge) * step(0.0, 0.05, y) - 0.004 * np.sin(best * 110) * step(0.03, 0.06, edge)


def shell_rim(q):
    a = np.arctan2(q[:, 0], q[:, 2])
    r = np.hypot(q[:, 0] / 0.322, q[:, 2] / 0.382)
    return (np.sqrt(((r - 1) * 0.35 / 0.040) ** 2 + ((q[:, 1] - 0.005) / 0.036) ** 2) - 1) * 0.036 + 0.004 * np.sin(a * 22)


BACK = {"fin": [("skin_tail", fin_tail, (-0.16, -0.12, -0.38), (0.40, 0.62, 0.20), 0.0100, 900)], "long": [("skin_tail", long_tail, (-0.14, -0.14, -0.36), (0.30, 0.64, 0.14), 0.0100, 800)],
        "brush": [("skin_tail", brush_tail, (-0.18, -0.12, -0.28), (0.26, 0.60, 0.16), 0.0100, 900)], "shell": [("bone_shell", shell, (-0.34, -0.06, -0.40), (0.34, 0.26, 0.40), 0.0100, 1900), ("leather_rim", shell_rim, (-0.38, -0.06, -0.46), (0.38, 0.07, 0.46), 0.0105, 900)]}
