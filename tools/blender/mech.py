"""Heavy walker legs, sculpted: an armoured thigh, a big disc knee with a guard, a layered shin over pistons, and a splayed
foot. Points are Godot coordinates in the space of the leg's hinge; every function returns pieces for common.Thing."""
import bpy
import numpy as np
from mathutils import Vector

from sculpt import V, ball, box, cap, disc, hoop, points, smax, smin, solid, step

STEEL, DARK, METAL = "steel_drill", "dark_trim", "metal_frame"


def g(p):
    return V(p[0], -p[2], p[1])


def unit(v):
    return v / np.linalg.norm(v)


def clay(mat, field, lo, hi, cell, tris):
    """A sculpted piece as (verts, faces, material)."""
    ob = solid("clay", field, np.minimum(lo, hi), np.maximum(lo, hi), cell, tris, mat)
    out = ([Vector(p) for p in points(ob)], [tuple(q.vertices) for q in ob.data.polygons], mat)
    me = ob.data
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out


def frame(a, b, out):
    t = unit(b - a)
    s = unit(np.cross(t, out))
    return t, np.cross(s, t) * (1 if np.dot(np.cross(s, t), out) > 0 else -1), s


def shell(P, a, b, out, prof, grooves=(), open_back=True):
    """Armour round a limb. prof: (how far along, half depth, half width) rows."""
    t, o, s = frame(a, b, out)
    L = np.linalg.norm(b - a)
    q = P - a
    u, x, y = q @ t / L, q @ o, q @ s
    us = [k[0] for k in prof]
    d_, w_ = np.interp(u, us, [k[1] for k in prof]), np.interp(u, us, [k[2] for k in prof])
    k = ((np.abs(x) / d_) ** 4 + (np.abs(y) / w_) ** 4) ** 0.25
    d = (k - 1) * np.minimum(d_, w_)
    r = prof[1][2]
    for gu in grooves:
        d = d + 0.05 * r * np.exp(-((u - gu) * L / (0.035 * r)) ** 2)
    d = d - 0.05 * r * np.exp(-(y / (0.10 * r)) ** 2) * step(0.0, 0.5 * r, x)
    d = smax(d, np.maximum(us[0] - u, u - us[-1]) * L, 0.10 * r)
    if open_back:
        d = smax(d, -np.maximum(np.abs(y) - 0.42 * r, x + 0.25 * r), 0.08 * r)
    return d


def around(*pts, m=1.0):
    p = np.array(pts)
    return p.min(axis=0) - m, p.max(axis=0) + m


def thigh(a, b, r, main, accent, out=None):
    a, b = g(a), g(b)
    out = V(0, 0, 1) if out is None else out
    t, o, s = frame(a, b, out)
    box_ = around(a, b, m=1.7 * r)
    c = r * 0.075
    prof = [(0.10, 0.70 * r, 0.80 * r), (0.30, 0.92 * r, 1.0 * r), (0.62, 0.86 * r, 0.92 * r), (0.90, 0.58 * r, 0.66 * r)]
    under = a - o * 0.72 * r
    return [clay(DARK, lambda P: np.minimum(ball(P, a, 1.12 * r), cap(P, a, b, 0.42 * r)), *box_, c, 900),
            clay(METAL, lambda P: np.minimum(np.minimum(hoop(P, a + t * 0.55 * r, t, 0.98 * r, 0.17 * r), disc(P, a, s, 0.62 * r, 1.22 * r, 0.08 * r)), cap(P, under + t * 0.2 * r, b - o * 0.45 * r, 0.12 * r)), *box_, c * 0.9, 1100),
            clay(main, lambda P: shell(P, a, b, out, prof, (0.36, 0.70), False), *box_, c, 1500),
            clay(accent, lambda P: smax(shell(P, a, b, out, prof, (), False) - 0.06 * r, np.maximum(np.abs((P - a) @ t - 0.53 * np.linalg.norm(b - a)) - 0.12 * r, -((P - a) @ o)), 0.05 * r), *box_, c * 0.8, 500)]


def knee(p, r, main, accent, side, out):
    """The joint: a stack of discs with a bolted cap, and a guard that juts over it."""
    p = g(p)
    box_ = around(p, m=2.1 * r)
    c = r * 0.07
    ax = unit(side)
    up = V(0, 0, 1)
    o = unit(out)

    def caps(P):
        q = P.copy()
        d = disc(q, p, ax, 0.74 * r, 1.12 * r, 0.10 * r)
        for k in range(6):
            a = k * np.pi / 3
            v = (np.cross(ax, up) * np.cos(a) + up * np.sin(a)) * 0.5 * r
            for e in (1, -1):
                d = np.minimum(d, ball(q, p + v + ax * 1.12 * r * e, 0.10 * r))
        return d

    def guard(P):
        q = P - p
        x, y, z = q @ o, q @ ax, q[:, 2]
        d = (((np.abs(x - 0.55 * r) / (0.75 * r)) ** 3 + (np.abs(y) / (0.80 * r)) ** 3 + (np.abs(z - 0.18 * r) / (1.05 * r)) ** 3) ** (1 / 3) - 1) * 0.75 * r
        d = smax(d, -(np.linalg.norm(q, axis=1) - 1.12 * r), 0.06 * r)
        d = d - 0.07 * r * np.exp(-(y / (0.10 * r)) ** 2)
        horn = cap(P, p + o * 0.95 * r + up * 0.75 * r, p + o * 1.25 * r + up * 1.45 * r, 0.26 * r, 0.05 * r)
        return smin(d, horn, 0.15 * r)

    return [clay(DARK, lambda P: disc(P, p, ax, 1.0 * r, 0.80 * r, 0.10 * r), *box_, c, 500), clay(METAL, caps, *box_, c * 0.9, 1100), clay(accent, guard, *box_, c, 900)]


def shin(a, b, r, main, accent, out, ground, foot=1.0):
    """From knee to ankle to the ground. out: which way the leg faces (Blender space)."""
    a, b = g(a), g(b)
    t, o, s = frame(a, b, out)
    L = np.linalg.norm(b - a)
    box_ = around(a, b, m=1.5 * r)
    c = r * 0.08
    prof = [(0.09, 0.72 * r, 0.80 * r), (0.24, 1.02 * r, 1.06 * r), (0.50, 0.90 * r, 0.94 * r), (0.84, 0.50 * r, 0.60 * r)]

    def pistons(P):
        d = np.full(len(P), 1e9)
        for e in (1, -1):
            top, end = a + t * 0.10 * L - o * 0.40 * r + s * 0.26 * r * e, b - t * 0.02 * L - o * 0.36 * r + s * 0.24 * r * e
            d = np.minimum(d, cap(P, top, end, 0.09 * r))
        return np.minimum(d, cap(P, a, b, 0.34 * r))

    def sleeves(P):
        d = np.full(len(P), 1e9)
        for e in (1, -1):
            top, end = a + t * 0.10 * L - o * 0.40 * r + s * 0.26 * r * e, b - t * 0.02 * L - o * 0.36 * r + s * 0.24 * r * e
            d = np.minimum(d, cap(P, top, top + (end - top) * 0.52, 0.15 * r))
        return np.minimum(d, np.minimum(hoop(P, a + t * 0.88 * L, t, 0.50 * r, 0.12 * r), hoop(P, a + t * 0.94 * L, t, 0.46 * r, 0.10 * r)))

    y0 = ground
    pad = V(b[0], b[1], y0)
    fr = 1.0 * r * foot
    fwd = unit(V(out[0], out[1], 0))
    lat = V(-fwd[1], fwd[0], 0)
    toes = [(fwd, 1.35), (unit(fwd * 0.45 + lat), 1.15), (unit(fwd * 0.45 - lat), 1.15), (-fwd, 0.95)]
    fbox = (pad - V(2.4 * fr, 2.4 * fr, 0.1 * fr), pad + V(2.4 * fr, 2.4 * fr, 1.5 * fr))

    def toe_shape(P):
        d = np.minimum(ball(P, V(b[0], b[1], b[2]), 0.62 * r), disc(P, pad + V(0, 0, 0.42 * fr), (0, 0, 1), 0.78 * fr, 0.30 * fr, 0.14 * fr))
        for v, L_ in toes:
            sd = V(-v[1], v[0], 0)
            slope = unit(v * L_ * fr + V(0, 0, -0.26 * fr))
            nrm = np.cross(sd, slope)
            m = pad + v * 0.80 * fr * L_ + V(0, 0, 0.36 * fr)
            d = smin(d, box(P, m, (0.62 * fr * L_, 0.30 * fr, 0.17 * fr), 0.10 * fr, [slope, sd, nrm]), 0.10 * fr)
        return smax(d, y0 + 0.05 * fr - P[:, 2], 0.04 * fr)

    def toe_plate(P):
        d = np.full(len(P), 1e9)
        for v, L_ in toes:
            sd = V(-v[1], v[0], 0)
            slope = unit(v * L_ * fr + V(0, 0, -0.26 * fr))
            nrm = np.cross(sd, slope)
            m = pad + v * 0.84 * fr * L_ + V(0, 0, 0.52 * fr)
            d = np.minimum(d, box(P, m, (0.42 * fr * L_, 0.25 * fr, 0.07 * fr), 0.05 * fr, [slope, sd, nrm]))
        return d

    def claws(P):
        d = np.full(len(P), 1e9)
        for v, L_ in toes:
            tip = pad + v * 1.42 * fr * L_
            d = np.minimum(d, cap(P, tip + V(0, 0, 0.24 * fr), tip + v * 0.42 * fr + V(0, 0, 0.07 * fr), 0.19 * fr, 0.04 * fr))
        return d

    return [clay(STEEL, pistons, *box_, c * 0.9, 700), clay(DARK, sleeves, *box_, c * 0.85, 1000), clay(main, lambda P: shell(P, a, b, out, prof, (0.30, 0.58)), *box_, c, 1900),
            clay(accent, lambda P: smax(shell(P, a, b, out, prof) - 0.07 * r, np.maximum(np.abs((P - a) @ t - 0.44 * L) - 0.13 * r, -((P - a) @ o)), 0.05 * r), *box_, c * 0.8, 450),
            clay(DARK, toe_shape, *fbox, 0.075 * fr, 1500), clay(accent, toe_plate, *fbox, 0.06 * fr, 500), clay(STEEL, claws, *fbox, 0.055 * fr, 500)]


def hung(upper, lower, ankle, r, main, accent):
    """A leg in the three parts that the game bends (scripts/combat/stride.gd): each hangs straight down from its own joint, the way it bends towards -Z."""
    back, side = V(0, 1, 0), V(1, 0, 0)
    calf = shin((0, 0, 0), (0, -lower, 0), r * 1.05, main, accent, back, -lower - ankle)
    paw = shin((0, lower, 0), (0, 0, 0), r * 1.05, main, accent, V(0, -1, 0), -ankle)
    return thigh((0, 0, 0), (0, -upper, 0), r, main, accent, back), knee((0, 0, 0), r * 0.95, main, accent, side, back) + calf[:4], paw[4:]
