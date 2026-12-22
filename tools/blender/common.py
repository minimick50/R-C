"""Shared helpers for the Blender model scripts: mesh building, lofts, materials, weights, AO baking, poses and export.

Blender space: Z is up and characters face -Y. The glTF exporter turns that into Godot's Y up, facing +Z.
"""
import bpy
import bmesh
import math
from mathutils import Vector, Matrix, Quaternion, Euler
from bpy_extras import anim_utils

FPS = 30


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    sc.frame_start = 1


def smoothstep(a, b, x):
    if a == b:
        return 1.0 if x >= b else 0.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def spow(x, e):
    return math.copysign(abs(x) ** e, x)


def catmull(keys, x):
    """keys: sorted list of (x, value or tuple). Smooth interpolation through the keys."""
    if x <= keys[0][0]:
        return keys[0][1]
    if x >= keys[-1][0]:
        return keys[-1][1]
    for i in range(len(keys) - 1):
        if keys[i][0] <= x <= keys[i + 1][0]:
            break
    x0, x1 = keys[i][0], keys[i + 1][0]
    t = (x - x0) / (x1 - x0)
    p0 = keys[max(i - 1, 0)][1]
    p1 = keys[i][1]
    p2 = keys[i + 1][1]
    p3 = keys[min(i + 2, len(keys) - 1)][1]

    def cr(a, b, c, d):
        return 0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t * t * t)

    if isinstance(p1, tuple):
        return tuple(cr(p0[k], p1[k], p2[k], p3[k]) for k in range(len(p1)))
    return cr(p0, p1, p2, p3)


# ---------------------------------------------------------------- materials

def material(name, color, rough=0.6, metal=0.0, emit=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    return m


# ---------------------------------------------------------------- meshes

def make_obj(name, verts, faces, face_mats, subdiv=0, smooth=True, parent=None):
    """face_mats: one material name per face, or a single name. Returns the object with modifiers baked in."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.update()
    if isinstance(face_mats, str):
        face_mats = [face_mats] * len(faces)
    names = []
    for n in face_mats:
        if n not in names:
            names.append(n)
    for n in names:
        me.materials.append(bpy.data.materials[n])
    for i, p in enumerate(me.polygons):
        p.material_index = names.index(face_mats[i])
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    uv = me.uv_layers.new(name="uv")
    for loop in me.loops:
        co = me.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = (co.x + co.y * 0.7, co.z)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if subdiv > 0:
        mod = ob.modifiers.new("sub", "SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
        bake_modifiers(ob)
    for p in ob.data.polygons:
        p.use_smooth = smooth
    return ob


def bake_modifiers(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(old)


def join(objs, name):
    """Joins objects into one mesh object."""
    objs = [o for o in objs if o]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def ring(c, ax, ay, rx, ry, n, p=2.0, phase=0.0):
    e = 2.0 / p
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n + phase
        x = spow(math.cos(t), e)
        y = spow(math.sin(t), e)
        pts.append(c + ax * (x * rx) + ay * (y * ry))
    return pts


def loft(sections, n, cap0=True, cap1=True, closed=False):
    """sections: list of point rings (each n points). Returns verts, faces. closed joins last ring to first (a torus)."""
    verts = []
    faces = []
    for s in sections:
        verts += s
    m = len(sections)
    rng = m if closed else m - 1
    for j in range(rng):
        j2 = (j + 1) % m
        for i in range(n):
            a = j * n + i
            b = j * n + (i + 1) % n
            c = j2 * n + (i + 1) % n
            d = j2 * n + i
            faces.append((a, b, c, d))
    if not closed:
        if cap0:
            c = sum(sections[0], Vector()) / n
            ci = len(verts)
            verts.append(c)
            for i in range(n):
                faces.append((ci, (i + 1) % n, i))
        if cap1:
            c = sum(sections[-1], Vector()) / n
            ci = len(verts)
            verts.append(c)
            base = (m - 1) * n
            for i in range(n):
                faces.append((ci, base + i, base + (i + 1) % n))
    return verts, faces


def frame_along(points, up_hint):
    """Returns per point (tangent, x axis, y axis) with x axis kept near up_hint x tangent."""
    out = []
    for i, p in enumerate(points):
        if i == 0:
            t = points[1] - points[0]
        elif i == len(points) - 1:
            t = points[-1] - points[-2]
        else:
            t = points[i + 1] - points[i - 1]
        t.normalize()
        x = up_hint.cross(t)
        if x.length < 1e-4:
            x = Vector((1, 0, 0)).cross(t)
        x.normalize()
        y = t.cross(x).normalized()
        out.append((t, x, y))
    return out


def tube(points, radii, n=16, up_hint=Vector((0, -1, 0)), p=2.0, cap0=True, cap1=True, phase=0.0):
    """A loft along a path. radii: list of (rx, ry) per point; rx runs along up_hint x tangent."""
    fr = frame_along(points, up_hint)
    secs = []
    for i, pt in enumerate(points):
        t, x, y = fr[i]
        rx, ry = radii[i]
        secs.append(ring(pt, x, y, rx, ry, n, p, phase))
    return loft(secs, n, cap0, cap1)


def ellipsoid(c, r, nu=24, nv=16, deform=None):
    """A UV ellipsoid. deform(pos, dir) can return a new position."""
    verts = []
    faces = []
    verts.append(c + Vector((0, 0, -r[2])))
    for j in range(1, nv):
        e = -math.pi / 2 + math.pi * j / nv
        for i in range(nu):
            a = 2 * math.pi * i / nu
            d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            verts.append(c + Vector((d.x * r[0], d.y * r[1], d.z * r[2])))
    verts.append(c + Vector((0, 0, r[2])))
    top = len(verts) - 1
    for i in range(nu):
        faces.append((0, 1 + (i + 1) % nu, 1 + i))
    for j in range(nv - 2):
        for i in range(nu):
            a = 1 + j * nu + i
            b = 1 + j * nu + (i + 1) % nu
            faces.append((a, b, b + nu, a + nu))
    base = 1 + (nv - 2) * nu
    for i in range(nu):
        faces.append((base + i, base + (i + 1) % nu, top))
    if deform:
        verts = [deform(v) for v in verts]
    return verts, faces


def rbox(c, size, bevel=0.3, n=6):
    """A rounded box as a superellipsoid: size is full extents, bevel 0 (sharp) to 1 (sphere)."""
    p = lerp(10.0, 2.0, bevel)
    e = 2.0 / p
    verts, faces = ellipsoid(Vector(), (1, 1, 1), nu=4 * n, nv=2 * n)
    out = []
    for v in verts:
        r = math.sqrt(v.x * v.x + v.y * v.y)
        lon = math.atan2(v.y, v.x)
        lat = math.atan2(v.z, r)
        cl = spow(math.cos(lat), e)
        x = cl * spow(math.cos(lon), e)
        y = cl * spow(math.sin(lon), e)
        z = spow(math.sin(lat), e)
        out.append(c + Vector((x * size[0] * 0.5, y * size[1] * 0.5, z * size[2] * 0.5)))
    return out, faces


def merge(*parts):
    """Merges (verts, faces, mats) tuples into one."""
    V, F, M = [], [], []
    for verts, faces, mats in parts:
        off = len(V)
        V += verts
        F += [tuple(i + off for i in f) for f in faces]
        M += mats if isinstance(mats, list) else [mats] * len(faces)
    return V, F, M


def transform(verts, mat):
    return [mat @ v for v in verts]


# ---------------------------------------------------------------- armature

def make_armature(name, bones):
    """bones: list of (name, head, tail, parent, roll_deg). Returns the armature object."""
    arm = bpy.data.armatures.new(name)
    ao = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for b in bones:
        bn, h, t, par = b[0], b[1], b[2], b[3]
        roll = b[4] if len(b) > 4 else 0.0
        e = arm.edit_bones.new(bn)
        e.head = h
        e.tail = t
        e.roll = math.radians(roll)
        if par:
            e.parent = eb[par]
        eb[bn] = e
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return ao


def skin(ob, ao, weight_fn):
    """weight_fn(pos) -> dict bone -> weight. Normalised and limited to 4 influences."""
    groups = {}
    for v in ob.data.vertices:
        w = weight_fn(ob.matrix_world @ v.co)
        items = sorted(w.items(), key=lambda kv: -kv[1])[:4]
        tot = sum(x[1] for x in items)
        if tot <= 0:
            continue
        for bn, x in items:
            if x / tot < 0.01:
                continue
            g = groups.get(bn)
            if g is None:
                g = ob.vertex_groups.get(bn) or ob.vertex_groups.new(name=bn)
                groups[bn] = g
            g.add([v.index], x / tot, "REPLACE")
    mod = ob.modifiers.new("arm", "ARMATURE")
    mod.object = ao
    ob.parent = ao


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length, t


def chain_weights(p, segs, power=6.0, eps=1e-4):
    """segs: list of (bone, head, tail). Inverse-distance weights, so joints blend smoothly."""
    out = {}
    for bn, a, b in segs:
        d, _ = seg_dist(p, a, b)
        out[bn] = 1.0 / (d ** power + eps ** power)
    return out


# ---------------------------------------------------------------- vertex colour AO

def bake_ao(objs, samples=64, distance=0.35):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.light_settings.distance = distance
    sc.render.bake.target = "VERTEX_COLORS"
    for ob in objs:
        if not ob.data.color_attributes.get("ao"):
            ob.data.color_attributes.new("ao", "FLOAT_COLOR", "POINT")
        ob.data.color_attributes.active_color = ob.data.color_attributes["ao"]
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="AO")


def edge_mask(me):
    """How sharply convex each vertex is, 0 to 1, for worn edges."""
    bm = bmesh.new()
    bm.from_mesh(me)
    out = [0.0] * len(bm.verts)
    for v in bm.verts:
        ks = []
        for e in v.link_edges:
            if len(e.link_faces) == 2:
                ks.append(e.calc_face_angle_signed(0.0) / max(e.calc_length(), 0.004))
        if ks:
            out[v.index] = smoothstep(9.0, 45.0, max(ks) * 0.6 + sum(ks) / len(ks) * 0.4)
    bm.free()
    return out


def rest_uvs(ob):
    """Stores the rest position in two UV sets (Godot axes), which is how shaders/surf.gdshader maps its textures."""
    me = ob.data
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="rest_xy")
    me.uv_layers.new(name="rest_z")
    mw = ob.matrix_world
    pos = [mw @ v.co for v in me.vertices]
    a = me.uv_layers["rest_xy"].data
    b = me.uv_layers["rest_z"].data
    for loop in me.loops:
        q = pos[loop.vertex_index]
        a[loop.index].uv = (q.x, q.z)
        b[loop.index].uv = (-q.y, 0.0)


def finish(objs, samples=32, distance=0.25, mask=None, bake=True):
    """AO, edge wear, second-colour mask and rest-position UVs: everything the game's surface shader expects."""
    if bake:
        bake_ao(objs, samples=samples, distance=distance)
    for ob in objs:
        edges = edge_mask(ob.data)
        me = ob.data
        ao = me.color_attributes.get("ao")
        vals = [ao.data[i].color[0] for i in range(len(me.vertices))] if ao else [1.0] * len(me.vertices)
        if ao:
            me.color_attributes.remove(ao)
        col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        for i, v in enumerate(me.vertices):
            m = mask(ob, ob.matrix_world @ v.co) if mask else 0.0
            col.data[i].color = (max(0.3, vals[i]), edges[i], m, 1.0)
        me.color_attributes.active_color = col
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        rest_uvs(ob)


def write_colors(ob, fn):
    """fn(pos, ao) -> (r, g, b). Writes the final COLOR_0 from the baked AO."""
    me = ob.data
    ao = me.color_attributes.get("ao")
    col = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(me.vertices):
        a = ao.data[i].color[0] if ao else 1.0
        r, g, b = fn(ob.matrix_world @ v.co, a)
        col.data[i].color = (r, g, b, 1.0)
    if ao:
        me.color_attributes.remove(ao)
    col = me.color_attributes["Col"]
    me.color_attributes.active_color = col
    me.color_attributes.render_color_index = me.color_attributes.active_color_index


# ---------------------------------------------------------------- poses and actions

_G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # Godot (x, y, z) -> Blender (x, -z, y)


def godot_euler(x=0.0, y=0.0, z=0.0):
    """A rotation written the way the old Godot pivots were (degrees, Y*X*Z order, Godot axes), as a Blender matrix."""
    g = (Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X") @ Matrix.Rotation(math.radians(z), 3, "Z"))
    return _G2B @ g @ _G2B.inverted()


def godot_vec(x=0.0, y=0.0, z=0.0):
    return _G2B @ Vector((x, y, z))


class Poser:
    """Keys poses written per bone as world-aligned rotations relative to the parent, like hierarchical pivots."""

    def __init__(self, ao):
        self.ao = ao
        self.rest = {b.name: b.matrix_local.to_3x3() for b in ao.data.bones}

    def new_action(self, name, loop=True):
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        self.ao.animation_data_create()
        self.ao.animation_data.action = act
        self.loop = loop
        self.act = act
        return act

    def key(self, frame, pose, move=None):
        """pose: bone -> (x, y, z) degrees in Godot axes. move: bone -> (x, y, z) offset in Godot metres."""
        for pb in self.ao.pose.bones:
            e = pose.get(pb.name, (0, 0, 0))
            R = self.rest[pb.name]
            q = (R.inverted() @ godot_euler(*e) @ R).to_quaternion()
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=frame)
            off = (move or {}).get(pb.name, (0, 0, 0))
            pb.location = R.inverted() @ godot_vec(*off)
            pb.keyframe_insert("location", frame=frame)
            pb.scale = (1, 1, 1)

    def finish(self):
        if self.loop:
            slot = self.ao.animation_data.action_slot
            cb = anim_utils.action_get_channelbag_for_slot(self.act, slot)
            for fc in cb.fcurves:
                fc.modifiers.new("CYCLES")
        self.ao.animation_data.action = None


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animation_mode="ACTIONS",
                              export_apply=False, export_morph=True, export_skins=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_force_sampling=True, export_frame_step=1,
                              export_def_bones=False, export_optimize_animation_size=False, export_yup=True)


def preview(path, target=Vector((0, 0, 1.1)), dist=4.2, yaw=25.0, height=0.25, res=(640, 720), lens=55):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    w = sc.world or bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.65, 0.8, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    cam = bpy.data.objects.get("PrevCam")
    if not cam:
        cam = bpy.data.objects.new("PrevCam", bpy.data.cameras.new("PrevCam"))
        sc.collection.objects.link(cam)
        sun = bpy.data.objects.new("PrevSun", bpy.data.lights.new("PrevSun", "SUN"))
        sun.data.energy = 3.5
        sun.rotation_euler = Euler((math.radians(50), math.radians(10), math.radians(-35)))
        sc.collection.objects.link(sun)
    cam.data.lens = lens
    a = math.radians(yaw)
    cam.location = target + Vector((math.sin(a) * dist, -math.cos(a) * dist, height + dist * 0.08))
    d = target - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- a small kit for machines and creatures made of moving parts

def G(x, y, z):
    """Godot coordinates to Blender."""
    return Vector((x, -z, y))


PALETTE = {}


def paint(**kw):
    """paint(paint_body=((r, g, b), rough, metal[, glow strength])) declares materials."""
    for n, v in kw.items():
        material(n, v[0], v[1], v[2], v[3] if len(v) > 3 else 0.0)


def bx(mat, c, size, bevel=0.35, rot=(0, 0, 0), n=5):
    """A rounded box. c, size and rot (degrees) in Godot axes."""
    v, f = rbox(Vector(), (size[0], size[2], size[1]), bevel, n)
    R = godot_euler(*rot)
    return [R @ p + G(*c) for p in v], f, mat


def el(mat, c, r, nu=22, nv=14, rough=0.0, freq=3.0, rot=(0, 0, 0), seed=0.0):
    """An ellipsoid, roughened into rock or fur when `rough` is above zero."""
    from mathutils import noise
    v, f = ellipsoid(Vector(), (r[0], r[2], r[1]), nu, nv)
    R = godot_euler(*rot)
    o = Vector((seed, seed * 0.7, 3.1))
    out = []
    for p in v:
        k = 1.0 + (noise.noise(p * freq + o) * rough if rough else 0.0)
        out.append(R @ (p * k) + G(*c))
    return out, f, mat


def tb(mat, pts, radii, n=14, flat=1.0, hint=(0, 0, 1), p=2.0):
    """A tube through Godot points. radii: one number per point; flat squashes it across `hint`."""
    P_ = [G(*q) for q in pts]
    v, f = tube(P_, [(r, r * flat) for r in radii], n, up_hint=G(*hint), p=p)
    return v, f, mat


def cy(mat, a, b, r0, r1=None, n=20):
    return tb(mat, [a, b], [r0, r0 if r1 is None else r1], n, hint=(0.3, 0.2, 1) if abs(a[2] - b[2]) < abs(a[1] - b[1]) + abs(a[0] - b[0]) else (0, 1, 0))


def rg(mat, c, axis, radius, thick, n=36, k=8, squash=1.0, p=2.0):
    """A ring around an axis."""
    ax = G(*axis).normalized()
    u = ax.orthogonal().normalized()
    w = ax.cross(u).normalized()
    secs = []
    for i in range(n):
        t = 2 * math.pi * i / n
        d = u * math.cos(t) + w * math.sin(t)
        secs.append(ring(G(*c) + d * radius, d, ax, thick, thick * squash, k, p))
    v, f = loft(secs, k, closed=True)
    return v, f, mat


def mirror_x(pieces):
    out = []
    for v, f, m in pieces:
        out.append(([Vector((-p.x, p.y, p.z)) for p in v], [tuple(reversed(q)) for q in f], m))
    return out


class Thing:
    """A model made of named parts, each with its origin at its hinge."""

    def __init__(self, name):
        self.name = name
        self.obs = {}

    def part(self, name, pivot, pieces, parent=None, subdiv=0):
        """pivot in Godot model space; pieces are given relative to the pivot."""
        v, f, m = merge(*pieces)
        ob = make_obj(name, v, f, m, subdiv=subdiv)
        ob.location = G(*pivot)
        self.obs[name] = ob
        if parent:
            bpy.context.view_layer.update()
            ob.parent = self.obs[parent]
            ob.matrix_parent_inverse = self.obs[parent].matrix_world.inverted()
        return ob

    def save(self, out, prev="", samples=24, distance=0.3, view=None, mask=None):
        bpy.context.view_layer.update()
        obs = list(self.obs.values())
        finish(obs, samples=samples, distance=distance, mask=mask)
        if prev:
            os_ = __import__("os")
            os_.makedirs(prev, exist_ok=True)
            t, d, yaw = view or ((0, 0.9, 0), 4.0, -30)
            preview(os_.path.join(prev, self.name + ".png"), target=G(*t), dist=d, yaw=yaw, height=0.25, res=(420, 420))
        export(f"{out}/{self.name}.glb", obs)
        print(self.name, "DONE", sum(len(o.data.polygons) for o in obs))
        for o in obs:
            bpy.data.objects.remove(o)
        self.obs = {}
