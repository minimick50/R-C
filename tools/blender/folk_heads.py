"""Heads for everybody who is not one of Jax's own people: a dozen kinds of creature, the Keepers, and a soldier's helmet.

Each is made to Jax's recipe: one bold shape, big round eyes under a brow with something to say, and a mouth that really opens. Points are
measured from the middle of the skull (q); Blender axes, Z up, facing -Y. A Kind says what it looks like; folk.py does the skinning.
"""
import math

import numpy as np

from jax_head import smooth, wrap
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, join_all, mirror, noise, smax, smin, step


def unit(v):
    return v / np.linalg.norm(v)


class Mouth:
    """A mouth cut into a shut head along the line z = smile(x). The jaw swings about a hinge that follows the smile up at the sides."""

    def __init__(self, shut, smile, wide, hinge=(0.03, -0.04), opens=26.0, rest=None, wet=0.09):
        self.shut, self.smile, self.wide, self.hinge, self.opens = shut, smile, wide, V(0, *hinge), math.radians(opens)
        self.rest = rest or (lambda x: np.full(len(x), -0.06))      # how far open it is when nobody is talking, at each x
        self.wet = wet

    def spread(self, x):
        return np.sqrt(np.clip(1.0 - (x / self.wide) ** 2, 0.0, 1.0)) ** 0.8

    def turn(self, q, ang):
        out = q.copy()
        z0 = self.smile(q[:, 0])
        y, z = q[:, 1] - self.hinge[1], q[:, 2] - z0
        c, s = np.cos(ang), np.sin(ang)
        out[:, 1] = self.hinge[1] + y * c - z * s
        out[:, 2] = z0 + y * s + z * c
        return out

    def opened(self, q):
        a = self.opens * self.spread(q[:, 0])
        up = self.shut(q)
        back = self.turn(q, -a)
        lo = self.shut(back)
        upper = smax(up, -(q[:, 2] - self.smile(q[:, 0]) - 0.05 * step(-0.02, -0.055, up)), 0.012)
        lower = smax(lo, back[:, 2] - self.smile(q[:, 0]) + 0.035 * step(-0.02, -0.055, lo), 0.012)
        behind = smax(up, -(q[:, 1] - (self.hinge[1] - 0.045)), 0.05)
        return join_all([upper, lower, behind], 0.018)

    def weight(self, q):
        """1 for what swings with the jaw, 0 for what stays, measured with the mouth open."""
        a = self.opens * self.spread(q[:, 0]) + 1e-4
        y = -(q[:, 1] - self.hinge[1])
        z = q[:, 2] - self.smile(q[:, 0])
        w = step(0.12, 0.88, np.arctan2(-z, np.maximum(y, 0.012)) / a) * step(-0.02, 0.10, y)
        return w * step(-0.40, -0.26, q[:, 2] + np.maximum(y, 0.0) * 0.5)

    def pose(self, q, w, amount):
        return self.turn(q, -self.opens * self.spread(q[:, 0]) * w * (1.0 - amount))

    def inside(self, q, w):
        back = self.turn(q, -self.opens * self.spread(q[:, 0]) * w)
        i = np.clip(0.5 + (-self.shut(back) - 0.013) * 22.0, 0.0, 1.0)
        near = (np.abs(q[:, 0]) < self.wide * 1.02) & (q[:, 1] < self.hinge[1] + 0.02) & (np.abs(back[:, 2] - self.smile(q[:, 0])) < self.wet)
        return np.where(near, i, 0.0), back

    def lips(self, xs, inset, up):
        """Points just inside the upper lip, and the way it runs there."""
        ys = np.linspace(-0.55, 0.0, 500)
        out = []
        for x in xs:
            z = float(self.smile(np.array([x]))[0])
            out.append(V(x, ys[np.argmax(self.shut(np.stack([np.full(500, x), ys, np.full(500, z)], axis=1)) < 0)] + inset, z + up))
        out = np.array(out)
        t = np.gradient(out, axis=0) if len(out) > 2 else np.tile(V(1, 0, 0), (len(out), 1))
        return out, t / np.linalg.norm(t, axis=1, keepdims=True)

    def teeth(self, n=11, size=(0.0185, 0.013, 0.029), reach=0.78, inset=0.040, up=0.010, only=None):
        xs = [(k / (n - 1) * 2 - 1) * self.wide * reach for k in range(n)] if only is None else only
        arc, tan = self.lips(xs, inset, up)

        def f(q):
            d = np.full(len(q), 1e9)
            for p, t in zip(arc, tan):
                s = 1.0 - 0.35 * (p[0] / (self.wide * reach)) ** 2 if only is None else 1.0
                d = np.minimum(d, box(q, p, (size[0] * s, size[1], size[2] * s), min(size) * 0.92 * s, [t, np.cross(t, V(0, 0, 1)), V(0, 0, 1)]))
            return d
        return f

    def tongue(self, at, r):
        def f(q):
            p = self.turn(q, -np.full(len(q), self.opens))
            return ell(p, at, r) + 0.006 * np.exp(-(q[:, 0] / 0.012) ** 2)
        return f


class Kind:
    """What a head is made of. parts: (mesh, material, field, lo, hi, cell, triangles, how much of it swings with the jaw)."""

    def __init__(self, name, eye, r, lid, tilt=0.0, look=0.10, size=1.0, seat=0.27, field=None, mouth=None, box_=None, tris=6400, cell=0.0080, pale=None, speck=0.7, fin=None,
                 parts=(), talk=None, lids=True):
        self.name, self.eye, self.r, self.lid, self.tilt, self.look, self.size, self.seat = name, V(*eye), r, lid if isinstance(lid, tuple) else (lid, lid), tilt, look, size, seat
        self.field, self.mouth, self.box, self.tris, self.cell = field, mouth, box_, tris, cell
        self.pale = pale or (lambda q: np.zeros(len(q)))
        self.speck, self.fin, self.parts, self.talk, self.lids = speck, fin or (lambda q: np.zeros(len(q))), list(parts), talk, lids


def brow(m, pts, r=(0.017, 0.022, 0.014)):
    return chain(m, pts, r)


def sockets(m, d, eye, r, over=0.55):
    """A soft rim round each eye, and the hollow it sits in."""
    e = V(*eye)
    d = smin(d, ball(m, e + V(0, 0.022, 0), r + 0.013), 0.055)
    return smax(d, -ell(m, e + V(0.010, -over * r, 0.0), (r * 0.985, r * 0.97, r * 1.03)), 0.015)


def tuft(m, a, b, r, flat=0.45, up=(0, 0, 1)):
    """A pointed lock of fur or feather."""
    a, b = V(*a), V(*b)
    mid = a * 0.45 + b * 0.55
    return blade(m, [a, mid, b], [r * 0.8, r, r * 0.08], [r * flat, r * flat, r * 0.08], up)[0]


def neck(m, r0, r1, z1=-0.40, y0=0.03, y1=0.02, z0=-0.10):
    return cap(m, (0, y0, z0), (0, y1, z1), r0, r1)


KINDS = {}


def kind(fn):
    KINDS[fn.__name__] = fn
    return fn


# ================================================================== walrus: all whisker, no hurry
@kind
def walrus():
    E, R = (0.152, -0.250, 0.150), 0.082

    def head(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.02, 0.04), (0.315, 0.29, 0.275)), ell(m, (0, 0.05, -0.18), (0.36, 0.30, 0.22)), 0.14)
        d = smin(d, ell(m, (0.115, -0.30, -0.075), (0.150, 0.135, 0.120)), 0.07)
        d = smin(d, ell(m, (0.0, -0.26, 0.05), (0.11, 0.12, 0.10)), 0.08)
        d = smin(d, ball(m, (0.150, -0.215, 0.145), 0.098), 0.06)
        d = smin(d, chain(m, [(0.05, -0.27, 0.235), (0.15, -0.27, 0.262), (0.26, -0.18, 0.225)], [0.028, 0.034, 0.022]), 0.05)
        d = smax(d, -ball(m, (0.152, -0.262, 0.150), 0.088), 0.014)
        for z, a in ((-0.30, 0.010), (-0.36, 0.010)):
            d = d + a * np.exp(-((m[:, 2] - z + 0.18 * m[:, 0] ** 2) / 0.012) ** 2)
        dots = np.exp(-(((m[:, 0] * 26) % 1 - 0.5) ** 2 + ((m[:, 2] * 26) % 1 - 0.5) ** 2) / 0.05) * step(0.03, 0.0, ell(m, (0.115, -0.30, -0.075), (0.150, 0.135, 0.120))) * step(-0.30, -0.36, q[:, 1])
        return d + 0.004 * noise(q, 14.0) + 0.004 * dots

    def chin(q):
        m = mirror(q)
        return smin(ell(m, (0.0, -0.22, -0.20), (0.13, 0.13, 0.07)), ell(m, (0, -0.16, -0.20), (0.18, 0.14, 0.08)), 0.05)

    def tash(q):
        m = mirror(q)
        d, a = blade(m, [(0.0, -0.435, -0.055), (0.12, -0.445, -0.110), (0.26, -0.36, -0.165), (0.375, -0.25, -0.135), (0.425, -0.20, -0.030), (0.375, -0.215, 0.035)],
                     [0.070, 0.100, 0.094, 0.064, 0.040, 0.018], [0.075, 0.088, 0.078, 0.056, 0.038, 0.018], (0, 0.15, 1))
        g = m[:, 2] + 0.42 * m[:, 0] - 1.6 * np.maximum(m[:, 0] - 0.28, 0)
        return d + 0.0055 * np.sin(g * 105 + 1.4 * noise(m, 5.0)) * step(0.0, 0.08, a) * step(1.0, 0.86, a)

    def brows(q):
        m = mirror(q)
        d = chain(m, [(0.052, -0.325, 0.222), (0.135, -0.330, 0.262), (0.235, -0.262, 0.262), (0.300, -0.195, 0.222)], [0.024, 0.036, 0.032, 0.013], 0.03)
        return d + 0.0035 * np.sin((m[:, 2] - 0.35 * m[:, 0]) * 170 + 1.5 * noise(m, 9.0))

    def tusks(q):
        return chain(mirror(q), [(0.105, -0.37, -0.12), (0.120, -0.415, -0.24), (0.118, -0.425, -0.34), (0.104, -0.405, -0.425)], [0.040, 0.037, 0.028, 0.009], 0.02)

    def nose(q):
        m = mirror(q)
        d = smin(ell(m, (0, -0.415, 0.055), (0.085, 0.055, 0.048)), ell(m, (0.05, -0.405, 0.045), (0.045, 0.045, 0.036)), 0.03)
        return smax(d, -ell(m, (0.045, -0.452, 0.040), (0.017, 0.022, 0.010)), 0.008)
    jaw = lambda q: step(-0.05, -0.16, q[:, 2]) * step(0.02, -0.12, q[:, 1])
    return Kind("walrus", E, R, (0.50, 0.62), 0.08, size=0.88, seat=0.25, field=head, box_=((-0.46, -0.50, -0.50), (0.46, 0.42, 0.40)), tris=5400, cell=0.0095,
                pale=lambda q: np.maximum(step(-0.10, -0.21, q[:, 1]) * step(0.06, -0.04, q[:, 2]), step(-0.12, -0.26, q[:, 2]) * step(0.1, -0.1, q[:, 1])), speck=0.55,
                talk=lambda q: V(0, 0.012, -0.050) * (jaw(q) * step(-0.14, -0.20, q[:, 2]))[:, None],
                parts=[("head", "skin_nose", nose, (-0.14, -0.50, -0.02), (0.14, -0.30, 0.14), 0.0065, 380, 0), ("head", "bone_tusk", tusks, (-0.2, -0.5, -0.46), (0.2, -0.24, -0.04), 0.0075, 420, 0), ("head", "skin_chin", chin, (-0.24, -0.38, -0.32), (0.24, 0.02, -0.08), 0.011, 420, 1),
                       ("tash", "hair_tash", tash, (-0.50, -0.60, -0.32), (0.50, -0.08, 0.10), 0.0074, 2600, 0.35), ("tash", "hair_tash", brows, (-0.36, -0.42, 0.14), (0.36, -0.12, 0.34), 0.0070, 900, 0),
                       ("thin", "hair_tash", lambda q: brows(q * V(1, 1, 1) + V(0, -0.006, -0.004)) + 0.014, (-0.36, -0.42, 0.14), (0.36, -0.12, 0.34), 0.0060, 600, 0)])


# ================================================================== axolotl: a crooked grin and a head full of feathers
@kind
def axolotl():
    E, R = (0.182, -0.170, 0.110), 0.085
    smile = lambda x: -0.080 + 0.95 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.035), (0.335, 0.265, 0.215)), ell(m, (0, -0.120, -0.045), (0.315, 0.205, 0.130)), 0.12)
        d = smin(d, ball(m, (0.225, -0.055, -0.045), 0.118), 0.08)
        d = smin(d, ball(m, (0.182, -0.150, 0.110), 0.102), 0.055)
        d = smin(d, brow(m, [(0.085, -0.225, 0.190), (0.175, -0.235, 0.222), (0.265, -0.165, 0.212)]), 0.05)
        d = smin(d, neck(m, 0.115, 0.105, -0.38), 0.08)
        d = smax(d, -ell(m, (0.034, -0.322, 0.012), (0.010, 0.02, 0.007)), 0.010)
        return smax(d, -ball(m, (0.190, -0.222, 0.108), 0.086), 0.014)

    fronds = [([(0.235, 0.06, 0.145), (0.345, 0.12, 0.255), (0.440, 0.17, 0.395), (0.480, 0.20, 0.545)], 1.0), ([(0.290, 0.07, 0.040), (0.430, 0.14, 0.095), (0.560, 0.20, 0.180), (0.650, 0.23, 0.295)], 1.0),
              ([(0.280, 0.07, -0.070), (0.405, 0.13, -0.085), (0.520, 0.18, -0.060), (0.610, 0.21, 0.010)], 0.85)]
    fronds = [smooth((p, [0.040 * k, 0.074 * k, 0.076 * k, 0.012], [0.026, 0.021, 0.016, 0.007], (-0.6, 0.25, 0.8)), 7) for p, k in fronds]

    def gills(q):
        m = mirror(q)
        best = np.full(len(q), 1e9)
        for spec in fronds:
            d, a = blade(m, *spec)
            stem = chain(m, spec[0], list(np.linspace(0.030, 0.010, len(spec[0]))), 0.01)
            best = np.minimum(best, smin(d + np.abs(0.013 * np.sin(a * 62.0) * step(0.08, 0.2, a)) * step(0.018, 0.045, stem + 0.02) * 1.3, stem, 0.012))
        return best
    M = Mouth(shut, smile, 0.272, (0.03, -0.04), 26, lambda x: -0.05 + 0.42 * np.exp(-((x - 0.11) / 0.085) ** 2))
    return Kind("axolotl", E, R, (0.62, 0.34), 0.12, size=1.04, seat=0.285, field=shut, mouth=M, box_=((-0.40, -0.44, -0.46), (0.40, 0.34, 0.32)), tris=6200,
                pale=lambda q: step(0.005, -0.06, q[:, 2] - smile(np.clip(q[:, 0], -0.3, 0.3))) * step(0.14, -0.02, q[:, 1]), speck=0.75, fin=lambda q: step(0.30, 0.72, np.hypot(q[:, 0], np.maximum(q[:, 2], 0) * 0.9)),
                parts=[("head", "enamel_teeth", M.teeth(12), (-0.26, -0.40, -0.13), (0.26, 0.0, 0.06), 0.0052, 900, 0), ("head", "skin_tongue", M.tongue((0, -0.150, -0.118), (0.115, 0.12, 0.034)), (-0.2, -0.36, -0.36), (0.2, 0.05, 0.02), 0.010, 240, 1),
                       ("fronds", "skin_fin", gills, (-0.76, -0.02, -0.20), (0.76, 0.34, 0.66), 0.0082, 4200, 0)])


# ================================================================== heron: all beak and opinions
@kind
def heron():
    E, R = (0.142, -0.150, 0.105), 0.098
    BK = [V(0, -0.13, -0.035), V(0, -0.29, -0.015), V(0, -0.45, -0.040), V(0, -0.57, -0.110), V(0, -0.615, -0.190)]

    def line(y):
        f = np.clip(-y - 0.16, 0, 1)
        return -0.078 - 0.10 * f - 0.55 * np.clip(-y - 0.33, 0, 1) ** 2 + 0.05 * np.exp(-((-y - 0.15) / 0.05) ** 2)

    def head(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.02, 0.05), (0.225, 0.225, 0.205)), ell(m, (0, 0.0, -0.10), (0.190, 0.190, 0.145)), 0.12)
        d = smin(d, ball(m, V(*E) + V(-0.004, 0.030, 0), 0.118), 0.05)
        d = smin(d, brow(m, [(0.055, -0.235, 0.205), (0.145, -0.235, 0.238), (0.245, -0.150, 0.215)], (0.018, 0.023, 0.014)), 0.045)
        d = smin(d, chain(m, [(0, 0.03, -0.12), (0, 0.075, -0.30), (0, 0.05, -0.56)], [0.130, 0.100, 0.115], 0.05), 0.10)
        d = smax(d, -ball(m, V(*E) + V(0.006, -0.040, 0.0), 0.102), 0.014)
        return d - 0.012 * np.abs(np.sin(np.arctan2(m[:, 1], m[:, 0]) * 7 + m[:, 2] * 50)) * step(-0.14, -0.26, m[:, 2]) + 0.003 * noise(q, 22.0)

    def upper(q):
        m = mirror(q)
        d = smax(chain(m, BK, [0.100, 0.098, 0.084, 0.052, 0.012], 0.03), line(m[:, 1]) + 0.004 - m[:, 2], 0.006)
        d = smax(d, -ell(m, (0.052, -0.235, 0.040), (0.018, 0.026, 0.009)), 0.008)
        return smin(d, chain(m, [(0, -0.12, 0.050), (0, -0.29, 0.072), (0, -0.45, 0.034)], [0.022, 0.020, 0.012]), 0.03)

    def lower(q):
        m = mirror(q)
        return smax(chain(m, [(0, -0.12, -0.060), (0, -0.28, -0.082), (0, -0.42, -0.125), (0, -0.50, -0.175)], [0.088, 0.080, 0.056, 0.014], 0.03), m[:, 2] - line(m[:, 1]) + 0.012, 0.006)
    fan = [([(0, -0.10, 0.215), (0, -0.05, 0.36), (0, 0.06, 0.50), (0, 0.21, 0.60)], 0.056, (1, 0.0, 0.0)), ([(0.045, -0.05, 0.215), (0.115, 0.03, 0.35), (0.180, 0.15, 0.455), (0.235, 0.29, 0.500)], 0.056, (0.9, 0.1, -0.4)),
           ([(0.090, 0.05, 0.185), (0.200, 0.15, 0.270), (0.295, 0.27, 0.315), (0.370, 0.39, 0.290)], 0.054, (0.6, 0.1, -0.8)), ([(0.0, 0.10, 0.20), (0, 0.26, 0.28), (0, 0.43, 0.29), (0, 0.58, 0.21)], 0.056, (1, 0, 0)), ([(0.05, 0.16, 0.08), (0.10, 0.30, 0.10), (0.14, 0.43, 0.06), (0.16, 0.53, -0.03)], 0.048, (0.8, 0, -0.6))]
    sweep = [([(0.0, -0.06, 0.220), (0.0, 0.14, 0.275), (0.0, 0.38, 0.235), (0.0, 0.62, 0.080)], 0.060, (1, 0, 0)), ([(0.055, -0.03, 0.205), (0.075, 0.15, 0.235), (0.090, 0.34, 0.180), (0.100, 0.52, 0.030)], 0.044, (1, 0, 0.3)),
             ([(0.10, 0.02, 0.150), (0.135, 0.16, 0.150), (0.150, 0.29, 0.080), (0.150, 0.39, -0.03)], 0.038, (0.6, 0, 0.8))]

    def plumes(specs):
        made = [smooth((p, [0.028, w, w * 0.94, 0.010], [0.024, 0.020, 0.016, 0.008], up), 7) for p, w, up in specs]

        def f(q):
            m = mirror(q)
            best = np.full(len(q), 1e9)
            for s in made:
                d, a = blade(m, *s)
                best = np.minimum(best, d + 0.0025 * np.sin(a * 80))
            return best
        return f
    return Kind("heron", E, R, (0.52, 0.44), -0.06, size=1.04, seat=0.46, field=head, box_=((-0.32, -0.34, -0.64), (0.32, 0.32, 0.34)), tris=4600, pale=lambda q: step(-0.02, -0.12, q[:, 2]) * step(0.06, -0.06, q[:, 1]), speck=0.7,
                fin=lambda q: step(0.24, 0.60, np.linalg.norm(q, axis=1)) * step(-0.20, -0.05, q[:, 2]),
                parts=[("head", "plastic_beak", upper, (-0.16, -0.70, -0.26), (0.16, -0.03, 0.14), 0.0068, 1300, 0), ("head", "plastic_beak2", lower, (-0.14, -0.60, -0.26), (0.14, -0.03, 0.02), 0.0068, 620, 1), ("head", "skin_wet", lambda q: smax(chain(mirror(q), BK, [0.080, 0.078, 0.064, 0.030, 0.004], 0.03), np.abs(q[:, 2] - line(q[:, 1])) - 0.016, 0.006), (-0.12, -0.58, -0.22), (0.12, -0.05, 0.02), 0.008, 160, 0),
                       ("fan", "skin_fin", plumes(fan), (-0.46, -0.20, -0.12), (0.46, 0.66, 0.68), 0.0078, 3200, 0), ("sweep", "skin_fin", plumes(sweep), (-0.24, -0.14, -0.10), (0.24, 0.70, 0.36), 0.0075, 2000, 0)],
                talk=("beak", V(0, -0.10, -0.055), 17.0))


# ================================================================== frog: eyes on top, grin all the way round
@kind
def frog():
    E, R = (0.172, -0.115, 0.190), 0.098
    smile = lambda x: -0.050 + 0.62 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.0), (0.310, 0.265, 0.180)), ell(m, (0, -0.135, -0.045), (0.330, 0.225, 0.125)), 0.11)
        d = smin(d, ell(m, (0, -0.06, -0.14), (0.250, 0.200, 0.110)), 0.10)
        d = smin(d, ball(m, (0.245, -0.045, -0.030), 0.105), 0.08)
        d = smin(d, neck(m, 0.150, 0.115, -0.40), 0.10)
        d = smin(d, ball(m, V(*E) + V(0, 0.026, -0.004), R + 0.020), 0.050)
        d = smax(d, -ell(m, (0.045, -0.338, 0.040), (0.011, 0.02, 0.008)), 0.010)
        ridge = chain(m, [(0.215, 0.02, 0.150), (0.255, 0.12, 0.090), (0.225, 0.21, 0.010)], [0.020, 0.024, 0.014])
        d = smin(d, ridge, 0.05)
        return smax(d, -ell(m, V(*E) + V(0.012, -0.056, 0.0), (R * 0.985, R * 0.97, R * 1.03)), 0.015)
    M = Mouth(shut, smile, 0.300, (0.04, -0.03), 24)
    return Kind("frog", E, R, (0.54, 0.64), -0.10, look=0.14, size=1.0, seat=0.275, field=shut, mouth=M, box_=((-0.42, -0.44, -0.48), (0.42, 0.36, 0.36)), tris=6400,
                pale=lambda q: np.maximum(step(0.010, -0.045, q[:, 2] - smile(np.clip(q[:, 0], -0.32, 0.32))) * step(0.20, 0.0, q[:, 1]), 0.0), speck=1.0,
                parts=[("head", "skin_tongue", M.tongue((0, -0.170, -0.080), (0.150, 0.150, 0.036)), (-0.24, -0.42, -0.36), (0.24, 0.05, 0.02), 0.010, 280, 1)])


# ================================================================== otter: two good teeth and nothing to hide
@kind
def otter():
    E, R = (0.128, -0.190, 0.090), 0.086
    smile = lambda x: -0.118 + 1.1 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.035, 0.045), (0.270, 0.250, 0.235)), ell(m, (0, -0.02, -0.095), (0.268, 0.235, 0.155)), 0.12)
        for a, b, r in (((0.235, -0.03, -0.03), (0.335, 0.0, -0.105), 0.055), ((0.225, -0.02, -0.095), (0.310, 0.02, -0.180), 0.050), ((0.18, 0.0, -0.155), (0.245, 0.03, -0.245), 0.045)):
            d = smin(d, tuft(m, a, b, r, 0.55, (0, 0, 1)), 0.035)
        d = smin(d, ell(m, (0, -0.205, -0.110), (0.150, 0.130, 0.080)), 0.08)
        pads = smin(ball(m, (0.066, -0.255, -0.062), 0.092), ball(m, (0.0, -0.250, -0.01), 0.070), 0.05)
        d = smin(d, pads, 0.045)
        ear = smax(ell(m, (0.225, 0.03, 0.185), (0.072, 0.040, 0.078)), -ell(m, (0.238, -0.020, 0.190), (0.045, 0.034, 0.050)), 0.012)
        d = smin(d, ear, 0.030)
        d = smin(d, brow(m, [(0.055, -0.235, 0.182), (0.130, -0.240, 0.215), (0.210, -0.180, 0.195)], (0.015, 0.020, 0.012)), 0.045)
        d = smin(d, neck(m, 0.140, 0.115, -0.40), 0.10)
        d = smin(d, tuft(m, (0.02, -0.03, 0.25), (0.05, 0.05, 0.375), 0.045, 0.6, (1, 0, 0)), 0.03)
        d = sockets(m, d, E, R)
        return d + 0.003 * np.sin(m[:, 2] * 60 + m[:, 0] * 50 + 3 * noise(m, 9.0)) * step(-0.12, 0.02, q[:, 1])
    M = Mouth(shut, smile, 0.150, (-0.02, -0.06), 30, wet=0.08)

    def nose(q):
        m = mirror(q)
        d = smin(ell(m, (0, -0.345, 0.028), (0.058, 0.036, 0.034)), ball(m, (0.026, -0.345, 0.014), 0.026), 0.03)
        return smax(d, -ell(m, (0.026, -0.376, 0.010), (0.009, 0.014, 0.007)), 0.006)
    whisk = lambda q: np.min(np.stack([chain(mirror(q), [(0.105, -0.325, z), (0.215, -0.330, z + 0.4 * dz), (0.330, -0.285, z + dz)], [0.0052, 0.0044, 0.0026]) for z, dz in ((-0.040, 0.030), (-0.065, -0.012), (-0.088, -0.052))]), axis=0)
    pale = lambda q: np.maximum(step(0.035, -0.02, ball(mirror(q), (0.066, -0.255, -0.062), 0.092)) * step(0.05, -0.0, q[:, 2]), step(-0.06, -0.15, q[:, 2]) * step(0.08, -0.04, q[:, 1]))
    return Kind("otter", E, R, (0.62, 0.56), -0.05, size=1.04, seat=0.29, field=shut, mouth=M, box_=((-0.36, -0.42, -0.48), (0.36, 0.34, 0.42)), tris=6400, cell=0.0076, pale=pale, speck=0.25, fin=lambda q: 0.55 * step(0.045, 0.02, ell(mirror(q), (0.238, -0.020, 0.190), (0.045, 0.034, 0.050))),
                parts=[("head", "skin_nose", nose, (-0.10, -0.40, -0.03), (0.10, -0.28, 0.08), 0.0056, 260, 0), ("head", "enamel_teeth", lambda q: box(mirror(q), (0.0215, -0.296, -0.140), (0.0195, 0.010, 0.036), 0.009), (-0.06, -0.33, -0.20), (0.06, -0.27, -0.08), 0.0045, 260, 0),
                       ("head", "skin_tongue", M.tongue((0, -0.170, -0.150), (0.075, 0.100, 0.028)), (-0.15, -0.34, -0.38), (0.15, 0.0, -0.04), 0.009, 160, 1), ("head", "hair_whisker", whisk, (-0.35, -0.36, -0.16), (0.35, -0.26, 0.02), 0.0058, 500, 0)])


# ================================================================== tortoise: has seen this before
@kind
def tortoise():
    E, R = (0.138, -0.165, 0.080), 0.084
    smile = lambda x: -0.062 + 1.5 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.055), (0.225, 0.245, 0.205)), ell(m, (0, -0.170, -0.035), (0.185, 0.185, 0.130)), 0.10)
        d = smin(d, ball(m, (0.150, -0.06, -0.055), 0.105), 0.08)
        d = smin(d, ell(m, (0, -0.340, -0.030), (0.055, 0.045, 0.060)), 0.050)                    # the hook of the beak
        for y, z, r in ((0.02, -0.17, 0.128), (0.05, -0.29, 0.112), (0.05, -0.42, 0.118), (0.03, -0.55, 0.135)):
            d = smin(d, ball(m, (0, y, z), r), 0.10)
        d = d + 0.0085 * np.sin(m[:, 2] * 105 + 9 * m[:, 1]) * step(-0.13, -0.20, m[:, 2])
        bag = ell(m, (0.150, -0.215, 0.012), (0.075, 0.045, 0.030))                                # a lifetime of late nights
        d = smin(d, bag, 0.025)
        d = smin(d, brow(m, [(0.050, -0.235, 0.170), (0.135, -0.240, 0.190), (0.230, -0.160, 0.140)], (0.020, 0.028, 0.018)), 0.045)
        plates = np.abs(np.sin(m[:, 0] * 26 + 0.8) * np.cos(m[:, 1] * 24)) * step(0.10, 0.18, m[:, 2])
        d = d - 0.006 * plates
        d = smax(d, -ell(m, (0.030, -0.372, 0.018), (0.009, 0.02, 0.007)), 0.008)
        return sockets(m, d, E, R)
    M = Mouth(shut, smile, 0.180, (-0.01, -0.04), 25, wet=0.075)
    jowl = lambda q: tuft(mirror(q), (0.0, -0.235, -0.150), (0.0, -0.300, -0.340), 0.062, 0.55, (1, 0, 0)) + 0.004 * np.sin(q[:, 0] * 190)

    def brows(q):
        m = mirror(q)
        d = np.minimum(tuft(m, (0.060, -0.262, 0.185), (0.255, -0.270, 0.225), 0.040, 0.7, (0, 0, 1)), tuft(m, (0.110, -0.255, 0.195), (0.305, -0.200, 0.180), 0.036, 0.7, (0, 0, 1)))
        return d + 0.003 * np.sin(m[:, 2] * 180 + m[:, 0] * 60)
    return Kind("tortoise", E, R, (0.26, 0.16), -0.16, size=1.04, seat=0.40, field=shut, mouth=M, box_=((-0.32, -0.46, -0.64), (0.32, 0.38, 0.34)), tris=6200, cell=0.0080, pale=lambda q: step(-0.01, -0.10, q[:, 2]) * step(0.0, -0.10, q[:, 1]) * 0.9, speck=1.0,
                parts=[("head", "skin_tongue", M.tongue((0, -0.190, -0.100), (0.080, 0.110, 0.028)), (-0.15, -0.36, -0.32), (0.15, 0.0, 0.0), 0.009, 160, 1), ("tash", "hair_tash", brows, (-0.34, -0.32, 0.12), (0.34, -0.14, 0.28), 0.0065, 640, 0), ("beard", "hair_tash", jowl, (-0.10, -0.37, -0.36), (0.10, -0.16, -0.08), 0.0075, 420, 1)])


# ================================================================== owl: reads the small print
@kind
def owl():
    E, R = (0.142, -0.185, 0.060), 0.116

    def head(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.03), (0.300, 0.250, 0.265)), ell(m, (0, 0.0, -0.16), (0.275, 0.225, 0.150)), 0.12)
        dish = disc(m, (0.142, -0.150, 0.045), unit(V(0.22, -1, 0.02)), 0.172, 0.055, 0.045)
        d = smin(d, dish, 0.045)
        a = np.arctan2(m[:, 2] - 0.045, m[:, 0] - 0.142)
        rr = np.hypot(m[:, 2] - 0.045, m[:, 0] - 0.142)
        d = d - 0.006 * np.abs(np.sin(a * 11)) * step(0.115, 0.165, rr) * step(-0.10, -0.16, q[:, 1])
        d = smin(d, chain(m, [(0.020, -0.255, 0.120), (0.110, -0.268, 0.205), (0.235, -0.185, 0.275), (0.330, -0.085, 0.400)], [0.026, 0.040, 0.044, 0.008], 0.03), 0.040)
        d = smin(d, neck(m, 0.190, 0.135, -0.42, 0.02, 0.02, -0.16), 0.10)
        d = smax(d, -ell(m, V(*E) + V(0.008, -0.060, 0), (R * 0.985, R * 0.97, R * 1.02)), 0.014)
        scal = np.abs(np.sin(np.arctan2(m[:, 0], m[:, 1]) * 9 + np.pi * 0.5 * np.floor(m[:, 2] * 18))) * step(0.02, 0.10, q[:, 1])
        return d - 0.005 * scal + 0.0025 * noise(q, 22.0)
    top = lambda q: smin(chain(mirror(q), [(0, -0.225, 0.020), (0, -0.300, -0.030), (0, -0.322, -0.085), (0, -0.312, -0.130)], [0.050, 0.050, 0.036, 0.010], 0.02), ell(mirror(q), (0.02, -0.255, 0.0), (0.05, 0.04, 0.045)), 0.03)
    low = lambda q: smax(chain(q, [(0, -0.235, -0.085), (0, -0.285, -0.115)], [0.038, 0.020], 0.02), q[:, 2] + 0.078, 0.005)
    pale = lambda q: step(0.180, 0.150, np.hypot(mirror(q)[:, 0] - 0.142, q[:, 2] - 0.045)) * step(-0.08, -0.14, q[:, 1])

    def specs(q):
        m = mirror(q)
        n = unit(V(0.16, -1, 0.0))
        d = np.minimum(hoop(m, V(*E) + n * 0.105 + V(0.0, 0, -0.012), n, 0.112, 0.0115), chain(m, [(0.0, -0.312, 0.082), (0.036, -0.314, 0.076)], [0.010, 0.010]))
        return np.minimum(d, chain(m, [(0.262, -0.255, 0.062), (0.310, -0.10, 0.070), (0.292, 0.05, 0.050)], [0.0095, 0.0095, 0.0095]))
    return Kind("owl", E, R, (0.46, 0.56), 0.04, look=0.12, size=1.0, seat=0.30, field=head, box_=((-0.40, -0.36, -0.50), (0.40, 0.34, 0.44)), tris=6400, cell=0.0082, pale=pale, speck=0.9, fin=lambda q: step(0.26, 0.40, q[:, 2]) * 0.9,
                parts=[("head", "plastic_beak", top, (-0.10, -0.38, -0.16), (0.10, -0.16, 0.09), 0.0062, 340, 0), ("head", "plastic_beak2", low, (-0.07, -0.33, -0.16), (0.07, -0.18, -0.06), 0.0058, 160, 1), ("specs", "brass_specs", specs, (-0.34, -0.36, -0.10), (0.34, 0.08, 0.20), 0.0052, 1100, 0)],
                talk=("beak", V(0, -0.16, -0.07), 24.0))


# ================================================================== badger: short temper, good boots
@kind
def badger():
    E, R = (0.132, -0.165, 0.088), 0.080
    smile = lambda x: -0.118 + 1.25 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.04, 0.035), (0.285, 0.250, 0.225)), ell(m, (0, 0.0, -0.105), (0.300, 0.235, 0.155)), 0.12)
        for a, b, r in (((0.255, -0.02, 0.0), (0.385, 0.03, -0.085), 0.062), ((0.265, -0.01, -0.075), (0.385, 0.05, -0.185), 0.062), ((0.215, 0.0, -0.150), (0.300, 0.05, -0.275), 0.056)):
            d = smin(d, tuft(m, a, b, r, 0.6, (0, 0, 1)), 0.050)
        d = smin(d, chain(m, [(0, -0.10, -0.015), (0, -0.25, -0.050), (0, -0.365, -0.062)], [0.150, 0.118, 0.074], 0.05), 0.07)
        d = smin(d, ell(m, (0.052, -0.315, -0.080), (0.068, 0.082, 0.056)), 0.04)
        d = smin(d, ell(m, (0, -0.20, -0.145), (0.120, 0.140, 0.062)), 0.05)
        ear = smax(ell(m, (0.225, 0.05, 0.205), (0.070, 0.042, 0.076)), -ell(m, (0.232, 0.0, 0.210), (0.044, 0.034, 0.050)), 0.012)
        d = smin(d, ear, 0.030)
        d = smin(d, chain(m, [(0.045, -0.240, 0.150), (0.120, -0.242, 0.196), (0.215, -0.180, 0.205)], [0.026, 0.034, 0.018]), 0.040)
        d = smin(d, neck(m, 0.165, 0.130, -0.42), 0.10)
        d = sockets(m, d, E, R)
        return d + 0.0035 * np.sin(m[:, 2] * 70 - m[:, 0] * 40 + 3 * noise(m, 9.0)) * step(-0.14, 0.02, q[:, 1])
    M = Mouth(shut, smile, 0.150, (-0.02, -0.06), 27, wet=0.075)

    def nose(q):
        m = mirror(q)
        d = smin(ell(m, (0, -0.432, -0.022), (0.062, 0.042, 0.042)), ball(m, (0.028, -0.430, -0.036), 0.030), 0.03)
        return smax(d, -ell(m, (0.030, -0.466, -0.040), (0.010, 0.016, 0.008)), 0.006)

    def pale(q):
        m = mirror(q)
        up = step(0.062, 0.040, m[:, 0] - 0.10 * np.clip(q[:, 1], 0, 1)) * step(-0.10, -0.04, q[:, 2])
        cheek = step(0.0, 0.03, m[:, 0] - 0.250 - 0.25 * (q[:, 2] + 0.02)) * step(0.10, 0.04, q[:, 2]) * step(0.14, 0.05, q[:, 1]) * step(-0.26, -0.21, q[:, 2])
        chin = step(-0.075, -0.115, q[:, 2]) * step(-0.10, -0.17, q[:, 1]) * step(-0.30, -0.24, q[:, 2])
        return np.maximum(np.maximum(up, cheek), chin)

    def brows(q):
        m = mirror(q)
        return np.minimum(tuft(m, (0.050, -0.272, 0.155), (0.225, -0.262, 0.262), 0.036, 0.75, (0, 0, 1)), tuft(m, (0.10, -0.262, 0.180), (0.285, -0.205, 0.232), 0.034, 0.75, (0, 0, 1))) + 0.003 * np.sin(m[:, 2] * 180)
    return Kind("badger", E, R, (0.48, 0.40), 0.16, size=1.0, seat=0.285, field=shut, mouth=M, box_=((-0.42, -0.48, -0.50), (0.42, 0.34, 0.32)), tris=6400, cell=0.0082, pale=pale, speck=0.0,
                parts=[("head", "skin_nose", nose, (-0.11, -0.50, -0.09), (0.11, -0.36, 0.05), 0.0060, 280, 0), ("head", "enamel_teeth", lambda q: chain(mirror(q), [(0.072, -0.345, -0.092), (0.074, -0.352, -0.138)], [0.013, 0.004]), (-0.10, -0.38, -0.15), (0.10, -0.31, -0.06), 0.0045, 160, 0),
                       ("head", "skin_tongue", M.tongue((0, -0.215, -0.145), (0.068, 0.120, 0.024)), (-0.15, -0.40, -0.38), (0.15, 0.0, -0.04), 0.009, 160, 1), ("tash", "hair_tash", brows, (-0.32, -0.32, 0.10), (0.32, -0.14, 0.30), 0.0065, 640, 0),
                       ("scar", "skin_scar", lambda q: smax(np.abs(shut(q)) - 0.0050, np.maximum(np.abs(q[:, 0] - 0.152 + 0.34 * (q[:, 2] - 0.05)) - 0.0070, np.maximum(np.abs(q[:, 2] - 0.085) - 0.150, q[:, 1] + 0.10)), 0.004), (0.06, -0.36, -0.08), (0.26, -0.09, 0.26), 0.0050, 420, 0)])


# ================================================================== lizard: watches you with one eye and the door with the other
@kind
def lizard():
    E, R = (0.168, -0.115, 0.110), 0.090
    smile = lambda x: -0.062 + 0.95 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.04, 0.035), (0.245, 0.265, 0.190)), ell(m, (0, -0.185, -0.040), (0.225, 0.220, 0.105)), 0.10)
        d = smin(d, ell(m, (0, -0.10, -0.110), (0.200, 0.200, 0.080)), 0.08)
        d = smin(d, ball(m, (0.180, 0.0, -0.045), 0.105), 0.08)
        d = smin(d, chain(m, [(0.030, -0.350, 0.030), (0.080, -0.250, 0.085), (0.135, -0.170, 0.155)], [0.018, 0.022, 0.018]), 0.05)
        turret = ball(m, V(*E) + V(-0.004, 0.022, 0), R + 0.022)
        rings = 0.0045 * np.sin(np.linalg.norm(m - V(*E) - V(0.05, -0.08, 0), axis=1) * 190)
        d = smin(d, turret + rings, 0.045)
        d = smin(d, neck(m, 0.130, 0.110, -0.42), 0.09)
        d = smax(d, -ell(m, (0.050, -0.392, 0.020), (0.011, 0.02, 0.008)), 0.010)
        d = d - 0.0045 * np.abs(np.sin(m[:, 0] * 60 + 1.0) * np.sin((m[:, 1] + m[:, 2]) * 60)) * step(0.0, 0.10, q[:, 1] + 0.4 * q[:, 2])
        return smax(d, -ell(m, V(*E) + V(0.030, -0.052, 0.0), (R * 0.985, R * 0.97, R * 1.03)), 0.015)
    M = Mouth(shut, smile, 0.225, (0.02, -0.04), 25)
    casque = smooth(([(0, -0.10, 0.165), (0, 0.06, 0.255), (0, 0.24, 0.330), (0, 0.38, 0.360)], [0.030, 0.105, 0.120, 0.010], [0.030, 0.034, 0.024, 0.008], (0, 0.45, -1)), 7)

    def crest(q):
        d, a = blade(q, *casque)
        d = d + 0.006 * np.sin(a * 34) * step(0.2, 0.4, a)
        m = mirror(q)
        return smin(d, chain(m, [(0.135, -0.03, 0.190), (0.120, 0.13, 0.235), (0.055, 0.29, 0.325)], [0.020, 0.024, 0.012]), 0.05)

    def spikes(q):
        d = np.full(len(q), 1e9)
        for y, z, h in ((-0.15, 0.175, 0.060), (-0.06, 0.215, 0.085), (0.04, 0.225, 0.100), (0.14, 0.205, 0.095), (0.23, 0.155, 0.080), (0.29, 0.080, 0.065), (0.28, -0.02, 0.055)):
            o = unit(V(0, y * 0.9 + 0.08, z + 0.02))
            b = V(0, y, z - 0.015)
            d = np.minimum(d, blade(q, [b, b + o * h * 0.6 + V(0, 0.012, 0), b + o * h + V(0, 0.035, 0)], [0.040, 0.026, 0.004], [0.022, 0.015, 0.004], tuple(np.cross(o, V(1, 0, 0))))[0])
        return d
    frill_ = [smooth(([(0.150, 0.06, z0), (0.27, 0.11, z1), (0.40, 0.15, z2)], [0.045, 0.070, 0.022], [0.020, 0.012, 0.006], up), 5) for z0, z1, z2, up in ((0.05, 0.13, 0.24, (-0.5, 0, 1)), (-0.03, -0.01, 0.03, (0, 0, 1)), (-0.10, -0.15, -0.19, (0.4, 0, 1)))]
    frill = lambda q: join_all([blade(mirror(q), *s)[0] for s in frill_], 0.045)
    return Kind("lizard", E, R, (0.50, 0.58), -0.02, look=0.34, size=1.04, seat=0.285, field=shut, mouth=M, box_=((-0.34, -0.46, -0.48), (0.34, 0.36, 0.32)), tris=6400,
                pale=lambda q: step(0.005, -0.05, q[:, 2] - smile(np.clip(q[:, 0], -0.26, 0.26))) * step(0.16, 0.0, q[:, 1]), speck=1.0, fin=lambda q: np.maximum(step(0.20, 0.36, q[:, 2]) * step(-0.05, 0.10, q[:, 1]), step(0.22, 0.40, np.abs(q[:, 0]))),
                parts=[("head", "skin_tongue", M.tongue((0, -0.190, -0.092), (0.095, 0.150, 0.030)), (-0.18, -0.40, -0.34), (0.18, 0.05, 0.02), 0.009, 220, 1), ("casque", "skin_fin", crest, (-0.18, -0.16, 0.08), (0.18, 0.46, 0.46), 0.0080, 1300, 0),
                       ("spikes", "skin_fin", spikes, (-0.06, -0.24, -0.10), (0.06, 0.44, 0.38), 0.0066, 1300, 0), ("frill", "skin_fin", frill, (-0.46, 0.0, -0.28), (0.46, 0.24, 0.34), 0.0080, 1500, 0)])


# ================================================================== octopus: a great deal going on upstairs
@kind
def octopus():
    E, R = (0.152, -0.190, 0.020), 0.094

    def head(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.10, 0.215), (0.285, 0.300, 0.265)), ell(m, (0, 0.0, 0.0), (0.262, 0.235, 0.190)), 0.14)
        d = smin(d, ell(m, (0, -0.045, -0.115), (0.215, 0.195, 0.105)), 0.10)
        d = smin(d, brow(m, [(0.065, -0.250, 0.115), (0.155, -0.255, 0.148), (0.245, -0.185, 0.125)], (0.020, 0.026, 0.016)), 0.045)
        d = smin(d, ell(m, (0.255, 0.02, 0.0), (0.060, 0.060, 0.050)), 0.05)
        d = smin(d, neck(m, 0.140, 0.115, -0.40), 0.10)
        d = sockets(m, d, E, R)
        return d + 0.004 * noise(q, 13.0)
    arms_ = [([(0.030, -0.215, -0.105), (0.048, -0.285, -0.205), (0.030, -0.300, -0.320), (0.075, -0.335, -0.395), (0.110, -0.320, -0.365)], 1.0), ([(0.095, -0.195, -0.110), (0.140, -0.265, -0.200), (0.135, -0.275, -0.300), (0.195, -0.290, -0.350), (0.225, -0.270, -0.305)], 1.0),
             ([(0.155, -0.150, -0.110), (0.225, -0.200, -0.175), (0.255, -0.200, -0.255), (0.320, -0.190, -0.270), (0.325, -0.175, -0.215)], 0.95), ([(0.195, -0.080, -0.100), (0.285, -0.105, -0.135), (0.345, -0.095, -0.185), (0.400, -0.075, -0.165), (0.385, -0.070, -0.115)], 0.85)]
    arms_ = [(smooth((p, [0.046 * k, 0.040 * k, 0.032 * k, 0.022 * k, 0.011], [0.046 * k, 0.040 * k, 0.032 * k, 0.022 * k, 0.011], (0, 0, 1)), 11), k) for p, k in arms_]

    def tentacles(q):
        m = mirror(q)
        d = np.full(len(q), 1e9)
        for (pts, w, _, _), k in arms_:
            d = np.minimum(d, chain(m, pts, list(w), 0.015))
        return d

    def suckers(q):
        m = mirror(q)
        d = np.full(len(q), 1e9)
        for (pts, w, _, _), k in arms_:
            for i in range(3, len(pts) - 1):
                t = unit(V(*pts[i + 1]) - V(*pts[i - 1]))
                n = unit(V(0.35, -1, 0.1) - t * (V(0.35, -1, 0.1) @ t))
                d = np.minimum(d, disc(m, V(*pts[i]) + n * w[i] * 0.92, n, w[i] * 0.44, 0.008, 0.006))
        return d

    def wiggle(q):
        k = step(-0.12, -0.32, q[:, 2]) * step(-0.02, -0.12, q[:, 1])
        return np.stack([0.030 * np.sign(q[:, 0]) * k, -0.020 * k, 0.055 * k * np.cos(q[:, 0] * 26)], axis=1)
    return Kind("octopus", E, R, (0.54, 0.46), 0.0, size=0.98, seat=0.30, field=head, box_=((-0.36, -0.36, -0.48), (0.36, 0.46, 0.54)), tris=5200, cell=0.0090, pale=lambda q: step(-0.05, -0.12, q[:, 2]) * step(0.05, -0.08, q[:, 1]) * 0.8, speck=1.0, talk=wiggle,
                parts=[("head", "skin_body", tentacles, (-0.44, -0.40, -0.44), (0.44, -0.02, -0.04), 0.0082, 2600, 0), ("head", "skin_chin", suckers, (-0.42, -0.42, -0.44), (0.42, -0.04, -0.06), 0.0052, 900, 0)])


# ================================================================== moth: soft-spoken, up all night
@kind
def moth():
    E, R = (0.148, -0.150, 0.070), 0.122
    smile = lambda x: -0.112 + 1.9 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.04), (0.255, 0.240, 0.225)), ell(m, (0, -0.09, -0.095), (0.180, 0.170, 0.110)), 0.12)
        d = smin(d, neck(m, 0.130, 0.110, -0.40), 0.10)
        d = smin(d, tuft(m, (0.03, -0.12, 0.23), (0.07, -0.02, 0.375), 0.055, 0.6, (1, 0, 0)), 0.04)
        d = smin(d, tuft(m, (0.0, -0.17, 0.21), (0.0, -0.18, 0.330), 0.050, 0.6, (1, 0, 0)), 0.04)
        d = smin(d, ball(m, V(*E) + V(0, 0.024, 0), R + 0.012), 0.050)
        return smax(d, -ell(m, V(*E) + V(0.014, -0.066, 0.0), (R * 0.985, R * 0.97, R * 1.03)), 0.014) + 0.003 * noise(q, 24.0)
    M = Mouth(shut, smile, 0.085, (-0.02, -0.06), 26, wet=0.05)
    feel = smooth(([(0.075, -0.09, 0.235), (0.150, -0.06, 0.400), (0.260, 0.0, 0.535), (0.400, 0.07, 0.580)], [0.020, 0.075, 0.078, 0.010], [0.018, 0.014, 0.012, 0.006], (-0.75, 0.1, 0.65)), 9)

    def feelers(q):
        m = mirror(q)
        d, a = blade(m, *feel)
        stem = chain(m, feel[0], list(np.linspace(0.021, 0.010, len(feel[0]))), 0.01)
        return smin(d + np.abs(0.016 * np.sin(a * 58)) * step(0.10, 0.2, a) * step(0.010, 0.035, stem) * 1.5, stem, 0.012)

    def mane(q):
        a = np.arctan2(q[:, 0], -q[:, 1])
        d = np.full(len(q), 1e9)
        for i in range(15):
            t = (i / 15) * math.tau
            o = V(math.sin(t), -math.cos(t), 0)
            for z, r, dz, w in ((-0.245, 0.175, -0.120, 0.078), (-0.190, 0.140, -0.050, 0.066)):
                if (i + (z > -0.22)) % 1 == 0:
                    t2 = t + (0.21 if z > -0.22 else 0.0)
                    o2 = V(math.sin(t2), -math.cos(t2), 0)
                    d = smin(d, tuft(q, o2 * r * 0.55 + V(0, 0.02, z + 0.02), o2 * (r + 0.115) + V(0, 0.02, z + dz), w, 0.62, tuple(np.cross(o2, V(0, 0, 1)))), 0.022)
        d = smin(d, ell(q, (0, 0.02, -0.235), (0.165, 0.160, 0.085)), 0.03) + 0.004 * np.sin(a * 45)
        return smax(d, q[:, 2] + 0.215 - 0.12 * step(-0.06, 0.10, q[:, 1]), 0.02)              # clear of the chin when it drops
    return Kind("moth", E, R, (0.60, 0.60), -0.08, look=0.16, size=1.02, seat=0.31, field=shut, mouth=M, box_=((-0.34, -0.34, -0.46), (0.34, 0.32, 0.42)), tris=5000, cell=0.0080, pale=lambda q: step(0.21, 0.17, np.hypot(mirror(q)[:, 0] * 0.75, q[:, 2] + 0.03)) * step(-0.06, -0.13, q[:, 1]) * 0.9, speck=0.2,
                fin=lambda q: step(0.30, 0.52, q[:, 2]), parts=[("feelers", "skin_fin", feelers, (-0.44, -0.14, 0.18), (0.44, 0.12, 0.66), 0.0070, 1700, 0), ("mane", "fur_mane", mane, (-0.34, -0.34, -0.42), (0.34, 0.38, -0.10), 0.0095, 3000, 0)])


# ================================================================== ram: immovable, and knits
@kind
def ram():
    E, R = (0.135, -0.165, 0.080), 0.082
    smile = lambda x: -0.130 + 1.2 * x * x

    def shut(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.045), (0.235, 0.235, 0.215)), chain(m, [(0, -0.08, 0.0), (0, -0.24, -0.065), (0, -0.325, -0.100)], [0.165, 0.128, 0.098], 0.05), 0.09)
        d = smin(d, ell(m, (0.060, -0.340, -0.100), (0.072, 0.075, 0.060)), 0.05)
        d = smin(d, ell(m, (0, -0.215, -0.165), (0.115, 0.135, 0.062)), 0.05)
        ear = smax(blade(m, [(0.205, 0.0, 0.045), (0.320, -0.01, 0.015), (0.425, -0.02, -0.045)], [0.040, 0.064, 0.016], [0.030, 0.026, 0.012], (0, 0.25, 1))[0], -blade(m, [(0.245, -0.035, 0.040), (0.330, -0.045, 0.010), (0.400, -0.05, -0.030)], [0.020, 0.038, 0.008], [0.022, 0.022, 0.012], (0, 0.25, 1))[0], 0.010)
        d = smin(d, ear, 0.030)
        d = smin(d, brow(m, [(0.050, -0.235, 0.160), (0.130, -0.238, 0.195), (0.215, -0.175, 0.180)], (0.018, 0.024, 0.014)), 0.045)
        d = smin(d, neck(m, 0.140, 0.120, -0.42), 0.10)
        d = smax(d, -ell(m, (0.044, -0.418, -0.075), (0.015, 0.022, 0.009)), 0.010)
        return sockets(m, d, E, R)
    M = Mouth(shut, smile, 0.150, (-0.02, -0.06), 25, wet=0.075)
    curl = []
    for i in range(20):
        t = i / 19
        a = -0.9 + t * 5.6
        r = 0.150 * (1 - 0.52 * t)
        curl.append((0.150 + 0.165 * t ** 1.2 + 0.03, 0.055 + r * math.sin(a) + 0.03, 0.125 + r * math.cos(a) - 0.02))
    rad = [0.070 * (1 - 0.82 * (i / 19) ** 1.25) for i in range(20)]

    def horns(q):
        m = mirror(q)
        d = np.full(len(q), 1e9)
        along = np.zeros(len(q))
        for i in range(19):
            e = cap(m, curl[i], curl[i + 1], rad[i], rad[i + 1])
            ab = V(*curl[i + 1]) - V(*curl[i])
            h = np.clip((m - V(*curl[i])) @ ab / (ab @ ab), 0, 1)
            near = e < d
            along = np.where(near, (i + h) / 19, along)
            d = np.where(near, e, d)
        return d + 0.0060 * np.sin(along * 95) * step(1.0, 0.7, along)
    rng = np.random.default_rng(4)
    curls = []
    for i in range(150):
        u = rng.normal(size=3)
        u /= np.linalg.norm(u)
        if u[2] < -0.75 or (u[1] < -0.35 and u[2] < 0.62) or u[0] < -0.05:
            continue
        curls.append((V(0, 0.045, 0.055) + u * V(0.232, 0.240, 0.220), rng.uniform(0.050, 0.072)))
    curls += [(V(0, -0.155, 0.235), 0.068), (V(0.06, -0.135, 0.245), 0.060), (V(0.0, 0.18, -0.12), 0.09), (V(0.10, 0.15, -0.13), 0.08)]

    def wool(q):
        m = mirror(q)
        d = np.full(len(q), 1e9)
        for c, r in curls:
            d = smin(d, ball(m, c, r), 0.014)
        return d + 0.005 * noise(q, 40.0)

    def beard(q):
        d = np.minimum(tuft(q, (0, -0.255, -0.195), (0.0, -0.300, -0.400), 0.062, 0.75, (1, 0, 0)), tuft(mirror(q), (0.03, -0.24, -0.19), (0.055, -0.275, -0.335), 0.045, 0.75, (1, 0, 0)))
        return d + 0.004 * np.sin(q[:, 0] * 170)
    return Kind("ram", E, R, (0.48, 0.58), 0.06, size=1.02, seat=0.30, field=shut, mouth=M, box_=((-0.46, -0.44, -0.50), (0.46, 0.32, 0.32)), tris=5400, cell=0.0080, pale=lambda q: step(-0.02, -0.10, q[:, 2]) * step(-0.12, -0.24, q[:, 1]), speck=0.0,
                parts=[("head", "skin_tongue", M.tongue((0, -0.220, -0.165), (0.066, 0.110, 0.024)), (-0.15, -0.38, -0.40), (0.15, 0.0, -0.06), 0.009, 160, 1), ("horns", "bone_horn", horns, (-0.46, -0.20, -0.10), (0.46, 0.32, 0.36), 0.0082, 2200, 0), ("wool", "fur_hair", wool, (-0.34, -0.26, -0.26), (0.34, 0.38, 0.38), 0.0090, 3400, 0),
                       ("beard", "fur_hair", beard, (-0.11, -0.37, -0.42), (0.11, -0.17, -0.12), 0.0080, 420, 1)])


# ================================================================== Keepers: porcelain, patient, older than the hills
@kind
def keeper():
    E, R = (0.110, -0.205, 0.015), 0.062

    def shell(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.02, 0.06), (0.235, 0.235, 0.255)), ell(m, (0, -0.02, -0.10), (0.190, 0.185, 0.150)), 0.12)
        face = ell(m, (0, -0.255, 0.0), (0.205, 0.155, 0.185))
        d = smax(d, -face, 0.022)
        for x in (0.62, 1.35):
            a = np.arctan2(m[:, 0], -m[:, 1])
            d = d + 0.006 * np.exp(-(((a - x) * 0.23) / 0.006) ** 2) * step(0.02, 0.06, m[:, 2])
        return d
    mask = lambda q: smax(ell(mirror(q), (0, 0.02, -0.01), (0.222, 0.205, 0.200)), q[:, 1] + 0.03, 0.02)

    def eyes(q):
        return ell(mirror(q), (0.068, -0.178, 0.022), (0.034, 0.020, 0.052))

    def mouth(q):
        z = -0.072 + 1.5 * q[:, 0] ** 2
        return smax(np.abs(ell(q, (0, 0.02, -0.01), (0.222, 0.205, 0.200))) - 0.008, np.maximum(np.abs(q[:, 2] - z) - 0.008, np.maximum(np.abs(q[:, 0]) - 0.060, q[:, 1])), 0.004)

    def gold(q):
        m = mirror(q)
        d = np.minimum(hoop(q, (0, -0.02, -0.235), (0, 0, 1), 0.105, 0.030, 0.026), disc(m, (0.225, 0.02, 0.0), (1, 0, 0), 0.072, 0.030, 0.012))
        d = np.minimum(d, disc(m, (0.250, 0.02, 0.0), (1, 0, 0), 0.040, 0.020, 0.010))
        return np.minimum(d, cap(q, (0, 0, -0.20), (0, 0, -0.40), 0.052))
    halo = lambda q: np.minimum(hoop(q, (0, 0.09, 0.19), (0, 1, 0.12), 0.215, 0.015, 0.012), np.min(np.stack([cap(mirror(q), (0.213 * math.sin(a), 0.09, 0.19 + 0.213 * math.cos(a)), (0.290 * math.sin(a), 0.10, 0.19 + 0.290 * math.cos(a)), 0.013, 0.006) for a in (0.0, 0.45, 0.9, 1.35)]), axis=0))
    crest = lambda q: smin(blade(q, [(0, -0.17, 0.235), (0, -0.02, 0.345), (0, 0.17, 0.310), (0, 0.285, 0.140)], [0.018, 0.050, 0.050, 0.012], [0.016, 0.015, 0.014, 0.008], (0, -0.3, 1))[0], cap(q, (0, -0.16, 0.225), (0, 0.23, 0.19), 0.016), 0.02)
    return Kind("keeper", E, R, 0.0, size=0.98, seat=0.31, field=shell, box_=((-0.28, -0.30, -0.28), (0.28, 0.28, 0.34)), tris=2600, cell=0.0085, lids=False, speck=0.0,
                parts=[("head", "glass_mask", mask, (-0.24, -0.20, -0.23), (0.24, 0.0, 0.21), 0.0090, 600, 0), ("head", "glow_eyes", eyes, (-0.14, -0.22, -0.05), (0.14, -0.15, 0.10), 0.0060, 360, 0), ("head", "glow_eyes", mouth, (-0.08, -0.22, -0.10), (0.08, -0.14, -0.04), 0.0045, 260, 0), ("head", "brass_trim", gold, (-0.29, -0.16, -0.42), (0.29, 0.14, 0.10), 0.0080, 900, 0),
                       ("halo", "brass_trim", halo, (-0.33, 0.05, -0.05), (0.33, 0.16, 0.52), 0.0060, 1100, 0), ("crest", "brass_trim", crest, (-0.06, -0.22, 0.12), (0.06, 0.34, 0.42), 0.0068, 500, 0)])


# ================================================================== what a soldier has instead of a face
@kind
def helmet():
    E, R = (0.12, -0.2, 0.05), 0.06

    def dome(q):
        m = mirror(q)
        d = smin(ell(m, (0, 0.03, 0.055), (0.285, 0.295, 0.245)), ell(m, (0, 0.0, -0.090), (0.268, 0.265, 0.150)), 0.10)
        d = smin(d, box(m, (0, -0.225, -0.145), (0.150, 0.110, 0.085), 0.05), 0.07)
        slot = box(m, (0, -0.32, 0.050), (0.235, 0.160, 0.066), 0.045)
        d = smax(d, -slot, 0.016)
        d = smin(d, chain(m, [(0, -0.280, 0.165), (0.130, -0.262, 0.158), (0.265, -0.130, 0.125)], [0.032, 0.032, 0.022]), 0.030)
        d = smin(d, blade(q, [(0, -0.20, 0.255), (0, 0.0, 0.325), (0, 0.22, 0.250), (0, 0.32, 0.08)], [0.030, 0.040, 0.040, 0.012], [0.036, 0.036, 0.034, 0.018], (0, 0, 1))[0], 0.020)
        return d + 0.007 * np.exp(-((np.arctan2(m[:, 0], -m[:, 1]) - 1.30) * 0.27 / 0.007) ** 2) * step(0.10, 0.14, m[:, 2])

    def dark(q):
        m = mirror(q)
        d = np.minimum(disc(m, (0.285, 0.01, -0.02), (1, 0, 0.05), 0.088, 0.032, 0.014), smax(ell(m, (0, 0.02, 0.02), (0.262, 0.268, 0.215)), q[:, 1] + 0.05, 0.02))
        for z in (-0.120, -0.158, -0.196):
            d = np.minimum(d, box(m, (0.0, -0.335, z), (0.078, 0.014, 0.011), 0.008))
        d = np.minimum(d, cap(m, (0.115, -0.315, -0.165), (0.205, -0.180, -0.225), 0.024, 0.022))
        d = np.minimum(d, hoop(q, (0, 0.01, -0.225), (0, -0.1, 1), 0.165, 0.040, 0.044))
        return np.minimum(d, cap(q, (0.300, 0.05, 0.03), (0.325, 0.10, 0.33), 0.009, 0.006))
    visor = lambda q: smax(ell(mirror(q), (0, 0.02, 0.045), (0.268, 0.278, 0.235)), np.maximum(q[:, 1] + 0.09, np.abs(q[:, 2] - 0.050 - 0.10 * np.abs(q[:, 0])) - 0.036), 0.010)
    return Kind("helmet", E, R, 0.0, size=0.94, seat=0.245, field=dome, box_=((-0.36, -0.42, -0.30), (0.36, 0.38, 0.40)), tris=3000, cell=0.0088, lids=False, speck=0.0,
                parts=[("head", "metal_trim", dark, (-0.36, -0.40, -0.30), (0.36, 0.32, 0.38), 0.0082, 1800, 0), ("head", "glow_visor", visor, (-0.28, -0.29, -0.02), (0.28, -0.07, 0.11), 0.0080, 420, 0)])
