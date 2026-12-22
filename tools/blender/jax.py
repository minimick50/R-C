"""Builds Jax: a skinned, animated glTF for Godot (assets/models/jax.glb) plus his Gust Glider (assets/models/glider.glb).

Run:  python jax.py <out_dir> [preview_dir]
"""
import sys
import os
import math
import random
import bpy
from mathutils import Vector, Matrix, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
PREV = sys.argv[2] if len(sys.argv) > 2 else ""

reset()
random.seed(7)

# ------------------------------------------------------------ materials (colours here are only for previews;
# Godot replaces each one by name with the character's style colours)
material("skin", (0.2, 0.4, 0.8), 0.5)
material("mouth", (0.3, 0.05, 0.07), 0.6)
material("tongue", (0.86, 0.38, 0.44), 0.5)
material("teeth", (0.97, 0.96, 0.92), 0.3)
material("eye_white", (0.97, 0.97, 0.94), 0.15)
material("iris", (0.45, 0.8, 0.2), 0.15)
material("pupil", (0.03, 0.03, 0.04), 0.1)
material("fin", (0.12, 0.22, 0.6), 0.45)
material("jacket", (0.66, 0.17, 0.12), 0.7)
material("jacket2", (0.5, 0.12, 0.09), 0.75)
material("shirt", (0.16, 0.16, 0.18), 0.85)
material("trim", (0.86, 0.72, 0.52), 0.95)
material("pants", (0.55, 0.15, 0.12), 0.8)
material("leather", (0.42, 0.27, 0.16), 0.55)
material("glove", (0.33, 0.21, 0.13), 0.6)
material("steel", (0.62, 0.64, 0.68), 0.3, 0.8)
material("dark", (0.09, 0.09, 0.11), 0.7)
material("cyan", (0.3, 0.95, 1.0), 0.3, 0.0, 4.0)
material("case", (0.78, 0.47, 0.18), 0.4, 0.4)
material("cloth", (0.88, 0.42, 0.1), 0.7)
material("cloth2", (0.74, 0.3, 0.08), 0.7)
material("brass", (0.8, 0.6, 0.25), 0.35, 0.85)

# ------------------------------------------------------------ skeleton
A = math.radians(45.0)
SH = {1: Vector((0.25, 0.0, 1.52)), -1: Vector((-0.25, 0.0, 1.52))}


def arm_dir(s):
    return Vector((s * math.sin(A), 0.0, -math.cos(A)))


def arm_pts(s):
    S = SH[s]
    u = arm_dir(s)
    E = S + u * 0.29 + Vector((0, -0.01, 0))
    W = E + u * 0.26
    H = W + u * 0.14
    return S, E, W, H


HC = Vector((0.0, -0.01, 1.91))   # head centre
EYE_A, EYE_E = 0.44, 0.42          # eye azimuth / elevation on the head

LEG = {}
for s in (1, -1):
    LEG[s] = (Vector((0.13 * s, 0.0, 0.92)), Vector((0.135 * s, -0.02, 0.52)), Vector((0.135 * s, 0.01, 0.15)), Vector((0.135 * s, -0.2, 0.05)))


def side_name(base, s):
    return base + ("_r" if s > 0 else "_l")


# Head surface ---------------------------------------------------------------

MOUTH_W = 1.06


def mouth_lines(a, opening):
    an = a / MOUTH_W
    q = min(an * an, 1.0)
    eu = 0.0 + 0.22 * an * an
    h = 0.2 * (1.0 - q) ** 0.6 * opening + 0.01
    return an, eu, eu - h, h


def head_dir(a, e):
    return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


def head_base(a, e):
    d = head_dir(a, e)
    rx, rf, rb, rt, rbot = 0.36, 0.335, 0.3, 0.265, 0.215
    x = d.x * rx
    y = d.y * (rf if d.y < 0 else rb)
    z = d.z * (rt if d.z > 0 else rbot)
    low = smoothstep(0.15, -0.55, e)
    front = max(0.0, -d.y)
    y -= 0.035 * low * front
    x *= 1.0 + 0.05 * low
    z -= 0.02 * low * (1 - front)
    top = max(0.0, d.z)
    z -= 0.025 * top ** 3
    return Vector((x, y, z)), d


def ang(a1, e1, a2, e2):
    d1 = head_dir(a1, e1)
    d2 = head_dir(a2, e2)
    return math.acos(max(-1.0, min(1.0, d1.dot(d2))))


def head_point(a, e, opening=1.0):
    """Returns (position, zone, belly) for a point on the head. zone: skin, mouth or tongue."""
    p, d = head_base(a, e)
    n = Vector((p.x / 0.36 ** 2, p.y / 0.32 ** 2, p.z / 0.24 ** 2)).normalized()
    push = 0.0
    zone = "skin"
    an, eu, el, h = mouth_lines(a, opening)
    cf = smoothstep(1.08, 0.92, abs(an))
    front = max(0.0, -d.y)
    if abs(an) < 1.12 and front > 0.2:
        inside = smoothstep(el - 0.006, el + 0.018, e) * smoothstep(eu + 0.006, eu - 0.018, e)
        t = (e - el) / max(h, 1e-4)
        push -= 0.075 * inside * cf * (0.55 + 0.45 * math.sin(math.pi * max(0.0, min(1.0, t))))
        push += 0.012 * math.exp(-((e - (eu + 0.026)) / 0.022) ** 2) * cf
        push += 0.014 * math.exp(-((e - (el - 0.03)) / 0.028) ** 2) * cf
        if inside > 0.5 and cf > 0.4:
            zone = "tongue" if (t < 0.42 and abs(an) < 0.62) else "mouth"
    for s in (1, -1):
        # cheeks bunch up above the grin's corners
        dc = ang(a, e, s * 0.98, 0.1)
        push += 0.028 * math.exp(-(dc / 0.2) ** 2)
        # corner dimples
        dk = ang(a, e, s * MOUTH_W * 1.02, mouth_lines(s * MOUTH_W, opening)[1] - 0.01)
        push -= 0.012 * math.exp(-(dk / 0.05) ** 2)
        # eye mounds
        de = ang(a, e, s * EYE_A, EYE_E)
        push += 0.06 * math.exp(-(de / 0.3) ** 2)
        # brow ridge
        db = ang(a, e, s * EYE_A * 0.95, EYE_E + 0.22)
        push += 0.018 * math.exp(-(db / 0.22) ** 2)
        # nostrils
        dn = ang(a, e, s * 0.085, 0.075)
        push -= 0.01 * math.exp(-(dn / 0.025) ** 2)
    # a flat snout bridge between the eyes
    push += 0.012 * math.exp(-(ang(a, e, 0.0, 0.18) / 0.22) ** 2)
    belly = smoothstep(-0.02, -0.4, e) * smoothstep(0.25, -0.75, d.y)
    belly = max(belly, smoothstep(0.0, -0.12, e - eu) * smoothstep(-0.3, -0.85, d.y) * (1 - smoothstep(0.85, 1.25, abs(an))))
    return HC + p + n * push, zone, belly


def row_elevation(a, j, NV, opening):
    """Rows follow the lip lines around the mouth, so the grin's edges are smooth curves, not grid steps."""
    an, eu, el, h = mouth_lines(a, opening)
    wm = smoothstep(1.45, 1.0, abs(an))
    el = lerp(-0.26, el, wm)
    eu = lerp(-0.22, eu, wm)
    f = NV / 128.0
    knots = [(0, -math.pi / 2), (34 * f, el - 0.13), (46 * f, el), (60 * f, eu), (72 * f, eu + 0.13), (NV, math.pi / 2)]
    for k in range(len(knots) - 1):
        if knots[k][0] <= j <= knots[k + 1][0]:
            t = (j - knots[k][0]) / (knots[k + 1][0] - knots[k][0])
            return lerp(knots[k][1], knots[k + 1][1], t)
    return math.pi / 2


def head_mesh(opening=1.0, NU=128, NV=128):
    verts = []
    params = []
    verts.append(HC + head_base(0.0, -math.pi / 2)[0])
    params.append((0.0, -math.pi / 2))
    for j in range(1, NV):
        for i in range(NU):
            a = -math.pi + 2 * math.pi * (i + 0.5) / NU
            e = row_elevation(a, j, NV, opening)
            verts.append(head_point(a, e, opening)[0])
            params.append((a, e))
    verts.append(HC + head_base(0.0, math.pi / 2)[0])
    params.append((0.0, math.pi / 2))
    top = len(verts) - 1
    faces = []
    for i in range(NU):
        faces.append((0, 1 + (i + 1) % NU, 1 + i))
    for j in range(NV - 2):
        for i in range(NU):
            a = 1 + j * NU + i
            b = 1 + j * NU + (i + 1) % NU
            faces.append((a, b, b + NU, a + NU))
    base = 1 + (NV - 2) * NU
    for i in range(NU):
        faces.append((base + i, base + (i + 1) % NU, top))
    mats = []
    for f in faces:
        ps = [params[k] for k in f]
        # average the azimuth on the circle
        sa = sum(math.sin(q[0]) for q in ps)
        ca = sum(math.cos(q[0]) for q in ps)
        a = math.atan2(sa, ca)
        e = sum(q[1] for q in ps) / len(ps)
        mats.append(head_point(a, e, opening)[1])
    return verts, faces, mats


def surface_frame(a, e):
    p = head_point(a, e)[0]
    pa = head_point(a + 0.01, e)[0]
    pe = head_point(a, e + 0.01)[0]
    ta = (pa - p).normalized()
    te = (pe - p).normalized()
    n = te.cross(ta).normalized()
    if n.dot(p - HC) < 0:
        n = -n
    return p, n, ta, te


# ------------------------------------------------------------ build the head
hv, hf, hm = head_mesh(1.0)
head = make_obj("Jax_head", hv, hf, hm, subdiv=0)
head.shape_key_add(name="Basis")
talk = head.shape_key_add(name="talk")
tv, _, _ = head_mesh(1.85)
for i, v in enumerate(tv):
    talk.data[i].co = v
wide = head.shape_key_add(name="hurt")
wv, _, _ = head_mesh(1.4)
for i, v in enumerate(wv):
    wide.data[i].co = v

parts = []        # (object, weight function key)

# Teeth: a row of rounded teeth hung from the upper lip
tparts = []
NT = 16
for k in range(NT):
    an = (k - (NT - 1) / 2) / ((NT - 1) / 2) * 0.8
    a = an * MOUTH_W
    _, eu, el, h = mouth_lines(a, 1.0)
    p, n, ta, te = surface_frame(a, eu + 0.04)
    edge = 1.0 - 0.35 * abs(an) ** 2
    p = head_point(a, eu - 0.12 * h, 0.0)[0] - n * (0.04 + 0.03 * abs(an) ** 3)
    w_ = 0.036 * edge
    tv_, tf_ = rbox(Vector(), (w_, 0.03, 0.05 * edge), 0.62, 4)
    M = Matrix((ta, n, te)).transposed().to_4x4()
    M.translation = p
    tparts.append((transform(tv_, M), tf_, "teeth"))
teeth = make_obj("teeth", *merge(*tparts), subdiv=0)
parts.append((teeth, "head"))

# Eyes and lids
eye_info = {}
eparts = []
for s in (1, -1):
    p, n, ta, te = surface_frame(s * EYE_A, EYE_E)
    c = p - n * 0.035
    look = (n + Vector((0, -2.2, 0.15))).normalized()
    look = (look + Vector((-s * 0.25, 0, 0))).normalized()
    R_EYE = 0.1
    ev, ef = ellipsoid(c, (R_EYE, R_EYE, R_EYE), 40, 30)
    eparts.append((ev, ef, "eye_white"))
    up0 = Vector((0, 0, 1))
    ex = up0.cross(look).normalized()
    ey = look.cross(ex).normalized()

    def cap(th_max, rr, mat, rings=6, n=32):
        secs = []
        for k in range(1, rings + 1):
            th = th_max * k / rings
            secs.append([c + look * (math.cos(th) * rr) + (ex * math.cos(t) + ey * math.sin(t)) * (math.sin(th) * rr) for t in [2 * math.pi * i / n for i in range(n)]])
        v_, f_ = loft(secs, n, True, False)
        v_[-1] = c + look * rr
        return v_, f_, mat

    eparts.append(cap(0.6, R_EYE * 1.006, "iris"))
    eparts.append(cap(0.3, R_EYE * 1.012, "pupil"))
    # catchlight
    hl = c + look * 0.1 + Vector((s * 0.02, 0, 0.03))
    hv_, hf_ = ellipsoid(hl, (0.012, 0.006, 0.014), 8, 6)
    eparts.append((hv_, hf_, "teeth"))
    eye_info[s] = (c, look)
eyes = make_obj("eyes", *merge(*eparts), subdiv=0)
parts.append((eyes, "head"))

lids = {}
for s in (1, -1):
    c, look = eye_info[s]
    up = Vector((s * -0.22, 0.05, 1.0)).normalized()
    fwd = (look - up * look.dot(up)).normalized()
    side = fwd.cross(up).normalized()
    secs = []
    n = 28
    th_max = math.radians(78)
    steps = 10
    for k in range(steps + 1):
        th = 0.08 + (th_max - 0.08) * k / steps
        rr = 0.118
        secs.append([c + up * (math.cos(th) * rr) + (side * math.cos(t) + fwd * math.sin(t)) * (math.sin(th) * rr * (1.05 if True else 1))
                     for t in [2 * math.pi * i / n for i in range(n)]])
    for k in range(steps, -1, -1):
        th = 0.08 + (th_max - 0.08) * k / steps
        rr = 0.104
        secs.append([c + up * (math.cos(th) * rr) + (side * math.cos(t) + fwd * math.sin(t)) * (math.sin(th) * rr)
                     for t in [2 * math.pi * i / n for i in range(n)]])
    lv, lf = loft(secs, n, True, True)
    lid = make_obj(side_name("lid", s), lv, lf, "skin", subdiv=1)
    lids[s] = (lid, c, fwd)

# Crest: swept-back fins fanning from the brow over the top of the head
CREST = [
    (0.0, 0.78, 0.62, 0.11, 0.0), (0.22, 0.72, 0.58, 0.1, 0.3), (-0.22, 0.72, 0.58, 0.1, -0.3),
    (0.45, 0.55, 0.52, 0.09, 0.6), (-0.45, 0.55, 0.52, 0.09, -0.6), (0.0, 1.12, 0.56, 0.1, 0.0),
    (0.2, 1.06, 0.52, 0.09, 0.25), (-0.2, 1.06, 0.52, 0.09, -0.25), (0.7, 0.3, 0.42, 0.075, 0.85), (-0.7, 0.3, 0.42, 0.075, -0.85),
]
CREST_LONG = [(0.1, 1.3, 0.75, 0.085, 0.12), (-0.1, 1.3, 0.75, 0.085, -0.12)]


def head_radius_along(d):
    d = d.normalized()
    a = math.atan2(d.x, -d.y)
    e = math.asin(max(-1.0, min(1.0, d.z)))
    return (head_point(a, e)[0] - HC).length


def fin_mesh(spec):
    a, e, L, w, spread = spec
    p, n, ta, te = surface_frame(a, e)
    back = Vector((math.sin(spread) * 0.6, 1.0, 0.25)).normalized()
    pts = []
    rad = []
    steps = 12
    for k in range(steps + 1):
        t = k / steps
        x = p + back * (L * t)
        d = (x - HC).normalized()
        lift = -0.03 + 0.05 * math.sin(min(1.0, t * 3.0) * math.pi * 0.5) + 0.2 * t ** 1.6
        pts.append(HC + d * (head_radius_along(d) + lift))
        taper = (1 - t) ** 0.85
        rad.append((w * (0.55 + 0.45 * math.sin(min(1.0, t * 2.2 + 0.2) * math.pi * 0.5)) * taper + 0.003, w * 0.28 * taper + 0.004))
    ups = []
    return tube(pts, rad, 12, up_hint=(p - HC).normalized(), p=2.2)


cparts = [(*fin_mesh(c), "fin") for c in CREST]
# Cheek frills: three short fins behind each jaw corner
for s in (1, -1):
    for k in range(3):
        a = s * (1.5 + k * 0.12)
        e = 0.12 - k * 0.12
        p, n, ta, te = surface_frame(a, e)
        out = (n * 0.6 + Vector((0, 1.0, 0))).normalized()
        pts = [p - n * 0.02 + out * (0.16 - k * 0.03) * t + Vector((0, 0, 0.02 * t)) for t in [i / 6 for i in range(7)]]
        rad = [(0.035 * (1 - t) + 0.003, 0.011 * (1 - t) + 0.002) for t in [i / 6 for i in range(7)]]
        cparts.append((*tube(pts, rad, 10, up_hint=Vector((0, 0, 1)), p=2.2), "fin"))
crest = make_obj("crest", *merge(*cparts), subdiv=1)
crest_long = make_obj("Jax_crest_long", *merge(*[(*fin_mesh(c), "fin") for c in CREST_LONG]), subdiv=1)

# Lashes (an optional style part)
lash_parts = []
for s in (1, -1):
    c, look = eye_info[s]
    for k in range(3):
        base = c + Vector((s * (0.04 + k * 0.03), -0.05, 0.1 - k * 0.012))
        pts = [base + Vector((s * 0.03 * t, -0.01 * t, 0.04 * t)) for t in [i / 4 for i in range(5)]]
        rad = [(0.008 * (1 - t) + 0.002, 0.004 * (1 - t) + 0.001) for t in [i / 4 for i in range(5)]]
        lash_parts.append((*tube(pts, rad, 6), "dark"))
lashes = make_obj("Jax_lashes", *merge(*lash_parts), subdiv=0)

# Neck
nv, nf = tube([Vector((0, 0.0, 1.58)), Vector((0, 0.0, 1.68)), Vector((0, -0.01, 1.8))], [(0.118, 0.11), (0.122, 0.112), (0.14, 0.13)], 20)
neck = make_obj("neck", nv, nf, "skin", subdiv=1)

# ------------------------------------------------------------ torso
TORSO = [(0.93, 0.218, 0.152, 0.152), (1.0, 0.222, 0.156, 0.156), (1.1, 0.226, 0.16, 0.158), (1.22, 0.243, 0.172, 0.164),
         (1.34, 0.262, 0.183, 0.17), (1.44, 0.278, 0.182, 0.172), (1.51, 0.275, 0.172, 0.168), (1.565, 0.25, 0.158, 0.158),
         (1.605, 0.205, 0.138, 0.138), (1.64, 0.15, 0.11, 0.11), (1.665, 0.1, 0.09, 0.09)]


def torso_r(z):
    return catmull([(k[0], (k[1], k[2], k[3])) for k in TORSO], z)


def torso_point(z, th, grow=0.0, p=2.3):
    rx, rf, rb = torso_r(z)
    e = 2.0 / p
    c, s_ = math.cos(th), math.sin(th)
    ry = rf if s_ < 0 else rb
    return Vector((spow(c, e) * (rx + grow), spow(s_, e) * (ry + grow), z))


def front_angle(th):
    d = (th + math.pi / 2) % (2 * math.pi)
    return min(d, 2 * math.pi - d)


def jacket_build():
    n = 56
    zs = [0.93 + (1.665 - 0.93) * k / 38 for k in range(39)]
    secs = []
    zmeta = []
    for z in zs:
        rr = []
        for i in range(n):
            th = 2 * math.pi * i / n
            pt = torso_point(z, th)
            fa = front_angle(th)
            w = lerp(0.1, 0.46, smoothstep(1.05, 1.58, z))
            if fa < w and z > 1.02:
                pt = pt + Vector((pt.x, pt.y, 0)).normalized() * -0.014
            if z < 0.975:
                pt = pt + Vector((pt.x, pt.y, 0)).normalized() * 0.008
            rr.append(pt)
        secs.append(rr)
        zmeta.append(z)
    verts, faces = loft(secs, n, True, True)
    mats = []
    for f in faces:
        fc = sum((verts[i] for i in f), Vector()) / len(f)
        th = math.atan2(fc.y, fc.x)
        fa = front_angle(th)
        z = fc.z
        w = lerp(0.1, 0.46, smoothstep(1.05, 1.58, z))
        if z > 1.645:
            m = "shirt"
        elif fa < w and z > 1.02:
            m = "shirt"
        elif fa < w + 0.12 and z > 1.02:
            m = "trim" if z > 1.42 else "jacket2"
        elif z < 0.985:
            m = "jacket2"
        else:
            m = "jacket"
        mats.append(m)
    return verts, faces, mats


jacket = make_obj("jacket", *jacket_build(), subdiv=1)

# Pelvis (trousers) under the jacket hem
pv, pf = loft([ring(Vector((0, 0, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ry, 40, 2.3)
               for z, rx, ry in [(0.79, 0.2, 0.14), (0.86, 0.212, 0.146), (0.94, 0.214, 0.148), (1.0, 0.212, 0.148)]], 40)
pelvis = make_obj("pelvis", pv, pf, "pants", subdiv=1)


def band_around(zfn, grow, half_h, thick, n=72, k=8, p=4.0, lift=0.0):
    """A closed strap hugging the torso. zfn(th) gives its height at each angle."""
    secs = []
    for i in range(n):
        th = 2 * math.pi * i / n
        z = zfn(th)
        for _ in range(4):
            pt = torso_point(z, th, grow)
            z = zfn(th, pt)
        pt = torso_point(z, th, grow)
        pn = torso_point(z, th + 0.01, grow)
        tangent = (pn - pt).normalized()
        radial = Vector((pt.x, pt.y, 0)).normalized()
        up = tangent.cross(radial).normalized()
        if up.z < 0:
            up = -up
        secs.append(ring(pt + radial * thick * 0.5, radial, up, thick * 0.5, half_h, k, p))
    return loft(secs, k, closed=True)


bv, bf = band_around(lambda th, pt=None: 0.985, 0.006, 0.032, 0.03)
belt = make_obj("belt", bv, bf, "leather", subdiv=1)
bk_v, bk_f = rbox(Vector((0, -0.172, 0.985)), (0.1, 0.03, 0.08), 0.5, 4)
bk2_v, bk2_f = rbox(Vector((0, -0.188, 0.985)), (0.06, 0.012, 0.045), 0.5, 4)
pouch_v, pouch_f = rbox(Vector((-0.19, -0.1, 0.95)), (0.09, 0.07, 0.1), 0.45, 4)
buckle = make_obj("buckle", *merge((bk_v, bk_f, "steel"), (bk2_v, bk2_f, "cyan"), (pouch_v, pouch_f, "leather")), subdiv=0)


def strap_z(th, pt=None):
    if pt is None:
        return 1.3
    return 1.31 - 0.78 * pt.x


sv, sf = band_around(strap_z, 0.008, 0.028, 0.022)
strap = make_obj("strap", sv, sf, "leather", subdiv=1)
# chest device on the strap
dz = 1.31 - 0.78 * 0.04
dp = torso_point(dz, -math.pi / 2 + 0.17, 0.03)
tilt = Matrix.Rotation(math.atan(0.78), 4, "Y")
dv, df = rbox(Vector(), (0.13, 0.045, 0.11), 0.45, 4)
dsv, dsf = rbox(Vector((0, -0.024, 0.0)), (0.09, 0.01, 0.07), 0.5, 4)
M = Matrix.Translation(dp) @ tilt
device = make_obj("device", *merge((transform(dv, M), df, "steel"), (transform(dsv, M), dsf, "cyan")), subdiv=0)

# Fleece collar
cparts2 = []
n = 48
secs = []
for i in range(n):
    th = 2 * math.pi * i / n
    fa = front_angle(th)
    z = 1.63 - 0.05 * smoothstep(0.9, 0.0, fa)
    c = Vector((math.cos(th) * 0.165, math.sin(th) * (0.14 if math.sin(th) < 0 else 0.13), z))
    radial = Vector((math.cos(th), math.sin(th), 0)).normalized()
    secs.append(ring(c, radial, Vector((0, 0, 1)), 0.06, 0.05, 12, 2.0))
cv, cf = loft(secs, 12, closed=True)
for i, v in enumerate(cv):
    nz = noise.noise(v * 38.0)
    cv[i] = v + (v - Vector((0, 0, v.z))).normalized() * nz * 0.008
collar = make_obj("collar", cv, cf, "trim", subdiv=1)

# ------------------------------------------------------------ arms and gloves
arm_objs = {}
glove_objs = {}
PALM = {}
for s in (1, -1):
    S, E, W, H = arm_pts(s)
    u = arm_dir(s)
    pts = [Vector((0.14 * s, 0.0, 1.56)), S + Vector((0, 0, 0.03)), S + u * 0.1, S + u * 0.2, E, E + u * 0.12, W - u * 0.03]
    rad = [(0.1, 0.1), (0.112, 0.108), (0.1, 0.096), (0.09, 0.088), (0.08, 0.079), (0.077, 0.074), (0.07, 0.068)]
    av, af = tube(pts, rad, 24, up_hint=Vector((0, -1, 0)))
    sleeve = make_obj(side_name("sleeve", s), av, af, "jacket", subdiv=1)
    # fleece cuff
    cpts = [W - u * 0.05, W - u * 0.025, W]
    cv_, cf_ = tube(cpts, [(0.086, 0.084), (0.092, 0.09), (0.086, 0.084)], 20)
    for i, v in enumerate(cv_):
        cv_[i] = v + (v - W).normalized() * noise.noise(v * 40.0) * 0.006
    cuff = make_obj(side_name("cuff", s), cv_, cf_, "trim", subdiv=1)
    arm_objs[s] = (sleeve, cuff)
    # Glove: a flared leather cuff, a chunky palm, four curled fingers and a thumb
    f = Vector((0, -1, 0))
    pn = Vector((u.z, 0, -u.x)) * s
    gp = []
    gv, gf = tube([W - u * 0.035, W + u * 0.01, W + u * 0.05], [(0.085, 0.08), (0.094, 0.088), (0.085, 0.078)], 20, up_hint=f)
    gp.append((gv, gf, "glove"))
    pal_c = W + u * 0.1 + pn * 0.01
    M = Matrix((pn, u, f)).transposed()
    pv_, pf_ = ellipsoid(Vector(), (0.05, 0.085, 0.075), 20, 14)
    gp.append(([pal_c + M @ v for v in pv_], pf_, "glove"))
    for k, off in enumerate((-0.048, -0.016, 0.016, 0.046)):
        L = 1.0 - abs(off) * 2.2
        base = W + u * 0.15 + f * off + pn * 0.01
        fpts = [base, base + u * 0.05 * L, base + u * 0.085 * L + pn * 0.035, base + u * 0.085 * L + pn * 0.08, base + u * 0.06 * L + pn * 0.1]
        gp.append((*tube(fpts, [(0.026, 0.026), (0.025, 0.025), (0.024, 0.024), (0.023, 0.023), (0.021, 0.021)], 12, up_hint=pn), "glove"))
    tb = W + u * 0.07 + f * 0.055 + pn * 0.01
    tpts = [tb, tb + u * 0.035 + f * 0.03 + pn * 0.02, tb + u * 0.07 + f * 0.028 + pn * 0.055, tb + u * 0.075 + f * 0.012 + pn * 0.08]
    gp.append((*tube(tpts, [(0.03, 0.03), (0.029, 0.028), (0.026, 0.025), (0.022, 0.021)], 12, up_hint=pn), "glove"))
    # knuckle plate
    kv, kf = rbox(Vector(), (0.11, 0.05, 0.02), 0.6, 4)
    Mk = Matrix((f, u, pn)).transposed().to_4x4()
    Mk.translation = W + u * 0.13 - pn * 0.04
    gp.append((transform(kv, Mk), kf, "leather"))
    glove_objs[s] = make_obj(side_name("glove", s), *merge(*gp), subdiv=1)
    PALM[s] = W + u * 0.1 + pn * 0.035

# Gauntlet on the left forearm
S, E, W, H = arm_pts(-1)
u = arm_dir(-1)
gv, gf = tube([E + u * 0.06, E + u * 0.1, W - u * 0.07, W - u * 0.04], [(0.083, 0.081), (0.089, 0.087), (0.084, 0.082), (0.08, 0.078)], 20)
gauntlet_parts = [(gv, gf, "steel")]
outv = Vector((0, -1, 0))
gpv, gpf = rbox(Vector(), (0.06, 0.015, 0.1), 0.5, 4)
Mg = Matrix((u.cross(outv).normalized(), outv, u)).transposed().to_4x4()
Mg.translation = (E + W) * 0.5 + outv * 0.088
gauntlet_parts.append((transform(gpv, Mg), gpf, "cyan"))
gauntlet = make_obj("Jax_gauntlet", *merge(*gauntlet_parts), subdiv=0)

# ------------------------------------------------------------ legs and boots
leg_objs = {}
for s in (1, -1):
    Hp, K, Ak, T = LEG[s]
    pts = [Vector((0.11 * s, 0.0, 1.0)), Hp, Hp.lerp(K, 0.5), K, K.lerp(Ak, 0.45), Vector((0.135 * s, 0.01, 0.3)), Vector((0.135 * s, 0.01, 0.25))]
    rad = [(0.128, 0.13), (0.132, 0.132), (0.118, 0.118), (0.1, 0.104), (0.095, 0.097), (0.098, 0.1), (0.094, 0.096)]
    lv, lf = tube(pts, rad, 24, up_hint=Vector((1, 0, 0)), cap0=False)
    trousers = make_obj(side_name("trousers", s), lv, lf, "pants", subdiv=1)
    kp_v, kp_f = ellipsoid(K + Vector((0, -0.085, 0.01)), (0.072, 0.04, 0.085), 16, 12)
    pk_v, pk_f = rbox(Hp.lerp(K, 0.45) + Vector((0.115 * s, 0.0, 0)), (0.04, 0.11, 0.13), 0.45, 4)
    extras = make_obj(side_name("kneepad", s), *merge((kp_v, kp_f, "leather"), (pk_v, pk_f, "pants")), subdiv=0)
    # Boot shaft
    bc = Vector((0.135 * s, 0.015, 0.0))
    shv, shf = tube([bc + Vector((0, 0, 0.1)), bc + Vector((0, 0, 0.22)), bc + Vector((0, 0, 0.33)), bc + Vector((0, 0, 0.36))],
                    [(0.104, 0.11), (0.106, 0.112), (0.114, 0.118), (0.112, 0.116)], 24, up_hint=Vector((1, 0, 0)))
    trv, trf = tube([bc + Vector((0, 0, 0.31)), bc + Vector((0, 0, 0.35)), bc + Vector((0, 0, 0.385))], [(0.118, 0.122), (0.126, 0.13), (0.118, 0.122)], 24, up_hint=Vector((1, 0, 0)))
    # Foot: a chunky rounded boot with a flat sole
    prof = [(0.11, 0.085, 0.13), (0.07, 0.102, 0.18), (0.0, 0.112, 0.19), (-0.08, 0.124, 0.165), (-0.16, 0.13, 0.145), (-0.22, 0.124, 0.12), (-0.26, 0.1, 0.085), (-0.285, 0.06, 0.055)]
    secs = []
    nn = 28
    for y, w, hgt in prof:
        rr = []
        for i in range(nn):
            t = 2 * math.pi * i / nn
            cx, sz = math.cos(t), math.sin(t)
            zz = hgt * 0.5 + hgt * 0.5 * (spow(sz, 0.9) if sz > 0 else spow(sz, 0.35))
            rr.append(Vector((bc.x + spow(cx, 0.8) * w, bc.y + y, 0.04 + zz)))
        secs.append(rr)
    fv, ff = loft(secs, nn)
    # sole, glowing sole ring and steel toe cap
    ssecs = []
    for y, w, hgt in prof:
        ssecs.append([Vector((bc.x + spow(math.cos(t), 0.6) * (w + 0.014), bc.y + y * 1.04, 0.0 + 0.026 + spow(math.sin(t), 0.4) * 0.026)) for t in [2 * math.pi * i / nn for i in range(nn)]])
    sv_, sf_ = loft(ssecs, nn)
    gsecs = []
    for y, w, hgt in prof[1:-1]:
        gsecs.append(Vector((bc.x, bc.y + y * 1.02, 0.058)))
    ringpts = []
    for i in range(48):
        t = 2 * math.pi * i / 48
        cx, sy = math.cos(t), math.sin(t)
        yy = lerp(-0.27, 0.09, (sy + 1) * 0.5)
        w = catmull([(p_[0], p_[1]) for p_ in reversed(prof)], yy)
        ringpts.append(Vector((bc.x + spow(cx, 0.7) * (w + 0.009), bc.y + yy * 1.01, 0.058)))
    gsec = []
    for i, pt in enumerate(ringpts):
        nx = ringpts[(i + 1) % 48] - ringpts[i - 1]
        radial = Vector((nx.y, -nx.x, 0)).normalized()
        if radial.dot(pt - bc - Vector((0, -0.08, pt.z))) < 0:
            radial = -radial
        gsec.append(ring(pt, radial, Vector((0, 0, 1)), 0.012, 0.012, 8))
    gv_, gf_ = loft(gsec, 8, closed=True)
    tcv, tcf = ellipsoid(Vector((bc.x, bc.y - 0.2, 0.085)), (0.138, 0.1, 0.09), 24, 16)
    bpv, bpf = rbox(Vector((bc.x + 0.115 * s, bc.y + 0.0, 0.2)), (0.03, 0.08, 0.06), 0.4, 4)
    boot = make_obj(side_name("boot", s), *merge((shv, shf, "leather"), (trv, trf, "trim"), (fv, ff, "leather"), (sv_, sf_, "dark"),
                                                 (tcv, tcf, "steel"), (bpv, bpf, "steel")), subdiv=1)
    glow = make_obj(side_name("sole_glow", s), gv_, gf_, "cyan", subdiv=0)
    leg_objs[s] = (trousers, extras, boot, glow)

# ------------------------------------------------------------ backpack and its straps
PACK_C = Vector((0, 0.285, 1.31))
pk = []
v_, f_ = rbox(PACK_C, (0.42, 0.21, 0.46), 0.32, 7)
pk.append((v_, f_, "case"))
for dz_ in (-0.17, 0.17):
    v_, f_ = rbox(PACK_C + Vector((0, 0, dz_)), (0.44, 0.225, 0.05), 0.3, 5)
    pk.append((v_, f_, "steel"))
for sx in (-1, 1):
    v_, f_ = rbox(PACK_C + Vector((0.13 * sx, 0.107, 0)), (0.035, 0.012, 0.28), 0.5, 4)
    pk.append((v_, f_, "cyan"))
    v_, f_ = rbox(PACK_C + Vector((0.225 * sx, 0.0, 0.02)), (0.05, 0.13, 0.13), 0.45, 4)
    pk.append((v_, f_, "dark"))
v_, f_ = rbox(PACK_C + Vector((0, 0.108, 0.05)), (0.15, 0.012, 0.07), 0.5, 4)
pk.append((v_, f_, "dark"))
v_, f_ = rbox(PACK_C + Vector((0, 0.02, 0.25)), (0.26, 0.12, 0.05), 0.6, 4)
pk.append((v_, f_, "steel"))
for sx in (-1, 1):
    pts = [Vector((0.13 * sx, 0.19, 1.5)), Vector((0.135 * sx, 0.1, 1.62)), Vector((0.14 * sx, 0.0, 1.66)), Vector((0.15 * sx, -0.1, 1.62))]
    rr = []
    for z, th in [(1.56, None), (1.48, None), (1.38, None)]:
        th = -math.pi / 2 + sx * 0.62
        pts.append(torso_point(z, th, 0.02))
    pk.append((*tube(pts, [(0.03, 0.012)] * len(pts), 8, up_hint=Vector((0, 0, 1)) if False else Vector((1, 0, 0)), p=4.0), "leather"))
pack = make_obj("Jax_pack", *merge(*pk), subdiv=1)

# ------------------------------------------------------------ armature
bones = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"),
         ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"), ("neck", (0, 0, 1.58), (0, 0, 1.7), "chest"),
         ("head", (0, 0, 1.7), (0, 0, 2.12), "neck"), ("crest", (0, 0.02, 2.14), (0, 0.24, 2.18), "head"),
         ("crest_tip", (0, 0.24, 2.18), (0, 0.44, 2.1), "crest"), ("pack", (0, 0.285, 1.12), (0, 0.285, 1.5), "chest")]
for s in (1, -1):
    c, look = eye_info[s]
    bones.append((side_name("lid", s), tuple(c), tuple(c + Vector((0, -0.1, 0))), "head"))
for s in (1, -1):
    S, E, W, H = arm_pts(s)
    bones += [(side_name("upper_arm", s), tuple(S), tuple(E), "chest"), (side_name("forearm", s), tuple(E), tuple(W), side_name("upper_arm", s)),
              (side_name("hand", s), tuple(W), tuple(H), side_name("forearm", s))]
    Hp, K, Ak, T = LEG[s]
    bones += [(side_name("thigh", s), tuple(Hp), tuple(K), "hips"), (side_name("shin", s), tuple(K), tuple(Ak), side_name("thigh", s)),
              (side_name("foot", s), tuple(Ak), tuple(T), side_name("shin", s))]
ao = make_armature("JaxRig", bones)
B = {b[0]: (Vector(b[1]), Vector(b[2])) for b in bones}


def segs(*names):
    return [(n, B[n][0], B[n][1]) for n in names]


def w_torso(p):
    return chain_weights(p, segs("hips", "spine", "chest"), 4.0)


def w_neck(p):
    return chain_weights(p, segs("chest", "neck", "head"), 4.0)


def w_head(p):
    return {"head": 1.0}


def w_pack(p):
    return {"pack": 1.0}


def w_crest(p):
    w = chain_weights(p, segs("crest", "crest_tip"), 4.0)
    rel = (p - HC)
    if rel.y < 0.05 or (rel.length < 0.33):
        return {"head": 1.0}
    k = smoothstep(0.05, 0.22, rel.y)
    out = {b: x * k for b, x in normalise(w).items()}
    out["head"] = 1 - k
    return out


def normalise(w):
    t = sum(w.values())
    return {k: v / t for k, v in w.items()} if t > 0 else w


def w_arm(s):
    def f(p):
        w = normalise(chain_weights(p, segs("chest", side_name("upper_arm", s), side_name("forearm", s), side_name("hand", s)), 6.0))
        return w
    return f


def w_leg(s):
    def f(p):
        segs_ = segs(side_name("thigh", s), side_name("shin", s), side_name("foot", s))
        segs_.append(("hips", Vector((0, 0, 0.95)), Vector((0.07 * s, 0, 1.02))))
        return normalise(chain_weights(p, segs_, 6.0))
    return f


def w_pelvis(p):
    return normalise(chain_weights(p, [("hips", Vector((-0.06, 0, 0.98)), Vector((0.06, 0, 0.98)))] + segs("thigh_r", "thigh_l"), 4.0))


def w_boot(s):
    def f(p):
        if p.z > 0.2:
            return {side_name("shin", s): 1.0}
        if p.z > 0.14:
            k = smoothstep(0.14, 0.2, p.z)
            return {side_name("shin", s): k, side_name("foot", s): 1 - k}
        return {side_name("foot", s): 1.0}
    return f


skin(head, ao, w_head)
for ob in (teeth, eyes, crest_long, lashes):
    skin(ob, ao, w_head)
skin(crest, ao, w_crest)
skin(crest_long, ao, w_crest) if False else None
for s in (1, -1):
    skin(lids[s][0], ao, lambda p, s=s: {side_name("lid", s): 1.0})
skin(neck, ao, w_neck)
for ob in (jacket, belt, buckle, strap, device):
    skin(ob, ao, w_torso)
skin(collar, ao, lambda p: normalise(chain_weights(p, segs("chest", "neck"), 4.0)))
skin(pelvis, ao, w_pelvis)
for s in (1, -1):
    sleeve, cuff = arm_objs[s]
    skin(sleeve, ao, w_arm(s))
    skin(cuff, ao, w_arm(s))
    skin(glove_objs[s], ao, lambda p, s=s: {side_name("hand", s): 1.0})
    trousers, extras, boot, glow = leg_objs[s]
    skin(trousers, ao, w_leg(s))
    skin(extras, ao, w_leg(s))
    skin(boot, ao, w_boot(s))
    skin(glow, ao, lambda p, s=s: {side_name("foot", s): 1.0})
skin(gauntlet, ao, lambda p: {"forearm_l": 1.0})
skin(pack, ao, lambda p: {"pack": 1.0} if p.y > 0.16 else normalise(chain_weights(p, segs("chest", "spine"), 4.0)))

# ------------------------------------------------------------ AO bake into vertex colours
all_mesh = [o for o in bpy.data.objects if o.type == "MESH"]
for o in (crest_long, lashes):
    o.hide_render = True
bake_ao([o for o in all_mesh if o not in (crest_long, lashes)], samples=48, distance=0.3)
for o in (crest_long, lashes):
    o.hide_render = False
bake_ao([crest_long, lashes], samples=16, distance=0.2)


def skin_colors(pos, a):
    rel = pos - HC
    # belly factor from the head function (approximate by angles)
    r = Vector((rel.x / 0.36, rel.y / 0.32, rel.z / 0.25))
    e = math.asin(max(-1.0, min(1.0, r.normalized().z)))
    aa = math.atan2(r.x, -r.y)
    belly = 0.0
    if pos.z > 1.6:
        belly = head_point(aa, e)[2]
    else:
        belly = smoothstep(1.72, 1.62, pos.z) * smoothstep(0.02, -0.06, rel.y) * 0.7
    sp = noise.noise(pos * 22.0) + 0.4 * noise.noise(pos * 51.0)
    speck = smoothstep(0.35, 0.6, sp) * (1 - belly) * smoothstep(0.0, 0.12, rel.y + 0.25 * (rel.z > 0.1))
    return (a, belly, speck)


def plain(pos, a):
    return (a, 0.0, 0.0)


for o in all_mesh:
    write_colors(o, skin_colors if o in (head, neck) else plain)

# ------------------------------------------------------------ join into export meshes
body_objs = [teeth, eyes, crest, neck, jacket, belt, buckle, strap, device, collar, pelvis, lids[1][0], lids[-1][0]]
for s in (1, -1):
    body_objs += list(arm_objs[s]) + [glove_objs[s]] + list(leg_objs[s])
body = join(body_objs, "Jax_body")
for o in (head, body, pack, gauntlet, crest_long, lashes):
    o.parent = ao
    o.matrix_parent_inverse = Matrix.Identity(4)

# ------------------------------------------------------------ animation
P = Poser(ao)
Rz = lambda deg: godot_euler(0, 0, deg)  # noqa: E731


def hang(s, x=0.0, y=0.0, z=0.0):
    """Upper-arm rotation written as if the arm hung straight down at rest (like the old pivots)."""
    return godot_euler(x, y, z) @ Rz(-45.0 * s)


def hang_child(s, x=0.0, y=0.0, z=0.0):
    return Rz(45.0 * s) @ godot_euler(x, y, z) @ Rz(-45.0 * s)


class Pose(dict):
    pass


def base_pose():
    return {
        "upper_arm_r": hang(1, 2, 0, 9), "upper_arm_l": hang(-1, 2, 0, -9),
        "forearm_r": hang_child(1, -16, 0, 0), "forearm_l": hang_child(-1, -16, 0, 0),
        "hand_r": hang_child(1, -5, 0, 4), "hand_l": hang_child(-1, -5, 0, -4),
        "thigh_r": (-4, 0, 2), "thigh_l": (-4, 0, -2), "shin_r": (8, 0, 0), "shin_l": (8, 0, 0), "foot_r": (-4, 0, 0), "foot_l": (-4, 0, 0),
    }


def to_key(pose):
    out = {}
    for k, v in pose.items():
        out[k] = v
    return out


# Poser.key accepts tuples (Godot euler) or Blender matrices; extend it for matrices
_orig_key = Poser.key


def _key(self, frame, pose, move=None):
    for pb in self.ao.pose.bones:
        e = pose.get(pb.name, (0, 0, 0))
        R = self.rest[pb.name]
        Mx = e if isinstance(e, Matrix) else godot_euler(*e)
        pb.rotation_quaternion = (R.inverted() @ Mx @ R).to_quaternion()
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        off = (move or {}).get(pb.name, (0, 0, 0))
        pb.location = R.inverted() @ godot_vec(*off)
        pb.keyframe_insert("location", frame=frame)


Poser.key = _key


def P_(**kw):
    p = base_pose()
    for k, v in kw.items():
        p[k] = v
    return p


def arms(p, rx, rz, lx, lz, fr=-16, fl=-16, ry=0, ly=0):
    p["upper_arm_r"] = hang(1, rx, ry, rz)
    p["upper_arm_l"] = hang(-1, lx, ly, lz)
    p["forearm_r"] = hang_child(1, fr, 0, 0)
    p["forearm_l"] = hang_child(-1, fl, 0, 0)
    return p


def legs(p, tr, sr, fr_, tl, sl, fl_, zr=2, zl=-2):
    p["thigh_r"] = (tr, 0, zr)
    p["shin_r"] = (sr, 0, 0)
    p["foot_r"] = (fr_, 0, 0)
    p["thigh_l"] = (tl, 0, zl)
    p["shin_l"] = (sl, 0, 0)
    p["foot_l"] = (fl_, 0, 0)
    return p


def mirror(p):
    """Swaps left and right (and flips sideways rotations)."""
    out = {}
    flipM = Matrix(((-1, 0, 0), (0, 1, 0), (0, 0, 1)))
    for k, v in p.items():
        k2 = k.replace("_r", "_X").replace("_l", "_r").replace("_X", "_l") if (k.endswith("_r") or k.endswith("_l")) else k
        if isinstance(v, Matrix):
            out[k2] = flipM @ v @ flipM
        else:
            out[k2] = (v[0], -v[1], -v[2])
    return out


# idle: 2 s breathing loop
P.new_action("idle")
for f, br in [(1, 0.0), (31, 1.0), (61, 0.0)]:
    p = base_pose()
    p["chest"] = (-1.5 + 2.5 * br, 0, 0)
    p["spine"] = (0.5 * br, 0, 0)
    p["neck"] = (1.0 - 2 * br, 0, 0)
    p["head"] = (1.0 - 2.5 * br, 3 * br, 1.5 * br)
    arms(p, 2 - 2 * br, 9 + 2 * br, 2 - 2 * br, -9 - 2 * br)
    P.key(f, p, {"hips": (0, -0.015 - 0.008 * br, 0)})
P.finish()

# walk: one cycle over 30 frames (played by stride phase)
P.new_action("walk")
W1 = legs(P_(), -28, 6, -14, 22, 20, 14)
W1 = arms(W1, 18, 10, -20, -10, -18, -26)
W1["hips"] = (0, -6, 3)
W1["spine"] = (3, 4, 0)
W1["chest"] = (0, 4, -2)
W1["head"] = (-2, -3, 0)
W2 = legs(P_(), -12, 18, 4, 6, 48, 20)
W2 = arms(W2, 6, 10, -6, -10, -18, -20)
W2["hips"] = (0, -3, -2)
W2["spine"] = (3, 2, 0)
W2["chest"] = (0, 1, 0)
W2["head"] = (-2, -1, 0)
P.key(1, W1, {"hips": (0, -0.04, 0)})
P.key(8, W2, {"hips": (0, -0.005, 0)})
P.key(16, mirror(W1), {"hips": (0, -0.04, 0)})
P.key(23, mirror(W2), {"hips": (0, -0.005, 0)})
P.key(31, W1, {"hips": (0, -0.04, 0)})
P.finish()

# run: one cycle over 24 frames
P.new_action("run")
R = []
base = dict(spine=(12, 0, 0), chest=(6, 0, 0), neck=(-6, 0, 0), head=(-8, 0, 0))
r1 = legs(P_(), -48, 18, -16, 32, 62, 26)
r1 = arms(r1, 40, 14, -55, -14, -85, -95)
r2 = legs(P_(), -26, 38, 2, 10, 98, 30)
r2 = arms(r2, 22, 14, -38, -14, -88, -95)
r3 = legs(P_(), 12, 16, 22, -46, 102, 12)
r3 = arms(r3, -10, 14, 0, -14, -90, -88)
r4 = legs(P_(), 36, 52, 32, -62, 52, -12)
r4 = arms(r4, -38, 14, 30, -14, -95, -85)
for p_, tw in ((r1, -9), (r2, -5), (r3, 2), (r4, 7)):
    for k, v in base.items():
        p_[k] = v
    p_["hips"] = (0, tw, 0)
    p_["chest"] = (6, -tw * 1.6, 0)
bob = [-0.06, -0.085, -0.02, 0.025]
fr = [1, 4, 7, 10]
for i in range(4):
    P.key(fr[i], [r1, r2, r3, r4][i], {"hips": (0, bob[i], 0)})
for i in range(4):
    P.key(fr[i] + 12, mirror([r1, r2, r3, r4][i]), {"hips": (0, bob[i], 0)})
P.key(25, r1, {"hips": (0, bob[0], 0)})
P.finish()

# jump (rising): launch and tuck
P.new_action("jump", loop=False)
j1 = legs(P_(), -14, 20, 10, 6, 24, 16)
j1 = arms(j1, -60, 28, -60, -28, -30, -30)
j1["spine"] = (-4, 0, 0)
j1["head"] = (-8, 0, 0)
j2 = legs(P_(), -62, 92, 20, -24, 50, 24)
j2 = arms(j2, -40, 40, -40, -40, -40, -40)
j2["spine"] = (6, 0, 0)
j2["head"] = (-4, 0, 0)
P.key(1, j1, {"hips": (0, -0.02, 0)})
P.key(7, j2, {"hips": (0, 0.0, 0)})
P.key(13, j2, {"hips": (0, 0.0, 0)})
P.finish()

# fall: arms out, legs paddling
P.new_action("fall")
f1 = legs(P_(), -34, 44, 10, 8, 36, 18)
f1 = arms(f1, -30, 58, -22, -52, -30, -24)
f1["head"] = (6, 0, 0)
f2 = legs(P_(), -4, 30, 18, -30, 44, 10)
f2 = arms(f2, -22, 52, -30, -58, -24, -30)
f2["head"] = (8, 0, 0)
P.key(1, f1, {"hips": (0, 0, 0)})
P.key(13, f2, {"hips": (0, 0, 0)})
P.key(25, f1, {"hips": (0, 0, 0)})
P.finish()

# glide: arms out to the glider's wrist spars, body tipped forward, legs trailing
P.new_action("glide")
for f, sw in [(1, -1), (19, 1), (37, -1)]:
    g = legs(P_(), 24 + 4 * sw, 34, 34, 30 - 4 * sw, 40, 36, 6, -6)
    g = arms(g, -6, 84 + 3 * sw, -6, -84 + 3 * sw, -14, -14)
    g["hand_r"] = hang_child(1, 0, 0, -10)
    g["hand_l"] = hang_child(-1, 0, 0, 10)
    g["spine"] = (24, 0, 2 * sw)
    g["chest"] = (8, 0, 1.5 * sw)
    g["neck"] = (-14, 0, 0)
    g["head"] = (-20, 4 * sw, 0)
    P.key(f, g, {"hips": (0, 0.03 * sw, 0)})
P.finish()

# land: a squat that springs back up
P.new_action("land", loop=False)
l1 = legs(P_(), -52, 96, -42, -48, 90, -40, 6, -6)
l1 = arms(l1, -22, 30, -22, -30, -40, -40)
l1["spine"] = (26, 0, 0)
l1["chest"] = (6, 0, 0)
l1["head"] = (-20, 0, 0)
P.key(1, l1, {"hips": (0, -0.2, 0)})
P.key(4, l1, {"hips": (0, -0.22, 0)})
P.key(11, base_pose(), {"hips": (0, -0.015, 0)})
P.finish()

# melee: three swings of the wrench
P.new_action("swing0", loop=False)
s1 = arms(P_(), -150, 22, 10, -30, -50, -30)
s1["chest"] = (-6, 26, 0)
s1["spine"] = (-4, 8, 0)
s1["head"] = (-4, -20, 0)
s2 = arms(P_(), 16, 8, -30, -20, -8, -40)
s2["chest"] = (16, -22, 0)
s2["spine"] = (12, -8, 0)
s2["head"] = (-10, 18, 0)
s3 = arms(P_(), -30, 14, -10, -16, -50, -30)
s3["chest"] = (4, -6, 0)
P.key(1, s1, {"hips": (0, -0.02, 0)})
P.key(3, s1, {"hips": (0, -0.02, 0)})
P.key(6, s2, {"hips": (0, -0.06, 0)})
P.key(11, s3, {"hips": (0, -0.03, 0)})
P.finish()

P.new_action("swing1", loop=False)
a1 = arms(P_(), -80, 74, -10, -24, -24, -40)
a1["chest"] = (2, -40, 0)
a1["spine"] = (2, -14, 0)
a1["head"] = (0, 30, 0)
a2 = arms(P_(), -86, -36, -24, -50, -14, -60)
a2["chest"] = (6, 44, 0)
a2["spine"] = (4, 16, 0)
a2["head"] = (0, -24, 0)
a3 = arms(P_(), -40, 10, -10, -16, -40, -30)
a3["chest"] = (4, 10, 0)
P.key(1, a1, {"hips": (0, -0.03, 0)})
P.key(3, a1, {"hips": (0, -0.03, 0)})
P.key(6, a2, {"hips": (0, -0.05, 0)})
P.key(11, a3, {"hips": (0, -0.025, 0)})
P.finish()

P.new_action("swing2", loop=False)
c1 = arms(P_(), -168, 10, -168, -10, -30, -30)
c1["spine"] = (-14, 0, 0)
c1["chest"] = (-8, 0, 0)
c1["head"] = (-10, 0, 0)
c1 = legs(c1, -10, 14, -4, -10, 14, -4)
c2 = arms(P_(), 14, 6, 14, -6, -10, -10)
c2["spine"] = (34, 0, 0)
c2["chest"] = (14, 0, 0)
c2["head"] = (-24, 0, 0)
c2 = legs(c2, -46, 80, -34, -46, 80, -34, 8, -8)
c3 = arms(P_(), -30, 14, -30, -14, -40, -40)
c3["spine"] = (10, 0, 0)
P.key(1, c1, {"hips": (0, 0.04, 0)})
P.key(4, c1, {"hips": (0, 0.05, 0)})
P.key(7, c2, {"hips": (0, -0.17, 0)})
P.key(13, c3, {"hips": (0, -0.04, 0)})
P.finish()

# hurt: a knocked-back flinch
P.new_action("hurt", loop=False)
h1 = arms(P_(), -24, 40, -24, -40, -50, -50)
h1["spine"] = (-16, 0, 0)
h1["chest"] = (-12, 0, 4)
h1["head"] = (-22, 8, 0)
P.key(1, h1, {"hips": (0, -0.05, 0)})
P.key(4, h1, {"hips": (0, -0.06, 0)})
P.key(10, base_pose(), {"hips": (0, -0.015, 0)})
P.finish()

# talk: chatty hand gestures and nods
P.new_action("talk")
t1 = arms(P_(), -40, 18, 0, -12, -70, -20)
t1["hand_r"] = hang_child(1, 0, -30, 20)
t1["head"] = (4, -6, 0)
t1["chest"] = (0, -4, 0)
t2 = arms(P_(), -58, 26, -14, -16, -60, -30)
t2["hand_r"] = hang_child(1, -10, 20, 10)
t2["head"] = (-5, 8, 3)
t2["chest"] = (0, 5, 0)
t3 = arms(P_(), -32, 14, -4, -10, -76, -22)
t3["hand_r"] = hang_child(1, 10, 0, 20)
t3["head"] = (5, 0, -2)
P.key(1, t1, {"hips": (0, -0.015, 0)})
P.key(20, t2, {"hips": (0, -0.015, 0)})
P.key(40, t3, {"hips": (0, -0.015, 0)})
P.key(61, t1, {"hips": (0, -0.015, 0)})
P.finish()

# aim: right arm straight out along the gun, left hand bracing
P.new_action("aim", loop=False)
am = arms(P_(), -90, 0, -78, 28, 0, -46)
am["hand_l"] = hang_child(-1, 0, 0, 10)
am["chest"] = (0, -4, 0)
P.key(1, am, {"hips": (0, -0.015, 0)})
P.key(2, am, {"hips": (0, -0.015, 0)})
P.finish()

# wave: a happy hello for cutscenes and celebrations
P.new_action("cheer")
for f, k in [(1, 0), (11, 1), (21, 0)]:
    w = arms(P_(), -160, 20 + 10 * k, -150, -24 - 10 * k, -20, -20)
    w["spine"] = (-6, 0, 0)
    w["head"] = (-14, 0, 0)
    P.key(f, w, {"hips": (0, 0.0 + 0.05 * k, 0)})
P.finish()

# ------------------------------------------------------------ the Gust Glider, fitted to the glide pose
# It hangs off the torso node in Godot (spine bone, origin at the waist), so it is built in the spine's
# rest frame: the wrists are read from the glide pose and carried back into that frame.
ao.animation_data.action = bpy.data.actions["glide"]
bpy.context.scene.frame_set(10)
bpy.context.view_layer.update()
spine_pose = ao.pose.bones["spine"].matrix
spine_rest = ao.data.bones["spine"].matrix_local
to_rest = spine_rest @ spine_pose.inverted()
TORSO_O = Vector((0, 0, 0.95))
GW = {}
for s in (1, -1):
    hb = ao.pose.bones[side_name("hand", s)]
    GW[s] = to_rest @ hb.head - TORSO_O
HUB = Vector((0, 0.42, 1.52)) - TORSO_O
gl = []
v_, f_ = rbox(HUB, (0.34, 0.16, 0.12), 0.5, 5)
gl.append((v_, f_, "brass"))
v_, f_ = rbox(HUB + Vector((0, 0.081, 0.02)), (0.22, 0.01, 0.04), 0.5, 4)
gl.append((v_, f_, "cyan"))
for s in (1, -1):
    W = GW[s] + Vector((0, 0.03, 0.0))
    root = HUB + Vector((0.14 * s, 0, 0.02))
    elbow = root.lerp(W, 0.45) + Vector((0, 0.05, 0.12))
    gl.append((*tube([root, elbow, W], [(0.035, 0.035), (0.03, 0.03), (0.026, 0.026)], 12), "brass"))
    v_, f_ = ellipsoid(elbow, (0.042, 0.042, 0.042), 12, 8)
    gl.append((v_, f_, "brass"))
    v_, f_ = ellipsoid(W, (0.05, 0.05, 0.05), 12, 8)
    gl.append((v_, f_, "brass"))
    angs = [-18.0, 8.0, 34.0, 60.0, 86.0]
    lens = [1.0, 1.16, 1.06, 0.92, 0.72]
    tips = []
    for k, (ad, L) in enumerate(zip(angs, lens)):
        a = math.radians(ad)
        d = Vector((math.cos(a) * s, math.sin(a), -0.14 - 0.1 * k / 4)).normalized()
        tip = W + d * L
        mid = W + d * (L * 0.5) + Vector((0, 0, 0.04))
        tips.append(tip)
        gl.append((*tube([W, mid, tip], [(0.02, 0.02), (0.016, 0.016), (0.006, 0.006)], 8), "brass"))
    # membrane panels between ribs, with a scalloped trailing edge and a little billow
    def panel(pa, pb, origin, mat, nu=8, nv=6, scallop=0.2, billow=0.05):
        verts = []
        faces = []
        for i in range(nu + 1):
            u = i / nu
            for j in range(nv + 1):
                v = j / nv
                um = 1.0 - scallop * math.sin(math.pi * v)
                edge = pa.lerp(pb, v)
                pt = origin.lerp(edge, u * um)
                pt += Vector((0, 0, -billow * math.sin(math.pi * v) * math.sin(math.pi * min(1.0, u * um))))
                verts.append(pt)
        for i in range(nu):
            for j in range(nv):
                a_ = i * (nv + 1) + j
                faces.append((a_, a_ + 1, a_ + nv + 2, a_ + nv + 1))
        return verts, faces, mat
    for k in range(len(tips) - 1):
        gl.append(panel(tips[k], tips[k + 1], W, "cloth" if k % 2 == 0 else "cloth2"))
    # inner panel: from the last rib back to the hub
    gl.append(panel(tips[-1], root + Vector((0, 0.05, -0.25)), W, "cloth2", scallop=0.12))
    gl.append(panel(root + Vector((0, 0.05, -0.25)), root, W, "cloth", scallop=0.0, billow=0.0, nv=3))
glider_obj = make_obj("Glider", *merge(*gl), subdiv=0)
for poly in glider_obj.data.polygons:
    poly.use_smooth = True

ao.animation_data.action = None
for pb in ao.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)

# ------------------------------------------------------------ write the attachment points for Godot


def to_godot(v):
    return (round(v.x, 4), round(v.z, 4), round(-v.y, 4))


with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "jax_points.txt"), "w") as fh:
    fh.write("palm_r %s %s %s\n" % to_godot(PALM[1]))
    fh.write("palm_l %s %s %s\n" % to_godot(PALM[-1]))

# ------------------------------------------------------------ previews
if PREV:
    os.makedirs(PREV, exist_ok=True)
    glider_obj.hide_render = True
    crest_long.hide_render = True
    lashes.hide_render = True
    preview(os.path.join(PREV, "jax_front.png"), yaw=-20, dist=4.6)
    preview(os.path.join(PREV, "jax_face.png"), target=Vector((0, 0, 1.9)), dist=1.9, yaw=-25, height=0.0, res=(640, 560))
    preview(os.path.join(PREV, "jax_back.png"), yaw=150, dist=4.6)
    ao.animation_data.action = bpy.data.actions["run"]
    bpy.context.scene.frame_set(4)
    preview(os.path.join(PREV, "jax_run.png"), yaw=-70, dist=4.6)
    ao.animation_data.action = bpy.data.actions["aim"]
    bpy.context.scene.frame_set(1)
    preview(os.path.join(PREV, "jax_aim.png"), yaw=-50, dist=4.6)
    ao.animation_data.action = None
    for pb in ao.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)

glider_obj.hide_render = False
export(os.path.join(OUT, "jax.glb"), [ao, head, body, pack, gauntlet, crest_long, lashes])
export(os.path.join(OUT, "glider.glb"), [glider_obj])
print("JAX DONE", sum(len(o.data.vertices) for o in (head, body, pack, gauntlet)))
