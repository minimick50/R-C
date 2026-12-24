"""Heads for everybody who is not Jax: a man's and a woman's face from one field, with the eyes set behind proper lids.

Everything is measured in q, from the middle of the head (HC). x is folded, so the right side makes the left. The mouth is modelled
open and folded shut, which gives it an inside. `f` runs from 0, a man, to 1, a woman; the other numbers are what person_rig.gd mixes
to make one face differ from the next.
"""
import math

import numpy as np

from sculpt import V, ball, box, cap, chain, disc, ell, hoop, mirror, noise, smax, smin, step

HC = V(0.0, -0.015, 1.885)
EYE = V(0.0610, -0.0895, 0.018)
EYE_R = 0.0540
MW = 0.054
MH = V(0, -0.030, -0.080)
MO = math.radians(17)
SHAPES = ("wide", "long", "nose", "jaw", "soft")


def lips(x):
    """The line between the lips: a friendly mouth turns up at the corners."""
    return -0.1115 + 3.6 * x * x


def tilt(f):
    return math.radians(3 + 5 * f)


def eye_local(m, f):
    x, z = m[:, 0] - EYE[0], m[:, 2] - EYE[2]
    c, s = math.cos(tilt(f)), math.sin(tilt(f))
    return x * c + z * s, -x * s + z * c


def lid_line(x, f):
    """Upper and lower edge of the opening at x across the eye."""
    a = 0.0450
    k = np.clip(1 - (np.minimum(np.abs(x), a) / a) ** 2, 0, 1)
    up = (0.0275 + 0.0050 * f) * k ** 0.60 * (1 - 1.6 * (x + 0.004) * (1 - f) * 0.6)
    lo = -(0.0215 + 0.003 * f) * k ** 0.70
    return up, lo, a


def opening(m, f):
    x, z = eye_local(m, f)
    up, lo, a = lid_line(x, f)
    return np.maximum(np.maximum(z - up, lo - z) * 0.85, np.abs(x) - a)


def face(q, f=0.0, wide=0.0, long=0.0, nose=0.0, jaw=0.0, soft=0.0):
    m = mirror(q)
    g = 1.0 - f
    lo = 0.016 * long
    w = 1.0 + 0.09 * wide
    # skull and the front of the face
    d = ell(m, (0, 0.030, 0.066), (0.149, 0.170, 0.150))
    d = smin(d, ell(m, (0, -0.030, -0.020 - lo * 0.5), (0.122 * w, 0.122, 0.128 + lo * 0.5)), 0.07)
    # jaw: from below the ear to the chin
    jw = (0.092 + 0.006 * g + 0.012 * jaw) * w - 0.010 * f
    jz = -0.108 - lo - 0.006 * jaw + 0.006 * f
    cz = -0.172 - lo + 0.008 * f
    d = smin(d, chain(m, [(jw + 0.006, 0.030, -0.040), (jw - 0.004, 0.004, jz + 0.006), (0.050 + 0.010 * jaw, -0.066, cz + 0.020), (0.0, -0.092, cz + 0.006)],
                      [0.040, 0.041 + 0.004 * jaw, 0.040 + 0.004 * jaw, 0.036 + 0.003 * g], 0.05), 0.075)
    d = smin(d, ell(m, (0.0, -0.104 - 0.003 * g, cz + 0.004), (0.026 + 0.014 * g + 0.010 * jaw, 0.026, 0.022)), 0.045)
    d = smin(d, ell(m, (0.070 * w, -0.040, -0.074), (0.048, 0.062, 0.058)), 0.07)
    # cheeks: high and round on a woman, flatter on a man, full on somebody soft
    d = smin(d, ell(m, (0.078 * w, -0.082, -0.040 + 0.006 * f), (0.044, 0.037, 0.031 + 0.004 * f)), 0.05)
    d = smin(d, ball(m, (0.076 * w, -0.062, -0.086), 0.030 + 0.022 * soft + 0.004 * f), 0.06)
    d = smin(d, ell(m, (0, -0.092, -0.100), (0.056, 0.040, 0.042)), 0.045)
    # brow
    d = smin(d, chain(m, [(0.012, -0.133, 0.058), (0.055, -0.128, 0.068), (0.104, -0.090, 0.058)], [0.017 + 0.007 * g, 0.018 + 0.006 * g, 0.018], 0.02), 0.032)
    d = smax(d, -ell(m, (0.058, -0.170, 0.014), (0.038, 0.034, 0.028)), 0.030)
    # nose
    ns = 1.0 + 0.45 * nose - 0.16 * f
    tip = V(0, -0.166 - 0.016 * nose + 0.006 * f, -0.044 - 0.008 * nose + 0.006 * f)
    d = smin(d, chain(m, [(0, -0.126, 0.046), (0, -0.142 - 0.006 * nose, 0.004), tuple(tip)], [0.0125, 0.0125 * ns, 0.0185 * ns], 0.015), 0.024)
    d = smin(d, ell(m, (0.0165 * ns, -0.142 - 0.008 * nose, tip[2] - 0.004), (0.0125 * ns, 0.0175, 0.0125 * ns)), 0.012)
    d = smax(d, -ell(m, (0.0095 * ns, tip[1] + 0.012, tip[2] - 0.0185 * ns), (0.0052, 0.0085, 0.0050)), 0.006)
    # ear: a proper bowl with a rim and a lobe, standing a little off the head
    ex = V(0.140, 0.030, 0.000)
    n = V(0.86, -0.42, 0.10)
    n /= np.linalg.norm(n)
    up = V(0.12, 0.18, 1.0)
    up -= n * (up @ n)
    up /= np.linalg.norm(up)
    side = np.cross(up, n)
    e = m - (ex + n * 0.014)
    a, b, c = e @ side, e @ up, e @ n
    ear = np.sqrt((a / 0.0265) ** 2 + ((b - 0.002) / 0.041) ** 2 + (c / 0.013) ** 2)
    ear = (ear - 1) * 0.013
    bowl = (np.sqrt(((a + 0.002) / 0.0175) ** 2 + ((b - 0.007) / 0.027) ** 2 + ((c - 0.013) / 0.013) ** 2) - 1) * 0.013
    ear = smax(ear, -bowl, 0.006)
    ear = smin(ear, ell(np.stack([a, b, c], axis=1), (-0.003, -0.034, 0.000), (0.0125, 0.013, 0.0105)), 0.012)
    d = smin(d, ear, 0.012)
    # neck
    nr = 0.053 + 0.016 * g
    d = smin(d, cap(m, (0, 0.040, -0.085), (0, 0.022, -0.32), nr + 0.002, nr), 0.045)
    # lips
    z = m[:, 2] - lips(np.minimum(m[:, 0], 0.066))
    fr = step(-0.055, -0.085, m[:, 1])
    end = np.clip(1 - (m[:, 0] / (MW + 0.004)) ** 2, 0, 1) ** 0.6
    bow = 1.0 - 0.35 * np.exp(-((m[:, 0]) / 0.006) ** 2)
    top = np.exp(-((z - 0.0072) / 0.0066) ** 2) * (0.0058 + 0.0034 * f) * bow
    low = np.exp(-((z + 0.0092) / 0.0082) ** 2) * (0.0078 + 0.0034 * f) * step(MW, MW * 0.35, m[:, 0])
    under = np.exp(-((z + 0.026) / 0.010) ** 2) * 0.004 * step(0.042, 0.0, m[:, 0])
    d = d - (top + low - under) * end * fr
    # a crease from the nose round the corner of the mouth
    d = d + 0.0018 * (1 + g) * np.exp(-((m[:, 0] - 0.040 - 0.32 * np.clip(-0.045 - m[:, 2], 0, 0.08)) / 0.006) ** 2) * step(-0.045, -0.060, m[:, 2]) * step(-0.125, -0.100, m[:, 2]) * fr
    # lids: a shell round the eye, joined to the face, with an almond cut out of it
    d = smin(d, ball(m, EYE, EYE_R + 0.0068), 0.018)
    x, zz = eye_local(m, f)
    upl, _, _ = lid_line(x, f)
    d = d + 0.0030 * np.exp(-((zz - upl - 0.0105) / 0.0032) ** 2) * step(0.049, 0.034, np.abs(x)) * step(-0.09, -0.11, m[:, 1])
    cut = np.maximum(opening(m, f), m[:, 1] + 0.085)
    d = smax(d, -cut, 0.0022)
    return smax(d, -ball(m, EYE, EYE_R + 0.0012), 0.0015)


def spread(x):
    return np.clip(1 - (x / MW) ** 2, 0, 1) ** 0.62


def turn(q, a):
    out = q.copy()
    z0 = lips(np.minimum(np.abs(q[:, 0]), 0.066))
    y, z = q[:, 1] - MH[1], q[:, 2] - z0
    out[:, 1] = MH[1] + y * np.cos(a) - z * np.sin(a)
    out[:, 2] = z0 + y * np.sin(a) + z * np.cos(a)
    return out


def face_open(f):
    def go(P):
        q = P - HC
        a = MO * spread(q[:, 0])
        z = q[:, 2] - lips(np.minimum(np.abs(q[:, 0]), 0.066))
        up = face(q, f)
        near = (np.abs(q[:, 0]) < 0.09) & (q[:, 1] < 0.03) & (q[:, 2] < 0.0)
        out = up.copy()
        if near.any():
            qn, an, zn, un = q[near], a[near], z[near], up[near]
            b = turn(qn, -an)
            lo = face(b, f)
            zl = b[:, 2] - lips(np.minimum(np.abs(qn[:, 0]), 0.066))
            u = smax(un, -(zn - 0.020 * step(-0.005, -0.020, un)), 0.0045)
            v = smax(lo, zl + 0.016 * step(-0.005, -0.020, lo), 0.0045)
            out[near] = smin(smin(u, v, 0.005), smax(un, -(qn[:, 1] - MH[1] + 0.010), 0.02), 0.005)
        return out
    return go


def jaw_w(P):
    q = P - HC
    a = MO * spread(q[:, 0]) + 1e-4
    y = -(q[:, 1] - MH[1])
    z = q[:, 2] - lips(np.minimum(np.abs(q[:, 0]), 0.066))
    return step(0.1, 0.9, np.arctan2(-z, np.maximum(y, 0.006)) / a) * step(-0.01, 0.040, y) * step(-0.24, -0.175, q[:, 2])


def morph(P, f, kw):
    """Moves points the way the face's surface moves when its shape changes."""
    p = P.copy()
    e = 1e-3
    base = face(P - HC, f)
    for _ in range(3):
        q = p - HC
        g = np.stack([face(q + V(*(e if i == k else 0 for i in range(3))), f, **kw) - face(q - V(*(e if i == k else 0 for i in range(3))), f, **kw) for k in range(3)], axis=1)
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        p = p - g * np.clip(face(q, f, **kw) - base, -0.02, 0.02)[:, None]
    return p


def smile(P):
    """The corners of the mouth go up and out, the cheeks rise and the lower lids with them."""
    q = P - HC
    out = P.copy()
    s = np.sign(q[:, 0])
    m = mirror(q)
    fr = step(-0.03, -0.08, m[:, 1])
    corner = np.exp(-(((m[:, 0] - MW) / 0.022) ** 2 + ((m[:, 2] - lips(MW)) / 0.022) ** 2)) * fr
    cheek = np.exp(-(((m[:, 0] - 0.076) / 0.034) ** 2 + ((m[:, 2] + 0.052) / 0.028) ** 2)) * fr
    out[:, 0] += s * (0.0075 * corner + 0.002 * cheek)
    out[:, 1] += 0.004 * corner - 0.0055 * cheek
    out[:, 2] += 0.0115 * corner + 0.0075 * cheek
    return out


def teeth(P):
    q = P - HC
    d = np.full(len(P), 1e9)
    for i in range(7):
        x = (i - 3) * 0.0112
        d = np.minimum(d, box(q, (x, -0.108 + 4.0 * x * x, -0.1005 + 1.6 * x * x), (0.0055, 0.0045, 0.0090), 0.0036))
    return d


def lid(s):
    c = HC + V(EYE[0] * s, EYE[1], EYE[2])

    def go(P):
        q = P - c
        n = V(0.06 * s, -0.10, 1.0)
        n /= np.linalg.norm(n)
        return smax(np.abs(np.linalg.norm(q, axis=1) - EYE_R - 0.0030) - 0.0017, 0.0285 - q @ n, 0.002)
    return go, c


def lash(f):
    """The dark line along the upper lid, with a flick at the outer corner on a woman."""
    ys = []
    pts, rad = [], []
    for i in range(15):
        x = -0.0415 + i * (0.0415 + 0.0450 + 0.006 * f) / 14
        up, _, a = lid_line(np.array([min(x, 0.0445)]), f)
        z = up[0] + 0.0006 + (max(0.0, x - 0.0420) * 0.9 if f > 0.5 else 0.0)
        c, s = math.cos(tilt(f)), math.sin(tilt(f))
        X, Z = x * c - z * s, x * s + z * c
        r = EYE_R + 0.0052 + (0.0022 * f)
        y = -math.sqrt(max(r * r - X * X - Z * Z, 1e-5))
        pts.append(tuple(EYE + V(X, y, Z)))
        rad.append((0.0027 + 0.0011 * f) * (0.55 + 0.45 * math.sin(min(1.0, (i + 1) / 9) * math.pi / 2)) * (1.0 if i < 13 else 0.55 if i == 13 else 0.25))
        ys.append(y)
    return lambda P: chain(mirror(P - HC), pts, rad, 0.001)


def brows(f):
    def go(P):
        m = mirror(P - HC)
        t = 0.0068 if f > 0.5 else 0.0105
        pts = [(0.021, -0.1520, 0.0730), (0.036, -0.1530, 0.0800), (0.054, -0.1480, 0.0862), (0.072, -0.1370, 0.0885), (0.090, -0.1200, 0.0855), (0.106, -0.1000, 0.0770)] if f > 0.5 else \
            [(0.018, -0.1600, 0.0690), (0.034, -0.1615, 0.0750), (0.054, -0.1560, 0.0800), (0.074, -0.1430, 0.0815), (0.093, -0.1230, 0.0775), (0.109, -0.1030, 0.0690)]
        return chain(m, pts, [t * 0.9, t * 1.05, t * 1.05, t * 0.9, t * 0.65, t * 0.3], 0.006)
    return go
