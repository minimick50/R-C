"""Hair and beards: a thin cap with a proper hairline, and locks laid over it along the shape of the head.

A lock is a path of (round, up, out) points: degrees round the head from the forehead (right is positive, 180 the nape), degrees up from
level, and how far off the scalp. on() turns that into a place, so that a style can be written down the way a hairdresser would say it.
"""
import math

import numpy as np

from people_head import HC, MW, face, lips
from sculpt import V, ball, blade, cap, chain, ell, hoop, mirror, noise, smax, smin, step

MID = V(0, 0.028, 0.050)


def skull(q):
    m = mirror(q)
    d = smin(ell(m, (0, 0.030, 0.066), (0.149, 0.170, 0.150)), ell(m, (0, 0.012, -0.030), (0.122, 0.140, 0.118)), 0.07)
    return smin(d, cap(m, (0, 0.045, -0.085), (0, 0.030, -0.20), 0.062, 0.058), 0.05)


def out_from(field, mid, way):
    t = np.linspace(0.02, 0.32, 300)
    d = field(mid + t[:, None] * way)
    return t[np.argmax(d > 0)]


def on(az, el, h=0.0):
    a, e = math.radians(az), math.radians(el)
    way = V(math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))
    return MID + way * (out_from(skull, MID, way) + h)


def catmull(P, n):
    K = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]])
    out = []
    m = len(K) - 3
    for i in range(n):
        x = i / (n - 1) * m
        a = min(int(x), m - 1)
        f = x - a
        p0, p1, p2, p3 = K[a:a + 4]
        out.append(0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
    return np.array(out)


class Lock:
    """One lock of hair: broad in the middle, drawn to a point, lying flat on the head."""

    def __init__(self, pts, w, t, n=8, root=0.7, tip=0.12, flat=None):
        P = catmull(np.array([on(*p) if isinstance(p, tuple) else p for p in pts], float), n)
        k = np.linspace(0, 1, n)
        prof = np.minimum(root + (1 - root) * np.sin(np.clip(k / 0.45, 0, 1) * math.pi / 2), tip + (1 - tip) * np.clip((1 - k) / 0.55, 0, 1) ** 0.75)
        self.pts, self.w, self.t = P, w * prof, t * np.maximum(prof, 0.35)
        ups = []
        for i in range(n - 1):
            way = P[i + 1] - P[i]
            mid = (P[i] + P[i + 1]) / 2
            nrm = (mid - MID) * V(1, 1, 0.8 if mid[2] > 0 else 0.0) if flat is None else V(*flat)
            u = np.cross(nrm, way)
            ups.append(u / max(np.linalg.norm(u), 1e-9))
        self.up = ups
        r = w + 0.03
        self.lo, self.hi = P.min(axis=0) - r, P.max(axis=0) + r


def comb(q, d, locks, k=0.010, grain=0.0022):
    """Lays the locks over d. Each has fine strands running along it."""
    d = d.copy()
    for L in locks:
        near = np.all((q > L.lo) & (q < L.hi), axis=1)
        if not near.any():
            continue
        p = q[near]
        e, along = blade(p, L.pts, L.w, L.t, L.up)
        i = np.minimum((along * (len(L.pts) - 1)).astype(int), len(L.up) - 1)
        o = p - L.pts[i]
        side = np.einsum("ij,ij->i", o, np.array(L.up)[i])
        e = e + grain * np.sin(side * 520)
        d[near] = smin(d[near], e, k)
    return d


def hairline(q, front, side, back, wave=0.0):
    """Positive above it: its height at the forehead, over the ears and at the nape."""
    a = np.arctan2(np.abs(q[:, 0]), -q[:, 1])
    line = front + 0.020 * np.exp(-((a - 0.66) / 0.20) ** 2) - 0.006 * np.exp(-(a / 0.22) ** 2)
    line = line + (side - line) * step(0.86, 1.22, a) + (back - side) * step(1.80, 2.35, a)
    return q[:, 2] - line + wave * np.sin(np.arctan2(q[:, 0], -q[:, 1]) * 24)


def ear_gap(q, d, r=0.050):
    """Cuts the hair round the ear."""
    m = mirror(q)
    return smax(d, -ell(m, (0.158, 0.026, -0.004), (0.045, r * 0.72, r)), 0.008)


def cap_of(q, h, front, side, back, wave=0.003):
    a = np.arctan2(q[:, 0], q[:, 1] + 0.03)
    s = 0.5 + 0.5 * np.sin(a * 46 + 4 * noise(q, 7.0) + q[:, 2] * 14)
    return smax(skull(q) - h - 0.0018 * s, -hairline(q, front, side, back, wave), 0.009)


# ------------------------------------------------------------ men's
def crop(P):
    q = P - HC
    return ear_gap(q, cap_of(q, 0.010, 0.146, -0.030, -0.105))


def lerp(a, b, t):
    return a + (b - a) * t


def _short():
    L = []
    for i in range(11):
        u = i / 10
        a0, e0 = lerp(-24, -118, u), lerp(37, 66, u)
        lift = 0.030 * (1 - u) ** 2 + 0.022
        L.append(Lock([(a0, e0, 0.004), (lerp(-8, -170, u) if u < 0.5 else lerp(-90, -165, u), lerp(50, 82, u), lift), (lerp(20, 95, u), lerp(47, 62, u), lift * 0.95), (lerp(52, 128, u), lerp(33, 30, u), 0.014)], 0.030, 0.0165))
    for i in range(7):
        u = i / 6
        L.append(Lock([(lerp(-24, -118, u), lerp(39, 66, u), 0.006), (lerp(-44, -122, u), lerp(37, 46, u), 0.018), (lerp(-62, -134, u), lerp(17, 14, u), 0.010)], 0.026, 0.010))
    return L


SHORT = _short()


def short(P):
    q = P - HC
    return ear_gap(q, comb(q, cap_of(q, 0.012, 0.150, -0.028, -0.110), SHORT, 0.014))


def _tufts(n, low, front, long, out, seed, w=0.024):
    r = np.random.default_rng(seed)
    L = []
    for i in range(n):
        z = 1 - (i + 0.5) / n * (1 - math.sin(math.radians(low)))
        el = math.degrees(math.asin(z))
        az = (i * 137.508) % 360 - 180
        if abs(az) < 62 and el < front:
            continue
        twist = r.uniform(-16, 16)
        reach = long * r.uniform(0.8, 1.2)
        fwd = -1 if abs(az) < 90 else 1
        L.append(Lock([(az, el, -0.004), (az + twist * 0.5, el - 8 * fwd * 0.2 + 2, 0.018 + out * 0.4), (az * (0.86 if abs(az) < 100 else 1.04) + twist, max(low - 6, el - reach * 260), 0.022 + out * r.uniform(0.7, 1.2))], w * r.uniform(0.85, 1.15), 0.0125, 7, 0.8, 0.10))
    return L


MESSY = _tufts(64, 12, 42, 0.055, 0.020, 4, 0.027) + [Lock([(a, 37, 0.002), (a * 1.1 + 5, 48, 0.034), (a * 1.45 + 13, 40, 0.044)], 0.027, 0.0155, 7, 0.85, 0.12) for a in (-36, -20, -5, 11, 27, 41)]


def messy(P):
    q = P - HC
    return ear_gap(q, comb(q, cap_of(q, 0.014, 0.150, -0.030, -0.112), MESSY, 0.012), 0.044)


SLICK = [Lock([(a, 35 + 0.10 * abs(a), 0.002), (a * 1.02, 52, 0.030 - 0.00018 * abs(a)), (a * 1.25, 78, 0.026), (180 - (90 - a) * 0.42 if a > 0 else -180 + (90 + a) * 0.42, 52, 0.019), (180 - (90 - a) * 0.34 if a > 0 else -180 + (90 + a) * 0.34, 12, 0.012)], 0.0195, 0.0105, 11, 0.8, 0.25)
         for a in (-68, -56, -44, -32, -21, -10, 1, 12, 23, 34, 45, 57, 69)]


def slick(P):
    q = P - HC
    return ear_gap(q, comb(q, cap_of(q, 0.010, 0.152, -0.026, -0.108), SLICK, 0.008))


THIN = [Lock([(s * a, e, 0.004), (s * (a + 14), e - 5, 0.022), (s * (a + 30), e - 14, 0.030)], 0.022, 0.011, 7, 0.8, 0.12) for s in (1, -1) for a, e in ((66, 16), (82, 20), (98, 17), (114, 20), (130, 14), (146, 18), (160, 12), (74, 4), (106, 4), (124, 0), (142, 2), (164, 0))]


def thin(P):
    """What is left of it."""
    q = P - HC
    band = smax(cap_of(q, 0.012, 0.30, -0.032, -0.105), q[:, 2] - 0.062 - 0.03 * step(0.0, 0.12, q[:, 1]), 0.012)
    return ear_gap(q, comb(q, band, THIN), 0.046)


def _curls(n, low, front, r0, h, seed):
    r = np.random.default_rng(seed)
    out = []
    for i in range(n):
        z = 1 - (i + 0.5) / n * (1 - math.sin(math.radians(low)))
        el, az = math.degrees(math.asin(z)), (i * 137.508) % 360 - 180
        if abs(az) < 66 and el < front + r.uniform(-3, 3):
            continue
        out.append((on(az, el, h + r.uniform(-0.004, 0.006)), r0 * r.uniform(0.86, 1.14)))
    return out


CURLS = _curls(150, -16, 39, 0.0245, 0.022, 7)


def curly(P):
    q = P - HC
    d = cap_of(q, 0.022, 0.156, -0.020, -0.100)
    for c, r in CURLS:
        near = np.all(np.abs(q - c) < r + 0.016, axis=1)
        if near.any():
            p = q[near] - c
            swirl = np.arctan2(p[:, 0], p[:, 2]) + np.linalg.norm(p, axis=1) * 210
            d[near] = smin(d[near], np.linalg.norm(p, axis=1) - r - 0.0016 * np.sin(swirl * 2), 0.007)
    return ear_gap(q, d, 0.040)


# ------------------------------------------------------------ women's
def _swept(base, n=17, h=0.020, skip=0):
    """All of it drawn back to one place."""
    L = []
    for i in range(n):
        az = -172 + 344 * i / (n - 1)
        a = abs(az)
        el = 36 + 0.10 * a if a < 46 else lerp(40, 4, min(1, (a - 46) / 44)) if a < 90 else lerp(6, -22, (a - 90) / 90)
        s = 1 if az >= 0 else -1
        L.append(Lock([(az, el, 0.002), (s * lerp(a, 180, 0.30), max(el + 18, 26), h), (s * lerp(a, 180, 0.66), 38, h * 0.95), base], 0.0265, 0.0115, 9, 0.85, 0.45))
    return L


KNOT = V(0, 0.182, 0.150)
BUN = _swept(KNOT)
WISPS = [Lock([(s * 52, 38, 0.006), (s * 64, 20, 0.022), (s * 74, -4, 0.020), (s * 70, -24, 0.018)], 0.012, 0.006, 9, 0.7, 0.1) for s in (1, -1)]


def bun(P):
    q = P - HC
    d = comb(q, cap_of(q, 0.010, 0.152, -0.022, -0.118), BUN + WISPS)
    p = q - (KNOT + V(0, 0.028, 0.012))
    a = np.arctan2(p[:, 0], p[:, 2])
    r = np.linalg.norm(p, axis=1)
    knot = ell(p, (0, 0, 0), (0.060, 0.050, 0.058)) - 0.0065 * np.sin(a * 3 + r * 120) - 0.0015 * np.sin(a * 18 + r * 300)
    return smin(smin(d, knot, 0.008), hoop(p, (0, -0.030, -0.010), (0, 1, 0.45), 0.034, 0.011), 0.006)


def _fall(s, az, end, curl, sway=0.0, h=0.022, w=0.036):
    """From the crown over the side of the head and straight down."""
    a = math.radians(az)
    side = V(math.sin(a) * 0.168, 0.026 - math.cos(a) * 0.150, 0.0)
    P = [on(s * lerp(az, 90, 0.2), 72, 0.014), on(s * az, 46, h + 0.004), on(s * az, 14, h), V(s * side[0], side[1], -0.090), V(s * (side[0] + 0.006 + sway), side[1] + 0.004, lerp(-0.090, end, 0.6)), V(s * (side[0] + curl), side[1] + (-curl if az < 100 else curl) * 0.6, end)]
    return Lock([p for p in P], w, 0.0150, 12, 0.7, 0.30, None)


def _long(end, curl, back_end):
    L = []
    for s in (1, -1):
        for az, e in ((74, end), (92, end - 0.02), (110, back_end), (128, back_end - 0.02), (146, back_end - 0.03), (163, back_end - 0.035), (178, back_end - 0.04)):
            L.append(_fall(s, az, e, curl))
    # the parting, and the two halves of the fringe
    for i, (e, a1) in enumerate(((41, 50), (50, 60), (61, 74), (73, 88))):
        L.append(Lock([(-14, e - 4, 0.004), (18, e + 6, 0.030), (a1 * 0.86, e * 0.72, 0.026), (a1 + 18, 6, 0.020)], 0.031, 0.013, 10, 0.75, 0.2))
        L.append(Lock([(-16, e - 4, 0.004), (-40, e + 1, 0.026), (-a1, e * 0.62, 0.024), (-a1 - 16, 4, 0.020)], 0.031, 0.013, 10, 0.75, 0.2))
    return L


LONG = _long(-0.250, 0.016, -0.330)
BOB = _long(-0.128, -0.020, -0.140)


def longer(P):
    q = P - HC
    d = cap_of(q, 0.014, 0.152, -0.10, -0.13)
    back = smax(ell(q, (0, 0.060, -0.120), (0.150, 0.098, 0.235)), -(q[:, 1] - 0.010 + 0.05 * step(0.02, 0.12, q[:, 2])), 0.02)
    return comb(q, smin(d, back, 0.02), LONG, 0.014)


def bob(P):
    q = P - HC
    d = cap_of(q, 0.014, 0.152, -0.06, -0.13)
    back = smax(ell(q, (0, 0.042, -0.030), (0.152, 0.122, 0.118)), -(q[:, 1] + 0.012 + 0.03 * step(0.02, 0.12, q[:, 2])), 0.02)
    return comb(q, smin(d, back, 0.02), BOB, 0.014)


def _tucked():
    """What shows below a hat."""
    L = []
    for s in (1, -1):
        for az, e in ((70, -0.215), (86, -0.255), (104, -0.285), (124, -0.300), (145, -0.310), (166, -0.315)):
            L.append(_fall(s, az, e, 0.014, 0.0, 0.012, 0.034))
    return L


TUCKED = _tucked()


def tucked(P):
    q = P - HC
    d = cap_of(q, 0.008, 0.150, -0.10, -0.13)
    back = smax(ell(q, (0, 0.056, -0.110), (0.146, 0.094, 0.215)), -(q[:, 1] - 0.014), 0.02)
    d = comb(q, smin(d, back, 0.02), TUCKED, 0.012)
    return smax(d, smax(q[:, 2] - 0.085, 0.010 - (skull(q)), 0.004) - 1.0 * (skull(q) < 0.0105), 0.004)


HIGH = V(0, 0.178, 0.168)
PONY = _swept(HIGH, 17, 0.018)
FRINGE = [Lock([(a - 6, 56, 0.004), (a, 47, 0.026), (a * 1.25 + 5, 30, 0.020)], 0.024, 0.0115, 7, 0.8, 0.22) for a in (-40, -27, -14, -1, 12, 25, 38)]
TAIL = [Lock([HIGH + V(x * 0.4, 0.010, z * 0.3), HIGH + V(x, 0.075, 0.030 + z), HIGH + V(x * 1.5, 0.118, -0.060 + z * 0.5), HIGH + V(x * 1.4, 0.100, -0.180), HIGH + V(x * 0.8 + 0.01, 0.125, -0.290 + abs(x))], 0.030, 0.020, 11, 0.55, 0.10, (0, 1, 0.4)) for x, z in ((-0.028, 0.0), (0.0, 0.016), (0.028, 0.0), (0.012, -0.018), (-0.014, -0.014))]


def pony(P):
    q = P - HC
    d = comb(q, cap_of(q, 0.010, 0.152, -0.022, -0.118), PONY + FRINGE + WISPS)
    d = comb(q, d, TAIL)
    return smin(d, hoop(q, HIGH + V(0, 0.020, 0.004), (0, 1, 0.35), 0.026, 0.011, 0.014), 0.004)


PLAIT = V(0.045, 0.158, -0.030)
BACK = _swept(PLAIT, 17, 0.018)
ROPE = catmull(np.array([PLAIT, PLAIT + V(0.045, 0.012, -0.070), (0.150, 0.070, -0.185), (0.178, -0.030, -0.270), (0.150, -0.098, -0.365), (0.140, -0.115, -0.450)], float), 13)


def braid(P):
    q = P - HC
    d = comb(q, cap_of(q, 0.010, 0.152, -0.024, -0.118), BACK + FRINGE[:3] + WISPS[1:])
    for i in range(12):
        a, b = ROPE[i], ROPE[i + 1]
        way = (b - a) / np.linalg.norm(b - a)
        side = np.cross(way, V(0, 0, 1) if abs(way[2]) < 0.9 else V(0, 1, 0))
        side /= np.linalg.norm(side)
        r = 0.031 * (1 - 0.35 * i / 11)
        for k in (-1, 1):
            c = (a + b) / 2 + side * k * r * 0.52
            tip = c + way * r * 0.9 - side * k * r * 0.8
            d = smin(d, cap(q, c - way * r * 0.7 + side * k * r * 0.25, tip, r * 0.62, r * 0.42), 0.004)
    end = ROPE[-1]
    way = (ROPE[-1] - ROPE[-2]) / np.linalg.norm(ROPE[-1] - ROPE[-2])
    d = np.minimum(d, hoop(q, end, tuple(way), 0.014, 0.008, 0.010))
    return smin(d, cap(q, end + way * 0.012, end + way * 0.060, 0.019, 0.005), 0.004)


# ------------------------------------------------------------ beards
def cheek_line(m, high):
    a = np.arctan2(m[:, 0], -m[:, 1])
    return -0.128 + (0.128 + high) * step(0.40, 1.15, a), a


def _face_on(az, z, h):
    a = math.radians(az)
    way = V(math.sin(a), -math.cos(a), 0)
    mid = V(0, 0, z)
    t = np.linspace(0.02, 0.24, 300)
    d = face(mid + t[:, None] * way)
    return mid + way * (t[np.argmax(d > 0)] + h)


BEARD = [Lock([_face_on(a, lerp(-0.128, -0.050, min(1, abs(a) / 70)), 0.004), _face_on(a, lerp(-0.165, -0.105, min(1, abs(a) / 70)), 0.022), V(*(_face_on(a * 0.8, -0.165, 0.012) * V(0.86, 0.92, 0) + V(0, 0, lerp(-0.262, -0.170, min(1, abs(a) / 74)))))], 0.021, 0.013, 8, 0.8, 0.15, (math.sin(math.radians(a)), -math.cos(math.radians(a)), 0)) for a in (-74, -60, -47, -35, -23, -11, 0, 11, 23, 35, 47, 60, 74)]


def beard(P):
    q = P - HC
    m = mirror(q)
    top, a = cheek_line(m, 0.004)
    skin = face(q)
    reg = np.maximum(m[:, 2] - top, a - 1.62)
    reg = np.maximum(reg, -ell(m, (0, -0.150, -0.112), (MW + 0.006, 0.06, 0.021)))
    d = smax(skin - 0.011 - 0.002 * np.sin(np.arctan2(q[:, 0], -q[:, 1]) * 60), reg, 0.008)
    d = smax(d, -(m[:, 2] + 0.235), 0.02)
    return smin(comb(q, d, BEARD), tash(P), 0.004)


def tash(P):
    q = P - HC
    m = mirror(q)
    return comb(m, np.full(len(m), 1.0), TASH, 0.006)


TASH = [Lock([_face_on(2, -0.084, 0.006), _face_on(14, -0.087, 0.013), _face_on(27, -0.098, 0.011), _face_on(38, -0.104, 0.013)], 0.0125, 0.0105, 8, 0.75, 0.15, (0.2, -1, 0)),
        Lock([_face_on(5, -0.080, 0.005), _face_on(18, -0.084, 0.011), _face_on(32, -0.092, 0.010)], 0.0095, 0.0085, 7, 0.75, 0.15, (0.2, -1, 0))]
GOATEE = [Lock([_face_on(a, -0.137, 0.004), _face_on(a, -0.163, 0.017), V(a * 0.0004, -0.128, -0.236 + abs(a) * 0.0009)], 0.015, 0.012, 7, 0.85, 0.12, (0, -1, 0)) for a in (-26, -13, 0, 13, 26)]


def goatee(P):
    q = P - HC
    m = mirror(q)
    d = smax(face(q) - 0.009, np.maximum(np.maximum(m[:, 0] - 0.046, m[:, 2] + 0.134), -(m[:, 2] + 0.200)), 0.008)
    return smin(comb(q, smax(d, m[:, 1] + 0.05, 0.01), GOATEE), tash(P), 0.004)


#: name: (field, triangles, cell)
STYLES = {
    "H_crop": (crop, 1300, 0.0060), "H_short": (short, 3200, 0.0048), "H_messy": (messy, 3800, 0.0048), "H_slick": (slick, 3000, 0.0046), "H_thin": (thin, 2400, 0.0050),
    "H_curly": (curly, 4400, 0.0050), "H_bun": (bun, 3600, 0.0048), "H_long": (longer, 3900, 0.0052), "H_bob": (bob, 3400, 0.0050), "H_pony": (pony, 4200, 0.0050),
    "H_braid": (braid, 4400, 0.0048), "H_tuck": (tucked, 3000, 0.0054), "H_beard": (beard, 3200, 0.0046), "H_tash": (tash, 700, 0.0034), "H_goatee": (goatee, 1500, 0.0040),
}
LADIES = ("H_bun", "H_long", "H_bob", "H_pony", "H_braid")
BOX = (HC + V(-0.27, -0.24, -0.56), HC + V(0.27, 0.36, 0.33))
