"""Sculpting with blended solids: describe a shape as a field (negative inside), blend fields like clay, then skin the result.

Every field takes an (N, 3) numpy array of points in Blender space (Z up, characters face -Y) and returns N distances.
Needs numpy and scikit-image beside bpy.
"""
import math

import bpy
import numpy as np
from skimage import measure

from common import bake_modifiers


def V(*a):
    return np.array(a, dtype=np.float64)


def mirror(P):
    """Folds the left side onto the right, so one shape makes a pair."""
    Q = P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    return Q


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def ell(P, c, r):
    q = P - V(*c)
    r = V(*r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -r.min())


def ball(P, c, r):
    return np.linalg.norm(P - V(*c), axis=1) - r


def cap(P, a, b, ra, rb=None):
    """A capsule that can taper."""
    rb = ra if rb is None else rb
    a, b = V(*a), V(*b)
    ab = b - a
    h = np.clip((P - a) @ ab / (ab @ ab), 0.0, 1.0)
    return np.linalg.norm(P - a - h[:, None] * ab, axis=1) - (ra + (rb - ra) * h)


def chain(P, pts, radii, k=0.02):
    d = None
    for i in range(len(pts) - 1):
        e = cap(P, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = e if d is None else smin(d, e, k)
    return d


def box(P, c, half, r=0.02, axes=None):
    """A rounded box. axes: three unit vectors for a turned one."""
    q = P - V(*c)
    if axes is not None:
        q = q @ np.array(axes, dtype=np.float64).T
    h = V(*half) - r
    e = np.abs(q) - h
    return np.linalg.norm(np.maximum(e, 0.0), axis=1) + np.minimum(e.max(axis=1), 0.0) - r


def disc(P, c, axis, radius, half, r=0.01):
    """A rounded cylinder along an axis."""
    ax = V(*axis) / np.linalg.norm(V(*axis))
    q = P - V(*c)
    t = q @ ax
    rad = np.linalg.norm(q - t[:, None] * ax, axis=1)
    e = np.stack([rad - radius + r, np.abs(t) - half + r], axis=1)
    return np.linalg.norm(np.maximum(e, 0.0), axis=1) + np.minimum(e.max(axis=1), 0.0) - r


def hoop(P, c, axis, radius, thick, tall=None):
    """A torus; tall squashes its section along the axis."""
    ax = V(*axis) / np.linalg.norm(V(*axis))
    q = P - V(*c)
    t = q @ ax
    rad = np.linalg.norm(q - t[:, None] * ax, axis=1)
    tall = thick if tall is None else tall
    k0 = np.sqrt(((rad - radius) / thick) ** 2 + (t / tall) ** 2)
    return (k0 - 1.0) * min(thick, tall)


def blade(P, pts, widths, thick, up):
    """A flat fin or strap along a path. widths and thick are half sizes per point; up is the way its width runs."""
    best = np.full(len(P), 1e9)
    along = np.zeros(len(P))
    n = len(pts) - 1
    for i in range(n):
        a, b = V(*pts[i]), V(*pts[i + 1])
        ab = b - a
        L = np.linalg.norm(ab)
        t = ab / L
        u = V(*(up[i] if isinstance(up, list) else up))
        u = u - t * (u @ t)
        u /= np.linalg.norm(u)
        nrm = np.cross(t, u)
        h = np.clip((P - a) @ ab / (L * L), 0.0, 1.0)
        o = P - a - h[:, None] * ab
        w = widths[i] + (widths[i + 1] - widths[i]) * h
        th = thick[i] + (thick[i + 1] - thick[i]) * h
        ou, on, ot = o @ u, o @ nrm, o @ t
        k0 = np.sqrt((ou / w) ** 2 + (on / th) ** 2 + (ot / th) ** 2)
        k1 = np.sqrt((ou / w ** 2) ** 2 + (on / th ** 2) ** 2 + (ot / th ** 2) ** 2)
        d = np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -th)
        near = d < best
        best = np.where(near, d, best)
        along = np.where(near, (i + h) / n, along)
    return best, along


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def join_all(ds, k):
    out = ds[0]
    for d in ds[1:]:
        out = smin(out, d, k)
    return out


_grid = np.random.default_rng(5).random((32, 32, 32))


def noise(P, scale):
    """Smooth noise, -1 to 1."""
    q = P * scale + 100.0
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = np.zeros(len(P))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out += w * _grid[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out * 2 - 1


def surface(field, lo, hi, cell):
    """Vertices and triangles of a field's surface inside a box."""
    lo, hi = V(*lo), V(*hi)
    n = np.maximum(((hi - lo) / cell).astype(int) + 1, 4)
    ax = [lo[i] + np.arange(n[i]) * cell for i in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), axis=-1).reshape(-1, 3)
    vals = np.concatenate([field(g[i:i + 400000]) for i in range(0, len(g), 400000)]).reshape(n)
    v, f, _, _ = measure.marching_cubes(vals, 0.0, spacing=(cell,) * 3)
    return v + lo, f[:, ::-1]


def settle(field, v, rounds=3, most=0.004):
    """Pulls vertices back onto the exact surface after thinning the mesh."""
    e = 1e-4
    for _ in range(rounds):
        d = field(v)
        g = np.stack([field(v + V(*(e if i == k else 0 for i in range(3)))) - field(v - V(*(e if i == k else 0 for i in range(3)))) for k in range(3)], axis=1)
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        v = v - g * np.clip(d, -most, most)[:, None]
    return v


_jobs = {}
_ready = {}


def _one(name):
    return surface(*_jobs[name])


def ahead(jobs):
    """Skins several shapes at once, one per processor core, for solid() to pick up by name. jobs: {name: (field, lo, hi, cell)}."""
    import multiprocessing
    _jobs.update(jobs)
    with multiprocessing.get_context("fork").Pool() as pool:
        for name, r in zip(jobs, pool.map(_one, list(jobs), chunksize=1)):
            _ready[name] = r


def solid(name, field, lo, hi, cell, tris, mat, settle_it=True):
    """A finished object: skinned, thinned to about `tris` triangles and pulled back onto the true shape."""
    v, f = _ready.pop(name) if name in _ready else surface(field, lo, hi, cell)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], f.tolist())
    me.update()
    me.materials.append(bpy.data.materials[mat])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if len(f) > tris:
        m = ob.modifiers.new("thin", "DECIMATE")
        m.ratio = tris / len(f)
        bake_modifiers(ob)
    if settle_it:
        co = settle(field, points(ob))
        ob.data.vertices.foreach_set("co", co.astype(np.float32).ravel())
        ob.data.update()
    ob.data.validate()
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    outward(ob)
    return ob


def outward(ob):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def points(ob):
    co = np.zeros(len(ob.data.vertices) * 3, dtype=np.float32)
    ob.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(np.float64)


def set_uv(ob, uv, uv2=None):
    """Per-vertex numbers for the shaders, stored in the two UV sets the game reads."""
    me = ob.data
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    idx = np.zeros(len(me.loops), dtype=np.int32)
    me.loops.foreach_get("vertex_index", idx)
    a = me.uv_layers.new(name="rest_xy")
    a.data.foreach_set("uv", np.asarray(uv, dtype=np.float32)[idx].ravel())
    b = me.uv_layers.new(name="rest_z")
    b.data.foreach_set("uv", np.asarray(np.zeros_like(uv) if uv2 is None else uv2, dtype=np.float32)[idx].ravel())


def rest_uv(ob):
    """Rest position as UVs: how shaders/surf.gdshader maps its textures."""
    p = points(ob)
    set_uv(ob, p[:, [0, 2]], np.stack([-p[:, 1], np.zeros(len(p))], axis=1))


def read_ao(ob):
    c = ob.data.color_attributes.get("ao")
    n = len(ob.data.vertices)
    if not c:
        return np.ones(n)
    a = np.zeros(n * 4, dtype=np.float32)
    c.data.foreach_get("color", a)
    return a.reshape(-1, 4)[:, 0].astype(np.float64)


def colour(ob, r, g, b, a=1.0):
    """Writes the final vertex colours."""
    me = ob.data
    n = len(me.vertices)
    old = me.color_attributes.get("ao")
    if old:
        me.color_attributes.remove(old)
    col = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    out = np.ones((n, 4), dtype=np.float32)
    out[:, 0], out[:, 1], out[:, 2], out[:, 3] = r, g, b, a
    col.data.foreach_set("color", out.ravel())
    me.color_attributes.active_color = col
    me.color_attributes.render_color_index = me.color_attributes.active_color_index
