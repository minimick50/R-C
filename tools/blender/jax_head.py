"""Jax's head, sculpted from the character sheet: a broad gecko muzzle, big round eyes, a pale jaw and swept-back fins.

The head is modelled with its mouth wide open and then folded shut about the jaw hinge, so the mouth has a proper inside and
every expression is the same mesh. Colours are worked out per pixel by shaders/hero.gdshader from:
  vertex colour R = shade, G = pale underside, B = speckles;  UV.x = inside of the mouth (over 0.5);  UV.y = how far along a fin.
"""
import numpy as np

import bpy
from sculpt import *  # noqa: F403

HC = V(0.0, -0.01, 1.93)
WIDE = 0.262                       # half the width of the mouth
HINGE = V(0.0, 0.03, -0.04)        # the jaw's hinge, from HC
OPEN = np.radians(27.0)
EYE = V(0.142, -0.168, 0.158)      # right eye, from HC
EYE_R = 0.106

# root to tip, half widths, half thicknesses, which way the width runs
FINS = [
    ([(0, -0.05, 0.15), (0, 0.10, 0.275), (0, 0.29, 0.355), (0, 0.50, 0.375)], [0.10, 0.108, 0.075, 0.008], [0.04, 0.031, 0.02, 0.006], (0, 0.15, 1)),
    ([(0, 0.13, 0.09), (0, 0.29, 0.165), (0, 0.45, 0.185), (0, 0.61, 0.15)], [0.10, 0.10, 0.066, 0.008], [0.04, 0.03, 0.019, 0.006], (0, 0.1, 1)),
    ([(0.12, 0.03, 0.12), (0.18, 0.18, 0.205), (0.225, 0.34, 0.245), (0.26, 0.50, 0.235)], [0.09, 0.092, 0.062, 0.008], [0.037, 0.029, 0.018, 0.006], (0.35, 0, 1)),
    ([(0.17, 0.09, 0.01), (0.245, 0.23, 0.06), (0.305, 0.37, 0.065), (0.355, 0.49, 0.025)], [0.08, 0.08, 0.052, 0.007], [0.034, 0.026, 0.017, 0.006], (0.5, 0, 1)),
    ([(0.19, 0.06, -0.085), (0.265, 0.17, -0.085), (0.32, 0.27, -0.11), (0.36, 0.355, -0.155)], [0.06, 0.056, 0.036, 0.006], [0.028, 0.021, 0.014, 0.005], (0.6, 0, 1)),
]
LONG = [
    ([(0.05, 0.16, 0.06), (0.09, 0.33, 0.06), (0.12, 0.48, -0.03), (0.13, 0.60, -0.17), (0.12, 0.66, -0.32)], [0.06, 0.062, 0.056, 0.042, 0.007], [0.03, 0.026, 0.022, 0.016, 0.006], (0.3, 0, 1)),
]


def smooth(spec, n=9):
    """More points along a fin, so that it bends instead of kinking."""
    pts, w, t, up = spec
    k = np.concatenate([np.array(pts, float), np.array(w)[:, None], np.array(t)[:, None]], axis=1)
    k = np.concatenate([[2 * k[0] - k[1]], k, [2 * k[-1] - k[-2]]])
    out = []
    m = len(k) - 3
    for i in range(n):
        x = i / (n - 1) * m
        a = min(int(x), m - 1)
        f = x - a
        p0, p1, p2, p3 = k[a:a + 4]
        out.append(0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
    out = np.array(out)
    return out[:, :3].tolist(), np.maximum(out[:, 3], 0.005).tolist(), np.maximum(out[:, 4], 0.005).tolist(), up


FINS = [smooth(f) for f in FINS]
LONG = [smooth(f, 12) for f in LONG]


def smile(x):
    return -0.062 + 0.95 * x * x


def closed(q):
    """The head with its mouth shut and no line for it. q is measured from HC. Returns distance and how far along a fin."""
    m = mirror(q)
    skull = ell(m, (0, 0.045, 0.045), (0.245, 0.25, 0.205))
    muzzle = ell(m, (0, -0.165, -0.035), (0.292, 0.235, 0.118))
    jaw = ell(m, (0, -0.115, -0.115), (0.262, 0.235, 0.095))
    cheek = ball(m, (0.205, -0.03, -0.05), 0.108)
    eye = ball(m, EYE + V(0.0, 0.022, 0.0), EYE_R + 0.012)
    bridge = cap(m, (0, -0.02, 0.12), (0, -0.33, -0.005), 0.10, 0.06)
    nose = ball(m, (0.062, -0.365, 0.012), 0.036)
    neck = cap(m, (0, 0.05, -0.08), (0, 0.02, -0.33), 0.128, 0.112)
    d = join_all([skull, muzzle, jaw], 0.09)
    d = smin(d, cheek, 0.10)
    d = smin(d, bridge, 0.09)
    d = smin(d, nose, 0.05)
    d = smin(d, neck, 0.10)
    d = smin(d, eye, 0.055)
    # a proud, friendly brow over each eye
    brow = chain(m, [(0.048, -0.222, 0.246), (0.125, -0.222, 0.282), (0.222, -0.150, 0.278)], [0.017, 0.02, 0.014])
    d = smin(d, brow, 0.06)
    fin = np.zeros(len(q))
    for pts, w, t, up in FINS:
        f, a = blade(m, pts, w, t, up)
        f = f + 0.0035 * np.sin(m[:, 2] * 95 + m[:, 1] * 30) * step(0.15, 0.5, a)
        fin = np.maximum(fin, np.where(f < 0.012, step(0.10, 0.75, a), 0.0))
        d = smin(d, f, 0.035)
    # nostrils, and sockets for the eyes to sit in
    d = smax(d, -ell(m, (0.052, -0.398, 0.022), (0.013, 0.02, 0.009)), 0.012)
    d = smax(d, -ell(m, EYE + V(0.012, -0.055, 0.0), (EYE_R - 0.002, EYE_R - 0.004, EYE_R + 0.004)), 0.016)
    return d, fin


def spread(x):
    """How far the jaw drops at each x: all the way in the middle, not at all in the corners."""
    return np.sqrt(np.clip(1.0 - (x / WIDE) ** 2, 0.0, 1.0)) ** 0.8


def turn(q, ang):
    """Swings points about the jaw hinge (which follows the smile upwards at the sides). Positive angles open the mouth."""
    out = q.copy()
    z0 = smile(q[:, 0])
    y = q[:, 1] - HINGE[1]
    z = q[:, 2] - z0
    c, s = np.cos(ang), np.sin(ang)
    out[:, 1] = HINGE[1] + y * c - z * s
    out[:, 2] = z0 + y * s + z * c          # y is negative in front, so opening pushes the front down
    return out


def opened(P):
    """The head with its mouth wide open."""
    q = P - HC
    a = OPEN * spread(q[:, 0])
    line = q[:, 2] - smile(q[:, 0])
    up0, _ = closed(q)
    back = turn(q, -a)                       # where this point is when the mouth is shut
    lo0, _ = closed(back)
    line_lo = back[:, 2] - smile(q[:, 0])
    dish_u = 0.06 * step(-0.02, -0.055, up0)
    dish_l = 0.04 * step(-0.02, -0.055, lo0)
    upper = smax(up0, -(line - dish_u), 0.014)
    lower = smax(lo0, line_lo + dish_l, 0.014)
    behind = smax(up0, -(q[:, 1] - (HINGE[1] - 0.045)), 0.05)
    return join_all([upper, lower, behind], 0.02)


def jaw_weight(P):
    """1 for what swings with the jaw, 0 for what stays, measured in the open pose."""
    q = P - HC
    a = OPEN * spread(q[:, 0]) + 1e-4
    y = -(q[:, 1] - HINGE[1])
    z = q[:, 2] - smile(q[:, 0])
    phi = np.arctan2(-z, np.maximum(y, 0.012))
    w = step(0.12, 0.88, phi / a)
    w *= step(-0.02, 0.10, y)
    w *= step(-0.40, -0.26, q[:, 2] + np.maximum(y, 0.0) * 0.5)
    return w


def pose(P, w, amount):
    """Moves open-mouth points to a mouth that is `amount` open (0 shut, 1 wide)."""
    q = P - HC
    return turn(q, -OPEN * spread(q[:, 0]) * w * (1.0 - amount)) + HC


def lip_arc(n, inset, z_off, reach=0.86):
    """Points along the inside of the lips, with the way they face."""
    out = []
    for k in range(n):
        x = (k / (n - 1) * 2 - 1) * WIDE * reach
        ys = np.linspace(-0.45, 0.0, 400)
        q = np.stack([np.full(400, x), ys, np.full(400, smile(x))], axis=1)
        d, _ = closed(q)
        i = np.argmax(d < 0)
        out.append(V(x, ys[i] + inset, smile(x) + z_off))
    out = np.array(out)
    t = np.gradient(out, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    return out, t


def build():
    for n, c in (("skin", (0.27, 0.47, 0.82)), ("teeth", (0.97, 0.95, 0.9)), ("tongue", (0.88, 0.38, 0.42))):
        from common import material
        material(n, c, 0.45)
    head = solid("Jax_head", opened, HC + V(-0.42, -0.5, -0.42), HC + V(0.42, 0.66, 0.46), 0.0075, 17000, "skin")
    P = points(head)
    w = jaw_weight(P)
    # upper teeth: one row of rounded, slightly uneven teeth tucked behind the lip
    arc, tan = lip_arc(13, 0.047, 0.012, 0.8)

    def teeth_f(p):
        q = p - HC
        d = np.full(len(p), 1e9)
        for i in range(len(arc)):
            s = 1.0 - 0.35 * abs(i / (len(arc) - 1) * 2 - 1) ** 2
            t = tan[i]
            out = np.cross(t, V(0, 0, 1))
            d = np.minimum(d, box(q, arc[i], (0.0195 * s, 0.013, 0.031 * s), 0.0125, [t, out, V(0, 0, 1)]))
        return d
    teeth = solid("teeth", teeth_f, HC + V(-0.27, -0.42, -0.12), HC + V(0.27, 0.0, 0.08), 0.0045, 1600, "teeth")
    # the tongue rests on the floor of the open mouth
    a0 = OPEN

    def tongue_f(p):
        q = turn(p - HC, -np.full(len(p), a0))
        return ell(q, (0, -0.155, -0.092), (0.118, 0.15, 0.038)) + 0.006 * np.exp(-(q[:, 0] / 0.012) ** 2)
    tongue = solid("tongue", tongue_f, HC + V(-0.2, -0.36, -0.36), HC + V(0.2, 0.05, 0.02), 0.007, 900, "tongue")
    info = {}
    for ob, ww in ((head, w), (teeth, np.zeros(len(teeth.data.vertices))), (tongue, np.ones(len(tongue.data.vertices)))):
        p = points(ob)
        if ob is head:
            q = p - HC
            back = turn(q, -OPEN * spread(q[:, 0]) * w)
            d, fin = closed(back)
            _, fin_o = closed(q)
            inside = np.clip(0.5 + (-d - 0.013) * 22.0, 0.0, 1.0)
            # only the mouth lies under the skin
            line = np.abs(back[:, 2] - smile(q[:, 0]))
            inside = np.where((np.abs(q[:, 0]) < WIDE * 1.02) & (q[:, 1] < HINGE[1] + 0.02) & (line < 0.09), inside, 0.0)
            pale = step(0.012, -0.05, back[:, 2] - smile(q[:, 0])) * step(0.16, -0.06, q[:, 1])
            pale = np.maximum(pale, step(-0.13, -0.24, q[:, 2]) * step(0.10, -0.02, q[:, 1]))
            pale *= step(0.30, 0.235, np.abs(q[:, 0]))
            sp = noise(q, 17.0) + 0.45 * noise(q + 3.1, 41.0)
            speck = step(0.32, 0.62, sp) * (1 - pale) * step(-0.16, 0.06, q[:, 1] + 0.5 * np.maximum(q[:, 2] - 0.05, 0))
            info["head"] = (pale, speck, inside, np.where(inside > 0.3, 0, np.maximum(fin, fin_o)))
            set_uv(ob, np.stack([inside, info["head"][3]], axis=1), wrap(q))
        else:
            set_uv(ob, np.zeros((len(p), 2)))
    n = [len(o.data.vertices) for o in (head, teeth, tongue)]
    W = np.concatenate([w, np.zeros(n[1]), np.ones(n[2])])
    from common import join
    ob = join([head, teeth, tongue], "Jax_head")
    P = points(ob)
    # the corners of the mouth close last, so every expression keeps its smile
    ob.shape_key_add(name="Basis")
    shut = pose(P, W, -0.09)
    ob.data.shape_keys.key_blocks["Basis"].data.foreach_set("co", shut.astype(np.float32).ravel())
    ob.data.vertices.foreach_set("co", shut.astype(np.float32).ravel())
    for name, amount in (("talk", 0.5), ("laugh", 1.0), ("hurt", 0.62)):
        k = ob.shape_key_add(name=name)
        co = pose(P, W, amount)
        if name == "hurt":
            q = shut - HC
            edge = np.exp(-((np.abs(q[:, 0]) - 0.21) / 0.07) ** 2) * np.exp(-((q[:, 2] - smile(q[:, 0])) / 0.07) ** 2) * step(0.05, -0.1, q[:, 1])
            co[:, 2] -= 0.045 * edge
        k.value = 0.0
        k.data.foreach_set("co", co.astype(np.float32).ravel())
    ob.data.update()
    build.info = info["head"]
    build.count = n
    return ob


def wrap(q):
    """Texture coordinates that wind round the head from nose to nape, the same on both sides."""
    return np.stack([np.arctan2(np.abs(q[:, 0]), -q[:, 1]) * 0.28, q[:, 2]], axis=1)


def finish_colours(ob):
    ao = read_ao(ob)
    n = build.count
    pale, speck, inside, fin = build.info
    z = np.zeros(n[1] + n[2])
    colour(ob, ao, np.concatenate([pale, z]), np.concatenate([speck, z]))


def eyes():
    """Two eyeballs; UV holds the way each point faces, so the shader can draw (and turn) the iris."""
    from common import material
    material("eye", (0.95, 0.95, 0.92), 0.1)
    obs = []
    for s in (1, -1):
        c = HC + V(EYE[0] * s, EYE[1], EYE[2])
        look = V(0.11 * s, -1.0, 0.0)
        look /= np.linalg.norm(look)
        right = np.cross(look, V(0, 0, 1))
        right /= np.linalg.norm(right)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=20, radius=EYE_R, location=tuple(c))
        ob = bpy.context.object
        ob.name = "eye_r" if s > 0 else "eye_l"
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        ob.data.materials.clear()
        ob.data.materials.append(bpy.data.materials["eye"])
        ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
        d = (points(ob) - c) / EYE_R
        up = np.cross(right, look)
        f = d @ look
        x, y = d @ right, d @ up
        back = f < 0
        r = np.maximum(np.hypot(x, y), 1e-6)
        x, y = np.where(back, x / r * (2 - r), x), np.where(back, y / r * (2 - r), y)
        set_uv(ob, np.stack([x * 0.25 + 0.5, y * 0.25 + 0.5], axis=1))
        obs.append(ob)
    return obs


def lids():
    """Upper lids: thin caps that sit tucked under the brow and swing down to blink."""
    obs = {}
    for s in (1, -1):
        c = HC + V(EYE[0] * s, EYE[1], EYE[2])

        def f(P, c=c, s=s):
            q = P - c
            shell = np.abs(np.linalg.norm(q, axis=1) - (EYE_R + 0.0065)) - 0.0045
            n = V(-0.02 * s, -0.10, 1.0)
            n /= np.linalg.norm(n)
            return smax(shell, 0.074 - q @ n, 0.006)
        obs[s] = (solid("lid_r" if s > 0 else "lid_l", f, c - 0.13, c + 0.13, 0.005, 700, "skin", False), c)
        p = points(obs[s][0])
        set_uv(obs[s][0], np.zeros((len(p), 2)), wrap(p - HC))
    return obs


def long_fins():
    def f(P):
        m = mirror(P - HC)
        d, _ = blade(m, *LONG[0])
        return d
    ob = solid("Jax_crest_long", f, HC + V(-0.25, 0.0, -0.45), HC + V(0.25, 0.75, 0.2), 0.008, 2200, "skin")
    _, a = blade(mirror(points(ob) - HC), *LONG[0])
    set_uv(ob, np.stack([np.zeros(len(a)), step(0.05, 0.6, a)], axis=1), points(ob)[:, [1, 2]])
    return ob
