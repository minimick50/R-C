"""Builds Pip, Jax's brass robot, as separate moving parts for Godot (assets/models/pip.glb).

Each part's origin is its hinge, so pip.gd can swing the lid, antenna, wings, arms and legs.
Run:  python pip.py <out_dir> [preview_dir]
"""
import sys
import os
import math
import bpy
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
PREV = sys.argv[2] if len(sys.argv) > 2 else ""

reset()
material("brass", (0.78, 0.58, 0.3), 0.32, 0.85)
material("brass_dk", (0.45, 0.32, 0.17), 0.4, 0.8)
material("cream", (0.88, 0.82, 0.68), 0.45, 0.1)
material("dark", (0.08, 0.09, 0.11), 0.4, 0.3)
material("lens", (0.02, 0.04, 0.06), 0.08, 0.2)
material("cyan", (0.35, 0.95, 1.0), 0.2, 0.0, 4.0)
material("cyan_dk", (0.1, 0.5, 0.65), 0.2, 0.0, 1.5)
material("white_glow", (0.9, 1.0, 1.0), 0.2, 0.0, 6.0)
material("amber", (1.0, 0.55, 0.2), 0.2, 0.0, 3.0)
material("cloth", (0.9, 0.38, 0.09), 0.7)
material("cloth2", (0.76, 0.27, 0.07), 0.7)


def G(x, y, z):
    """Godot coordinates to Blender."""
    return Vector((x, -z, y))


def part(name, pivot, pieces, subdiv=0):
    verts, faces, mats = merge(*pieces)
    ob = make_obj(name, [v - pivot for v in verts], faces, mats, subdiv=subdiv)
    ob.location = pivot
    return ob


def ring_tube(center, axis, radius, thick, n=40, k=10, squash=1.0):
    """A torus around `axis`."""
    axis = axis.normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u).normalized()
    secs = []
    for i in range(n):
        t = 2 * math.pi * i / n
        c = center + (u * math.cos(t) + v * math.sin(t)) * radius
        radial = (c - center).normalized()
        secs.append(ring(c, radial, axis, thick, thick * squash, k))
    return loft(secs, k, closed=True)


def blade(base, direction, length, width, up, thick=0.3):
    pts = []
    rad = []
    for i in range(8):
        t = i / 7
        pts.append(base + direction * (length * t) + up * (0.02 * math.sin(t * math.pi)))
        taper = (1 - t) ** 0.8
        rad.append((width * (0.6 + 0.4 * math.sin(min(1.0, t * 2 + 0.3) * math.pi * 0.5)) * taper + 0.003, width * thick * taper + 0.003))
    return tube(pts, rad, 10, up_hint=up, p=2.2)


objs = []
O = Vector((0, 0, 0))

# ------------------------------------------------------------ head and body (one rigid part)
body = []
v, f = ellipsoid(O, (0.222, 0.212, 0.212), 40, 28, deform=lambda q: Vector((q.x, max(q.y, -0.13), q.z)))
body.append((v, f, "brass"))
v, f = ring_tube(G(0, 0, 0.02), Vector((0, 1, 0)), 0.214, 0.022, 48, 10)
body.append((v, f, "brass_dk"))
v, f = ellipsoid(G(0, 0, 0.13), (0.142, 0.045, 0.142), 32, 20)
body.append((v, f, "lens"))
v, f = ring_tube(G(0, 0, 0.15), Vector((0, -1, 0)), 0.148, 0.022, 40, 10)
body.append((v, f, "brass"))
for k in range(10):
    a = 2 * math.pi * k / 10
    v, f = ellipsoid(G(math.cos(a) * 0.178, math.sin(a) * 0.19, 0.12), (0.012, 0.012, 0.012), 8, 6)
    body.append((v, f, "brass_dk"))
for s in (1, -1):
    # ear caps and little swept fins
    v, f = tube([G(0.2 * s, 0, 0), G(0.245 * s, 0, 0)], [(0.07, 0.07), (0.064, 0.064)], 20, up_hint=Vector((0, 0, 1)))
    body.append((v, f, "brass_dk"))
    for k in range(3):
        base = G(0.25 * s, 0.03 - k * 0.04, -0.01)
        d = G(0.35 * s, 0.25 - k * 0.22, -1.0).normalized()
        v, f = blade(base, d, 0.17 - k * 0.025, 0.045, Vector((s, 0, 0)))
        body.append((v, f, "brass"))
# neck, collar, torso
v, f = tube([G(0, -0.18, 0), G(0, -0.32, 0)], [(0.042, 0.042), (0.045, 0.045)], 16)
body.append((v, f, "dark"))
v, f = ring_tube(G(0, -0.31, 0), Vector((0, 0, 1)), 0.085, 0.024, 32, 10)
body.append((v, f, "brass_dk"))
tz = [(-0.3, 0.08), (-0.34, 0.105), (-0.42, 0.125), (-0.5, 0.12), (-0.57, 0.1), (-0.61, 0.07)]
secs = [ring(G(0, y, 0), Vector((1, 0, 0)), Vector((0, 1, 0)), r, r * 0.86, 28) for y, r in tz]
v, f = loft(secs, 28)
body.append((v, f, "cream"))
v, f = ring_tube(G(0, -0.555, 0), Vector((0, 0, 1)), 0.104, 0.022, 32, 10, 1.4)
body.append((v, f, "brass"))
v, f = rbox(G(0, -0.41, 0.11), (0.11, 0.035, 0.09), 0.55, 5)
body.append((v, f, "brass"))
v, f = rbox(G(0, -0.41, 0.125), (0.075, 0.02, 0.055), 0.55, 5)
body.append((v, f, "cyan"))
# back unit with its thruster
v, f = rbox(G(0, -0.43, -0.125), (0.19, 0.21, 0.1), 0.45, 6)
body.append((v, f, "brass_dk"))
v, f = tube([G(0, -0.47, -0.17), G(0, -0.47, -0.21)], [(0.05, 0.05), (0.058, 0.058)], 16, up_hint=Vector((0, 0, 1)))
body.append((v, f, "dark"))
for s in (1, -1):
    v, f = ellipsoid(G(0.07 * s, -0.36, -0.16), (0.032, 0.032, 0.032), 12, 8)
    body.append((v, f, "brass"))
objs.append(part("Pip_body", O, body, subdiv=0))

# ------------------------------------------------------------ the eye
eye = []
v, f = ellipsoid(G(0, 0, 0.17), (0.1, 0.025, 0.1), 32, 16)
eye.append((v, f, "cyan"))
v, f = ring_tube(G(0, 0, 0.193), Vector((0, -1, 0)), 0.05, 0.01, 32, 8)
eye.append((v, f, "cyan_dk"))
v, f = ellipsoid(G(0, 0, 0.196), (0.026, 0.008, 0.026), 16, 8)
eye.append((v, f, "white_glow"))
v, f = ellipsoid(G(0.04, 0.045, 0.198), (0.014, 0.005, 0.014), 10, 6)
eye.append((v, f, "white_glow"))
objs.append(part("Pip_eye", O, eye))

# ------------------------------------------------------------ the lid: a brass cap over the top of the head
hinge = G(0, 0, 0.0)
secs = []
n = 40
th_max = math.radians(68)
for k in range(11):
    th = 0.05 + (th_max - 0.05) * k / 10
    secs.append([Vector((math.cos(t) * math.sin(th) * 0.232, math.sin(t) * math.sin(th) * 0.232, math.cos(th) * 0.232)) for t in [2 * math.pi * i / n for i in range(n)]])
for k in range(10, -1, -1):
    th = 0.05 + (th_max - 0.05) * k / 10
    secs.append([Vector((math.cos(t) * math.sin(th) * 0.218, math.sin(t) * math.sin(th) * 0.218, math.cos(th) * 0.218)) for t in [2 * math.pi * i / n for i in range(n)]])
lv, lf = loft(secs, n, True, True)
tilt = Matrix.Rotation(math.radians(-18), 4, "X")
lv = [tilt @ x for x in lv]
objs.append(part("Pip_lid", hinge, [(lv, lf, "brass")], subdiv=1))

# ------------------------------------------------------------ antenna
ab = G(0, 0.2, -0.02)
ant = []
v, f = tube([ab, ab + G(0, 0.25, 0)], [(0.011, 0.011), (0.009, 0.009)], 10)
ant.append((v, f, "dark"))
v, f = ellipsoid(ab + G(0, 0.005, 0), (0.035, 0.035, 0.02), 16, 8)
ant.append((v, f, "brass_dk"))
v, f = ellipsoid(ab + G(0, 0.27, 0), (0.042, 0.042, 0.042), 16, 12)
ant.append((v, f, "brass"))
v, f = ellipsoid(ab + G(0, 0.31, 0), (0.017, 0.017, 0.017), 10, 8)
ant.append((v, f, "amber"))
objs.append(part("Pip_antenna", ab, ant))

# ------------------------------------------------------------ wings: a brass spar, a fan of ribs, orange membrane


def panel(pa, pb, origin, mat, nu=6, nv=5, scallop=0.2, billow=0.03, back=Vector((0, 1, 0))):
    verts = []
    faces = []
    for i in range(nu + 1):
        u = i / nu
        for j in range(nv + 1):
            vv = j / nv
            um = 1.0 - scallop * math.sin(math.pi * vv)
            pt = origin.lerp(pa.lerp(pb, vv), u * um)
            pt += back * (billow * math.sin(math.pi * vv) * math.sin(math.pi * min(1.0, u * um)))
            verts.append(pt)
    for i in range(nu):
        for j in range(nv):
            a = i * (nv + 1) + j
            faces.append((a, a + 1, a + nv + 2, a + nv + 1))
    return verts, faces, mat


for s in (1, -1):
    root = G(0.07 * s, -0.36, -0.16)
    wrist = root + G(0.5 * s, 0.24, -0.04)
    elbow = root.lerp(wrist, 0.5) + G(0, 0.05, -0.02)
    w = []
    v, f = tube([root, elbow, wrist], [(0.02, 0.02), (0.017, 0.017), (0.014, 0.014)], 10)
    w.append((v, f, "brass_dk"))
    for c_ in (elbow, wrist):
        v, f = ellipsoid(c_, (0.024, 0.024, 0.024), 10, 8)
        w.append((v, f, "brass"))
    v, f = tube([wrist, wrist + G(0.06 * s, 0.07, 0)], [(0.01, 0.01), (0.004, 0.004)], 8)
    w.append((v, f, "brass"))
    tips = []
    for ad, L in [(-72, 0.46), (-44, 0.52), (-16, 0.5), (12, 0.42), (36, 0.3)]:
        a = math.radians(ad)
        d = G(math.sin(a) * s, -math.cos(a), -0.08).normalized()
        tip = wrist + d * L
        tips.append(tip)
        v, f = tube([wrist, wrist + d * L * 0.5, tip], [(0.011, 0.011), (0.009, 0.009), (0.004, 0.004)], 8)
        w.append((v, f, "brass_dk"))
    for k in range(len(tips) - 1):
        w.append(panel(tips[k], tips[k + 1], wrist, "cloth" if k % 2 == 0 else "cloth2", back=G(0, 0, -1)))
    w.append(panel(root + G(0, -0.02, 0), tips[0], wrist, "cloth2", scallop=0.1, back=G(0, 0, -1)))
    objs.append(part("Pip_wing_r" if s > 0 else "Pip_wing_l", root, w))

# ------------------------------------------------------------ arms and legs
for s in (1, -1):
    sh = G(0.14 * s, -0.36, 0)
    a = []
    v, f = ellipsoid(sh, (0.036, 0.036, 0.036), 14, 10)
    a.append((v, f, "brass"))
    v, f = tube([sh + G(0, -0.02, 0), sh + G(0, -0.155, 0)], [(0.026, 0.026), (0.023, 0.023)], 12)
    a.append((v, f, "cream"))
    v, f = ellipsoid(sh + G(0, -0.17, 0), (0.029, 0.029, 0.029), 12, 8)
    a.append((v, f, "brass"))
    v, f = tube([sh + G(0, -0.185, 0), sh + G(0, -0.31, 0)], [(0.023, 0.023), (0.021, 0.021)], 12)
    a.append((v, f, "cream"))
    v, f = ellipsoid(sh + G(0, -0.33, 0.005), (0.036, 0.034, 0.04), 14, 10)
    a.append((v, f, "brass_dk"))
    for k, off in enumerate((-0.022, 0.0, 0.022)):
        base = sh + G(off, -0.35, 0.02)
        v, f = tube([base, base + G(off * 0.3, -0.035, 0.012), base + G(off * 0.3, -0.05, -0.005)], [(0.011, 0.011), (0.009, 0.009), (0.005, 0.005)], 8)
        a.append((v, f, "brass"))
    objs.append(part("Pip_arm_r" if s > 0 else "Pip_arm_l", sh, a, subdiv=0))
    hp = G(0.06 * s, -0.6, 0)
    l = []
    v, f = tube([hp, hp + G(0, -0.17, 0)], [(0.031, 0.031), (0.027, 0.027)], 12)
    l.append((v, f, "cream"))
    v, f = ellipsoid(hp + G(0, -0.19, 0), (0.033, 0.033, 0.033), 12, 8)
    l.append((v, f, "brass"))
    v, f = tube([hp + G(0, -0.2, 0), hp + G(0, -0.33, 0)], [(0.027, 0.027), (0.025, 0.025)], 12)
    l.append((v, f, "cream"))
    v, f = rbox(hp + G(0, -0.37, 0.02), (0.075, 0.055, 0.12), 0.6, 6)
    l.append((v, f, "brass_dk"))
    objs.append(part("Pip_leg_r" if s > 0 else "Pip_leg_l", hp, l, subdiv=0))

bake_ao([o for o in objs], samples=40, distance=0.15)
for o in objs:
    write_colors(o, lambda pos, ao: (ao, 0.0, 0.0))

if PREV:
    os.makedirs(PREV, exist_ok=True)
    preview(os.path.join(PREV, "pip_front.png"), target=Vector((0, 0, -0.3)), dist=2.4, yaw=-25, height=0.2, res=(640, 720))
    preview(os.path.join(PREV, "pip_back.png"), target=Vector((0, 0, -0.3)), dist=2.4, yaw=150, height=0.3, res=(640, 720))

export(os.path.join(OUT, "pip.glb"), objs)
print("PIP DONE", sum(len(o.data.vertices) for o in objs))
