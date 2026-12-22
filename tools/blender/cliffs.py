"""Sculpts the rock that rings every world: cliff walls, crags, pillars, and the mesas and peaks on the horizon
(assets/models/cliffs/*.glb).  Run:  python cliffs.py <out_dir> [preview_dir] [name ...]

Each piece starts as a stack of tilted blocks, is fused into one skin, and then weathered: ledges, cracks and grit.
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from mathutils import noise

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
os.makedirs(OUT, exist_ok=True)
reset()
paint(rock_cliff=((0.55, 0.53, 0.5), 0.95, 0))


def block(c, size, rot):
    """A plain box, Godot axes."""
    x, y, z = size[0] / 2, size[1] / 2, size[2] / 2
    R_ = godot_euler(*rot)
    v = [R_ @ G(a * x, b * y, d * z) + G(*c) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return v, f, "rock_cliff"


def sculpt(name, blocks, voxel, tris, seed, ledge=0.35, crack=0.45, grit=0.18, view=None, flat_back=None):
    if ONLY and name not in ONLY:
        return
    v, f, m = merge(*blocks)
    ob = make_obj(name, v, f, m, smooth=False)
    bpy.context.view_layer.objects.active = ob
    r = ob.modifiers.new("r", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = voxel
    bake_modifiers(ob)
    o = Vector((seed * 7.3, seed * 3.1, seed))
    me = ob.data
    me.calc_loop_triangles()
    nrm = [Vector(q.normal) for q in me.vertices]
    out = []
    for q, n in zip(me.vertices, nrm):
        p = Vector(q.co)
        side = 1.0 - abs(n.z)
        # strata: beds of harder and softer rock, a little out of level
        bed = p.z + noise.noise(p * 0.09 + o) * 2.2
        d = ledge * noise.noise(Vector((3.3, 1.7, bed * 0.85))) * 1.6 * side
        # cracks run down between the blocks
        w = p + Vector((noise.noise(p * 0.3 + o), noise.noise(p * 0.3 - o), 0)) * 1.2
        c = abs(noise.noise(Vector((w.x * 0.42, w.y * 0.42, w.z * 0.06)) + o))
        d -= crack * max(0.0, 1.0 - c * 7.0) * side
        d += grit * noise.noise(p * 1.1 + o) + grit * 0.6 * noise.noise(p * 2.6 - o)
        out.append(p + n * d)
    for q, p in zip(me.vertices, out):
        q.co = p
    dec = ob.modifiers.new("d", "DECIMATE")
    dec.ratio = min(1.0, tris / max(1, sum(len(p.vertices) - 2 for p in me.polygons)))
    bake_modifiers(ob)
    ws = ob.modifiers.new("n", "WEIGHTED_NORMAL")
    for p in ob.data.polygons:
        p.use_smooth = True
    ob.data.set_sharp_from_angle(angle=math.radians(38))
    ob.modifiers.clear()
    if flat_back is not None:
        pass
    finish([ob], samples=24, distance=3.0)
    if prev_on():
        t, d, yaw = view
        preview(os.path.join(PREV, name + ".png"), target=G(*t), dist=d, yaw=yaw, height=0.25, res=(520, 420))
    export(f"{OUT}/{name}.glb", [ob])
    print(name, "DONE", len(ob.data.polygons))
    bpy.data.objects.remove(ob)


def prev_on():
    if PREV:
        os.makedirs(PREV, exist_ok=True)
    return bool(PREV)


def wall(seed, width, high, deep, n):
    R = random.Random(seed)
    b = [block((0, high * 0.3 - 2, -deep * 0.45), (width * 1.02, high * 0.75, deep * 0.8), (R.uniform(-4, 4), 0, 0))]
    for i in range(n):
        x = (i + 0.5) / n * width - width / 2 + R.uniform(-0.8, 0.8)
        h = high * R.uniform(0.62, 1.08)
        w = width / n * R.uniform(1.0, 1.9)
        z = R.uniform(-0.22, 0.3) * deep
        b.append(block((x, h / 2 - 2, z - deep * 0.25), (w, h, deep * R.uniform(0.55, 0.9)), (R.uniform(-5, 3), R.uniform(-22, 22), R.uniform(-5, 5))))
        if R.random() < 0.6:                       # a buttress leaning on the foot of it
            hh = h * R.uniform(0.25, 0.5)
            b.append(block((x + R.uniform(-1, 1), hh / 2 - 1.5, z + deep * R.uniform(0.15, 0.4)), (w * R.uniform(0.6, 1.0), hh, deep * 0.45), (R.uniform(-16, -4), R.uniform(-30, 30), R.uniform(-8, 8))))
    return b


sculpt("wall_a", wall(1, 18, 19, 8, 8), 0.42, 3000, 1, view=((0, 8, 0), 42, -24))
sculpt("wall_b", wall(2, 16, 15, 8, 7), 0.4, 2600, 2, view=((0, 6, 0), 38, 20))
sculpt("wall_c", wall(3, 20, 24, 9, 7), 0.48, 3200, 3, view=((0, 10, 0), 52, -15))

R = random.Random(9)
b = []
for k in range(8):
    a, r = k * 2.4, 0.6 + 0.45 * k ** 0.5
    h = 6.0 * R.uniform(0.45, 1.0) * (1.0 - r * 0.13)
    b.append(block((math.cos(a) * r, h / 2 - 1.2, math.sin(a) * r), (R.uniform(1.5, 2.6), h, R.uniform(1.4, 2.4)), (R.uniform(-14, 14), R.uniform(0, 90), R.uniform(-14, 14))))
sculpt("crag", b, 0.24, 1500, 4, 0.2, 0.25, 0.1, ((0, 2, 0), 16, -30))

b = []
for k in range(9):
    a, r = k * 2.4, 0.5 + 0.7 * k ** 0.5
    b.append(block((math.cos(a) * r, R.uniform(0.1, 0.6), math.sin(a) * r), (R.uniform(1.0, 2.2), R.uniform(0.8, 1.9), R.uniform(1.0, 2.0)), (R.uniform(-30, 30), R.uniform(0, 90), R.uniform(-30, 30))))
sculpt("slabs", b, 0.18, 1000, 5, 0.12, 0.12, 0.08, ((0, 0.5, 0), 10, -30))

b = [block((0, 7, 0), (3.6, 17, 3.2), (3, 12, -2)), block((1.2, 5, 0.9), (2.8, 12, 2.6), (-3, 40, 4)), block((-1.3, 3.4, 0.4), (2.6, 9, 3.0), (2, 70, -5)), block((0.2, 15.3, 0), (4.8, 2.4, 4.2), (4, 20, 5)), block((0, 0.5, 0), (6.6, 4, 6.0), (0, 30, 0))]
sculpt("pillar", b, 0.32, 1500, 6, 0.35, 0.3, 0.12, ((0, 7, 0), 32, -30))

# horizon pieces, one unit wide and one unit high once scaled: a flat-topped mesa and a mountain
b = [block((0, 9, 0), (34, 24, 26), (0, 8, 0))]
for k in range(16):
    a = k * math.tau / 16
    h = R.uniform(15, 25)
    b.append(block((math.cos(a) * 17, h / 2 - 3, math.sin(a) * 13), (R.uniform(7, 12), h, R.uniform(7, 11)), (R.uniform(-4, 4), -math.degrees(a) + R.uniform(-20, 20), R.uniform(-4, 4))))
sculpt("mesa", b, 0.95, 3200, 7, 1.0, 1.4, 0.4, ((0, 9, 0), 90, -24))

b = []
for k in range(26):
    a, r = k * 2.4, 3.6 * k ** 0.5
    h = max(4, 40 - r * 2.0) * R.uniform(0.75, 1.1)
    b.append(block((math.cos(a) * r, h / 2 - 4, math.sin(a) * r), (R.uniform(5, 10), h, R.uniform(5, 10)), (R.uniform(-12, 12), R.uniform(0, 90), R.uniform(-12, 12))))
sculpt("peak", b, 1.0, 3200, 8, 0.8, 1.1, 0.6, ((0, 14, 0), 100, -24))
