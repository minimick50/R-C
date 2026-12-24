"""Builds everybody who is not Jax (assets/models/person.glb): one skeleton, the same as his so that his clips fit, and two heads, hair,
beards, hats, outfits and off-world features as separate skinned meshes, which scripts/player/person_rig.gd switches on and off.

people_head.py is the faces, people_hair.py the hair, people_wear.py the clothes and figures, people_hats.py the hats and horns.

Run:  python person.py <out_dir>      (needs bpy, numpy and scikit-image; about four minutes on four cores)
"""
import os
import sys
import time

import bpy  # noqa: F401  (must come before mathutils)
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import people_hair as A  # noqa: E402
import people_hats as T  # noqa: E402
import people_head as H  # noqa: E402
import people_wear as W  # noqa: E402
import sculpt  # noqa: E402
from people_head import EYE, EYE_R, HC, MW  # noqa: E402
from people_wear import ANKLE, E, HIP, KNEE, S, TOE, U  # noqa: E402
from sculpt import V, mirror, points, solid, step  # noqa: E402

OUT = sys.argv[1]
began = time.time()
reset()
for n, c, r, m in [("skin_face", (0.72, 0.42, 0.28), 0.5, 0), ("hair_main", (0.12, 0.06, 0.03), 0.6, 0), ("hair_brow", (0.12, 0.06, 0.03), 0.6, 0), ("lash", (0.02, 0.012, 0.01), 0.6, 0),
                   ("cloth_top", (0.10, 0.22, 0.42), 0.85, 0), ("cloth_top2", (0.05, 0.10, 0.2), 0.85, 0), ("cloth_shirt", (0.6, 0.55, 0.45), 0.9, 0), ("canvas_pants", (0.07, 0.07, 0.10), 0.9, 0),
                   ("leather_boots", (0.10, 0.05, 0.03), 0.55, 0), ("leather_belt", (0.12, 0.06, 0.03), 0.6, 0), ("skin_hand", (0.72, 0.42, 0.28), 0.5, 0), ("eye", (0.95, 0.95, 0.92), 0.15, 0),
                   ("enamel_teeth", (0.95, 0.93, 0.88), 0.2, 0), ("enamel_mouth", (0.2, 0.03, 0.03), 0.5, 0), ("brass_buckle", (0.6, 0.4, 0.12), 0.3, 0.9), ("cloth_hat", (0.2, 0.14, 0.07), 0.9, 0),
                   ("paint_plate", (0.85, 0.5, 0.04), 0.42, 0.2), ("metal_trim", (0.12, 0.13, 0.15), 0.4, 0.8), ("rubber_suit", (0.03, 0.03, 0.04), 0.8, 0), ("glow_visor", (1.0, 0.5, 0.15), 0.2, 0),
                   ("lens_goggle", (0.8, 0.3, 0.05), 0.1, 0.1), ("rubber_sole", (0.02, 0.02, 0.02), 0.8, 0), ("bone_horn", (0.6, 0.5, 0.35), 0.5, 0)]:
    material(n, c, r, m, 3.0 if n.startswith("glow") else 0.0)


def sn(b, s):
    return b + ("_r" if s > 0 else "_l")


def say(what):
    print("[%4.0f s] %s" % (time.time() - began, what), flush=True)


# ------------------------------------------------------------ everything is skinned first, one shape per core
FACE = (HC + V(-0.20, -0.21, -0.32), HC + V(0.20, 0.22, 0.24))
KITS = {**W.OUTFITS, **W.LIMBS, **T.HATS, **T.EXTRAS}
sculpt.ahead({**{"P_head%s" % k: (H.face_open(f), *FACE, 0.0037) for k, f in (("", 0.0), ("f", 1.0))},
              **{n_: (f_, *A.BOX, cell) for n_, (f_, _, cell) in A.STYLES.items()},
              **{"%s_%d" % (n_, i): (p[0], *p[1], p[2]) for n_, ps in KITS.items() for i, p in enumerate(ps)}})
say("skinned")


def rename(ob, name):
    ob.name = name
    ob.data.name = name
    return ob


def set_points(ob, co):
    ob.data.vertices.foreach_set("co", co.astype(np.float32).ravel())
    ob.data.update()


def keyed(ob, shapes):
    """shapes: {name: coordinates}. The object's own coordinates become the resting shape."""
    if ob.data.shape_keys is None:
        ob.shape_key_add(name="Basis")
    for n_, co in shapes.items():
        k = ob.shape_key_add(name=n_)
        k.value = 0.0
        k.data.foreach_set("co", co.astype(np.float32).ravel())


def kit(n_):
    obs = [solid("%s_%d" % (n_, i), p[0], *p[1], p[2], p[3], p[4]) for i, p in enumerate(KITS[n_])]
    return join(obs, n_) if len(obs) > 1 else rename(obs[0], n_)


# ------------------------------------------------------------ heads
heads, blushes = {}, {}


def lip_mask(q):
    z = q[:, 2] - H.lips(np.minimum(np.abs(q[:, 0]), 0.066))
    end = np.clip(1 - (np.abs(q[:, 0]) / (MW + 0.002)) ** 2, 0, 1) ** 0.5
    return step(0.0165 * end + 0.001, 0.0120 * end, z) * step(-0.0200 * end - 0.001, -0.0150 * end, z) * step(MW + 0.004, MW - 0.004, np.abs(q[:, 0])) * step(-0.06, -0.09, q[:, 1])


for k_, f in (("", 0.0), ("f", 1.0)):
    head = solid("P_head" + k_, H.face_open(f), *FACE, 0.0037, 7600, "skin_face")
    P0 = points(head)
    w = H.jaw_w(P0)
    ang = H.MO * H.spread(P0[:, 0] - HC[0]) * w
    shut = H.turn(P0 - HC, -ang * 1.03) + HC
    q = shut - HC
    inside = -H.face(q, f) - 0.0070
    zone = (np.abs(q[:, 0]) < MW + 0.004) & (q[:, 1] < -0.04) & (np.abs(q[:, 2] - H.lips(np.minimum(np.abs(q[:, 0]), 0.066))) < 0.045)
    head.data.materials.append(bpy.data.materials["enamel_mouth"])
    for poly in head.data.polygons:
        v = list(poly.vertices)
        if zone[v].all() and inside[v].mean() > 0:
            poly.material_index = 1
    set_points(head, shut)
    keys = {n_: H.morph(shut, f, {n_: 1.0}) for n_ in H.SHAPES}
    keys["smile"] = H.smile(shut)
    keys["talk"] = H.turn(P0 - HC, -ang * 0.12) + HC
    keyed(head, keys)
    heads[k_] = head
    m = mirror(q)
    cheek = np.exp(-(((m[:, 0] - 0.082) / 0.034) ** 2 + ((m[:, 2] + 0.042) / 0.026) ** 2)) * step(-0.03, -0.07, m[:, 1])
    tip = np.exp(-((m[:, 0] / 0.020) ** 2 + ((m[:, 2] + 0.044) / 0.018) ** 2)) * step(-0.13, -0.155, m[:, 1])
    ear = step(0.142, 0.158, m[:, 0])
    a = np.arctan2(m[:, 0], -m[:, 1])
    lip = lip_mask(q)
    stub = step(-0.050, -0.088, q[:, 2] - 0.10 * step(0.5, 1.2, a)) * step(1.7, 1.4, a) * step(-0.205, -0.170, q[:, 2]) * (1 - lip)
    blushes[head.name] = (np.maximum(lip, np.maximum(0.30 * cheek, np.maximum(0.22 * tip, 0.25 * ear))), stub)
say("heads")

eye_c = {s: HC + V(EYE[0] * s, EYE[1], EYE[2]) for s in (1, -1)}
eye_obs = []
for s in (1, -1):
    look = V(0.05 * s, -1.0, 0.0)
    look /= np.linalg.norm(look)
    right = np.cross(look, V(0, 0, 1))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=22, ring_count=14, radius=EYE_R * 0.985, location=tuple(eye_c[s]))
    ob = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.materials.clear()
    ob.data.materials.append(bpy.data.materials["eye"])
    d = (points(ob) - eye_c[s]) / EYE_R
    fw, x, y = d @ look, d @ right, d[:, 2]
    r = np.maximum(np.hypot(x, y), 1e-6)
    x, y = np.where(fw < 0, x / r * (2 - r), x), np.where(fw < 0, y / r * (2 - r), y)
    sculpt.set_uv(ob, np.stack([x * 0.25 + 0.5, y * 0.25 + 0.5], axis=1))
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    eye_obs.append(ob)
lids = {s: solid(sn("lid", s), H.lid(s)[0], eye_c[s] - 0.064, eye_c[s] + 0.064, 0.0034, 420, "skin_face", False) for s in (1, -1)}
LASH = (HC + V(-0.14, -0.17, -0.01), HC + V(0.14, -0.03, 0.09))
BROW = (HC + V(-0.14, -0.19, 0.04), HC + V(0.14, -0.07, 0.12))
lashes = [solid("P_lash" + k_, H.lash(f), *LASH, 0.0022, 620, "lash", False) for k_, f in (("", 0.0), ("f", 1.0))]
brows = [solid("P_brows" + k_, H.brows(f), *BROW, 0.0032, 520, "hair_brow") for k_, f in (("", 0.0), ("f", 1.0))]
for k_, f, ob in (("", 0.0, brows[0]), ("f", 1.0, brows[1])):
    p = points(ob)
    x = np.abs(p[:, 0] - HC[0])
    cross_, up_ = p.copy(), p.copy()
    cross_[:, 2] -= 0.014 * step(0.09, 0.015, x) - 0.003
    up_[:, 2] += 0.013 * np.exp(-((x - 0.060) / 0.040) ** 2) + 0.004
    keyed(ob, {"cross": cross_, "raise": up_})
teeth_ob = solid("P_mouth", H.teeth, HC + V(-0.06, -0.14, -0.13), HC + V(0.06, -0.07, -0.07), 0.0026, 420, "enamel_teeth")

hairs = {n_: solid(n_, f_, *A.BOX, cell, tris, "hair_main") for n_, (f_, tris, cell) in A.STYLES.items()}
for n_ in ("H_beard", "H_tash", "H_goatee"):
    p = points(hairs[n_])
    keyed(hairs[n_], {k_: H.morph(p, 0.0, {k_: 1.0}) for k_ in ("wide", "long", "jaw", "soft")})
hats = {n_: kit(n_) for n_ in T.HATS}
extras = {n_: kit(n_) for n_ in T.EXTRAS}
say("hair and hats")
wear = {n_: kit(n_) for n_ in W.OUTFITS}
limbs = {n_: kit(n_) for n_ in W.LIMBS}
say("clothes")

# ------------------------------------------------------------ cartoon proportions: rather big heads and hands
NECK = V(0, 0.005, 1.665)
BIG, LIFT = 1.13, V(0, 0, -0.026)


def swell(ob, about, k, then=0.0):
    co = points(ob)
    set_points(ob, about + (co - about) * k + then)
    if ob.data.shape_keys:
        for kb in ob.data.shape_keys.key_blocks:
            c = np.zeros(len(co) * 3, dtype=np.float32)
            kb.data.foreach_get("co", c)
            c = about + (c.reshape(-1, 3) - about) * k + then
            kb.data.foreach_set("co", c.astype(np.float32).ravel())


on_head = list(heads.values()) + brows + lashes + [teeth_ob, lids[1], lids[-1]] + eye_obs + list(hairs.values()) + list(hats.values()) + list(extras.values())
for o in on_head:
    swell(o, NECK, BIG, LIFT)
eye_c = {s: NECK + (eye_c[s] - NECK) * BIG + LIFT for s in (1, -1)}
co = points(limbs["B_hands"])
side_ = np.where(co[:, 0] > 0, 1.0, -1.0)
wr = np.stack([W.W[0] * side_, np.full(len(co), W.W[1]), np.full(len(co), W.W[2])], axis=1)
set_points(limbs["B_hands"], wr + (co - wr) * 1.12)

# ------------------------------------------------------------ skeleton and weights
SHV = {s: Vector((S[0] * s, 0, S[2])) for s in (1, -1)}


def at(v, s):
    return Vector((v[0] * s, v[1], v[2]))


bones = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"), ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"),
         ("neck", (0, 0, 1.58), (0, 0, 1.7), "chest"), ("head", (0, 0, 1.7), (0, 0, 2.12), "neck")]
for s in (1, -1):
    bones.append((sn("lid", s), tuple(eye_c[s]), tuple(eye_c[s] + V(0, -0.1, 0)), "head"))
for s in (1, -1):
    H_ = W.W + U * 0.14
    bones += [(sn("upper_arm", s), tuple(at(S, s)), tuple(at(E, s)), "chest"), (sn("forearm", s), tuple(at(E, s)), tuple(at(W.W, s)), sn("upper_arm", s)),
              (sn("hand", s), tuple(at(W.W, s)), tuple(at(H_, s)), sn("forearm", s)),
              (sn("thigh", s), tuple(at(HIP, s)), tuple(at(KNEE, s)), "hips"), (sn("shin", s), tuple(at(KNEE, s)), tuple(at(ANKLE, s)), sn("thigh", s)),
              (sn("foot", s), tuple(at(ANKLE, s)), tuple(at(TOE, s)), sn("shin", s))]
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
    k = smoothstep(1.705, 1.590, p.z) if p.y > -0.095 else 0.0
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
    u, wr = Vector((U[0] * s, 0, U[2])), at(W.W, s)

    def f(p):
        k = smoothstep(-0.03, 0.02, (p - wr).dot(u))
        return {sn("hand", s): k, sn("forearm", s): 1 - k}
    return f


for o in heads.values():
    skin(o, ao, w_head)
LOOSE = ("H_long", "H_braid", "H_tuck", "H_beard")
for o in [teeth_ob] + brows + lashes + eye_obs + list(hats.values()) + list(extras.values()) + [hairs[k] for k in hairs if k not in LOOSE]:
    skin(o, ao, one("head"))


def w_loose(p):
    k = smoothstep(1.80, 1.52, p.z)
    c = smoothstep(1.58, 1.42, p.z) * 0.75
    return {"head": 1 - k, "neck": k * (1 - c), "chest": k * c}


for n_ in LOOSE:
    skin(hairs[n_], ao, w_loose if n_ != "H_beard" else one("head"))
for s in (1, -1):
    skin(lids[s], ao, one(sn("lid", s)))
for o in wear.values():
    skin(o, ao, w_torso)


def w_sleeve(s):
    """The end inside the coat stays with the chest, so that nothing rides up when the arm comes down."""
    u, sh = Vector((U[0] * s, 0, U[2])), SHV[s]

    def f(p):
        k = smoothstep(-0.075, 0.085, (p - sh).dot(u))
        w_ = norm(chain_weights(p, segs(sn("upper_arm", s), sn("forearm", s)), 6.0))
        return {**{b: x * k for b, x in w_.items()}, "chest": 1 - k}
    return f


skin(limbs["B_sleeves"], ao, by_side(w_sleeve))
skin(limbs["B_hands"], ao, by_side(w_hand))
skin(limbs["B_legs"], ao, w_leg)
skin(limbs["B_boots"], ao, by_side(w_boot))
skin(limbs["A_arms"], ao, by_side(lambda s: lambda p: {sn("upper_arm", s): 1.0} if (p - SHV[s]).length < 0.24 else {sn("forearm", s): 1.0}))
skin(limbs["A_legs"], ao, by_side(lambda s: lambda p: {sn("thigh", s): 1.0} if p.z > 0.63 else {sn("shin", s): 1.0}))

eyes = join(eye_obs, "P_eyes")
lid = join([lids[1], lids[-1]], "P_lids")
everyone = list(heads.values()) + [lid, eyes, teeth_ob] + brows + lashes + list(hairs.values()) + list(hats.values()) + list(extras.values()) + list(wear.values()) + list(limbs.values())

# figures: round-bellied, lean, and a woman's
for o in wear.values():
    p = points(o)
    keyed(o, {"stout": W.stout(p), "slim": W.slim(p), "femme": W.femme(p, "body")})
keyed(limbs["B_sleeves"], {"femme": W.femme(points(limbs["B_sleeves"]), "arms")})
keyed(limbs["B_legs"], {"femme": W.femme(points(limbs["B_legs"]), "legs")})
say("dressed")

# ------------------------------------------------------------ shading, with only the plain figure showing so that alternatives do not shade each other
base = [heads[""], lid, eyes, brows[0], teeth_ob, wear["O_jacket"], limbs["B_sleeves"], limbs["B_hands"], limbs["B_legs"], limbs["B_boots"]]
for o in everyone:
    o.hide_render = o not in base
bake_ao(base, samples=18, distance=0.18)
for o in everyone:
    if o in base or o in lashes:
        continue
    for q in everyone:
        q.hide_render = not (q is o or (q in base and q is not wear["O_jacket"] and not (q is heads[""] and o is heads["f"])))
    bake_ao([o], samples=12, distance=0.18)
for o in everyone:
    o.hide_render = False
    n_ = len(o.data.vertices)
    blush, stub = blushes.get(o.name, (np.zeros(n_), np.zeros(n_)))
    shade = sculpt.read_ao(o) if o not in lashes else np.ones(n_)
    if o is limbs["B_sleeves"]:
        shade = np.maximum(shade, 0.92 * step(0.10, 0.02, (mirror(points(o)) - S) @ U))
    sculpt.colour(o, shade, np.array(edge_mask(o.data)) * 0.62 if o is not eyes and o not in lashes else np.zeros(n_), stub, 1.0 - blush)
    if o is not eyes:
        sculpt.rest_uv(o)
    o.parent = ao
    o.matrix_parent_inverse = Matrix.Identity(4)
export(os.path.join(OUT, "person.glb"), [ao] + everyone)
say("PERSON DONE %d triangles" % sum(len(o.data.polygons) for o in everyone))
print({o.name: len(o.data.polygons) for o in everyone})
