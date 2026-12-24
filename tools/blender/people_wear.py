"""Bodies and clothes for everybody who is not Jax. Every garment is cut from the same body: a layer so far off it, trimmed by shapes
drawn flat on the front (patch), so that nothing has a ragged edge. femme() turns the cut into a woman's.
"""
import math

import numpy as np

from sculpt import V, ball, blade, box, cap, chain, ell, hoop, mirror, noise, smax, smin, step

U = V(0.70711, 0.0, -0.70711)
S = V(0.25, 0.0, 1.52)
E = S + U * 0.29 + V(0, -0.01, 0)
W = E + U * 0.26
FWD = V(0, -1, 0)
PN = V(-0.70711, 0.0, -0.70711)
HIP, KNEE, ANKLE, TOE = V(0.12, 0.0, 0.92), V(0.135, -0.02, 0.52), V(0.145, 0.01, 0.15), V(0.145, -0.2, 0.05)
FX = 0.145


def torso(m):
    d = smin(ell(m, (0, 0.0, 1.415), (0.212, 0.142, 0.178)), ell(m, (0, 0.0, 1.12), (0.166, 0.122, 0.20)), 0.16)
    d = smin(d, ball(m, (0.196, 0.0, 1.488), 0.066), 0.10)
    d = smin(d, cap(m, (0.040, 0.012, 1.585), (0.185, 0.004, 1.528), 0.040, 0.030), 0.05)
    return smin(d, ell(m, (0, 0.008, 0.95), (0.172, 0.134, 0.11)), 0.08)


def creases(m, amp=1.0):
    side = step(0.02, 0.13, m[:, 0])
    return amp * (0.0045 * np.sin(m[:, 2] * 62 + 14 * m[:, 0]) * step(1.30, 1.14, m[:, 2]) * step(1.0, 1.05, m[:, 2]) * side
                  + 0.004 * np.sin((m[:, 2] - 0.8 * m[:, 0]) * 70) * np.exp(-(((m[:, 0] - 0.17) / 0.05) ** 2 + ((m[:, 2] - 1.38) / 0.05) ** 2)) + 0.0025 * noise(m, 9.0))


def poly(x, z, pts):
    """Signed distance to a flat polygon."""
    P = np.array(pts, float)
    d = np.full(len(x), 1e9)
    inside = np.zeros(len(x), bool)
    n = len(P)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        e = b - a
        wx, wz = x - a[0], z - a[1]
        t = np.clip((wx * e[0] + wz * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, np.hypot(wx - t * e[0], wz - t * e[1]))
        cross = ((a[1] > z) != (b[1] > z)) & (x < (b[0] - a[0]) * (z - a[1]) / np.where(abs(b[1] - a[1]) < 1e-9, 1e-9, b[1] - a[1]) + a[0])
        inside ^= cross
    return np.where(inside, -d, d)


def patch(m, base, gap, thick, pts, r=0.006, back=False):
    """A piece of cloth lying on the front (or the back) of a surface, cut to a polygon."""
    d = np.abs(base - gap) - thick
    d = smax(d, poly(m[:, 0], m[:, 2], pts) - r, 0.005)
    return smax(d, (-(m[:, 1] - 0.01)) if back else m[:, 1] + 0.01, 0.008)


def rect(x0, z0, x1, z1):
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def front(field, x, z):
    ys = np.linspace(-0.4, 0.0, 700)
    d = field(np.stack([np.full(700, x), ys, np.full(700, z)], axis=1))
    return ys[np.argmax(d < 0)]


def dots(at, gap, r=0.0085):
    """Buttons and studs on the front of the body."""
    pts = [(x, front(lambda p: torso(mirror(p)) - gap, x, z), z) for x, z in at]
    return lambda P: np.min(np.stack([ell(mirror(P), (x, y - 0.002, z), (r, 0.0055, r)) for x, y, z in pts]), axis=0)


def neck_ring(m, z, r, t, tall, lean=0.10):
    return hoop(m, (0, 0.016, z), (0, -lean, 1), r, t, tall)


def open_front(m, bottom, top, z0, z1):
    return smax(m[:, 0] - (bottom + (top - bottom) * step(z0, z1, m[:, 2])), m[:, 1] + 0.02, 0.010)


def turned_collar(m, wide, out, drop, tip=(0.040, -0.128, 1.520)):
    """A collar folded over: round the back of the neck and down to two points in front."""
    pts = [(-0.01, 0.098 + out, 1.606 - drop), (0.052, 0.080 + out, 1.610 - drop), (0.092 + out, 0.012, 1.604 - drop), (0.082 + out, -0.062, 1.578 - drop), tip]
    ups = [(0, 0.55, -0.83), (0.45, 0.40, -0.80), (0.80, 0.0, -0.60), (0.72, -0.42, -0.55), (0.55, -0.55, -0.62)]
    return blade(m, pts, [wide, wide, wide, wide * 1.10, wide * 0.72], [0.0075] * 5, ups[:4])[0]


# ------------------------------------------------------------ under everything
def tee(z0, gap=0.004):
    def f(P):
        m = mirror(P)
        d = smax(torso(m) - gap + 0.002 * noise(m, 12.0), np.maximum(m[:, 2] - 1.590, z0 - m[:, 2]), 0.012)
        return smin(d, neck_ring(m, 1.592, 0.076, 0.0105, 0.014), 0.012)
    return f


def shirt(P):
    """A buttoned shirt with a collar."""
    m = mirror(P)
    d = smax(torso(m) - 0.007 + creases(m, 0.8), np.maximum(m[:, 2] - 1.590, 0.95 - m[:, 2]), 0.012)
    d = d - 0.0030 * np.exp(-(P[:, 0] / 0.012) ** 4) * step(0.0, -0.05, m[:, 1])
    d = smin(d, neck_ring(m, 1.598, 0.076, 0.010, 0.016), 0.010)
    return smin(d, turned_collar(m, 0.022, 0.004, 0.0, (0.030, -0.112, 1.545)), 0.004)


def belt(P):
    m = mirror(P)
    d = smax(torso(m) - 0.019, np.abs(m[:, 2] - 0.985) - 0.025, 0.006)
    d = np.minimum(d, smax(box(P, (0.196, -0.030, 0.925), (0.030, 0.048, 0.050), 0.012), -box(P, (0.196, -0.030, 0.948), (0.05, 0.06, 0.0016), 0.001), 0.003))
    return np.minimum(d, hoop(m, (0.112, -0.118, 0.985), (0.4, 0.9, 0), 0.026, 0.0055, 0.012))


def buckle(P):
    m = mirror(P)
    d = box(m, (0, -0.152, 0.985), (0.034, 0.011, 0.028), 0.007)
    return smax(d, -box(m, (0, -0.165, 0.985), (0.021, 0.01, 0.015), 0.004), 0.003)


# ------------------------------------------------------------ jacket: short, zipped, with a stand-up collar
def jacket(P):
    m = mirror(P)
    d = smax(torso(m) - 0.021 + creases(m), np.maximum(1.012 - m[:, 2], m[:, 2] - 1.585), 0.010)
    d = smin(d, blade(m, [(-0.01, 0.106, 1.600), (0.056, 0.086, 1.604), (0.096, 0.014, 1.600), (0.090, -0.060, 1.576), (0.066, -0.112, 1.532)], [0.034, 0.034, 0.033, 0.031, 0.026], [0.0105] * 5,
                      [(0, 0.20, 1), (0.10, 0.15, 1), (0.25, 0, 1), (0.25, -0.2, 1)])[0], 0.014)
    d = smax(d, -open_front(m, 0.014, 0.066, 1.14, 1.53), 0.007)
    yoke = 1.455 - 0.12 * np.maximum(m[:, 0] - 0.05, 0)
    d = d + 0.0032 * np.exp(-((m[:, 2] - yoke) / 0.0035) ** 2) + 0.003 * np.exp(-((m[:, 0] - 0.168) / 0.0035) ** 2) * step(1.44, 1.42, m[:, 2])
    b = torso(m) - 0.021
    for pts in (rect(0.078, 1.312, 0.142, 1.392), rect(0.070, 1.075, 0.142, 1.140)):
        d = smin(d, patch(m, b, 0.002, 0.0055, pts), 0.004)
    return d


def jacket_trim(P):
    m = mirror(P)
    ribs = 0.0022 * np.sin(np.arctan2(m[:, 1], m[:, 0]) * 88)
    hem = smax(torso(m) - 0.025 + ribs, np.abs(m[:, 2] - 1.022) - 0.026, 0.007)
    hem = smax(hem, -open_front(m, 0.014, 0.066, 1.14, 1.53), 0.006)
    b = torso(m) - 0.021
    flaps = np.minimum(patch(m, b, 0.008, 0.0050, [(0.074, 1.396), (0.146, 1.396), (0.146, 1.372), (0.110, 1.358), (0.074, 1.372)], 0.004),
                       patch(m, b, 0.008, 0.0050, [(0.066, 1.146), (0.146, 1.146), (0.146, 1.126), (0.106, 1.114), (0.066, 1.126)], 0.004))
    return np.minimum(hem, flaps)


JACKET_DOTS = dots([(0.110, 1.366), (0.106, 1.122)], 0.030)


def zip_line(P):
    m = mirror(P)
    edge = 0.014 + (0.066 - 0.014) * step(1.14, 1.53, m[:, 2])
    d = smax(np.abs(torso(m) - 0.021) - 0.0075, np.abs(m[:, 0] - edge - 0.002) - 0.0042 - 0.001 * np.sign(np.sin(m[:, 2] * 520)), 0.002)
    d = smax(d, np.maximum(np.maximum(1.02 - m[:, 2], m[:, 2] - 1.545), m[:, 1] + 0.02), 0.004)
    return np.minimum(d, JACKET_DOTS(P))


# ------------------------------------------------------------ waistcoat over a shirt, and a satchel
def vest(P):
    m = mirror(P)
    d = smax(torso(m) - 0.019 + creases(m, 0.6), np.maximum(1.028 - 0.045 * step(0.11, 0.0, m[:, 0]) * step(0, -0.08, m[:, 1]) - m[:, 2], m[:, 2] - 1.572), 0.008)
    d = smax(d, -open_front(m, 0.0035, 0.070, 1.27, 1.55), 0.006)
    arm = m[:, 0] - (0.168 - 0.020 * np.exp(-((m[:, 2] - 1.45) / 0.05) ** 2)) - 0.6 * step(1.33, 1.27, m[:, 2])
    d = smax(d, arm, 0.008)
    return d + 0.0028 * np.exp(-((m[:, 0] - 0.098) / 0.0035) ** 2) * step(0, -0.05, m[:, 1])


def vest_trim(P):
    m = mirror(P)
    b = torso(m) - 0.019
    d = np.minimum(patch(m, b, 0.004, 0.0055, rect(0.062, 1.100, 0.132, 1.114), 0.004), patch(m, b, 0.004, 0.0055, rect(0.082, 1.330, 0.132, 1.342), 0.004))
    lie = np.abs(torso(m) - 0.030) - 0.0065
    s = (P[:, 2] - 1.300) * 0.76 - 0.65 * P[:, 0]
    strap = smax(lie, np.abs(s) - 0.0185, 0.004)
    strap = smax(strap, np.maximum(P[:, 2] - 1.575, 1.02 - P[:, 2]), 0.008)
    strap = strap + 0.0016 * np.exp(-((np.abs(s) - 0.0135) / 0.002) ** 2)
    bag = box(P, (-0.232, 0.010, 0.985), (0.040, 0.090, 0.075), 0.020, [V(0.985, 0, 0.17), V(0, 1, 0), V(-0.17, 0, 0.985)])
    flap = box(P, (-0.246, 0.010, 1.018), (0.036, 0.095, 0.050), 0.016, [V(0.985, 0, 0.17), V(0, 1, 0), V(-0.17, 0, 0.985)])
    return np.minimum(np.minimum(d, strap), np.minimum(bag, flap))


_vb = dots([(0.0, z) for z in (1.075, 1.130, 1.185, 1.240)], 0.021, 0.0078)


def vest_metal(P):
    clasp = box(P, (-0.286, 0.010, 0.990), (0.006, 0.016, 0.014), 0.004)
    ring = hoop(P, (0.075, -0.158, 1.395), (0.2, 1, 0.1), 0.022, 0.0045, 0.0065)
    return np.minimum(np.minimum(_vb(P), clasp), ring)


# ------------------------------------------------------------ long coat
def skirt(m, z_top=1.02, z_low=0.56, flare=0.085, folds=0.040, n=9):
    k = np.clip((z_top - m[:, 2]) / (z_top - z_low), 0, 1)
    rx, ry = 0.192 + flare * k, 0.150 + flare * 0.95 * k
    a = np.arctan2(m[:, 1], m[:, 0])
    r = np.hypot(m[:, 0] / rx, m[:, 1] / ry)
    return (r - 1 + folds * k * np.sin(a * n + 2)) * np.minimum(rx, ry)


def coat(P):
    m = mirror(P)
    up = smax(torso(m) - 0.024 + creases(m), np.maximum(0.98 - m[:, 2], m[:, 2] - 1.585), 0.010)
    tail = smax(np.abs(skirt(m)) - 0.0085, np.maximum(0.560 - m[:, 2], m[:, 2] - 1.03), 0.006)
    d = smin(up, tail, 0.035)
    d = smax(d, -open_front(m, 0.004, 0.072, 1.23, 1.54), 0.006)
    d = smax(d, -np.maximum(m[:, 0] - 0.004 - 0.10 * np.clip((1.0 - m[:, 2]) / 0.43, 0, 1), m[:, 1] + 0.02), 0.008)
    d = smax(d, -np.maximum(m[:, 0] - 0.0035, np.maximum(-m[:, 1], m[:, 2] - 0.86)), 0.005)
    return d + 0.003 * np.exp(-((m[:, 0] - 0.112 - 0.10 * np.maximum(m[:, 2] - 1.2, 0)) / 0.0035) ** 2) * step(0, -0.05, m[:, 1]) * step(1.44, 1.42, m[:, 2])


def coat_trim(P):
    m = mirror(P)
    b = torso(m) - 0.024
    lapel = patch(m, b, 0.007, 0.0060, [(0.010, 1.235), (0.066, 1.330), (0.128, 1.452), (0.098, 1.472), (0.118, 1.500), (0.086, 1.560), (0.062, 1.560), (0.040, 1.400)], 0.003)
    col = turned_collar(m, 0.036, 0.020, -0.004, (0.074, -0.128, 1.512))
    sk = np.abs(skirt(m)) - 0.012
    hem = smax(sk, np.abs(m[:, 2] - 0.578) - 0.014, 0.004)
    hem = smax(hem, -np.maximum(m[:, 0] - 0.105, m[:, 1] + 0.02), 0.006)
    hem = smax(hem, -np.maximum(m[:, 0] - 0.006, -m[:, 1]), 0.004)
    pk = smax(np.abs(skirt(m) - 0.006) - 0.008, np.maximum(np.abs(m[:, 0] - 0.158) - 0.042, np.abs(m[:, 2] - 0.880) - 0.017), 0.005)
    pk = smax(pk, m[:, 1] + 0.03, 0.006)
    half = smax(np.abs(torso(m) - 0.030) - 0.006, np.maximum(np.abs(m[:, 2] - 1.090) - 0.021, 0.02 - m[:, 1]), 0.005)
    return np.minimum(np.minimum(lapel, col), np.minimum(np.minimum(hem, pk), half))


COAT_METAL = dots([(0.052, z) for z in (1.060, 1.125, 1.190)], 0.026, 0.0105)


# ------------------------------------------------------------ robe: wrapped over, sash, down to the shins
def robe_edge(P):
    """Where the left side crosses over the right: x at each height."""
    return -0.070 + 0.150 * step(1.10, 1.58, P[:, 2]) - 0.018 * step(1.0, 0.45, P[:, 2])


def robe(P):
    m = mirror(P)
    up = smax(torso(m) - 0.021 + creases(m, 1.1), np.maximum(0.98 - m[:, 2], m[:, 2] - 1.585), 0.010)
    sk = skirt(m, 1.02, 0.30, 0.070, 0.050, 11)
    d = smin(up, smax(np.abs(sk) - 0.0085, np.maximum(0.300 - m[:, 2], m[:, 2] - 1.03), 0.006), 0.035)
    f = step(0.0, -0.05, P[:, 1])
    over = P[:, 0] - robe_edge(P)
    d = d - 0.0065 * step(0.004, -0.004, over) * f
    vee = np.maximum(np.abs(P[:, 0]) - 0.075 * step(1.30, 1.57, P[:, 2]), 1.34 - P[:, 2])
    return smax(d, -np.maximum(vee, P[:, 1] + 0.02), 0.006)


def robe_trim(P):
    m = mirror(P)
    b = torso(m) - 0.021
    f = P[:, 1] + 0.01
    band = smax(np.abs(b - 0.006) - 0.0075, np.abs(P[:, 0] - robe_edge(P) + 0.012) - 0.0135, 0.004)
    band = smax(band, np.maximum(np.maximum(1.0 - P[:, 2], P[:, 2] - 1.56), f), 0.005)
    band2 = smax(np.abs(b - 0.003) - 0.0065, np.abs(-P[:, 0] - robe_edge(P) + 0.012) - 0.0125, 0.004)
    band2 = smax(band2, np.maximum(np.maximum(1.33 - P[:, 2], P[:, 2] - 1.56), f), 0.005)
    col = blade(m, [(-0.01, 0.104, 1.596), (0.056, 0.084, 1.600), (0.094, 0.012, 1.594), (0.086, -0.062, 1.566), (0.070, -0.108, 1.528)], [0.024] * 5, [0.0095] * 5, [(0, 0.3, 1), (0.2, 0.2, 1), (0.35, 0, 1), (0.3, -0.3, 1)])[0]
    sk = np.abs(skirt(m, 1.02, 0.30, 0.070, 0.050, 11)) - 0.0125
    hem = smax(sk, np.abs(m[:, 2] - 0.322) - 0.020, 0.004)
    return np.minimum(np.minimum(np.minimum(band, band2), col), hem)


def sash(P):
    m = mirror(P)
    d = smax(torso(m) - 0.032 + 0.0035 * np.sin(P[:, 2] * 210 + 6 * P[:, 0]), np.abs(m[:, 2] - 1.045) - 0.046, 0.010)
    knot = ell(P, (0.075, -0.165, 1.045), (0.030, 0.022, 0.032))
    t1, _ = blade(P, [(0.075, -0.165, 1.030), (0.092, -0.186, 0.900), (0.086, -0.196, 0.760)], [0.018, 0.024, 0.026], [0.010, 0.007, 0.006], (1, 0, 0))
    t2, _ = blade(P, [(0.070, -0.165, 1.030), (0.052, -0.182, 0.930), (0.046, -0.190, 0.820)], [0.018, 0.022, 0.024], [0.010, 0.007, 0.006], (1, 0, 0))
    return smin(d, np.minimum(knot, np.minimum(t1, t2)), 0.010)


# ------------------------------------------------------------ jumper: thick knit, roll neck
def jumper(P):
    m = mirror(P)
    a = np.arctan2(m[:, 1], m[:, 0]) * 0.17
    x = np.where(m[:, 1] < 0.03, m[:, 0], a)
    plait = 0.0075 * np.exp(-((x - 0.070) / 0.014) ** 2) * (1 + 0.5 * np.sin(m[:, 2] * 74)) + 0.0075 * np.exp(-((m[:, 0]) / 0.013) ** 2) * (1 + 0.5 * np.cos(m[:, 2] * 74))
    d = smax(torso(m) - 0.022 + creases(m, 0.7) - plait * step(1.02, 1.05, m[:, 2]) * step(1.41, 1.38, m[:, 2]), np.maximum(0.955 - m[:, 2], m[:, 2] - 1.588), 0.012)
    return smin(d, neck_ring(m, 1.612, 0.079, 0.020, 0.032) - 0.002 * np.sin(np.arctan2(m[:, 1], m[:, 0]) * 60), 0.012)


def jumper_trim(P):
    m = mirror(P)
    ribs = 0.0026 * np.sin(np.arctan2(m[:, 1], m[:, 0]) * 84)
    d = smax(torso(m) - 0.026 + ribs, np.abs(m[:, 2] - 0.972) - 0.030, 0.008)
    stripe = smax(torso(m) - 0.0285, np.abs(np.abs(m[:, 2] - 1.445) - 0.017) - 0.0085, 0.003)
    return np.minimum(d, stripe)


# ------------------------------------------------------------ dungarees over a tee
def bib(P):
    m = mirror(P)
    b = torso(m) - 0.013
    d = smax(torso(m) - 0.018, np.maximum(m[:, 2] - 1.105 + 0.10 * step(0.02, 0.10, m[:, 1]), 0.93 - m[:, 2]), 0.006)
    d = np.minimum(d, patch(m, b, 0.004, 0.0065, [(-0.1, 1.08), (0.118, 1.08), (0.098, 1.330), (-0.1, 1.330)], 0.005))
    d = np.minimum(d, patch(m, b, 0.004, 0.0065, [(-0.1, 1.06), (0.120, 1.06), (0.060, 1.270), (-0.1, 1.270)], 0.005, True))
    lie = np.abs(torso(m) - 0.0190) - 0.0085
    st = smax(smax(lie, np.abs(m[:, 0] - 0.078 - 0.10 * np.maximum(m[:, 2] - 1.44, 0)) - 0.0205, 0.004), np.maximum(1.29 - m[:, 2], 0), 0.004)
    st = np.where(m[:, 1] < 0.02, st, smax(smax(lie, np.abs(m[:, 0] - 0.045 - 0.22 * np.maximum(m[:, 2] - 1.24, 0)) - 0.0205, 0.004), 1.23 - m[:, 2], 0.004))
    d = np.minimum(d, st)
    return np.minimum(d, patch(m, b, 0.010, 0.0050, [(-0.1, 1.150), (0.060, 1.150), (0.060, 1.268), (-0.1, 1.268)], 0.004)) + 0.0022 * np.exp(-((m[:, 2] - 1.095) / 0.003) ** 2)


BIB_DOTS = dots([(0.078, 1.312), (0.050, 1.258), (0.130, 1.070)], 0.027, 0.0095)


# ------------------------------------------------------------ apron over a shirt with its sleeves on
def apron(P):
    m = mirror(P)
    b = torso(m) - 0.008
    top = patch(m, b, 0.006, 0.0060, [(-0.1, 1.00), (0.165, 1.00), (0.128, 1.20), (0.088, 1.400), (-0.1, 1.400)], 0.006)
    sk = smax(np.abs(skirt(m, 1.02, 0.60, 0.055, 0.045, 9) - 0.004) - 0.0070, np.maximum(0.600 - m[:, 2], m[:, 2] - 1.03), 0.006)
    sk = smax(sk, m[:, 1] + 0.055, 0.010)
    d = smin(top, sk, 0.012)
    lie = np.abs(torso(m) - 0.0155) - 0.0050
    st = smax(smax(lie, np.abs(m[:, 0] - 0.080) - 0.0125, 0.003), 1.38 - m[:, 2], 0.004)
    return np.minimum(d, st)


def apron_trim(P):
    m = mirror(P)
    tie = smax(torso(m) - 0.0205, np.abs(m[:, 2] - 1.045) - 0.0130, 0.004)
    bow = np.minimum(blade(m, [(0.0, 0.165, 1.045), (0.045, 0.190, 1.070), (0.075, 0.180, 1.040), (0.010, 0.168, 1.040)], [0.012, 0.018, 0.016, 0.010], [0.006] * 4, (0, 1, 0.3))[0],
                     blade(m, [(0.004, 0.166, 1.040), (0.026, 0.190, 0.950), (0.030, 0.196, 0.870)], [0.012, 0.015, 0.016], [0.005] * 3, (1, 0, 0))[0])
    s = skirt(m, 1.02, 0.60, 0.055, 0.045, 9)
    pk = smax(np.abs(s - 0.014) - 0.0055, np.maximum(np.abs(m[:, 0]) - 0.082, np.abs(m[:, 2] - 0.850) - 0.050), 0.005)
    return np.minimum(np.minimum(tie, bow), smax(pk, m[:, 1] + 0.05, 0.006))


# ------------------------------------------------------------ dress: fitted above, full below
def dress(P):
    m = mirror(P)
    up = smax(torso(m) - 0.014 + creases(m, 0.5), np.maximum(1.00 - m[:, 2], m[:, 2] - 1.585), 0.010)
    sk = smax(np.abs(skirt(m, 1.06, 0.50, 0.135, 0.075, 12)) - 0.0085, np.maximum(0.500 - m[:, 2], m[:, 2] - 1.07), 0.006)
    d = smin(up, sk, 0.040)
    d = smax(d, -np.maximum(np.hypot(m[:, 0] / 0.074, (m[:, 2] - 1.585) / 0.078) * 0.075 - 0.075, m[:, 1] + 0.02), 0.006)
    return d + 0.0024 * np.exp(-((m[:, 0] - 0.070 + 0.12 * (m[:, 2] - 1.25)) / 0.0035) ** 2) * step(0.02, -0.05, m[:, 1]) * step(1.04, 1.09, m[:, 2]) * step(1.44, 1.40, m[:, 2])


def dress_trim(P):
    m = mirror(P)
    b = smax(torso(m) - 0.021, np.abs(m[:, 2] - 1.075) - 0.020, 0.006)
    sk = np.abs(skirt(m, 1.06, 0.50, 0.135, 0.075, 12)) - 0.0125
    hem = np.minimum(smax(sk, np.abs(m[:, 2] - 0.522) - 0.020, 0.004), smax(sk, np.abs(m[:, 2] - 0.575) - 0.006, 0.003))
    neck = smax(np.abs(torso(m) - 0.016) - 0.0070, np.abs(np.hypot(m[:, 0] / 0.080, (m[:, 2] - 1.585) / 0.084) * 0.08 - 0.084) - 0.008, 0.003)
    neck = smax(neck, m[:, 1] + 0.015, 0.006)
    return np.minimum(np.minimum(b, hem), np.minimum(neck, neck_ring(m, 1.590, 0.082, 0.008, 0.011)))


# ------------------------------------------------------------ armour
def suit(P):
    m = mirror(P)
    d = smax(torso(m) - 0.012, np.maximum(m[:, 2] - 1.590, 0.86 - m[:, 2]), 0.02) + 0.004 * np.sin(m[:, 2] * 120) * step(1.22, 1.16, m[:, 2]) * step(0.98, 1.02, m[:, 2])
    return smin(d, neck_ring(m, 1.602, 0.080, 0.020, 0.030), 0.015)


def plates(P):
    m = mirror(P)
    t = torso(m)
    chest = smax(t - 0.046, np.maximum(np.maximum(1.235 - m[:, 2] + 0.25 * m[:, 0], m[:, 2] - 1.545 + 0.35 * np.maximum(m[:, 0] - 0.07, 0)), m[:, 0] - 0.182), 0.016)
    chest = chest + 0.0055 * np.exp(-((m[:, 0]) / 0.0045) ** 2) + 0.005 * np.exp(-((m[:, 2] - 1.400 - 0.3 * m[:, 0]) / 0.0045) ** 2) * step(0, -0.05, m[:, 1])
    chest = smax(chest, -np.maximum(np.hypot(m[:, 0] / 0.092, (m[:, 2] - 1.60) / 0.085) * 0.09 - 0.09, m[:, 1]), 0.008)
    belly = smax(t - 0.030, np.maximum(np.abs(np.abs(m[:, 2] - 1.150) - 0.030) - 0.025, m[:, 0] - 0.105), 0.008)
    belly = smax(belly, m[:, 1] + 0.02, 0.01)
    side = box(m, (0.196, 0.0, 0.930), (0.026, 0.074, 0.080), 0.02)
    tanks = cap(m, (0.062, 0.235, 1.31), (0.062, 0.235, 1.47), 0.042)
    return np.minimum(np.minimum(chest, belly), np.minimum(side, tanks))


def plates_trim(P):
    m = mirror(P)
    t = torso(m)
    d = smax(t - 0.028, np.abs(m[:, 2] - 0.985) - 0.028, 0.008)
    d = np.minimum(d, box(m, (0, 0.192, 1.39), (0.112, 0.036, 0.122), 0.018))
    d = np.minimum(d, box(m, (0, -0.158, 0.985), (0.042, 0.018, 0.034), 0.008))
    d = np.minimum(d, smax(t - 0.054, np.maximum(np.abs(m[:, 0] - 0.112) - 0.012, np.abs(m[:, 2] - 1.505) - 0.045), 0.005))
    for z in (1.33, 1.45):
        d = np.minimum(d, hoop(m, (0.062, 0.235, z), (0, 0, 1), 0.042, 0.008, 0.012))
    return d


_ly = None


def lamp(P):
    global _ly
    if _ly is None:
        _ly = front(lambda p: torso(mirror(p)) - 0.046, 0.0, 1.45)
    m = mirror(P)
    return np.minimum(box(m, (0, _ly - 0.002, 1.455), (0.042, 0.010, 0.015), 0.006), ball(m, (0.062, 0.235, 1.513), 0.017))


def pauldrons(P):
    m = mirror(P)
    c = S + V(0.012, 0, 0.010)
    d = smax(np.abs(ell(m, c, (0.126, 0.126, 0.106))) - 0.010, c[2] - 0.040 - m[:, 2], 0.010)
    d = d + 0.005 * np.exp(-((m[:, 2] - c[2] - 0.030) / 0.0045) ** 2)
    a = (m - E) @ U
    r = np.linalg.norm(m - E - a[:, None] * U, axis=1)
    guard = smax(r - 0.076 + 0.05 * np.maximum(a - 0.14, 0), np.abs(a - 0.135) - 0.070, 0.012)
    return np.minimum(d, guard + 0.005 * np.exp(-((a - 0.135) / 0.0045) ** 2))


def pauldron_trim(P):
    m = mirror(P)
    c = S + V(0.012, 0, 0.010)
    d = hoop(m, c + V(0, 0, -0.037), (0, 0, 1), 0.120, 0.011, 0.013)
    return np.minimum(d, np.minimum(hoop(m, E + U * 0.064, U, 0.072, 0.009, 0.012), hoop(m, E + U * 0.206, U, 0.068, 0.009, 0.012)))


# ------------------------------------------------------------ limbs
def sleeves(P):
    m = mirror(P)
    a = (m - S) @ U
    d = chain(m, [V(0.196, 0, 1.493), S + U * 0.075, S + U * 0.27, E + U * 0.09, W - U * 0.03], [0.090, 0.081, 0.069, 0.065, 0.053], 0.035)
    r = np.arctan2(m[:, 1], (m - S) @ PN)
    fold = 0.0060 * np.sin(a * 76 + 1.4 * np.sin(r)) * (np.exp(-((a - 0.29) / 0.065) ** 2) + 0.45 * np.exp(-((a - 0.47) / 0.045) ** 2)) + 0.0045 * np.sin(a * 60 + 2 * r) * np.exp(-((a - 0.06) / 0.05) ** 2)
    seam = 0.0030 * np.exp(-((a + 0.012) / 0.0035) ** 2)
    return smax(d + fold + seam + 0.002 * noise(m, 12.0), a - 0.515, 0.008)


def cuffs(P):
    m = mirror(P)
    a = (m - W) @ U
    r = np.linalg.norm(m - W - a[:, None] * U, axis=1)
    return smax(np.abs(r - 0.0500) - 0.0095, np.abs(a + 0.034) - 0.027, 0.006)


def hands(P):
    m = mirror(P)
    ax = [PN, U, FWD]
    d = smin(cap(m, W - U * 0.05, W + U * 0.03, 0.037, 0.035), box(m, W + U * 0.075 + PN * 0.006, (0.027, 0.050, 0.050), 0.026, ax), 0.03)
    for k, off in enumerate((-0.036, -0.012, 0.012, 0.035)):
        L = (0.86, 1.02, 1.0, 0.88)[k]
        b = W + U * 0.115 + FWD * off + PN * 0.004
        d = smin(d, chain(m, [b, b + U * 0.038 * L + PN * 0.004, b + U * 0.070 * L + PN * 0.022, b + U * 0.082 * L + PN * 0.050, b + U * 0.074 * L + PN * 0.074], [0.0165, 0.0162, 0.0158, 0.0148, 0.0130], 0.005), 0.007)
    t = W + U * 0.046 + FWD * 0.034 + PN * 0.010
    return smin(d, chain(m, [t, t + U * 0.028 + FWD * 0.028 + PN * 0.014, t + U * 0.058 + FWD * 0.030 + PN * 0.034, t + U * 0.080 + FWD * 0.022 + PN * 0.052], [0.0215, 0.0190, 0.0175, 0.0145], 0.008), 0.014)


def trousers(P):
    m = mirror(P)
    z = m[:, 2]
    leg = chain(m, [(0.096, 0.0, 0.92), (0.118, -0.008, 0.70), KNEE, (0.142, 0.004, 0.30)], [0.110, 0.095, 0.080, 0.078], 0.05)
    d = smin(ell(m, (0, 0.008, 0.95), (0.172, 0.134, 0.13)), leg, 0.05)
    fold = 0.0070 * np.sin(z * 86 + 8 * m[:, 1]) * (np.exp(-((z - 0.335) / 0.045) ** 2) + 0.55 * np.exp(-((z - 0.56) / 0.045) ** 2) + 0.35 * np.exp(-((z - 0.86) / 0.05) ** 2))
    seam = 0.0030 * np.exp(-((m[:, 1]) / 0.0035) ** 2) * step(0.12, 0.16, m[:, 0])
    d = d + fold + seam + 0.002 * noise(m, 12.0)
    pk = np.abs(d - 0.003) - 0.0055
    pk = smax(pk, np.maximum(np.maximum(np.abs(z - 0.690) - 0.052, np.abs(m[:, 1] - 0.005) - 0.052), 0.15 - m[:, 0]), 0.006)
    return smax(smax(np.minimum(d, pk), z - 1.01, 0.01), 0.26 - z, 0.01)


def foot(m):
    f = smin(ell(m, (FX, -0.092, 0.072), (0.080, 0.138, 0.074)), ell(m, (FX - 0.002, 0.034, 0.082), (0.070, 0.084, 0.088)), 0.07)
    return smin(f, cap(m, (FX - 0.002, 0.015, 0.12), (FX - 0.004, 0.008, 0.275), 0.072, 0.083), 0.05)


def boots(P):
    m = mirror(P)
    d = smax(smax(foot(m), 0.035 - m[:, 2], 0.008), m[:, 2] - 0.295, 0.01)
    d = d + 0.004 * np.exp(-((m[:, 1] + 0.128) / 0.0045) ** 2) + 0.003 * np.exp(-((m[:, 1] - 0.050) / 0.0045) ** 2) * step(0.2, 0.15, m[:, 2])
    lace = np.full(len(P), 1e9)
    for i in range(5):
        y, z = -0.085 + 0.018 * i, 0.128 + 0.031 * i
        lace = np.minimum(lace, cap(m, (FX - 0.026, y, z), (FX + 0.026, y - 0.002, z + 0.008), 0.0052))
    top = hoop(m, (FX - 0.004, 0.008, 0.283), (0, 0.05, 1), 0.083, 0.011, 0.021)
    return np.minimum(np.minimum(d, top), smax(lace, foot(m) - 0.012, 0.004))


def soles(P):
    m = mirror(P)
    q = m.copy()
    q[:, 2] = 0.072
    d = smax(foot(q) - 0.011, np.abs(m[:, 2] - 0.023) - 0.023, 0.006)
    return smax(d, -np.maximum(np.maximum(np.abs(m[:, 1] + 0.012) - 0.018, m[:, 2] - 0.014), -1), 0.004)


def greaves(P):
    m = mirror(P)
    th = smax(cap(m, HIP + V(0.006, -0.01, -0.06), KNEE + V(0, -0.01, 0.14), 0.120, 0.104), m[:, 1] + 0.02, 0.015)
    th = smax(th, np.abs(m[:, 2] - 0.755) - 0.085, 0.015)
    sh = smax(cap(m, KNEE + V(0.004, 0, -0.06), (FX - 0.004, 0.006, 0.30), 0.104, 0.098), np.maximum(m[:, 1] + 0.01, np.abs(m[:, 2] - 0.375) - 0.080), 0.015)
    return np.minimum(th, sh) + 0.004 * np.exp(-((m[:, 0] - 0.14) / 0.0045) ** 2)


def knee_trim(P):
    m = mirror(P)
    d = smax(ell(m, KNEE + V(0, -0.050, 0.02), (0.074, 0.064, 0.074)), -ball(m, KNEE, 0.070), 0.01)
    return np.minimum(d, hoop(m, KNEE + V(0, 0, 0.02), (0, 0, 1), 0.088, 0.008, 0.015))


# ------------------------------------------------------------ figures
def _g(z, at, w):
    return np.exp(-((z - at) / w) ** 2)


def femme(p, what):
    """Where every point goes on a woman's figure. what: "body", "arms" or "legs"."""
    q = p.copy()
    s = np.sign(p[:, 0])
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    if what == "body":
        q[:, 0] = p[:, 0] * (1 - 0.135 * step(1.30, 1.50, z) - 0.19 * _g(z, 1.155, 0.105) + 0.045 * _g(z, 0.945, 0.10))
        q[:, 1] = y * (1 - 0.13 * _g(z, 1.155, 0.11) - 0.07 * step(1.40, 1.55, z) + 0.05 * _g(z, 0.95, 0.10) * (y > 0))
        q[:, 1] -= 0.032 * np.exp(-(((x - 0.072) / 0.058) ** 2 + ((z - 1.375) / 0.062) ** 2)) * step(-0.02, -0.07, y)
    elif what == "arms":
        m = mirror(p)
        a = (m - S) @ U
        c = S + a[:, None] * U
        k = 1 - 0.17 * step(-0.06, 0.05, a)
        m = c + (m - c) * k[:, None]
        q = m * np.stack([np.where(s == 0, 1, s), np.ones(len(p)), np.ones(len(p))], axis=1)
        q[:, 0] -= s * 0.0 * x
    else:
        k = 0.13 * step(0.95, 0.70, z) * step(0.26, 0.34, z)
        cx = 0.112 + 0.03 * step(0.9, 0.4, z)
        q[:, 0] = s * (x - (x - cx) * k) * (1 + 0.045 * _g(z, 0.93, 0.10))
        q[:, 1] = y * (1 - k) * (1 + 0.05 * _g(z, 0.95, 0.10) * (y > 0))
    return q


def stout(p):
    g = np.exp(-((p[:, 2] - 1.13) / 0.19) ** 2)
    return p + np.stack([p[:, 0] * 0.24, np.where(p[:, 1] < 0, p[:, 1] * 0.44, p[:, 1] * 0.14), np.zeros(len(p))], axis=1) * g[:, None]


def slim(p):
    return p - np.stack([p[:, 0], p[:, 1], np.zeros(len(p))], axis=1) * 0.12 * np.exp(-((p[:, 2] - 1.13) / 0.24) ** 2)[:, None]


ALL = (V(-0.36, -0.32, 0.27), V(0.36, 0.33, 1.68))
LOW = (V(-0.36, -0.32, 0.48), V(0.36, 0.33, 1.68))
UPR = (V(-0.32, -0.26, 0.82), V(0.32, 0.33, 1.68))
ARM = (V(-0.86, -0.18, 0.90), V(0.86, 0.18, 1.66))
LEG = (V(-0.30, -0.32, -0.01), V(0.30, 0.22, 1.06))

#: name: pieces of (field, box, cell, triangles, material)
OUTFITS = {
    "O_jacket": [(tee(0.95), UPR, 0.0085, 700, "cloth_shirt"), (belt, UPR, 0.0060, 700, "leather_belt"), (buckle, UPR, 0.0042, 180, "brass_buckle"), (jacket, UPR, 0.0062, 3000, "cloth_top"), (jacket_trim, UPR, 0.0050, 1300, "cloth_top2"), (zip_line, UPR, 0.0040, 900, "brass_buckle")],
    "O_vest": [(shirt, UPR, 0.0066, 1900, "cloth_shirt"), (belt, UPR, 0.0060, 700, "leather_belt"), (buckle, UPR, 0.0042, 180, "brass_buckle"), (vest, UPR, 0.0062, 1700, "cloth_top2"), (vest_trim, UPR, 0.0058, 1500, "leather_belt"), (vest_metal, UPR, 0.0038, 500, "brass_buckle")],
    "O_coat": [(shirt, UPR, 0.0072, 1000, "cloth_shirt"), (coat, LOW, 0.0066, 3400, "cloth_top"), (coat_trim, LOW, 0.0054, 2300, "cloth_top2"), (COAT_METAL, UPR, 0.0040, 260, "brass_buckle")],
    "O_robe": [(tee(1.30), UPR, 0.0085, 420, "cloth_shirt"), (robe, ALL, 0.0070, 3600, "cloth_top"), (robe_trim, ALL, 0.0056, 1900, "cloth_top2"), (sash, UPR, 0.0060, 1100, "cloth_shirt")],
    "O_jumper": [(jumper, UPR, 0.0058, 3200, "cloth_top"), (jumper_trim, UPR, 0.0056, 1100, "cloth_top2")],
    "O_bib": [(tee(0.95, 0.004), UPR, 0.0072, 2000, "cloth_top"), (bib, UPR, 0.0056, 4600, "canvas_pants"), (BIB_DOTS, UPR, 0.0040, 300, "brass_buckle")],
    "O_apron": [(shirt, UPR, 0.0066, 2000, "cloth_top"), (apron, LOW, 0.0060, 1700, "cloth_shirt"), (apron_trim, LOW, 0.0052, 1100, "cloth_top2")],
    "O_dress": [(tee(1.40), UPR, 0.0085, 300, "cloth_shirt"), (dress, LOW, 0.0066, 3400, "cloth_top"), (dress_trim, LOW, 0.0052, 2000, "cloth_top2")],
    "O_armor": [(suit, UPR, 0.0078, 1700, "rubber_suit"), (plates, UPR, 0.0060, 4600, "paint_plate"), (plates_trim, UPR, 0.0056, 1600, "metal_trim"), (lamp, UPR, 0.0040, 240, "glow_visor")],
}
LIMBS = {
    "B_sleeves": [(sleeves, ARM, 0.0068, 1900, "cloth_top"), (cuffs, ARM, 0.0052, 700, "cloth_top2")],
    "B_hands": [(hands, ARM, 0.0048, 2600, "skin_hand")],
    "B_legs": [(trousers, LEG, 0.0078, 2400, "canvas_pants")],
    "B_boots": [(boots, LEG, 0.0058, 2600, "leather_boots"), (soles, LEG, 0.0058, 700, "rubber_sole")],
    "A_arms": [(pauldrons, ARM, 0.0064, 1900, "paint_plate"), (pauldron_trim, ARM, 0.0054, 1100, "metal_trim")],
    "A_legs": [(greaves, LEG, 0.0064, 1500, "paint_plate"), (knee_trim, LEG, 0.0058, 900, "metal_trim")],
}
