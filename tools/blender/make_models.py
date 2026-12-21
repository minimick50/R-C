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


def _hull_sec(y, U=12, strakes=6, lap=0.014):
    """Section points from the deck edge down to the keel (right side), with
    clinker laps: each strake's lower edge stands proud of the one below."""
    w = _half_width(y)
    zt = _deck_z(y)
    zb = _keel_z(y)
    def at(u):
        th = u * math.pi / 2
        return (w * math.sin(th) ** 0.55, zb + (zt - zb) * (1 - math.cos(th)) ** 0.8)
    pts = []
    fade = min(max(w / 0.12, 0.0), 1.0)
    for k in range(strakes):
        ua = 1.0 - k / strakes
        ub = 1.0 - (k + 1) / strakes
        for (t, o) in ((0.0, 0.0), (0.5, 0.5), (1.0, 1.0)):
            u = ua + (ub - ua) * t
            x, z = at(u)
            x2, z2 = at(min(u + 0.01, 1.0))
            x1, z1 = at(max(u - 0.01, 0.0))
            tx, tz = x2 - x1, z2 - z1
            L = math.hypot(tx, tz) or 1.0
            nx, nz = tz / L, -tx / L
            if nx < 0:
                nx, nz = -nx, -nz
            off = lap * o * fade
            pts.append((x + nx * off, z + nz * off, k))
    return pts


def hull(name="ship_hull", full=False):
    FULL[0] = full
    for part in ("hull", "band"):
        reset()
        bm = bmesh.new()
        grid = {1: [], -1: []}
        for side in (1, -1):
            for y in STATIONS:
                row = []
                for (x, z, k) in _hull_sec(y):
                    keep = (k == 0) if part == "band" else (k > 0)
                    if keep:
                        row.append(bm.verts.new((side * x, y, z)))
                grid[side].append(row)
        for side in (1, -1):
            g = grid[side]
            for i in range(len(g) - 1):
                for j in range(len(g[i]) - 1):
                    a, b, c, d = g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]
                    try:
                        if side > 0:
                            bm.faces.new((a, b, c, d))
                        else:
                            bm.faces.new((a, d, c, b))
                    except ValueError:
                        pass
        if part == "hull":
            y = STATIONS[0]
            sec = _hull_sec(y)
            ring = [bm.verts.new((-x, y, z)) for (x, z, k) in sec] + [bm.verts.new((x, y, z)) for (x, z, k) in reversed(sec)]
            try:
                bm.faces.new(ring)
            except ValueError:
                pass
        me = bpy.data.meshes.new(part)
        bm.to_mesh(me)
        obj = bpy.data.objects.new(part, me)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.shade_smooth()
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(40)
        export(name if part == "hull" else name.replace("hull", "band"))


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
    uv_layer = bm.loops.layers.uv.new("UVMap")
    N = 12
    grid = []
    for i in range(N + 1):
        row = []
        for j in range(N + 1):
            x = i / N - 0.5
            z = j / N - 0.5
            belly = (1 - (2 * x) ** 2) * (1 - (2 * z) ** 2 * 0.7) * 0.14 * (1.15 - z * 0.3)
            foot = (1 - (2 * x) ** 2) * 0.05 * max(0.0, -z * 2) ** 2
            row.append(bm.verts.new((x, belly, z - foot)))
        grid.append(row)
    for i in range(N):
        for j in range(N):
            f = bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
            for loop, (ii, jj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv_layer].uv = (ii / N, jj / N)
    _mesh_obj("sail", bm)
    export("sail_billow")


def stern_cabin():
    # Unit cabin: 1 wide (x), 1 tall (z), 1 deep (y, front at +y), base at z 0.
    gm = GM()
    def slab(x0, x1, y0, y1, z0, z1):
        c = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        v = [gm.bm.verts.new(p) for p in c]
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            try:
                gm.bm.faces.new([v[i] for i in f])
            except ValueError:
                pass
    slab(-0.5, 0.5, -0.5, 0.5, 0.0, 0.82)
    gm.done("cabin_walls", 30)
    gm = GM()
    # A barrel roof with overhanging eaves.
    rows = []
    for i in range(13):
        a = math.pi * i / 12
        x = math.cos(a) * 0.6
        z = 0.8 + math.sin(a) * 0.22
        rows.append((x, z))
    front = [gm.bm.verts.new((x, 0.6, z)) for (x, z) in rows]
    back = [gm.bm.verts.new((x, -0.6, z)) for (x, z) in rows]
    fi = [gm.bm.verts.new((x * 0.9, 0.6, z - 0.06)) for (x, z) in rows]
    bi = [gm.bm.verts.new((x * 0.9, -0.6, z - 0.06)) for (x, z) in rows]
    for i in range(12):
        gm.bm.faces.new((front[i], back[i], back[i + 1], front[i + 1]))
        gm.bm.faces.new((fi[i], fi[i + 1], bi[i + 1], bi[i]))
        gm.bm.faces.new((front[i], front[i + 1], fi[i + 1], fi[i]))
        gm.bm.faces.new((back[i], bi[i], bi[i + 1], back[i + 1]))
    gm.bm.faces.new((front[0], fi[0], bi[0], back[0]))
    gm.bm.faces.new((front[12], back[12], bi[12], fi[12]))
    gm.done("cabin_roof", 35)
    gm = GM()
    # Window frames and a door, standing just proud of the walls.
    for x in (-0.25, 0.25):
        slab(x - 0.13, x + 0.13, -0.53, -0.5, 0.3, 0.62)
    for y in (-0.22, 0.22):
        for s_ in (-1, 1):
            slab(s_ * 0.53, s_ * 0.5, y - 0.12, y + 0.12, 0.34, 0.6)
    slab(-0.17, 0.17, 0.5, 0.53, 0.0, 0.66)
    gm.done("cabin_trim", 30)
    gm = GM()
    for x in (-0.25, 0.25):
        slab(x - 0.09, x + 0.09, -0.545, -0.53, 0.34, 0.58)
    for y in (-0.22, 0.22):
        for s_ in (-1, 1):
            slab(s_ * 0.545, s_ * 0.53, y - 0.08, y + 0.08, 0.38, 0.56)
    gm.done("cabin_glass", 30)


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


# ---------------------------------------------------------------- player skiff
# Built straight in Godot's boat coordinates (metres; x right, y up, bow at -z)
# so boat.gd places every part at the origin. G() turns a Godot point into
# Blender's Z-up, front-at-+Y space; the exporter turns it back.
def G(x, y, z):
    return (x, -z, y)


def clamp01(v):
    return min(max(v, 0.0), 1.0)


def lerp(a, b, t):
    return a + (b - a) * t


def sk_w(z):
    if z < -0.4:
        return 1.25 * math.sin(clamp01((z + 3.4) / 3.0) * math.pi * 0.5)
    return lerp(1.25, 0.98, clamp01((z + 0.4) / 3.2))


def sk_sheer(z):
    return 0.95 + clamp01((-z - 0.6) / 2.8) ** 2 * 0.55 + clamp01((z - 1.2) / 1.6) ** 2 * 0.2


def sk_keel(z):
    mid = -0.62
    if z < -1.0:
        return lerp(mid, sk_sheer(z) - 0.2, clamp01((-z - 1.0) / 2.4) ** 1.6)
    return lerp(mid, -0.3, clamp01((z - 0.5) / 2.3))


def sk_pt(z, u, side, off=0.0):
    w = max(sk_w(z), 0.0)
    top, bot = sk_sheer(z), sk_keel(z)
    a = u * math.pi * 0.5
    x = side * w * math.cos(a)
    y = top - (top - bot) * math.sin(a)
    nx = side * (top - bot) * math.cos(a)
    ny = -w * math.sin(a)
    L = math.hypot(nx, ny) or 1.0
    return (x + nx / L * off, y + ny / L * off, z)


SK_Z = [lerp(-3.4, 2.8, (i / 40.0) ** 0.85) for i in range(41)]


class GM:
    """A mesh built from Godot-space points."""
    def __init__(self):
        self.bm = bmesh.new()

    def v(self, p):
        return self.bm.verts.new(G(*p))

    def f(self, *vs):
        try:
            return self.bm.faces.new(vs)
        except ValueError:
            return None

    def done(self, name, smooth=None, recalc=True):
        if recalc:
            bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        obj = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.shade_smooth()
        if smooth is not None:
            me.use_auto_smooth = True
            me.auto_smooth_angle = math.radians(smooth)
        export(name)
        reset()


def v3(a):
    return list(a)


def vsub(a, b):
    return [a[0] - b[0], a[1] - b[1], a[2] - b[2]]


def vadd(a, b, k=1.0):
    return [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k]


def vcross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def vnorm(a):
    L = math.sqrt(a[0] ** 2 + a[1] ** 2 + a[2] ** 2) or 1.0
    return [a[0] / L, a[1] / L, a[2] / L]


def sweep(gm, path, w, h, side_ref=None, caps=True, up_ref=(0, 1, 0)):
    """A rectangular bar along a path of Godot points."""
    rings = []
    n = len(path)
    for i, p in enumerate(path):
        t = vnorm(vsub(path[min(i + 1, n - 1)], path[max(i - 1, 0)]))
        s = vnorm(side_ref) if side_ref else vnorm(vcross(t, list(up_ref)))
        u = vnorm(vcross(s, t))
        ring = []
        for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            ring.append(gm.v(vadd(vadd(p, s, a * w * 0.5), u, b * h * 0.5)))
        rings.append(ring)
    for k in range(n - 1):
        for i in range(4):
            j = (i + 1) % 4
            gm.f(rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
    if caps:
        gm.f(*rings[0])
        gm.f(*reversed(rings[-1]))


def lathe_at(gm, centre, prof, segs=10, axis="y"):
    """Revolve (radius, height) points around an axis through centre."""
    rings = []
    for (r, hgt) in prof:
        ring = []
        for i in range(segs):
            a = i / segs * math.tau
            c, s_ = math.cos(a) * r, math.sin(a) * r
            if axis == "y":
                p = (centre[0] + c, centre[1] + hgt, centre[2] + s_)
            else:
                p = (centre[0] + c, centre[1] + s_, centre[2] - hgt)
            ring.append(gm.v(p))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            j = (i + 1) % segs
            gm.f(rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
    if prof[0][0] > 0:
        gm.f(*reversed(rings[0]))
    if prof[-1][0] > 0:
        gm.f(*rings[-1])


STRAKES = 6
LAP = 0.035


def _section(z, u0, u1, k0, k1, side):
    """Clinker section points for strakes k0..k1-1 between u0 and u1 (top down)."""
    pts = []
    lap = LAP * clamp01(sk_w(z) / 0.35)
    for k in range(k0, k1):
        ua = k / STRAKES
        ub = (k + 1) / STRAKES
        for (t, o) in ((0.0, 0.0), (0.5, 0.5), (1.0, 1.0)):
            pts.append(sk_pt(z, lerp(ua, ub, t), side, lap * o))
    return pts


def skiff_shell(name, k0, k1):
    gm = GM()
    for side in (-1.0, 1.0):
        grid = [[gm.v(p) for p in _section(z, 0, 1, k0, k1, side)] for z in SK_Z]
        for i in range(len(grid) - 1):
            for j in range(len(grid[i]) - 1):
                a, b, c, d = grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]
                if side > 0:
                    gm.f(a, b, c, d)
                else:
                    gm.f(a, d, c, b)
    gm.done(name, 38, recalc=False)


def skiff_inner():
    gm = GM()
    for side in (-1.0, 1.0):
        grid = [[gm.v(sk_pt(z, u, side, -0.07)) for u in (0.0, 0.1, 0.2, 0.32, 0.45)] for z in SK_Z]
        for i in range(len(grid) - 1):
            for j in range(len(grid[i]) - 1):
                a, b, c, d = grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]
                if side > 0:
                    gm.f(a, d, c, b)
                else:
                    gm.f(a, b, c, d)
    gm.done("skiff_inner", 40, recalc=False)


def skiff_ribs():
    gm = GM()
    z = -2.7
    while z < 1.25:
        for side in (-1.0, 1.0):
            path = [sk_pt(z, u, side, -0.095) for u in (0.0, 0.1, 0.2, 0.3, 0.42)]
            path[0] = (path[0][0], path[0][1] - 0.02, path[0][2])
            sweep(gm, path, 0.06, 0.05, side_ref=(0, 0, 1))
        z += 0.42
    gm.done("skiff_ribs", 30)


def skiff_rails():
    gm = GM()
    for side in (-1.0, 1.0):
        path = []
        for z in reversed(SK_Z):
            x, y, _ = sk_pt(z, 0.0, side, 0.0)
            path.append((x - side * 0.03, y + 0.035, z + 0.02 if z > 2.79 else z))
        sweep(gm, path, 0.15, 0.07)
    path = [(sk_pt(2.8, 0.0, s, 0.0)[0] * 0.98, sk_sheer(2.8) + 0.035, 2.8) for s in (-1.0, 1.0)]
    sweep(gm, path, 0.12, 0.07)
    gm.done("skiff_rail", 35)


def skiff_keel():
    gm = GM()
    path = [(0.0, sk_keel(2.82) - 0.02, 2.86)]
    for z in reversed(SK_Z[1:-1]):
        path.append((0.0, sk_keel(z) - 0.03, z))
    path += [(0.0, sk_sheer(-3.4) - 0.12, -3.44), (0.0, sk_sheer(-3.4) + 0.05, -3.47), (0.0, sk_sheer(-3.4) + 0.24, -3.43)]
    sweep(gm, path, 0.11, 0.11, side_ref=(1, 0, 0))
    gm.done("skiff_keel", 35)


def skiff_transom():
    gm = GM()
    z = 2.8
    lap = LAP
    outline = [sk_pt(z, u / 12.0, 1.0, lap) for u in range(13)]
    outline += [sk_pt(z, u / 12.0, -1.0, lap) for u in range(12, -1, -1)]
    front = [gm.v((p[0], p[1], z - 0.02)) for p in outline]
    back = [gm.v((p[0] * 1.01, p[1], z + 0.04)) for p in outline]
    gm.f(*front)
    gm.f(*back)
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        gm.f(front[i], front[j], back[j], back[i])
    gm.done("skiff_transom", 30)
    # A carved moulding along the transom's lower curve.
    gm = GM()
    path = [sk_pt(z, 0.15 + u / 14.0 * 0.6, 1.0, lap) for u in range(15)]
    path = [(p[0] * 0.92, p[1] + 0.05, z + 0.05) for p in path]
    left = [(-p[0], p[1], p[2]) for p in reversed(path)]
    sweep(gm, left + path, 0.05, 0.05, side_ref=(0, 0, 1))
    gm.done("skiff_moulding", 35)


def _plank_slab(gm, z0, z1, x0, x1, ytop, inset, thick=0.04):
    zs = [z0]
    zz = z0
    while zz + 0.12 < z1:
        zz += 0.12
        zs.append(zz)
    zs.append(z1)
    left, right = [], []
    for z in zs:
        hw = sk_w(z) - inset
        a = max(x0, -hw)
        b = min(x1, hw)
        if b - a < 0.03:
            continue
        left.append((a, z))
        right.append((b, z))
    if len(left) < 2:
        return
    poly = left[::-1] + right
    poly = [left[i] for i in range(len(left) - 1, -1, -1)]
    poly = right + list(reversed(left))
    top = [gm.v((x, ytop, z)) for (x, z) in poly]
    bot = [gm.v((x, ytop - thick, z)) for (x, z) in poly]
    gm.f(*top)
    gm.f(*bot)
    n = len(poly)
    for i in range(n):
        j = (i + 1) % n
        gm.f(top[i], top[j], bot[j], bot[i])


def skiff_decks():
    gm = GM()
    pw, gap = 0.2, 0.02
    k = 0
    x = -1.3
    while x < 1.3:
        stagger = (k % 3) * 0.55
        zz = -3.2 + stagger - 1.6
        while zz < 1.3:
            a, b = max(zz, -3.2), min(zz + 1.6 - 0.025, 1.3)
            if b - a > 0.2:
                _plank_slab(gm, a, b, x + gap * 0.5, x + pw - gap * 0.5, 0.605, 0.1)
            zz += 1.6
        _plank_slab(gm, 1.32, 2.76, x + gap * 0.5, x + pw - gap * 0.5, 0.905, 0.12)
        x += pw
        k += 1
    gm.done("skiff_deck", 30)
    gm = GM()
    _plank_slab(gm, -3.25, 1.31, -2, 2, 0.58, 0.08, 0.06)
    gm.done("skiff_deckbase", 30)
    gm = GM()
    _plank_slab(gm, 1.3, 2.78, -2, 2, 0.885, 0.1, 0.33)
    sweep(gm, [(-0.75, 0.9, 1.3), (0.75, 0.9, 1.3)], 0.06, 0.06, side_ref=(0, 0, 1))
    for (y, z) in ((0.715, 1.12), (0.645, 0.97)):
        _plank_slab(gm, z, z + 0.18, -0.36, 0.36, y + 0.0, 0.0, 0.09)
    gm.done("skiff_qdeck", 30)


def skiff_balustrade():
    posts = []
    z = 1.5
    while z < 2.65:
        for side in (-1.0, 1.0):
            posts.append((side * (sk_w(z) - 0.05), z))
        z += 0.24
    x = -0.66
    while x < 0.7:
        posts.append((x, 2.76))
        x += 0.22
    gm = GM()
    for (x, z) in posts:
        y0 = sk_sheer(z) + 0.07
        h = 0.36
        prof = [(0.03, 0.0), (0.045, h * 0.12), (0.025, h * 0.25), (0.052, h * 0.55), (0.025, h * 0.85), (0.04, h)]
        lathe_at(gm, (x, y0, z), prof, 8)
    for side in (-1.0, 1.0):
        lathe_at(gm, (side * (sk_w(1.32) - 0.05), sk_sheer(1.32) + 0.04, 1.32),
            [(0.06, 0.0), (0.06, 0.48), (0.08, 0.5), (0.08, 0.55), (0.0, 0.62)], 8)
    gm.done("skiff_balusters", 40)
    gm = GM()
    path = []
    for z in (1.33, 1.6, 1.9, 2.2, 2.5, 2.7):
        path.append((sk_w(z) - 0.05, sk_sheer(z) + 0.45, z))
    path.append((0.8, sk_sheer(2.8) + 0.45, 2.77))
    path += [(-p[0], p[1], p[2]) for p in reversed(path)]
    sweep(gm, path, 0.1, 0.055)
    gm.done("skiff_handrail", 35)


def skiff_rudder():
    # Origin is the pivot on the transom; the blade trails aft (+z).
    gm = GM()
    outline = [(0.0, 0.62), (0.0, -0.6), (0.2, -0.72), (0.62, -0.62), (0.66, -0.25), (0.5, 0.12), (0.26, 0.42), (0.16, 0.62)]
    th = 0.05
    a = [gm.v((-th, y, z + 0.06)) for (z, y) in outline]
    b = [gm.v((th, y, z + 0.06)) for (z, y) in outline]
    gm.f(*a)
    gm.f(*b)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        gm.f(a[i], a[j], b[j], b[i])
    gm.done("skiff_rudder", 30)


def _rot(p, rx, ry, rz):
    x, y, z = p
    a = math.radians(rx)
    y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
    a = math.radians(ry)
    x, z = x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
    a = math.radians(rz)
    x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
    return (x, y, z)


def blob(name, parts, voxel=0.03, smooth=8, ratio=0.35, floor=None):
    """Fuse stretched spheres (Godot coords: centre, radii, rotation in degrees)
    into one smooth carved shape."""
    reset()
    bm = bmesh.new()
    for part in parts:
        c, r = part[0], part[1]
        rot = part[2] if len(part) > 2 else (0, 0, 0)
        tmp = bmesh.new()
        bmesh.ops.create_uvsphere(tmp, u_segments=20, v_segments=12, radius=1.0)
        for v in tmp.verts:
            q = _rot((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]), *rot)
            v.co = G(q[0] + c[0], q[1] + c[1], q[2] + c[2])
        me_t = bpy.data.meshes.new("t")
        tmp.to_mesh(me_t)
        bm.from_mesh(me_t)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    rm = obj.modifiers.new("rm", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = voxel
    bpy.ops.object.modifier_apply(modifier="rm")
    sm = obj.modifiers.new("sm", "SMOOTH")
    sm.factor = 0.9
    sm.iterations = smooth
    bpy.ops.object.modifier_apply(modifier="sm")
    if floor is not None:
        bm2 = bmesh.new()
        bm2.from_mesh(obj.data)
        res = bmesh.ops.bisect_plane(bm2, geom=bm2.verts[:] + bm2.edges[:] + bm2.faces[:], plane_co=(0, 0, floor), plane_no=(0, 0, -1), clear_outer=True)
        cut = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if cut:
            bmesh.ops.holes_fill(bm2, edges=cut, sides=0)
        bmesh.ops.triangulate(bm2, faces=bm2.faces)
        bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
        bm2.to_mesh(obj.data)
    dec = obj.modifiers.new("dec", "DECIMATE")
    dec.ratio = ratio
    bpy.ops.object.modifier_apply(modifier="dec")
    bpy.ops.object.shade_smooth()
    export(name)


def trunks():
    # Broadleaf trunks for a 5.5 m tree, base at 0; branch tips sit under the canopy puffs.
    import random
    def chain(parts, pts, r0, r1, step=0.12):
        total = 0.0
        for i in range(len(pts) - 1):
            total += math.dist(pts[i], pts[i + 1])
        d = 0.0
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            L = math.dist(a, b)
            n = max(1, int(L / step))
            for k in range(n):
                t = k / n
                p = [a[j] + (b[j] - a[j]) * t for j in range(3)]
                r = r0 + (r1 - r0) * ((d + L * t) / total)
                parts.append((tuple(p), (r, r, r)))
            d += L
    for name, seed in (("trunk_a", 3), ("trunk_b", 8)):
        rnd = random.Random(seed)
        parts = []
        spine = [(0, 0, 0), (0.12, 1.2, 0.05), (-0.05, 2.4, 0.1), (0.1, 3.5, -0.05), (0.0, 4.6, 0.0)]
        chain(parts, spine, 0.34, 0.2)
        for k in range(4):
            a = k / 4 * math.tau + rnd.uniform(-0.3, 0.3)
            chain(parts, [(0, 0.35, 0), (math.cos(a) * 0.45, 0.12, math.sin(a) * 0.45), (math.cos(a) * 0.8, -0.05, math.sin(a) * 0.8)], 0.2, 0.08, 0.08)
        for k in range(5):
            a = k / 5 * math.tau + 0.3
            y0 = 3.2 + (k % 2) * 0.5
            mid = (math.cos(a) * 0.55, y0 + 0.75, math.sin(a) * 0.55)
            tip = (math.cos(a) * 1.05, y0 + 1.6 + rnd.uniform(-0.2, 0.2), math.sin(a) * 1.05)
            chain(parts, [(0, y0, 0), mid, tip], 0.15, 0.07, 0.08)
        blob(name, parts, 0.045, 5, 0.25)


def clouds():
    import random
    for n, seed in (("cloud_a", 2), ("cloud_b", 9), ("cloud_c", 17)):
        rnd = random.Random(seed)
        parts = []
        k = rnd.randint(5, 7)
        for i in range(k):
            t = i / (k - 1) - 0.5
            r = 0.55 * (1.0 - abs(t) * 0.9) + rnd.uniform(0.05, 0.15)
            parts.append(((t * 2.4 + rnd.uniform(-0.1, 0.1), r * 0.35, rnd.uniform(-0.25, 0.25)), (r, r * 0.9, r * 0.85)))
        for i in range(rnd.randint(2, 4)):
            parts.append(((rnd.uniform(-0.7, 0.7), rnd.uniform(0.45, 0.7), rnd.uniform(-0.2, 0.2)), (rnd.uniform(0.3, 0.42),) * 3))
        parts.append(((0, 0.0, 0), (1.5, 0.28, 0.6)))
        blob(n, parts, 0.05, 6, 0.3, floor=-0.12)


def figurehead():
    # A carved seabird under the bowsprit, wings swept back along the bow.
    parts = [
        ((0, 1.08, -3.52), (0.17, 0.19, 0.3), (-12, 0, 0)),
        ((0, 1.17, -3.7), (0.16, 0.18, 0.17)),
        ((0, 1.27, -3.82), (0.1, 0.13, 0.1), (-25, 0, 0)),
        ((0, 1.37, -3.89), (0.12, 0.115, 0.14)),
        ((0, 1.02, -3.22), (0.09, 0.04, 0.17), (8, 0, 0)),
    ]
    for sd in (-1, 1):
        parts.append(((sd * 0.19, 1.2, -3.3), (0.045, 0.15, 0.42), (14, sd * 12, sd * -18)))
        parts.append(((sd * 0.23, 1.26, -3.05), (0.04, 0.11, 0.3), (18, sd * 16, sd * -20)))
    blob("figure_bird", parts, 0.018, 6, 0.4)

    gm = GM()
    lathe_at(gm, (0, 1.32, -3.98), [(0.075, 0.0), (0.06, 0.08), (0.03, 0.16), (0.0, 0.22)], 10, axis="z")
    gm.done("figure_beak", 40)
    gm = GM()
    for side in (-1, 1):
        for k in range(3):
            p0 = (side * (0.21 + k * 0.012), 1.3 - k * 0.045, -3.0 + k * 0.02)
            p1 = (side * (0.25 + k * 0.012), 1.36 - k * 0.045, -2.8 + k * 0.035)
            sweep(gm, [p0, p1], 0.05, 0.05)
    gm.done("figure_tips", 40)


def crows_nest():
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.12, -0.05), (0.3, -0.04), (0.42, 0.0), (0.44, 0.12), (0.46, 0.3), (0.49, 0.33), (0.49, 0.37), (0.4, 0.37), (0.38, 0.06), (0.12, 0.06)], 20)
    gm.done("crows_nest", 40)


def swivel_gun():
    gm = GM()
    prof = [(0.0, -0.36), (0.05, -0.38), (0.06, -0.33), (0.03, -0.3), (0.12, -0.27), (0.14, -0.22), (0.13, -0.05),
        (0.145, -0.03), (0.145, 0.02), (0.11, 0.04), (0.095, 0.45), (0.115, 0.47), (0.115, 0.52), (0.1, 0.56), (0.13, 0.62),
        (0.13, 0.66), (0.07, 0.66), (0.07, 0.5)]
    lathe_at(gm, (0, 0, 0), prof, 16, axis="z")
    gm.done("swivel_barrel", 35)
    gm = GM()
    sweep(gm, [(-0.17, 0.0, 0.0), (-0.17, -0.18, 0.0), (0.0, -0.24, 0.0), (0.17, -0.18, 0.0), (0.17, 0.0, 0.0)], 0.05, 0.08, side_ref=(0, 0, 1))
    gm.done("swivel_yoke", 35)


def crate():
    # Unit crate (1 m) with a raised frame and boards.
    gm = GM()
    h = 0.5
    def slab(x0, x1, y0, y1, z0, z1):
        c = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        v = [gm.v(p) for p in c]
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            gm.f(*[v[i] for i in f])
    slab(-0.46, 0.46, -0.46, 0.46, -0.46, 0.46)
    t = 0.07
    for a in (-1, 1):
        for b in (-1, 1):
            slab(a * h - t, a * h + t if a > 0 else a * h + t, -h, h, b * h - t, b * h + t)
            slab(-h, h, a * h - t, a * h + t, b * h - t, b * h + t)
            slab(a * h - t, a * h + t, b * h - t, b * h + t, -h, h)
    for a in (-1, 1):
        slab(-0.04, 0.04, -h + 0.05, h - 0.05, a * 0.49 - 0.02, a * 0.49 + 0.02)
    gm.done("crate_frame", 30)


def lantern():
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, -0.2), (0.13, -0.2), (0.13, -0.16), (0.1, -0.15)], 6)
    lathe_at(gm, (0, 0, 0), [(0.1, 0.15), (0.15, 0.15), (0.15, 0.18), (0.06, 0.3), (0.03, 0.32), (0.0, 0.33)], 6)
    lathe_at(gm, (0, 0.38, 0), [(0.035, -0.05), (0.045, 0.0), (0.035, 0.05)], 8)
    for i in range(6):
        a = i / 6 * math.tau
        x, z = math.cos(a) * 0.115, math.sin(a) * 0.115
        sweep(gm, [(x, -0.16, z), (x, 0.16, z)], 0.025, 0.025, side_ref=(math.cos(a + 1.57), 0, math.sin(a + 1.57)))
    gm.done("lantern_frame", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, -0.16), (0.1, -0.16), (0.115, 0.0), (0.1, 0.16), (0.0, 0.16)], 6)
    gm.done("lantern_glass", 30)


def anchor():
    gm = GM()
    sweep(gm, [(0, 0.55, 0), (0, -0.5, 0)], 0.07, 0.07, side_ref=(1, 0, 0))
    sweep(gm, [(-0.3, 0.42, 0), (0.3, 0.42, 0)], 0.06, 0.06, side_ref=(0, 1, 0))
    arm = []
    for i in range(9):
        a = math.pi * (1.1 + i / 8 * 0.8)
        arm.append((math.cos(a) * 0.42, -0.08 + math.sin(a) * 0.42, 0))
    sweep(gm, arm, 0.07, 0.07, side_ref=(0, 0, 1))
    for s in (-1, 1):
        tip = arm[0] if s < 0 else arm[-1]
        lathe_at(gm, (tip[0], tip[1] + 0.04, 0), [(0.0, -0.05), (0.08, 0.0), (0.0, 0.15)], 4)
    gm.done("anchor_iron", 35)
    gm = GM()
    lathe_at(gm, (0, 0.66, 0), [(0.06, -0.03), (0.1, -0.06), (0.13, 0.0), (0.1, 0.06), (0.06, 0.03)], 12, axis="z")
    gm.done("anchor_ring", 40)


def maw_head():
    # The Crimson Maw's figurehead: a sea-beast with open jaws, facing -z (Godot).
    parts = [
        ((0, 0.1, 0.3), (0.62, 0.6, 0.7)),
        ((0, -0.1, 1.1), (0.5, 0.55, 0.6)),
        ((0, 0.25, -0.6), (0.5, 0.32, 0.85)),
        ((0, 0.18, -1.35), (0.38, 0.26, 0.35)),
        ((0, -0.55, -0.45), (0.42, 0.2, 0.9), (-12, 0, 0)),
        ((0, -0.74, -1.2), (0.32, 0.17, 0.3)),
    ]
    for sd in (-1, 1):
        parts.append(((sd * 0.36, 0.55, -0.15), (0.2, 0.15, 0.38)))
        parts.append(((sd * 0.36, 0.66, 0.45), (0.12, 0.12, 0.55), (22, 0, 0)))
        parts.append(((sd * 0.38, 0.9, 0.95), (0.08, 0.08, 0.35), (40, 0, 0)))
        parts.append(((sd * 0.62, 0.1, 0.75), (0.06, 0.55, 0.45), (0, sd * 15, 0)))
    blob("maw_head", parts, 0.04, 6, 0.35)
    gm = GM()
    for k in range(5):
        z = -1.45 + k * 0.3
        for s_ in (-1, 1):
            x = s_ * (0.22 + k * 0.06)
            lathe_at(gm, (x, 0.0, z), [(0.08, 0.0), (0.0, -0.22)], 6)
            lathe_at(gm, (x * 0.95, -0.42 - k * 0.04, z + 0.1), [(0.065, 0.0), (0.0, 0.18)], 6)
    gm.done("maw_teeth", 40)


def _outward(bm):
    """Make sure a closed mesh's faces point out of it."""
    bm.normal_update()
    cx = sum(v.co.x for v in bm.verts) / len(bm.verts)
    cy = sum(v.co.y for v in bm.verts) / len(bm.verts)
    cz = sum(v.co.z for v in bm.verts) / len(bm.verts)
    score = 0.0
    for f in bm.faces:
        c = f.calc_center_median()
        score += f.normal.dot((c.x - cx, c.y - cy, c.z - cz)) * f.calc_area()
    if score < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    print("outward", score)


def rock(name, seed, squash=(1.0, 0.85, 1.0), cuts=12):
    """A chiselled rock: a lumpy ball sliced by random planes into big flat
    facets, edges softened. Godot units: radius about 1, flat base at y -0.35."""
    import random
    reset()
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    sx, sy, sz = squash
    for v in bm.verts:
        n = 1.0 + 0.08 * math.sin(v.co.x * 3.1 + seed) * math.cos(v.co.y * 2.7 + seed * 1.3)
        v.co = (v.co.x * sx * n, v.co.y * sz * n, v.co.z * sy * n)
    planes = []
    for i in range(cuts):
        a = rnd.uniform(0, math.tau)
        el = rnd.uniform(-0.15, 1.2)
        nrm = (math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))
        d = rnd.uniform(0.66, 0.9)
        planes.append((nrm, d))
    planes.append(((0.0, 0.0, -1.0), 0.35 * sy / 0.85))
    for (nrm, d) in planes:
        co = (nrm[0] * d * sx, nrm[1] * d * sz, nrm[2] * d * sy)
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=nrm, clear_outer=True)
        cut = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if cut:
            bmesh.ops.holes_fill(bm, edges=cut, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(28)]
    bmesh.ops.bevel(bm, geom=sharp, offset=0.035, segments=2, affect="EDGES", profile=0.5)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _outward(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()
    me.use_auto_smooth = True
    me.auto_smooth_angle = math.radians(32)
    export(name)


def rocks():
    rock("rock_a", 3, (1.05, 0.85, 0.95), 12)
    rock("rock_b", 11, (0.95, 0.8, 1.1), 14)
    rock("rock_c", 23, (0.85, 1.25, 0.9), 11)
    rock("rock_d", 37, (1.15, 0.6, 1.05), 13)


def columns():
    # Unit column parts in Godot space: shaft height 1 (y 0..1), radius ~0.55.
    def shaft(name, broken):
        import random
        rnd = random.Random(5)
        gm = GM()
        segs = 48
        rows = 10
        rings = []
        for r_ in range(rows + 1):
            y = r_ / rows
            ring = []
            for i in range(segs):
                a = i / segs * math.tau
                flute = 1.0 - 0.07 * max(0.0, math.cos(a * 12)) ** 2
                rad = (0.56 - 0.06 * y) * flute
                yy = y
                if broken and r_ == rows:
                    yy = 0.8 + 0.2 * (0.5 + 0.5 * math.sin(a * 3 + 1.0)) * (0.6 + 0.4 * rnd.random())
                ring.append(gm.v((math.cos(a) * rad, yy, math.sin(a) * rad)))
            rings.append(ring)
        for k in range(rows):
            for i in range(segs):
                j = (i + 1) % segs
                gm.f(rings[k][i], rings[k + 1][i], rings[k + 1][j], rings[k][j])
        gm.f(*rings[0])
        top = rings[-1]
        if broken:
            c = gm.v((0.05, 0.86, 0.02))
            for i in range(segs):
                gm.f(top[i], c, top[(i + 1) % segs])
        else:
            gm.f(*reversed(top))
        gm.done(name, 40)
    shaft("column_shaft", False)
    shaft("column_broken", True)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 0.0), (0.78, 0.0), (0.78, 0.18), (0.7, 0.2), (0.7, 0.24), (0.66, 0.27), (0.68, 0.32), (0.6, 0.36), (0.0, 0.36)], 32)
    gm.done("column_base", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 0.0), (0.5, 0.0), (0.56, 0.06), (0.64, 0.1), (0.72, 0.2), (0.76, 0.24), (0.0, 0.24)], 32)
    sl = [(x, y, z) for x in (-0.82, 0.82) for y in (0.24, 0.4) for z in (-0.82, 0.82)]
    v = [gm.v(p) for p in sl]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        gm.f(*[v[i] for i in f])
    gm.done("column_cap", 30)


FACES6 = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))


def slab(gm, x0, x1, y0, y1, z0, z1):
    v = [gm.v((x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    for f in FACES6:
        gm.f(*[v[i] for i in f])


def obox(gm, c, ax, ay, az):
    """A box from its centre and three half-axis vectors."""
    v = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                v.append(gm.v([c[i] + sx * ax[i] + sy * ay[i] + sz * az[i] for i in range(3)]))
    for f in FACES6:
        gm.f(*[v[i] for i in f])


def ring_y(gm, cy, R, r, segs=32, sides=6, cx=0.0, cz=0.0):
    rings = []
    for i in range(segs):
        a = i / segs * math.tau
        ring = []
        for k in range(sides):
            b = k / sides * math.tau
            rr = R + math.cos(b) * r
            ring.append(gm.v((cx + math.cos(a) * rr, cy + math.sin(b) * r, cz + math.sin(a) * rr)))
        rings.append(ring)
    for i in range(segs):
        for k in range(sides):
            gm.f(rings[i][k], rings[i][(k + 1) % sides], rings[(i + 1) % segs][(k + 1) % sides], rings[(i + 1) % segs][k])


def cyl_ab(gm, a, b, r, segs=8, caps=True, r2=None):
    t = vnorm(vsub(b, a))
    ref = (0, 1, 0) if abs(t[1]) < 0.9 else (1, 0, 0)
    s = vnorm(vcross(t, list(ref)))
    u = vnorm(vcross(s, t))
    r2 = r if r2 is None else r2
    ra, rb = [], []
    for i in range(segs):
        an = i / segs * math.tau
        d = vadd([0, 0, 0], vadd(vadd([0, 0, 0], s, math.cos(an)), u, math.sin(an)))
        ra.append(gm.v(vadd(a, d, r)))
        rb.append(gm.v(vadd(b, d, r2)))
    for i in range(segs):
        j = (i + 1) % segs
        gm.f(ra[i], ra[j], rb[j], rb[i])
    if caps:
        gm.f(*reversed(ra))
        gm.f(*rb)


def _stone_block(gm, a0, a1, y0, y1, rf, bulge=0.04, back=0.07):
    rows = [y0, y0 + 0.05, y1 - 0.05, y1]
    cols = [a0 + (a1 - a0) * t for t in (0.0, 0.1, 0.5, 0.9, 1.0)]
    def P(a, y, r):
        return (math.cos(a) * r, y, math.sin(a) * r)
    grid = []
    for ri, y in enumerate(rows):
        row = []
        for ci, a in enumerate(cols):
            inner = ri in (1, 2) and ci in (1, 2, 3)
            row.append(gm.v(P(a, y, rf(y) + (bulge if inner else 0.0))))
        grid.append(row)
    for ri in range(3):
        for ci in range(4):
            gm.f(grid[ri][ci], grid[ri][ci + 1], grid[ri + 1][ci + 1], grid[ri + 1][ci])
    loop = [(0, c) for c in range(5)] + [(r_, 4) for r_ in (1, 2, 3)] + [(3, c) for c in (3, 2, 1, 0)] + [(r_, 0) for r_ in (2, 1)]
    backs = [gm.v(P(cols[c], rows[r_], rf(rows[r_]) - back)) for (r_, c) in loop]
    n = len(loop)
    for i in range(n):
        j = (i + 1) % n
        a_, b_ = loop[i], loop[j]
        gm.f(grid[a_[0]][a_[1]], grid[b_[0]][b_[1]], backs[j], backs[i])
    gm.f(*reversed(backs))


def chest():
    # Treasure chest: base at y 0, front faces -z. The lid is built around its hinge (0, 0.7, 0.45).
    wood, iron = GM(), GM()
    slab(wood, -0.62, 0.62, 0.06, 0.12, -0.42, 0.42)
    for k in range(3):
        y0, y1 = 0.08 + k * 0.207, 0.08 + (k + 1) * 0.207 - 0.014
        for zz in (-1, 1):
            slab(wood, -0.65, 0.65, y0, y1, min(zz * 0.45, zz * 0.38), max(zz * 0.45, zz * 0.38))
        for xx in (-1, 1):
            slab(wood, min(xx * 0.645, xx * 0.58), max(xx * 0.645, xx * 0.58), y0, y1, -0.39, 0.39)
    wood.done("chest_box", 30)
    for xx in (-0.4, 0.4):
        for zz in (-1, 1):
            slab(iron, xx - 0.06, xx + 0.06, 0.03, 0.71, min(zz * 0.47, zz * 0.44), max(zz * 0.47, zz * 0.44))
            for y in (0.16, 0.38, 0.6):
                cyl_ab(iron, (xx, y, zz * 0.465), (xx, y, zz * 0.495), 0.024, 6)
    for xx in (-1, 1):
        for zz in (-1, 1):
            slab(iron, min(xx * 0.67, xx * 0.55), max(xx * 0.67, xx * 0.55), 0.0, 0.17, min(zz * 0.475, zz * 0.36), max(zz * 0.475, zz * 0.36))
    for zz in (-1, 1):
        slab(iron, -0.665, 0.665, 0.64, 0.71, min(zz * 0.468, zz * 0.43), max(zz * 0.468, zz * 0.43))
    for xx in (-1, 1):
        slab(iron, min(xx * 0.665, xx * 0.63), max(xx * 0.665, xx * 0.63), 0.64, 0.71, -0.45, 0.45)
    iron.done("chest_iron", 30)
    def arch(t, r):
        a = t * math.pi
        return (0.02 + math.sin(a) * r * 0.86, -0.45 - math.cos(a) * r)
    wood = GM()
    n = 7
    for k in range(n):
        t0, t1 = k / n + 0.006, (k + 1) / n - 0.006
        rows = []
        for r in (0.45, 0.39):
            for t in (t0, (t0 + t1) / 2, t1):
                y, z = arch(t, r)
                rows.append((y, z))
        order = [rows[0], rows[1], rows[2], rows[5], rows[4], rows[3]]
        l = [wood.v((-0.65, y, z)) for (y, z) in order]
        r_ = [wood.v((0.65, y, z)) for (y, z) in order]
        wood.f(*l)
        wood.f(*reversed(r_))
        for i in range(6):
            j = (i + 1) % 6
            wood.f(l[i], r_[i], r_[j], l[j])
    for xx in (-1, 1):
        a = [wood.v((xx * 0.6, *arch(i / 10, 0.4))) for i in range(11)]
        b = [wood.v((xx * 0.55, *arch(i / 10, 0.4))) for i in range(11)]
        wood.f(*a)
        wood.f(*reversed(b))
        for i in range(11):
            j = (i + 1) % 11
            wood.f(a[i], b[i], b[j], a[j])
    wood.done("chest_lid", 30)
    iron = GM()
    for (xx, w) in ((-0.4, 0.12), (0.4, 0.12), (-0.625, 0.08), (0.625, 0.08)):
        path = [(xx, *arch(i / 14, 0.462)) for i in range(15)]
        sweep(iron, path, w, 0.035, side_ref=(1, 0, 0))
        if abs(xx) < 0.5:
            for t in (0.12, 0.35, 0.65, 0.88):
                y, z = arch(t, 0.475)
                y2, z2 = arch(t, 0.505)
                cyl_ab(iron, (xx, y, z), (xx, y2, z2), 0.024, 6)
    for zz in (-0.918, 0.018):
        slab(iron, -0.665, 0.665, 0.0, 0.06, zz - 0.018, zz + 0.018)
    iron.done("chest_lidiron", 40)
    gm = GM()
    outline = [(-0.13, 0.1), (0.13, 0.1), (0.15, 0.02), (0.12, -0.12), (0.0, -0.22), (-0.12, -0.12), (-0.15, 0.02)]
    f = [gm.v((x, y, -0.975)) for (x, y) in outline]
    b = [gm.v((x * 1.12, y * 1.08, -0.93)) for (x, y) in outline]
    gm.f(*f)
    gm.f(*reversed(b))
    for i in range(7):
        j = (i + 1) % 7
        gm.f(f[i], b[i], b[j], f[j])
    gm.done("chest_lock", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0.972), [(0.0, 1.955), (0.04, 1.955), (0.04, 1.93), (0.0, 1.93)], 10, axis="z")
    slab(gm, -0.018, 0.018, -0.1, 0.0, -0.985, -0.96)
    gm.done("chest_key", 30)
    # The loot that shows once the lid is up.
    import random
    rnd = random.Random(7)
    gm = GM()
    for i in range(34):
        a, rr = rnd.uniform(0, math.tau), math.sqrt(rnd.random())
        x, z = math.cos(a) * rr * 0.46, math.sin(a) * rr * 0.28
        y = 0.42 + (1 - rr * rr) * 0.2 + rnd.uniform(-0.02, 0.02)
        t = vnorm([rnd.uniform(-0.6, 0.6), 1.0, rnd.uniform(-0.6, 0.6)])
        cyl_ab(gm, vadd([x, y, z], t, -0.014), vadd([x, y, z], t, 0.014), 0.085, 10)
    lathe_at(gm, (0, 0, 0), [(0.5, 0.3), (0.36, 0.44), (0.0, 0.58)], 12)
    gm.done("chest_loot", 30)


def _arc_block(gm, a0, a1, r0, r1, y0, y1, ch=0.05):
    """A chamfered kerb stone between two angles and two radii."""
    cols = [0.0, 0.5, 1.0]
    def P(t, r, y):
        a = a0 + (a1 - a0) * t
        return gm.v((math.cos(a) * r, y, math.sin(a) * r))
    ca = ch / ((r0 + r1) * 0.5) / (a1 - a0)
    rings = [[P(t, r1, y0) for t in cols] + [P(t, r0, y0) for t in reversed(cols)],
             [P(t, r1, y1 - ch) for t in cols] + [P(t, r0, y1 - ch) for t in reversed(cols)],
             [P(ca + (1 - 2 * ca) * t, r1 - ch, y1) for t in cols] + [P(ca + (1 - 2 * ca) * t, r0 + ch, y1) for t in reversed(cols)]]
    for k in range(2):
        for i in range(6):
            j = (i + 1) % 6
            gm.f(rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
    gm.f(*reversed(rings[0]))
    gm.f(*rings[2])


def vent():
    # Updraft ring: kerb stones around a dark well, and a pinwheel of wind lines that turns.
    import random
    rnd = random.Random(31)
    gm = GM()
    n = 11
    for k in range(n):
        g = 0.018
        a0, a1 = k / n * math.tau + g, (k + 1) / n * math.tau - g
        _arc_block(gm, a0, a1, 1.08 + rnd.uniform(-0.03, 0.03), 1.6 + rnd.uniform(-0.06, 0.1), -0.25, rnd.uniform(0.2, 0.36), 0.06)
    gm.done("vent_stones", 30)
    gm = GM()
    for arm in range(3):
        path = []
        for i in range(19):
            t = i / 18
            a = arm / 3 * math.tau + t * 2.9
            r = 0.12 + t * 0.82
            path.append((math.cos(a) * r, 0.12, math.sin(a) * r))
        rings = []
        for i, p in enumerate(path):
            w = 0.085 * math.sin(min(1.0, i / 18 * 1.15 + 0.08) * math.pi) + 0.012
            d = vnorm([p[0], 0, p[2]])
            rings.append((gm.v(vadd(list(p), d, w)), gm.v(vadd(list(p), d, -w))))
        for i in range(18):
            gm.f(rings[i][0], rings[i][1], rings[i + 1][1], rings[i + 1][0])
    gm.done("vent_swirl", None)


def cave_arch():
    # Rough voussoirs round a cave mouth 2.3 wide and 2.65 tall; faces +-z, base at y 0.
    import random
    rnd = random.Random(17)
    gm = GM()
    stones = []
    for sx in (-1, 1):
        y = 0.0
        for k in range(3):
            h = rnd.uniform(0.46, 0.58)
            stones.append((sx * 1.42, y + h * 0.5, 0.0, 0.29 + rnd.uniform(-0.02, 0.05), h * 0.5 - 0.02))
            y += h
    base = 1.52
    for (x, y, rot, hw, hh) in stones:
        j = rnd.uniform(-0.05, 0.05)
        obox(gm, (x + j * 0.5, y, j), (hw, j * 0.2, 0), (-j * 0.2, hh, 0), (0, 0, 0.42 + rnd.uniform(-0.05, 0.08)))
    m = 9
    for k in range(m):
        a = math.pi - (k + 0.5) / m * math.pi
        r = 1.42 + (0.1 if k == m // 2 else 0.0)
        c = (math.cos(a) * r, base + math.sin(a) * 1.3, rnd.uniform(-0.04, 0.04))
        rad = (math.cos(a), math.sin(a), 0)
        tan = (-math.sin(a), math.cos(a), 0)
        hr = 0.3 + (0.1 if k == m // 2 else rnd.uniform(-0.03, 0.05))
        ht = 1.42 * math.pi / m * 0.5 - 0.015
        obox(gm, c, [v * hr for v in rad], [v * ht for v in tan], (0, 0, 0.42 + rnd.uniform(-0.05, 0.08)))
    bmesh.ops.bevel(gm.bm, geom=gm.bm.edges[:], offset=0.05, segments=1, affect="EDGES", profile=0.5)
    gm.done("cave_arch", 25)


def windmill():
    # Tower base at y 0; door faces -z. Arms are built along +y from the hub.
    def rt(y):
        return 1.66 - y * 0.068
    gm = GM()
    for i in range(9):
        y0, y1 = i * 0.67 + 0.012, (i + 1) * 0.67 - 0.012
        n = 9
        off = 0.5 * (i % 2)
        for j in range(n):
            g = 0.018 / rt(y0)
            _stone_block(gm, (j + off) / n * math.tau + g, (j + 1 + off) / n * math.tau - g, y0, y1, rt, 0.045)
    gm.done("wm_stone", 36)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(rt(0) - 0.012, 0.0), (rt(6.03) - 0.012, 6.03)], 28)
    gm.done("wm_core", 40)
    a_, b_ = GM(), GM()
    rows = 6
    for r_ in range(rows):
        t0, t1 = r_ / rows, (r_ + 1) / rows
        R0 = 1.62 * (1 - t0) ** 0.85 + 0.05
        R1 = 1.62 * (1 - t1) ** 0.85 + 0.05
        y0, y1 = 6.0 + t0 * 1.95, 6.0 + t1 * 1.95 + 0.1
        n = max(7, int(16 * (1 - t0 * 0.6)))
        for j in range(n):
            a0 = (j + 0.5 * (r_ % 2)) / n * math.tau + 0.02
            a1 = (j + 1 + 0.5 * (r_ % 2)) / n * math.tau - 0.02
            am = (a0 + a1) * 0.5
            gm = a_ if (j * 7 + r_ * 3) % 5 < 3 else b_
            lo = [(math.cos(a) * (R0 + 0.07), y0 - (0.07 if a == am else 0.0), math.sin(a) * (R0 + 0.07)) for a in (a0, am, a1)]
            hi = [(math.cos(a) * R1, y1, math.sin(a) * R1) for a in (a0, am, a1)]
            li = [(math.cos(a) * (R0 - 0.02), y0, math.sin(a) * (R0 - 0.02)) for a in (a0, am, a1)]
            vl, vh, vi = [gm.v(p) for p in lo], [gm.v(p) for p in hi], [gm.v(p) for p in li]
            for i in range(2):
                gm.f(vl[i], vl[i + 1], vh[i + 1], vh[i])
                gm.f(vi[i + 1], vi[i], vh[i], vh[i + 1])
                gm.f(vi[i], vi[i + 1], vl[i + 1], vl[i])
            gm.f(vl[0], vh[0], vi[0])
            gm.f(vl[2], vi[2], vh[2])
    a_.done("wm_cap_a", 30)
    b_.done("wm_cap_b", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(1.0, 5.88), (1.42, 5.88), (1.5, 5.95), (1.5, 6.06), (1.0, 6.06)], 24)
    lathe_at(gm, (0, 0, 0), [(0.0, 7.8), (0.12, 7.86), (0.1, 7.98), (0.17, 8.08), (0.15, 8.2), (0.0, 8.28)], 12)
    cyl_ab(gm, (0, 5.6, -0.6), (0, 5.6, -1.62), 0.17, 10)
    gm.done("wm_trim", 35)
    gm = GM()
    sweep(gm, [(0, 0.0, 0), (0, 3.85, 0)], 0.11, 0.13, side_ref=(1, 0, 0))
    for x in (0.52, 0.98):
        slab(gm, x - 0.022, x + 0.022, 0.75, 3.72, 0.0, 0.05)
    for k in range(8):
        y = 0.78 + k * 0.417
        slab(gm, 0.0, 1.0, y - 0.022, y + 0.022, -0.01, 0.04)
    gm.done("wm_arm", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 0.3), (0.12, 0.27), (0.22, 0.16), (0.26, 0.0), (0.22, -0.1), (0.0, -0.1)], 14, axis="z")
    gm.done("wm_hub", 40)


def tents():
    # Ridge tent: 4 wide (x), 2.6 tall, 3.6 deep (z), opening at +z. Striped into two meshes.
    a_, b_ = GM(), GM()
    W, H, D = 2.0, 2.6, 1.8
    n = 8
    def slope(u, z, side):
        # u 0 at the ridge to 1 at the hem: the cloth hangs in a shallow curve.
        ridge = H - 0.1 * math.sin((z + D) / (2 * D) * math.pi)
        x = side * W * (u ** 0.92)
        y = ridge * (1 - u) - 0.16 * math.sin(u * math.pi)
        return (x, max(y, 0.0) if u < 1 else 0.02, z)
    for k in range(n):
        gm = a_ if k % 2 == 0 else b_
        z0, z1 = -D + 2 * D * k / n, -D + 2 * D * (k + 1) / n
        for side in (-1, 1):
            for (off, flip) in ((0.0, False), (-0.03, True)):
                prev = None
                for i in range(9):
                    u = i / 8
                    row = []
                    for m in range(5):
                        z = z0 + (z1 - z0) * m / 4
                        p = list(slope(u, z, side))
                        if i == 8:
                            p[1] = 0.1 - 0.12 * math.sin(m / 4 * math.pi)
                        p[0] += side * off
                        p[1] += off
                        row.append(gm.v(p))
                    if prev:
                        for m in range(4):
                            q = (prev[m], prev[m + 1], row[m + 1], row[m])
                            gm.f(*(q if (side > 0) != flip else tuple(reversed(q))))
                    prev = row
    # End walls: closed at the back, two tied-back flaps at the front.
    def wall(gm, z, pts, out):
        f = [gm.v((x, y, z + out * 0.02)) for (x, y) in pts]
        b = [gm.v((x, y, z - out * 0.02)) for (x, y) in pts]
        gm.f(*f)
        gm.f(*reversed(b))
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            gm.f(f[i], b[i], b[j], f[j])
    prof = [slope(i / 8, -D, 1) for i in range(9)]
    pts = [(p[0] * 0.97, p[1] - 0.02) for p in prof]
    wall(a_, -D + 0.08, [(-x, y) for (x, y) in reversed(pts)] + pts[1:], -1)
    for side in (-1, 1):
        inner = [(0.12, 2.1), (0.5, 1.45), (0.78, 0.85), (1.0, 0.03)]
        poly = [(side * x, y) for (x, y) in pts] + [(side * x, y) for (x, y) in reversed(inner)]
        wall(a_, D - 0.08, poly, 1)
    a_.done("tent_a", 40, False)
    b_.done("tent_b", 40, False)
    gm = GM()
    gm.f(gm.v((-1.4, 0.02, D - 0.5)), gm.v((1.4, 0.02, D - 0.5)), gm.v((0, 2.35, D - 0.5)))
    gm.done("tent_dark", None, False)
    gm = GM()
    for zz in (-1, 1):
        cyl_ab(gm, (0, 0, zz * (D + 0.03)), (0, H + 0.35, zz * (D + 0.03)), 0.06, 8)
        lathe_at(gm, (0, H + 0.35, zz * (D + 0.03)), [(0.0, -0.02), (0.1, 0.02), (0.1, 0.1), (0.0, 0.16)], 8)
    gm.done("tent_poles", 40)
    gm = GM()
    for zz in (-1, 1):
        for xx in (-1, 1):
            cyl_ab(gm, (0, H + 0.1, zz * (D + 0.03)), (xx * 1.7, 0.05, zz * (D + 1.1)), 0.016, 4)
            cyl_ab(gm, (xx * 1.7, 0.18, zz * (D + 1.1)), (xx * 1.66, -0.1, zz * (D + 1.02)), 0.035, 5)
    gm.done("tent_ropes", 40)
    # Bell tent: radius 3, 3.4 tall, striped panels with a scalloped valance; door at +z.
    a_, b_, v_ = GM(), GM(), GM()
    n = 14
    for k in range(n):
        gm = a_ if k % 2 == 0 else b_
        a0 = (k - 0.5) / n * math.tau + math.pi / 2
        a1 = (k + 0.5) / n * math.tau + math.pi / 2
        roof = [(0.06, 3.4), (0.55, 2.72), (1.15, 2.12), (1.8, 1.66), (2.45, 1.3), (2.9, 1.1)]
        prev = None
        for (r, y) in roof:
            row = []
            for m in range(4):
                a = a0 + (a1 - a0) * m / 3
                puff = 1.0 + 0.02 * math.sin(m / 3 * math.pi)
                row.append(gm.v((math.cos(a) * r * puff, y, math.sin(a) * r * puff)))
            if prev:
                for m in range(3):
                    gm.f(prev[m + 1], prev[m], row[m], row[m + 1])
            prev = row
        for (g2, r, yt, yb) in ((v_ if k % 2 == 0 else gm, 2.93, 1.13, 0.86),):
            top = [g2.v((math.cos(a0 + (a1 - a0) * m / 6) * r, yt, math.sin(a0 + (a1 - a0) * m / 6) * r)) for m in range(7)]
            bot = [g2.v((math.cos(a0 + (a1 - a0) * m / 6) * (r + 0.05), yb + 0.14 * (1 - math.sin(m / 6 * math.pi)), math.sin(a0 + (a1 - a0) * m / 6) * (r + 0.05))) for m in range(7)]
            for m in range(6):
                g2.f(top[m + 1], top[m], bot[m], bot[m + 1])
        if k != 0:
            w = a_
            lo = [w.v((math.cos(a) * 2.75, 0.0, math.sin(a) * 2.75)) for a in (a0, (a0 + a1) / 2, a1)]
            hi = [w.v((math.cos(a) * 2.68, 1.2, math.sin(a) * 2.68)) for a in (a0, (a0 + a1) / 2, a1)]
            for m in range(2):
                w.f(hi[m + 1], hi[m], lo[m], lo[m + 1])
    a_.done("bell_a", 40, False)
    b_.done("bell_b", 40, False)
    v_.done("bell_v", 40, False)
    gm = GM()
    cyl_ab(gm, (0, 3.2, 0), (0, 4.1, 0), 0.06, 8)
    lathe_at(gm, (0, 4.1, 0), [(0.0, -0.02), (0.12, 0.03), (0.12, 0.12), (0.0, 0.2)], 10)
    gm.done("bell_pole", 40)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(2.6, 0.03), (2.55, 1.15)], 24)
    gm.done("bell_dark", 40)


def palisade():
    # One wall segment: x points outward, 1.6 long in z, about 3.4 tall.
    import random
    for name, seed in (("pal_a", 3), ("pal_b", 14)):
        rnd = random.Random(seed)
        gm = GM()
        for k in range(4):
            z = -0.6 + k * 0.4 + rnd.uniform(-0.03, 0.03)
            r = rnd.uniform(0.19, 0.22)
            h = rnd.uniform(3.0, 3.5)
            lean = rnd.uniform(-0.05, 0.05)
            x = rnd.uniform(-0.03, 0.03)
            segs = 7
            turn = rnd.uniform(0, 1)
            rings = []
            for (yy, rr) in ((-0.3, r * 1.08), (h * 0.5, r), (h - 0.05, r * 0.95)):
                rings.append([gm.v((x + math.cos(turn + i / segs * math.tau) * rr, yy, z + lean * yy / h + math.sin(turn + i / segs * math.tau) * rr)) for i in range(segs)])
            tip = gm.v((x + rnd.uniform(-0.05, 0.05), h + 0.42, z + lean))
            for a in range(2):
                for i in range(segs):
                    j = (i + 1) % segs
                    gm.f(rings[a][i], rings[a][j], rings[a + 1][j], rings[a + 1][i])
            for i in range(segs):
                gm.f(rings[2][i], rings[2][(i + 1) % segs], tip)
            gm.f(*reversed(rings[0]))
        gm.done(name, 25)
    gm, rope = GM(), GM()
    for y in (0.95, 2.45):
        cyl_ab(gm, (-0.27, y, -0.86), (-0.27, y + 0.04, 0.86), 0.085, 7)
        for z in (-0.6, 0.2):
            for d in (-0.045, 0.0, 0.045):
                obox(rope, (-0.08, y + d, z), (0.3, 0, 0), (0, 0.02, 0), (0, 0, 0.215))
    gm.done("pal_rails", 40)
    rope.done("pal_rope", 30)


def shack():
    # Wreckers' stilt shack in its frame: deck at y 0.12, walls 2.6 x 2.2, door on +z.
    import random
    rnd = random.Random(9)
    gm = GM()
    x = -1.7
    while x < 1.68:
        w = min(rnd.uniform(0.26, 0.36), 1.7 - x)
        obox(gm, (x + w * 0.5, 0.05 + rnd.uniform(-0.012, 0.012), rnd.uniform(-0.05, 0.05)), (w * 0.5 - 0.015, 0, 0), (0, 0.06, 0), (0, 0, 1.5 + rnd.uniform(-0.06, 0.12)))
        x += w
    gm.done("sh_deck", 30)
    a_, b_ = GM(), GM()
    def boards(p0, p1, nrm):
        L = math.dist(p0, p1)
        d = [(p1[0] - p0[0]) / L, 0, (p1[1] - p0[1]) / L]
        t = 0.0
        while t < L - 0.02:
            w = min(rnd.uniform(0.2, 0.34), L - t)
            top = 2.08 + rnd.uniform(-0.08, 0.1)
            c = (p0[0] + d[0] * (t + w / 2) + nrm[0] * rnd.uniform(0, 0.03), 0.1 + top * 0.5, p0[1] + d[2] * (t + w / 2) + nrm[1] * rnd.uniform(0, 0.03))
            lean = rnd.uniform(-0.012, 0.012)
            obox(a_ if rnd.random() < 0.6 else b_, c, (d[0] * (w / 2 - 0.01), 0, d[2] * (w / 2 - 0.01)), (d[0] * lean, top * 0.5, d[2] * lean), (nrm[0] * 0.035, 0, nrm[1] * 0.035))
            t += w
    boards((-1.3, 1.1), (1.3, 1.1), (0, 1))
    boards((-1.3, -1.1), (1.3, -1.1), (0, -1))
    boards((-1.3, -1.1), (-1.3, 1.1), (-1, 0))
    boards((1.3, -1.1), (1.3, 1.1), (1, 0))
    a_.done("sh_wall_a", 30)
    b_.done("sh_wall_b", 30)
    a_, b_ = GM(), GM()
    for r_ in range(4):
        xx = -1.25 + r_ * 0.82
        z = -1.55
        while z < 1.5:
            w = min(rnd.uniform(0.34, 0.6), 1.55 - z)
            y = 2.42 - (xx + 1.25) * 0.16 + 0.02 * (3 - r_) + rnd.uniform(0, 0.025)
            obox(a_ if rnd.random() < 0.55 else b_, (xx, y, z + w * 0.5), (0.5 + rnd.uniform(-0.03, 0.06), -0.08, rnd.uniform(-0.02, 0.02)), (0.004, 0.022, 0), (0, 0, w * 0.5 - 0.012))
            z += w
    a_.done("sh_roof_a", 30)
    b_.done("sh_roof_b", 30)
    gm = GM()
    for px in (-1.45, 1.45):
        for pz in (-1.25, 1.25):
            cyl_ab(gm, (px + rnd.uniform(-0.05, 0.05), -3.3, pz), (px, 0.35 if pz < 0 else 1.0, pz), 0.12, 8, True, 0.1)
    for pz in (-1.25, 1.25):
        cyl_ab(gm, (-1.45, -2.2, pz), (1.45, -0.4, pz), 0.05, 6)
        cyl_ab(gm, (1.45, -2.2, pz * 1.02), (-1.45, -0.4, pz * 1.02), 0.05, 6)
    gm.done("sh_posts", 35)


def brazier():
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 0.0), (0.72, 0.0), (0.72, 0.12), (0.62, 0.17), (0.6, 0.26), (0.4, 0.34), (0.26, 0.5), (0.22, 0.7), (0.25, 0.78), (0.32, 0.82), (0.32, 0.9), (0.25, 0.94), (0.24, 1.04), (0.4, 1.16), (0.66, 1.34), (0.78, 1.52), (0.84, 1.56), (0.84, 1.66), (0.7, 1.66), (0.66, 1.58), (0.0, 1.56)], 16)
    gm.done("brazier_stand", 28)
    gm = GM()
    for k in range(8):
        a = k / 8 * math.tau
        cyl_ab(gm, (math.cos(a) * 0.8, 1.52, math.sin(a) * 0.8), (math.cos(a) * 0.86, 1.84, math.sin(a) * 0.86), 0.045, 5, True, 0.02)
    ring_y(gm, 1.44, 0.75, 0.03, 24, 5)
    gm.done("brazier_iron", 35)


def fish_net():
    # A net hung from its top corners, 1.7 wide and 1.4 tall, facing +-z.
    gm = GM()
    def P(u, v):
        return (-0.85 + 1.7 * u, 0.7 - 1.35 * v - 0.2 * math.sin(math.pi * u) * (1 - 0.4 * v), 0.05 * math.sin(u * 11 + v * 3) * (0.3 + v))
    n = 11
    m = 9
    for i in range(-m, n + 1):
        for sgn in (1, -1):
            pts = []
            for k in range(m + 1):
                u = (i + k) / n if sgn > 0 else (n - i - k) / n
                if -1e-6 <= u <= 1 + 1e-6:
                    pts.append(P(u, k / m))
            for k in range(len(pts) - 1):
                cyl_ab(gm, pts[k], pts[k + 1], 0.0085, 4, False)
    for (fix, axis) in ((0.0, "v"), (1.0, "v")):
        pts = [P(k / 14, fix) for k in range(15)]
        for k in range(14):
            cyl_ab(gm, pts[k], pts[k + 1], 0.018, 5, False)
    for u in (0.0, 1.0):
        pts = [P(u, k / 8) for k in range(9)]
        for k in range(8):
            cyl_ab(gm, pts[k], pts[k + 1], 0.016, 5, False)
    gm.done("fish_net", 50)


def flowers():
    # A clump of small five-petalled flowers, base at y 0, about 0.45 across.
    import random
    rnd = random.Random(5)
    pet, heart, leaf = GM(), GM(), GM()
    for (fx, fz, h, s) in ((0.0, 0.02, 0.36, 0.105), (0.15, -0.08, 0.27, 0.09), (-0.14, 0.09, 0.29, 0.095), (0.05, 0.16, 0.22, 0.08), (-0.1, -0.13, 0.2, 0.08)):
        up = vnorm([fx * 1.6 + rnd.uniform(-0.15, 0.15), 1.0, fz * 1.6 + rnd.uniform(-0.15, 0.15)])
        side = vnorm(vcross(up, [0.0, 0.0, 1.0]))
        fwd = vcross(side, up)
        c = [fx, h, fz]
        cyl_ab(leaf, (fx * 0.35, 0.0, fz * 0.35), vadd(c, up, -0.01), 0.013, 4, False)
        for k in range(5):
            a = k / 5 * math.tau + rnd.uniform(-0.1, 0.1)
            d = vadd([v * math.cos(a) for v in side], fwd, math.sin(a))
            t = vadd([-v * math.sin(a) for v in side], fwd, math.cos(a))
            def P(r, w, lift):
                return pet.v(vadd(vadd(vadd(c, d, r * s), t, w * s), up, lift * s))
            v = [P(0.12, 0, 0.05), P(0.55, 0.36, 0.24), P(0.98, 0.3, 0.3), P(1.12, 0, 0.26), P(0.98, -0.3, 0.3), P(0.55, -0.36, 0.24)]
            m = P(0.62, 0, 0.12)
            for i in range(6):
                pet.f(m, v[i], v[(i + 1) % 6])
        lathe_at(heart, tuple(vadd(c, up, 0.05 * s)), [(0.0, 0.0), (0.26 * s, 0.05 * s), (0.2 * s, 0.24 * s), (0.0, 0.32 * s)], 7)
    for k in range(9):
        a = k / 9 * math.tau + rnd.uniform(-0.2, 0.2)
        L = rnd.uniform(0.17, 0.27)
        d = (math.cos(a), 0, math.sin(a))
        t = (-d[2], 0, d[0])
        def Q(r, w, y):
            return leaf.v((d[0] * r + t[0] * w, y, d[2] * r + t[2] * w))
        v = [Q(0.02, 0, 0.0), Q(L * 0.5, 0.045, 0.09), Q(L, 0, 0.06), Q(L * 0.5, -0.045, 0.09)]
        m = Q(L * 0.5, 0, 0.065)
        for i in range(4):
            leaf.f(m, v[i], v[(i + 1) % 4])
    pet.done("flower_petals", 60)
    heart.done("flower_hearts", 60)
    leaf.done("flower_leaves", 60)


PROPS = (flowers, chest, vent, cave_arch, windmill, tents, palisade, shack, brazier, fish_net)


def props():
    for f in PROPS:
        f()


def fort_tower():
    # Redsail sea tower: origin at its centre at sea level.
    import random
    rnd = random.Random(21)
    def rt(y):
        return 2.12 - (y - 0.4) * 0.065
    gm = GM()
    for i in range(9):
        y0, y1 = 0.4 + i * 0.68 + 0.012, 0.4 + (i + 1) * 0.68 - 0.012
        n = 12
        off = 0.5 * (i % 2)
        for j in range(n):
            g = 0.02 / rt(y0)
            _stone_block(gm, (j + off) / n * math.tau + g, (j + 1 + off) / n * math.tau - g, y0, y1, rt, 0.05, 0.08)
    gm.done("ft_stone", 36)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(rt(0.4) - 0.015, 0.4), (rt(6.5) - 0.015, 6.5)], 32)
    gm.done("ft_core", 40)
    gm = GM()
    for k in range(16):
        a = k / 16 * math.tau
        d = (math.cos(a), 0, math.sin(a))
        path = [(d[0] * (1.65 + t * 0.6), 5.9 + (1 - (1 - t) ** 2) * 0.62, d[2] * (1.65 + t * 0.6)) for t in [x / 5 for x in range(6)]]
        sweep(gm, path, 0.24, 0.26, side_ref=(-d[2], 0, d[0]))
    lathe_at(gm, (0, 0, 0), [(1.6, 6.5), (2.35, 6.5), (2.4, 6.56), (2.4, 7.1), (2.12, 7.1), (2.12, 6.62), (1.6, 6.62)], 32)
    for k in range(10):
        a0 = (k + 0.18) / 10 * math.tau
        a1 = (k + 0.82) / 10 * math.tau
        ring_pts = []
        for t in (0.0, 0.25, 0.5, 0.75, 1.0):
            a = a0 + (a1 - a0) * t
            ring_pts.append(a)
        lo_o = [gm.v((math.cos(a) * 2.4, 7.1, math.sin(a) * 2.4)) for a in ring_pts]
        hi_o = [gm.v((math.cos(a) * 2.4, 7.72, math.sin(a) * 2.4)) for a in ring_pts]
        lo_i = [gm.v((math.cos(a) * 2.12, 7.1, math.sin(a) * 2.12)) for a in ring_pts]
        hi_i = [gm.v((math.cos(a) * 2.12, 7.72, math.sin(a) * 2.12)) for a in ring_pts]
        for t in range(4):
            gm.f(lo_o[t], lo_o[t + 1], hi_o[t + 1], hi_o[t])
            gm.f(lo_i[t + 1], lo_i[t], hi_i[t], hi_i[t + 1])
            gm.f(hi_o[t], hi_o[t + 1], hi_i[t + 1], hi_i[t])
        gm.f(lo_o[0], hi_o[0], hi_i[0], lo_i[0])
        gm.f(lo_o[4], lo_i[4], hi_i[4], hi_o[4])
    gm.done("ft_parapet", 35)
    gm = GM()
    for (a, y) in ((0.3, 2.6), (2.4, 3.9), (4.4, 2.9), (1.4, 5.0), (5.4, 4.6)):
        r = rt(y) + 0.06
        c = (math.cos(a) * r, y, math.sin(a) * r)
        t = (-math.sin(a), 0, math.cos(a))
        n = (math.cos(a), 0, math.sin(a))
        obox(gm, c, [t[0] * 0.08, 0, t[2] * 0.08], (0, 0.36, 0), [n[0] * 0.03, 0, n[2] * 0.03])
    gm.done("ft_slits", 30)


def dock():
    # Home Isle dock in the island's coordinates: deck top ~0.83, x 14.5 to 27.9.
    import random
    rnd = random.Random(12)
    planks = GM()
    x = 14.5
    while x < 27.85:
        w = 0.3 + rnd.uniform(-0.03, 0.03)
        x1 = min(x + w, 27.9)
        sag = 0.03 * math.sin((x - 14.5) / 3.2 * math.pi) ** 2
        y1 = 0.84 - sag + rnd.uniform(-0.012, 0.012)
        z0 = -1.15 + rnd.uniform(-0.06, 0.04)
        z1 = 1.15 + rnd.uniform(-0.04, 0.06)
        obox(planks, ((x + x1) * 0.5, y1 - 0.06, (z0 + z1) * 0.5), ((x1 - x - 0.035) * 0.5, 0, 0), (0, 0.06, 0), (rnd.uniform(-0.01, 0.01), 0, (z1 - z0) * 0.5))
        x = x1
    planks.done("dock_planks", 30)
    gm = GM()
    for zz in (-0.95, 0.95):
        slab(gm, 14.5, 27.9, 0.56, 0.72, zz - 0.09, zz + 0.09)
    for xx in (15.0, 18.2, 21.4, 24.6, 27.6):
        slab(gm, xx - 0.09, xx + 0.09, 0.5, 0.66, -1.3, 1.3)
    gm.done("dock_beams", 30)
    gm = GM()
    rope = GM()
    for i, xx in enumerate((15.0, 18.2, 21.4, 24.6, 27.6)):
        for zz in (-1.3, 1.3):
            top = 1.15 + rnd.uniform(-0.08, 0.08) if i in (0, 4) or rnd.random() < 0.5 else 0.95
            r = 0.15 + rnd.uniform(-0.01, 0.015)
            lathe_at(gm, (xx, 0, zz), [(r, -2.4), (r, top - 0.08), (r * 0.8, top), (0.0, top + 0.02)], 10)
            ring_y(rope, top - 0.25, r + 0.025, 0.035, 12, 5, xx, zz)
            ring_y(rope, top - 0.35, r + 0.025, 0.035, 12, 5, xx, zz)
    gm.done("dock_posts", 35)
    rope.done("dock_rope", 40)
    gm = GM()
    for zz in (-0.32, 0.32):
        slab(gm, 27.95, 28.05, -1.6, 0.95, zz - 0.04, zz + 0.04)
    for k in range(5):
        y = 0.7 - k * 0.45
        slab(gm, 27.97, 28.07, y - 0.03, y + 0.03, -0.34, 0.34)
    gm.done("dock_ladder", 30)


def signpost():
    # Origin at the post's foot; the board faces +-z.
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.09, 0.0), (0.09, 1.82), (0.07, 1.86), (0.0, 1.9)], 8)
    gm.done("sign_post", 40)
    gm = GM()
    for k, (y0, y1) in enumerate(((1.05, 1.33), (1.35, 1.62), (1.64, 1.9))):
        x0, x1 = -0.72 + k * 0.02, 0.7 - k * 0.03
        pts = [(x0, y0), (x1, y0), (x1 + (0.05 if k == 1 else 0.0), y1), (x0 + (0.03 if k == 2 else 0.0), y1)]
        f = [gm.v((px, py, 0.15)) for (px, py) in pts]
        b = [gm.v((px, py, 0.09)) for (px, py) in pts]
        gm.f(*f)
        gm.f(*reversed(b))
        for i in range(4):
            j = (i + 1) % 4
            gm.f(f[i], b[i], b[j], f[j])
    gm.done("sign_board", 30)
    gm = GM()
    for (xx, yy) in ((-0.62, 1.2), (0.6, 1.2), (-0.62, 1.48), (0.6, 1.48), (-0.6, 1.77), (0.58, 1.77)):
        cyl_ab(gm, (xx, yy, 0.15), (xx, yy, 0.17), 0.025, 6)
    gm.done("sign_nails", 30)


def coin():
    # Unit coin facing +-z: raised rim, sunken field, an embossed compass star each side.
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, -0.06), (0.68, -0.06), (0.74, -0.1), (0.9, -0.1), (1.0, -0.05), (1.0, 0.05), (0.9, 0.1), (0.74, 0.1), (0.68, 0.06), (0.0, 0.06)], 28, axis="z")
    gm.done("coin", 40)
    gm = GM()
    for zs in (1, -1):
        n = 16
        outer = []
        inner = []
        for i in range(n):
            a = i / n * math.tau + math.pi / 2
            r = 0.56 if i % 4 == 0 else (0.3 if i % 2 == 0 else 0.15)
            outer.append(gm.v((math.cos(a) * r, math.sin(a) * r, zs * 0.105)))
            inner.append(gm.v((math.cos(a) * r, math.sin(a) * r, zs * 0.05)))
        c = gm.v((0, 0, zs * 0.12))
        for i in range(n):
            j = (i + 1) % n
            gm.f(c, outer[i], outer[j])
            gm.f(outer[i], inner[i], inner[j], outer[j])
    gm.done("coin_star", 40)


def lighthouse():
    # Origin at the tower's base centre; the door faces +z.
    def rt(y):
        return 1.62 - y * 0.068
    stone, red = GM(), GM()
    for i in range(12):
        y0, y1 = i * 0.62 + 0.012, (i + 1) * 0.62 - 0.012
        n = 9
        off = 0.5 * (i % 2)
        for j in range(n):
            g = 0.016 / rt(y0)
            a0 = (j + off) / n * math.tau + g
            a1 = (j + 1 + off) / n * math.tau - g
            _stone_block(red if i in (3, 4, 8, 9) else stone, a0, a1, y0, y1, rt)
    stone.done("lh_stone", 36)
    red.done("lh_red", 36)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(rt(0) - 0.012, 0.0), (rt(7.45) - 0.012, 7.45)], 28)
    gm.done("lh_core", 40)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(1.98, -0.3), (1.98, 0.3), (1.9, 0.38), (1.72, 0.42), (1.6, 0.5)], 28)
    gm.done("lh_plinth", 40)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.9, 7.33), (2.62, 7.33), (2.8, 7.4), (2.8, 7.58), (0.9, 7.58)], 32)
    for k in range(12):
        a = k / 12 * math.tau
        d = (math.cos(a), 0, math.sin(a))
        path = []
        for t in [x / 6 for x in range(7)]:
            rr = 1.08 + t * 1.45
            yy = 6.45 + (1 - (1 - t) ** 2) * 0.85
            path.append((d[0] * rr, yy, d[2] * rr))
        sweep(gm, path, 0.2, 0.22, side_ref=(-d[2], 0, d[0]))
    gm.done("lh_gallery", 35)
    gm = GM()
    ring_y(gm, 8.42, 2.68, 0.055, 48, 6)
    ring_y(gm, 7.98, 2.68, 0.03, 48, 5)
    for k in range(24):
        a = k / 24 * math.tau
        cyl_ab(gm, (math.cos(a) * 2.68, 7.58, math.sin(a) * 2.68), (math.cos(a) * 2.68, 8.42, math.sin(a) * 2.68), 0.03, 5)
    gm.done("lh_rail", 40)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(1.14, 7.58), (1.14, 7.84), (1.22, 7.88), (1.22, 7.95), (0.94, 7.95)], 8)
    lathe_at(gm, (0, 0, 0), [(1.1, 9.02), (1.1, 9.12), (0.9, 9.12), (0.9, 9.02)], 8)
    for k in range(8):
        a = k / 8 * math.tau
        cyl_ab(gm, (math.cos(a) * 1.04, 7.95, math.sin(a) * 1.04), (math.cos(a) * 1.04, 9.02, math.sin(a) * 1.04), 0.05, 6)
    for k in range(8):
        a, b = k / 8 * math.tau, (k + 1) / 8 * math.tau
        cyl_ab(gm, (math.cos(a) * 1.0, 8.5, math.sin(a) * 1.0), (math.cos(b) * 1.0, 8.5, math.sin(b) * 1.0), 0.022, 4)
    gm.done("lh_frame", 30)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.99, 7.95), (0.99, 9.02)], 8)
    gm.done("lh_glass", 10)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 9.12), (1.44, 9.12), (1.44, 9.2), (1.2, 9.36), (0.98, 9.6), (0.72, 9.86), (0.42, 10.04), (0.2, 10.1), (0.14, 10.12), (0.14, 10.26), (0.0, 10.26)], 24)
    gm.done("lh_cap", 40)
    gm = GM()
    lathe_at(gm, (0, 0, 0), [(0.0, 10.24), (0.12, 10.27), (0.19, 10.36), (0.2, 10.45), (0.15, 10.54), (0.06, 10.58), (0.04, 10.62), (0.035, 10.95), (0.0, 11.0)], 14)
    gm.done("lh_ball", 40)


def arches():
    # Unit arched opening: 1 wide, 1.75 tall (straight to 1.25 then a round top), base at y 0, front at z 0.
    def top(x):
        return 1.25 + math.sqrt(max(0.0, 0.25 - x * x))
    gm = GM()
    n = 5
    for j in range(n):
        x0 = -0.5 + j / n + 0.008
        x1 = -0.5 + (j + 1) / n - 0.008
        xs = [x0 + (x1 - x0) * t for t in (0.0, 0.5, 1.0)]
        z = 0.03 * (j % 2) * 0.3
        front = [gm.v((x0, 0.0, z)), gm.v((x1, 0.0, z))] + [gm.v((x, top(x) - 0.01, z)) for x in reversed(xs)]
        back = [gm.v((x0, 0.0, z - 0.07)), gm.v((x1, 0.0, z - 0.07))] + [gm.v((x, top(x) - 0.01, z - 0.07)) for x in reversed(xs)]
        gm.f(*front)
        gm.f(*reversed(back))
        m = len(front)
        for i in range(m):
            k = (i + 1) % m
            gm.f(front[i], back[i], back[k], front[k])
    gm.done("arch_door", 30)
    gm = GM()
    path = [(-0.57, -0.02, 0.0), (-0.57, 1.25, 0.0)]
    for i in range(1, 16):
        a = math.pi - i / 16 * math.pi
        path.append((math.cos(a) * 0.57, 1.25 + math.sin(a) * 0.57, 0.0))
    path.append((0.57, 1.25, 0.0))
    path.append((0.57, -0.02, 0.0))
    sweep(gm, path, 0.12, 0.15, side_ref=(0, 0, 1))
    gm.done("arch_frame", 50)
    gm = GM()
    for y in (0.3, 1.05):
        slab(gm, -0.47, 0.47, y - 0.04, y + 0.04, 0.02, 0.05)
        for x in (-0.36, -0.1, 0.16, 0.4):
            cyl_ab(gm, (x, y, 0.05), (x, y, 0.07), 0.018, 6)
    gm.done("arch_straps", 30)
    gm = GM()
    pts = [(-0.5, 0.0, 0.0), (0.5, 0.0, 0.0)] + [(x, top(x), 0.0) for x in [0.5 - i / 10 for i in range(11)]]
    gm.f(*[gm.v(p) for p in pts])
    gm.done("arch_pane", None, False)
    gm = GM()
    slab(gm, -0.03, 0.03, 0.0, 1.75, 0.0, 0.04)
    slab(gm, -0.5, 0.5, 0.95, 1.01, 0.0, 0.04)
    gm.done("arch_bars", 30)


def cottage():
    # The Home Isle cottage in its frame's coordinates (footing top at y 0.5, door wall at +z).
    import random
    rnd = random.Random(4)
    logs, ends = GM(), GM()
    for k in range(20):
        # Each wall is stacked tight; the side walls sit half a log higher, notched at the corners.
        y = 0.66 + (k // 2) * 0.275 + (0.1375 if k % 2 else 0.0)
        for side in (-1, 1):
            r = 0.15 + rnd.uniform(-0.01, 0.012)
            ln = rnd.uniform(-0.05, 0.05)
            if k % 2 == 0:
                a, b = (-2.78 - ln, y, side * 1.95), (2.78 + ln, y, side * 1.95)
            else:
                a, b = (side * 2.45, y, -2.28 - ln), (side * 2.45, y, 2.28 + ln)
            cyl_ab(logs, a, b, r, 10)
            for e, d in ((a, vsub(a, b)), (b, vsub(b, a))):
                dn = vnorm(d)
                cyl_ab(ends, vadd(list(e), dn, -0.005), vadd(list(e), dn, 0.012), r * 0.78, 10)
    logs.done("cot_logs", 40)
    ends.done("cot_logends", 30)
    def under(x):
        return 3.3 + (3.0 - abs(x)) * 0.62
    gm = GM()
    for zs in (-1, 1):
        z = zs * 1.97
        x = -2.55
        while x < 2.55:
            x0, x1 = x + 0.012, min(x + 0.3, 2.55) - 0.012
            y0 = 2.95
            t0, t1 = under(x0) - 0.04, under(x1) - 0.04
            if x0 < 0 < x1:
                xs = [x0, 0.0, x1]
            else:
                xs = [x0, x1]
            front = [gm.v((x0, y0, z + zs * 0.07)), gm.v((x1, y0, z + zs * 0.07))] + [gm.v((xx, under(xx) - 0.04, z + zs * 0.07)) for xx in reversed(xs)]
            back = [gm.v((x0, y0, z)), gm.v((x1, y0, z))] + [gm.v((xx, under(xx) - 0.04, z)) for xx in reversed(xs)]
            gm.f(*front)
            gm.f(*reversed(back))
            m = len(front)
            for i in range(m):
                j = (i + 1) % m
                gm.f(front[i], back[i], back[j], front[j])
            x += 0.3
    gm.done("cot_gable", 30)
    # Roof: a dark deck, then overlapping rows of slates in two tones.
    deck = GM()
    sha, shb = GM(), GM()
    slope = 0.62
    L = 3.2
    cs = 1.0 / math.sqrt(1 + slope * slope)
    for side in (-1, 1):
        def on(u, z, lift=0.0):
            x = side * (u * cs)
            y = 5.32 - u * cs * slope
            nx, ny = side * slope * cs, cs
            return [x + nx * lift, y + ny * lift, z]
        dn = [side * (-cs), -cs * slope, 0.0]
        nrm = [side * slope * cs, cs, 0.0]
        dl = L / cs
        a = on(0, -2.62, -0.02)
        b = on(dl, -2.62, -0.02)
        c = on(dl, 2.62, -0.02)
        d = on(0, 2.62, -0.02)
        dv = [deck.v(p) for p in (a, b, c, d)] + [deck.v(vadd(p, nrm, -0.12)) for p in (a, b, c, d)]
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            deck.f(*[dv[i] for i in f])
        rows = 8
        step = dl / rows
        for r_ in range(rows):
            u_lo = dl - r_ * step
            off = 0.5 * (r_ % 2)
            n = 13
            w = 5.24 / n
            for j in range(-1, n + 1):
                z0 = -2.62 + (j + off) * w
                z1 = z0 + w - 0.03
                z0, z1 = max(z0, -2.62), min(z1, 2.62)
                if z1 - z0 < 0.08:
                    continue
                ln = step * 1.55 + rnd.uniform(-0.04, 0.06)
                uc = u_lo - ln * 0.5 + rnd.uniform(-0.02, 0.02)
                lift = 0.035 + (r_ * 0.004)
                ctr = on(uc, (z0 + z1) * 0.5, lift)
                tilt = rnd.uniform(0.0, 0.02)
                ax = vadd([0, 0, 0], dn, ln * 0.5)
                ax = vadd(ax, nrm, -tilt)
                ay = [nrm[0] * 0.022, nrm[1] * 0.022, 0.0]
                az = [0, 0, (z1 - z0) * 0.5]
                obox(sha if rnd.random() < 0.55 else shb, ctr, ax, ay, az)
    deck.done("cot_roofdeck", 30)
    sha.done("cot_slate_a", 30)
    shb.done("cot_slate_b", 30)
    gm = GM()
    for zz in (-1, 1):
        for side in (-1, 1):
            path = []
            for t in [i / 8 for i in range(9)]:
                x = side * t * 3.2
                path.append((x, 5.38 - t * 3.2 * slope + 0.02, zz * 2.66))
            sweep(gm, path, 0.1, 0.2, side_ref=(0, 0, 1))
    for side in (-1, 1):
        obox(gm, (side * 0.09, 5.4, 0.0), (0.11 * cs, -0.11 * cs * slope * side, 0.0), (0.04 * slope * cs * side, 0.04 * cs, 0.0), (0.0, 0.0, 2.72))
    gm.done("cot_trim", 30)
    gm = GM()
    y = 3.3
    k = 0
    while y < 5.95:
        h = 0.26
        jx, jz = rnd.uniform(-0.035, 0.035), rnd.uniform(-0.035, 0.035)
        w = 0.4 + rnd.uniform(-0.015, 0.02)
        obox(gm, (-1.6 + jx, y + h * 0.5, -0.9 + jz), (w, 0, 0.0), (0, h * 0.5 - 0.012, 0), (0, 0, w))
        y += h
        k += 1
    slab(gm, -2.1, -1.1, 5.95, 6.05, -1.4, -0.4)
    cyl_ab(gm, (-1.75, 6.05, -0.9), (-1.75, 6.32, -0.9), 0.13, 8)
    cyl_ab(gm, (-1.42, 6.05, -0.9), (-1.42, 6.24, -0.9), 0.11, 8)
    gm.done("cot_chimney", 30)
    gm = GM()
    for j in range(3):
        x0, x1 = -0.225 + j * 0.15 + 0.008, -0.225 + (j + 1) * 0.15 - 0.008
        slab(gm, x0, x1, 0.0, 0.85, 0.0, 0.05)
    for yy in (0.15, 0.7):
        slab(gm, -0.22, 0.22, yy - 0.04, yy + 0.04, 0.05, 0.08)
    obox(gm, (0.0, 0.425, 0.065), (0.2, -0.24, 0.0), (0.03, 0.025, 0.0), (0, 0, 0.015))
    gm.done("cot_shutter", 30)
    gm = GM()
    slab(gm, -0.52, 0.52, 0.0, 0.24, -0.14, 0.14)
    slab(gm, -0.56, 0.56, 0.18, 0.26, -0.16, 0.17)
    gm.done("cot_flowerbox", 30)
    gm = GM()
    slab(gm, -0.5, 0.5, -0.45, -0.37, -0.03, 0.06)
    slab(gm, -0.5, 0.5, 0.37, 0.45, -0.03, 0.06)
    slab(gm, -0.5, -0.42, -0.45, 0.45, -0.03, 0.06)
    slab(gm, 0.42, 0.5, -0.45, 0.45, -0.03, 0.06)
    slab(gm, -0.025, 0.025, -0.4, 0.4, -0.01, 0.04)
    slab(gm, -0.45, 0.45, -0.025, 0.025, -0.01, 0.04)
    slab(gm, -0.6, 0.6, -0.53, -0.45, -0.03, 0.12)
    gm.done("cot_winframe", 30)


def skiff():
    reset()
    skiff_shell("skiff_sheer", 0, 1)
    skiff_shell("skiff_paint", 1, 2)
    skiff_shell("skiff_hull", 2, STRAKES)
    skiff_inner()
    skiff_ribs()
    skiff_rails()
    skiff_keel()
    skiff_transom()
    skiff_decks()
    skiff_balustrade()
    skiff_rudder()
    figurehead()
    crows_nest()
    swivel_gun()
    crate()
    lantern()
    anchor()
    maw_head()


import sys
if "--only" in sys.argv:
    globals()[sys.argv[sys.argv.index("--only") + 1]]()
    print("MODELS DONE")
    raise SystemExit

coat()
boot()
barrel()
hull()
deck()
rail()
hull("galleon_hull", True)
stern_cabin()
rail("galleon_rail", True)
FULL[0] = False
sail_billow()
pine_tier()
canopy("canopy_a", 3)
canopy("canopy_b", 11)
skiff()
rocks()
columns()
clouds()
trunks()
props()
fort_tower()
dock()
signpost()
coin()
lighthouse()
arches()
cottage()
print("MODELS DONE")
