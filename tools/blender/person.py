"""Builds the shared townsfolk body (assets/models/person.glb), sculpted in the same chunky cartoon style as Jax: one skeleton
(the same as his, so his clips fit) and a head, hair, beards, hats, outfits and off-world features as separate skinned meshes
that the game switches on and off by style (scripts/player/person_rig.gd).

Run:  python person.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401  (must come before mathutils)
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import sculpt  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, mirror, noise, points, smax, smin, solid, step  # noqa: E402

OUT = sys.argv[1]
PREV = sys.argv[2] if len(sys.argv) > 2 else ""
reset()
for n, c, r, m in [("skin_face", (0.72, 0.42, 0.28), 0.5, 0), ("hair_main", (0.12, 0.06, 0.03), 0.6, 0), ("cloth_top", (0.10, 0.22, 0.42), 0.85, 0),
                   ("cloth_top2", (0.05, 0.10, 0.2), 0.85, 0), ("cloth_shirt", (0.6, 0.55, 0.45), 0.9, 0), ("canvas_pants", (0.07, 0.07, 0.10), 0.9, 0),
                   ("leather_boots", (0.10, 0.05, 0.03), 0.55, 0), ("leather_belt", (0.12, 0.06, 0.03), 0.6, 0), ("skin_hand", (0.72, 0.42, 0.28), 0.5, 0),
                   ("eye", (0.95, 0.95, 0.92), 0.15, 0), ("enamel_teeth", (0.95, 0.93, 0.88), 0.2, 0), ("enamel_mouth", (0.2, 0.03, 0.03), 0.5, 0), ("brass_buckle", (0.6, 0.4, 0.12), 0.3, 0.9),
                   ("cloth_hat", (0.2, 0.14, 0.07), 0.9, 0), ("paint_plate", (0.85, 0.5, 0.04), 0.42, 0.2), ("metal_trim", (0.12, 0.13, 0.15), 0.4, 0.8), ("rubber_suit", (0.03, 0.03, 0.04), 0.8, 0),
                   ("glow_visor", (1.0, 0.5, 0.15), 0.2, 0), ("lens_goggle", (0.8, 0.3, 0.05), 0.1, 0.1), ("rubber_sole", (0.02, 0.02, 0.02), 0.8, 0), ("bone_horn", (0.6, 0.5, 0.35), 0.5, 0)]:
    material(n, c, r, m, 3.0 if n.startswith("glow") else 0.0)

U = V(0.70711, 0.0, -0.70711)
S = V(0.25, 0.0, 1.52)
E = S + U * 0.29 + V(0, -0.01, 0)
W = E + U * 0.26
FWD = V(0, -1, 0)
PN = V(-0.70711, 0.0, -0.70711)
HIP, KNEE, ANKLE, TOE = V(0.12, 0.0, 0.92), V(0.135, -0.02, 0.52), V(0.145, 0.01, 0.15), V(0.145, -0.2, 0.05)
HC = V(0.0, -0.015, 1.885)
EYE = V(0.072, -0.150, 0.028)
EYE_R = 0.052
FX = 0.145


def sn(b, s):
    return b + ("_r" if s > 0 else "_l")


# ------------------------------------------------------------ the head, with its mouth modelled open and folded shut
MW, MH, MO = 0.066, V(0, -0.045, -0.085), math.radians(17)


def lips(x):
    return -0.112 + 2.2 * x * x


def face(q, wide=0.0, long=0.0, nose=0.0):
    m = mirror(q)
    d = smin(ell(m, (0, 0.022, 0.055), (0.166, 0.180, 0.162)), ell(m, (0, -0.045, -0.045 - 0.01 * long), (0.138 + 0.022 * wide, 0.128, 0.140 + 0.02 * long)), 0.08)
    d = smin(d, ell(m, (0, -0.068, -0.130 - 0.035 * long), (0.094 + 0.046 * wide, 0.088, 0.058)), 0.07)
    d = smin(d, ball(m, (0.086, -0.112, -0.052), 0.047 + 0.012 * wide), 0.05)
    d = smin(d, cap(m, (0.028, -0.158, 0.070), (0.118, -0.128, 0.078), 0.026, 0.022), 0.035)
    d = smin(d, chain(m, [(0, -0.150, 0.045), (0, -0.182, -0.022), (0, -0.196 - 0.022 * nose, -0.048)], [0.019, 0.022 + 0.006 * nose, 0.027 + 0.013 * nose], 0.02), 0.022)
    d = smin(d, ball(m, (0.022 + 0.007 * nose, -0.174, -0.052), 0.017 + 0.006 * nose), 0.014)
    ear = smax(ell(m, (0.168, 0.018, -0.005), (0.022, 0.034, 0.052)), -ell(m, (0.186, 0.006, -0.002), (0.012, 0.020, 0.034)), 0.01)
    d = smin(d, ear, 0.02)
    d = smin(d, cap(m, (0, 0.03, -0.12), (0, 0.015, -0.30), 0.078, 0.074), 0.05)
    # full lips
    z = m[:, 2] - lips(np.minimum(m[:, 0], 0.075))
    near = np.exp(-(z / 0.017) ** 2) * step(MW + 0.012, MW - 0.018, m[:, 0]) * step(-0.05, -0.10, m[:, 1])
    return smax(d - 0.0065 * near, -ball(m, EYE + V(0.002, -0.018, 0), EYE_R - 0.004), 0.012)


def spread(x):
    return np.sqrt(np.clip(1 - (x / MW) ** 2, 0, 1)) ** 0.8


def turn(q, a):
    out = q.copy()
    z0 = lips(np.minimum(np.abs(q[:, 0]), 0.075))
    y, z = q[:, 1] - MH[1], q[:, 2] - z0
    out[:, 1] = MH[1] + y * np.cos(a) - z * np.sin(a)
    out[:, 2] = z0 + y * np.sin(a) + z * np.cos(a)
    return out


def face_open(P):
    q = P - HC
    a = MO * spread(q[:, 0])
    z = q[:, 2] - lips(np.minimum(np.abs(q[:, 0]), 0.075))
    up = face(q)
    b = turn(q, -a)
    lo = face(b)
    zl = b[:, 2] - lips(np.minimum(np.abs(q[:, 0]), 0.075))
    u = smax(up, -(z - 0.022 * step(-0.006, -0.024, up)), 0.007)
    v = smax(lo, zl + 0.018 * step(-0.006, -0.024, lo), 0.007)
    return smin(smin(u, v, 0.006), smax(up, -(q[:, 1] - MH[1] + 0.012), 0.02), 0.006)


def jaw_w(P):
    q = P - HC
    a = MO * spread(q[:, 0]) + 1e-4
    y = -(q[:, 1] - MH[1])
    z = q[:, 2] - lips(np.minimum(np.abs(q[:, 0]), 0.075))
    return step(0.1, 0.9, np.arctan2(-z, np.maximum(y, 0.006)) / a) * step(-0.01, 0.045, y) * step(-0.24, -0.17, q[:, 2])


def morph(P, kw):
    """Moves points the way the face's surface moves when its shape changes."""
    p = P.copy()
    for _ in range(3):
        q = p - HC
        e = 1e-3
        base = face(P - HC)
        g = np.stack([face(q + V(*(e if i == k else 0 for i in range(3))), **kw) - face(q - V(*(e if i == k else 0 for i in range(3))), **kw) for k in range(3)], axis=1)
        g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        p = p - g * np.clip(face(q, **kw) - base, -0.02, 0.02)[:, None]
    return p


HB = (HC + V(-0.24, -0.27, -0.30), HC + V(0.24, 0.24, 0.27))
head = solid("P_head", face_open, *HB, 0.0052, 6400, "skin_face")
P0 = points(head)
w = jaw_w(P0)
shut = turn(P0 - HC, -MO * spread(P0[:, 0] - HC[0]) * w * 1.05) + HC
inside = -face(shut - HC) - 0.0075
zone = (np.abs(P0[:, 0]) < MW) & (P0[:, 1] < HC[1] - 0.05) & (np.abs(shut[:, 2] - HC[2] - lips(np.abs(P0[:, 0]))) < 0.05)
head.data.materials.append(bpy.data.materials["enamel_mouth"])
for poly in head.data.polygons:
    k = list(poly.vertices)
    if zone[k].all() and inside[k].mean() > 0:
        poly.material_index = 1


def keyed(ob, shapes):
    """shapes: {name: coordinates}. The object's own coordinates become the resting shape."""
    if ob.data.shape_keys is None:
        ob.shape_key_add(name="Basis")
    for n_, co in shapes.items():
        k = ob.shape_key_add(name=n_)
        k.value = 0.0
        k.data.foreach_set("co", co.astype(np.float32).ravel())


def set_points(ob, co):
    ob.data.vertices.foreach_set("co", co.astype(np.float32).ravel())
    ob.data.update()


def faces_of(co):
    return {"wide": morph(co, {"wide": 1.0}), "long": morph(co, {"long": 1.0}), "nose": morph(co, {"nose": 1.0})}


set_points(head, shut)
keyed(head, {**faces_of(shut), "talk": turn(P0 - HC, -MO * spread(P0[:, 0]) * w * 0.15) + HC})


def teeth(P):
    q = P - HC
    d = np.full(len(P), 1e9)
    for i in range(7):
        x = (i - 3) * 0.0142
        d = np.minimum(d, box(q, (x, -0.128 + 2.2 * x * x, -0.100 + 1.2 * x * x), (0.0068, 0.0055, 0.0115), 0.0045))
    return d


teeth_ob = solid("P_mouth", teeth, HC + V(-0.07, -0.16, -0.13), HC + V(0.07, -0.08, -0.07), 0.0028, 420, "enamel_teeth")

eye_c = {s: HC + V(EYE[0] * s, EYE[1], EYE[2]) for s in (1, -1)}
eye_obs = []
for s in (1, -1):
    look = V(0.07 * s, -1.0, 0.0)
    look /= np.linalg.norm(look)
    right = np.cross(look, V(0, 0, 1))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=EYE_R, location=tuple(eye_c[s]))
    ob = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.materials.clear()
    ob.data.materials.append(bpy.data.materials["eye"])
    d = (points(ob) - eye_c[s]) / EYE_R
    f, x, y = d @ look, d @ right, d[:, 2]
    r = np.maximum(np.hypot(x, y), 1e-6)
    x, y = np.where(f < 0, x / r * (2 - r), x), np.where(f < 0, y / r * (2 - r), y)
    sculpt.set_uv(ob, np.stack([x * 0.25 + 0.5, y * 0.25 + 0.5], axis=1))
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    eye_obs.append(ob)

lids = {}
for s in (1, -1):
    def lid(P, s=s):
        q = P - eye_c[s]
        n = V(0.10 * s, -0.12, 1.0)
        n /= np.linalg.norm(n)
        return smax(np.abs(np.linalg.norm(q, axis=1) - EYE_R - 0.0042) - 0.003, 0.034 - q @ n, 0.003)
    lids[s] = solid(sn("lid", s), lid, eye_c[s] - 0.066, eye_c[s] + 0.066, 0.0036, 420, "skin_face", False)


def brows_f(P):
    m = mirror(P - HC)
    return chain(m, [(0.028, -0.184, 0.090), (0.075, -0.180, 0.108), (0.128, -0.140, 0.098)], [0.0105, 0.0125, 0.0065], 0.01) - 0.0025 * noise(P, 70.0)


brows = solid("P_brows", brows_f, HC + V(-0.16, -0.23, 0.05), HC + V(0.16, -0.08, 0.15), 0.004, 420, "hair_main")

# ------------------------------------------------------------ hair and beards, raised from the head's own surface


def scalp(q):
    m = mirror(q)
    return smin(ell(m, (0, 0.022, 0.055), (0.166, 0.180, 0.162)), ell(m, (0, -0.03, -0.045), (0.138, 0.128, 0.140)), 0.08)


def over(q, front, side, back):
    """Positive above the hairline: its height at the forehead, over the ears and at the nape."""
    a = np.arctan2(np.abs(q[:, 0]), -q[:, 1])
    line = front + (side - front) * step(0.75, 1.25, a) + (back - side) * step(1.75, 2.35, a)
    return q[:, 2] - line


def strands(q, k):
    a = np.arctan2(q[:, 0], q[:, 1] + 0.03)
    return 0.5 + 0.5 * np.sin(a * k + 5 * noise(q, 7.0) + q[:, 2] * 16)


def locks(q, specs):
    d = np.full(len(q), 1e9)
    for pts, w_, t, up in specs:
        d = np.minimum(d, blade(q, pts, w_, t, up)[0])
    return d


def short(P):
    q = P - HC
    d = smax(scalp(q) - 0.022 - 0.008 * strands(q, 26), -over(q, 0.120, -0.005, -0.10), 0.016)
    quiff = locks(q, [([(-0.09, -0.115, 0.145), (-0.02, -0.165, 0.185), (0.075, -0.150, 0.190)], [0.045, 0.042, 0.012], [0.026, 0.026, 0.01], (0, 0.3, 1)),
                      ([(0.02, -0.125, 0.165), (0.085, -0.135, 0.165), (0.145, -0.075, 0.125)], [0.04, 0.034, 0.01], [0.022, 0.02, 0.008], (0, 0.3, 1)),
                      ([(-0.11, -0.05, 0.16), (-0.03, -0.09, 0.215), (0.07, -0.06, 0.205)], [0.05, 0.05, 0.02], [0.022, 0.022, 0.01], (0, 1, 0.2))])
    return smin(d, quiff + 0.004 * strands(q, 40), 0.02)


def bun(P):
    q = P - HC
    d = smax(scalp(q) - 0.017 - 0.005 * strands(q, 34), -over(q, 0.115, -0.01, -0.095), 0.014)
    knot = ell(q, (0, 0.215, 0.115), (0.066, 0.058, 0.064)) - 0.005 * np.sin(np.arctan2(q[:, 0], q[:, 2] - 0.115) * 7 + np.linalg.norm(q - V(0, 0.215, 0.115), axis=1) * 90)
    band = hoop(q, (0, 0.168, 0.105), (0, 1, 0.1), 0.036, 0.014)
    wisp = locks(mirror(q), [([(0.10, -0.115, 0.115), (0.152, -0.075, 0.03), (0.150, -0.055, -0.045)], [0.02, 0.016, 0.005], [0.011, 0.009, 0.004], (0.3, 1, 0))])
    return smin(smin(d, np.minimum(knot, band), 0.02), wisp, 0.012)


def longer(P):
    q = P - HC
    m = mirror(q)
    d = smax(scalp(q) - 0.026 - 0.008 * strands(q, 22), -over(q, 0.118, -0.02, -0.12), 0.016)
    fall = smax(ell(m, (0, 0.105, -0.12), (0.172, 0.105, 0.255)) + 0.009 * np.sin(np.arctan2(q[:, 0], q[:, 1]) * 26 + 8 * q[:, 2]), -(q[:, 1] - 0.012 + 0.10 * step(0.0, 0.14, q[:, 2])), 0.02)
    fringe = locks(q, [([(-0.02, -0.13, 0.165), (0.07, -0.165, 0.145), (0.140, -0.105, 0.075), (0.168, -0.055, -0.03)], [0.05, 0.05, 0.036, 0.01], [0.022, 0.022, 0.016, 0.006], (0, 0.2, 1)),
                       ([(-0.03, -0.13, 0.165), (-0.105, -0.140, 0.125), (-0.160, -0.075, 0.03), (-0.165, -0.05, -0.06)], [0.045, 0.044, 0.032, 0.01], [0.022, 0.02, 0.015, 0.006], (0, 0.2, 1))])
    return smin(smin(d, fall, 0.03), fringe + 0.003 * strands(q, 40), 0.02)


def curly(P):
    q = P - HC
    g = np.array([[math.sin(t) * math.cos(f), math.sin(f) * 1.0, math.cos(t) * math.cos(f)] for f in np.linspace(-1.2, 1.3, 7) for t in np.linspace(0, 2 * math.pi, 11)[:-1]])
    c = V(0, 0.035, 0.075) + g * V(0.170, 0.172, 0.165)
    keep = [p for p in c if p[2] > (0.13 if p[1] < -0.06 else (0.0 if p[1] < 0.06 else -0.09))]
    d = smax(scalp(q) - 0.03, -over(q, 0.135, 0.0, -0.09), 0.02)
    for i, p in enumerate(keep):
        d = smin(d, ball(q, p, 0.043 + 0.009 * math.sin(i * 2.4)), 0.012)
    return d - 0.004 * noise(q, 45.0)


def beard_f(P):
    q = P - HC
    m = mirror(q)
    a = np.arctan2(m[:, 0], -m[:, 1])
    top = -0.140 + 0.135 * step(0.45, 1.05, a)
    reg = np.maximum(m[:, 2] - top, a - 1.62)
    d = smax(face(q) - 0.021 - 0.008 * strands(q, 30), reg, 0.012)
    chin = ell(m, (0, -0.125, -0.205), (0.075, 0.055, 0.075)) + 0.006 * np.sin(m[:, 0] * 160 + 20 * m[:, 2])
    return smin(smax(d, -(m[:, 2] + 0.245), 0.02), chin, 0.03)


def tash_f(P):
    q = P - HC
    m = mirror(q)
    return locks(m, [([(0.004, -0.196, -0.078), (0.034, -0.186, -0.082), (0.070, -0.160, -0.098), (0.092, -0.140, -0.088)], [0.015, 0.0165, 0.012, 0.004], [0.012, 0.012, 0.009, 0.004], (0, 0, 1))]) + 0.002 * np.sin(m[:, 0] * 300)


BB = (HC + V(-0.27, -0.27, -0.40), HC + V(0.27, 0.32, 0.31))
def crop(P):
    q = P - HC
    return smax(scalp(q) - 0.013 - 0.004 * strands(q, 34), -over(q, 0.112, -0.02, -0.10), 0.012)


hairs = {"H_crop": solid("H_crop", crop, *BB, 0.0062, 1100, "hair_main"), "H_short": solid("H_short", short, *BB, 0.0062, 2600, "hair_main"), "H_bun": solid("H_bun", bun, *BB, 0.0062, 2600, "hair_main"), "H_long": solid("H_long", longer, *BB, 0.0068, 3200, "hair_main"),
         "H_curly": solid("H_curly", curly, *BB, 0.0068, 3400, "hair_main"), "H_beard": solid("H_beard", lambda P: np.minimum(beard_f(P), tash_f(P)), *BB, 0.006, 2400, "hair_main"),
         "H_tash": solid("H_tash", tash_f, *BB, 0.0045, 500, "hair_main")}

# ------------------------------------------------------------ hats


def cap_dome(P):
    q = P - HC
    d = smax(scalp(q) - 0.036, -(q[:, 2] - 0.085 + 0.12 * q[:, 1]), 0.012)
    a = np.arctan2(q[:, 0], q[:, 1])
    d = d + 0.003 * np.exp(-((np.abs(((a / (math.pi / 3)) % 1) - 0.5) - 0.5) / 0.03) ** 2)
    m = mirror(q)
    curve = 0.082 - 1.3 * m[:, 0] ** 2 + 0.10 * (m[:, 1] + 0.15)
    peak = smax(np.abs(m[:, 2] - curve) - 0.009, np.sqrt((m[:, 0] / 0.128) ** 2 + ((m[:, 1] + 0.125) / 0.165) ** 2) * 0.14 - 0.14, 0.008)
    return smin(d, smax(peak, m[:, 1] + 0.10, 0.01), 0.012)


def cap_trim(P):
    q = P - HC
    band = smax(np.abs(scalp(q) - 0.037) - 0.006, np.abs(q[:, 2] - 0.093 + 0.12 * q[:, 1]) - 0.011, 0.005)
    return np.minimum(band, np.minimum(ell(q, (0, 0.015, 0.258), (0.014, 0.014, 0.009)), box(q, (0, -0.188, 0.150), (0.034, 0.012, 0.022), 0.008)))


def ranger(P):
    q = P - HC
    r = np.sqrt(q[:, 0] ** 2 + (q[:, 1] - 0.01) ** 2)
    a = np.arctan2(q[:, 0], q[:, 1])
    edge = 0.330 + 0.012 * np.cos(2 * a)
    lift = 0.100 + 0.055 * step(0.22, 0.34, r) * np.abs(np.sin(a)) - 0.02 * step(0.2, 0.33, r) * np.abs(np.cos(a)) + 0.004 * noise(q, 9.0)
    brim = smax(np.abs(q[:, 2] - lift) - 0.008, r - edge, 0.007)
    crown = smax(ell(q, (0, 0.015, 0.10), (0.185, 0.195, 0.19)), 0.095 - q[:, 2], 0.01)
    crown = smax(crown, -ell(q, (0, 0.02, 0.325), (0.042, 0.15, 0.075)), 0.03)
    crown = smax(crown, -ball(mirror(q), (0.125, -0.13, 0.27), 0.075), 0.03)
    return smin(brim, crown, 0.02)


def ranger_band(P):
    q = P - HC
    d = smax(np.abs(ell(q, (0, 0.015, 0.10), (0.190, 0.200, 0.19))) - 0.007, np.abs(q[:, 2] - 0.132) - 0.017, 0.005)
    return np.minimum(d, locks(q, [([(0.19, 0.03, 0.13), (0.215, 0.09, 0.21), (0.205, 0.155, 0.27)], [0.018, 0.024, 0.004], [0.004, 0.004, 0.003], (0, 1, -0.5))]))


def goggle_strap(P):
    q = P - HC
    return smax(np.abs(scalp(q) - 0.034) - 0.006, np.abs(q[:, 2] - 0.125 + 0.25 * (q[:, 1] + 0.15)) - 0.017, 0.005)


GA = V(0.22, -1.0, 0.42) / np.linalg.norm(V(0.22, -1.0, 0.42))
GC = V(0.066, -0.190, 0.142)


def goggle_rims(P):
    m = mirror(P - HC)
    d = smax(disc(m, GC, GA, 0.058, 0.026, 0.008), -disc(m, GC + GA * 0.03, GA, 0.043, 0.03, 0.005), 0.004)
    return np.minimum(d, cap(m, (0, -0.208, 0.142), (0.03, -0.207, 0.142), 0.009))


def goggle_glass(P):
    return disc(mirror(P - HC), GC + GA * 0.004, GA, 0.045, 0.012, 0.01)


def helm(q):
    m = mirror(q)
    return smin(ell(m, (0, 0.012, 0.045), (0.205, 0.222, 0.205)), ell(m, (0, -0.035, -0.105), (0.150, 0.165, 0.095)), 0.08)


def helmet_shell(P):
    q = P - HC
    m = mirror(q)
    d = smax(helm(q), -(q[:, 2] + 0.175), 0.012)
    slot = np.maximum(np.maximum(np.abs(m[:, 2] - 0.025 - 0.10 * m[:, 0]) - 0.038, m[:, 0] - 0.165), m[:, 1] + 0.02)
    d = smax(d, -np.maximum(slot, -(helm(q) + 0.03)), 0.01)
    ridge = smax(helm(q) - 0.014, m[:, 0] - 0.024, 0.01)
    ridge = smax(ridge, 0.10 - q[:, 2], 0.01)
    return smin(d, ridge, 0.012) + 0.004 * np.exp(-((m[:, 0] - 0.085) / 0.004) ** 2) * step(0.09, 0.11, q[:, 2])


def helmet_trim(P):
    q = P - HC
    m = mirror(q)
    d = disc(m, (0.198, 0.02, 0.0), (1, 0, 0), 0.052, 0.024, 0.008)
    d = np.minimum(d, disc(m, (0.224, 0.02, 0.0), (1, 0, 0), 0.03, 0.01, 0.005))
    jaw = smax(helm(q) - 0.012, np.maximum(q[:, 2] + 0.095, m[:, 1] + 0.05), 0.012)
    jaw = smax(jaw, -(q[:, 2] + 0.17), 0.01)
    for x in (0.0, 0.034, 0.068):
        jaw = smax(jaw, -box(m, (x, -0.19, -0.128), (0.008, 0.05, 0.022), 0.005), 0.004)
    ant = cap(q, (0.215, 0.05, 0.02), (0.222, 0.085, 0.22), 0.006, 0.004)
    return np.minimum(np.minimum(d, jaw), ant)


def visor(P):
    q = P - HC
    m = mirror(q)
    return smax(helm(q) + 0.005, np.maximum(np.maximum(np.abs(m[:, 2] - 0.025 - 0.10 * m[:, 0]) - 0.041, m[:, 0] - 0.17), m[:, 1]), 0.006)


TB = (HC + V(-0.38, -0.36, -0.21), HC + V(0.38, 0.38, 0.34))


def group(name, parts):
    obs = [solid("%s_%d" % (name, i), *p) for i, p in enumerate(parts)]
    return join(obs, name) if len(obs) > 1 else rename(obs[0], name)


def rename(ob, name):
    ob.name = name
    ob.data.name = name
    return ob


hats = {"T_cap": group("T_cap", [(cap_dome, *TB, 0.0062, 1500, "cloth_hat"), (cap_trim, *TB, 0.005, 700, "cloth_top2")]),
        "T_ranger": group("T_ranger", [(ranger, *TB, 0.0066, 2200, "cloth_hat"), (ranger_band, *TB, 0.005, 700, "leather_belt")]),
        "T_goggles": group("T_goggles", [(goggle_strap, *TB, 0.0056, 700, "leather_belt"), (goggle_rims, *TB, 0.0046, 1200, "brass_buckle"), (goggle_glass, *TB, 0.005, 260, "lens_goggle")]),
        "T_helmet": group("T_helmet", [(helmet_shell, *TB, 0.006, 2800, "paint_plate"), (helmet_trim, *TB, 0.005, 2000, "metal_trim"), (visor, *TB, 0.006, 400, "glow_visor")])}

# ------------------------------------------------------------ features of folk from other worlds


def horns(P):
    m = mirror(P - HC)
    pts = [(0.095, -0.055, 0.165), (0.145, -0.045, 0.235), (0.195, 0.005, 0.270), (0.215, 0.075, 0.255), (0.200, 0.125, 0.215)]
    d = chain(m, pts, [0.044, 0.039, 0.031, 0.020, 0.006], 0.02)
    s = np.linalg.norm(m - V(*pts[0]), axis=1)
    return d + 0.0018 * np.sin(s * 150)


def long_ears(P):
    m = mirror(P - HC)
    d, _ = blade(m, [(0.150, 0.015, 0.0), (0.225, 0.045, 0.035), (0.310, 0.085, 0.085), (0.375, 0.115, 0.135)], [0.036, 0.046, 0.032, 0.005], [0.016, 0.012, 0.009, 0.004], (0, -0.4, 1))
    e, _ = blade(m, [(0.180, 0.012, 0.012), (0.240, 0.035, 0.042), (0.310, 0.070, 0.085)], [0.018, 0.026, 0.012], [0.009, 0.008, 0.004], (0, -0.4, 1))
    return smax(d, -(e - 0.002), 0.008)


def frill(P):
    q = P - HC
    m = mirror(q)
    d = np.full(len(q), 1e9)
    for k, (y, z, L, w_) in enumerate([(-0.10, 0.175, 0.10, 0.045), (-0.02, 0.21, 0.135, 0.055), (0.08, 0.205, 0.14, 0.055), (0.16, 0.14, 0.12, 0.05)]):
        a = math.atan2(z - 0.03, y - 0.0)
        t = V(0, math.cos(a) * 0.75 + 0.45, math.sin(a) * 0.9)
        t /= np.linalg.norm(t)
        b = V(0, y, z) - t * 0.03
        d = smin(d, blade(q, [b, b + t * L * 0.6, b + t * L * 1.15 + V(0, 0.03, 0)], [w_, w_ * 0.8, 0.006], [0.018, 0.012, 0.004], (0, 1, 0))[0], 0.02)
    side = np.full(len(q), 1e9)
    for k in range(3):
        b = V(0.155, 0.02, 0.03 - 0.045 * k)
        side = np.minimum(side, blade(m, [b, b + V(0.05, 0.075, 0.03 - 0.03 * k), b + V(0.075, 0.150, 0.04 - 0.05 * k)], [0.022, 0.02, 0.004], [0.010, 0.008, 0.003], (0, -0.2, 1))[0])
    return np.minimum(d, side)


XB = (HC + V(-0.42, -0.24, -0.16), HC + V(0.42, 0.36, 0.42))
extras = {"X_horns": solid("X_horns", horns, *XB, 0.0055, 1800, "bone_horn"), "X_ears": solid("X_ears", long_ears, *XB, 0.0058, 1100, "skin_face"), "X_frill": solid("X_frill", frill, *XB, 0.0058, 1900, "hair_main")}

# ------------------------------------------------------------ bodies and clothes


def torso(m):
    d = smin(ell(m, (0, 0.0, 1.425), (0.232, 0.150, 0.185)), ell(m, (0, 0.0, 1.10), (0.178, 0.128, 0.21)), 0.16)
    d = smin(d, ball(m, (0.198, 0.0, 1.495), 0.076), 0.09)
    return smin(d, ell(m, (0, 0.008, 0.95), (0.182, 0.138, 0.11)), 0.08)


def creases(m, amp=1.0):
    return amp * (0.0055 * np.sin(m[:, 2] * 58 + 10 * m[:, 0] + 3 * noise(m, 9.0)) * step(1.33, 1.16, m[:, 2]) + 0.005 * noise(m, 14.0))


def slab(m, field, lo, hi, thick, gap, k=0.007):
    """A patch lying on a surface: lo and hi are its x and z limits, front side only."""
    d = np.abs(field(m) - gap) - thick
    c, h = (V(*lo) + V(*hi)) / 2, (V(*hi) - V(*lo)) / 2
    return smax(smax(d, np.maximum(np.abs(m[:, 0] - c[0]) - h[0], np.abs(m[:, 2] - c[1]) - h[1]), k), m[:, 1] + 0.01, 0.01)


def split(m, bottom, top, z0, z1):
    return smax(m[:, 0] - (bottom + (top - bottom) * step(z0, z1, m[:, 2])), m[:, 1] + 0.02, 0.015)


def tee(z0):
    def f(P):
        m = mirror(P)
        d = smax(torso(m) - 0.004 + 0.003 * noise(m, 16.0), np.maximum(m[:, 2] - 1.60, z0 - m[:, 2]), 0.02)
        return smin(d, hoop(m, (0, 0.010, 1.590), (0, -0.14, 1), 0.092, 0.017, 0.022), 0.03)
    return f


def belt(P):
    m = mirror(P)
    d = smax(torso(m) - 0.022, np.abs(m[:, 2] - 0.985) - 0.027, 0.008)
    return np.minimum(d, box(P, (0.205, -0.03, 0.935), (0.032, 0.05, 0.055), 0.014))


def buckle(P):
    m = mirror(P)
    d = box(m, (0, -0.162, 0.985), (0.036, 0.012, 0.030), 0.008)
    return smax(d, -box(m, (0, -0.175, 0.985), (0.022, 0.01, 0.016), 0.004), 0.004)


def jacket(P):
    m = mirror(P)
    d = smax(torso(m) - 0.034 + creases(m), np.maximum(1.005 - m[:, 2], m[:, 2] - 1.60), 0.012)
    d = smax(d, -split(m, 0.018, 0.085, 1.12, 1.55), 0.012)
    return d + 0.004 * np.exp(-((m[:, 0] - 0.13) / 0.004) ** 2) * step(0.0, -0.05, m[:, 1])


def jacket_trim(P):
    m = mirror(P)
    f = lambda p: torso(p) - 0.034  # noqa: E731
    hem = smax(smax(torso(m) - 0.040 + 0.002 * np.sin(np.arctan2(m[:, 1], m[:, 0]) * 70), np.abs(m[:, 2] - 1.025) - 0.022, 0.01), -split(m, 0.018, 0.085, 1.12, 1.55), 0.01)
    col, _ = blade(m, [(-0.01, 0.105, 1.590), (0.075, 0.085, 1.605), (0.118, 0.0, 1.595), (0.112, -0.090, 1.545), (0.082, -0.160, 1.455), (0.045, -0.178, 1.36)], [0.032, 0.034, 0.038, 0.046, 0.044, 0.010], [0.014, 0.014, 0.014, 0.013, 0.012, 0.008],
                   [(0, 0.5, -0.8), (0.5, 0.4, -0.7), (0.8, 0.0, -0.5), (0.95, -0.25, -0.1), (0.95, -0.25, 0.2)])
    pk = slab(m, f, (0.072, 1.095), (0.158, 1.125), 0.009, 0.004)
    chest = slab(m, f, (0.105, 1.355), (0.170, 1.378), 0.008, 0.004)
    return np.minimum(np.minimum(hem, col), np.minimum(pk, chest))


def studs(P):
    m = mirror(P)
    d = np.full(len(P), 1e9)
    for x, z in ((0.115, 1.105), (0.138, 1.362), (0.030, 1.06), (0.036, 1.17), (0.046, 1.27)):
        y = front(lambda p: torso(mirror(p)) - 0.036, x, z)
        d = np.minimum(d, ell(m, (x, y - 0.006, z), (0.009, 0.006, 0.009)))
    return d


def front(field, x, z):
    ys = np.linspace(-0.4, 0.0, 700)
    d = field(np.stack([np.full(700, x), ys, np.full(700, z)], axis=1))
    return ys[np.argmax(d < 0)]


def vest(P):
    m = mirror(P)
    d = smax(torso(m) - 0.026 + creases(m, 0.8), np.maximum(1.03 - m[:, 2] - 0.05 * step(0.10, 0.0, m[:, 0]) * step(0, -0.1, m[:, 1]), m[:, 2] - 1.585), 0.01)
    d = smax(d, -split(m, 0.010, 0.095, 1.22, 1.56), 0.01)
    return smax(d, -(0.185 - m[:, 0] + 0.02 * np.abs(m[:, 1])) - 1.0 * step(1.36, 1.30, m[:, 2]), 0.012)


def vest_trim(P):
    m = mirror(P)
    f = lambda p: torso(p) - 0.026  # noqa: E731
    pk = np.minimum(slab(m, f, (0.060, 1.105), (0.135, 1.125), 0.008, 0.004), slab(m, f, (0.080, 1.31), (0.140, 1.328), 0.008, 0.004))
    lie = np.abs(torso(m) - 0.036) - 0.008
    cross = smax(lie, np.abs((P[:, 2] - 1.30) - 0.85 * P[:, 0]) * 0.76 - 0.020, 0.006)
    cross = smax(cross, np.maximum(P[:, 2] - 1.58, 1.0 - P[:, 2]), 0.01)
    return np.minimum(pk, cross)


def skirt(m):
    k = np.clip((1.02 - m[:, 2]) / 0.46, 0, 1)
    rx, ry = 0.205 + 0.095 * k, 0.160 + 0.085 * k
    a = np.arctan2(m[:, 1], m[:, 0])
    r = np.hypot(m[:, 0] / rx, m[:, 1] / ry)
    return (r - 1 + 0.045 * k * np.sin(a * 9 + 2)) * np.minimum(rx, ry)


def coat(P):
    m = mirror(P)
    up = smax(torso(m) - 0.036 + creases(m), np.maximum(0.98 - m[:, 2], m[:, 2] - 1.60), 0.012)
    tail = smax(np.abs(skirt(m)) - 0.011, np.maximum(0.57 - m[:, 2], m[:, 2] - 1.03), 0.008)
    d = smin(up, tail, 0.03)
    d = smax(d, -split(m, 0.020, 0.090, 1.12, 1.55), 0.012)
    return smax(d, -np.maximum(m[:, 0] - 0.020 - 0.11 * np.clip((1.0 - m[:, 2]) / 0.43, 0, 1), m[:, 1] + 0.02), 0.012)


def coat_trim(P):
    m = mirror(P)
    f = lambda p: torso(p) - 0.036  # noqa: E731
    col, _ = blade(m, [(-0.01, 0.120, 1.605), (0.085, 0.095, 1.622), (0.135, 0.0, 1.612), (0.130, -0.105, 1.545), (0.095, -0.168, 1.435), (0.050, -0.182, 1.32)], [0.044, 0.048, 0.052, 0.062, 0.056, 0.012], [0.015] * 5 + [0.009],
                   [(0, 0.5, -0.8), (0.5, 0.4, -0.7), (0.8, 0.0, -0.5), (0.95, -0.25, -0.1), (0.95, -0.25, 0.2)])
    hem = smax(np.abs(skirt(m)) - 0.017, np.abs(m[:, 2] - 0.592) - 0.022, 0.006)
    hem = smax(hem, -np.maximum(m[:, 0] - 0.13, m[:, 1] + 0.02), 0.01)
    pk = smax(np.abs(skirt(m)) - 0.018, np.maximum(np.abs(m[:, 0] - 0.18) - 0.045, np.abs(m[:, 2] - 0.86) - 0.018), 0.006)
    return np.minimum(np.minimum(col, hem), np.minimum(smax(pk, m[:, 1] + 0.02, 0.01), slab(m, f, (0.095, 1.33), (0.160, 1.35), 0.008, 0.004)))


def suit(P):
    m = mirror(P)
    d = smax(torso(m) - 0.012, np.maximum(m[:, 2] - 1.60, 0.86 - m[:, 2]), 0.02) + 0.004 * np.sin(m[:, 2] * 120) * step(1.22, 1.16, m[:, 2]) * step(0.98, 1.02, m[:, 2])
    return smin(d, hoop(m, (0, 0.012, 1.595), (0, 0, 1), 0.105, 0.028, 0.034), 0.03)


def plates(P):
    m = mirror(P)
    chest = smax(torso(m) - 0.050, np.maximum(np.maximum(1.235 - m[:, 2] + 0.25 * m[:, 0], m[:, 2] - 1.555), m[:, 0] - 0.205), 0.02)
    chest = chest + 0.005 * np.exp(-((m[:, 0]) / 0.005) ** 2) + 0.005 * np.exp(-((m[:, 2] - 1.40 - 0.3 * m[:, 0]) / 0.005) ** 2) * step(0, -0.05, m[:, 1])
    belly = smax(torso(m) - 0.032, np.maximum(np.abs(m[:, 2] - 1.155) - 0.050, m[:, 0] - 0.105), 0.012)
    belly = smax(belly, m[:, 1] + 0.02, 0.01)
    side = box(m, (0.205, 0.0, 0.93), (0.028, 0.075, 0.085), 0.02)
    tanks = cap(m, (0.062, 0.245, 1.31), (0.062, 0.245, 1.47), 0.044)
    return np.minimum(np.minimum(chest, belly), np.minimum(side, tanks))


def plates_trim(P):
    m = mirror(P)
    d = smax(torso(m) - 0.030, np.abs(m[:, 2] - 0.985) - 0.030, 0.008)
    d = np.minimum(d, box(m, (0, 0.200, 1.39), (0.115, 0.036, 0.125), 0.018))
    d = np.minimum(d, box(m, (0, -0.165, 0.985), (0.044, 0.018, 0.036), 0.008))
    d = np.minimum(d, smax(torso(m) - 0.058, np.maximum(np.abs(m[:, 0] - 0.115) - 0.012, np.abs(m[:, 2] - 1.52) - 0.05), 0.006))
    for z in (1.33, 1.45):
        d = np.minimum(d, hoop(m, (0.062, 0.245, z), (0, 0, 1), 0.044, 0.008, 0.012))
    return d


def lamp(P):
    m = mirror(P)
    y = front(lambda p: torso(mirror(p)) - 0.050, 0.0, 1.45)
    return np.minimum(box(m, (0, y - 0.002, 1.455), (0.046, 0.010, 0.020), 0.006), ball(m, (0.062, 0.245, 1.515), 0.018))


BB2 = (V(-0.34, -0.30, 0.52), V(0.34, 0.33, 1.72))
UPR = (V(-0.32, -0.28, 0.84), V(0.32, 0.33, 1.72))
wear = {
    "O_jacket": group("O_jacket", [(tee(0.95), *UPR, 0.009, 900, "cloth_shirt"), (jacket, *UPR, 0.0072, 3000, "cloth_top"), (jacket_trim, *UPR, 0.0056, 2600, "cloth_top2"), (belt, *UPR, 0.0065, 900, "leather_belt"), (buckle, *UPR, 0.0045, 260, "brass_buckle"), (studs, *UPR, 0.0036, 420, "brass_buckle")]),
    "O_vest": group("O_vest", [(tee(0.95), *UPR, 0.008, 1500, "cloth_shirt"), (vest, *UPR, 0.0068, 2600, "cloth_top2"), (vest_trim, *UPR, 0.0056, 1300, "leather_belt"), (belt, *UPR, 0.0065, 900, "leather_belt"), (buckle, *UPR, 0.0045, 260, "brass_buckle")]),
    "O_coat": group("O_coat", [(tee(0.95), *UPR, 0.009, 900, "cloth_shirt"), (coat, *BB2, 0.0076, 4200, "cloth_top"), (coat_trim, *BB2, 0.006, 2800, "cloth_top2"), (belt, *UPR, 0.0065, 800, "leather_belt"), (buckle, *UPR, 0.0045, 260, "brass_buckle")]),
    "O_armor": group("O_armor", [(suit, *UPR, 0.0082, 1600, "rubber_suit"), (plates, *UPR, 0.0068, 3200, "paint_plate"), (plates_trim, *UPR, 0.006, 1700, "metal_trim"), (lamp, *UPR, 0.004, 240, "glow_visor")]),
}

ARM = (V(-0.92, -0.20, 0.86), V(0.92, 0.20, 1.68))


def sleeves(P):
    m = mirror(P)
    a = (m - S) @ U
    d = chain(m, [S + V(-0.045, 0, 0.0), S + U * 0.10, S + U * 0.27, E + U * 0.09, W - U * 0.03], [0.092, 0.087, 0.074, 0.071, 0.060], 0.03)
    fold = 0.0065 * np.sin(a * 80 + 3 * noise(m, 10.0)) * (np.exp(-((a - 0.29) / 0.07) ** 2) + 0.5 * np.exp(-((a - 0.46) / 0.05) ** 2))
    return smax(d + fold + 0.004 * noise(m, 15.0), a - 0.515, 0.01)


def cuffs(P):
    m = mirror(P)
    return hoop(m, W - U * 0.034, U, 0.052, 0.016, 0.026)


def hands(P):
    m = mirror(P)
    ax = [PN, U, FWD]
    d = smin(cap(m, W - U * 0.05, W + U * 0.03, 0.040, 0.038), box(m, W + U * 0.075 + PN * 0.006, (0.030, 0.052, 0.054), 0.028, ax), 0.03)
    for k, off in enumerate((-0.039, -0.013, 0.013, 0.038)):
        L = (0.9, 1.04, 1.0, 0.84)[k]
        b = W + U * 0.115 + FWD * off + PN * 0.006
        d = smin(d, chain(m, [b, b + U * 0.036 * L, b + U * 0.064 * L + PN * 0.026, b + U * 0.064 * L + PN * 0.060, b + U * 0.046 * L + PN * 0.078], [0.0185, 0.018, 0.0178, 0.017, 0.0155], 0.006), 0.008)
    t = W + U * 0.050 + FWD * 0.036 + PN * 0.010
    return smin(d, chain(m, [t, t + U * 0.028 + FWD * 0.028 + PN * 0.014, t + U * 0.056 + FWD * 0.024 + PN * 0.042, t + U * 0.062 + FWD * 0.010 + PN * 0.064], [0.024, 0.0215, 0.020, 0.017], 0.01), 0.014)


LEGB = (V(-0.32, -0.34, -0.01), V(0.32, 0.22, 1.06))


def trousers(P):
    m = mirror(P)
    z = m[:, 2]
    leg = chain(m, [(0.098, 0.0, 0.92), (0.122, -0.010, 0.70), KNEE, (0.143, 0.004, 0.30)], [0.118, 0.104, 0.088, 0.086], 0.05)
    d = smin(ell(m, (0, 0.008, 0.95), (0.182, 0.138, 0.13)), leg, 0.05)
    fold = 0.008 * np.sin(z * 86 + 8 * m[:, 1] + 3 * noise(m, 9.0)) * (np.exp(-((z - 0.34) / 0.05) ** 2) + 0.55 * np.exp(-((z - 0.56) / 0.05) ** 2) + 0.35 * np.exp(-((z - 0.86) / 0.05) ** 2))
    seam = 0.0035 * np.exp(-((m[:, 1]) / 0.004) ** 2) * step(0.12, 0.16, m[:, 0])
    return smax(smax(d + fold + seam + 0.004 * noise(m, 15.0), z - 1.01, 0.01), 0.26 - z, 0.01)


def foot(m):
    f = smin(ell(m, (FX, -0.100, 0.075), (0.094, 0.150, 0.080)), ell(m, (FX - 0.002, 0.035, 0.085), (0.078, 0.090, 0.092)), 0.07)
    return smin(f, cap(m, (FX - 0.002, 0.015, 0.12), (FX - 0.004, 0.008, 0.275), 0.078, 0.092), 0.05)


def boots(P):
    m = mirror(P)
    d = smax(smax(foot(m), 0.035 - m[:, 2], 0.008), m[:, 2] - 0.295, 0.01)
    d = d + 0.004 * np.sin(m[:, 2] * 90 + 3 * m[:, 1]) * np.exp(-((m[:, 2] - 0.17) / 0.03) ** 2) + 0.004 * np.exp(-((m[:, 1] + 0.135) / 0.005) ** 2)
    top = hoop(m, (FX - 0.004, 0.008, 0.285), (0, 0.05, 1), 0.092, 0.013, 0.024)
    strap = smax(foot(m) - 0.009, np.abs((m[:, 1] + 0.06) * 0.7 + (m[:, 2] - 0.135) * 0.72) - 0.015, 0.006)
    return np.minimum(np.minimum(d, top), strap)


def soles(P):
    m = mirror(P)
    q = m.copy()
    q[:, 2] = 0.075
    return smax(foot(q) - 0.012, np.abs(m[:, 2] - 0.023) - 0.023, 0.008)


def pauldrons(P):
    m = mirror(P)
    c = S + V(0.028, 0, 0.022)
    d = smax(np.abs(ell(m, c, (0.140, 0.138, 0.118))) - 0.012, c[2] - 0.042 - m[:, 2], 0.012)
    d = d + 0.005 * np.exp(-((m[:, 2] - c[2] - 0.035) / 0.005) ** 2)
    a = (m - E) @ U
    r = np.linalg.norm(m - E - a[:, None] * U, axis=1)
    guard = smax(r - 0.080 + 0.05 * np.maximum(a - 0.14, 0), np.abs(a - 0.135) - 0.072, 0.014)
    return np.minimum(d, guard + 0.005 * np.exp(-((a - 0.135) / 0.005) ** 2))


def pauldron_trim(P):
    m = mirror(P)
    c = S + V(0.028, 0, 0.022)
    d = hoop(m, c + V(0, 0, -0.038), (0, 0, 1), 0.134, 0.012, 0.014)
    return np.minimum(d, np.minimum(hoop(m, E + U * 0.062, U, 0.076, 0.010, 0.013), hoop(m, E + U * 0.208, U, 0.072, 0.010, 0.013)))


def greaves(P):
    m = mirror(P)
    th = smax(cap(m, HIP + V(0.01, -0.01, -0.06), KNEE + V(0, -0.01, 0.14), 0.128, 0.112), m[:, 1] + 0.02, 0.015)
    th = smax(th, np.abs(m[:, 2] - 0.755) - 0.085, 0.015)
    sh = smax(cap(m, KNEE + V(0.004, 0, -0.06), (FX - 0.004, 0.006, 0.30), 0.112, 0.106), np.maximum(m[:, 1] + 0.01, np.abs(m[:, 2] - 0.375) - 0.080), 0.015)
    return np.minimum(th, sh) + 0.004 * np.exp(-((m[:, 0] - 0.14) / 0.005) ** 2)


def knee_trim(P):
    m = mirror(P)
    d = smax(ell(m, KNEE + V(0, -0.055, 0.02), (0.078, 0.068, 0.078)), -ball(m, KNEE, 0.075), 0.01)
    return np.minimum(d, hoop(m, KNEE + V(0, 0, 0.02), (0, 0, 1), 0.096, 0.008, 0.016))


limbs = {"B_sleeves": group("B_sleeves", [(sleeves, *ARM, 0.0075, 2000, "cloth_top"), (cuffs, *ARM, 0.006, 800, "cloth_top2")]), "B_hands": rename(solid("B_hands", hands, *ARM, 0.0054, 3000, "skin_hand"), "B_hands"),
         "B_legs": rename(solid("B_legs", trousers, *LEGB, 0.0088, 2800, "canvas_pants"), "B_legs"), "B_boots": group("B_boots", [(boots, *LEGB, 0.0066, 2600, "leather_boots"), (soles, *LEGB, 0.0062, 1100, "rubber_sole")]),
         "A_arms": group("A_arms", [(pauldrons, *ARM, 0.0068, 2200, "paint_plate"), (pauldron_trim, *ARM, 0.0058, 1200, "metal_trim")]), "A_legs": group("A_legs", [(greaves, *LEGB, 0.0068, 1700, "paint_plate"), (knee_trim, *LEGB, 0.006, 1000, "metal_trim")])}

# ------------------------------------------------------------ cartoon proportions: big heads and hands
NECK = V(0, 0.005, 1.665)


def swell(ob, about, k, then=0.0):
    co = points(ob)
    set_points(ob, about + (co - about) * k + then)
    if ob.data.shape_keys:
        for kb in ob.data.shape_keys.key_blocks:
            c = np.zeros(len(co) * 3, dtype=np.float32)
            kb.data.foreach_get("co", c)
            c = about + (c.reshape(-1, 3) - about) * k + then
            kb.data.foreach_set("co", c.astype(np.float32).ravel())


for n_ in ("H_beard", "H_tash"):
    keyed(hairs[n_], faces_of(points(hairs[n_])))
for o in [head, brows, teeth_ob, lids[1], lids[-1]] + eye_obs + list(hairs.values()) + list(hats.values()) + list(extras.values()):
    swell(o, NECK, 1.2, V(0, 0, -0.052))
eye_c = {s: NECK + (eye_c[s] - NECK) * 1.2 + V(0, 0, -0.052) for s in (1, -1)}
co = points(limbs["B_hands"])
side_ = np.where(co[:, 0] > 0, 1.0, -1.0)
wr = np.stack([W[0] * side_, np.full(len(co), W[1]), np.full(len(co), W[2])], axis=1)
set_points(limbs["B_hands"], wr + (co - wr) * 1.16)

# ------------------------------------------------------------ skeleton and weights
SHV = {s: Vector((S[0] * s, 0, S[2])) for s in (1, -1)}


def at(v, s):
    return Vector((v[0] * s, v[1], v[2]))


bones = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"), ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"),
         ("neck", (0, 0, 1.58), (0, 0, 1.7), "chest"), ("head", (0, 0, 1.7), (0, 0, 2.12), "neck")]
for s in (1, -1):
    bones.append((sn("lid", s), tuple(eye_c[s]), tuple(eye_c[s] + V(0, -0.1, 0)), "head"))
for s in (1, -1):
    H_ = W + U * 0.14
    bones += [(sn("upper_arm", s), tuple(at(S, s)), tuple(at(E, s)), "chest"), (sn("forearm", s), tuple(at(E, s)), tuple(at(W, s)), sn("upper_arm", s)), (sn("hand", s), tuple(at(W, s)), tuple(at(H_, s)), sn("forearm", s)),
              (sn("thigh", s), tuple(at(HIP, s)), tuple(at(KNEE, s)), "hips"), (sn("shin", s), tuple(at(KNEE, s)), tuple(at(ANKLE, s)), sn("thigh", s)), (sn("foot", s), tuple(at(ANKLE, s)), tuple(at(TOE, s)), sn("shin", s))]
ao = make_armature("PersonRig", bones)
BN = {b[0]: (Vector(b[1]), Vector(b[2])) for b in bones}


def segs(*n):
    return [(k, BN[k][0], BN[k][1]) for k in n]


def norm(w_):
    t = sum(w_.values())
    return {k: v / t for k, v in w_.items()}


def one(b):
    return lambda p: {b: 1.0}


def by_side(fn):
    made = {1: fn(1), -1: fn(-1)}
    return lambda p: made[1 if p.x > 0 else -1](p)


def w_torso(p):
    w_ = norm(chain_weights(p, segs("hips", "spine", "chest"), 4.0))
    if p.z < 0.90:
        k = smoothstep(0.90, 0.58, p.z) * 0.85
        w_ = {b: x * (1 - k) for b, x in w_.items()}
        r = smoothstep(-0.12, 0.12, p.x)
        w_["thigh_r"], w_["thigh_l"] = k * r, k * (1 - r)
    return w_


def w_head(p):
    k = smoothstep(1.76, 1.62, p.z) if abs(p.x) < 0.12 and p.y > -0.12 else 0.0
    return {"head": 1 - k, "neck": k}


def w_leg(p):
    s = 1 if p.x > 0 else -1
    w_ = norm(chain_weights(p, segs(sn("thigh", s), sn("shin", s)) + [("hips", Vector((0, 0, 0.98)), Vector((0.07 * s, 0, 1.03)))], 6.0))
    k = smoothstep(0.05, 0.0, abs(p.x)) * 0.5
    if k > 0 and p.z > 0.7:
        t = w_.get(sn("thigh", s), 0)
        w_[sn("thigh", s)], w_[sn("thigh", -s)] = t * (1 - k), t * k
    return w_


def w_boot(s):
    def f(p):
        k = smoothstep(0.12, 0.20, p.z)
        return {sn("shin", s): k, sn("foot", s): 1 - k}
    return f


def w_hand(s):
    u, wr = Vector((U[0] * s, 0, U[2])), at(W, s)

    def f(p):
        k = smoothstep(-0.03, 0.02, (p - wr).dot(u))
        return {sn("hand", s): k, sn("forearm", s): 1 - k}
    return f


skin(head, ao, w_head)
for o in [teeth_ob, brows] + eye_obs + list(hats.values()) + list(extras.values()) + [hairs[k] for k in hairs if k != "H_long"]:
    skin(o, ao, one("head"))
skin(hairs["H_long"], ao, lambda p: {"head": smoothstep(1.55, 1.82, p.z), "neck": 1 - smoothstep(1.55, 1.82, p.z)})
for s in (1, -1):
    skin(lids[s], ao, one(sn("lid", s)))
for o in wear.values():
    skin(o, ao, w_torso)
skin(limbs["B_sleeves"], ao, by_side(lambda s: lambda p: norm(chain_weights(p, segs("chest", sn("upper_arm", s), sn("forearm", s)), 6.0))))
skin(limbs["B_hands"], ao, by_side(w_hand))
skin(limbs["B_legs"], ao, w_leg)
skin(limbs["B_boots"], ao, by_side(w_boot))
skin(limbs["A_arms"], ao, by_side(lambda s: lambda p: {sn("upper_arm", s): 1.0} if (p - SHV[s]).length < 0.24 else {sn("forearm", s): 1.0}))
skin(limbs["A_legs"], ao, by_side(lambda s: lambda p: {sn("thigh", s): 1.0} if p.z > 0.63 else {sn("shin", s): 1.0}))

eyes = join(eye_obs, "P_eyes")
lid = join([lids[1], lids[-1]], "P_lids")
rename(brows, "P_brows")
everyone = [head, lid, eyes, brows, teeth_ob] + list(hairs.values()) + list(hats.values()) + list(extras.values()) + list(wear.values()) + list(limbs.values())

# outfits come round-bellied or lean
for o in wear.values():
    p = points(o)
    g = np.exp(-((p[:, 2] - 1.12) / 0.20) ** 2)
    fat = p + np.stack([p[:, 0] * 0.24, np.where(p[:, 1] < 0, p[:, 1] * 0.42, p[:, 1] * 0.14), np.zeros(len(p))], axis=1) * g[:, None]
    thin = p - np.stack([p[:, 0], p[:, 1], np.zeros(len(p))], axis=1) * 0.12 * np.exp(-((p[:, 2] - 1.12) / 0.24) ** 2)[:, None]
    keyed(o, {"stout": fat, "slim": thin})

# ------------------------------------------------------------ shading, with only the plain figure showing so that alternatives do not shade each other
base = [head, lid, eyes, brows, teeth_ob, wear["O_jacket"], limbs["B_sleeves"], limbs["B_hands"], limbs["B_legs"], limbs["B_boots"]]
for o in everyone:
    o.hide_render = o not in base
bake_ao(base, samples=20, distance=0.2)
for o in everyone:
    if o in base:
        continue
    for q in everyone:
        q.hide_render = not (q is o or (q in base and q is not wear["O_jacket"]))
    bake_ao([o], samples=14, distance=0.2)
for o in everyone:
    o.hide_render = False
    p = points(o)
    stub = np.zeros(len(p))
    if o is head:
        q = NECK + (p + V(0, 0, 0.052) - NECK) / 1.2 - HC
        a = np.arctan2(np.abs(q[:, 0]), -q[:, 1])
        stub = step(-0.045, -0.085, q[:, 2] - 0.10 * step(0.5, 1.2, a)) * step(1.7, 1.4, a) * step(-0.20, -0.16, q[:, 2])
    sculpt.colour(o, sculpt.read_ao(o), np.array(edge_mask(o.data)) * 0.62 if o is not eyes else np.zeros(len(p)), stub)
    if o is not eyes:
        sculpt.rest_uv(o)
    o.parent = ao
    o.matrix_parent_inverse = Matrix.Identity(4)

if PREV:
    os.makedirs(PREV, exist_ok=True)
    looks = {"a": [hairs["H_short"], wear["O_jacket"], hairs["H_beard"]], "b": [hairs["H_bun"], wear["O_coat"], hats["T_goggles"]], "c": [hairs["H_long"], wear["O_vest"], extras["X_ears"]],
             "d": [hats["T_helmet"], wear["O_armor"], limbs["A_arms"], limbs["A_legs"]], "e": [extras["X_frill"], wear["O_jacket"], hairs["H_tash"]], "f": [hairs["H_curly"], wear["O_vest"], extras["X_horns"]]}
    alts = list(hairs.values()) + list(hats.values()) + list(extras.values()) + list(wear.values()) + [limbs["A_arms"], limbs["A_legs"]]
    for n_, on in looks.items():
        for o in alts:
            o.hide_render = o not in on
        for o in (head, lid, eyes, brows, teeth_ob):
            o.hide_render = hats["T_helmet"] in on
        preview(os.path.join(PREV, "person_%s.png" % n_), target=Vector((0, 0, 1.05)), yaw=-26, dist=4.4, res=(420, 560))
        if n_ != "d":
            preview(os.path.join(PREV, "face_%s.png" % n_), target=Vector((0, 0, 1.92)), yaw=-22, dist=1.7, height=-0.05, res=(420, 420))
export(os.path.join(OUT, "person.glb"), [ao] + everyone)
print("PERSON DONE", sum(len(o.data.polygons) for o in everyone), {o.name: len(o.data.polygons) for o in everyone})
