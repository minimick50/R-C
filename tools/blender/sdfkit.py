# A small sculpting kit: shapes are signed distance fields blended like clay,
# meshed with surface nets, thinned by Blender, given soft baked shadows and
# written straight to a .glb with a palette index per vertex and (optionally)
# a skeleton. Everything is in Godot space: x right, y up, facing -z, metres.
import json
import math
import os
import struct

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "models")


# ------------------------------------------------------------------ fields
class F:
    """A distance field. Combine with | (union), & (intersection), - (cut)."""

    def __init__(self, fn):
        self.fn = fn

    def __call__(self, p):
        return self.fn(p)

    def __or__(self, o):
        return F(lambda p: np.minimum(self(p), o(p)))

    def __and__(self, o):
        return F(lambda p: np.maximum(self(p), o(p)))

    def __sub__(self, o):
        return F(lambda p: np.maximum(self(p), -o(p)))

    def grow(self, r):
        return F(lambda p: self(p) - r)

    def shell(self, t):
        """Hollow skin of thickness t, lying inside the original surface."""
        return F(lambda p: np.abs(self(p) + t * 0.5) - t * 0.5)

    def move(self, c):
        c = np.array(c, float)
        return F(lambda p: self(p - c))

    def rot(self, deg, about=(0, 0, 0)):
        m = rot_m(deg)
        c = np.array(about, float)
        return F(lambda p: self((p - c) @ m + c))

    def scale(self, s, about=(0, 0, 0)):
        s = np.broadcast_to(np.array(s, float), (3,))
        c = np.array(about, float)
        return F(lambda p: self((p - c) / s + c) * s.min())

    def warp(self, fn):
        return F(lambda p: self(fn(p)))

    def plus(self, fn):
        return F(lambda p: self(p) + fn(p))

    def sym(self):
        """Mirror the +x half onto -x."""
        return F(lambda p: self(np.stack((np.abs(p[:, 0]), p[:, 1], p[:, 2]), 1)))


def rot_m(deg):
    """Row-vector matrix that undoes an XYZ (x first) rotation in degrees."""
    rx, ry, rz = [math.radians(a) for a in deg]
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Z @ Y @ X


def turn(v, deg):
    return np.array(v, float) @ rot_m(deg).T


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def U(*fs, k=0.0):
    """Union; k > 0 melts the pieces together over about k metres."""
    def fn(p):
        d = fs[0](p)
        for f in fs[1:]:
            d = smin(d, f(p), k) if k > 0 else np.minimum(d, f(p))
        return d
    return F(fn)


def cut(a, b, k=0.0):
    if k <= 0:
        return a - b
    return F(lambda p: -smin(-a(p), b(p), k))


def both(a, b, k=0.0):
    if k <= 0:
        return a & b
    return F(lambda p: -smin(-a(p), -b(p), k))


def _n(v):
    v = np.array(v, float)
    return v / (np.linalg.norm(v) or 1.0)


def ell(c, r, rot=None):
    c = np.array(c, float)
    r = np.broadcast_to(np.array(r, float), (3,))
    m = rot_m(rot) if rot is not None else None

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        k0 = np.sqrt(((q / r) ** 2).sum(1))
        k1 = np.sqrt(((q / (r * r)) ** 2).sum(1))
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    return F(fn)


def cap(a, b, ra, rb=None):
    """A rounded cone from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    rb = ra if rb is None else rb
    ba = b - a
    L = float(ba @ ba) or 1e-9

    def fn(p):
        q = p - a
        t = np.clip(q @ ba / L, 0.0, 1.0)
        return np.sqrt(((q - t[:, None] * ba) ** 2).sum(1)) - (ra + (rb - ra) * t)
    return F(fn)


def box(c, half, r=0.0, rot=None):
    c, half = np.array(c, float), np.array(half, float)
    m = rot_m(rot) if rot is not None else None

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        q = np.abs(q) - (half - r)
        return np.sqrt((np.maximum(q, 0.0) ** 2).sum(1)) + np.minimum(q.max(1), 0.0) - r
    return F(fn)


AX = {"x": 0, "y": 1, "z": 2}


def cyl(c, rad, half, r=0.0, axis="y", rot=None, rad2=None):
    """Cylinder (or cone: rad at the -axis end, rad2 at the +axis end)."""
    c = np.array(c, float)
    m = rot_m(rot) if rot is not None else None
    a = AX[axis]
    o = [i for i in range(3) if i != a]
    rad2 = rad if rad2 is None else rad2

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        t = np.clip(q[:, a] / (2 * half) + 0.5, 0, 1)
        R = rad + (rad2 - rad) * t
        slope = 1.0 / math.sqrt(1.0 + ((rad2 - rad) / (2 * half)) ** 2)
        dr = (np.hypot(q[:, o[0]], q[:, o[1]]) - R) * slope + r
        dy = np.abs(q[:, a]) - half + r
        return np.hypot(np.maximum(dr, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dr, dy), 0) - r
    return F(fn)


def tor(c, R, r, axis="y", rot=None, squash=(1, 1)):
    c = np.array(c, float)
    m = rot_m(rot) if rot is not None else None
    a = AX[axis]
    o = [i for i in range(3) if i != a]

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        w = np.hypot(q[:, o[0]] / squash[0], q[:, o[1]] / squash[1]) - R
        return np.hypot(w * min(squash), q[:, a]) - r
    return F(fn)


def _poly2(x, y, pts):
    """Signed distance to a closed 2D polygon."""
    pts = np.array(pts, float)
    n = len(pts)
    d = np.full(x.shape, 1e9)
    s = np.ones(x.shape)
    j = n - 1
    for i in range(n):
        e = pts[j] - pts[i]
        wx, wy = x - pts[i][0], y - pts[i][1]
        t = np.clip((wx * e[0] + wy * e[1]) / max(e @ e, 1e-12), 0, 1)
        bx, by = wx - e[0] * t, wy - e[1] * t
        d = np.minimum(d, bx * bx + by * by)
        c1 = y >= pts[i][1]
        c2 = y < pts[j][1]
        c3 = e[0] * wy > e[1] * wx
        flip = (c1 & c2 & c3) | (~c1 & ~c2 & ~c3)
        s = np.where(flip, -s, s)
        j = i
    return s * np.sqrt(d)


def rev(c, prof, r=0.0, rot=None, squash=(1, 1), wave=None):
    """Spin a closed (radius, height) outline around +y at c. wave(angle) lifts it."""
    c = np.array(c, float)
    m = rot_m(rot) if rot is not None else None

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        rad = np.hypot(q[:, 0] / squash[0], q[:, 2] / squash[1])
        y = q[:, 1]
        if wave is not None:
            y = y - wave(np.arctan2(q[:, 0], -q[:, 2]), rad)
        return _poly2(rad, y, prof) * min(min(squash), 1.0) - r
    return F(fn)


def ext(c, pts, half, r=0.0, axis="z", rot=None):
    """Push a closed 2D outline out along an axis (z: outline is in x, y)."""
    c = np.array(c, float)
    m = rot_m(rot) if rot is not None else None
    a = AX[axis]
    o = {"z": (0, 1), "x": (2, 1), "y": (0, 2)}[axis]

    def fn(p):
        q = p - c
        if m is not None:
            q = q @ m
        d2 = _poly2(q[:, o[0]], q[:, o[1]], pts) + r
        dz = np.abs(q[:, a]) - half + r
        return np.hypot(np.maximum(d2, 0), np.maximum(dz, 0)) + np.minimum(np.maximum(d2, dz), 0) - r
    return F(fn)


def spline(pts, n):
    """Catmull-Rom through pts (any row width), n points out."""
    pts = np.array(pts, float)
    ext_ = np.vstack((2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]))
    out = []
    m = len(pts) - 1
    for i in range(n):
        t = i / (n - 1) * m
        k = min(int(t), m - 1)
        f = t - k
        a, b, c, d = ext_[k], ext_[k + 1], ext_[k + 2], ext_[k + 3]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def lock(pts, radii, flat=1.0, face=None, n=14):
    """A tapering strand along a spline. flat < 1 squashes it along `face`
    (the direction its broad side looks), which may be one vector or one per point."""
    P = spline(pts, n)
    R = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii)
    if face is None:
        face = (0, 0, 1)
    face = np.array(face, float)
    faces = spline(face, n) if face.ndim == 2 else np.repeat(face[None], n, 0)

    def fn(p):
        best = np.full(len(p), 1e9)
        for i in range(n - 1):
            a, b = P[i], P[i + 1]
            ba = b - a
            L = float(ba @ ba) or 1e-9
            q = p - a
            t = np.clip(q @ ba / L, 0, 1)
            w = q - t[:, None] * ba
            r = R[i] + (R[i + 1] - R[i]) * t
            if flat < 1.0:
                tan = ba / math.sqrt(L)
                nn = faces[i] - (faces[i] @ tan) * tan
                nn /= np.linalg.norm(nn) or 1.0
                h = w @ nn
                side2 = np.maximum((w * w).sum(1) - h * h, 0)
                k = np.sqrt(side2 + (h / flat) ** 2)
                g = np.sqrt(side2 + (h / flat ** 2) ** 2)
                d = np.where(g > 1e-9, k * (k - r) / np.maximum(g, 1e-9), -r * flat)
            else:
                d = np.sqrt((w * w).sum(1)) - r
            best = np.minimum(best, d)
        return best
    return F(fn)


def loft(secs, cap_r=0.02, n=2.0, fold=None):
    """A body skinned over ellipses: rows of (y, rx, rz[, cz[, n]]) from bottom to top.
    fold(angle, y) adds to the radius; angle 0 is the front, growing toward +x."""
    rows = [(s[0], s[1], s[2], s[3] if len(s) > 3 else 0.0, s[4] if len(s) > 4 else n) for s in secs]
    rows.sort()
    ys = np.array([r[0] for r in rows])
    cols = [np.array([r[i] for r in rows]) for i in range(1, 5)]
    slopes = [_pchip(ys, c) for c in cols]

    def at(y):
        return [_hermite(ys, c, m, np.clip(y, ys[0], ys[-1])) for c, m in zip(cols, slopes)]

    def fn(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        rx, rz, cz, ex = at(y)
        zz = z - cz
        k = (np.abs(x / rx) ** ex + np.abs(zz / rz) ** ex) ** (1.0 / ex)
        rad = np.hypot(x, zz)
        d = np.where(k > 1e-6, rad * (1.0 - 1.0 / np.maximum(k, 1e-6)), -np.minimum(rx, rz))
        d = np.maximum(d, -np.minimum(rx, rz))
        if fold is not None:
            d = d - fold(np.arctan2(x, -zz), y) * np.clip(k, 0, 1)
        dy = np.maximum(ys[0] - y, y - ys[-1])
        a, b = d + cap_r, dy + cap_r
        return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - cap_r
    f = F(fn)
    f.at = at
    return f


def _pchip(x, y):
    h = np.diff(x)
    d = np.diff(y) / h
    m = np.zeros(len(x))
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]
    return m


def _hermite(x, y, m, q):
    i = np.clip(np.searchsorted(x, q) - 1, 0, len(x) - 2)
    h = x[i + 1] - x[i]
    t = (q - x[i]) / h
    return ((1 + 2 * t) * (1 - t) ** 2) * y[i] + t * (1 - t) ** 2 * h * m[i] + t * t * (3 - 2 * t) * y[i + 1] + t * t * (t - 1) * h * m[i + 1]


def above(y, slope=(0, 0)):
    """Half space over a plane at height y; slope tips it by (per x, per z)."""
    return F(lambda p: y + p[:, 0] * slope[0] + p[:, 2] * slope[1] - p[:, 1])


def below(y, slope=(0, 0)):
    return F(lambda p: p[:, 1] - (y + p[:, 0] * slope[0] + p[:, 2] * slope[1]))


def front(z=0.0):
    return F(lambda p: p[:, 2] - z)


def band(y0, y1, slope=(0, 0)):
    mid, h = (y0 + y1) / 2, (y1 - y0) / 2
    return F(lambda p: np.abs(p[:, 1] - mid - p[:, 0] * slope[0] - p[:, 2] * slope[1]) - h)


def strip(normal, off, half):
    """A slab |n.p - off| < half: straps that wrap round a body."""
    n = _n(normal)
    return F(lambda p: np.abs(p @ n - off) - half)


def outline(pts, axis="z"):
    """An endless prism over a 2D outline (z: x, y seen from the front)."""
    o = {"z": (0, 1), "x": (2, 1), "y": (0, 2)}[axis]
    return F(lambda p: _poly2(p[:, o[0]], p[:, o[1]], pts))


def hit(f, start, direction, reach=2.0):
    """Where a ray first touches a field."""
    p = np.array(start, float)
    d = _n(direction)
    t = 0.0
    while t < reach:
        s = float(f(np.array([p + d * t]))[0])
        if s < 0.0005:
            break
        t += max(abs(s) * 0.5, 0.0008)
    return p + d * t


def grad(f, p, h=0.002):
    g = np.empty_like(p)
    for a in range(3):
        e = np.zeros(3)
        e[a] = h
        g[:, a] = (f(p + e) - f(p - e)) / (2 * h)
    return g


# ------------------------------------------------------------------ meshing
def net(f, lo, hi, vox, relax=3):
    """Surface nets over a grid: returns verts, quads (outward)."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.ceil((hi - lo) / vox).astype(int) + 1
    ax = [lo[i] + np.arange(n[i]) * vox for i in range(3)]
    V = np.empty(n, np.float32)
    step = max(1, int(400000 / (n[1] * n[2])))
    for i in range(0, n[0], step):
        g = np.stack(np.meshgrid(ax[0][i:i + step], ax[1], ax[2], indexing="ij"), -1)
        V[i:i + step] = f(g.reshape(-1, 3)).reshape(g.shape[:3])
    V = np.where(np.abs(V) < 1e-7, 1e-7, V)
    s = V < 0
    c = np.zeros(n - 1, np.int8)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                c += s[dx:n[0] - 1 + dx, dy:n[1] - 1 + dy, dz:n[2] - 1 + dz]
    cells = np.argwhere((c > 0) & (c < 8))
    if len(cells) == 0:
        raise ValueError("empty field")
    idx = np.full(n - 1, -1, np.int64)
    idx[tuple(cells.T)] = np.arange(len(cells))
    acc = np.zeros((len(cells), 3))
    cnt = np.zeros(len(cells))
    I, J, K = cells.T
    for a in range(3):
        o = [i for i in range(3) if i != a]
        for u in (0, 1):
            for v in (0, 1):
                off = [0, 0, 0]
                off[o[0]], off[o[1]] = u, v
                e = off[:]
                e[a] = 1
                v0 = V[I + off[0], J + off[1], K + off[2]]
                v1 = V[I + e[0], J + e[1], K + e[2]]
                m = (v0 < 0) != (v1 < 0)
                t = np.where(m, v0 / np.where(m, v0 - v1, 1.0), 0.0)
                q = np.zeros((len(cells), 3))
                q[:, o[0]], q[:, o[1]], q[:, a] = u, v, t
                acc += q * m[:, None]
                cnt += m
    P = lo + (cells + acc / cnt[:, None]) * vox
    quads = []
    for a in range(3):
        b, c_ = (a + 1) % 3, (a + 2) % 3
        sl0 = [slice(1, None)] * 3
        sl1 = [slice(1, None)] * 3
        sl0[a], sl1[a] = slice(0, -1), slice(1, None)
        s0, s1 = s[tuple(sl0)], s[tuple(sl1)]
        e = np.argwhere(s0 != s1)
        if len(e) == 0:
            continue
        inside = s0[tuple(e.T)]
        base = e.copy()
        for d in (b, c_):
            base[:, d] += 1
        ok = np.all(base < n - 1, axis=1)
        base, inside = base[ok], inside[ok]

        def cell(db, dc):
            q = base.copy()
            q[:, b] += db
            q[:, c_] += dc
            return idx[tuple(q.T)]
        q = np.stack((cell(-1, -1), cell(0, -1), cell(0, 0), cell(-1, 0)), 1)
        q[~inside] = q[~inside][:, ::-1]
        quads.append(q[(q >= 0).all(1)])
    Q = np.vstack(quads)
    P = snap(f, P, vox, 2)
    if relax:
        e = np.vstack((Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]))
        for _ in range(relax):
            s_ = np.zeros_like(P)
            w = np.zeros(len(P))
            np.add.at(s_, e[:, 0], P[e[:, 1]])
            np.add.at(w, e[:, 0], 1)
            avg = s_ / np.maximum(w, 1)[:, None]
            g = grad(f, P)
            g /= np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]
            d = (avg - P) * 0.5
            P = P + d - (d * g).sum(1)[:, None] * g
            P = snap(f, P, vox, 1)
    return P, Q


def snap(f, P, vox, times=1):
    for _ in range(times):
        g = grad(f, P)
        gg = np.maximum((g * g).sum(1), 0.05)
        d = f(P)
        stepv = g * (d / gg)[:, None]
        L = np.linalg.norm(stepv, axis=1)
        lim = vox * 0.6
        stepv *= np.minimum(1.0, lim / np.maximum(L, 1e-9))[:, None]
        P = P - stepv
    return P


def bounds(f, lo, hi, step=0.03):
    ax = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate([f(c) for c in np.array_split(g, max(1, len(g) // 400000))])
    near = g[d < step * 1.2]
    if len(near) == 0:
        raise ValueError("nothing found")
    return near.min(0) - step * 1.3, near.max(0) + step * 1.3


def thin(P, Q, tris):
    """Blender's collapse decimation down to about `tris` triangles."""
    T = np.vstack((Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]))
    if len(T) <= tris:
        return P, T
    me = bpy.data.meshes.new("t")
    me.from_pydata([tuple(v) for v in P], [], [tuple(int(i) for i in t) for t in T])
    ob = bpy.data.objects.new("t", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = tris / len(T)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg).to_mesh()
    ev.calc_loop_triangles()
    P2 = np.array([v.co[:] for v in ev.vertices])
    T2 = np.array([t.vertices[:] for t in ev.loop_triangles])
    ob.evaluated_get(dg).to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return P2, T2


def shade(f, P, T, crease=38.0):
    """Normals read from the field, split where faces meet at a crease."""
    g = grad(f, P)
    N = g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    fl = np.linalg.norm(fn, axis=1)
    good = fl > 1e-12
    T, fn = T[good], fn[good] / fl[good][:, None]
    if (fn * N[T].mean(1)).sum() < 0:
        T = T[:, ::-1]
        fn = -fn
    lim = math.cos(math.radians(crease))
    cor = N[T]
    bad = (cor * fn[:, None, :]).sum(2) < lim
    if not bad.any():
        return P, N, T
    # Corners on a crease take the slope just inside their own face.
    mid = P[T].mean(1)
    fi, ci = np.nonzero(bad)
    q = P[T[fi, ci]] * 0.7 + mid[fi] * 0.3
    g2 = grad(f, q)
    g2 /= np.maximum(np.linalg.norm(g2, axis=1), 1e-9)[:, None]
    off = (g2 * fn[fi]).sum(1) < lim
    g2[off] = fn[fi][off]
    P2, N2, T2 = [P], [N], T.copy()
    keymap = {}
    extra_p, extra_n = [], []
    for k in range(len(fi)):
        v = T[fi[k], ci[k]]
        key = (int(v),) + tuple(np.round(g2[k] * 6).astype(int))
        if key not in keymap:
            keymap[key] = len(P) + len(extra_p)
            extra_p.append(P[v])
            extra_n.append(g2[k])
        T2[fi[k], ci[k]] = keymap[key]
    return np.vstack((P, extra_p)), np.vstack((N, extra_n)), T2


# ------------------------------------------------------------------ models
class Model:
    """Pieces that become one mesh. joints: {name: (parent or None, (x, y, z))}."""

    def __init__(self, name, joints=None, origin=(0, 0, 0)):
        self.name = name
        self.origin = np.array(origin, float)
        self.joints = joints or {}
        self.order = list(self.joints)
        self.pieces = []

    def add(self, f, pal, bone=None, vox=0.012, tris=800, tone=None, lo=None, hi=None, face=None, group="body", mirror=False, relax=3, crease=38.0):
        """pal: palette slot. bone: a joint name or fn(points) -> {joint: weights}.
        tone(points) -> brightness (1 = as painted). face: (cx, cy) writes UVs in
        face space so the shader can draw features. mirror also adds the -x twin."""
        if lo is None:
            lo, hi = bounds(f, (-1.6, -0.6, -1.6), (1.6, 3.4, 1.6))
        P, Q = net(f, lo, hi, vox, relax)
        P, T = thin(P, Q, tris)
        P = snap(f, P, vox, 2)
        P, N, T = shade(f, P, T, crease)
        self.raw(P, N, T, pal, bone, tone, face, group)
        if mirror:
            S = np.array([-1.0, 1, 1])
            swap = None
            if isinstance(bone, str):
                swap = _swap(bone)
            elif bone is not None:
                swap = lambda q, b=bone: {_swap(j): w for j, w in b(q * S).items()}
            self.raw(P * S, N * S, T[:, ::-1], pal, swap, (lambda q, t=tone: t(q * S)) if tone else None, face, group)
        return self

    def raw(self, P, N, T, pal, bone=None, tone=None, face=None, group="body"):
        self.pieces.append(dict(P=P, N=N, T=T, pal=pal, bone=bone, tone=tone, face=face, group=group))

    def bake(self, rays=56, reach=0.45, strength=0.9, ground=None):
        rng = np.random.default_rng(4)
        u, v = rng.random(rays), rng.random(rays)
        r, a = np.sqrt(u), v * math.tau
        D = np.stack((r * np.cos(a), r * np.sin(a), np.sqrt(1 - u)), 1)
        trees = {}
        for g in {p["group"] for p in self.pieces}:
            vs, ts = [], []
            for p in self.pieces:
                if p["group"] == g:
                    k = len(vs)
                    vs += [Vector(q) for q in p["P"]]
                    ts += [tuple(int(i) + k for i in t) for t in p["T"]]
            if ground is not None:
                k = len(vs)
                vs += [Vector(q) for q in ((-9, ground, -9), (9, ground, -9), (9, ground, 9), (-9, ground, 9))]
                ts += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
            trees[g] = BVHTree.FromPolygons(vs, ts)
        for p in self.pieces:
            tree = trees[p["group"]]
            ao = np.ones(len(p["P"]))
            for i, (q, n) in enumerate(zip(p["P"], p["N"])):
                t = np.cross(n, (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0))
                t /= np.linalg.norm(t)
                b = np.cross(n, t)
                dirs = D[:, :1] * t + D[:, 1:2] * b + D[:, 2:] * n
                o = Vector(q + n * 0.006)
                occ = 0.0
                for d in dirs:
                    h = tree.ray_cast(o, Vector(d), reach)
                    if h[0] is not None:
                        occ += 1.0 - (h[3] / reach) ** 0.7
                ao[i] = 1.0 - strength * occ / rays
            # One pass of smoothing hides ray noise.
            e = np.vstack((p["T"][:, [0, 1]], p["T"][:, [1, 2]], p["T"][:, [2, 0]]))
            s, w = ao * 2.0, np.full(len(ao), 2.0)
            np.add.at(s, e[:, 0], ao[e[:, 1]])
            np.add.at(w, e[:, 0], 1)
            np.add.at(s, e[:, 1], ao[e[:, 0]])
            np.add.at(w, e[:, 1], 1)
            p["ao"] = np.clip(s / w, 0, 1)
        return self

    def save(self):
        P = np.vstack([p["P"] for p in self.pieces]) - self.origin
        N = np.vstack([p["N"] for p in self.pieces])
        T, C, UV, JO, WE = [], [], [], [], []
        k = 0
        for p in self.pieces:
            n = len(p["P"])
            T.append(p["T"] + k)
            k += n
            tone = p["tone"](p["P"]) if p["tone"] else np.ones(n)
            c = np.zeros((n, 4), np.uint8)
            c[:, 0] = p["pal"] * 16 + 8
            c[:, 1] = np.clip(np.round(p.get("ao", np.ones(n)) * 255), 0, 255)
            c[:, 2] = np.clip(np.round(tone * 127.5), 0, 255)
            c[:, 3] = 255
            C.append(c)
            uv = np.full((n, 2), -9.0)
            if p["face"] is not None:
                uv = np.stack((p["P"][:, 0] - p["face"][0], p["P"][:, 1] - p["face"][1]), 1)
                back = p["N"][:, 2] > -0.05
                uv[back] = (3.0, 3.0)
            UV.append(uv)
            if self.joints:
                j, w = self._weights(p)
                JO.append(j)
                WE.append(w)
        write_glb(os.path.join(OUT, self.name + ".glb"), self.name, P, N, np.vstack(T), np.vstack(C),
                  np.vstack(UV) if any(p["face"] is not None for p in self.pieces) else None,
                  np.vstack(JO) if JO else None, np.vstack(WE) if WE else None, self.joints)
        print("  %s: %d verts, %d tris" % (self.name, len(P), sum(len(t) for t in T)))

    def _weights(self, p):
        n = len(p["P"])
        b = p["bone"] or self.order[0]
        table = {b: np.ones(n)} if isinstance(b, str) else b(p["P"])
        names = list(table)
        W = np.stack([np.broadcast_to(np.asarray(table[j], float), (n,)) for j in names], 1)
        if W.shape[1] < 4:
            W = np.hstack((W, np.zeros((n, 4 - W.shape[1]))))
            names += [names[0]] * (4 - len(names))
        top = np.argsort(-W, 1)[:, :4]
        w = np.take_along_axis(W, top, 1)
        w /= np.maximum(w.sum(1), 1e-9)[:, None]
        ids = np.array([self.order.index(j) for j in names])
        return ids[top].astype(np.uint8), w.astype(np.float32)


def _swap(bone):
    if bone.endswith("_r"):
        return bone[:-2] + "_l"
    if bone.endswith("_l"):
        return bone[:-2] + "_r"
    return bone


def bend(upper, lower, y, soft=0.05):
    """Weights for a limb hanging along -y: upper above the joint, lower below."""
    def fn(p):
        t = np.clip((y - p[:, 1]) / (2 * soft) + 0.5, 0, 1)
        t = t * t * (3 - 2 * t)
        return {upper: 1 - t, lower: t}
    return fn


# ------------------------------------------------------------------ glb
def write_glb(path, name, P, N, T, C, UV, JO, WE, joints):
    buf = bytearray()
    views, accs = [], []

    def put(a, ctype, kind, norm=False, target=None, mm=False):
        while len(buf) % 4:
            buf.append(0)
        off = len(buf)
        raw = a.tobytes()
        buf.extend(raw)
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        if target:
            v["target"] = target
        views.append(v)
        acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if norm:
            acc["normalized"] = True
        if mm:
            acc["min"] = [float(x) for x in a.min(0)]
            acc["max"] = [float(x) for x in a.max(0)]
        accs.append(acc)
        return len(accs) - 1
    att = {"POSITION": put(P.astype(np.float32), 5126, "VEC3", target=34962, mm=True),
           "NORMAL": put(N.astype(np.float32), 5126, "VEC3", target=34962),
           "COLOR_0": put(C.astype(np.uint8), 5121, "VEC4", True, 34962)}
    if UV is not None:
        att["TEXCOORD_0"] = put(UV.astype(np.float32), 5126, "VEC2", target=34962)
    if JO is not None:
        att["JOINTS_0"] = put(JO.astype(np.uint8), 5121, "VEC4", target=34962)
        att["WEIGHTS_0"] = put(WE.astype(np.float32), 5126, "VEC4", target=34962)
    ind = put(T.reshape(-1).astype(np.uint32), 5125, "SCALAR", target=34963)
    doc = {"asset": {"version": "2.0", "generator": "gale-isles sdfkit"}, "scene": 0,
           "meshes": [{"name": name, "primitives": [{"attributes": att, "indices": ind}]}]}
    nodes = [{"name": name, "mesh": 0}]
    roots = [0]
    if joints:
        order = list(joints)
        first = len(nodes)
        ibm = np.zeros((len(order), 16), np.float32)
        for i, j in enumerate(order):
            par, pos = joints[j]
            o = np.array(pos, float) - (np.array(joints[par][1], float) if par else 0.0)
            nodes.append({"name": j, "translation": [float(v) for v in o]})
            m = np.eye(4)
            m[3, :3] = [-v for v in pos]
            ibm[i] = m.reshape(-1)
        for i, j in enumerate(order):
            kids = [first + order.index(q) for q in order if joints[q][0] == j]
            if kids:
                nodes[first + i]["children"] = kids
            if joints[j][0] is None:
                roots.append(first + i)
        doc["skins"] = [{"joints": [first + i for i in range(len(order))], "inverseBindMatrices": put(ibm, 5126, "MAT4")}]
        nodes[0]["skin"] = 0
    doc["nodes"] = nodes
    doc["scenes"] = [{"nodes": roots}]
    doc["accessors"], doc["bufferViews"] = accs, views
    while len(buf) % 4:
        buf.append(0)
    doc["buffers"] = [{"byteLength": len(buf)}]
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(buf)))
        fh.write(struct.pack("<I4s", len(js), b"JSON") + js)
        fh.write(struct.pack("<I4s", len(buf), b"BIN\0") + bytes(buf))
