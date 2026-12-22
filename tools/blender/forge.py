"""Turned, folded and grooved shapes for machines, built on sculpt.py. All coordinates here are Godot's: Y up, Z forward."""
import math

import bpy
import numpy as np
from mathutils import Vector

from sculpt import V, box, ell, hoop, points, smax, solid

X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
SPAN = [V(-0.44, -0.26, -0.20), V(0.44, 1.05, 0.72)]      # where to look for shapes; set with span()


def span(lo, hi):
    SPAN[0], SPAN[1] = V(*lo), V(*hi)


def piece(mat, field, tris, cell=0.0044, look=0.02):
    """A sculpted piece as (verts, faces, material), in Blender space. Finds its own bounds with a coarse look first."""
    ax = [np.arange(SPAN[0][i], SPAN[1][i], look) for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), axis=-1).reshape(-1, 3)
    near = g[field(g) < look * 1.1]
    lo, hi = near.min(axis=0) - look * 1.5, near.max(axis=0) + look * 1.5
    ob = solid("piece", lambda P: field(np.stack([P[:, 0], P[:, 2], -P[:, 1]], axis=1)), V(lo[0], -hi[2], lo[1]), V(hi[0], -lo[2], hi[1]), cell, tris, mat)
    out = ([Vector(p) for p in points(ob)], [tuple(q.vertices) for q in ob.data.polygons], mat)
    me = ob.data
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out


def sym(Q):
    P = Q.copy()
    P[:, 0] = np.abs(P[:, 0])
    return P


def tilted(c, half, deg, r=0.01):
    """A rounded box leaning back by deg about the X axis."""
    a = math.radians(deg)
    ax = [X, V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))]
    return lambda Q: box(Q, c, half, r, ax)


def lathe(prof, y=0.05, p=2.0):
    """A turned shape along +Z. prof: (z, radius) rows."""
    zs, rs = [k[0] for k in prof], [k[1] for k in prof]

    def f(Q):
        r = (np.abs(Q[:, 0]) ** p + np.abs(Q[:, 1] - y) ** p) ** (1 / p)
        return smax((r - np.interp(Q[:, 2], zs, rs)) * 0.8, np.maximum(zs[0] - Q[:, 2], Q[:, 2] - zs[-1]), 0.006)
    return f


def spin(Q, y, n, turn=0.0):
    """Folds points about the barrel so one claw makes n of them."""
    a = np.arctan2(Q[:, 1] - y, Q[:, 0]) - turn
    r = np.hypot(Q[:, 0], Q[:, 1] - y)
    k = 2 * math.pi / n
    a = a - np.round(a / k) * k
    return np.stack([np.cos(a) * r, np.sin(a) * r, Q[:, 2]], axis=1)


def rows(f, zs):
    """The nearest of several copies of a ring at different z."""
    return lambda Q: np.min(np.stack([f(Q, z) for z in zs]), axis=0)


def ring_at(y, r, t, tall=None):
    return lambda Q, z: hoop(Q, (0, y, z), Z, r, t, tall)


def studs(pts, r=0.0075):
    return lambda Q: np.min(np.stack([ell(sym(Q), p, (r, r, r)) for p in pts]), axis=0)


def groove(d, at, w=0.0035, deep=0.004):
    return d + deep * np.exp(-(at / w) ** 2)
