"""Builds the shared human body (assets/models/person.glb): one skeleton (the same as Jax's, so his clips fit), a head with
several face shapes, hair, beards, hats and outfits as separate skinned meshes that the game switches on and off by style.

Run:  python person.py <out_dir> [preview_dir]
"""
import sys, os, math
import bpy
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT = sys.argv[1]
PREV = sys.argv[2] if len(sys.argv) > 2 else ""
reset()
for n, c, r, m in [("skin_face", (0.82, 0.6, 0.46), 0.5, 0), ("hair_main", (0.2, 0.13, 0.08), 0.6, 0), ("cloth_top", (0.3, 0.5, 0.7), 0.85, 0),
                   ("cloth_top2", (0.2, 0.3, 0.45), 0.85, 0), ("cloth_shirt", (0.75, 0.72, 0.65), 0.9, 0), ("canvas_pants", (0.25, 0.25, 0.3), 0.9, 0),
                   ("leather_boots", (0.25, 0.18, 0.13), 0.55, 0), ("leather_belt", (0.3, 0.2, 0.12), 0.6, 0), ("skin_hand", (0.82, 0.6, 0.46), 0.5, 0),
                   ("enamel_white", (0.95, 0.95, 0.92), 0.15, 0), ("enamel_iris", (0.35, 0.25, 0.15), 0.1, 0), ("enamel_pupil", (0.02, 0.02, 0.03), 0.08, 0),
                   ("enamel_mouth", (0.32, 0.1, 0.09), 0.5, 0), ("brass_buckle", (0.8, 0.6, 0.25), 0.3, 0.9), ("cloth_hat", (0.4, 0.35, 0.22), 0.9, 0),
                   ("paint_plate", (0.95, 0.72, 0.15), 0.42, 0.2), ("metal_trim", (0.35, 0.37, 0.4), 0.4, 0.8), ("rubber_suit", (0.16, 0.17, 0.2), 0.8, 0),
                   ("glow_visor", (1.0, 0.5, 0.15), 0.2, 0), ("lens_goggle", (0.9, 0.5, 0.15), 0.1, 0.1), ("rubber_sole", (0.08, 0.08, 0.09), 0.8, 0)]:
    material(n, c, r, m, 3.0 if n.startswith("glow") else 0.0)

F = Vector((0, -1, 0))
SH = {s: Vector((0.25 * s, 0.0, 1.52)) for s in (1, -1)}
HC = Vector((0.0, -0.015, 1.86))
sn = lambda b, s: b + ("_r" if s > 0 else "_l")  # noqa: E731


def arm_dir(s):
    return Vector((s * math.sin(math.radians(45)), 0.0, -math.cos(math.radians(45))))


def arm_pts(s):
    u = arm_dir(s)
    E = SH[s] + u * 0.29 + Vector((0, -0.01, 0))
    W = E + u * 0.26
    return SH[s], E, W, W + u * 0.14


LEG = {s: (Vector((0.13 * s, 0.0, 0.92)), Vector((0.135 * s, -0.02, 0.52)), Vector((0.135 * s, 0.01, 0.15)), Vector((0.135 * s, -0.2, 0.05))) for s in (1, -1)}

# ------------------------------------------------------------ head
EYE_A, EYE_E = 0.42, 0.07


def hdir(a, e):
    return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


def ang(a, e, a2, e2):
    return math.acos(max(-1, min(1, hdir(a, e).dot(hdir(a2, e2)))))


def face(a, e, wide=0.0, long=0.0):
    d = hdir(a, e)
    low = smoothstep(0.0, -1.0, e)
    p = Vector((d.x * 0.168, d.y * (0.178 if d.y < 0 else 0.185), d.z * (0.2 if d.z > 0 else 0.2)))
    front = max(0.0, -d.y)
    p.x *= 1 - (0.24 - 0.26 * wide) * low
    p.y += 0.035 * low * (1 - front) - 0.012 * low * front
    p.z -= long * 0.035 * low
    p.z *= 1 + 0.05 * long
    push = 0.0
    for s in (1, -1):
        push += 0.012 * math.exp(-(ang(a, e, s * 0.62, -0.28) / 0.28) ** 2) * (1 + 0.6 * wide)       # cheeks
        push -= 0.013 * math.exp(-(ang(a, e, s * EYE_A, EYE_E) / 0.22) ** 2)                      # sockets
        push += 0.011 * math.exp(-(ang(a, e, s * EYE_A, EYE_E + 0.3) / 0.2) ** 2)                 # brows
    push += (0.010 + 0.014 * wide) * math.exp(-(ang(a, e, 0, -0.95) / 0.3) ** 2)                      # chin
    n = Vector((d.x, d.y, d.z)).normalized()
    return HC + p + n * push, n


def grid(af, ef, nu, nv, pf, wrap=False):
    V_, F_ = [], []
    for j in range(nv + 1):
        for i in range(nu + (0 if wrap else 1)):
            V_.append(pf(i / nu, j / nv))
    w = nu if wrap else nu + 1
    for j in range(nv):
        for i in range(nu):
            a = j * w + i
            b = j * w + (i + 1) % w if wrap else a + 1
            F_.append((a, b, b + w, a + w))
    return V_, F_


def head_verts(wide=0.0, long=0.0):
    NU, NV = 48, 36
    V_ = [face(0, -math.pi / 2, wide, long)[0]]
    for j in range(1, NV):
        for i in range(NU):
            V_.append(face(-math.pi + 2 * math.pi * i / NU, -math.pi / 2 + math.pi * j / NV, wide, long)[0])
    V_.append(face(0, math.pi / 2, wide, long)[0])
    return V_


_, hf = ellipsoid(Vector(), (1, 1, 1), 48, 36)


def nose(k=1.0):
    parts = []
    c, n = face(0.0, -0.14)
    parts.append((*ellipsoid(c + n * 0.014 * k + Vector((0, 0, -0.012)), (0.026 * k, 0.026 * k, 0.021 * k), 14, 10), "skin_face"))
    t = [face(0.0, 0.14)[0], face(0.0, 0.0)[0] + F * 0.006 * k, c + n * 0.016 * k]
    parts.append((*tube(t, [(0.009, 0.006), (0.012 * k, 0.010), (0.017 * k, 0.016)], 10, up_hint=Vector((1, 0, 0))), "skin_face"))
    for s in (1, -1):
        parts.append((*ellipsoid(c + n * 0.004 + Vector((0.021 * s * k, 0, -0.014)), (0.013 * k, 0.014, 0.011 * k), 10, 8), "skin_face"))
    return parts


hp = [(head_verts(), hf, "skin_face")] + nose()
for s in (1, -1):
    e, n = face(s * 1.62, -0.02)
    hp.append((*ellipsoid(e + Vector((0.012 * s, 0.012, 0)), (0.014, 0.03, 0.044), 14, 10), "skin_face"))
    hp.append((*ellipsoid(e + Vector((0.022 * s, 0.002, 0.0)), (0.008, 0.016, 0.026), 10, 8), "skin_face"))
hv, hfaces, hm = merge(*hp)
head = make_obj("P_head", hv, hfaces, hm)


def key(ob, name, fn):
    if ob.data.shape_keys is None:
        ob.shape_key_add(name="Basis")
    k = ob.shape_key_add(name=name)
    for i, v in enumerate(ob.data.vertices):
        k.data[i].co = fn(v.co.copy())


def reshape(wide, long):
    def f(p):
        r = p - HC
        d = Vector((r.x / 0.168, r.y / 0.18, r.z / 0.2)).normalized()
        a, e = math.atan2(d.x, -d.y), math.asin(max(-1, min(1, d.z)))
        return p + face(a, e, wide, long)[0] - face(a, e)[0]
    return f


def nose_grow(k):
    c = face(0.0, -0.1)[0] + F * 0.01

    def f(p):
        w = smoothstep(0.05, 0.02, (p - c).length)
        return p + (p - c + F * 0.012) * w * k
    return f


key(head, "wide", reshape(1.0, 0.0))
key(head, "long", reshape(0.0, 1.0))
key(head, "nose", nose_grow(0.7))

eye = {}
ep = []
for s in (1, -1):
    c, n = face(s * EYE_A, EYE_E)
    c = c - n * 0.012
    look = (F + Vector((s * 0.12, 0, 0.0))).normalized()
    R = 0.043
    ep.append((*ellipsoid(c, (R, R, R * 1.12), 24, 18), "enamel_white"))
    ex = Vector((0, 0, 1)).cross(look).normalized()
    ey = look.cross(ex)

    def cap(th, rr, mat, c=c, look=look, ex=ex, ey=ey):
        secs = [[c + look * math.cos(th * k / 4) * rr + (ex * math.cos(t) + ey * math.sin(t) * 1.1) * math.sin(th * k / 4) * rr
                 for t in [2 * math.pi * i / 20 for i in range(20)]] for k in range(1, 5)]
        v_, f_ = loft(secs, 20, True, False)
        v_[-1] = c + look * rr
        return v_, f_, mat
    ep.append(cap(0.62, R * 1.02, "enamel_iris"))
    ep.append(cap(0.32, R * 1.035, "enamel_pupil"))
    h = c + look * R * 1.03 + Vector((0.008 * s, 0, 0.012))
    ep.append((*ellipsoid(h, (0.004, 0.003, 0.005), 6, 4), "enamel_white"))
    eye[s] = c
eyes = make_obj("P_eyes", *merge(*ep))

lids = {}
for s in (1, -1):
    c = eye[s]
    up = Vector((s * -0.12, 0.05, 1)).normalized()
    fw = (F - up * F.dot(up)).normalized()
    sd = fw.cross(up).normalized()
    secs = []
    for rr, order in ((0.0485, range(8)), (0.044, range(7, -1, -1))):
        for k in order:
            th = 0.08 + (math.radians(72) - 0.08) * k / 7
            secs.append([c + up * math.cos(th) * rr * 1.1 + (sd * math.cos(t) + fw * math.sin(t)) * math.sin(th) * rr for t in [2 * math.pi * i / 20 for i in range(20)]])
    lids[s] = make_obj(sn("lid", s), *loft(secs, 20), "skin_face")

brow = []
for s in (1, -1):
    pts = [face(s * a, EYE_E + 0.31 + 0.05 * math.sin((a - 0.12) / 0.55 * math.pi))[0] + F * 0.006 for a in (0.14, 0.28, 0.42, 0.56, 0.68)]
    brow.append((*tube(pts, [(0.011, 0.007), (0.013, 0.009), (0.013, 0.009), (0.01, 0.007), (0.004, 0.004)], 8, up_hint=F), "hair_main"))
brows = make_obj("P_brows", *merge(*brow))

mc, mn = face(0.0, -0.46)


def mouth(h, smile=0.35):
    pts, rad = [], []
    for k in range(13):
        a = (k - 6) / 6 * 0.33
        e = -0.47 + smile * a * a * 1.6
        pts.append(face(a, e)[0] + F * 0.0012)
        q = 1 - (abs(k - 6) / 6.3) ** 2
        rad.append((h * math.sqrt(max(q, 0.02)) + 0.0015, 0.006))
    return tube(pts, rad, 10, up_hint=F)


mv, mf = mouth(0.0022)
mouth_ob = make_obj("P_mouth", mv, mf, "enamel_mouth")
mouth_ob.shape_key_add(name="Basis")
k = mouth_ob.shape_key_add(name="talk")
for i, v in enumerate(mouth(0.02)[0]):
    k.data[i].co = v

# ------------------------------------------------------------ hair and beards


def hairline(a):
    aa = abs(a)
    return lerp(0.72, 0.62, smoothstep(0, 0.6, aa)) if aa < 0.75 else lerp(0.62, -0.05, smoothstep(0.75, 1.25, aa)) if aa < 1.35 else lerp(-0.05, -0.62, smoothstep(1.7, 2.3, aa))


def hair(name, thick, tuft=0.0, freq=8.0, drop=0.0, extra=None, line=hairline):
    NU, NV = 56, 18

    def pf(outer):
        def f(u, v):
            a = -math.pi + 2 * math.pi * u
            e0 = line(a)
            e = lerp(e0, math.pi / 2 - 0.001, v)
            p, n = face(a, e)
            if not outer:
                return p - n * 0.004
            w = min(1.0, 0.35 + v * 4.0)
            q = p + n * (thick * w + tuft * w * noise.noise(p * freq + Vector((3, 1, 2))))
            if drop > 0 and abs(a) > 1.2:
                k = smoothstep(1.2, 2.0, abs(a)) * (1 - v) ** 1.5
                q += Vector((n.x * 0.02 * k, 0.03 * k, -drop * k))
            return q
        return f
    v1, f1 = grid(None, None, NU, NV, pf(True), True)
    v2, f2 = grid(None, None, NU, 1, lambda u, v: pf(False)(u, 0) if v == 0 else pf(True)(u, 0), True)
    parts = [(v1, f1, "hair_main"), (v2, f2, "hair_main")] + (extra or [])
    return make_obj(name, *merge(*parts), subdiv=0)


quiff = []
for k in range(9):
    a = -0.62 + k * 0.155
    b, n = face(a, 0.66 - 0.05 * abs(a))
    h_ = 0.75 + 0.35 * math.sin(k * 2.3) + 0.35 * (1 - abs(a))
    side_ = Vector((0.05, 0, 0))
    pts = [b - n * 0.012 + Vector((0, 0.03, 0.0)), b + n * 0.012 * h_ + F * 0.008, b + n * 0.03 * h_ + side_ * 0.5 + Vector((0, 0.02, 0.012)), b + n * 0.026 * h_ + side_ * 1.1 + Vector((0, 0.075, 0.02))]
    quiff.append((*tube(pts, [(0.022, 0.014), (0.034, 0.022), (0.03, 0.018), (0.004, 0.003)], 10, up_hint=n, p=2.4), "hair_main"))
hair_short = hair("H_short", 0.018, 0.010, 14.0, extra=quiff)
back, bn = face(math.pi, 0.45)
hair_bun = hair("H_bun", 0.016, 0.005, 10.0, extra=[(*ellipsoid(back + Vector((0, 0.045, 0.05)), (0.062, 0.058, 0.056), 18, 12, deform=lambda q: q + (q - back) * 0.07 * noise.noise(q * 30)), "hair_main"),
                                                  (*tube([face(-0.5, 0.75)[0], face(-0.9, 0.5)[0] + Vector((-0.012, -0.01, 0)), face(-1.1, 0.1)[0] + Vector((-0.012, -0.012, -0.01))], [(0.018, 0.01), (0.016, 0.01), (0.004, 0.004)], 8), "hair_main")])
hair_long = hair("H_long", 0.022, 0.008, 9.0, drop=0.2, extra=quiff)
hair_curly = hair("H_curly", 0.05, 0.034, 17.0)


def beard_grid():
    """Raised from the head's own mesh so that it always sits on the skin."""
    NU, NV = 48, 36
    V_, w_ = [], []

    def weight(a, e):
        aa = abs(a)
        top = lerp(-0.72, 0.0, smoothstep(0.42, 1.25, aa))
        k = smoothstep(top + 0.02, top - 0.14, e) * smoothstep(1.62, 1.35, aa) * smoothstep(-1.5, -1.2, e)
        return k
    ring0 = face(0, -math.pi / 2)[0]
    V_.append(ring0)
    w_.append(0)
    for j in range(1, NV):
        for i in range(NU):
            a, e = -math.pi + 2 * math.pi * i / NU, -math.pi / 2 + math.pi * j / NV
            p, n = face(a, e)
            k = weight(a, e)
            V_.append(p + n * (0.034 * k + 0.007 * noise.noise(p * 24) * k - 0.004) + Vector((0, -0.012, -0.014)) * k * math.exp(-(a / 0.6) ** 2))
            w_.append(k)
    V_.append(face(0, math.pi / 2)[0])
    w_.append(0)
    F_ = [f for f in hf if any(w_[q] > 0.02 for q in f)]
    used = sorted({q for f in F_ for q in f})
    m = {q: i for i, q in enumerate(used)}
    return [V_[q] for q in used], [tuple(m[q] for q in f) for f in F_]


bv, bf = beard_grid()
mus = []
for s in (1, -1):
    pts = [face(s * a, -0.31 - 0.10 * (a / 0.4) ** 2)[0] + F * 0.008 for a in (0.0, 0.12, 0.26, 0.40)]
    mus.append((*tube(pts, [(0.013, 0.009), (0.014, 0.01), (0.011, 0.008), (0.003, 0.003)], 8, up_hint=F), "hair_main"))
beard = make_obj("H_beard", *merge((bv, bf, "hair_main"), *mus))
tash = make_obj("H_tash", *merge(*mus))

# ------------------------------------------------------------ hats
cv, cf = grid(None, None, 40, 12, lambda u, v: (lambda pn: pn[0] + pn[1] * 0.046)(face(-math.pi + 2 * math.pi * u, lerp(0.42, math.pi / 2 - 0.001, v))), True)
peak_v, peak_f = grid(None, None, 18, 6, lambda u, v: (lambda a, b: b + F * 0.105 * v * math.cos(a * 0.9) + Vector((0, 0, -0.03 * v * v)))(lerp(-0.95, 0.95, u), face(lerp(-0.95, 0.95, u), 0.45)[0] + F * 0.036))
hat_cap = make_obj("T_cap", *merge((cv, cf, "cloth_hat"), (peak_v, peak_f, "cloth_hat"), ([p + Vector((0, 0, -0.008)) for p in peak_v], peak_f, "cloth_hat"),
                                     (*ellipsoid(HC + Vector((0, 0, 0.236)), (0.013, 0.013, 0.008), 10, 6), "brass_buckle")))
secs = []
for r, z in [(0.17, 0.085), (0.30, 0.095), (0.31, 0.10), (0.30, 0.105), (0.19, 0.11), (0.178, 0.12), (0.16, 0.235), (0.13, 0.262), (0.05, 0.25)]:
    secs.append([HC + Vector((math.cos(t) * r * 0.98, math.sin(t) * r * 1.02 + 0.01, z + (0.035 * abs(math.cos(t)) ** 3 if 0.2 < r else 0) - (0.022 if z > 0.24 and abs(math.cos(t)) < 0.5 else 0)))
                 for t in [2 * math.pi * i / 40 for i in range(40)]])
band = [ring(HC + Vector((math.cos(t) * 0.18, math.sin(t) * 0.188 + 0.01, 0.133)), Vector((math.cos(t), math.sin(t), 0)), Vector((0, 0, 1)), 0.006, 0.014, 6, 4) for t in [2 * math.pi * i / 40 for i in range(40)]]
hat_ranger = make_obj("T_ranger", *merge((*loft(secs, 40), "cloth_hat"), (*loft(band, 6, closed=True), "leather_belt")))
gg = [ring(face(a, 0.52)[0] + face(a, 0.52)[1] * 0.024, face(a, 0.52)[1], Vector((0, 0, 1)), 0.005, 0.016, 6, 4) for a in [2 * math.pi * i / 40 for i in range(40)]]
gp = [(*loft(gg, 6, closed=True), "leather_belt")]
for s in (1, -1):
    c, n = face(s * 0.3, 0.56)
    c = c + n * 0.028
    gp.append((*tube([c - n * 0.01, c + n * 0.022], [(0.044, 0.044), (0.04, 0.04)], 18, up_hint=Vector((0, 0, 1))), "brass_buckle"))
    gp.append((*ellipsoid(c + n * 0.02, (0.034, 0.012, 0.034), 14, 8), "lens_goggle"))
hat_goggles = make_obj("T_goggles", *merge(*gp))

# The Krell trooper's helmet: a smooth shell with a slit visor, cheek vents and a stubby crest
hs = []


def helm(a, e, grow):
    d = hdir(a, e)
    low = smoothstep(-0.2, -1.1, e)
    return HC + Vector((0, 0, 0.0)) + Vector((d.x * (0.215 - 0.03 * low), d.y * (0.225 if d.y < 0 else 0.232) - 0.012 * low, d.z * 0.248)) * grow


sv, sf = grid(None, None, 56, 26, lambda u, v: helm(-math.pi + 2 * math.pi * u, lerp(-0.92, math.pi / 2 - 0.001, v), 1.0 - (0.09 if (abs(-math.pi + 2 * math.pi * u) < 1.02 and -0.08 < lerp(-0.92, math.pi / 2, v) < 0.26) else 0.0)), True)
hs.append((sv, sf, "paint_plate"))
vv, vf = grid(None, None, 30, 4, lambda u, v: helm(lerp(-0.92, 0.92, u), lerp(-0.02, 0.2, v), 0.965))
hs.append((vv, vf, "glow_visor"))
rim = [ring(helm(a, -0.86, 1.0), hdir(a, 0.0), Vector((0, 0, 1)), 0.014, 0.018, 8) for a in [2 * math.pi * i / 44 for i in range(44)]]
hs.append((*loft(rim, 8, closed=True), "rubber_suit"))
fr = [ring(helm(1.0 * math.cos(t), 0.09 + 0.165 * math.sin(t), 1.0), hdir(1.0 * math.cos(t), 0.09), Vector((0, 0, 1)), 0.012, 0.012, 8) for t in [2 * math.pi * i / 48 for i in range(48)]]
hs.append((*loft(fr, 8, closed=True), "metal_trim"))
hs.append((*tube([helm(0, 0.75, 1.0), helm(0, 1.25, 1.06), helm(math.pi, 1.2, 1.07), helm(math.pi, 0.6, 1.0)], [(0.02, 0.03), (0.024, 0.045), (0.024, 0.045), (0.016, 0.02)], 12, up_hint=Vector((1, 0, 0)), p=3.0), "metal_trim"))
for s in (1, -1):
    c = helm(s * 1.57, 0.02, 1.0)
    hs.append((*tube([c - Vector((0.02 * s, 0, 0)), c + Vector((0.026 * s, 0, 0))], [(0.06, 0.06), (0.052, 0.052)], 18, up_hint=Vector((0, 0, 1))), "metal_trim"))
    for k in range(3):
        q = helm(s * (0.42 + k * 0.2), -0.5, 1.0)
        hs.append((*rbox(q, (0.02, 0.02, 0.055), 0.6, 3), "rubber_suit"))
helmet = make_obj("T_helmet", *merge(*hs))

# Bold cartoon proportions: everything on the head grows from the top of the neck
GROW = 1.15
NECK = Vector((0, 0, 1.69))


def grow(p):
    return NECK + (p - NECK) * GROW


for o in (head, eyes, brows, mouth_ob, hair_short, hair_bun, hair_long, hair_curly, beard, tash, hat_cap, hat_ranger, hat_goggles, helmet, lids[1], lids[-1]):
    if o.data.shape_keys:
        for kb in o.data.shape_keys.key_blocks:
            for d in kb.data:
                d.co = grow(d.co)
    for v_ in o.data.vertices:
        v_.co = grow(v_.co)
eye = {s: grow(eye[s]) for s in eye}

# ------------------------------------------------------------ body
nv_, nf_ = tube([Vector((0, 0.01, 1.52)), Vector((0, 0.005, 1.62)), Vector((0, -0.005, 1.76))], [(0.085, 0.08), (0.068, 0.066), (0.075, 0.075)], 18)
neck = make_obj("B_neck", nv_, nf_, "skin_face", subdiv=1)
TORSO = [(0.92, 0.178, 0.128, 0.132), (1.0, 0.176, 0.126, 0.13), (1.1, 0.178, 0.128, 0.128), (1.22, 0.196, 0.142, 0.135), (1.34, 0.216, 0.153, 0.143), (1.44, 0.23, 0.15, 0.147),
         (1.51, 0.228, 0.137, 0.14), (1.56, 0.198, 0.12, 0.125), (1.6, 0.14, 0.1, 0.105), (1.635, 0.09, 0.08, 0.085)]


def tpoint(z, th, grow=0.0):
    rx, rf, rb = catmull([(k[0], (k[1], k[2], k[3])) for k in TORSO], z)
    e = 2 / 2.35
    c, s = math.cos(th), math.sin(th)
    return Vector((spow(c, e) * (rx + grow), spow(s, e) * ((rf if s < 0 else rb) + grow), z))


def fa(th):
    d = (th + math.pi / 2) % (2 * math.pi)
    return min(d, 2 * math.pi - d)


def torso(name, matf, grow=0.0, z0=0.92, z1=1.635, inset=None, n=36, rows=20, subdiv=0):
    secs = []
    for k in range(rows + 1):
        z = lerp(z0, z1, k / rows)
        rr = []
        for i in range(n):
            th = 2 * math.pi * i / n
            rr.append(tpoint(z, th, grow - (inset(z, fa(th)) if inset else 0.0)))
        secs.append(rr)
    v, f = loft(secs, n)
    ms = []
    for q in f:
        c = sum((v[i] for i in q), Vector()) / len(q)
        ms.append(matf(c.z, fa(math.atan2(c.y, c.x)), c))
    return v, f, ms


def around(z, grow, hh, th_, n=56, k=8, zf=None):
    secs = []
    for i in range(n):
        t = 2 * math.pi * i / n
        zz = z + (zf(t) if zf else 0)
        p = tpoint(zz, t, grow)
        rad = Vector((p.x, p.y, 0)).normalized()
        secs.append(ring(p, rad, Vector((0, 0, 1)), th_, hh, k, 4))
    return loft(secs, k, closed=True)


opening = lambda z: lerp(0.10, 0.5, smoothstep(1.1, 1.58, z))  # noqa: E731
belt = [(*around(0.975, 0.008, 0.026, 0.010), "leather_belt"), (*rbox(Vector((0, -0.145, 0.975)), (0.07, 0.025, 0.055), 0.5, 4), "brass_buckle")]
col = [ring(Vector((math.cos(t) * 0.108, math.sin(t) * 0.1 + 0.005, 1.6 - 0.035 * smoothstep(0.9, 0, fa(t)))), Vector((math.cos(t), math.sin(t), 0)), Vector((0, 0, 1)), 0.022, 0.035, 10) for t in [2 * math.pi * i / 36 for i in range(36)]]
j = torso("jacket", lambda z, a, c: "cloth_shirt" if a < opening(z) and z > 1.0 else ("cloth_top2" if (a < opening(z) + 0.14 and z > 1.0) or z < 0.955 else "cloth_top"),
          inset=lambda z, a: 0.012 if a < opening(z) and z > 1.0 else 0.0)
pocket = [(*rbox(tpoint(1.12, -math.pi / 2 + s * 0.85, 0.008), (0.09, 0.03, 0.08), 0.4, 4), "cloth_top2") for s in (1, -1)]
O_jacket = make_obj("O_jacket", *merge(j, *belt, (*loft(col, 10, closed=True), "cloth_top2"), *pocket), subdiv=1)
v = torso("vest", lambda z, a, c: "cloth_top2" if a > 0.2 and z < 1.5 and a < 2.2 or z < 0.95 else "cloth_top")
strap = [ring((lambda p: p)(tpoint(1.27 - 0.75 * tpoint(1.27, t).x, t, 0.012)), Vector((math.cos(t), math.sin(t), 0)), Vector((0.6, 0, 0.8)), 0.007, 0.02, 6, 4) for t in [2 * math.pi * i / 48 for i in range(48)]]
O_vest = make_obj("O_vest", *merge(v, *belt, (*loft(strap, 6, closed=True), "leather_belt"), (*rbox(tpoint(1.0, -math.pi / 2 - 0.9, 0.03), (0.09, 0.05, 0.1), 0.5, 4), "leather_belt")), subdiv=1)


def skirt(u, v, off=0.0):
    t = 2 * math.pi * u
    a = fa(t)
    z = lerp(0.99, 0.52, v)
    p = tpoint(max(z, 0.93), t, 0.03 + 0.075 * v + 0.012 * math.sin(t * 7) * v + off)
    p.z = z
    if a < 0.35:
        p.x += math.copysign(0.05 * v * (1 - a / 0.35), p.x)
    return p


kv, kf = grid(None, None, 56, 10, skirt, True)
kv2, _ = grid(None, None, 56, 10, lambda u, w: skirt(u, w, -0.012), True)
kf = [q for q in kf if fa(math.atan2(sum(kv[i].y for i in q), sum(kv[i].x for i in q))) > 0.16]
O_coat = make_obj("O_coat", *merge(torso("coat", lambda z, a, c: "cloth_shirt" if a < opening(z) * 0.7 and z > 1.2 else ("cloth_top2" if a < opening(z) * 0.7 + 0.16 and z > 1.2 else "cloth_top"),
                                          grow=0.006), (kv, kf, "cloth_top"), (kv2, kf, "cloth_top2"), *belt, (*loft(col, 10, closed=True), "cloth_top2")), subdiv=0)

# Krell armour: a dark undersuit under yellow plates
suit = torso("suit", lambda z, a, c: "rubber_suit")


def shell(z0, z1, a0, a1, grow, mat, back=False, nu=22, nv=12):
    base = math.pi / 2 if back else -math.pi / 2

    def f(u, w, g):
        t = base + lerp(a0, a1, u)
        z = lerp(z0, z1, w)
        edge = min(u, 1 - u, w * 1.4, (1 - w) * 1.4)
        return tpoint(z, t, g * smoothstep(0, 0.12, edge) + 0.002)
    return (*grid(None, None, nu, nv, lambda u, w: f(u, w, grow)), mat)


arm_p = [suit, shell(1.2, 1.555, -1.15, 1.15, 0.05, "paint_plate"), shell(1.18, 1.56, -1.1, 1.1, 0.042, "paint_plate", True), shell(1.02, 1.17, -0.8, 0.8, 0.026, "metal_trim"),
         (*rbox(Vector((0, -0.208, 1.42)), (0.09, 0.02, 0.05), 0.5, 4), "glow_visor"), (*rbox(Vector((0, 0.205, 1.36)), (0.22, 0.09, 0.24), 0.4, 5), "metal_trim"),
         (*tube([Vector((0.07, 0.24, 1.3)), Vector((0.07, 0.24, 1.47))], [(0.03, 0.03), (0.03, 0.03)], 12), "paint_plate"), (*tube([Vector((-0.07, 0.24, 1.3)), Vector((-0.07, 0.24, 1.47))], [(0.03, 0.03), (0.03, 0.03)], 12), "paint_plate"),
         (*around(0.975, 0.012, 0.034, 0.014), "metal_trim"), (*loft([ring(p[0], (p[0] - Vector((0, 0, p[0].z))).normalized(), Vector((0, 0, 1)), 0.03, 0.03, 8) for p in [(Vector((math.cos(t) * 0.115, math.sin(t) * 0.108, 1.6)),) for t in [2 * math.pi * i / 30 for i in range(30)]]], 8, closed=True), "rubber_suit")]
O_armor = make_obj("O_armor", *merge(*arm_p), subdiv=0)

legs, armsM = {}, {}
sl, gl, hd, tr, bt, pl_arm, pl_leg = [], [], [], [], [], [], []
SL = {}
for s in (1, -1):
    S_, E, W, H = arm_pts(s)
    u = arm_dir(s)
    pts = [Vector((0.11 * s, 0, 1.52)), S_ + Vector((-0.02 * s, 0, 0.012)), S_ + u * 0.1, S_ + u * 0.2, E, E + u * 0.12, W - u * 0.02]
    sl.append((*tube(pts, [(0.075, 0.08), (0.086, 0.088), (0.076, 0.076), (0.068, 0.068), (0.062, 0.062), (0.058, 0.058), (0.052, 0.052)], 20, up_hint=F), "cloth_top", s))
    sl.append((*tube([W - u * 0.045, W - u * 0.02, W + u * 0.004], [(0.057, 0.057), (0.061, 0.061), (0.057, 0.057)], 18, up_hint=F), "cloth_top2", s))
    pn = Vector((u.z, 0, -u.x)) * s
    M = Matrix((pn, u, F)).transposed()
    e_v, e_f = ellipsoid(Vector(), (0.032, 0.062, 0.05), 14, 10)
    hd.append(([W + u * 0.07 + pn * 0.006 + M @ q for q in e_v], e_f, "skin_hand", s))
    for k, off in enumerate((-0.033, -0.011, 0.011, 0.032)):
        L = 1.0 - abs(off) * 3
        b = W + u * 0.108 + F * off + pn * 0.006
        hd.append((*tube([b, b + u * 0.036 * L, b + u * 0.06 * L + pn * 0.024, b + u * 0.058 * L + pn * 0.056, b + u * 0.04 * L + pn * 0.068], [(0.0165, 0.0165)] * 3 + [(0.015, 0.015), (0.012, 0.012)], 8, up_hint=pn), "skin_hand", s))
    b = W + u * 0.05 + F * 0.036 + pn * 0.008
    hd.append((*tube([b, b + u * 0.026 + F * 0.02 + pn * 0.012, b + u * 0.05 + F * 0.017 + pn * 0.036], [(0.019, 0.019), (0.018, 0.018), (0.013, 0.013)], 8, up_hint=pn), "skin_hand", s))
    Hp, K, Ak, T = LEG[s]
    tr.append((*tube([Vector((0.09 * s, 0, 0.99)), Hp + Vector((-0.01 * s, 0, 0)), Hp.lerp(K, 0.5), K, K.lerp(Ak, 0.45), Vector((0.135 * s, 0.01, 0.27)), Vector((0.135 * s, 0.01, 0.2))],
                     [(0.09, 0.115), (0.108, 0.118), (0.094, 0.1), (0.078, 0.083), (0.073, 0.077), (0.07, 0.075), (0.066, 0.07)], 20, up_hint=Vector((1, 0, 0))), "canvas_pants", s))
    bc = Vector((0.135 * s, 0.012, 0))
    bt.append((*tube([bc + Vector((0, 0, 0.08)), bc + Vector((0, 0, 0.18)), bc + Vector((0, 0, 0.29)), bc + Vector((0, 0, 0.31))], [(0.07, 0.078), (0.073, 0.08), (0.083, 0.088), (0.08, 0.085)], 18, up_hint=Vector((1, 0, 0))), "leather_boots", s))
    prof = [(0.09, 0.055, 0.1), (0.055, 0.068, 0.135), (0.0, 0.075, 0.14), (-0.07, 0.082, 0.115), (-0.14, 0.086, 0.095), (-0.185, 0.078, 0.075), (-0.215, 0.05, 0.045)]
    A_, B_ = [], []
    for y, w, hh in prof:
        A_.append([Vector((bc.x + spow(math.cos(t), 0.85) * w, bc.y + y, 0.03 + hh * 0.5 + hh * 0.5 * (spow(math.sin(t), 0.9) if math.sin(t) > 0 else spow(math.sin(t), 0.35)))) for t in [2 * math.pi * i / 20 for i in range(20)]])
        B_.append([Vector((bc.x + spow(math.cos(t), 0.6) * (w + 0.007), bc.y + y * 1.03, 0.018 + spow(math.sin(t), 0.4) * 0.018)) for t in [2 * math.pi * i / 20 for i in range(20)]])
    bt.append((*loft(A_, 20), "leather_boots", s))
    bt.append((*loft(B_, 20), "rubber_sole", s))
    # armour plates for arms and legs
    pc = S_ + Vector((0.025 * s, 0, 0.03))
    pl_arm.append((*ellipsoid(pc, (0.115, 0.115, 0.095), 22, 14, deform=lambda q, pc=pc: Vector((q.x, q.y, max(q.z, pc.z - 0.045)))), "paint_plate", s))
    pl_arm.append((*tube([E + u * 0.045, E + u * 0.09, W - u * 0.05, W - u * 0.02], [(0.066, 0.066), (0.076, 0.076), (0.07, 0.07), (0.062, 0.062)], 18, up_hint=F), "paint_plate", s))
    pl_leg.append((*rbox(Hp.lerp(K, 0.45) + Vector((0.02 * s, -0.082, 0)), (0.13, 0.06, 0.22), 0.5, 5), "paint_plate", s))
    pl_leg.append((*rbox(K + Vector((0, -0.075, 0.01)), (0.12, 0.07, 0.12), 0.65, 5), "metal_trim", s))
    pl_leg.append((*rbox(K.lerp(Ak, 0.5) + Vector((0, -0.075, 0.0)), (0.115, 0.05, 0.2), 0.5, 5), "paint_plate", s))


def sided(name, parts, subdiv, rename=None):
    obs = []
    for s in (1, -1):
        ps = [(a, b, (rename or {}).get(c, c)) for a, b, c, t in parts if t == s]
        obs.append((make_obj(sn(name, s), *merge(*ps), subdiv=subdiv), s))
    return obs


pel = loft([ring(Vector((0, 0.0, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ry, 32, 2.3) for z, rx, ry in [(0.81, 0.15, 0.115), (0.87, 0.168, 0.124), (0.95, 0.172, 0.126), (0.99, 0.17, 0.124)]], 32)
pelvis = make_obj("pelvis", *pel, "canvas_pants", subdiv=1)

# ------------------------------------------------------------ skeleton and weights
ec = {s: tuple(eye[s]) for s in eye}
bones = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"), ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"),
         ("neck", (0, 0, 1.58), (0, 0, 1.7), "chest"), ("head", (0, 0, 1.7), (0, 0, 2.12), "neck")]
for s in (1, -1):
    bones.append((sn("lid", s), ec[s], tuple(eye[s] + Vector((0, -0.1, 0))), "head"))
for s in (1, -1):
    S_, E, W, H = arm_pts(s)
    Hp, K, Ak, T = LEG[s]
    bones += [(sn("upper_arm", s), tuple(S_), tuple(E), "chest"), (sn("forearm", s), tuple(E), tuple(W), sn("upper_arm", s)), (sn("hand", s), tuple(W), tuple(H), sn("forearm", s)),
              (sn("thigh", s), tuple(Hp), tuple(K), "hips"), (sn("shin", s), tuple(K), tuple(Ak), sn("thigh", s)), (sn("foot", s), tuple(Ak), tuple(T), sn("shin", s))]
ao = make_armature("PersonRig", bones)
BN = {b[0]: (Vector(b[1]), Vector(b[2])) for b in bones}
segs = lambda *n: [(k, BN[k][0], BN[k][1]) for k in n]  # noqa: E731
HEAD = lambda p: {"head": 1.0}  # noqa: E731


def norm(w):
    t = sum(w.values())
    return {k: v / t for k, v in w.items()}


def w_torso(p):
    w = norm(chain_weights(p, segs("hips", "spine", "chest"), 4.0))
    if p.z < 0.93:
        k = smoothstep(0.93, 0.55, p.z) * 0.85
        w = {b: x * (1 - k) for b, x in w.items()}
        r = smoothstep(-0.12, 0.12, p.x)
        w["thigh_r"], w["thigh_l"] = k * r, k * (1 - r)
    return w


def w_arm(s):
    return lambda p: norm(chain_weights(p, segs("chest", sn("upper_arm", s), sn("forearm", s), sn("hand", s)), 6.0))


def w_leg(s):
    extra = [("hips", Vector((0, 0, 0.96)), Vector((0.06 * s, 0, 1.0)))]
    return lambda p: norm(chain_weights(p, segs(sn("thigh", s), sn("shin", s), sn("foot", s)) + extra, 6.0))


def w_boot(s):
    def f(p):
        k = smoothstep(0.1, 0.16, p.z)
        return {sn("shin", s): k, sn("foot", s): 1 - k} if 0 < k < 1 else {sn("shin" if k >= 1 else "foot", s): 1.0}
    return f


solo = [head, eyes, brows, mouth_ob, hair_short, hair_bun, hair_long, hair_curly, beard, tash, hat_cap, hat_ranger, hat_goggles, helmet]
for o in solo:
    if o is hair_long:
        skin(o, ao, lambda p: {"head": smoothstep(1.55, 1.8, p.z), "neck": 1 - smoothstep(1.55, 1.8, p.z)} if p.z < 1.8 else {"head": 1.0})
    else:
        skin(o, ao, HEAD)
for s in (1, -1):
    skin(lids[s], ao, lambda p, s=s: {sn("lid", s): 1.0})
skin(neck, ao, lambda p: norm(chain_weights(p, segs("chest", "neck", "head"), 4.0)))
for o in (O_jacket, O_vest, O_coat, O_armor):
    skin(o, ao, w_torso)
skin(pelvis, ao, lambda p: norm(chain_weights(p, [("hips", Vector((-0.05, 0, 0.97)), Vector((0.05, 0, 0.97)))] + segs("thigh_r", "thigh_l"), 4.0)))
final = {"H": [head, lids[1], lids[-1]]}
groups = {"B_sleeves": (sl, 1, w_arm), "B_hands": (hd, 0, w_arm), "B_legs": (tr, 1, w_leg), "B_boots": (bt, 1, w_boot), "A_arms": (pl_arm, 0, None), "A_legs": (pl_leg, 0, None)}
made = {}
for name, (parts, sub, wf) in groups.items():
    obs = sided(name, parts, sub)
    for o, s in obs:
        if name == "A_arms":
            fn = lambda p, s=s: {sn("upper_arm", s): 1.0} if (p - SH[s]).length < 0.2 else {sn("forearm", s): 1.0}  # noqa: E731
        elif name == "A_legs":
            fn = lambda p, s=s: {sn("thigh", s): 1.0} if p.z > 0.6 else {sn("shin", s): 1.0}  # noqa: E731
        elif name == "B_hands":
            fn = lambda p, s=s: {sn("hand", s): 1.0}  # noqa: E731
        else:
            fn = wf(s)
        skin(o, ao, fn)
    made[name] = join([o for o, _ in obs] + ([pelvis] if name == "B_legs" else []), name)
lid = join([lids[1], lids[-1]], "P_lids")
everyone = [head, lid, eyes, brows, mouth_ob, neck, hair_short, hair_bun, hair_long, hair_curly, beard, tash, hat_cap, hat_ranger, hat_goggles, helmet, O_jacket, O_vest, O_coat, O_armor] + list(made.values())

# body builds: a round belly, and a lean frame
for o in (O_jacket, O_vest, O_coat, O_armor):
    key(o, "stout", lambda p: p + Vector((p.x * 0.22, (p.y - 0.02) * 0.34 if p.y < 0 else p.y * 0.12, 0)) * math.exp(-((p.z - 1.1) / 0.2) ** 2))
    key(o, "slim", lambda p: p - Vector((p.x, p.y, 0)) * 0.13 * math.exp(-((p.z - 1.12) / 0.25) ** 2))

# AO with only the plain figure showing, so that alternatives do not shade each other
base = [head, lid, eyes, brows, mouth_ob, neck, hair_short, O_jacket, made["B_sleeves"], made["B_hands"], made["B_legs"], made["B_boots"]]
for o in everyone:
    o.hide_render = o not in base
def jaw(ob, p):
    if ob.name != "P_head":
        return 0.0
    q = NECK + (p - NECK) / GROW - HC
    return smoothstep(-0.03, -0.09, q.z) * smoothstep(0.03, -0.04, q.y) if p.z > 1.6 else 0.0


finish(base, samples=24, mask=jaw)
for o in everyone:
    if o in base:
        continue
    for q in everyone:
        q.hide_render = not (q is o or (q in base and q not in (hair_short, O_jacket)))
    finish([o], samples=16)
for o in everyone:
    o.hide_render = False
    o.parent = ao
    o.matrix_parent_inverse = Matrix.Identity(4)

if PREV:
    os.makedirs(PREV, exist_ok=True)
    looks = {"a": [hair_short, O_jacket, beard], "b": [hair_bun, O_coat, hat_goggles], "c": [hair_long, O_vest], "d": [helmet, O_armor, made["A_arms"], made["A_legs"]]}
    alts = [hair_short, hair_bun, hair_long, hair_curly, beard, tash, hat_cap, hat_ranger, hat_goggles, helmet, O_jacket, O_vest, O_coat, O_armor, made["A_arms"], made["A_legs"]]
    for n, on in looks.items():
        for o in alts:
            o.hide_render = o not in on
        for o in (head, lid, eyes, brows, mouth_ob):
            o.hide_render = helmet in on
        preview(os.path.join(PREV, f"person_{n}.png"), target=Vector((0, 0, 1.05)), yaw=-28, dist=4.4, res=(420, 560))
        if n != "d":
            preview(os.path.join(PREV, f"face_{n}.png"), target=Vector((0, 0, 1.82)), yaw=-22, dist=1.35, height=-0.05, res=(420, 420))
export(os.path.join(OUT, "person.glb"), [ao] + everyone)
print("PERSON DONE", sum(len(o.data.polygons) for o in everyone), {o.name: len(o.data.polygons) for o in everyone})
