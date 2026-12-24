"""Builds everybody who is not one of Jax's own people: assets/models/folk_heads.glb (a dozen kinds of creature, their hats, tails and shells) and
folk_big, folk_small, folk_tall and folk_mid.glb (a body on Jax's skeleton with a wardrobe each). scripts/player/person_rig.gd puts them together.

folk_heads.py is the faces, folk_hats.py the hats, folk_body.py the figures and clothes.

Run:  python folk.py <out_dir> [heads|big|small|tall|mid ...] [only these heads, hats or clothes ...]     (needs bpy, numpy and scikit-image)
"""
import json
import math
import os
import sys
import time

import bpy  # noqa: F401  (must come before mathutils)
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import folk_body as B  # noqa: E402
import folk_hats as T  # noqa: E402
import folk_heads as F  # noqa: E402
import sculpt  # noqa: E402
from sculpt import V, mirror, noise, points, smax, solid, step  # noqa: E402

OUT = sys.argv[1]
FILES = [a for a in sys.argv[2:] if a in ("heads", "big", "small", "tall", "mid")] or ["heads", "big", "small", "tall", "mid"]
ONLY = [a for a in sys.argv[2:] if a not in FILES]
began = time.time()
FEEL = {"cloth": (0.85, 0.0), "canvas": (0.85, 0.0), "fur": (0.92, 0.0), "hair": (0.75, 0.0), "leather": (0.55, 0.0), "rubber": (0.8, 0.0), "brass": (0.3, 0.9), "metal": (0.38, 0.8), "paint": (0.42, 0.15), "enamel": (0.22, 0.05),
        "plastic": (0.42, 0.0), "bone": (0.5, 0.0), "lens": (0.08, 0.1)}


def say(what):
    print("[%4.0f s] %s" % (time.time() - began, what), flush=True)


def paint(names):
    for n in names:
        if n not in bpy.data.materials:
            rough, metal = FEEL.get(n.split("_")[0], (0.6, 0.0))
            material(n, (0.5, 0.5, 0.5), rough, metal, 3.0 if n.startswith("glow") else 0.0)


def sn(b, s):
    return b + ("_r" if s > 0 else "_l")


def keyed(ob, rest, talk):
    """The mouth at rest, and wide open."""
    ob.data.vertices.foreach_set("co", rest.astype(np.float32).ravel())
    ob.data.update()
    if np.abs(talk - rest).max() < 1e-4:
        return
    ob.shape_key_add(name="Basis")
    k = ob.shape_key_add(name="talk")
    k.value = 0.0
    k.data.foreach_set("co", talk.astype(np.float32).ravel())


def finished(ob, skin, info=None):
    """Colours and texture coordinates, for whichever shader will draw it."""
    ao = sculpt.read_ao(ob)
    n = len(ao)
    if skin:
        q = info["q"]
        sculpt.colour(ob, ao, info["pale"], info["speck"])
        sculpt.set_uv(ob, np.stack([info["inside"], info["fin"]], axis=1), F.wrap(q))
    else:
        sculpt.colour(ob, ao, np.array(edge_mask(ob.data)) * 0.7, np.zeros(n))
        sculpt.rest_uv(ob)


def hang(obs, ao):
    for o in obs:
        o.parent = ao
        o.matrix_parent_inverse = Matrix.Identity(4)


def lid_field(c, r, s, low, tilt):
    n = F.unit(V(tilt * s, -0.22, 1.0))

    def f(P):
        q = P - c
        return smax(np.abs(np.linalg.norm(q, axis=1) - r * 1.080) - r * 0.080, low * r - q @ n, r * 0.05)
    return f


def eyeball(k, s):
    c = V(k.eye[0] * s, k.eye[1], k.eye[2])
    look = F.unit(V(k.look * s, -1.0, 0.0))
    right = F.unit(np.cross(look, V(0, 0, 1)))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=22, ring_count=16, radius=k.r, location=tuple(c))
    ob = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.materials.clear()
    ob.data.materials.append(bpy.data.materials["eye"])
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    d = (points(ob) - c) / k.r
    f, x, y = d @ look, d @ right, d @ np.cross(right, look)
    r = np.maximum(np.hypot(x, y), 1e-6)
    x, y = np.where(f < 0, x / r * (2 - r), x), np.where(f < 0, y / r * (2 - r), y)
    sculpt.set_uv(ob, np.stack([x * 0.25 + 0.5, y * 0.25 + 0.5], axis=1))
    return ob


# ================================================================== heads
def beak_turn(q, hinge, deg):
    a = math.radians(deg)
    y, z = q[:, 1] - hinge[1], q[:, 2] - hinge[2]
    return np.stack([q[:, 0], hinge[1] + y * math.cos(a) - z * math.sin(a), hinge[2] + y * math.sin(a) + z * math.cos(a)], axis=1)


def moved(k, q, jaw):
    """Where a loose piece is with the mouth at rest and with it open. Loose pieces of a cut mouth are made in the open pose."""
    if k.mouth and jaw:
        w = np.full(len(q), float(jaw))
        return k.mouth.pose(q, w, k.mouth.rest(q[:, 0])), k.mouth.pose(q, w, 0.62)
    if isinstance(k.talk, tuple) and jaw:
        return q, beak_turn(q, k.talk[1], k.talk[2])
    if callable(k.talk) and jaw:
        return q, q + (k.talk(q) if jaw == 1 else np.tile(V(0, 0.004, -0.050 * jaw), (len(q), 1)))
    return q, q


def lash_field(k, s):
    """Three thick lashes on the outer corner of the lid."""
    c = V(k.eye[0] * s, k.eye[1], k.eye[2])
    low = k.lid[0 if s > 0 else 1]
    n = F.unit(V(k.tilt * s, -0.22, 1.0))

    def f(P):
        d = np.full(len(P), 1e9)
        for deg, L in ((24, 0.30), (48, 0.40), (74, 0.42)):
            a = math.radians(deg)
            o = V(math.sin(a) * s, -math.cos(a), 0)
            o = F.unit(o - n * (o @ n))
            p = c + n * low * k.r + o * k.r * math.sqrt(max(1 - low * low, 0.05)) * 1.10
            out = F.unit(o + V(0.35 * s, 0, 0.55))
            d = np.minimum(d, sculpt.chain(P, [p - o * 0.010, p + o * k.r * L * 0.5 + V(0, 0, 0.004), p + o * k.r * L * 0.62 + out * k.r * L * 0.6], [0.0095, 0.0080, 0.0022], 0.004))
        return d
    return f


def heads():
    kinds = {n: F.KINDS[n]() for n in F.KINDS if not ONLY or n in ONLY}
    hats = {n: T.HATS[n]() for n in T.HATS if not ONLY or n in ONLY}
    backs = {n: T.BACK[n] for n in T.BACK if not ONLY or n in ONLY}
    jobs = {}
    for n, k in kinds.items():
        jobs[n] = (k.mouth.opened if k.mouth else k.field, *k.box, k.cell)
        for i, p in enumerate(k.parts):
            jobs["%s_p%d" % (n, i)] = (p[2], *p[3:6])
        for s in (1, -1) if k.lids else ():
            c = V(k.eye[0] * s, k.eye[1], k.eye[2])
            jobs["%s_lid%d" % (n, s)] = (lid_field(c, k.r, s, k.lid[0 if s > 0 else 1], k.tilt), c - k.r * 1.3, c + k.r * 1.3, k.r * 0.062)
            jobs["%s_lash%d" % (n, s)] = (lash_field(k, s), c - k.r * 2.0, c + k.r * 2.0, 0.0042)
    for what in (hats, backs):
        for n, ps in what.items():
            for i, p in enumerate(ps):
                jobs["%s%s_%d" % ("hat_" if what is hats else "back_", n, i)] = p[1:5]
    sculpt.ahead(jobs)
    say("skinned %d shapes" % len(jobs))
    paint(["skin_head", "skin_lid", "eye", "hair_lash"] + [p[1] for k in kinds.values() for p in k.parts] + [p[0] for w in (hats, backs) for ps in w.values() for p in ps])
    ao = make_armature("Heads", [("head", (0, 0, 0), (0, 0, 0.2), None), ("lid_l", (-0.1, 0, 0), (-0.1, -0.1, 0), "head"), ("lid_r", (0.1, 0, 0), (0.1, -0.1, 0), "head")])
    one = lambda b: (lambda p: {b: 1.0})  # noqa: E731
    out, about = [], {}
    for n, k in kinds.items():
        # every piece: [object, mesh it belongs to, its places at rest and talking, how to colour it]
        head = solid(n, *jobs[n][:3], k.cell, k.tris, "skin_head")
        q = points(head)
        if k.mouth:
            w = k.mouth.weight(q)
            inside, back = k.mouth.inside(q, w)
            rest, talk = k.mouth.pose(q, w, k.mouth.rest(q[:, 0])), k.mouth.pose(q, w, 0.62)
        else:
            inside, back, (rest, talk) = np.zeros(len(q)), q, moved(k, q, 1 if callable(k.talk) else 0)
        pale = k.pale(back)
        speck = step(0.32, 0.62, noise(q, 15.0) + 0.45 * noise(q + 3.1, 37.0)) * (1 - pale) * step(-0.16, 0.06, q[:, 1] + 0.5 * np.maximum(q[:, 2] - 0.05, 0)) * k.speck
        group = [[head, "head", rest, talk, dict(q=back, pale=pale, speck=speck, inside=inside, fin=np.where(inside > 0.3, 0, k.fin(back))), "head"]]
        for i, p in enumerate(k.parts):
            name = "%s_p%d" % (n, i)
            ob = solid(name, *jobs[name][:3], p[5], p[6], p[1])
            pq = points(ob)
            r_, t_ = moved(k, pq, p[7])
            info = None
            if p[1].startswith("skin_"):
                z = np.zeros(len(pq))
                info = dict(q=pq, pale=z + (p[1] == "skin_chin"), speck=z if p[1] != "skin_body" else step(0.2, 0.6, noise(pq, 15.0)) * k.speck, inside=z, fin=k.fin(pq) if p[1] == "skin_fin" else z)
            group.append([ob, p[0], r_, t_, info, "head"])
        for s in (1, -1):
            if k.lids:
                ob = solid("%s_lid%d" % (n, s), *jobs["%s_lid%d" % (n, s)], 300, "skin_lid", False)
                pq = points(ob)
                z = np.zeros(len(pq))
                group.append([ob, "head", pq, pq, dict(q=pq, pale=z, speck=z, inside=z, fin=z), sn("lid", s)])
                group.append([eyeball(k, s), "head", None, None, "eye", "head"])
                ob = solid("%s_lash%d" % (n, s), *jobs["%s_lash%d" % (n, s)], 260, "hair_lash", False)
                group.append([ob, "lash", points(ob), points(ob), None, sn("lid", s)])
        for g in group:
            if g[2] is not None:
                g[0].data.vertices.foreach_set("co", g[2].astype(np.float32).ravel())
                g[0].data.update()
            skin(g[0], ao, one(g[5]))
        # shade, with only the head itself throwing any
        base = [g[0] for g in group if g[1] == "head"]
        everyone = [g[0] for g in group]
        for o in bpy.data.objects:
            if o.type == "MESH":
                o.hide_render = o not in base
        bake_ao(base, samples=14, distance=0.30)
        rest_ = [o for o in everyone if o not in base]
        for o in rest_:
            o.hide_render = False
            bake_ao([o], samples=10, distance=0.20)
            o.hide_render = True
        meshes = {}
        for ob, where, r_, t_, info, _ in group:
            if info == "eye":
                z = np.zeros(len(ob.data.vertices))
                sculpt.colour(ob, np.maximum(sculpt.read_ao(ob), 0.35), z, z)
            else:
                finished(ob, isinstance(info, dict), info)
                keyed(ob, r_, t_)
            meshes.setdefault(where, []).append(ob)
        for where, obs in meshes.items():
            name = n if where == "head" else "%s_%s" % (n, where)
            keys = any(o.data.shape_keys for o in obs)
            if keys:
                for o in obs:
                    if not o.data.shape_keys:
                        o.shape_key_add(name="Basis")
                        o.shape_key_add(name="talk").value = 0.0
            ob = join(obs, name)
            ob.name = ob.data.name = name
            out.append(ob)
        about[n] = {"eye": [round(float(x), 4) for x in k.eye], "size": k.size, "seat": k.seat, "extras": [w for w in meshes if w != "head"]}
        say("%s: %s" % (n, {o.name: len(o.data.polygons) for o in out if o.name.split("_")[0] == n}))
    for what, tag in ((hats, "hat_"), (backs, "back_")):
        for n, ps in what.items():
            obs = []
            for i, p in enumerate(ps):
                name = "%s%s_%d" % (tag, n, i)
                obs.append(solid(name, *jobs[name][:3], p[4], p[5], p[0]))
                skin(obs[-1], ao, one("head"))
            for o in bpy.data.objects:
                if o.type == "MESH":
                    o.hide_render = o not in obs
            bake_ao(obs, samples=12, distance=0.20)
            for o in obs:
                p = points(o)
                z = np.zeros(len(p))
                is_skin = o.data.materials[0].name.startswith("skin_")
                finished(o, is_skin, dict(q=p, pale=z, speck=step(0.3, 0.6, noise(p, 15.0)) * step(0.0, 0.1, p[:, 1]), inside=z, fin=step(0.25, 0.60, p[:, 1]) if tag == "back_" else z + 1.0) if is_skin else None)
            ob = join(obs, tag + n) if len(obs) > 1 else obs[0]
            ob.name = ob.data.name = tag + n
            out.append(ob)
            say("%s%s %d" % (tag, n, len(ob.data.polygons)))
    for o in out:
        o.hide_render = False
    hang(out, ao)
    export(os.path.join(OUT, "folk_heads.glb"), [ao] + out)
    with open(os.path.join(OUT, "folk_heads.json"), "w") as f:
        json.dump(about, f)
    say("HEADS %d triangles" % sum(len(o.data.polygons) for o in out))


# ================================================================== bodies
def skeleton(b):
    at = lambda v, s: (v[0] * s, v[1], v[2])  # noqa: E731
    bones = [("hips", (0, 0, b.hips), (0, 0, b.spine), None), ("spine", (0, 0, b.spine), (0, 0, b.chest), "hips"), ("chest", (0, 0, b.chest), (0, 0, b.neck), "spine"), ("neck", (0, 0, b.neck), (0, 0, b.head), "chest"),
             ("head", (0, 0, b.head), (0, 0, b.head + 0.4), "neck"), ("tail", (0, 0.10, b.hips), (0, 0.30, b.hips - 0.1), "hips")]
    for s in (1, -1):
        bones.append((sn("lid", s), (0.1 * s, 0, b.head + 0.3), (0.1 * s, -0.1, b.head + 0.3), "head"))
    for s in (1, -1):
        bones += [(sn("upper_arm", s), at(b.S, s), at(b.E, s), "chest"), (sn("forearm", s), at(b.E, s), at(b.W, s), sn("upper_arm", s)), (sn("hand", s), at(b.W, s), at(b.W + B.U * 0.14, s), sn("forearm", s)),
                  (sn("thigh", s), at(b.H, s), at(b.K, s), "hips"), (sn("shin", s), at(b.K, s), at(b.A, s), sn("thigh", s)), (sn("foot", s), at(b.A, s), at(b.T, s), sn("shin", s))]
    return bones


def body(name):
    b = B.BUILDS[name]
    parts = {"arms": [("skin_arm", B.arms(b), "arms", 0.0092, 2500)], "legs": [("canvas_pants", B.trousers(b), "legs", 0.0125, 1700)], "boots": B.boots(b)}
    if name == "tall":
        parts["shins"] = [("canvas_pants", B.trousers(b, False), "legs", 0.0120, 1100), ("skin_shin", B.shins(b), "legs", 0.0085, 700)]
    for n, fn in B.WARDROBE[name].items():
        if not ONLY or n in ONLY:
            parts[n] = fn(b)
    jobs = {"%s_%d" % (n, i): (p[1], *(p[2] if isinstance(p[2], tuple) else b.bounds(p[2])), p[3]) for n, ps in parts.items() for i, p in enumerate(ps)}
    # a doll with nothing on, for things to cast shade on each other against
    sculpt.ahead(jobs)
    say("%s: skinned %d shapes" % (name, len(jobs)))
    paint([p[0] for ps in parts.values() for p in ps])
    bones = skeleton(b)
    ao = make_armature("Folk_" + name, bones)
    bn = {x[0]: (Vector(x[1]), Vector(x[2])) for x in bones}
    segs = lambda *n: [(k, bn[k][0], bn[k][1]) for k in n]  # noqa: E731
    U = {s: Vector((B.U[0] * s, 0, B.U[2])) for s in (1, -1)}
    S = {s: bn[sn("upper_arm", s)][0] for s in (1, -1)}
    Wr = {s: bn[sn("hand", s)][0] for s in (1, -1)}
    hx = b.S[0]

    def norm(w):
        t = sum(w.values()) or 1.0
        return {k: v / t for k, v in w.items()}

    def trunk(p):
        w = norm(chain_weights(p, segs("hips", "spine", "chest"), 4.0))
        z0 = b.hips - 0.04
        if p.z < z0:            # skirts swing with the legs
            k = smoothstep(z0, z0 - 0.42, p.z) * 0.80 * smoothstep(0.0, 0.10, abs(p.x) + abs(p.y))
            w = {n: x * (1 - k) for n, x in w.items()}
            r = smoothstep(-0.14, 0.14, p.x)
            w["thigh_r"], w["thigh_l"] = k * r, k * (1 - r)
        return w

    def arm(p, s):
        """How much of a point belongs to the arm, and to which part of it."""
        a = (p - S[s]).dot(U[s])
        off = (p - S[s] - U[s] * a).length
        k = smoothstep(-0.30 * hx, 0.26 * hx + 0.02, a) * smoothstep(b.arm[0] * 2.6, b.arm[0] * 1.5, off)
        w = norm(chain_weights(p, segs(sn("upper_arm", s), sn("forearm", s)), 6.0))
        h = smoothstep(-0.03, 0.02, (p - Wr[s]).dot(U[s]))
        if h > 0:
            w = {n: x * (1 - h) for n, x in w.items()}
            w[sn("hand", s)] = h
        return k, w

    def leg(p, s):
        w = norm(chain_weights(p, segs(sn("thigh", s), sn("shin", s)) + [("hips", Vector((0, 0, b.hips + 0.03)), Vector((0.07 * s, 0, b.hips + 0.08)))], 6.0))
        k = smoothstep(0.05, 0.0, abs(p.x)) * 0.5
        if k > 0 and p.z > b.H[2] - 0.22:
            t = w.get(sn("thigh", s), 0)
            w[sn("thigh", s)], w[sn("thigh", -s)] = t * (1 - k), t * k
        return w

    def worn(p):
        """Anything sewn in one piece: trunk, sleeves and trouser legs run into each other."""
        s = 1 if p.x > 0 else -1
        k, a = arm(p, s)
        w = {n: x * (1 - k) for n, x in trunk(p).items()}
        for n, x in a.items():
            w[n] = w.get(n, 0) + x * k
        return w

    def legged(p):
        """The same for something with trouser legs, which must follow the knees."""
        s = 1 if p.x > 0 else -1
        k = smoothstep(b.hips + 0.02, b.hips - 0.12, p.z)
        w = {n: x * (1 - k) for n, x in worn(p).items()}
        for n, x in leg(p, s).items():
            w[n] = w.get(n, 0) + x * k
        return w

    def boot(p):
        s = 1 if p.x > 0 else -1
        k = smoothstep(0.12 * b.boot_k, 0.20 * b.boot_k, p.z)
        return {sn("shin", s): k, sn("foot", s): 1 - k}

    def hard_plate(p):
        """Plates do not bend."""
        s = 1 if p.x > 0 else -1
        a = (p - S[s]).dot(U[s])
        off = (p - S[s] - U[s] * a).length
        L = (bn[sn("forearm", s)][0] - S[s]).length
        if p.z < b.hips - 0.10:
            return {sn("thigh", s): 1.0} if p.z > b.K[2] + 0.09 else {sn("shin", s): 1.0}
        if a > L * 0.9 and off < 0.20:
            return {sn("forearm", s): 1.0}
        if abs(p.x) > hx * 0.90 and off < 0.24 and a > -0.17:
            return {sn("upper_arm", s): 0.65, "chest": 0.35}
        return norm(chain_weights(p, segs("hips", "spine", "chest"), 6.0))
    SEWN = {**{n: {"cloth_shirt": trunk} for n in ("captain", "robe", "jacket", "tailcoat")}, "apron": {"cloth_top": legged}, "dungarees": {"cloth_top": legged}, "armor": {"rubber_suit": legged, "paint_plate": hard_plate, "metal_trim": hard_plate}}
    out = []
    for n, ps in parts.items():
        obs = []
        for i, p in enumerate(ps):
            k = "%s_%d" % (n, i)
            ob = solid(k, *jobs[k][:3], p[3], p[4], p[0])
            fn = {"arms": worn, "legs": lambda p: leg(p, 1 if p.x > 0 else -1), "shins": lambda p: leg(p, 1 if p.x > 0 else -1), "boots": boot}.get(n) or SEWN.get(n, {}).get(p[0], worn)
            skin(ob, ao, fn)
            obs.append(ob)
        out.append((n, obs))
    say("rigged")
    limbs = [o for n, obs in out if n in ("arms", "legs", "boots") for o in obs]
    alls = [o for _, obs in out for o in obs]
    first = next((obs for n, obs in out if n in B.WARDROBE[name]), [])
    for n, obs in out:
        with_ = limbs + (first if n in ("arms", "legs", "boots") else obs)
        for o in alls:
            o.hide_render = o not in with_
        if n in ("arms", "legs", "shins", "boots") and n != "arms":
            pass
        bake_ao(obs, samples=14, distance=0.30)
    for o in alls:
        o.hide_render = False
    done = []
    for n, obs in out:
        for o in obs:
            is_skin = o.data.materials[0].name.startswith("skin_")
            p = points(o)
            z = np.zeros(len(p))
            finished(o, is_skin, dict(q=p, pale=z, speck=step(0.3, 0.6, noise(p, 17.0) + 0.45 * noise(p + 3.1, 41.0)), inside=z, fin=z) if is_skin else None)
        ob = join(obs, n) if len(obs) > 1 else obs[0]
        ob.name = ob.data.name = n
        done.append(ob)
    hang(done, ao)
    export(os.path.join(OUT, "folk_%s.glb" % name), [ao] + done)
    say("%s: %s" % (name.upper(), {o.name: len(o.data.polygons) for o in done}))


for f in FILES:
    reset()
    heads() if f == "heads" else body(f)
say("FOLK DONE")
