# Builds the stylised models in models/ with Blender (no window needed):
#   blender -b --python tools/blender/make_models.py
# Blender is Z-up with the front facing +Y; the glTF export turns that into
# Godot's Y-up with the front facing -Z.
import bpy
import bmesh
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "models")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(obj, subdiv=2, smooth=True):
    if subdiv > 0:
        m = obj.modifiers.new("sub", "SUBSURF")
        m.levels = subdiv
        m.render_levels = subdiv
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=obj.modifiers[0].name) if obj.modifiers else None
    if smooth:
        bpy.ops.object.shade_smooth()


def export(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
        export_apply=True, export_materials="NONE", export_yup=True)


def lathe(name, profile, segs=16, shape=None):
    """Revolve a profile of (radius, height) points around Z. shape(angle, r, z) -> (x, y, z)."""
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = []
        for i in range(segs):
            a = i / segs * math.tau
            if shape:
                x, y, zz = shape(a, r, z)
            else:
                x, y, zz = math.cos(a) * r, math.sin(a) * r, z
            ring.append(bm.verts.new((x, y, zz)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    if profile[0][0] > 0.0:
        bm.faces.new(list(reversed(rings[0])))
    if profile[-1][0] > 0.0:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    return obj


# ---------------------------------------------------------------- hero coat
def coat():
    reset()
    # Origin at the belt line. Shoulders above, flared skirt below (to the knee).
    prof = [(0.12, 0.42), (0.25, 0.38), (0.29, 0.3), (0.27, 0.12), (0.24, 0.0), (0.26, -0.12), (0.29, -0.28), (0.315, -0.38)]
    def shape(a, r, z):
        x = math.cos(a) * r * 1.12
        y = math.sin(a) * r * 0.82
        # Open front (+Y): the coat parts in a V over the shirt.
        front = max(0.0, math.sin(a))
        if z > -0.05:
            y -= front ** 6 * 0.06 * (1.0 if z < 0.35 else 0.5)
        # Back vent: the skirt hangs a little further back than front.
        if z < -0.05:
            y -= max(0.0, -math.sin(a)) * 0.04 * (-z)
        return x, y, z
    obj = lathe("coat", prof, 20, shape)
    finish(obj, 2)
    export("hero_coat")


# ---------------------------------------------------------------- boot
def boot():
    reset()
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        x, y, z = v.co
        # Shaft: tall and round-ish; foot: long toward the front (+Y).
        if z > 0:
            v.co = (x * 0.24, y * 0.24, z * 0.62 + 0.1)
        else:
            v.co = (x * 0.22, y * 0.36 + 0.07, z * 0.16 - 0.02)
    me = bpy.data.meshes.new("boot")
    bm.to_mesh(me)
    obj = bpy.data.objects.new("boot", me)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.subdivide(number_cuts=1)
    bpy.ops.object.mode_set(mode="OBJECT")
    finish(obj, 2)
    export("boot")


# ---------------------------------------------------------------- pine tier
def pine_tier():
    reset()
    # Unit tier: radius 1 at the rim, height 1, origin at the middle.
    def shape(a, r, z):
        lobe = 1.0 + 0.12 * math.cos(a * 7.0)
        droop = -0.12 * (r ** 2) * (1.0 + 0.6 * math.cos(a * 7.0))
        return math.cos(a) * r * lobe, math.sin(a) * r * lobe, z + droop * (1.0 if z < 0 else 0.0)
    prof = [(0.0, 0.5), (0.25, 0.3), (0.55, 0.0), (0.85, -0.32), (1.0, -0.46), (0.92, -0.5), (0.5, -0.47), (0.0, -0.45)]
    obj = lathe("pine", prof, 28, shape)
    finish(obj, 1)
    export("pine_tier")


# ---------------------------------------------------------------- leaf canopy
def canopy(name, seed):
    reset()
    import random
    rnd = random.Random(seed)
    mb = bpy.data.metaballs.new(name)
    mb.resolution = 0.16
    mb.threshold = 0.6
    puffs = [(0, 0, 0.15, 0.95)]
    for i in range(7):
        a = i / 7 * math.tau + rnd.uniform(-0.3, 0.3)
        d = rnd.uniform(0.55, 0.8)
        puffs.append((math.cos(a) * d, math.sin(a) * d, rnd.uniform(-0.2, 0.25), rnd.uniform(0.5, 0.7)))
    for i in range(3):
        a = rnd.uniform(0, math.tau)
        puffs.append((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.55, rnd.uniform(0.45, 0.6)))
    for (x, y, z, r) in puffs:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r
    obj = bpy.data.objects.new(name, mb)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    mesh_obj = bpy.context.active_object
    dec = mesh_obj.modifiers.new("dec", "DECIMATE")
    dec.ratio = 0.35
    bpy.ops.object.modifier_apply(modifier="dec")
    bpy.ops.object.shade_smooth()
    export(name)


# ---------------------------------------------------------------- ships
# A unit hull: beam 1 (x), length 1 (y, bow at +y), keel at z -0.5, deck at z 0.5.
FULL = [False]


def _half_width(y):
    if FULL[0]:
        # Galleon: full beam almost to the bow, then a short round taper.
        if y > 0.32:
            k = (y - 0.32) / 0.18
            return max(0.5 * (1.0 - k ** 2) ** 0.5, 0.02)
        if y < -0.35:
            return 0.5 - 0.06 * ((-0.35 - y) / 0.15) ** 2
        return 0.5
    if y > -0.1:
        k = (y + 0.1) / 0.6
        return max(0.5 * (1.0 - k ** 2.2) ** 0.6, 0.015)
    k = (-0.1 - y) / 0.4
    return 0.5 - 0.09 * k ** 2


def _deck_z(y):
    return 0.5 + 0.1 * max(0.0, (y - 0.15) / 0.35) ** 2 + 0.05 * max(0.0, (-0.25 - y) / 0.25) ** 2


def _keel_z(y):
    return -0.5 + 0.55 * max(0.0, (y - 0.25) / 0.25) ** 2 + 0.12 * max(0.0, (-0.3 - y) / 0.2) ** 2


STATIONS = [(-0.5 + i / 30.0) for i in range(31)]


def _mesh_obj(name, bm, smooth_angle=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()
    if smooth_angle is not None:
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(smooth_angle)
    return obj


def hull(name="ship_hull", full=False):
    FULL[0] = full
    reset()
    bm = bmesh.new()
    U = 10
    rings = []
    for y in STATIONS:
        w = _half_width(y)
        zt = _deck_z(y)
        zb = _keel_z(y)
        ring = []
        # Left deck edge down to the keel, then up to the right deck edge.
        for side in (-1, 1):
            rng = range(U, -1, -1) if side < 0 else range(1, U + 1)
            for u in rng:
                th = u / U * math.pi / 2
                x = side * w * math.sin(th) ** 0.55
                z = zb + (zt - zb) * (1 - math.cos(th)) ** 0.8
                ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    n = len(rings[0])
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    obj = _mesh_obj("hull", bm, 55)
    export(name)


def _outline(inset=0.0):
    right = [(max(_half_width(y) - inset, 0.005), y) for y in STATIONS]
    left = [(-x, y) for (x, y) in reversed(right)]
    return right + left


def deck():
    reset()
    bm = bmesh.new()
    rows = []
    for y in STATIONS[:-1]:
        w = max(_half_width(y) - 0.02, 0.01)
        z = _deck_z(y) - 0.07
        rows.append((bm.verts.new((-w, y, z)), bm.verts.new((w, y, z))))
    for k in range(len(rows) - 1):
        a, b = rows[k]
        c, d = rows[k + 1]
        bm.faces.new((a, b, d, c))
    _mesh_obj("deck", bm)
    export("ship_deck")


def rail(name="ship_rail", full=False):
    FULL[0] = full
    reset()
    bm = bmesh.new()
    pts = _outline(0.0)
    m = len(pts)
    ring_out_lo, ring_out_hi, ring_in_hi, ring_in_lo = [], [], [], []
    for (x, y) in pts:
        zt = _deck_z(y)
        nx = 1.0 if x >= 0 else -1.0
        ring_out_lo.append(bm.verts.new((x + nx * 0.012, y, zt - 0.1)))
        ring_out_hi.append(bm.verts.new((x + nx * 0.012, y, zt + 0.14)))
        ring_in_hi.append(bm.verts.new((x - nx * 0.035, y, zt + 0.14)))
        ring_in_lo.append(bm.verts.new((x - nx * 0.035, y, zt - 0.07)))
    loops = [ring_out_lo, ring_out_hi, ring_in_hi, ring_in_lo]
    for li in range(4):
        A = loops[li]
        B = loops[(li + 1) % 4]
        for i in range(m - 1):
            try:
                bm.faces.new((A[i], A[i + 1], B[i + 1], B[i]))
            except ValueError:
                pass
    _mesh_obj("rail", bm, 50)
    export(name)


def sail_billow():
    reset()
    bm = bmesh.new()
    N = 10
    grid = []
    for i in range(N + 1):
        row = []
        for j in range(N + 1):
            x = i / N - 0.5
            z = j / N - 0.5
            belly = (1 - (2 * x) ** 2) * (1 - (2 * z) ** 2 * 0.7) * 0.14 * (1.15 - z * 0.3)
            row.append(bm.verts.new((x, belly, z)))
        grid.append(row)
    for i in range(N):
        for j in range(N):
            bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    _mesh_obj("sail", bm)
    export("sail_billow")


# ---------------------------------------------------------------- barrel
def _barrel_r(z):
    return 0.42 + 0.08 * math.cos(z * math.pi)


def barrel():
    reset()
    def shape(a, r, z):
        if r <= 0.0:
            return 0.0, 0.0, z
        staves = 1.0 - 0.025 * abs(math.sin(a * 7.0)) ** 8
        return math.cos(a) * r * staves, math.sin(a) * r * staves, z
    prof = [(0.0, 0.44), (0.36, 0.44), (0.37, 0.47), (_barrel_r(0.5), 0.5)]
    for i in range(1, 12):
        z = 0.5 - i / 12.0
        prof.append((_barrel_r(z), z))
    prof += [(_barrel_r(-0.5), -0.5), (0.37, -0.47), (0.0, -0.47)]
    obj = lathe("barrel", prof, 42, shape)
    bpy.ops.object.shade_smooth()
    obj.data.use_auto_smooth = True
    obj.data.auto_smooth_angle = math.radians(40)
    export("barrel_body")
    reset()
    bm_objs = []
    for zc in (-0.33, 0.33):
        prof = []
        for (dz, out) in ((-0.045, 0.0), (-0.045, 0.018), (0.045, 0.018), (0.045, 0.0)):
            prof.append((_barrel_r(zc + dz) + out, zc + dz))
        o = lathe("hoop", prof, 32)
        bm_objs.append(o)
    for o in bm_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = bm_objs[0]
    bpy.ops.object.join()
    bpy.ops.object.shade_smooth()
    export("barrel_hoops")


coat()
boot()
barrel()
hull()
deck()
rail()
hull("galleon_hull", True)
rail("galleon_rail", True)
FULL[0] = False
sail_billow()
pine_tier()
canopy("canopy_a", 3)
canopy("canopy_b", 11)
print("MODELS DONE")
