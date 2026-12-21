# Sculpts the cast (see sdfkit.py). Run from this folder:
#   blender -b --python make_people.py              builds everyone
#   blender -b --python make_people.py -- --only hero
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n

# Palette slots shared by every figure (scripts/people.gd supplies the colours).
SKIN, HAIR, COAT, TRIM, SHIRT, PANTS, BOOT, LEATHER, BRASS, ACCENT, DARK, STEEL, TOP, EXTRA, EXTRA2, WHITE = range(16)


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def body_joints(sh=(0.285, 1.285), elbow=1.035, hand=0.775, hip=(0.13, 0.74), knee=0.41, neck=1.40, chest=0.95, hips=0.78, extra=None):
    j = {"hips": (None, (0, hips, 0)), "chest": ("hips", (0, chest, 0)), "head": ("chest", (0, neck, 0.01))}
    for s, x in (("l", -1), ("r", 1)):
        j["arm_" + s] = ("chest", (x * sh[0], sh[1], 0))
        j["fore_" + s] = ("arm_" + s, (x * sh[0], elbow, 0))
        j["hand_" + s] = ("fore_" + s, (x * sh[0], hand, 0))
        j["leg_" + s] = ("hips", (x * hip[0], hip[1], 0))
        j["shin_" + s] = ("leg_" + s, (x * hip[0], knee, 0))
    for k, v in (extra or {}).items():
        j[k] = v
    return j


def fist(c, side_out=1.0, s=1.0):
    """A hand closed round a grip that runs along z through c. Palm faces -x."""
    cx, cy, cz = c

    def P(x, y, z):
        return (cx + x * s, cy + y * s, cz + z * s)
    parts = [ell(P(0.008, 0.045, 0.0), (0.036 * s, 0.046 * s, 0.048 * s)), cap(P(0.004, 0.115, 0), P(0.004, 0.06, 0), 0.036 * s, 0.04 * s)]
    palm = U(*parts, k=0.02 * s)
    fingers = []
    for i, z in enumerate((-0.038, -0.013, 0.012, 0.036)):
        r = (0.0165, 0.0175, 0.0168, 0.0145)[i] * s
        fingers.append(lock([P(0.034, 0.028, z), P(0.04, -0.012, z), P(0.012, -0.036, z), P(-0.024, -0.024, z), P(-0.03, 0.006, z)], [r, r, r, r * 0.95, r * 0.8], n=12))
    thumb = lock([P(-0.004, 0.065, -0.036), P(-0.024, 0.03, -0.062), P(-0.026, -0.002, -0.05)], [0.02 * s, 0.018 * s, 0.013 * s], n=8)
    return U(U(palm, *fingers, k=0.007 * s), thumb, k=0.01 * s)


def open_hand(c, s=1.0, spread=0.0, curl=0.35):
    """A relaxed hand hanging down, palm toward -x."""
    cx, cy, cz = c

    def P(x, y, z):
        return (cx + x * s, cy + y * s, cz + z * s)
    palm = U(ell(P(0.004, 0.035, 0.0), (0.028 * s, 0.05 * s, 0.045 * s)), cap(P(0.004, 0.11, 0), P(0.004, 0.06, 0), 0.034 * s, 0.036 * s), k=0.02 * s)
    fs = []
    for i, z in enumerate((-0.034, -0.012, 0.011, 0.032)):
        r = (0.0155, 0.0165, 0.016, 0.014)[i] * s
        ln = (0.062, 0.07, 0.066, 0.052)[i]
        fs.append(lock([P(0.004, 0.0, z), P(0.004 - ln * curl * 0.35, -ln * 0.55, z * (1 + spread)), P(-ln * curl, -ln, z * (1 + spread * 1.6))], [r, r, r * 0.8], n=8))
    thumb = lock([P(-0.004, 0.055, -0.034), P(-0.016, 0.012, -0.066), P(-0.02, -0.02, -0.066)], [0.019 * s, 0.017 * s, 0.013 * s], n=8)
    return U(U(palm, *fs, k=0.008 * s), thumb, k=0.012 * s)


def boots(m, x=0.13, knee=0.41, s=1.0, top=0.44, slot=BOOT, cuff=True, sole=DARK, strap=True):
    """Tall folded boots standing on y = 0."""
    def Y(y):
        return y * s
    shaft = cap((x, top, 0.0), (x, Y(0.13), 0.012), 0.098 * s, 0.078 * s)
    foot = U(ell((x + 0.004, Y(0.075), -0.05 * s), (0.078 * s, 0.07 * s, 0.135 * s)), ell((x + 0.012, Y(0.07), -0.135 * s), (0.083 * s, 0.066 * s, 0.085 * s)), k=0.05 * s)
    ankle = ell((x, Y(0.13), 0.03 * s), (0.07 * s, 0.09 * s, 0.075 * s))
    crease = lambda p: -0.006 * s * np.exp(-((p[:, 1] - Y(0.19) - 0.35 * p[:, 2]) / 0.012) ** 2) - 0.005 * s * np.exp(-((p[:, 1] - Y(0.235) - 0.2 * p[:, 2]) / 0.012) ** 2)
    whole = both(both(U(U(shaft, ankle, k=0.05 * s), foot, k=0.06 * s).plus(lambda p: -crease(p) * 1.0), above(0.022 * s)), below(top), k=0.01)
    m.add(whole, slot, "shin_r", 0.012, 620, mirror=True, tone=lambda p: 0.86 + 0.2 * sm(0.0, 0.3 * s, p[:, 1]))
    under = U(foot, ankle, k=0.06 * s).grow(0.011 * s)
    heel = box((x, 0.012 * s, 0.045 * s), (0.062 * s, 0.03 * s, 0.05 * s), 0.012)
    m.add(both(under, band(0.006 * s, 0.038 * s), k=0.006) | both(heel, above(0.0)), sole, "shin_r", 0.010, 300, mirror=True)
    if cuff:
        prof = [(0.082 * s, top - 0.085), (0.112 * s, top - 0.09), (0.135 * s, top + 0.005), (0.128 * s, top + 0.02), (0.1 * s, top + 0.012)]
        m.add(rev((x, 0, 0), prof, 0.007), slot, "shin_r", 0.010, 320, mirror=True, tone=lambda p: 1.22 + 0 * p[:, 0])
    if strap:
        st = both(U(U(shaft, ankle, k=0.05 * s), foot, k=0.06 * s).grow(0.009), band(Y(0.135), Y(0.172), (0, -0.28)), k=0.005)
        m.add(st, LEATHER, "shin_r", 0.010, 240, mirror=True)
        z = hit(st, (x + 0.02, Y(0.18), -0.4), (0, 0, 1))[2]
        q = (x + 0.05 * s, Y(0.165), z + 0.02)
        q = hit(st, (x + 0.35, Y(0.16), -0.2), (-0.85, 0, 0.5))
        m.add(box(q, (0.02, 0.024, 0.014), 0.007, (0, -55, 0)), BRASS, "shin_r", 0.007, 120, mirror=True)


def legs(m, x=0.13, knee=0.41, hip=0.78, r0=0.128, r1=0.108, slot=PANTS, baggy=0.012, end=0.36):
    leg = U(cap((x * 0.86, hip, 0.005), (x, knee + 0.02, -0.004), r0, r1), cap((x, knee + 0.02, -0.004), (x, end, 0.0), r1, r1 * 0.86), k=0.03)
    leg = leg.plus(lambda p: -baggy * np.sin(p[:, 1] * 62 + p[:, 2] * 9 + 0.6) * np.exp(-((p[:, 1] - knee - 0.06) / 0.085) ** 2))
    m.add(leg, slot, bend("leg_r", "shin_r", knee, 0.06), 0.014, 420, mirror=True)


def face_uv(cy):
    return (0.0, cy)


def strand(C, R, path, radii, flat=0.5, n=14):
    """A hair lock laid over an ellipsoid head: path rows (azimuth from the front
    toward +x in degrees, elevation in degrees, distance as a multiple of R)."""
    pts, out = [], []
    for (az, el, k) in path:
        a, e = math.radians(az), math.radians(el)
        d = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
        pts.append(np.array(C) + d * np.array(R) * k)
        out.append(d)
    return lock(pts, radii, flat, out, n)


def head_shape(cy=1.70, w=1.0, jaw=1.0, chin=1.0, cheek=1.0, nose=1.0, nose_w=1.0, nose_up=0.0, neck=(1.33, 0.084), ears=True, long=1.0):
    """The bare head: middle of the face sits at y = cy."""
    y = lambda d: cy + d * long
    f = U(ell((0, y(0.06), 0.025), (0.272 * w, 0.262, 0.275)),
          ell((0, y(-0.055), -0.03), (0.236 * w * jaw, 0.2 * long, 0.232)),
          ell((0, y(-0.165), -0.128), (0.108 * w * jaw * chin, 0.078 * long, 0.098)), k=0.08)
    f = U(f, ell((0.12 * w, y(-0.09), -0.14), (0.09 * cheek, 0.08 * cheek, 0.085 * cheek)).sym(), k=0.07)
    if nose > 0:
        ny = -0.052 + nose_up
        f = U(f, U(cap((0, y(0.012), -0.242), (0, y(ny + 0.012), -0.262 - 0.012 * nose), 0.014 * nose, 0.022 * nose),
                   ell((0, y(ny), -0.262 - 0.022 * nose), (0.032 * nose * nose_w, 0.028 * nose, 0.031 * nose)), k=0.02), k=0.026)
    if ears:
        ear = cut(ell((0.262 * w + 0.012, y(0.0), 0.02), (0.028, 0.066, 0.05), (0, -24, 8)), ell((0.285 * w + 0.016, y(0.004), 0.005), (0.016, 0.042, 0.028), (0, -24, 8)), k=0.012)
        f = U(f, ear.sym(), k=0.018)
    if neck:
        f = U(f, cap((0, neck[0], 0.012), (0, cy - 0.12, 0.02), neck[1] * 1.06, neck[1]), k=0.045)
    return f


def add_head(m, f, cy, tris=1900, lo=1.30, slot=SKIN):
    neck = lambda p: {"head": sm(lo + 0.05, lo + 0.14, p[:, 1]), "chest": 1 - sm(lo + 0.05, lo + 0.14, p[:, 1])}
    m.add(f, slot, neck, 0.0125, tris, face=face_uv(cy), lo=(-0.42, lo - 0.02, -0.45), hi=(0.42, cy + 0.42, 0.42))


def buttons(m, f, pts, r=0.017, slot=BRASS, bone="chest", direction=(0, 0, 1)):
    fs = []
    for (x, y) in pts:
        q = hit(f, (x, y, -0.8), direction)
        n = grad(f, q[None])[0]
        n /= np.linalg.norm(n)
        fs.append(ell(q + n * r * 0.25, r))
    m.add(U(*fs), slot, bone, 0.006, 60 * len(fs))


def buckle(m, f, y, w=0.05, h=0.042, bone="hips", x=0.0, slot=BRASS):
    q = hit(f, (x, y, -0.8), (0, 0, 1))
    c = (x, y, q[2] - 0.004)
    frame = cut(box(c, (w, h, 0.012), 0.01), box(c, (w * 0.62, h * 0.55, 0.05), 0.006), k=0.004)
    prong = box((x + w * 0.25, y, q[2] - 0.012), (w * 0.62, 0.007, 0.007), 0.005)
    m.add(frame | prong, slot, bone, 0.006, 260)


# ------------------------------------------------------------------ hero
def hero():
    m = Model("hero", body_joints(extra={"tail": ("hips", (0, 0.86, 0.10)), "knot": ("head", (0, 1.80, 0.31))}))
    # Coat: one flowing outline, opened at the front and split at the back.
    fold = lambda a, y: 0.02 * sm(0.84, 0.5, y) * np.cos(a * 7 + 0.4)
    rows = [(0.50, 0.335, 0.30, 0.035), (0.62, 0.302, 0.262, 0.028), (0.75, 0.262, 0.216, 0.015), (0.87, 0.222, 0.172, 0.004),
            (0.98, 0.226, 0.170, 0.0), (1.10, 0.248, 0.178, 0.0), (1.20, 0.256, 0.172, 0.004), (1.28, 0.224, 0.148, 0.010), (1.335, 0.158, 0.118, 0.012), (1.37, 0.10, 0.095, 0.014)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: np.where(y > 0.9, 0.012 + 0.078 * sm(0.94, 1.32, y), 0.012 + 0.15 * sm(0.87, 0.5, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.03 * sm(0.80, 0.5, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.79)))
    skirt = lambda p: _skirt(p)

    def _skirt(p):
        t = sm(0.86, 0.56, p[:, 1])
        side = sm(-0.10, 0.10, p[:, 0])
        back = sm(-0.02, 0.12, p[:, 2])
        lw = t * (0.62 - 0.34 * back)
        tw = t * 0.62 * back
        up = sm(0.80, 0.93, p[:, 1])
        rest = np.maximum(1 - lw - tw, 0)
        return {"leg_r": lw * side, "leg_l": lw * (1 - side), "tail": tw, "chest": rest * up, "hips": rest * (1 - up)}
    coat = cut(cut(solid.shell(0.03), opening, 0.014), vent, 0.01)
    m.add(coat, COAT, _skirt, 0.0125, 2300, tone=lambda p: 0.84 + 0.2 * sm(0.5, 1.2, p[:, 1]))
    hem = both(cut(cut(solid.grow(0.006).shell(0.04), opening, 0.01), vent, 0.01), band(0.522, 0.548), k=0.004)
    m.add(hem, TRIM, _skirt, 0.0105, 620)
    lining = cut(cut(solid.grow(-0.022).shell(0.020), opening, 0.006), vent, 0.006)
    m.add(both(lining, below(0.84)), DARK, _skirt, 0.0125, 420)
    # Lapels, buttons, pocket flaps.
    lap = both(both(solid.grow(0.015), outline([(0.018, 0.965), (0.09, 1.335), (0.150, 1.365), (0.186, 1.25), (0.135, 1.235), (0.142, 1.18), (0.06, 1.0)]).sym(), k=0.006), front(-0.02))
    m.add(cut(lap, solid.grow(-0.02)), TRIM, "chest", 0.0075, 900, crease=30)
    buttons(m, solid.grow(0.004), [(s * x, y) for s in (-1, 1) for (x, y) in ((0.165, 1.14), (0.142, 1.06), (0.120, 0.985))], 0.0175)
    flap = both(both(solid.grow(0.016), outline([(0.145, 0.70), (0.265, 0.715), (0.258, 0.785), (0.140, 0.77)]).sym(), k=0.008), front(-0.02))
    m.add(cut(flap, solid.grow(-0.02)), TRIM, _skirt, 0.0105, 420)
    # Turned-up collar with its lining.
    col = loft([(1.285, 0.172, 0.134, 0.018), (1.35, 0.158, 0.138, 0.022), (1.41, 0.182, 0.166, 0.032), (1.485, 0.232, 0.212, 0.045)], 0.004, 2.0)
    mouth = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.085 - 0.55 * np.maximum(p[:, 1] - 1.33, 0), p[:, 2] - 0.03))
    m.add(cut(col.shell(0.026), mouth, 0.02), COAT, "chest", 0.0105, 620)
    m.add(cut(both(col.grow(-0.018).shell(0.022), above(1.36)), mouth.grow(0.012), 0.012), TRIM, "chest", 0.0105, 420)
    # Shirt and its open collar.
    shirt = loft([(0.84, 0.185, 0.140), (0.98, 0.195, 0.143), (1.10, 0.215, 0.150), (1.22, 0.215, 0.142, 0.004), (1.30, 0.15, 0.112, 0.01), (1.345, 0.103, 0.094, 0.012)], 0.02, 2.2)
    vee = outline([(0, 1.13), (0.058, 1.42), (-0.058, 1.42)])
    m.add(cut(shirt, both(vee, front(0.0)), 0.008), SHIRT, "chest", 0.0125, 480)
    m.add(shirt.grow(-0.012), SKIN, "chest", 0.014, 240)
    wing = ext((0.072, 1.325, -0.108), [(-0.035, 0.045), (0.045, 0.05), (0.05, -0.02), (0.0, -0.075), (-0.03, -0.01)], 0.009, 0.006, "z", (-24, -22, 6))
    m.add(wing, SHIRT, "chest", 0.008, 160, mirror=True)
    # Belt, buckle, bandolier with powder charges, satchel.
    waist = solid.grow(0.001)
    belt = both(waist.grow(0.021), band(0.838, 0.912), k=0.008)
    m.add(belt, LEATHER, "hips", 0.0115, 620)
    buckle(m, belt, 0.875, 0.054, 0.046)
    nrm = _n((0.62, 1.0, 0.0))
    off = float(np.dot(nrm, (0.02, 1.075, 0)))
    strap = both(both(waist.grow(0.018), strip((0.62, 1.0, 0.0), off, 0.027), k=0.006), band(0.86, 1.33))
    strap = both(strap, F(lambda p: -(p[:, 2] + 0.0)) | front(0.0))
    m.add(cut(strap, solid.grow(-0.015)), LEATHER, "chest", 0.0105, 700, tone=lambda p: 0.86 + 0 * p[:, 0])
    ch, cp = [], []
    for t in (-0.075, 0.0, 0.075):
        x = 0.02 + t
        y = 1.075 - 0.62 * t
        q = hit(strap, (x, y, -0.8), (0, 0, 1))
        ch.append(cap((x, y - 0.034, q[2] - 0.012), (x, y + 0.022, q[2] - 0.012), 0.0155, 0.0145))
        cp.append(cyl((x, y + 0.036, q[2] - 0.012), 0.0165, 0.010, 0.004))
    m.add(U(*ch), BOOT, "chest", 0.0065, 330, tone=lambda p: 1.5 + 0 * p[:, 0])
    m.add(U(*cp), BRASS, "chest", 0.006, 200)
    bag = box((0.272, 0.775, 0.045), (0.05, 0.085, 0.092), 0.03, (0, 0, 7))
    m.add(bag, LEATHER, "hips", 0.011, 380, tone=lambda p: 1.12 + 0 * p[:, 0])
    m.add(both(bag.grow(0.009), above(0.775, (0.12, 0.0)), k=0.008), BOOT, "hips", 0.010, 320, tone=lambda p: 1.25 + 0 * p[:, 0])
    m.add(box((0.330, 0.772, 0.045), (0.012, 0.022, 0.018), 0.007, (0, 0, 7)), BRASS, "hips", 0.006, 100)
    # Trousers and boots.
    m.add(ell((0, 0.80, 0.0), (0.198, 0.13, 0.152)), PANTS, "hips", 0.016, 260)
    legs(m)
    boots(m)
    # Sleeves, wide turned-back cuffs, hands.
    ax = 0.285
    ripple = lambda p: -0.007 * np.sin(p[:, 1] * 70 + p[:, 2] * 14) * np.exp(-((p[:, 1] - 1.05) / 0.07) ** 2)
    sleeve = U(cap((ax - 0.028, 1.262, 0), (ax, 1.05, 0.0), 0.094, 0.076), cap((ax, 1.05, 0), (ax, 0.90, 0), 0.076, 0.080), k=0.03).plus(ripple)
    m.add(sleeve, COAT, bend("arm_r", "fore_r", 1.035, 0.05), 0.0125, 560, mirror=True, group="arm")
    cuff = rev((ax, 0, 0), [(0.062, 0.868), (0.096, 0.862), (0.112, 0.965), (0.100, 0.972), (0.078, 0.955)], 0.007)
    m.add(cuff, TRIM, "fore_r", 0.0095, 360, mirror=True, group="arm")
    m.add(ell((ax + 0.104, 0.925, -0.030), 0.0145) | ell((ax + 0.104, 0.925, 0.030), 0.0145), BRASS, "fore_r", 0.006, 100, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.030, 0.848), (0.060, 0.845), (0.064, 0.90), (0.040, 0.90)], 0.006), SHIRT, "fore_r", 0.009, 160, mirror=True, group="arm")
    m.add(fist((ax, 0.775, 0)), SKIN, "hand_r", 0.0075, 620, mirror=True, group="arm")
    # Head.
    cy = 1.675
    skull = head_shape(cy)
    add_head(m, skull, cy)
    C, R = (0, cy + 0.06, 0.025), (0.272, 0.262, 0.275)
    dome = ell(C, R)
    m.add(both(dome.grow(0.022), above(1.695, (0, -0.95)), k=0.02), HAIR, "head", 0.0125, 700, tone=lambda p: 0.8 + 0 * p[:, 0])
    # Headband, its knot and two tails.
    ring = both(dome.grow(0.036), band(1.775, 1.842, (0, -0.16)), k=0.010)
    m.add(cut(ring, dome.grow(-0.01)), ACCENT, "head", 0.0115, 620)
    m.add(ell((0.0, 1.775, 0.335), (0.045, 0.034, 0.030)), ACCENT, "head", 0.009, 160)
    tails = lock([(0.01, 1.775, 0.34), (0.045, 1.72, 0.40), (0.05, 1.60, 0.43), (0.095, 1.47, 0.47)], [0.018, 0.040, 0.044, 0.020], 0.22, (0.2, 0.4, 1), 14) \
        | lock([(-0.01, 1.775, 0.34), (-0.055, 1.70, 0.385), (-0.075, 1.60, 0.42), (-0.06, 1.50, 0.42)], [0.018, 0.036, 0.040, 0.020], 0.22, (-0.2, 0.4, 1), 14)
    m.add(tails, ACCENT, lambda p: {"knot": sm(0.33, 0.37, p[:, 2]), "head": 1 - sm(0.33, 0.37, p[:, 2])}, 0.0062, 700)
    S = lambda *rows, r, flat=0.55: strand(C, R, rows, r, flat)
    # Hair above the band: a tier that falls to it, a fringe and a swept-back crest.
    locks = []
    for k, az in enumerate(range(0, 360, 30)):
        a = az + (6 if k % 2 else -4)
        if 180 - abs(a - 180) < 50:
            continue
        out = 1.20 + 0.05 * (k % 3)
        locks.append(S((a - 8, 74, 0.96), (a - 2, 54, 1.13), (a + 2, 33, 1.19), (a - 3, 15 - 4 * (k % 2), out), r=[0.05, 0.078, 0.056, 0.005]))
    fringe = [S((-14, 72, 0.98), (-22, 54, 1.17), (-30, 32, 1.24), (-24, 7, 1.21), r=[0.05, 0.078, 0.056, 0.005]),
              S((2, 70, 0.98), (-4, 52, 1.18), (-7, 30, 1.26), (2, 9, 1.24), r=[0.05, 0.072, 0.048, 0.005]),
              S((22, 72, 0.98), (18, 52, 1.16), (17, 32, 1.24), (28, 12, 1.23), r=[0.05, 0.072, 0.050, 0.005]),
              S((46, 70, 0.98), (44, 50, 1.15), (45, 30, 1.21), (56, 9, 1.22), r=[0.05, 0.075, 0.052, 0.005]),
              S((-48, 70, 0.98), (-48, 50, 1.16), (-52, 30, 1.22), (-46, 10, 1.23), r=[0.05, 0.076, 0.054, 0.005])]
    crest = [S((-6, 52, 1.05), (-2, 74, 1.26), (176, 78, 1.46), (178, 50, 1.66), r=[0.045, 0.082, 0.064, 0.005]),
             S((36, 55, 1.05), (52, 74, 1.24), (146, 72, 1.38), (152, 46, 1.52), r=[0.045, 0.076, 0.058, 0.005]),
             S((-38, 55, 1.05), (-54, 74, 1.24), (-146, 70, 1.38), (-156, 42, 1.54), r=[0.045, 0.076, 0.058, 0.005]),
             S((78, 48, 1.05), (92, 62, 1.22), (124, 50, 1.36), (128, 26, 1.46), r=[0.045, 0.07, 0.052, 0.005]),
             S((-80, 48, 1.05), (-94, 62, 1.22), (-126, 50, 1.36), (-134, 24, 1.48), r=[0.045, 0.07, 0.052, 0.005])]
    top = U(*locks, *fringe, *crest, k=0.009)
    m.add(top, TOP, "head", 0.0105, 3400, tone=lambda p: 0.80 + 0.46 * sm(1.80, 2.12, p[:, 1]))
    under = [S((84, 20, 1.0), (80, 2, 1.09), (77, -16, 1.10), (70, -32, 1.09), r=[0.03, 0.05, 0.036, 0.004]),
             S((-84, 20, 1.0), (-80, 2, 1.09), (-77, -16, 1.10), (-70, -32, 1.09), r=[0.03, 0.05, 0.036, 0.004])]
    for k, a in enumerate((112, 135, 158, 181, 204, 227, 250)):
        tip = -58 if k % 2 else -48
        under.append(S((a, 8, 0.98), (a, -14, 1.12), (a + 2, -36, 1.19), (a - 5 if a < 180 else a + 5, tip, 1.36), r=[0.04, 0.07, 0.052, 0.004]))
    low = U(*under, k=0.009)
    m.add(low, HAIR, "head", 0.0105, 1700, tone=lambda p: 0.80 + 0.35 * sm(1.75, 1.50, p[:, 1]))
    m.bake().save()


CAST = (hero,)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("PEOPLE DONE")
