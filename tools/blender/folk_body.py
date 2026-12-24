"""Bodies and clothes for everybody who is not one of Jax's own people: four figures (big, small, tall, mid) and the clothes cut to fit each.

A figure is a skeleton with the same bones as Jax, pointing the same ways, so that his clips fit; only the lengths differ. Clothes are
fields, like everything in sculpt.py, and are written once: a Build says where the shoulders, waist and hem are, and how round it all is.
Blender axes: Z up, facing -Y. m is the right half; the left is its mirror.
"""
import math

import numpy as np

import jax_body as J
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, join_all, mirror, noise, smax, smin, step

U = V(0.70711, 0.0, -0.70711)                 # the way the right arm hangs at rest, as Jax's does
FWD = V(0, -1, 0)
PN = V(-0.70711, 0.0, -0.70711)               # out of the palm


def unit(v):
    return v / np.linalg.norm(v)


class Build:
    """One figure. torso(m) is the naked trunk; the rest is where its joints and hems are."""

    def __init__(self, name, torso, shoulder, upper, fore, arm, hand, hips, spine, chest, neck, head, hip, leg, seat, boot_x, boot_k, waist, hem, throat):
        self.name, self.torso = name, torso
        self.S = V(shoulder[0], shoulder[1], shoulder[2])
        self.E = self.S + U * upper + V(0, -0.01, 0)
        self.W = self.E + U * fore
        self.arm, self.hand = arm, hand
        self.hips, self.spine, self.chest, self.neck, self.head = hips, spine, chest, neck, head
        # Legs point the way Jax's do, only shorter or longer
        h, k, a = V(0.12, 0.0, 0.92), V(0.135, -0.02, 0.52), V(0.145, 0.01, 0.15)
        self.leg = leg
        self.H = V(hip, 0.0, hips - 0.03)
        self.K = self.H + (k - h) * (self.H[2] - 0.15 * boot_k) / 0.77
        self.A = self.K + (a - k) * (self.H[2] - 0.15 * boot_k) / 0.77
        self.T = self.A + V(0, -0.21 * boot_k, -0.10 * boot_k)
        self.seat, self.boot_x, self.boot_k = seat, boot_x, boot_k
        self.waist, self.hem, self.throat = waist, hem, throat
        self.P = self.W + U * 0.10 * hand            # the middle of the palm

    def bounds(self, part):
        x = self.W[0] + 0.34 * self.hand
        return {"all": ((-x, -0.62, 0.02), (x, 0.62, self.throat + 0.34)), "trunk": ((-self.S[0] - 0.26, -0.60, 0.02), (self.S[0] + 0.26, 0.60, self.throat + 0.30)),
                "chest": ((-self.S[0] - 0.24, -0.60, self.waist - 0.28), (self.S[0] + 0.24, 0.58, self.throat + 0.30)),
                "arms": ((-x, -0.30, self.W[2] - 0.34 * self.hand), (x, 0.34, self.S[2] + 0.22)), "feet": ((-0.62, -0.55, -0.02), (0.62, 0.40, 0.62)),
                "legs": ((-0.62, -0.48, 0.04), (0.62, 0.48, self.hips + 0.30))}[part]


def around(field, deg, z, off=0.0):
    """The point on a trunk that lies `deg` round from the front at height z, and the way out of it."""
    d = V(math.sin(math.radians(deg)), -math.cos(math.radians(deg)), 0)
    r = np.linspace(0.02, 0.75, 1500)
    f = field(mirror(np.stack([d[0] * r, d[1] * r, np.full(1500, z)], axis=1))) - off
    i = len(r) - 1 - np.argmax((f < 0)[::-1])
    p = V(d[0] * r[i], d[1] * r[i], z)
    e = 2e-3
    g = np.array([field(mirror(np.array([p + V(*(e if i == j else 0 for i in range(3)))])))[0] - field(mirror(np.array([p - V(*(e if i == j else 0 for i in range(3)))])))[0] for j in range(3)])
    return p, unit(g)


def _big(m):
    d = smin(ell(m, (0, 0.02, 0.98), (0.47, 0.41, 0.50)), ell(m, (0, 0.0, 1.36), (0.42, 0.34, 0.34)), 0.18)
    return smin(d, ball(m, (0.34, 0.02, 1.45), 0.165), 0.14)


def _small(m):
    d = smin(ell(m, (0, 0.0, 0.86), (0.235, 0.190, 0.24)), ell(m, (0, 0.01, 0.65), (0.250, 0.210, 0.18)), 0.12)
    return smin(d, ball(m, (0.17, 0.0, 0.97), 0.085), 0.09)


def _tall(m):
    d = smin(ell(m, (0, 0.0, 1.42), (0.200, 0.158, 0.22)), ell(m, (0, 0.01, 1.14), (0.165, 0.138, 0.18)), 0.12)
    return smin(d, ball(m, (0.165, 0.0, 1.52), 0.082), 0.09)


BUILDS = {
    "big": Build("big", _big, (0.41, 0.01, 1.45), 0.32, 0.29, (0.180, 0.150, 0.122), 1.34, 0.70, 0.82, 1.12, 1.50, 1.58, 0.20, 0.205, lambda m: ell(m, (0, 0.02, 0.64), (0.37, 0.32, 0.22)), 0.25, 1.24, 0.80, 0.56, 1.60),
    "small": Build("small", _small, (0.205, 0.0, 0.985), 0.205, 0.185, (0.092, 0.080, 0.072), 1.08, 0.55, 0.64, 0.80, 1.00, 1.05, 0.105, 0.128, lambda m: ell(m, (0, 0.01, 0.54), (0.215, 0.180, 0.13)), 0.170, 1.00, 0.62, 0.36, 1.06),
    "tall": Build("tall", _tall, (0.205, 0.0, 1.53), 0.300, 0.270, (0.088, 0.074, 0.064), 1.04, 1.02, 1.13, 1.32, 1.58, 1.64, 0.100, 0.088, lambda m: ell(m, (0, 0.01, 1.00), (0.170, 0.145, 0.13)), 0.176, 0.96, 1.08, 0.76, 1.60),
    "mid": Build("mid", J.torso, (0.250, 0.0, 1.50), 0.275, 0.250, (0.118, 0.098, 0.084), 1.16, 0.90, 1.02, 1.24, 1.54, 1.63, 0.120, 0.120, lambda m: ell(m, (0, 0.012, 0.92), (0.212, 0.165, 0.150)), 0.185, 1.08, 1.02, 0.72, 1.60),
}


# ================================================================== what everybody has
def hand(B, m):
    """Three fat fingers and a thumb, curled as if round a handle: what Jax has, made to measure."""
    k, w = B.hand, B.W
    d = box(m, w + U * 0.095 * k + PN * 0.006 * k, (0.046 * k, 0.074 * k, 0.082 * k), 0.042 * k, [PN, U, FWD])
    for i in range(3):
        off, L = (-0.054, 0.0, 0.054)[i] * k, (0.92, 1.06, 0.98)[i] * k
        b = w + U * 0.150 * k + FWD * off + PN * 0.006 * k
        d = smin(d, chain(m, [b, b + U * 0.056 * L, b + U * 0.098 * L + PN * 0.036 * L, b + U * 0.100 * L + PN * 0.082 * L, b + U * 0.078 * L + PN * 0.108 * L],
                          [0.036 * k, 0.0355 * k, 0.034 * k, 0.033 * k, 0.034 * k], 0.018 * k), 0.016 * k)
    t = [w + U * 0.060 * k + FWD * 0.054 * k + PN * 0.012 * k, w + U * 0.095 * k + FWD * 0.094 * k + PN * 0.034 * k, w + U * 0.128 * k + FWD * 0.090 * k + PN * 0.070 * k, w + U * 0.136 * k + FWD * 0.064 * k + PN * 0.098 * k]
    return smin(d, chain(m, t, [0.042 * k, 0.039 * k, 0.036 * k, 0.035 * k], 0.02 * k), 0.026 * k)


def arms(B):
    """Forearm and hand: skin, fur or feather, or a glove when it is painted as one."""
    def f(P):
        m = mirror(P)
        r = B.arm
        at = 0.86 if B.name == "big" else 0.50          # no deeper into a sleeve than a short one needs
        return smin(chain(m, [B.S * (1 - at) + B.E * at, B.E, B.W + U * 0.02], [r[0] * 0.56, r[1] * 0.76, r[2] * 0.74], 0.03), hand(B, m), 0.03)
    return f


def trousers(B, long=True):
    def f(P):
        m = mirror(P)
        z = m[:, 2]
        end = B.A[2] + 0.10 * B.boot_k if long else B.K[2] + 0.04
        leg = chain(m, [B.H + V(-0.012, 0, 0), B.K, V(B.boot_x - 0.012, 0.004, max(end, B.A[2]))], [B.leg * 1.06, B.leg * 0.92, B.leg * 0.92 if long else B.leg], 0.05)
        fold = 0.0085 * np.sin(z * 82 + 7 * m[:, 1] + 3 * noise(m, 9.0)) * (np.exp(-((z - end - 0.06) / 0.07) ** 2) + 0.45 * np.exp(-((z - B.K[2]) / 0.06) ** 2) + 0.3 * np.exp(-((z - B.H[2] + 0.04) / 0.05) ** 2))
        d = smin(B.seat(m), leg, 0.05) + fold + 0.003 * noise(m, 15.0)
        return smax(d, end - z, 0.02)
    return f


def shins(B):
    """Bare legs, for whoever wears shorts."""
    return lambda P: chain(mirror(P), [B.K + V(0, 0, 0.12), B.K, V(B.boot_x - 0.010, 0.010, B.A[2] + 0.06)], [B.leg * 0.60, B.leg * 0.58, B.leg * 0.50], 0.02) - 0.0035 * np.abs(np.sin(P[:, 2] * 75))


def boot(fn, B):
    X, k = B.boot_x, B.boot_k

    def f(P):
        m = mirror(P)
        return fn(np.stack([np.maximum((m[:, 0] - X) / k + J.FOOT_X, 0.0), m[:, 1] / k, m[:, 2] / k], axis=1)) * k
    return f


def boots(B):
    return [("leather_boots", boot(J.boots, B), "feet", 0.0100, 1000), ("metal_boot", boot(J.boot_metal, B), "feet", 0.0088, 1250), ("rubber_sole", boot(J.soles, B), "feet", 0.0100, 520), ("glow_sole", boot(J.sole_glow, B), "feet", 0.0090, 260)]


# ================================================================== cutting cloth
def sleeve(B, m, to=0.92, loose=0.0, k=1.0):
    """An arm of cloth; `to` is how far down it comes, 0 the shoulder, 1 the elbow, 2 the wrist."""
    r = [x * k for x in B.arm]
    if to <= 1.0:
        e = B.S + (B.E - B.S) * to
        d = chain(m, [B.S + V(-0.20 * B.S[0], 0, 0.01), B.S + U * 0.04, e], [r[0], r[0], r[0] * 0.94 + loose], 0.03)
        d = smax(d, (m - e) @ U - 0.004, 0.014)
    else:
        e = B.E + (B.W - B.E) * (to - 1.0)
        d = chain(m, [B.S + V(-0.20 * B.S[0], 0, 0.01), B.S + U * 0.04, B.E, e], [r[0], r[0], r[1] + loose * 0.5, r[2] + loose], 0.04)
        d = smax(d, (m - e) @ U - 0.004, 0.014)
    a = (m - B.S) @ U
    L = np.linalg.norm(B.E - B.S)
    return d + 0.0075 * k * np.sin(a * 58 / k + 3 * noise(m, 9.0)) * (0.35 + 0.65 * np.exp(-((a - L) / 0.07) ** 2))


def skirt(B, m, top, bottom, flare, front=False, back=False, thick=0.0):
    """A cone of cloth hung from the waist. flare is how much wider it is at the hem."""
    p, _ = around(B.torso, 90, top)
    q, _ = around(B.torso, 0, top)
    rx, ry = p[0] + 0.03, -q[1] + 0.03
    r = np.hypot(m[:, 0] / rx, m[:, 1] / ry)
    want = 1.0 + flare * np.clip((top - m[:, 2]) / (top - bottom), 0, 1.2)
    a = np.arctan2(m[:, 0], -m[:, 1])
    fold = 0.035 * np.sin(a * 11 + 1.5 * noise(m, 4.0)) * step(top - 0.05, bottom, m[:, 2])
    s = (r - want - fold) * min(rx, ry)
    d = smax(np.abs(s) - thick if thick else s, np.maximum(m[:, 2] - top - 0.03, bottom - m[:, 2]), 0.016)
    if front:
        d = smax(d, m[:, 1] + 0.02, 0.012)
    return d


def lapel(B, m, stops, wide, thick, off):
    """A collar that runs from the nape round the neck and down the front. stops: (degrees round from the front, height above the throat)."""
    pts, ups = [], []
    for i, (deg, z) in enumerate(stops):
        p, n = around(B.torso, deg, min(B.throat + z, B.throat - 0.02), off)
        p = V(p[0], p[1], B.throat + z)
        k = i / (len(stops) - 1)
        out = V(n[0], n[1], 0)
        pts.append(p)
        ups.append(tuple(out * 0.7 * (1 - k) + V(0, 0, -0.8) * (1 - k) ** 1.5 + V(0.9, -0.35, 0.12) * k))
    pts[0][0] = -0.02
    d, _ = blade(m, pts, wide, thick, ups)
    return d


def dots(B, spots, r, off, size=0.010):
    """Buttons, sewn on: (degrees, height)."""
    pn = [around(B.torso, a, z, off) for a, z in spots]

    def f(P):
        m = mirror(P)
        return np.min(np.stack([disc(m, p + n * 0.004, n, r, size, 0.006) for p, n in pn]), axis=0)
    return f


def shell(B, m, off, thick):
    return np.abs(B.torso(m) - off) - thick


def ring(B, z, off, thick, tall, P):
    """A belt or a band: the trunk's own shape, grown a little, between two heights."""
    m = mirror(P)
    return smax(np.abs(B.torso(m) - off) - thick, np.abs(m[:, 2] - z) - tall, 0.008)


def under(B, m, off=0.008):
    """The shirt."""
    return smax(B.torso(m) - off + 0.002 * noise(m, 16.0), np.maximum(m[:, 2] - B.throat - 0.01, B.hem + 0.10 - m[:, 2]), 0.02)


def front(B, m, wide, off=0.008):
    """Only as much of a shirt as an open coat shows (wide: against the shoulders), so that none of it can work its way out at the sides."""
    return smax(under(B, m, off), np.maximum(m[:, 0] - (wide * (0.72 + 0.28 * step(B.throat - 0.16, B.throat - 0.04, m[:, 2]))) * B.S[0], m[:, 1] - 0.10), 0.02)


def buckle(B, z, off, s=1.0):
    p, n = around(B.torso, 0, z, off)

    def f(P):
        m = mirror(P)
        return smax(box(m, p, (0.050 * s, 0.016, 0.038 * s), 0.010), -box(m, p + V(0, -0.016, 0), (0.030 * s, 0.010, 0.020 * s), 0.005), 0.004)
    return f


def cuff(B, m, at=0.80, grow=0.026, long=0.052):
    """A turned-back cuff, `at` of the way from elbow to wrist."""
    c = B.E + (B.W - B.E) * at
    a = (m - c) @ U
    r = np.linalg.norm(m - c - a[:, None] * U, axis=1)
    R = B.arm[1] + (B.arm[2] - B.arm[1]) * at + grow
    return smax(np.abs(r - R + 0.10 * a) - 0.016, np.abs(a) - long, 0.014)


# ================================================================== the wardrobe. Each gives (material, field, bounds, cell, triangles)
def captain(B):
    """A long double-breasted coat with brass buttons, shoulder boards and turned-back cuffs."""
    k = B.S[0] / 0.41

    def coat(P):
        m = mirror(P)
        d = smin(smax(B.torso(m) - 0.045 * k, B.waist - 0.10 - m[:, 2], 0.03), skirt(B, m, B.waist, B.hem, 0.16), 0.04)
        d = smin(d, sleeve(B, m, 1.90), 0.05 * k) + 0.004 * noise(m, 11.0)
        vent = 0.022 + 0.12 * k * step(B.throat - 0.48 * k, B.throat, m[:, 2]) + 0.16 * k * step(B.waist, B.hem, m[:, 2])
        d = smax(d, -smax(m[:, 0] - vent, m[:, 1] + 0.02, 0.02), 0.018)
        return smax(d, m[:, 2] - B.throat, 0.02)

    def trim(P):
        m = mirror(P)
        d = lapel(B, m, [(180, 0.0), (120, 0.03), (70, 0.03), (42, -0.03), (28, -0.13 * k - 0.02), (17, -0.28 * k - 0.02), (9, -0.44 * k)], [w * k for w in (0.085, 0.09, 0.10, 0.112, 0.118, 0.085, 0.018)], [t * k for t in (0.034, 0.036, 0.036, 0.034, 0.030, 0.026, 0.016)], 0.055 * k)
        return np.minimum(d, cuff(B, m)) + 0.002 * noise(m, 20.0)

    def brass(P):
        m = mirror(P)
        zs = [B.waist + (B.throat - B.waist) * q for q in (0.16, 0.38, 0.60)]
        d = dots(B, [(23, z) for z in zs], 0.034 * k, 0.052 * k, 0.013)(P)
        c = B.S + V(0.015, 0, B.arm[0] * 0.96)
        board = smin(ell(m, c, (0.130 * k, 0.118 * k, 0.040 * k)), hoop(m, c + V(0, 0, -0.012), (0.25, 0, 1), 0.120 * k, 0.018), 0.02)
        return np.minimum(np.minimum(d, board), buckle(B, B.waist + 0.01, 0.075 * k, 1.5 * k)(P))
    return [("cloth_top", coat, "all", 0.0125, 4600), ("cloth_top2", trim, "all", 0.0100, 1900), ("brass_buckle", brass, "chest", 0.0078, 1200),
            ("cloth_shirt", lambda P: front(B, mirror(P), 0.42, 0.02 * k), "chest", 0.0150, 420), ("leather_belt", lambda P: ring(B, B.waist + 0.01, 0.062 * k, 0.014, 0.042 * k, P), "chest", 0.0100, 700)]


def dungarees(B):
    """Work overalls over a shirt with the sleeves rolled up."""
    k = B.S[0] / 0.41 * 0.5 + 0.5
    zb = B.waist + (B.throat - B.waist) * 0.62

    def shirt(P):
        m = mirror(P)
        d = smin(under(B, m, 0.016), sleeve(B, m, 0.92, 0.010), 0.04)
        neck = hoop(m, (0, 0.012, B.throat - 0.006), (0, -0.10, 1), around(B.torso, 60, B.throat - 0.05)[0][0] * 0.80, 0.022 * k, 0.026 * k)
        return smin(np.minimum(d, hoop(m, B.S + (B.E - B.S) * 0.90, U, B.arm[0] * 0.92, 0.024 * k, 0.034 * k)), neck, 0.015)

    def overall(P):
        m = mirror(P)
        low = smax(B.torso(m) - 0.036, m[:, 2] - B.waist - 0.08, 0.02)
        low = smin(smax(low, B.hips - 0.12 - m[:, 2], 0.02), trousers(B)(P) - 0.010, 0.04)
        half = around(B.torso, 90, B.waist)[0][0] * 0.56
        bib = smax(shell(B, m, 0.036, 0.014), np.maximum(np.maximum(m[:, 0] - half * (1.0 - 0.25 * step(B.waist, zb, m[:, 2])), np.maximum(m[:, 2] - zb, B.waist - 0.04 - m[:, 2])), m[:, 1]), 0.012)
        w = half * 0.72
        lie = np.abs(m[:, 0] - w - 0.10 * k * step(zb, B.throat, m[:, 2])) - 0.030 * k
        strap = smax(shell(B, m, 0.034, 0.011), np.maximum(lie, B.waist + 0.02 - m[:, 2]), 0.008)
        strap = smax(strap, np.where(m[:, 1] < 0, zb - 0.05 - m[:, 2], -1.0), 0.006)
        return smin(np.minimum(low, strap), bib, 0.02) + 0.003 * noise(m, 14.0)

    def pocket(P):
        m = mirror(P)
        z = B.waist + (zb - B.waist) * 0.52
        h = (zb - B.waist) * 0.30
        return smax(shell(B, m, 0.054, 0.009), np.maximum(np.maximum(m[:, 0] - 0.085 * k * 1.2, np.abs(m[:, 2] - z) - h), m[:, 1]), 0.010)
    half = around(B.torso, 90, B.waist)[0][0] * 0.56
    a = math.degrees(math.asin(min(0.9, half * 0.72 / around(B.torso, 90, zb - 0.03)[0][0])))
    return [("cloth_shirt", shirt, "all", 0.0120, 2600), ("cloth_top", overall, "trunk", 0.0125, 4200), ("cloth_top2", pocket, "chest", 0.0100, 420),
            ("brass_buckle", dots(B, [(a, zb - 0.035)], 0.030 * k, 0.052, 0.012), "chest", 0.0070, 300)]


def robe(B):
    """A long wrapped robe with a broad sash and wide sleeves."""
    k = B.S[0] / 0.41 * 0.6 + 0.4
    low = 0.17 * B.boot_k

    def body(P):
        m = mirror(P)
        d = smin(smax(B.torso(m) - 0.034, B.waist - 0.08 - m[:, 2], 0.03), skirt(B, m, B.waist, low, 0.34), 0.05)
        d = smin(d, sleeve(B, m, 1.80, 0.040 * k, 1.05), 0.05)
        d = smax(d, -smax(m[:, 0] - 0.10 * k * step(B.throat - 0.24, B.throat, m[:, 2]), m[:, 1] + 0.02, 0.015), 0.014)
        # one side lies over the other
        over = np.abs(P[:, 0] + 0.10 * k - 0.62 * (B.throat - P[:, 2]) * 0.55) - 0.004
        return smax(d, m[:, 2] - B.throat - 0.005, 0.02) + 0.007 * np.exp(-(over / 0.007) ** 2) * (P[:, 1] < 0) * (P[:, 2] > B.waist) + 0.003 * noise(m, 12.0)

    def trim(P):
        m = mirror(P)
        d = lapel(B, m, [(180, 0.0), (110, 0.025), (60, 0.02), (36, -0.06), (18, -0.17), (4, -0.30 * (B.throat - B.waist) / 0.55)], [0.040 * k, 0.042 * k, 0.046 * k, 0.046 * k, 0.044 * k, 0.040 * k], [0.022, 0.022, 0.022, 0.020, 0.018, 0.016], 0.036)
        d = np.minimum(d, cuff(B, m, 0.72, 0.050 * k, 0.026))
        p, _ = around(B.torso, 90, B.waist)
        q, _ = around(B.torso, 0, B.waist)
        r = np.hypot(m[:, 0] / (p[0] + 0.03), m[:, 1] / (-q[1] + 0.03))
        band = smax(np.abs((r - 1.0 - 0.34 * (B.waist - m[:, 2]) / (B.waist - low)) * min(p[0], -q[1])) - 0.024, np.abs(m[:, 2] - low - 0.035) - 0.030, 0.010)
        return np.minimum(d, band)

    def sash(P):
        m = mirror(P)
        d = ring(B, B.waist + 0.015, 0.050, 0.020, 0.058 * k + 0.012, P) + 0.004 * np.sin(P[:, 2] * 130 + P[:, 0] * 20)
        p, n = around(B.torso, 24, B.waist, 0.07)
        ends, _ = blade(P, [p + V(0, 0, 0.0), p + V(0.02, -0.035, -0.16 * k), p + V(0.035, -0.03, -0.34 * k)], [0.040 * k, 0.050 * k, 0.056 * k], [0.022, 0.014, 0.012], (1, 0, 0.1))
        return smin(smin(d, ball(P, p, 0.050 * k), 0.02), ends, 0.015)
    return [("cloth_top", body, "all", 0.0125, 4600), ("cloth_top2", trim, "all", 0.0100, 1700), ("cloth_sash", sash, "trunk", 0.0100, 1200), ("cloth_shirt", lambda P: smax(front(B, mirror(P), 0.44), B.waist + 0.08 - P[:, 2], 0.02), "chest", 0.0140, 320)]


def armor(B):
    """A soldier's rig: a rubber suit with thick yellow plates bolted over it."""
    k = B.S[0] / 0.25
    zc = B.throat - 0.17 * k

    def suit(P):
        m = mirror(P)
        d = smin(B.torso(m) - 0.014, sleeve(B, m, 1.95, 0.0, 0.86), 0.05)
        d = smin(smax(d, B.hips - 0.10 - m[:, 2], 0.02), trousers(B)(P), 0.04)
        neck = hoop(m, (0, 0.012, B.throat + 0.012), (0, -0.08, 1), 0.105 * k, 0.030 * k, 0.040 * k)
        ribs = 0.005 * np.sin(m[:, 2] * 105) * step(0.05, 0.0, np.abs(m[:, 2] - B.waist - 0.10) - 0.07)
        return smin(d, neck, 0.03) + ribs

    def plates(P):
        m = mirror(P)
        t = B.torso(m)
        chest = smax(t - 0.056 * k, np.maximum(np.maximum(zc - 0.115 * k - m[:, 2] + 0.35 * m[:, 0], m[:, 2] - B.throat + 0.035), np.maximum(m[:, 0] - 0.205 * k, m[:, 1] + 0.01)), 0.024)
        chest = smax(chest, -(t - 0.012), 0.010)
        chest = chest + 0.010 * np.exp(-(m[:, 0] / 0.008) ** 2) + 0.007 * np.exp(-((m[:, 2] - zc + 0.02 - 0.5 * m[:, 0]) / 0.007) ** 2)
        back = smax(smax(t - 0.052 * k, np.maximum(np.maximum(zc - 0.12 * k - m[:, 2], m[:, 2] - B.throat + 0.03), np.maximum(m[:, 0] - 0.19 * k, 0.02 - m[:, 1])), 0.024), -(t - 0.012), 0.01)
        c = B.S + U * 0.035 * k + V(0.004, 0, 0.018)
        dome = smax(ell(m, c, (0.158 * k, 0.150 * k, 0.128 * k)), -ell(m, c, (0.128 * k, 0.122 * k, 0.102 * k)), 0.010)
        dome = smax(dome, (c[2] - 0.075 * k) - m[:, 2] - 0.30 * (m[:, 0] - c[0]), 0.012) + 0.009 * np.exp(-((m[:, 2] - c[2] + 0.028 * k + 0.30 * (m[:, 0] - c[0])) / 0.008) ** 2)
        a = (m - B.E) @ U
        L = np.linalg.norm(B.W - B.E)
        r = np.linalg.norm(m - B.E - a[:, None] * U, axis=1)
        brace = smax(np.abs(r - B.arm[2] * 1.12 - 0.016) - 0.018, np.abs(a - L * 0.55) - L * 0.36, 0.014)
        thigh = smax(cap(m, B.H + V(0.01, -0.015, -0.05), B.K + V(0, -0.012, 0.13 * B.boot_k), B.leg * 1.24, B.leg * 1.12), np.maximum(m[:, 1] + 0.035, -(cap(m, B.H, B.K, B.leg * 1.02))), 0.014)
        shin = smax(cap(m, B.K + V(0.004, 0, -0.06), V(B.boot_x - 0.01, 0.0, B.A[2] + 0.12), B.leg * 1.16, B.leg * 1.12), np.maximum(m[:, 1] + 0.02, -(cap(m, B.K, V(B.boot_x, 0, 0.2), B.leg * 0.98))), 0.014)
        knee = smax(ell(m, B.K + V(0, -B.leg * 0.72, 0.02), (B.leg * 0.72, B.leg * 0.50, B.leg * 0.72)), -ball(m, B.K, B.leg * 0.80), 0.010)
        belly = smax(shell(B, m, 0.034 * k, 0.012), np.maximum(np.maximum(np.abs(np.abs(m[:, 2] - B.waist - 0.115 * k) - 0.032 * k) - 0.022 * k, m[:, 0] - 0.105 * k), m[:, 1]), 0.008)
        return np.min(np.stack([chest, back, dome, brace, thigh, shin, knee, belly]), axis=0)

    def trim(P):
        m = mirror(P)
        c = B.S + U * 0.035 * k + V(0.004, 0, 0.018)
        rim = smax(np.abs(ell(m, c, (0.150 * k, 0.142 * k, 0.121 * k))) - 0.016, np.abs((c[2] - 0.075 * k) - m[:, 2] - 0.30 * (m[:, 0] - c[0])) - 0.012, 0.006)
        L = np.linalg.norm(B.W - B.E)
        d = np.minimum(rim, np.minimum(hoop(m, B.E + U * L * 0.19, U, B.arm[2] * 1.12 + 0.022, 0.012), hoop(m, B.E + U * L * 0.91, U, B.arm[2] * 1.10 + 0.020, 0.012)))
        d = np.minimum(d, ring(B, B.waist, 0.034, 0.018, 0.036 * k, P))
        d = np.minimum(d, dots(B, [(27, zc + 0.055 * k), (35, zc - 0.045 * k)], 0.016 * k, 0.060 * k, 0.012)(P))
        for s in (1, -1):
            q, n = around(B.torso, 62 * s, B.waist - 0.01, 0.05)
            d = np.minimum(d, box(P, q + V(0, 0, -0.03), (0.036 * k, 0.045 * k, 0.062 * k), 0.014))
        return d

    def light(P):
        p, n = around(B.torso, 0, zc + 0.045 * k, 0.060 * k)
        return box(P, p, (0.052 * k, 0.012, 0.020 * k), 0.006)
    return [("rubber_suit", suit, "all", 0.0135, 2900), ("paint_plate", plates, "all", 0.0098, 5600), ("metal_trim", trim, "all", 0.0090, 2300), ("glow_badge", light, "chest", 0.0070, 120)]


def apron(B):
    """A boiler suit with rolled sleeves and a thick leather apron, tools in the pocket."""
    k = B.S[0] / 0.205 * 0.6 + 0.4
    zt = B.throat - 0.10 * k

    def suit(P):
        m = mirror(P)
        d = smin(B.torso(m) - 0.012, sleeve(B, m, 0.80), 0.04)
        d = smin(smax(d, B.hips - 0.12 - m[:, 2], 0.02), trousers(B)(P), 0.04)
        neck = hoop(m, (0, 0.012, B.throat - 0.004), (0, -0.10, 1), around(B.torso, 60, B.throat - 0.05)[0][0] * 0.74, 0.024 * k, 0.030 * k)
        return smin(d, neck, 0.025) + 0.003 * noise(m, 14.0)

    def rolls(P):
        m = mirror(P)
        return hoop(m, B.S + (B.E - B.S) * 0.78, U, B.arm[0] * 0.92, 0.024 * k, 0.032 * k) + 0.003 * noise(P, 22.0)

    def leather(P):
        m = mirror(P)
        half = around(B.torso, 90, B.waist)[0][0]
        bib = smax(shell(B, m, 0.032, 0.012), np.maximum(np.maximum(m[:, 0] - half * (0.50 + 0.42 * step(B.waist + 0.26 * k, B.waist + 0.06, m[:, 2])), np.maximum(m[:, 2] - zt, B.waist - m[:, 2])), m[:, 1]), 0.012)
        sk = smax(skirt(B, m, B.waist + 0.02, B.hem - 0.04, 0.20, True, thick=0.012) - 0.014, m[:, 0] - half * 0.98, 0.012)
        d = smin(bib, sk, 0.02)
        pk = smax(skirt(B, m, B.waist - 0.03, B.waist - 0.17 * k, 0.12, True, thick=0.010) - 0.034, m[:, 0] - half * 0.52, 0.010)
        st = smax(shell(B, m, 0.034, 0.010), np.maximum(np.abs(m[:, 0] - half * 0.40) - 0.022 * k, zt - 0.03 - m[:, 2]), 0.006)
        return np.minimum(np.minimum(smin(d, pk, 0.008), st), ring(B, B.waist + 0.01, 0.040, 0.010, 0.022 * k, P)) + 0.002 * noise(m, 18.0)

    def tools(P):
        q, _ = around(B.torso, 0, B.waist - 0.05, 0.075)
        d = np.full(len(P), 1e9)
        for x in (-0.055, 0.0, 0.05):
            d = np.minimum(d, cap(P, (x * k, q[1] - 0.006, B.waist - 0.10 * k), (x * k + 0.008, q[1] - 0.010, B.waist + 0.005), 0.012 * k, 0.015 * k))
        half = around(B.torso, 90, B.waist)[0][0]
        a = math.degrees(math.asin(min(0.9, half * 0.40 / around(B.torso, 90, zt - 0.02)[0][0])))
        return np.minimum(d, dots(B, [(a, zt - 0.022)], 0.024 * k, 0.046, 0.011)(P))
    return [("cloth_top", suit, "all", 0.0120, 4200), ("cloth_shirt", rolls, "arms", 0.0090, 600), ("leather_apron", leather, "trunk", 0.0100, 2700), ("brass_buckle", tools, "trunk", 0.0068, 700),
            ("glow_badge", dots(B, [(0, B.waist + (zt - B.waist) * 0.52)], 0.036 * k, 0.046, 0.009), "chest", 0.0060, 130)]


def jumper(B):
    """A big hand-knitted jumper with a rolled neck and a stripe."""
    k = B.S[0] / 0.25 * 0.6 + 0.4

    def knit(P):
        m = mirror(P)
        d = smin(B.torso(m) - 0.032, sleeve(B, m, 1.88, 0.010, 1.06), 0.05)
        d = smin(smax(d, B.hips - 0.055 - m[:, 2], 0.03), smax(B.seat(m) - 0.036, np.abs(m[:, 2] - B.hips - 0.02) - 0.075, 0.03), 0.05)
        return d + 0.0032 * np.sin(np.arctan2(m[:, 0], -m[:, 1]) * 46) * np.abs(np.sin(m[:, 2] * 85))

    def band(P):
        m = mirror(P)
        R = around(B.torso, 60, B.throat - 0.05)[0][0]
        neck = smin(hoop(m, (0, 0.012, B.throat + 0.002), (0, -0.10, 1), R * 0.86, 0.034 * k, 0.044 * k), hoop(m, (0, 0.012, B.throat + 0.036 * k), (0, -0.10, 1), R * 0.80, 0.030 * k, 0.034 * k), 0.012)
        rib = smax(np.abs(B.seat(m) - 0.036) - 0.015, np.abs(m[:, 2] - B.hips + 0.040) - 0.036, 0.012)
        d = np.minimum(np.minimum(neck, rib), cuff(B, m, 0.84, 0.024, 0.036))
        z = B.waist + (B.throat - B.waist) * 0.54
        stripe = smax(np.abs(B.torso(m) - 0.036) - 0.010, np.maximum(np.abs(m[:, 2] - z) - 0.034 * k, m[:, 0] - B.S[0] * 0.86), 0.008)
        return np.minimum(d, stripe) + 0.0028 * np.sin(np.arctan2(m[:, 0], -m[:, 1]) * 60)
    return [("cloth_top", knit, "all", 0.0120, 4400), ("cloth_top2", band, "all", 0.0095, 2200)]


def jacket(B):
    """A short work jacket with a thick turned-out collar, worn open."""
    k = B.S[0] / 0.25 * 0.6 + 0.4
    low = B.waist + 0.06 * k

    def shell_(P):
        m = mirror(P)
        d = smin(smax(B.torso(m) - 0.044 * k, low - m[:, 2], 0.012), sleeve(B, m, 1.86, 0.004, 1.06), 0.05)
        d = smax(d, -smax(m[:, 0] - (0.028 + 0.13 * k * step(low, B.throat, m[:, 2])), m[:, 1] + 0.02, 0.016), 0.014)
        return smax(d, m[:, 2] - B.throat + 0.01, 0.02) + 0.005 * noise(m, 13.0)

    def fleece(P):
        m = mirror(P)
        zr = B.throat - low
        d = lapel(B, m, [(180, 0.0), (120, 0.03), (75, 0.03), (48, -0.03), (32, -0.11 * k), (22, -0.55 * zr), (13, -0.78 * zr)], [w * k for w in (0.072, 0.076, 0.084, 0.094, 0.096, 0.078, 0.024)], [t * k for t in (0.040, 0.042, 0.042, 0.040, 0.036, 0.032, 0.020)], 0.052 * k)
        return np.minimum(d, cuff(B, m, 0.82, 0.026, 0.036)) - 0.006 * np.abs(noise(P, 26.0)) - 0.003 * noise(P, 62.0)

    def trims(P):
        m = mirror(P)
        rib = smax(smax(np.abs(B.torso(m) - 0.046 * k) - 0.016, np.abs(m[:, 2] - low - 0.012) - 0.026, 0.010), -(m[:, 0] - 0.035 + 10 * (m[:, 1] > 0)), 0.008)
        z = low + 0.085 * k
        pk = smax(np.abs(B.torso(m) - 0.050 * k) - 0.012, np.maximum(np.maximum(np.abs(np.arctan2(m[:, 0], -m[:, 1]) - 0.62) - 0.24, np.abs(m[:, 2] - z) - 0.024), m[:, 1]), 0.008)
        return np.minimum(rib, pk)
    return [("cloth_top", shell_, "all", 0.0120, 4000), ("fur_trim", fleece, "all", 0.0088, 2600), ("cloth_top2", trims, "chest", 0.0090, 900), ("cloth_shirt", lambda P: smin(front(B, mirror(P), 0.66, 0.010), hoop(mirror(P), (0, 0.012, B.throat), (0, -0.12, 1), around(B.torso, 60, B.throat - 0.05)[0][0] * 0.72, 0.020 * k, 0.028 * k), 0.03), "chest", 0.0130, 700),
            ("leather_belt", lambda P: ring(B, B.waist + 0.005, 0.026, 0.014, 0.030 * k, P), "chest", 0.0095, 500), ("brass_buckle", buckle(B, B.waist + 0.005, 0.040, 0.9 * k), "chest", 0.0068, 260)]


def waistcoat(B):
    """A buttoned waistcoat over a shirt with full sleeves, a neckerchief, and a satchel."""
    k = B.S[0] / 0.25 * 0.6 + 0.4

    def shirt(P):
        m = mirror(P)
        d = smin(B.torso(m) - 0.012, sleeve(B, m, 1.86, 0.022 * k, 1.02), 0.045)
        return smax(d, B.hips - 0.02 - m[:, 2], 0.02) + 0.003 * noise(m, 12.0)

    def vest(P):
        m = mirror(P)
        d = smax(B.torso(m) - 0.036, np.maximum(B.waist - 0.085 + 0.10 * step(0.03, 0.12, m[:, 0]) - m[:, 2], m[:, 2] - B.throat + 0.01), 0.014)
        d = smax(d, -(np.linalg.norm((m - B.S) * V(1.0, 0.85, 1.0), axis=1) - B.arm[0] * 1.18), 0.014)
        d = smax(d, -smax(m[:, 0] - (0.006 + 0.11 * k * step(B.waist + 0.45 * (B.throat - B.waist), B.throat, m[:, 2])), m[:, 1] + 0.02, 0.012), 0.012)
        return d + 0.003 * noise(m, 16.0)

    def scarf(P):
        R = around(B.torso, 60, B.throat - 0.05)[0][0]
        d = hoop(P, (0, 0.010, B.throat - 0.004), (0.04, -0.14, 1), R * 0.88, 0.036 * k, 0.040 * k)
        q, n = around(B.torso, 0, B.throat - 0.09, 0.04)
        knot = ball(P, q + V(0.01, -0.012, 0.035), 0.036 * k)
        a, _ = blade(P, [q + V(0.0, -0.01, 0.03), q + V(0.055 * k, -0.02, -0.05 * k), q + V(0.075 * k, -0.012, -0.12 * k)], [0.020, 0.036 * k, 0.012], [0.018, 0.012, 0.008], (1, 0, 0.3))
        b, _ = blade(P, [q + V(0.0, -0.01, 0.03), q + V(-0.040 * k, -0.02, -0.06 * k), q + V(-0.050 * k, -0.012, -0.15 * k)], [0.020, 0.036 * k, 0.012], [0.018, 0.012, 0.008], (1, 0, -0.3))
        return smin(smin(d, knot, 0.02), np.minimum(a, b), 0.012) + 0.003 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 24 + P[:, 2] * 60)

    def bag(P):
        q, _ = around(B.torso, 78, B.hips + 0.03, 0.10)
        c = V(-q[0] - 0.035, q[1], B.hips - 0.03)
        d = np.minimum(box(P, c, (0.055 * k, 0.125 * k, 0.098 * k), 0.022), box(P, c + V(-0.010, 0, 0.040 * k), (0.056 * k, 0.131 * k, 0.062 * k), 0.018))
        st = smax(np.abs(B.torso(mirror(P)) - 0.050) - 0.009, np.abs((P[:, 0] + 0.02) * 0.80 - (P[:, 2] - (B.waist + B.throat) * 0.5) * 0.60) - 0.024 * k, 0.006)
        return np.minimum(d, smax(st, B.waist - 0.10 - P[:, 2], 0.01))
    zs = [B.waist + (B.throat - B.waist) * q for q in (0.02, 0.18, 0.34)]
    return [("cloth_shirt", shirt, "all", 0.0120, 3300), ("cloth_top", vest, "chest", 0.0110, 2400), ("cloth_top2", scarf, "chest", 0.0085, 1500), ("leather_belt", bag, "trunk", 0.0095, 1700), ("brass_buckle", dots(B, [(7, z) for z in zs], 0.017 * k, 0.042, 0.009), "chest", 0.0056, 300)]


def tailcoat(B):
    """The night mail's long-tailed coat, with pale lapels and a woolly scarf flying behind."""
    k = B.S[0] / 0.205

    def coat(P):
        m = mirror(P)
        tail = skirt(B, m, B.waist, B.hem - 0.10, 0.45)
        tail = smax(tail, -m[:, 1] - 0.03 + 0.10 * step(B.waist, B.waist - 0.2, m[:, 2]), 0.02)
        d = smin(smax(B.torso(m) - 0.028, B.waist - 0.05 - m[:, 2], 0.02), tail, 0.04)
        d = smin(d, sleeve(B, m, 1.90), 0.045)
        d = smax(d, -smax(m[:, 0] - (0.030 + 0.075 * k * step(B.waist + 0.10, B.throat, m[:, 2])), m[:, 1] + 0.02, 0.015), 0.012)
        return smax(d, m[:, 2] - B.throat + 0.02, 0.02) + 0.004 * noise(m, 12.0)

    def pale(P):
        m = mirror(P)
        p = [around(B.torso, a, z, 0.048)[0] for a, z in ((44, B.throat - 0.06), (34, B.throat - 0.18), (17, B.waist + 0.12))]
        lap, _ = blade(m, p, [0.056 * k, 0.060 * k, 0.012], [0.018, 0.016, 0.010], (0.9, -0.3, 0.3))
        return np.minimum(lap, cuff(B, m, 0.80, 0.020, 0.046))

    def scarf(P):
        R = around(B.torso, 60, B.throat - 0.05)[0][0]
        d = hoop(P, (0, 0.02, B.throat + 0.010), (0.05, -0.16, 1), R * 1.00, 0.060 * k, 0.054 * k)
        d = smin(d, hoop(P, (0, 0.02, B.throat + 0.074 * k), (-0.10, -0.10, 1), R * 0.90, 0.054 * k, 0.054 * k), 0.03)
        z = B.throat + 0.01
        t, _ = blade(P, [(0.09 * k, 0.14, z), (0.16 * k, 0.26, z - 0.10), (0.17 * k, 0.33, z - 0.28), (0.21 * k, 0.40, z - 0.46)], [0.050 * k, 0.076 * k, 0.082 * k, 0.086 * k], [0.032, 0.022, 0.018, 0.016], (1, 0.1, 0.1))
        return smin(d, t, 0.02) + 0.005 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 14 + P[:, 2] * 70) + 0.003 * noise(P, 25.0)
    zs = [B.waist + (B.throat - B.waist) * q for q in (0.10, 0.32, 0.54)]
    return [("cloth_top", coat, "all", 0.0110, 4300), ("cloth_top2", pale, "all", 0.0085, 1300), ("cloth_scarf", scarf, "trunk", 0.0092, 2800), ("cloth_shirt", lambda P: front(B, mirror(P), 0.58), "chest", 0.0120, 420), ("brass_buckle", dots(B, [(21, z) for z in zs], 0.018 * k, 0.034, 0.010), "chest", 0.0056, 360),
            ("glow_badge", dots(B, [(44, B.throat - 0.17)], 0.026 * k, 0.040, 0.010), "chest", 0.0056, 240)]


def frock(B):
    """A full-skirted dress with short puffed sleeves, a belt, and a shawl round the shoulders."""
    k = B.S[0] / 0.25 * 0.6 + 0.4
    low = B.K[2] - 0.02

    def dress(P):
        m = mirror(P)
        d = smin(smax(B.torso(m) - 0.018, B.waist - 0.05 - m[:, 2], 0.02), skirt(B, m, B.waist, low, 0.62), 0.05)
        puff = smax(ell(m, B.S + U * 0.065 * k, (B.arm[0] * 1.34, B.arm[0] * 1.30, B.arm[0] * 1.22)), (m - B.S) @ U - 0.135 * k, 0.02)
        return smin(d, puff + 0.006 * np.sin(np.arctan2(m[:, 1], m[:, 0] - B.S[0]) * 12), 0.03) + 0.002 * noise(m, 12.0)

    def trim(P):
        m = mirror(P)
        p, _ = around(B.torso, 90, B.waist)
        q, _ = around(B.torso, 0, B.waist)
        r = np.hypot(m[:, 0] / (p[0] + 0.03), m[:, 1] / (-q[1] + 0.03))
        a = np.arctan2(m[:, 0], -m[:, 1])
        s = (r - 1.0 - 0.62 * (B.waist - m[:, 2]) / (B.waist - low) - 0.035 * np.sin(a * 11 + 1.5 * noise(m, 4.0))) * min(p[0], -q[1])
        band = smax(np.abs(s) - 0.018, np.abs(m[:, 2] - low - 0.05) - 0.034, 0.010)
        return np.minimum(band, hoop(m, B.S + U * 0.135 * k, U, B.arm[0] * 1.02, 0.018 * k, 0.022 * k))

    def shawl(P):
        m = mirror(P)
        z0 = B.throat - 0.17 * k - 0.05 * np.abs(np.cos(np.arctan2(m[:, 0], -m[:, 1]))) - 0.10 * k * step(0.10, 0.0, m[:, 0])
        out = smin(B.torso(m) - 0.050, ball(m, B.S + V(0, 0, 0.0), B.arm[0] * 1.42), 0.08)
        d = smax(np.abs(out + 0.012 * np.sin(np.arctan2(m[:, 0], -m[:, 1]) * 9 + m[:, 2] * 24)) - 0.016, np.maximum(z0 - m[:, 2], m[:, 2] - B.throat - 0.006), 0.014)
        return smin(d, hoop(m, (0, 0.012, B.throat - 0.008), (0, -0.12, 1), around(B.torso, 60, B.throat - 0.05)[0][0] * 0.90, 0.030 * k, 0.034 * k), 0.03)
    return [("cloth_top", dress, "trunk", 0.0120, 4300), ("cloth_top2", trim, "trunk", 0.0095, 1300), ("cloth_shawl", shawl, "chest", 0.0105, 2000), ("leather_belt", lambda P: ring(B, B.waist + 0.01, 0.030, 0.014, 0.030 * k, P), "chest", 0.0095, 500),
            ("brass_buckle", lambda P: np.minimum(buckle(B, B.waist + 0.01, 0.046, 0.9 * k)(P), dots(B, [(0, B.throat - 0.10 * k)], 0.028 * k, 0.082, 0.012)(P)), "chest", 0.0062, 360)]


def poncho(B):
    """A heavy striped blanket with a hole for the head: all points and folds."""
    k = B.S[0] / 0.25 * 0.6 + 0.4
    top = B.throat
    neck_r = around(B.torso, 60, B.throat - 0.05)[0][0]

    def cone(m):
        a = np.arctan2(m[:, 0], -m[:, 1])
        low = B.waist - 0.02 - 0.13 * k * np.abs(np.cos(a)) ** 3 + 0.05 * np.abs(np.sin(2 * a))
        # It lies on the shoulders and upper arms, and from there it simply hangs
        L = np.linalg.norm(B.E - B.S)
        z1 = B.S[2] - 0.62 * L
        q = np.stack([m[:, 0], m[:, 1], np.maximum(m[:, 2], z1)], axis=1)
        s = smin(B.torso(q) - 0.048, chain(q, [B.S * V(0.5, 1, 1) + V(0, 0, 0.02), B.S + V(0, 0, 0.008), B.S + U * L * 0.80], [B.arm[0] * 1.22, B.arm[0] * 1.26, B.arm[0] * 1.42], 0.04), 0.16 * k)
        s = smin(s, ell(m, (0, 0.012, B.throat - 0.05), (B.S[0] * 0.72, B.S[0] * 0.60, 0.075 * k)), 0.08 * k)
        fall = np.maximum(z1 - m[:, 2], 0)
        return s - 0.16 * fall + 0.017 * k * np.sin(a * 9 + 1.2 * noise(m, 3.0)) * np.clip((top - m[:, 2]) * 3.2, 0, 1), low, a

    def cloth(P):
        m = mirror(P)
        s, low, a = cone(m)
        hole = np.where(m[:, 2] > top - 0.09 * k, neck_r * 0.72 - np.hypot(m[:, 0], m[:, 1] - 0.012), -1.0)
        return smax(np.abs(s) - 0.015, np.maximum(low - m[:, 2], hole), 0.014) + 0.002 * noise(m, 18.0)

    def stripe(P):
        m = mirror(P)
        s, low, a = cone(m)
        h = m[:, 2] - low
        band = np.minimum(np.abs(h - 0.060 * k) - 0.026 * k, np.abs(h - 0.150 * k) - 0.012 * k)
        d = smax(np.abs(s) - 0.021, band, 0.007)
        neck = hoop(m, (0, 0.012, top + 0.018), (0, -0.12, 1), neck_r * 0.92, 0.044 * k, 0.056 * k)
        return np.minimum(d, neck + 0.003 * np.sin(a * 40))
    return [("cloth_top", cloth, "all", 0.0110, 3600), ("cloth_top2", stripe, "all", 0.0090, 2400), ("cloth_shirt", lambda P: smin(under(B, mirror(P)), sleeve(B, mirror(P), 1.86, 0.012), 0.04), "all", 0.0130, 1700),
            ("brass_buckle", lambda P: ball(P, around(B.torso, 0, B.throat - 0.10, 0.09)[0], 0.028 * k), "chest", 0.0070, 160)]


def bell(B):
    """A Keeper's body: a porcelain bell with gold seams, hung on a jointed frame."""
    k = B.S[0] / 0.205

    def shape(m):
        z = np.clip((B.throat - m[:, 2]) / (B.throat - 0.10), 0, 1)
        r = 0.070 * k + 0.135 * k * np.clip(z * 3.2, 0, 1) ** 0.6 + 0.02 * k - 0.050 * k * np.exp(-((z - 0.42) / 0.13) ** 2) + 0.155 * k * step(0.42, 1.0, z) ** 1.2
        return (np.hypot(m[:, 0], m[:, 1] * 1.10) - r) * 0.92

    def china(P):
        m = mirror(P)
        d = smax(shape(m), np.maximum(0.105 - m[:, 2], m[:, 2] - B.throat), 0.024)
        a = np.arctan2(m[:, 0], -m[:, 1])
        d = d + 0.007 * np.exp(-((np.abs(a - 0.52) * np.hypot(m[:, 0], m[:, 1])) / 0.006) ** 2) * step(B.waist, B.waist - 0.05, m[:, 2])
        upper = cap(m, B.S + U * 0.035, B.E - U * 0.045, 0.066 * k, 0.056 * k)
        lower = cap(m, B.E + U * 0.045, B.W - U * 0.035, 0.060 * k, 0.050 * k)
        return np.min(np.stack([d, upper, lower, ball(m, B.S, 0.082 * k)]), axis=0)

    def gold(P):
        m = mirror(P)
        r = np.hypot(m[:, 0], m[:, 1] * 1.10)
        d = smax(np.abs(shape(m)) - 0.012, np.min(np.stack([np.abs(m[:, 2] - z) - h for z, h in ((B.throat - 0.012, 0.022), (B.waist + 0.02, 0.016), (0.135, 0.028))]), axis=0), 0.006)
        d = np.minimum(d, np.minimum(ball(m, B.E, 0.052 * k), np.minimum(hoop(m, B.W - U * 0.03, U, 0.050 * k, 0.014), hoop(m, B.S + U * 0.05, U, 0.066 * k, 0.012))))
        return np.minimum(d, cap(P, (0, 0.0, B.throat - 0.02), (0, 0.0, B.throat + 0.13), 0.040 * k))
    zb = B.waist + (B.throat - B.waist) * 0.52

    def light(P):
        p = V(0, -np.abs(zb) * 0, zb)
        ys = np.linspace(-0.5, 0, 900)
        y = ys[np.argmax(shape(np.stack([np.zeros(900), ys, np.full(900, zb)], axis=1)) < 0)]
        return np.minimum(ell(P, (0, y, zb), (0.032 * k, 0.016, 0.052 * k)), smax(np.abs(shape(mirror(P))) - 0.009, np.abs(P[:, 2] - 0.185) - 0.007, 0.004))
    return [("enamel_body", china, "all", 0.0110, 4600), ("brass_seam", gold, "all", 0.0085, 2600), ("glow_core", light, "trunk", 0.0070, 500)]


# Which clothes are cut for which figure
WARDROBE = {
    "big": {"captain": captain, "dungarees": dungarees, "robe": robe, "armor": armor, "jumper": jumper},
    "small": {"apron": apron, "jumper": jumper, "jacket": jacket, "frock": frock, "poncho": poncho},
    "tall": {"tailcoat": tailcoat, "waistcoat": waistcoat, "robe": robe, "poncho": poncho, "bell": bell},
    "mid": {"jacket": jacket, "waistcoat": waistcoat, "dungarees": dungarees, "frock": frock, "poncho": poncho, "armor": armor, "captain": captain},
}
