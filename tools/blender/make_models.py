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


coat()
boot()
pine_tier()
canopy("canopy_a", 3)
canopy("canopy_b", 11)
print("MODELS DONE")
