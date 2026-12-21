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


def blob(name, parts, voxel=0.03, smooth=8, ratio=0.35):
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
    dec = obj.modifiers.new("dec", "DECIMATE")
    dec.ratio = ratio
    bpy.ops.object.modifier_apply(modifier="dec")
    bpy.ops.object.shade_smooth()
    export(name)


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
print("MODELS DONE")
