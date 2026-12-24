"""Builds Jax: a skinned, animated glTF for Godot (assets/models/jax.glb) plus his Gust Glider (assets/models/glider.glb).
His head is sculpted in jax_head.py and his clothes and gear in jax_body.py; this file gives him a skeleton and his moves.

Run:  python jax.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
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


LEG = {}
for s in (1, -1):
    LEG[s] = (Vector((0.12 * s, 0.0, 0.92)), Vector((0.15 * s, -0.02, 0.52)), Vector((0.185 * s, 0.01, 0.15)), Vector((0.19 * s, -0.24, 0.05)))


def side_name(base, s):
    return base + ("_r" if s > 0 else "_l")


# ------------------------------------------------------------ the sculpted parts
import numpy as np  # noqa: E402
import sculpt  # noqa: E402
import jax_head  # noqa: E402
import jax_body  # noqa: E402

head = jax_head.build()
eyeballs = jax_head.eyes()
lids = jax_head.lids()
crest_long = jax_head.long_fins()
piece = jax_body.build()
eye_info = {s: Vector(lids[s][1]) for s in (1, -1)}

# Lashes (an optional style part)
lash_parts = []
for s in (1, -1):
    c = eye_info[s]
    for k in range(3):
        a = math.radians(38 + k * 24)
        out = Vector((s * math.cos(a), -0.55, math.sin(a))).normalized()
        base = c + out * (jax_head.EYE_R + 0.006)
        pts = [base + (Vector((s * math.cos(a), -0.25, math.sin(a))) * 0.055 + Vector((s * 0.014, 0, 0)) * t) * t for t in [i / 5 for i in range(6)]]
        rad = [(0.009 * (1 - t) + 0.002, 0.006 * (1 - t) + 0.0015) for t in [i / 5 for i in range(6)]]
        lash_parts.append((*tube(pts, rad, 6), "dark"))
lashes = make_obj("Jax_lashes", *merge(*lash_parts), subdiv=0)


PALM = {s: arm_pts(s)[2] + arm_dir(s) * 0.1 + Vector((arm_dir(s).z, 0, -arm_dir(s).x)) * s * 0.035 for s in (1, -1)}

# ------------------------------------------------------------ armature
bones = [("hips", (0, 0, 0.95), (0, 0, 1.08), None), ("spine", (0, 0, 1.08), (0, 0, 1.28), "hips"),
         ("chest", (0, 0, 1.28), (0, 0, 1.58), "spine"), ("neck", (0, 0, 1.58), (0, 0, 1.7), "chest"),
         ("head", (0, 0, 1.7), (0, 0, 2.12), "neck"), ("crest", (0, 0.10, 2.10), (0, 0.34, 2.20), "head"),
         ("crest_tip", (0, 0.34, 2.20), (0, 0.56, 2.22), "crest"), ("pack", (0, 0.285, 1.12), (0, 0.285, 1.5), "chest")]
for s in (1, -1):
    c = eye_info[s]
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


def normalise(w):
    t = sum(w.values())
    return {k: v / t for k, v in w.items()} if t > 0 else w


def one(bone):
    return lambda p: {bone: 1.0}


def by_side(fn):
    made = {1: fn(1), -1: fn(-1)}
    return lambda p: made[1 if p.x > 0 else -1](p)


def w_torso(p):
    return chain_weights(p, segs("hips", "spine", "chest"), 4.0)


def w_head(p):
    """The head is rigid, its fins trail, and the throat blends down into the neck."""
    q = p - Vector((0, -0.01, 1.93))
    if q.z < -0.10 and q.y > -0.16 and abs(q.x) < 0.16:
        k = smoothstep(-0.12, -0.26, q.z)
        return {"head": 1 - k, "neck": k}
    k = smoothstep(0.17, 0.42, q.y) * smoothstep(-0.2, -0.02, q.z)
    t = smoothstep(0.34, 0.6, q.y)
    return {"head": 1 - k, "crest": k * (1 - t), "crest_tip": k * t}


def w_long(p):
    k = smoothstep(0.16, 0.34, p.y)
    t = smoothstep(0.34, 0.62, p.y)
    return {"head": 1 - k, "crest": k * (1 - t), "crest_tip": k * t}


def w_coat(s):
    ch = segs("spine", "chest", side_name("upper_arm", s))
    return lambda p: normalise(chain_weights(p, ch, 5.0))


def w_arm(s):
    ch = segs(side_name("upper_arm", s), side_name("forearm", s), side_name("hand", s))
    u, w = arm_dir(s), arm_pts(s)[2]

    def f(p):
        a = (p - w).dot(u)
        if a > 0.02:
            return {side_name("hand", s): 1.0}
        return normalise(chain_weights(p, ch, 6.0))
    return f


def w_glove(s):
    u, w = arm_dir(s), arm_pts(s)[2]

    def f(p):
        k = smoothstep(-0.055, 0.02, (p - w).dot(u))
        return {side_name("hand", s): k, side_name("forearm", s): 1 - k}
    return f


def w_leg(s):
    ch = segs(side_name("thigh", s), side_name("shin", s))
    ch.append(("hips", Vector((0, 0, 0.98)), Vector((0.08 * s, 0, 1.04))))
    return lambda p: normalise(chain_weights(p, ch, 6.0))


def w_pants(p):
    s = 1 if p.x > 0 else -1
    w = normalise(chain_weights(p, segs(side_name("thigh", s), side_name("shin", s)) + [("hips", Vector((0, 0, 0.98)), Vector((0.08 * s, 0, 1.04)))], 6.0))
    k = smoothstep(0.05, 0.0, abs(p.x)) * 0.5
    if k > 0 and p.z > 0.7:
        t = side_name("thigh", s)
        o = side_name("thigh", -s)
        w[o] = w.get(t, 0) * k
        w[t] = w.get(t, 0) * (1 - k)
    return w


def w_belt(p):
    return {"hips": 1.0} if p.z > 0.86 else w_leg(1 if p.x > 0 else -1)(p)


def w_boot(s):
    def f(p):
        k = smoothstep(0.17, 0.27, p.z)
        return {side_name("shin", s): k, side_name("foot", s): 1 - k}
    return f


def w_lights(p):
    return w_torso(p) if p.z > 0.8 else {side_name("shin", 1 if p.x > 0 else -1): 1.0}


def w_knee(s):
    def f(p):
        k = smoothstep(0.46, 0.60, p.z) * 0.5
        return {side_name("shin", s): 1 - k, side_name("thigh", s): k}
    return f


WEIGHTS = {
    "shirt": w_torso, "jacket": by_side(w_coat), "hem": w_torso, "pockets": w_torso, "collar": lambda p: normalise(chain_weights(p, segs("chest", "neck"), 4.0)) if p.y > -0.05 else {"chest": 1.0},
    "cuffs": by_side(lambda s: one(side_name("upper_arm", s))), "bare": by_side(w_arm), "gloves": by_side(w_glove), "glove_trim": by_side(w_glove), "pants": w_pants,
    "belt": w_belt, "harness": w_torso, "chest": w_torso, "lights": w_lights, "knees": by_side(w_knee), "knee_straps": by_side(w_leg), "boots": by_side(w_boot),
    "boot_metal": by_side(w_boot), "boot_straps": by_side(w_boot), "buckles": lambda p: w_belt(p) if p.z > 0.6 else by_side(w_boot)(p), "soles": by_side(lambda s: one(side_name("foot", s))),
    "sole_glow": by_side(lambda s: one(side_name("foot", s))), "pack_case": one("pack"), "pack_metal": one("pack"), "pack_dark": one("pack"), "pack_glow": one("pack"),
    "bracer": one("forearm_l"), "bracer_glow": one("forearm_l"),
}
skin(head, ao, w_head)
for ob in eyeballs + [lashes]:
    skin(ob, ao, one("head"))
skin(crest_long, ao, w_long)
for s in (1, -1):
    skin(lids[s][0], ao, one(side_name("lid", s)))
for n, ob in piece.items():
    skin(ob, ao, WEIGHTS[n])

# ------------------------------------------------------------ shading and colour data for the game's shaders
soft = [head, crest_long, lashes] + eyeballs + [lids[1][0], lids[-1][0]]
for o in (crest_long, lashes):
    o.hide_render = True
bake_ao([head] + eyeballs + [lids[1][0], lids[-1][0]] + list(piece.values()), samples=32, distance=0.22)
for o in (crest_long, lashes):
    o.hide_render = False
bake_ao([crest_long, lashes], samples=16, distance=0.15)
jax_head.finish_colours(head)
for o in soft[1:]:
    z = np.zeros(len(o.data.vertices))
    sculpt.colour(o, sculpt.read_ao(o), z, z)
for n, o in piece.items():
    p = sculpt.points(o)
    ao_v = sculpt.read_ao(o)
    if n == "bare":
        sp = sculpt.noise(p, 17.0) + 0.45 * sculpt.noise(p + 3.1, 41.0)
        sculpt.colour(o, ao_v, np.zeros(len(p)), sculpt.step(0.3, 0.6, sp))
        m = sculpt.mirror(p)
        a = (m - jax_body.W) @ jax_body.U
        r = m - jax_body.W - a[:, None] * jax_body.U
        sculpt.set_uv(o, np.zeros((len(p), 2)), np.stack([a, np.arctan2(np.abs(r @ jax_body.PN), r[:, 1]) * 0.06], axis=1))
    else:
        sculpt.colour(o, ao_v, np.array(edge_mask(o.data)), np.zeros(len(p)))
        sculpt.rest_uv(o)
sculpt.set_uv(lashes, np.zeros((len(lashes.data.vertices), 2)))

# ------------------------------------------------------------ join into export meshes
pack = join([piece[n] for n in piece if n.startswith("pack")], "Jax_pack")
gauntlet = join([piece["bracer"], piece["bracer_glow"]], "Jax_gauntlet")
body = join(eyeballs + [lids[1][0], lids[-1][0]] + [piece[n] for n in piece if not n.startswith("pack") and not n.startswith("bracer")], "Jax_body")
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

# melee: three swings of the hammer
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
